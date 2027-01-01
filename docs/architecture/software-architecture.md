# Software architecture specification

> Engine: Godot 4.x. Language: GDScript with static typing wherever
> practical. See
> [`docs/adr/0001-engine-and-language-selection.md`](../adr/0001-engine-and-language-selection.md).

## Guiding principles

This architecture is deliberately simple. It is sized for an indie
prototype that needs to grow incrementally, be modified by coding agents,
and stay debuggable by humans.

**Avoid:**

- Custom ECS frameworks.
- Custom engine-on-top-of-Godot frameworks.
- Dependency injection containers.
- Excessive class inheritance.
- Premature optimization.
- Abstractions invented for needs that do not exist yet.

**Prefer:**

- **Scenes** for anything that has a visible presence in the world (a
  player, a mob, a fence, a resource node, the HUD).
- **Scripts** for behavior, attached to scenes.
- **Resource files (`.tres`)** for game data (recipes, building specs,
  mob stats, resource definitions).
- **Autoload singletons** for genuinely global services (game manager,
  time manager, resource inventory, save manager).
- **Signals** for cross-system communication so systems stay decoupled.
- **Simple, explicit state machines** for player, companion, mob, and
  day/night cycle. Plain `match` on a `State` enum is enough.

## A. Layer overview

The codebase is conceptually split into five layers. The boundaries are
guidelines, not enforced separations.

### 1. Presentation / Scene layer

- Godot scenes, nodes, animations, particles, UI controls.
- Lives under `game/scenes/` and `game/assets/`.
- Knows about the visuals; should not own gameplay state.

### 2. Gameplay logic layer

- Player movement, companion behavior, mob behavior, building placement,
  resource gathering, combat, crafting, XP/leveling.
- Lives under `game/scripts/{player,companions,mobs,base,buildings,resources,crafting,progression}/`.
- Each script is attached to a scene or owns a small subsystem.

### 3. Game state layer

- Current day number, time of day, resource inventory, base health,
  active buildings list, character progression data, current wave state.
- Lives under `game/scripts/core/` (autoloads).
- Other layers read state via signals or singleton method calls. They do
  not store their own copies.

### 4. Data layer

- `ResourceDefinition`, `BuildingDefinition`, `CraftingRecipe`,
  `MobDefinition`, `CharacterStatsDefinition`.
- Stored as `.tres` files under `game/resources/`.
- Loaded once at startup and referenced by id throughout the runtime.

### 5. Persistence layer

- Every module that holds run state is a **saving system**: it saves,
  loads and resets its own state. The **run session**
  (`game/scripts/core/run_session.gd`) walks them; the save manager
  (`game/scripts/core/save_manager.gd`) only handles the file.
- Versioned save data with a schema version number.
- Saves plain data (ids, positions, HP, progress), *not* raw scene
  references; spawned objects are rebuilt by their own module.
- See section H for the interface and the restore order.

## B. Proposed autoloads

Each autoload is a single small node script registered in
`game/project.godot` under `[autoload]`. Initial autoloads:

| Autoload             | Role                                                        |
|----------------------|-------------------------------------------------------------|
| `GameManager`        | High-level game state; coordinates day/night transitions.   |
| `TimeManager`        | Drives the day/night cycle and emits time-of-day signals.   |
| `ResourceManager`    | Tracks resource inventory; validates costs; adds/removes.   |
| `BuildManager`       | Handles build mode, placement validation, blueprint spawn and completion. Leans on `BuildGhost` (the see-through building and what is in its way; traps block nothing, so it finds those by their footprints), `FenceSnap` (where a piece lines up with a standing one) `FenceLine` (a dragged row and what of it is paid), `FenceRow` (that row's ghosts) and `PartyDiscount` (Builder's Knack), all in `game/scripts/buildings/`. |
| `ProgressionManager` | Handles XP totals and level-up rules.                       |
| `PerkManager`        | Perk cards: deals cards on level-up, asks `Announcements` for the pick, answers perk hooks. |
| `SaveManager`        | The save file only: path, version, JSON read and write, parse checks, delete. |
| `RunSession`         | One run's lifecycle: start, continue, reset, the dawn autosave, `restore_finished` (see H). |
| `Profile`            | Keeps a player's progress across runs, earns Camp Badges and announces them with `badge_earned` (see "Profile" and "Camp Badges" under H). |
| `Announcements`      | Decides what the player is told and when, and hands each announcement to the registered display (see "Announcements and the display seam"). |
| `GraphicsQuality`    | Low, Medium or High for this device: the one table of what each level leaves out, applied to the camp or the title. |
| `FrameWatch`         | How smoothly the game runs here: a line per phase in the playtest log, and the F3 frame-rate display. |

**Opening the camp.** `LoadingScreen` loads the gameplay scene and the
run's campsite and mobs in the background, swaps the camp in, and then has `WarmUp`
show everything the run can bring for one frame under the painting. A new
mob or building is picked up from its definition; a new effect whose
material is made in code goes in `WarmUp._effects()`, or it freezes the
game the first time it shows.

Camp Badges (`Badges`), the journal, the story library, starting perks,
cosmetics and the endless record are static modules (`class_name`), not
autoloads: they read and write the profile through its verbs.

### Autoload contract

- Autoloads expose **clear public methods** and emit **named signals**.
- Autoloads do **not** hold references to specific scene instances unless
  necessary (e.g. `BuildManager` may briefly hold a placement ghost).
- Game scripts subscribe to autoload signals rather than polling.

### Announcements and the display seam

An **Announcement** (see `GLOSSARY.md`) is a banner, a story card, a
toast, the boss bar or a push warning. `Announcements`
(`game/scripts/core/announcements.gd`) listens to the run's events and
hands each announcement to one registered **display**; it never draws.
The HUD calls `Announcements.register_display(self)` when it enters the
camp and `unregister_display(self)` when it leaves. With no display
registered, announcements are dropped, except story cards, which wait
and open when a display registers.

A display is any object with `show_banner(text, color, subtitle, icon)` (`icon` may be null),
`show_story(beat, hint, on_dismissed)`, `show_toast(text, icon, color, seconds)`,
`show_boss_bar(boss)`, `hide_boss_bar()`,
`show_push_warning(points, seconds)`, `hide_push_warning()` and
`pick_perk(cards, auto_pick_seconds, on_picked)`. `show_story` calls
`on_dismissed` once the player has closed the card, and `pick_perk`
calls `on_picked` with the chosen perk (or the auto-pick). The perk pick is a
request, not an announcement: it answers with the chosen perk. A
display may also have `close_perk_pick()`, which closes an open pick
without a card. Two adapters satisfy it: the HUD (`show_banner`,
`show_story`, `show_toast`, the boss bar, the push warning and the
perk pick), and `AnnouncementRecorder`
(`game/tests/automated/announcement_recorder.gd`, preloaded as
`AnnouncementRecorder` by `smoke_scenario.gd`; tests only, so not
exported), which the smoke tests register in the HUD's place; it records what it was handed, in order,
and answers a perk pick at once with the first card (or, with
`hold_perk_picks`, keeps it open until the test answers it).

**The rules it owns.** Every rule about what is announced and when
lives in `Announcements`, and the display applies none of them:

- **Time of day:** the day, sunset, night and dawn banners.
- **The day's news:** the day chest, then tonight's omen (its name, tip
  and icon), and what a new camp rank opened. Each is raised together
  with something else (the day itself, a level-up), so they queue: each
  is handed once no story card or perk pick is open and the banner before
  it has gone. One cut off before it could be read is handed again. The
  end of the run drops the rest, and nightfall what is over by then
  (`Banner.lasts` keeps a camp rank). `banner_seconds()` says how long a
  banner stays, and the HUD's fade uses it.
- **Mob arrivals:** it connects to each `MobSpawner` as it enters the
  tree. A building-breaker, a thief and the boss each get their own
  banner and colour; a thief's theft and escape say what it took. The
  first mob of a kind in a run is introduced with its description as
  the subtitle (a **first sighting**). A kind counts as met only once
  its introduction reaches a display, so one dropped (no display) or
  replaced (during a perk pick) is introduced again; a plain first sighting (an imp)
  waits `FIRST_SIGHTING_DELAY` (2.5 s) so the "Night" banner reads
  first, and is dropped if the run has ended by then.
- **Pushes:** when a `MobSpawner` warns of a push (`push_warned`), it
  hands the points its mobs will come from and the seconds left
  (`show_push_warning`), even under a perk pick, since later would be too
  late. Dawn and the end of the run take a warning down
  (`hide_push_warning`).
- **The boss:** its rise shows the boss bar (`show_boss_bar(boss)`) with
  its banner, its reach for the lantern has its own banner, and its
  calming hides the bar with another.
- **Progress:** the player's hero's "Level up!" (held back while
  `RunSession.is_restoring()`), the Moon Lantern's glow stages, the
  first torch crafted, the companion going down (with how to help, while
  a rescue is left).
- **Toasts:** a badge earned, a journal page found in a chest, a hero
  taking a perk (`PerkManager`) and, once per device, that the Low
  graphics quality exists (`GraphicsQuality`, when `FrameWatch` has seen
  20 s under 30 fps). The last two call `Announcements.toast(text, icon)`.
- **Pacing:** no banner is handed while a perk pick is open. The
  latest one raised during the pick is held (a newer one replaces it)
  and handed when the pick is answered, unless the run has ended; a
  pick closed with `close_perk_pick()` drops it.

**Its run state.** `Announcements` is a saving system: it saves, loads
and resets the mob kinds met this run (`"met_mobs"`, see "Saving
systems"), so a Continue does not introduce them again and a new run
does. The story-card queue, the first Glow Shard card still being due
and the open perk pick are run state too, but are not saved: the queue
is dropped when a run ends or starts, and the shard card's due is read
from the run's stats when a run starts.

**The perk pick.** It goes through `Announcements.pick_perk(cards,
auto_pick_seconds, on_picked)`: `PerkManager` asks for it and takes the
card it answers with; with no display, or `auto_pick_seconds <= 0`, the
first card is taken at once. No banner is handed while a pick is open
(`is_picking_perk()`), and `close_perk_pick()` ends one without a card,
answering `on_picked` once (the display's own answer as its picker
closes is ignored).

**Story cards.** `Announcements` opens the first Glow Shard's card the
first time a run gains a shard (from the resource events; a continued
run that already picked one up gets no card) and each dawn beat's card,
both with the Moon Lantern's hint. A card still talking is never cut
short: the next waits in `Announcements`' queue and opens once the
display reports the open card dismissed. The queue is dropped when the
run ends or a new one starts, and kept (not dropped) while no display is
registered; the next opens when one registers. `Announcements.is_story_open()` answers whether a card is
open; the bark director asks it, and checks the story book itself.

### The HUD: the display

The HUD (`game/scripts/ui/hud.gd`) only draws. As the display it lays
out and animates what `Announcements` hands it: the banner on its
ribbon (dropped below the boss bar while that is up, moved low above the
hero bar when it would hide fighters under the clock or, in a fight,
take the room over the heroes' heads, and hidden under
an open perk picker), the story card down the left edge (replacing one
still fading out, reporting the dismissal, and closing it when the run
ends), the toasts down the right edge, the boss bar following the
boss's health and lantern reach, the push warning (`PushWarning`: a badge
at the screen's edge toward each side and a `PushMark` there in the
world, with the `push_warning` sound), and the `PerkPicker`. It holds no rule
about what is worth showing, and no module looks it up to announce:
they go through `Announcements`.

Messages keep out of each other's way through `ScreenRoom`
(`game/scripts/ui/screen_room.gd`), which knows where the HUD's plates
and the fighters are on the screen. The HUD marks each plate with
`ScreenRoom.keep_clear()`, the banner among them. A speech bubble never
lies over a marked plate or an older bubble: it takes the free place
nearest its speaker, off the fighters where that is not far, and stays
there until something is in the way. So the banner never asks about
bubbles, and a new plate only has to be marked.

The rest of the HUD reads the camp for display: it finds both heroes
through `Party` (portraits, health, XP), reads the companion's task
with `Companion.get_task()`, lights the signature move, torch, eat and
bandage slots from the player's hero's `can_use_signature_move()`,
`can_place_torch()`, `can_eat()` and `can_bandage()`, and draws the
resource tray, the day dial, the lantern dial, tonight's omen (from the
morning until dawn), the `BuildBar` (one `BuildSlot` for each building
`BuildManager` offers; a click or a number key goes to
`BuildManager.choose()`, and a slot wears a padlock while `BuildOffer`
has a reason against it; the bar is drawn up again when something it
shows changes, so a new condition needs its signal in `BuildBar._ready`) and
the `RescuePlate`, which goes above the open bar. Push badges rise above
both. It keeps the sunset vignette pulse, the
boss's summoning pulse and the lantern chime, which are feedback, not
announcements.

**What is on offer** has one home,
`game/scripts/buildings/build_offer.gd`. `BuildOffer.reason_off(definition)`
is "" or why a building cannot be built yet (not unlocked, its
`needs_camp_rank`, or `one_at_a_time` and one stands); the bar, `BuildManager.choose()` and
`enter_build_mode()` and the HUD's build slot all ask it.
`rank_reason(rank)` answers for anything else with a rank, and
`opened_by(rank)` lists what a rank opens. The rank itself is
`BaseCore.rank`, raised by the `&"camp_rank"` recipes, with
`rank_raised` for whoever wants to know. New conditions go in there.
What is paid for is a separate question (`BuildManager.cost_of`).

The **building card** (`game/scripts/ui/building_card.gd`, added by
`main.gd`, on a layer under the HUD) shows one finished building and the
list from `BuildingAction.of(building)`
(`game/scripts/buildings/building_action.gd`). An action is a caption, a
picture, the items it costs or gives, a note, the reason it is off and a
callable; the card only draws it, in two columns when there are more than three. The rules live in the action's own
module (`Dismantle`, `BuildingMove`), which checks them again when it runs. To add an
action, add it to that list. A move is build mode with
`BuildManager.is_moving()`: the building node itself is moved when it is
put down, so nothing about it is copied, and `building_moved` has the
paths baked again.

An **upgrade** is data: an `UpgradeOption` in the building's definition
(`upgrades`: what it becomes, its cost, camp rank and a line for the
card; with no cost of its own it costs the difference). A building that
only an upgrade makes has `in_build_bar` off: it is in
`BuildManager.get_all_definitions()` but not in `get_known_definitions()`.
`Upgrade` (`game/scripts/buildings/upgrade.gd`) has the rules and is the
one under way, held by `Building.upgrade` and saved in the building's line.
When it is finished it puts the new building's own scene in the old one's
place, so state other than HP and what was paid does not carry over by
itself. Whoever looks for something to hammer up asks
`Building.is_build_site()` and `BuildManager.next_build_site()`, which
cover blueprints and upgrades. `SiteLook` draws both. Prices go through
`BuildManager.less_perks()`.

Tests do not reach into the HUD: rules are checked at `Announcements`
through the recorder, and one smoke check (`announcements.gd`) hands
the real HUD a banner, a story card and a toast and finds them on
screen.

### Minimal stubs first

For Phase 0 only `GameManager` and `TimeManager` ship as real scripts.
The others (`ResourceManager`, `BuildManager`, `ProgressionManager`,
`SaveManager`) are intentionally **not yet autoloaded** until they have
real behavior. The architecture below describes them so future agents know
where to add them.

## C. Scene conventions

Each scene name is PascalCase; the file path is snake_case for directories
and PascalCase for the scene file itself to match Godot defaults.

Recommended scenes (current and planned):

```
game/scenes/main/Main.tscn                  # Entry scene
game/scenes/world/TestWorld.tscn            # What every campsite shares
game/scenes/world/HollowWood.tscn           # One campsite's dressing
game/scenes/world/Lakeshore.tscn            # The other's
game/scenes/player/PlayerBoy.tscn           # The boy
game/scenes/companions/Companion.tscn       # Generic companion
game/scenes/mobs/ShadowImp.tscn             # First mob
game/scenes/base/CampfireCore.tscn          # Base core
game/scenes/buildings/WoodenFence.tscn      # First built structure
game/scenes/ui/HUD.tscn                     # Heads-up display
```

### Scene composition rules

- A scene&rsquo;s root node carries the script that owns that scene&rsquo;s
  behavior.
- Children represent visual or sub-behavior pieces (e.g. `MeshInstance3D`,
  `CollisionShape3D`, `AnimationPlayer`).
- Scenes never hard-code references to other scenes by path inside their
  scripts. They use `@export` properties for required dependencies so
  scenes stay reusable and refactor-safe.

### Campsites

A campsite is one `CampsiteDefinition`
(`game/resources/campsites/*.tres`) and its dressing scene.

- **The definition** is the plan: groves, mob lanes, paths, the pond or lake, what
  can be gathered and where, the day chest's spots, what the forest
  wall is made of, and from how many sides a push comes each night. It also answers questions about the ground (`in_lane`,
  `in_water`, `dirt_edge`, ...). `Campsites` lists them all.
- **Which one is in play** is the run config's to say
  (`RunConfig.campsite()`). `Main` hands it to the world
  (`CampWorld.set_up`, on the root of `TestWorld.tscn`) before that enters
  the tree. The world puts in the resources and the dressing and tells the
  `MobSpawner` its lanes. Whatever needs the plan is given it, and never
  looks it up by itself. The title and hero select always show Hollow Wood.
- **Shared by all:** `TestWorld.tscn` has the campfire, heroes, camera,
  light, navigation, spawner and the Moon Lantern, which
  `CampWorld.set_up` takes out where the definition has none
  (`has_moon_lantern`). Rules ask `RunConfig.has_moon_lantern()`.
- **What only one has** is built by a script that extends `WorldDressing`,
  on the root of its dressing scene (`HollowWoodDressing`,
  `LakeshoreDressing`), with its small things in a `CampYard` and its
  plants in a `GrovePlants` of its own.
- **Water** is where `in_water(p, margin)` says, for the pond and the lake
  alike. `lake_edge(x)` is the lake's waterline (the same line is in
  `ground_plan.gdshader`: change both). `Lake` draws it and puts a tall
  collider on it, on the buildings' layer, so that bodies stop there, paths
  go round and nothing can be built in it.
- **The ground** is painted by `GroundPaint` when a campsite is opened, and
  again only when another one is.
- **Starting one by hand:** `godot --path game -- --lakeshore` opens a run
  at the Lakeshore (playtest builds take it too).
- **Checks:** the validator holds every campsite's plan to what a run needs
  (`game/tools/campsite_checks.gd`) and its dressing to its rules.

### The world's dressing and its light

`WorldDressing` builds everything that is only there to look at when the
camp opens, the same every time, from the campsite's definition. Two
modules serve it, and both work by themselves once a node has joined:

- **Making way.** Dressing without a collider can be built on, so it is
  hidden while something stands there. It joins with `MakesWay.join()`
  (`game/scripts/world/makes_way.gd`): a single model as a whole, a
  MultiMesh instance by instance. `PlantField` and `YardThings` join by
  themselves, `WorldDressing` joins the models in its `BUILT_ON`, and a
  scene of its own can carry the node. What the player puts down carries
  a `Footprint` (`game/scripts/buildings/footprint.gd`), which tells the
  dressing where it stands now and when it is gone. Nothing of this is
  saved: a Continue puts the buildings back, and they hide the same
  things. Trees, posts and the signpost stay.
  `game/tools/dressing_checks.gd` (part of `validate_project`) names any
  dressing that does neither.
- **Lamplight on the ground.** The renderer lights an object with a fixed
  number of lamps, and the ground is one object. `GroundGlow`
  (`game/scripts/world/ground_glow.gd`) paints the light of all lamps
  (up to 32, the campfire always among them) into one small texture that
  the ground's and the plants' shaders read. A lamp takes part as soon as
  it is in the tree; a new ground or plant node calls
  `GroundGlow.light(node, material)`. It is painted again only when a
  lamp has changed, and `GraphicsQuality` sets how fine it is and how
  often it may be painted.

## D. Script conventions

Recommended scripts (current and planned):

```
game/scripts/core/game_manager.gd
game/scripts/core/time_manager.gd
game/scripts/core/resource_manager.gd          # later
game/scripts/core/build_manager.gd             # later
game/scripts/core/progression_manager.gd       # later
game/scripts/core/save_manager.gd
game/scripts/core/run_session.gd

game/scripts/game_loop/wave_controller.gd      # later

game/scripts/characters/hero.gd               # Hero: what both heroes do in either role
game/scripts/characters/hero_hits.gd           # the perk math under every hero hit
game/scripts/characters/party.gd               # Party: who plays which role
game/scripts/characters/head_look.gd           # HeadLook: what a hero looks at (the target order)

game/scripts/player/player_controller.gd       # the player's hero role (extends Hero)
game/scripts/player/pointer_commands.gd

game/scripts/companions/companion_controller.gd  # the companion role (Companion, extends Hero)

game/scripts/mobs/mob_controller.gd
game/scripts/mobs/mob_spawner.gd               # plans a night's pushes (counts, and the campsite's sides), then plays them
game/scripts/mobs/mob_strength.gd              # MobStrength: what a night makes of a mob's HP, speed and damage (`MobSpawner.strength_on`)
game/scripts/mobs/wave_push.gd                 # WavePush: one push's mobs, sides and latest start
game/scripts/mobs/push_mark.gd                 # a push's side, marked in the world
game/scripts/game_loop/omen_definition.gd      # data class: one omen and its numbers
game/scripts/game_loop/omens.gd                # Omens: all of them, and how a seed deals them over the nights
game/scripts/mobs/boss_controller.gd           # the Moon-Eater (038), extends Mob
game/scripts/mobs/moon_eater_visual.gd         # its model (assets/custom/moon_eater.glb) and tween clips
game/scripts/mobs/telegraph.gd                 # ground warnings for big blows

game/scripts/base/base_core.gd

game/scripts/buildings/building.gd
game/scripts/buildings/build_offer.gd          # BuildOffer: what can be built now, and why not
game/scripts/buildings/build_ghost.gd          # BuildGhost: the see-through building and what is in its way
game/scripts/buildings/fence_snap.gd           # FenceSnap, fence_line.gd, fence_row.gd: lining up, and a dragged row
game/scripts/buildings/building_action.gd      # BuildingAction: what the card offers
game/scripts/buildings/building_move.gd        # BuildingMove, dismantle.gd, upgrade.gd: the rules of each
game/scripts/buildings/scarecrow.gd            # berry_planter.gd, camp_bell.gd: the three unlocked buildings
game/scripts/buildings/gate.gd                 # heroes pass, mobs do not: physics layer 6 ("gates"), a NavigationLink3D

game/scripts/resources/resource_node.gd
game/scripts/resources/resource_definitions.gd # data class

game/scripts/crafting/crafting_recipe.gd       # data class
game/scripts/crafting/crafting_controller.gd   # later

game/scripts/progression/character_stats.gd    # data class

game/scripts/ui/hud.gd
game/scripts/ui/resource_panel.gd              # later

game/scripts/utilities/math_utils.gd           # as needed
```

### Heroes: the Hero module, the two roles and Party

Leo and Nela are each played in one of two **roles** (see `GLOSSARY.md`).
Everything a hero does whichever role it plays lives in one base class,
`Hero` (`game/scripts/characters/hero.gd`, extends `CharacterBody3D`). The
two role scripts extend it and keep only what differs. Outside code talks
to a hero through the Hero interface, never through a role's private
fields.

Hero keeps the shared frame, health and Down, progress, saving,
gathering and the shared queries itself. Its larger parts each live in
their own script beside it, a `RefCounted` that Hero composes (as
`CharacterVisual` composes its parts) and answers for, so callers still
ask Hero:

- `HeroWork` (`hero_work.gd`, Hero's `_work`): working a site, the
  reaches, the hammer beat (`BuildBeat`) and the repair tap interval.
- `HeroAttack` (`hero_attack.gd`, `_attacks`): the attack cooldown, the
  wind-up to the contact frame, the melee vs pebble branch and the
  once-per-attack hit-stop.
- `HeroSignatureMove` (`hero_signature_move.gd`, `_signature_move`):
  performing the signature move: its cooldown, who it hits and the hits.
- `HeroTool` (`hero_tool.gd`, `_tool`): the signature tool's tier, its
  damage and range bonuses, its on-hit effects and the night light.
- `HeroLook` (`hero_look.gd`, `_look`): where the head turns each frame.

The tuning stays `@export` on Hero (the reaches, the look's idle speed
and scan period), and the role hooks stay Hero methods, which the parts
call.

- **The shared frame** (hero-work-sites): Hero's `_physics_process`
  runs the per-frame step for both roles. It ticks the attack and
  signature move cooldowns and health; a Down hero stops its hammer beat (`BuildBeat`, in `HeroWork`)
  and does nothing else. Otherwise it asks the role for its own step
  through one hook, `_role_step(delta)`, in which the role decides what
  to do and moves its body however it moves it. Working a site
  (`work_site`, below) marks it as worked this frame; if none was
  marked, Hero stops the hammer beat. Hero then feeds the visual its speed and facing, and,
  while gathering, faces the node and plays the node's own gather clip
  (`gather_animation`: chop, pick or gather) at the role's gather speed
  (`HeroDefinition.gather_speed(companion)`). `_role_step` is the only
  per-frame thing a role defines.
- **Work sites** (hero-work-sites): Hero owns working a site, building
  and repairing, the same way in both roles. The role chooses the
  **Work site** and walks the hero into reach with its own walker; then
  it asks `in_work_reach(site)` and calls `work_site(site, delta)` each
  frame it is in reach. `can_work(site)` says whether the site is still
  something to work (a blueprint not yet built, or a building that
  needs repair). One reach per job, for both kids (`@export` tuning on
  Hero, which neither role overrides):
  - **Building** a blueprint: `Hero.build_reach` (0.75 m from the
    footprint). Working it runs the hammer beat in time with the build
    progress, faces the site, and plays the cheer when it is finished.
  - **Repairing** a damaged building: `Hero.repair_reach` (1.4 m) plus
    the building's radius. Working it faces the building and lands a
    `Repair.tap` (a wood, the hammer swing) at once on a new repair,
    then each tap interval while it goes on:
    `Repair.TAP_SECONDS` (0.7 s) for the player's hero, the hero data's
    `companion_repair_tap_seconds` (1.0 s, `HeroDefinition.repair_tap_seconds`)
    for the companion. A repair goes on while the hero works the same
    building every frame; a frame off it (another order, a fight, Down)
    and the next repair starts afresh, its first tap at once. A tap with
    no wood shows the wood popup.
  `work_site` reports a `WorkReport`: `WORKING`, `FINISHED` (built, or
  whole again), `OUT_OF_WOOD` or `GONE` (freed, already built or not
  damaged); the role drops the site on anything but `WORKING`. Going
  Down stops the work at once (`_set_down` puts the hammer away).
- **Health:** `take_damage(amount, source)`, `heal(amount)`, `is_down()`,
  `revive(hp)`, `max_hp` / `current_hp`, `is_invulnerable()`,
  `make_invulnerable(seconds)`, `clear_invulnerability()` and
  `health_bar()`. Regen and the
  invulnerability window run inside. Signals: `health_changed(hp, max)`
  and `down_changed(is_down)` (the only "downed" signal).
- **Attack:** `attack(target)`, `get_attack_damage()`,
  `get_attack_range()` (reach, after perks), `is_attack_ready()`,
  `is_attacking()`, `get_attack_cooldown_ratio()`, `apply_signature()`
  and the `attacked` signal. Hero owns the cooldown and the melee vs
  pebble branch; the perk effects come from `HeroHits` underneath.
  The **contact frame** (hero-animation): `attack` starts the cooldown
  and the attack clip at once, and the swing or the pebble comes at the
  clip's contact frame, which `CharacterVisual.action_contact_in()`
  reports from the definition's `attack_contact_time` (clip seconds; 0
  is the old instant hit). The wind-up is at most
  `HeroDefinition.WIND_UP_CAP_SECONDS` (0.1 s) at the role's play speed
  (the definition's `attack_play_speed` and
  `companion_attack_play_speed`), which the validator checks. Going
  down drops the pending hit; being hit does not. A melee target that
  died or is past `contact_reach_slack` (1.4x) reach by then is missed
  quietly; a pebble flies at where the target is then.
  The **hit-stop** (hero-animation): every hit a hero lands
  (`on_attack_hit`, so swings, Big Swing extras, pebbles and bounces, in
  both roles) calls `hit_stop(true)` on the target's visual, which also
  squashes it. The hero's own visual stops once per attack
  (`_stop_for_attack`, however many mobs it strikes): a melee hero's on
  its first hit, a ranged hero's on its contact frame as the pebble
  leaves, since the pebble lands later. The
  visual holds its pose for `CharacterHitStop.SECONDS` (0.05 game s, and at
  least two frames) by putting its animation mixers on manual
  processing and skipping its turn, lean and look; its spring chains
  swing on through it. `is_hit_stopped()`
  tells tests. Nothing else slows: damage, knockback, the clock and
  every other character keep going (the old `Fx.hit_stop` time-scale
  freeze is gone).
  Tool tiers (040): `tool_tier` (read-only; `set_tool_tier(n)` raises
  it and adds each new `ToolTier`'s damage bonus and range factor) and
  `has_tool_effect(effect)`; `tool_effect_tier(effect)` is the highest
  owned tier with that effect, whose numbers the effect reads (burn
  damage, ticks and tick, splash radius, light range, double-shot
  rhythm, pierce reach and width, glow time, reach and brightness are
  `ToolTier` exports, set in `leo.tres` / `nela.tres` and checked by the
  validator). `on_attack_hit(target, damage)` applies the tier effects
  (`Burn.ignite(mob, tier)`, `Burn.splash`, `GlowMark.light(mob, tier)`);
  the Double Sling's second pebble and the Glow Sling's pierce live in
  `_shoot()` and `PebbleShot`. `tier_of_recipe(id)` tells CraftingManager
  which tier a recipe makes. The definition's `companion_` reach and cooldown, and
  each tier's `companion_range_factor`, are read for the companion
  role.
- **Signature move:** `use_signature_move(aim)` performs the hero's
  `SignatureMove` (data on the definition) in either role; the role only
  decides when and where. The player's hero aims at
  `PointerCommands.ground_under_mouse()`; the companion uses the move
  from its `_role_step` once `HeroSignatureMove.best_aim()` would hit
  `signature_move_mobs` (2). `can_use_signature_move()` (has one, up, cooldown over)
  is also what lights the HUD's Space slot, with
  `get_signature_move_cooldown_ratio()`. The move breaks off a gather, an
  attack in its wind-up and work. While `is_using_signature_move()`,
  `is_attack_ready()` is false, `start_gather` refuses and `work_site`
  waits, so nothing plays over it. Its hits land together at the attack
  clip's contact frame, around the hero; a `thrown` move leaves the hand
  then and hits where its `StarShot` comes down (`center_for(aim)`, within
  the attack reach). Each goes through `HeroHits.strike()` and then
  `Mob.knock_back(from, strength)`, and a move with `slow_seconds` calls
  `Mob.slow(factor, seconds)` (a `Slow` on the mob; the strongest of it
  and the torches' slow counts, and the Moon-Eater ignores it). The spin is
  `CharacterVisual.spin(turns, seconds)`, which turns the model and not
  the facing.
- **Progress:** each role calls `_setup_progress()` once; on
  ProgressionManager's raw `level_up`, Hero applies the stat bumps and
  then emits `leveled(level)`. PerkManager listens to `leveled`
  (`PerkManager.watch(hero)`), so the picker opens after the new HP shows,
  whatever order the autoloads connected in.
- **Gathering and queries:** `start_gather(node)`, `cancel_gather()`,
  `is_gathering()`, `gather_target()`, the `gather_finished(node)` signal,
  and `nearest_mob(within)`. The node-radius fallback is 0.4.
- **Look:** every frame (`_process`, in both roles) Hero picks what its
  head turns toward with `HeadLook.pick`: the attack target while
  fighting, the work target while gathering, building or repairing,
  the nearest mob within 6 m while idle at night, otherwise the other
  hero now and then (`HeadLook.Glance`). It hands the pick to its visual
  (`CharacterVisual.set_look_focus(node)`), whose `CharacterLook` drives
  a `HeadLookModifier` (a `SkeletonModifier3D` on the skeleton, heroes
  only via `HeroBody`) that turns the chest and head, eased, capped at
  60° and blended out during `hit`, `death`, `getup` and a standing
  `cheer`. `CharacterVisual` composes its hero parts, each in its own
  script: the look (`CharacterLook`), the spring chains
  (`SpringChainModifier`), the face (`CharacterFace`), the idle fidgets
  (`CharacterFidgets`) and the hit-stop (`CharacterHitStop`); its own
  calls and test hooks stay on the visual.
- **Role hooks** (the role overrides them): `_role_step` (the role's
  part of the shared frame), `_show_hurt`, `_on_down_changed`,
  `_show_attack`, `_swing`, `_show_level_up`, `_on_gather_started`, and
  for the look `_fight_target` (the player's hero adds its attack
  command's target). The look's work target is Hero's: the site marked
  this frame, else the node being gathered.

**The player's hero** (`player_controller.gd`) adds input, the pointer
commands (`command_move/attack/gather/campfire/repair/build`,
`stop_commands()`, `has_command()`, `is_building()`; the hit-stop,
the wind-up and the x1.4 reach re-check are Hero's now), choosing and
walking to a build or repair site (Hero works it; out of wood, the
command ends and the hero stands idle), auto-attack scanning, and in its `_role_step` the acceleration,
friction and play-area limit, and the hero's actions (`try_place_torch()`,
`try_eat_berries()`, `try_use_bandage()`, `try_feed_lantern()`). It
answers whether three of them work now: `can_place_torch()` (a torch,
not mid-gather), `can_eat()` (hurt, with a Berry Snack or two berries)
and `can_bandage()` (a bandage, the companion in reach and
`needs_bandage()`). The actions refuse exactly when the answer is no,
and the HUD's torch, eat and bandage slots light from the same answers
(they keep showing the stash's counts). Down, it takes no input or
commands, and crafting and build mode close and stay shut
(`Party.is_player_down()`). `command_rescue(companion)` walks over to a
downed companion; standing beside them without a command helps too, and
holds auto-attack and auto-build back meanwhile.

**The companion** (`Companion`, `companion_controller.gd`) adds the task
AI (`set_task(Companion.Task.…)`, run from its `_role_step`; its Repair
task walks to waiting blueprints first, then to the most damaged
building, and Hero works them; it checks for wood, and for a mob in
reach, before it chooses a building, and guards the camp when the wood
runs out mid-repair; on Guard it fights what is in reach, runs out to a
bunch of mobs when the signature move is ready and no mob is at the
campfire (`HeroSignatureMove.bunch_near`, looked for ten times a
second), and otherwise goes for the mob nearest
the campfire, a leash measured from the fire to the mob and not to the
companion), its nav walker with the stuck
watchdog and the quick sparkle hit. While the player's hero can be
rescued, the rescue comes before its task, which it keeps
(`_tick_rescue`); getting no closer for 2.5 s, it climbs over what is in
the way. Its sparkle hit lands at the contact frame too.

**Rescue** (`game/scripts/characters/rescue.gd`, one node Main adds to the
camp) holds the rules of being down: who can still be rescued tonight
(`can_rescue(hero)`), a rescue's `progress(hero)`, the countdown
(`seconds_left()`), and the dawn that gets downed heroes up and gives the
rescues back (on `dawn_started`, so before the autosave). It measures
only that the other hero is beside them; each role walks its own hero
there, asking `Rescue.target_of(self)` and `Rescue.helping(self)`. When
no rescue can come it emits `lost(reason)`, and GameManager ends the run
(`loss_hero`). The HUD's `RescuePlate` draws it. Nothing of it is saved:
the autosave comes at dawn, when nobody is down and no rescue is used.

**Party** (`game/scripts/characters/party.gd`, static) answers who is who
in the running camp: `Party.player_hero()`, `Party.companion()`,
`Party.other(hero)`, `Party.heroes()` and `Party.role_of(hero)`
(`Party.PLAYER`, `Party.COMPANION` or `&""`). Use it instead of the
`"player"` / `"companions"` group names; the older group lookups move to
it as they are touched.

### Style rules (see `coding-standards.md` for the full list)

- Static typing where it does not fight the language: `func foo(x: int) -> bool:`.
- snake_case for variables, functions, files.
- PascalCase for class names, scene names, custom resource classes.
- Avoid `_process` work unless needed; prefer signals and timers.

## E. Data-driven resources

Custom resource classes act as typed configuration. The recommended
pattern is to declare a `class_name` on a script extending `Resource` and
then create `.tres` instances under `game/resources/`.

### Sketches

```gdscript
# game/scripts/resources/resource_definitions.gd
class_name ResourceDefinition
extends Resource

@export var id: StringName
@export var display_name: String
@export var description: String
@export var icon: Texture2D
@export var rarity: int = 1
@export var max_stack: int = 99
```

```gdscript
# game/scripts/buildings/building_definition.gd
class_name BuildingDefinition
extends Resource

@export var id: StringName
@export var display_name: String
@export var scene: PackedScene
@export var cost: Dictionary  # { "wood": 4, "stone": 2 } keyed by ResourceDefinition.id
@export var max_hp: int = 50
@export var needs_camp_rank: int = 1        # BuildOffer
@export var one_at_a_time: bool = false
@export var in_build_bar: bool = true       # off for one that only an upgrade makes
@export var upgrades: Array[UpgradeOption]  # becomes, cost, needs_camp_rank, effect
@export var snap_family: StringName         # lines up end to end with its family (FenceSnap)
@export var draws_lines: bool = false       # a drag places a row (FenceLine)
```

```gdscript
# game/scripts/crafting/crafting_recipe.gd
class_name CraftingRecipe
extends Resource

@export var id: StringName
@export var display_name: String
@export var inputs: Dictionary
@export var output_id: StringName
@export var output_count: int = 1
@export var craft_time_seconds: float = 1.0
@export var xp_award: int = 5
```

```gdscript
# game/scripts/mobs/mob_definition.gd
class_name MobDefinition
extends Resource

@export var id: StringName
@export var display_name: String
@export var scene: PackedScene
@export var max_hp: int = 10
@export var move_speed: float = 3.0
@export var attack_damage: int = 2
@export var building_damage_multiplier: float = 1.0
@export var campfire_damage_multiplier: float = 1.0
@export var xp_reward: int = 5
@export var drop_item: StringName
@export var drop_chance: float = 0.0
```

```gdscript
# game/scripts/progression/character_stats.gd
class_name CharacterStatsDefinition
extends Resource

@export var base_health: int = 50
@export var base_attack: int = 5
@export var base_move_speed: float = 4.0
@export var xp_table: PackedInt32Array  # threshold per level
```

```gdscript
# game/scripts/progression/perk_definition.gd (feature 039; data in
# game/resources/perks/*.tres, dealt and applied by PerkManager)
class_name PerkDefinition
extends Resource

@export var id: StringName
@export var pool: StringName         # shared, leo, nela or sibling
@export var effect_kind: StringName  # stat_mult, flag or on_hit
@export var stat: StringName         # for stat_mult (one of STATS)
@export var value: float
@export var stacks: bool = false
@export var player_only: bool = false  # never dealt to the companion
```

Perk effects are read where they apply, through `PerkManager`
(`multiplier(character, stat)`, `has_flag(...)`, `flag_count(...)`,
`on_hit_perks(...)`),
and every hero hit and damage taken goes through `HeroHits`
(`game/scripts/characters/hero_hits.gd`).

For Phase 0 **only the script declarations are introduced as stubs** if
needed at all. The actual `.tres` assets are created in later phases as
features are built.

## F. Event / signal architecture

Signals are the default cross-system communication channel. Direct method
calls on autoloads are fine for actions (&ldquo;spend 5 wood&rdquo;);
state changes are announced via signals.

Initial signal vocabulary (declared on the relevant autoload or scene):

| Signal name              | Emitted by           | Payload (suggested)              |
|--------------------------|----------------------|-----------------------------------|
| `resource_changed`       | `ResourceManager`    | `(id: StringName, new_value: int)`|
| `day_started`            | `TimeManager`        | `(day_number: int)`               |
| `night_started`          | `TimeManager`        | `(day_number: int)`               |
| `sunset_warning`         | `TimeManager`        | `(seconds_until_night: float)`    |
| `base_damaged`           | `BaseCore`           | `(new_hp: int)`                   |
| `building_placed`        | `BuildManager`       | `(building_node: Node3D)` (a blueprint since 044) |
| `building_completed`     | `BuildManager`       | `(building_node: Node3D)`         |
| `building_upgraded`      | `BuildManager`       | `(building: Node)`, the new building, which stands in the old one's place |
| `building_moved`, `building_removed` | `BuildManager` | `(building: Node)`; the paths are baked again on both |
| `choice_refused`         | `BuildManager`       | `(definition: BuildingDefinition, reason: String)` |
| `rank_raised`            | `BaseCore`           | `(rank: int)`                     |
| `wave_started`           | `MobSpawner`         | `(night_number: int, mob_count: int)` |
| `push_warned`            | `MobSpawner`         | `(points: Array[Vector3], seconds: float)` |
| `mob_spawned`            | `MobSpawner`         | `(mob: Node3D, definition: MobDefinition)` |
| `mob_defeated`           | `MobController`      | `(mob_node: Node3D)`              |
| `xp_gained`              | `ProgressionManager` | `(character: Node, amount: int)`  |
| `level_up`               | `ProgressionManager` | `(character: Node, new_level: int)`|
| `perk_taken`             | `PerkManager`        | `(character: Node, perk: PerkDefinition)`|
| `companion_task_changed` | `CompanionController`| `(companion: Node, task: int)`    |
| `health_changed`         | `Hero`               | `(current_hp: int, max_hp: int)`  |
| `down_changed`           | `Hero`               | `(is_down: bool)`                 |
| `leveled`                | `Hero`               | `(level: int)`, after the stat bumps |
| `gather_finished`        | `Hero`               | `(node: ResourceNode)`            |

Signal names use snake_case and are documented in the script that emits
them.

## G. State machines

Use simple, explicit states. A `State` enum + a `current_state` variable +
a `match` block in `_physics_process` covers the prototype. We do not need
a node-based state machine framework yet.

### Player states

The player's hero has no state enum: it has a pointer **command**
(`NONE`, `MOVE`, `ATTACK`, `GATHER`, `CAMPFIRE`, `REPAIR`, `BUILD`) and,
apart from it, Hero's gathering and down flags. Outside code asks through
`has_command()`, `is_attacking()`, `is_building()`, `is_gathering()` and
`is_down()`, never by the command's number. Its `is_attacking()` is
Hero's (the cooldown after an attack) or an attack command.

### Companion states

The companion's states are its tasks, `Companion.Task`: `IDLE`,
`FOLLOW_PLAYER`, `GUARD_BASE`, `GATHER_NEAREST` and `REPAIR` (which builds
blueprints too). Set them by name (`set_task(Companion.Task.GUARD_BASE)`),
never by number.

### Mob states

```
spawning
moving_to_target
attacking
dying
```

### Game time states

```
day
sunset
night
dawn
```

Each transition is a single function call (`_change_state(NEW_STATE)`)
that runs an exit hook for the old state, sets `current_state`, then runs
an enter hook for the new state. No framework needed.

## H. Save / load architecture

The run save (`user://save.json`) holds one run in progress. It is
written at every dawn and offered as Continue on the title screen; a won
or lost run deletes it, and a new run replaces it. Built by the run
lifecycle spec (`.scratch/run-lifecycle/`).

### Saving systems

A **saving system** is any module that holds run state. It has three
methods:

- `save_state() -> Dictionary`: its own keys, at their place in the
  save file;
- `load_state(data: Dictionary)`: takes the whole save, reads its own
  keys and tolerates missing ones (an older save gets fresh values);
- `reset()`: back to a fresh run.

The saving systems, and what each saves:

| Saving system | Saves |
|---------------|-------|
| `TimeManager` | `"day"` |
| `GameManager` (the run's stats) | `"stats"`, `"loot_misses"` (the shard pity counter) |
| `ResourceManager` | `"inventory"` |
| `ProgressionManager` | each hero's `"xp"` |
| `PerkManager` | each hero's `"perks"`; the reset zeroes the perk clock and reshuffles the deal |
| `CraftingManager` | nothing; the reset clears the craft in progress |
| `Announcements` | `"met_mobs"`: the mob kinds met this run (their ids), so a Continue does not introduce them again; an old save without it loads as none met |
| `BaseCore` (the campfire) | `"campfire"`: HP and the camp rank (an old save without a rank loads as rank 3) |
| `BuildingSaves` | `"buildings"`: each building or blueprint's type, place, HP, construction progress and paid cost (`Building.save_entry` / `Building.rebuild`) |
| `TorchSaves` | `"torches"`: the Ember Heart torches still burning, with their dawns left and radius (`Torch.save_entry` / `Torch.rebuild`) |
| `MoonLantern` | `"lantern"`: its shards |
| `Hero` (both heroes) | each hero's tool `"tier"` (an int; an old `"signature": true` loads as tier 1); the companion also saves its `"task"`. The reset restores the base stats, gets a downed hero up without `down_changed`, and registers it with ProgressionManager again |

- **Hero entries are shared.** A hero's keys sit under `"player"` and
  `"sibling"` (`Party.SAVE_KEYS`), and several systems write there.
  `RunSession.merge_state` merges them key by key.
- **Spawned objects are rebuilt by their own module.** Buildings,
  blueprints and torches are listed by `BuildingSaves` / `TorchSaves`,
  which own their legacy fallbacks: a missing `"paid"` in
  `Building.rebuild`, and the old `"stick"` / `"slingshot"` signature
  names in `Hero.LEGACY_SIGNATURE_KEYS`. The old party-less saves are
  Leo with Nela (`GameManager.party_of`). An entry missing its
  position is skipped.
- **Objects refresh themselves.** Each one refreshes its own HP bar after
  it loads; nothing outside calls a private refresh or reads a meta.
- **Not saved:** resource nodes and pickups (they reset), plain torches
  (they burn out at the dawn the save is made on), trap snaps, build
  mode.

A new piece of run state is saved, loaded and reset in the module that
owns it. If that module is not yet a saving system, add it to the
session's list.

### The run session and the run config

`RunSession` (an autoload, last in the list) is the one entry point for
a run's lifecycle:

- `config`: the run config of the run in play, or of the last run once
  it has ended (Again, `GameManager.start_run()`, replays it with
  `again()`). It never changes during a run.
- `draft`: the next run's config while it is set up. The title builds it
  (`RunConfig.for_chapter(n)` or `for_endless()`, through
  `GameManager.open_hero_select`), and hero select adds the party and
  the starting perk (`GameManager.begin_chapter`).
- `start(config, open_scene)`: resets every saving system, deletes any
  save and opens the gameplay scene, which starts the clock at day 1.
- `continue_from(data, seeds, open_scene)`: builds the config from the
  save (`RunConfig.from_save`) before any saving system loads, takes the
  other seeds, the auto-pick time and the omen override from `seeds`, resets, then keeps `data` (from
  `SaveManager.load_save` or `parse`) waiting for the gameplay scene.
- `reset(config)`: every saving system back to a fresh run of `config`
  (the current one when null). It also leaves build mode, which is not
  run state, and applies the config's seeds and auto-pick time.
- `forget_last_run()`: back to a fresh Chapter 1 run of Leo with Nela,
  for both `config` and `draft` (smoke does this between scenarios).
- `snapshot()`: the run as plain data, for the save file: the config's
  keys (`RunConfig.write_save`), then every saving system's. It is `{}`
  when there is no camp to save. `save_now()` writes it.
- `restore_finished`: a continued run is fully back. The perk top-up
  (dealing the cards a level-up still owes) listens here.
  `is_restoring()` is true while the systems load, so replayed level-ups
  skip the fanfare and deal no card.
- **The dawn autosave:** the session saves on `TimeManager.dawn_settled`,
  which fires right after every `dawn_started` handler has run (the win
  check, the companion waking, torches burning out, the night's XP). It
  also deletes the save when a run ends.

A `RunConfig` (`game/scripts/core/run_config.gd`, a `RefCounted`) is
what a run starts from: the hero and companion (`set_party`, `hero()`,
`companion()`), the chapter and the endless flag, the nights to win, the
seeds of the perk deal, the loot rolls, the pushes' sides, the day
chest and the omens (`perk_seed`, `loot_seed`, `wave_seed`,
`chest_seed`, `omen_seed`), the starting perk, the perk auto-pick time
and `omen_override` (tests and the balance sim: one omen for every omen
night, or `NO_OMEN`).

- **Builders:** `RunConfig.for_chapter(n)` (nights to win from
  `CHAPTER_NIGHTS`: 3 for Chapter 1, 7 for Chapter 2) and
  `for_endless()` (Chapter 2's nights and moon rows with the endless
  flag, and no Moon-Eater). `again()` keeps the chapter, mode, nights, party, starting perk
  and auto-pick time, with fresh seeds and a fresh day chest roll.
- **The run's rules:** the systems ask the config, never the game
  manager: `has_moon_eater()`, `is_moon_eater_night(night)` (the mob
  spawner), `omen_on(night)` (null for none; `RunSession.omen_tonight()`
  is tonight's, which the morning banner asks for). For what it does,
  the spawner asks `omen_effects(night)`, and the torches and the
  lighting `RunSession.omen_effects(phase)`: never null, on a plain
  night `Omens.plain()`, whose numbers change nothing,
  `dawn_wins(night)` (the win check; never in endless),
  `nights_past_story(night)` (endless scaling), `lantern_starts_full()`
  and `has_moon_lantern()` (the Moon Lantern) and `plays_intro()`. A run
  at the Lakeshore belongs to no chapter (`NO_CHAPTER`), so whatever asks
  for the chapter does not answer to it.
- **The day chest:** `roll_day_chest(chance)` rolls `day_chest_day`
  from `chest_seed` (`DAY_CHEST_CHANCE`, 50%; 0 means no chest), once,
  when the config is built.
- **Save:** it is not a saving system: the run session writes its keys
  (`write_save`: `"campsite"`, `"chapter"`, `"nights_to_win"`, `"endless"`, `"party"`,
  `"day_chest_day"`, `"omen_seed"`) and reads them back (`RunConfig.from_save`, which
  infers the chapter from the run length when `"chapter"` is missing).
  A save without a campsite is in Hollow Wood; one naming a campsite there
  is not is unreadable (`SaveManager.parse`). The other seeds are not saved. A save without an omen seed gets one
  made from the save itself, so loading it again gives the same omens;
  the next autosave keeps it.

A test that passes the same config replays the same deals, drops and
push sides.
`RunOutcome` (`game/scripts/core/run_outcome.gd`) is how a run ended, as
the profile hears it: the config, whether it was won, the night it ended
on and a copy of the run's stats (see "Profile").

### The restore order

`RunSession.saving_systems()` declares the order, and `restore_pending`
(called by `GameManager.on_game_scene_ready` once the gameplay scene is
up) loads each system in it:

1. `TimeManager`, then `GameManager`'s run stats;
2. `ResourceManager`;
3. `ProgressionManager` (it replays the level-ups quietly);
4. `PerkManager`, then `CraftingManager`;
5. `Announcements` (the mob kinds met), before any mob arrives;
6. the world: the campfire, the buildings and blueprints, the torches,
   the Moon Lantern;
7. the heroes: the player's hero, then the companion.

Then the clock starts at the morning after the saved day, and
`restore_finished` follows once the scene's `run_started` has gone out.
Nothing depends on the order of autoloads in the project file or on a
deferred call happening to come last.

### The save file

`SaveManager` knows nothing of what is in a run. It holds:

- the path (`set_save_path` lets tests write elsewhere) and `VERSION`
  (2);
- `serialize` and `write`, which stamp the version and write JSON;
- `load_save` and `parse`, which reject a damaged file, another version
  or one missing a required key; Continue is then hidden, never
  half-loaded;
- `delete_save`.

`SaveManager` and `ProfileFileStore` read, write and remove their files
through `SafeFile` (`game/scripts/utilities/safe_file.gd`): a write goes
to `<path>.new`, which replaces the file only once it is complete, so a
crash or a full disk mid-write keeps the old save and profile.

The version changes only when an old save can no longer be read the old
way. Keys added since version 2 are optional, so older saves still load.
`game/tests/fixtures/save_v2_day1.json`, a save from before the run
session, must continue with every field intact (smoke).

### Profile

The run save holds one run; the **profile** holds what a player keeps
across runs (story beats seen, chapters won, records, badges and their
totals, journal pages and unlocks). It is the `Profile` autoload
(`game/scripts/core/profile.gd`) on its own file, `user://profile.json`,
which a run ending never deletes.

- **Verbs:** callers read and write only through its verbs; the keys
  and the raw key access are private. Pages: `find_page(id)` (true when
  new; emits `page_found`), `is_page_found`. Story beats: `mark_seen`,
  `has_seen`, `forget_seen`. Picks: `record_hero_pick` /
  `last_hero_pick`, `record_starting_perk_pick` / `starting_perk_pick`,
  `record_outfit_pick(hero, id)` / `outfit_pick(hero)`,
  `record_tent_pick` / `tent_pick`. Chapters: `record_chapter_won`,
  `is_chapter_won`, `has_beaten_chapter`, `is_chapter_unlocked`. Endless: `record_endless`,
  `endless_best_night`, `endless_best_hero`, `is_endless_unlocked`.
  Badges: `is_badge_earned`, `stat_total`, `has_won_with`, and the
  test-only `grant_badge_for_tests(id)`. Plus `delete` and `reload`.
- **What the run tells it:** two things. During play a stat was
  recorded: `GameManager` calls `record_stat(stat, amount, run,
  run_stats)` only while a run is playing and not restoring, and the
  profile adds to the stat's total and earns every badge met. At the
  end, `GameManager._end_run` calls `record_run_end(RunOutcome)` before
  it emits `run_ended`: it records the chapter won and the hero won with
  (a won run) and the endless record (an endless run), earns the badges,
  win badges included, and returns a `RunOutcome.Result`
  (`record_beaten`, and `unlocked`: `&"chapter_2"` and/or `&"endless"`).
  `GameManager.run_end` keeps that result for the end screen ("New
  record!"). The profile never reads the game manager, the run session
  or the time of day.
- **Storage adapters:** the keys sit behind a store, the profile's one
  seam, duck-typed (`exists`, `read`, `write`, `remove`, `where`):
  `ProfileFileStore` (`game/scripts/core/profile_file_store.gd`;
  `set_path(path, old_story_path)`; the game and smoke), which alone
  reads the old `story.cfg` for the import, and `ProfileMemoryStore`
  (`profile_memory_store.gd`; `use_memory()`; unit tests). Both hold the
  same JSON text, so a value reads back the same from either.
  `game/tests/fixtures/profile_before_verbs.json` guards the file format
  byte for byte.
- **Keys:** strings with a dotted owner prefix (`story.`, `chapters.`,
  `endless.`, `badges.`, `totals.`, `heroes.`, `journal.`, `perks.`,
  `cosmetics.`); values are JSON-friendly. A new kind of progress adds a
  verb and keys rather than a new store.
- **Bad files:** a missing or corrupt file loads as empty and is
  rewritten on the next write.
- **Chapters and Endless:** winning Chapter 1 sets
  `chapters.c2.unlocked`, which `is_chapter_unlocked(2)` reads for the
  title's lock. Endless opens on the title once Chapter 2 is won, or,
  for a profile that never recorded that win, once the true ending
  (`ending.c2`) was seen (`is_endless_unlocked`).
  `unlock_all_chapters` (debug builds, the `playtest` feature tag that
  both export presets carry; the validator checks it) opens every
  chapter; tests clear it. Hero select opens on
  `GameManager.last_hero_pick()`.
- **Endless record:** `record_endless(night, hero)` keeps the furthest
  night and its hero (an equal night is not a record) and logs
  `endless_record`; `EndlessRecord.best_text()`
  (`game/scripts/meta/endless_record.gd`) is the line the title and end
  screen show.
- **Delete profile:** the pause menu's Delete profile button asks
  through a ConfirmationDialog that says plainly it erases all progress
  (chapters, badges, journal pages, cosmetics, the starting perk, the
  endless record, the story seen), then calls `delete()`.
- **The old `story.cfg`:** imported once, when a profile that has never
  been created loads. Seen beats are copied, and a seen `intro.c2` or
  `ending.c2` sets `chapters.c2.unlocked`. The import note survives
  `delete`, so it never runs twice; `story.cfg` stays on disk, unused.
- **Not here:** device settings (audio, look, auto-attack) stay in
  `user://settings.cfg`, so deleting a profile never resets them.

### Camp Badges

Milestones the profile keeps for good. Each is a
`BadgeDefinition` `.tres` in `game/resources/badges/` (icon, name,
how-to-earn text, and a condition: `run_stat`, `total`, `win` or
`win_each_hero`). `Badges` (`game/scripts/meta/badges.gd`) is a static
module, not an autoload: `definitions()`, `get_badge(id)`,
`total_stats()` (the stats a `total` badge counts) and the pure rule
`Badges.is_met(badge, Badges.Facts)`. `Facts` holds the run's stats and
chapter, whether it was won (false during play), the totals across runs,
the heroes won with and the roster.

The profile is the one place a badge is earned: it builds the facts in
`record_stat` and `record_run_end`, keeps earned badges as
`badges.<id>`, logs `badge_earned id=<id>` and emits
`Profile.badge_earned(badge)` once per badge. `Announcements` toasts it; the end
screen lists the badges the run earned, since the win badges come after
the run has ended and the paused HUD sits under the end screen. Totals
(`totals.<stat>`) and the heroes won with (`heroes.won.<id>`) are the
profile's own keys. The run stats some badges need are
`gremlins_caught`, `fire_low_pct` (the fire's lowest HP, in %) and
`lantern_lit`.

### Journal, scrapbook and unlocks

What the profile unlocks. Each is a small
static class over the profile's verbs, with no autoload and no run
state, so Delete profile resets it and a run never saves it.

- **Journal pages:** `JournalPage` `.tres` in
  `game/resources/story/journal/` (file order is journal order). A dawn
  page names its note line (`note_id`) and reads the text, face and
  sketch from it; a badge page names its `badge`. `Journal`
  (`game/scripts/meta/journal.gd`) keeps found pages through
  `Profile.find_page`: dawn pages are found by the run's own dawn
  (`GameManager` calls `find_notes_on`, then hands the beat to the HUD
  through `dawn_beat_played`, so no HUD is needed), a badge page reads as found while its badge is
  earned, and `next_chest_page()` is what a day chest holds.
- **The day chest:** `RunConfig` rolls `day_chest_day`
  (`RunConfig.DAY_CHEST_CHANCE`, 50%, else 0), and the run save keeps
  it with the config, so Continue never rolls again; on that day
  `DayChest.place` (`game/scripts/world/day_chest.gd`) puts it beside a
  lane at the map edge and `GameManager.day_chest_placed` tells
  `Announcements`, which hands the banner and toasts the page on `DayChest.opened`. It reuses the Storage Crate model
  until there's art.
- **The scrapbook:** `Scrapbook` (`game/scripts/ui/scrapbook.gd`,
  `scenes/ui/Scrapbook.tscn`), an overlay the title adds over itself;
  tabs are added with `add_tab(name, page)`. Badges is its own grid;
  Journal is `JournalBook` (`game/scripts/ui/journal_book.gd`).
- **Cosmetic tints:** `Cosmetics` (`game/scripts/meta/cosmetics.gd`)
  lists outfit and tent tints with the badge that unlocks each, and
  keeps the picks through `Profile.record_outfit_pick` and
  `record_tent_pick`. A
  pick whose badge is gone reads as the default. The tint goes through
  `Stylize`'s `style_tint`, on the hero's outfit mesh only
  (`HeroDefinition.outfit_mesh`, via `CharacterVisual`) and on the node
  in group `tent`. Hero select shows the swatches as an `OutfitRow`
  (`game/scripts/ui/outfit_row.gd`), left out until a badge unlocks a
  look (`OutfitRow.is_wanted`); a pick retints the stage's hero or tent
  (`HeroStage.set_outfit_tint` / `set_tent_tint`).
- **Starting perks:** `StartingPerks`
  (`game/scripts/meta/starting_perks.gd`) lists the shared perk cards
  a run may start with and their badges, and keeps the pick through
  `Profile.record_starting_perk_pick`; hero select's `StartingPerkRow`
  (`game/scripts/ui/starting_perk_row.gd`) picks it.
  `RunConfig.starting_perk` carries it; `GameManager`
  hands it to `PerkManager.take_starting` when a new run's scene is
  ready (never on Continue), and the run save keeps it with the hero's
  perks.
- **Buildings:** `BuildingUnlocks`
  (`game/scripts/meta/building_unlocks.gd`) lists the buildings a chapter
  or a badge opens and asks the profile (`has_beaten_chapter`,
  `is_badge_earned`) each time; nothing is stored.
  `BuildManager.get_known_definitions()`, the build bar's list, leaves
  out those not open, and `get_all_definitions()` has every one (the
  warm-up shows them all). `told_by(badge)` is what the scrapbook card
  and the toast say. A new unlocked building is one line in the list;
  `one_at_a_time` in its data makes `BuildOffer` refuse a second.
- **Berry Planter:** a building that, once built, has a `BerryPatch`
  (`game/scripts/resources/berry_patch.gd`), a `ResourceNode` that fills
  up, so both heroes gather from it as from any other. A building saves
  more than the shared line by overriding `save_entry()` and
  `_load_entry()`. What is given back goes through
  `ResourceManager.refund()`, which does not count as gathered.

## I. Testing strategy

Detailed plan in
[`docs/testing/test-strategy.md`](../testing/test-strategy.md). Summary:

- Most early testing is manual smoke testing: open the project, run the
  main scene, verify the checklist.
- Manual playtest checklists live in the `.scratch/` specs and tickets
  (`ready-for-human` ones for hand play).
- Data validation checks ensure required `.tres` files have valid IDs and
  references (later).
- Script-level unit tests run in the unit pass
  (`game/tests/unit/unit_run.tscn`, every `tests/unit/test_*.gd`), which
  `tools/check.sh` runs after the validator and before smoke.

## J. Performance guardrails

- Keep mob counts in tens, not thousands, until profiled.
- Pool mobs when wave counts climb (later phase).
- Avoid per-frame allocations in hot paths (mob `_physics_process`).
- Avoid `find_node` / dynamic path resolution in hot loops.
- Use `@onready` references and exported scene references instead.
- If GDScript becomes a real bottleneck, move the offending subsystem
  behind a service interface so it can be replaced with `GDExtension` (C++)
  later without rewriting game logic.

## K. Folder ownership cheat sheet

| Path                          | Owner concept                                  |
|-------------------------------|-------------------------------------------------|
| `game/scenes/main/`           | App entry point.                                |
| `game/scenes/world/`          | World / map content.                            |
| `game/scenes/player/`         | Player scenes.                                  |
| `game/scenes/companions/`     | Companion scenes.                               |
| `game/scenes/mobs/`           | Mob scenes.                                     |
| `game/scenes/base/`           | Base core / campsite hub scenes.                |
| `game/scenes/buildings/`      | Buildable structures.                           |
| `game/scenes/resources/`      | Resource nodes in world.                        |
| `game/scenes/ui/`             | HUD, menus, overlays.                           |
| `game/scripts/core/`          | Autoloads and global services.                  |
| `game/scripts/game_loop/`     | Day/night and wave logic.                       |
| `game/scripts/player/`        | Player behavior.                                |
| `game/scripts/companions/`    | Companion behavior and task system.             |
| `game/scripts/mobs/`          | Mob behavior and spawner.                       |
| `game/scripts/base/`          | Base core, base health.                         |
| `game/scripts/buildings/`     | Building behavior and definitions.              |
| `game/scripts/resources/`     | Gathering and resource definitions.             |
| `game/scripts/crafting/`      | Recipes and crafting flow.                      |
| `game/scripts/progression/`   | XP, levels, character stats, perk cards.        |
| `game/scripts/ui/`            | UI controllers.                                 |
| `game/scripts/utilities/`     | Math, helpers, reusable bits.                   |
| `game/resources/`             | Data-driven `.tres` content.                    |
| `game/assets/placeholder/`    | Throwaway placeholder art / audio.              |
