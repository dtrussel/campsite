# Game design specification

> Companion document to
> [`docs/requirements/requirements.md`](../requirements/requirements.md). This
> file describes the game itself: loops, characters, systems, content.

## A. High-level pitch

Leo (7) and his little sister Nela must protect their campsite from the
shadows of the forest by gathering resources, crafting tools, building
defenses, giving the companion tasks, and surviving increasingly
dangerous nights. The shadows are not evil: they are lost things,
cold and drawn to the light (see [`story.md`](story.md)).

By day, the woods are cozy and inviting: birdsong, dappled light,
gatherable plants and rocks. At sunset, light fades and shadows lengthen.
At night, the trees press in and shapes move at the edge of vision. The
campfire is the heart of safety; everything is about keeping it lit and
your family alive until dawn.

The story (an adventure: mum is missing, the moon has gone dark, and the
kids must fill the old Moon Lantern again) is in [`story.md`](story.md):
the cast, the creatures' place in it, the named places and Mum's notes.

## B. Core gameplay loop

### Day

1. Wake up at camp.
2. Review base damage and resource stockpile.
3. Explore nearby woods.
4. Gather resources (wood, stone, berries, etc.).
5. Assign companions to tasks (gather, repair, scout, guard).
6. Craft items, tools, traps.
7. Build or repair defenses (fences, watch posts).
8. Prepare before sunset (top up health, stock arrows / supplies, position
   companions).

### Night

1. Mobs emerge from the forest.
2. The base comes under attack.
3. The player directly controls the boy.
4. Companions execute their assigned roles (guard, follow, support).
5. Defend the campfire / tent / base core.
6. Defeat mobs.
7. Earn XP and salvage / loot.
8. Survive until morning.

### Meta-progression

1. Level up characters with XP earned across day and night.
2. Unlock stronger buildings and crafting recipes.
3. Improve base layout (fence rings, choke points, watch posts).
4. Survive stronger nights (more mobs, new mob types).
5. Explore deeper forest areas (further from camp, higher reward / risk).

### Endless mode (feature 042)

"How long can you last?" An optional mode for players who finished the
story ([spec](../../.scratch/endless-mode/spec.md)).

- **Unlock:** the title shows **Endless** once Chapter 2 has been won
  (or, for an older profile that never recorded the win, once the true
  ending has been seen). It starts a Chapter 2 run (hero select reads "Endless: how long
  can you last by the campfire?") with no intro.
- **The nights never end:** dawn 7 is no win, and there is no Moon-Eater
  and no eyes at the treeline. It ends only when the campfire goes out
  or the hero is down and no rescue can come. Autosave and Continue work as in the
  chapters; the title shows "Endless - Night N" under Continue.
- **Shards:** the Moon Lantern starts lit, so Glow Shards go to Glow
  Lanterns and tool tiers.
- **Tougher nights:** wave sizes keep growing past their lists as in the
  chapters. On top of that, each night after 7 gives mobs **+10% HP**
  (`MobSpawner.strength_on`; an imp has 70 HP on night 9 against 59 on
  night 7),
  and turns one imp into a beast and one into a gremlin, so heavy and
  sneaky mobs make up a growing share of each wave (42% on night 10
  against 28% on night 7). There are no new mob types, and the story
  chapters are unchanged.
- **The record:** when an endless run ends, the night it ended on and
  the hero are kept in the profile (`endless.best_nights`,
  `endless.best_hero`) if it beats the best so far; an equal run is not
  a record. The end screen reads "You lasted to night N." and adds
  "New record!" or the best so far. The title shows the best under the
  Endless button ("Best: night 12 - Nela"). The record is local only.

![The title with the Endless button and its record](screenshots/endless-title.png)

![An endless run's end screen with a new record](screenshots/endless-new-record.png)

### Ranger's Journal and Camp Badges (feature 041)

A reason to play again: a **profile** that remembers what a player has
done across runs, tells Mum's story in journal pages, and unlocks small
things ([spec](../../.scratch/journal-badges/spec.md)). The profile
(`user://profile.json`) is never deleted when a run ends. Unlocks are
sideways (a chapter, tints) or small (one starting perk), so a new
player is never far behind.

- **Chapter 2 lock:** on the title, Chapter 2 "Into the Hollow" is
  locked ("Locked - win Chapter 1 first") until Chapter 1 is won. A
  player whose old `story.cfg` shows Chapter 2 already started or
  finished gets it unlocked on first launch, and debug builds and
  builds with the `playtest` feature tag open every chapter.
- **Last hero:** hero select opens on the hero picked last time, after
  a restart too.
- **Camp Badges:** 15 Scout-style milestones, earned once and kept for
  good, announced with a small "Badge earned: X!" toast. The end screen
  lists the badges the run earned, so the win badges, earned as the run
  ends, are seen there:

  | Badge | How to earn |
  |---|---|
  | First Night | Survive your first night. |
  | Night Owl | Survive 5 nights in one run. |
  | Fire Keeper | Win a run without the campfire ever dropping below half. |
  | Gremlin Catcher | Catch 10 Mushroom Gremlins in total. |
  | Builder | Build 50 buildings in total. |
  | Lantern Lighter | Light the Moon Lantern all the way. |
  | Chapter 1 | Win Chapter 1: The Dark Moon. |
  | Chapter 2 | Win Chapter 2: Into the Hollow. |
  | Both Heroes | Win a run as Leo and a run as Nela. |
  | Torch Bearer | Plant 5 torches in one run. |
  | Shard Seeker | Find 25 Glow Shards in total. |
  | Gatherer | Gather 500 resources in total. |
  | Crafter | Craft 20 things in total. |
  | Trapper | Snap 10 traps on monsters in total. |
  | Monster Chaser | Chase off 100 night monsters in total. |

  "In total" badges count across runs, a quit run included; they are
  checked live during play and again when a run ends.
- **Journal pages:** 12 short pages by Mum (the words are in
  [`story.md`](story.md), "Mum's journal"). The seven dawn notes are
  pages, found when their card plays. Three more come from the **day
  chest**: in half the runs a chest appears beside a lane at the map
  edge on one of the run's days (never two in a run, not even after
  Continue), with a banner; walking up opens it and finds the next
  page, and it fades at nightfall if no one opens it. The last two are
  given by badges (Gremlin Catcher, Lantern Lighter).
- **The scrapbook:** the title's **Journal** button opens it, with two
  tabs. **Badges** is a 5 &times; 3 grid: earned badges in colour,
  locked ones as brass silhouettes, each with how to earn it.
  **Journal** is a book (a placeholder frame until the team's art):
  the page list on the left (unfound pages show "? ? ?" and how
  they're found), the open page on the right with Mum's face, her
  words and the sketch.
- **Cosmetic tints:** badges unlock tints only (hats and capes wait for
  art), picked in a row under the goal on hero select. The row, and
  each of its Outfit and Tent groups, shows only once a badge has
  unlocked a look in it; locked swatches are dimmed, padlocked and name
  their badge, and a pick previews on the heroes and tent on stage. Outfits tint the hero's clothes,
  not the head or hair, one pick per hero: Ranger (default), Moss
  (First Night), Ember (Fire Keeper), Dusk (Night Owl), Moonlight
  (Lantern Lighter), Mushroom (Gremlin Catcher). Tent colours: Canvas
  (default), Berry (Builder), Pine (Chapter 1), Night Sky (Chapter 2),
  Sunrise (Both Heroes).
- **Starting perks:** once a badge unlocks one, hero select shows a
  "Start with:" row (None, or an unlocked card), and a new run starts
  with that perk card already taken (never added again on Continue):
  Quick Hands (Gatherer), Builder's Knack (Builder), Ember Heart
  (Torch Bearer). The row is hidden until one is unlocked.
- **Unlocked buildings:** winning Chapter 1 opens the **Scarecrow** for
  good, from the next run on, and winning Chapter 2 the **Camp Bell**.
  Until then they are not on the build bar; the scrapbook says on the
  badge what opens each. The end screen names what a
  run unlocked, and a building opened by a badge mid-run is told by toast
  and can be built at once. A run keeps one it has, whatever the profile
  says. The Gatherer badge opens the **Berry Planter**, beside Quick
  Hands.
- **Delete profile:** under the pause menu's settings, it asks for
  confirmation, saying plainly that it erases all progress, then
  forgets badges, pages, unlocks, records, picks and the story beats
  seen (Chapter 2 and Endless lock again, the intros play again). Audio, look and
  auto-attack settings are kept, and so is the run save.

![The title with Chapter 2 locked](screenshots/journal-title-chapter2-locked.png)

![The title with Chapter 2 unlocked](screenshots/journal-title-chapter2-unlocked.png)

![The scrapbook's Badges tab](screenshots/journal-scrapbook-badges.png)

![The scrapbook's Journal tab](screenshots/journal-scrapbook-journal.png)

## C. Player character &mdash; the Boy

**Identity:** brave but small. Fast and flexible. Resourceful rather than
overpowered. He can do everything (gather, craft, build, fight) at a
modest level; companions specialize.

### Initial stats (placeholder values)

| Stat            | Description                                         | Initial |
|-----------------|-----------------------------------------------------|---------|
| Health          | Damage he can take before being knocked down.       | 50      |
| Stamina         | Sprint / dodge resource. Regenerates over time.     | 100     |
| Courage         | Resists fear effects. Mob proximity reduces actions.| 50      |
| Build Speed     | How fast he places / repairs structures.            | 1.0     |
| Gather Speed    | How fast he harvests resource nodes.                | 1.0     |
| Attack Power    | Damage per swing of his small weapon.               | 5       |
| Crafting Skill  | Discount / speed bonus on crafting actions.         | 1.0     |

All numbers are placeholder until balancing.

### Level-up effects

- Every level grants a small flat boost to max HP and attack damage,
  and a perk card (see [J. XP and leveling](#j-xp-and-leveling)).
- The numbers live in a `CharacterStatsDefinition` per hero
  (`game/resources/progression/`, see the architecture doc).

## D. Companions

### Heroes and hero select (feature 034)

Before a run (after picking 3 or 7 nights) the player chooses a hero on
the "Choose your hero" screen. Today the heroes are **Leo** (a melee
stick-fighter: tough, hits hard, short reach) and **Nela** (a slinger:
shoots pebbles from range, less health). The hero not picked comes along
as the AI companion and takes tasks as described below. A hero plays the
same way in either role, and keeps their signature tool path (see
[Tool tiers](#tool-tiers-feature-040)): the Sturdy, Ember and Blaze
Sticks for Leo, the Slingshot, Double Sling and Glow Sling for Nela.
With more heroes, the
screen gets a second step to pick the companion. The autosave remembers
the party, so Continue skips the screen.

### Down and rescue (fun nights)

A hero at 0 HP is **down**, which by itself does not end the run. The
other hero gets them up by staying beside them for 3 s: up with 40% HP,
and safe from hits for 2 s.

- **The player's hero down:** the companion drops its task, runs over
  (climbing over fences if there is no way through), helps, and goes back
  to its task. The player gives no commands, crafts and builds nothing
  meanwhile, and sees the seconds left and the rescue's progress.
- **The companion down:** stand beside them, or right-click them.
- **Once a night for each hero**, given back at dawn. A Bandage gets the
  companion up at once and does not use the rescue up.
- **The run is lost** when both are down, when the player's hero goes
  down again after a rescue that night, or after 20 s in which no rescue
  started (the countdown stops while one is under way). A companion past
  their rescue stays down until dawn or a bandage.
- Mobs leave a downed hero alone. Hits do not interrupt a rescue; the
  rescuer going down does.
- Dawn gets anyone still down up at full health. A winning dawn wins with
  the hero down, and nobody loses to the countdown once the Moon-Eater is
  calmed.

The numbers are exported on `Rescue` (`game/scripts/characters/rescue.gd`).

Family members and pets form a small team around the boy. Each companion
has a clear role.

> **Superseded by the story (035, 043):** the companion is the other
> sibling. Mum is the missing parent, so there is no Parent companion,
> and there are no pets (the dog on Mum's sheet is concept flavour). The
> roles below are kept as the original design notes.

### Parent Companion

- Repairs and defends.
- Can calm scared characters (resets fear).
- Durable, slower.
- Strong in melee, weak at range.

### Sibling Companion

- Gathers and scouts.
- Faster, less durable.
- Can dash to evade mobs.

### Dog Companion

- Detects mobs early (alert radius around camp).
- Distracts and chases small mobs (taunts).
- Best scouting role.

### Cat Companion

- Stealthy scout.
- Finds rare resources (Glow Shards bonus chance).
- Avoids direct combat.

**For the first prototype, only two companions are implemented** &mdash;
recommended: **Sibling** (gather / scout focus) and **Dog** (guard /
distract focus). They cover the two most distinct task patterns.

## E. Companion task system

### Task types (full list)

- **Idle** &mdash; stand at last position.
- **Follow Player** &mdash; stay within X meters of the boy.
- **Gather Resource** &mdash; walk to the nearest matching resource node
  and harvest until full / depleted, then deposit at the base.
- **Guard Base** &mdash; stay near the campfire core and engage approaching
  mobs.
- **Repair Building** &mdash; find the lowest-HP damaged building and
  repair it.
- **Craft Item** &mdash; stand at a crafting station and produce queued
  items.
- **Scout Area** &mdash; patrol a defined point or sweep a radius and
  report sightings.
- **Support Combat** &mdash; assist the player&rsquo;s current target.

### Prototype subset

For the first prototype, implement only:

- **Follow Player**
- **Gather Resource**
- **Guard Base**

Other tasks are stubbed out in the data layer (so the UI can list them) but
not behaviorally implemented yet.

### Assignment UI (prototype)

- Select a companion with the mouse.
- Press a hotkey or click a HUD button to set their task.
- Display the current task above the companion or in the HUD panel.

## F. Resource system

*Playtest 1 (feature 044) cut the list from 10 raw resources to 6.*
Testers found 10 too many to keep track of. Fiber, Leaves, Resin and
Mushrooms are gone, and their recipes use the remaining six instead.
Pine trees give wood, and mushroom patches are now only scenery.

| Name        | Rarity   | Cap | Source | Uses |
|-------------|----------|-----|--------|------|
| Wood        | Common   | 20  | Trees and pines | Every building, torches, Feed the Fire, repairs, table crafts |
| Stone       | Common   | 20  | Rocks | Watch Post, Crate, Table, Reinforced Wall, both camp ranks, Reinforced Gate, Boulder Sling Post |
| Berries     | Common   | 20  | Berry bushes, the Berry Planter | Eat (R), Berry Snack, Bandage |
| Clay        | Uncommon | 20  | Clay pits in the NE and SW corners | Reinforced Wall, Berry Planter, camp rank 3, tier 3 tools, Reinforced Gate, Boulder Sling Post, Big Lantern |
| Scrap       | Rare     | 20  | Junk piles near the E and S spawn lanes | Trap, Lantern, Table, Scarecrow, Camp Bell, camp rank 3, every tool tier, Trap Refill, every upgrade but the fence's and the Boulder Sling Post's |
| Glow Shards | Rare     | 10  | Imps (12% chance per kill, and at least every 7th) and every bramble beast | Glow Lantern, Big Lantern, the Moon Lantern, tier 2 and 3 tools |

Each Storage Crate adds another cap's worth. The crafted items (Torch,
Berry Snack and Bandage) have no cap.

### Display

Each resource has:

- A display name (above).
- A short description (above).
- An icon (placeholder is a colored square per resource).
- A rarity tier (used for spawn weights and UI tinting).
- A stack size (used by storage UI).
- A list of initial uses (used by hint UI).

These are stored as `ResourceDefinition` `.tres` files; see the architecture doc.

### Gathering

- Resource nodes appear in the world (tree, rock, berry bush).
- Approaching and interacting (button-press) starts a short gather timer.
- On finish, the boy (or companion) gains N units of the matching resource.
- Nodes have a small respawn / regrowth timer.

## G. Building system

### Building catalog

| Building       | Purpose                                                      |
|----------------|--------------------------------------------------------------|
| Campfire Core  | Central base object; mobs target it; provides light radius.  |
| Wooden Fence   | Cheap barrier; blocks or slows mobs. 3 Wood.                 |
| Gate           | Closes a ring of fences: heroes walk through it, mobs must chew it down. 40 HP. 4 Wood. |
| Watch Post     | Elevated post; companions can guard from here. 5 Wood + 2 Stone. |
| Storage Crate  | *(019)* +20 stash cap per resource (caps start at 20). 4 Wood + 2 Stone. |
| Crafting Table | *(019)* A second crafting station with the heroes' tool tiers (040), Bandage and Trap Refill. 4 Wood + 2 Stone + 1 Scrap. |
| Reinforced Wall | *(019)* 150 HP, three times a fence. 3 Stone + 2 Clay + 1 Wood. |
| Snap Trap      | *(017)* Snaps the first imp on it: 15 damage (as much as an imp has), held 2.5 s; 5 snaps. 3 Wood + 1 Scrap. |
| Reinforced Gate | Upgrade of a Gate, from rank 2: 150 HP, and heroes walk through it as before. 2 Stone + 1 Clay + 1 Scrap on top of the Gate. |
| Wide Trap      | Upgrade of a Snap Trap, from rank 2: a snap catches the imp on it and the two nearest others within 1.5 m, and uses one of its 5 snaps. 2 Wood + 2 Scrap on top of the trap. |
| Glow Lantern   | *(017)* A torch that never burns out: slows imps within 5 m and burns them for 2 damage/s. 2 Glow Shards + 1 Scrap + 2 Wood. |
| Scarecrow      | Unlocked by winning Chapter 1; one at a time. Imps within 6 m go for it instead of the campfire until it falls, but still turn on a hero who comes close. Beasts treat it as any building; gremlins and the Moon-Eater ignore it. 80 HP. 6 Wood + 1 Scrap. |
| Berry Planter  | Unlocked by the Gatherer badge. Grows 2 Berries every 40 s, by day and by night, and holds 6; as many show on it. Either hero picks them as from a bush: what the stash has room for, the rest stay. A gremlin goes for one with berries before the stash and takes them all. A right-click picks first; with nothing to pick or a full stash, it repairs. 60 HP. 5 Wood + 2 Clay. |
| Camp Bell      | Unlocked by winning Chapter 2; one at a time. The player's hero rings it once a night, by night only (E beside it, or a right-click): mobs within 8 m are stunned for 3 s, but not the Moon-Eater. It glints while it can be rung and goes dull once it has been, until dawn. 80 HP. 5 Wood + 2 Scrap. |

### Prototype subset

- **Campfire Core** (pre-placed in the test world, not built).
- **Wooden Fence** (placeable by the player).
- **Watch Post** (placeable by the player, companions can be assigned).

### Camp rank

The camp grows through three ranks in a run. It starts at rank 1, never
drops, and is raised at the campfire's crafting panel, which lists only
the next rank.

| Rank | Recipe | Campfire | Opens |
|------|--------|----------|-------|
| 1 | &ndash; | 150 HP | Wooden Fence, Gate, Storage Crate, Crafting Table |
| 2 | Stone Ring | 175 HP, a ring of big stones | Reinforced Wall, Watch Post, Snap Trap, the unlocked buildings; upgrades of the Wooden Fence, Gate and Snap Trap |
| 3 | Stone Hearth | 225 HP, a ring of clay bricks | Glow Lantern; upgrades of the Watch Post, Reinforced Wall and Glow Lantern |

- Raising the rank finishes at once and heals the campfire fully, so it
  works only in the day and sunset phases. At night and dawn the recipe
  is listed with "By day only".
- A banner names the buildings and upgrades the new rank opened. It waits for a level-up's
  banner and a perk pick, and Continue does not show it again.
- The costs fit a stash of 20, without a Storage Crate. Torches and
  tools do not depend on the rank.
- A run saved before camp ranks goes on at rank 3 with its saved HP.

### Build mode

- The player toggles build mode with **B**, and with it the **build bar**
  along the bottom of the screen: a picture of each building, what it
  costs now (dimmed when it cannot be paid, what is short in red) and
  its number key (1&ndash;9, then 0; an eleventh is by click only). A
  click on a picture or its key chooses it. Above the pictures stand the
  chosen building's name and whether it can go where the ghost is. A
  building the camp rank does not open yet wears a padlock; choosing it
  says "Needs camp rank 2" and changes nothing. The
  bar steps aside for a long story card and is away during a perk pick.
- A &ldquo;ghost&rdquo; building follows the cursor.
- Green ghost = valid placement; red ghost = invalid (overlapping, a
  trap on the ground included, off
  terrain, or insufficient resources).
- Left-click commits placement and spends resources.
- Right-click or Esc cancels build mode.
- **Snapping:** near the end of a standing fence or wall, or a blueprint
  of one, the ghost lines up with it: end to end, or at a right angle
  over the end when turned with R. A corner is flush on the outside, so a
  ring drawn round in one direction closes. Buildings snap that share a
  `snap_family` in their data.
- **Gate:** snaps like a fence but is placed one at a time. Both heroes
  walk through it, by click, keys or task, and their paths lead through
  it. Its leaf swings away from a hero who comes near and shuts behind
  them, for looks only. Mobs treat it as any fence, and do not seek it
  out.
- **Rows:** dragging with the left button draws a straight row of fences
  or walls (`draws_lines` in the data), at most 16, along the first piece
  or at a right angle to it. Letting go places them, each a blueprint of
  its own. Pieces that do not fit or cannot be paid for are red and
  skipped, counted from where the drag began. Right-click or Esc during a
  drag drops the row and stays in build mode.

*Construction (playtest 1, feature 044):*
- A placed building is a **blueprint**: a see-through blue ghost of the
  finished shape on a staked-out site (corner stakes, a rope line and a
  small pile of what it costs), with a blue progress bar. It does
  nothing yet: no light, aura, trap, crate cap or table recipes.
- Its HP starts at 20% and grows as it is built.
- An idle hero walks to the oldest blueprint and hammers it up. Each
  building has its own `build_seconds` (2–4 s). Right-clicking a
  blueprint sends the hero to it.
- Builders take out a wooden mallet (Leo's stick and Nela's slingshot are
  put away) and work in a beat of two overhead blows, then fetching a
  plank or fiddling a peg in (feature 045). Each blow throws wood chips,
  squashes the building a little and flashes the ghost. Repairs use the
  mallet too.
- As the work goes on, the solid building rises inside the ghost from
  the bottom up (a glowing build line marks the edge) and the material
  pile shrinks.
- The companion's Repair task builds blueprints before it repairs.
- When the building is finished the ghost fades, the site sinks away,
  the building bounces with dust and a gold sparkle, and the builder
  gets the build XP.
- Clicking an unstarted blueprint in build mode takes it back with a full
  refund.

### Building card, Move and Dismantle

- Outside build mode, a left click on a finished building opens a small
  card beside it: its name, its HP and what can be done with it. An
  action that is off now says why. The game keeps running; the card
  closes on Esc, a click elsewhere, or when the building is gone.
- A left click no longer repairs or crafts there. Right-click does, as
  before, and the card says so.
- **Move** works in the day and sunset phases. The building becomes the
  placement ghost, under the rules of a new one (overlaps, R, fences line
  up), but free, without hammering or XP, and one place only. Its old spot
  counts as free. It stands and works there, drawn as a pale outline, until
  it is put down, and stays there on Esc, right-click or nightfall. It
  keeps its HP, a trap's snaps, its upgrades and what was paid. The build
  bar shows only its name and whether it can go there.
- **Dismantle** works in the day and sunset phases ("By day only"
  otherwise). Half of everything paid comes back, rounded down per item,
  whatever the building's HP. The card shows what comes back; what does
  not fit in the stash is lost.
- A finished building keeps and saves what was paid for it. When that is
  unknown (an older save), its definition's cost counts.

### Upgrades

- From its card a building can become a better one where it stands. Each
  choice shows its cost, what gets better and, when it is off, why (the
  camp rank it needs, or a stash that is short).

  | Building | Becomes | Cost | Effect | Camp rank |
  |---|---|---|---|---|
  | Wooden Fence | Reinforced Wall | the difference: 3 stone, 2 clay | 150 HP instead of 50 | 2 |
  | Gate | Reinforced Gate | the difference: 2 stone, 1 clay, 1 scrap | 150 HP instead of 40 | 2 |
  | Snap Trap | Wide Trap | the difference: 2 wood, 2 scrap | up to 3 imps a snap | 2 |
  | Reinforced Wall | Bramble Wall | the difference: 4 wood, 2 scrap | a mob that bites it takes 4 damage a bite; still 150 HP | 3 |
  | Glow Lantern | Big Lantern | the difference: 2 glow shards, 2 scrap, 1 clay | reaches 7 m instead of 5 m: its light, its slow and its zaps, which do 3 damage/s instead of 2 | 3 |
  | Watch Post | Long Sling Post | 4 wood, 2 scrap | reach 8 m instead of 5 m, 4 damage a shot instead of 2 | 3 |
  | Watch Post | Boulder Sling Post | 2 wood, 5 stone, 2 clay | hits every mob within 1.5 m of its target, 4 damage instead of 2 | 3 |

- A Watch Post becomes one of the two. Its card shows them side by side;
  ordering one takes the other off, unless it is taken back. Both keep the
  Watch Post's 80 HP and its shot every 1.2 s.

- Ordering one pays for it, by day or at night, and makes the building a
  **work site**: the new shape rises as a ghost over the old one, with a
  progress bar. Heroes hammer it up as they do a blueprint, and the site
  that has waited longest comes first. It takes the new building's
  `build_seconds`.
- Until then the building stands, works and takes damage as the old one.
  The HP it lacked, the new one lacks too. If it is destroyed first, what
  was paid for the upgrade is lost.
- Take back, on the card, gives everything back until the first blow.
  Move and Dismantle are off meanwhile ("Being upgraded").
- A finished upgrade gives the build XP, but does not count as built.
  Dismantling then gives back half of all that was paid.

### Auto-attack

*Playtest 1 (feature 044):* when the hero is idle or gathering, it fights
the nearest mob within max(attack range × 1.3, 5 m) on its own, so that
a hero beside the campfire also sees to a mob on its far side. When
that mob is beaten it moves on to the next one, then goes back to the
gather it left. A player command or WASD always wins. The pause menu's
**Auto-fight** switch turns it off.

### Signature moves

Each hero has one strong move on **Space**. The player chooses when to
use it. It costs nothing, but it has a cooldown, which runs even when
the move hits nothing.

| Hero | Move | Effect |
|------|------|--------|
| Leo | Big Whirl | Hits every mob within 2.6 m for 1.5&times; his attack damage and knocks them back 1.8 times as hard as a normal hit. 8 s cooldown. |
| Nela | Star Shot | A big pebble flies to where the mouse points, or as far that way as her attacks reach. It hits every mob within 2.2 m of where it lands for 1.5&times; her attack damage and halves their speed for 2.5 s. 8 s cooldown. |

The companion uses their own move by themselves, on any task, as soon as
it would hit two or more mobs. A companion Nela aims at the mob with the
most others around it. On Guard they also run out to two or more mobs
standing together within 10 m of the campfire when the move is ready,
but not while a mob is at the campfire: that one comes first.

- It breaks off a gather or work; the hero goes back to it after.
- Tool effects on a hit (the burn) come with it. Perks that add targets
  to a normal attack (Big Swing, Ricochet, the Double Sling, the Glow
  Sling's pierce) do not.
- A mob's own knockback scale applies: a Bramble Beast barely moves, the
  Moon-Eater not at all. The Moon-Eater is not slowed either.
- Slows do not add up: the strongest one counts, so a mob in torchlight
  (45% speed) is no slower for the Star Shot (50%).
- It cannot be used while down, and its cooldown is not saved.
- The numbers are the hero's `SignatureMove`
  (`HeroDefinition.signature_move`), so a new hero brings their own.
  Every hero must have one (the validator checks).

### Building health and repair

- Each building has HP.
- Mobs attacking buildings reduce HP.
- HP at zero destroys the building (no repair allowed).
- Players or companions with the Repair task can restore HP at a fraction
  of the original resource cost.
  *Feature 017:*
  - Leo right-clicks a damaged building, walks over and hammers it. Each
    tap costs 1 Wood and restores 12 HP.
  - The campfire is fed at the crafting panel (Feed the Fire: 1 Wood,
    +20 HP).
  - Nela's Repair task (**V**) fixes the most damaged structure, the
    campfire first when it is low. She guards the camp when there is
    nothing to fix.
  - *Hero work sites:* both kids repair from 1.4 m plus the building's
    radius. The first tap of a repair lands at once; after it, the
    player's hero taps every 0.7 s, the companion every 1.0 s (hero
    data). The interval paces taps within one repair: a kid ordered back
    onto a repair taps straight away. Out of wood mid-repair, either kid shows the wood
    popup; the player's hero stands idle, the companion guards the camp.
  - Snap Traps and Wide Traps are rebuilt, not repaired.

## H. Crafting system

### Recipes

*Since playtest 1 (feature 044):*

| Recipe | Station | Inputs | Result |
|--------|---------|--------|--------|
| Feed the Fire | Campfire | 1 Wood | +20 campfire HP (only while it is damaged) |
| Torch | Campfire | 2 Wood | A torch (plant with Q): slows mobs within 4.2 m and burns them for 2 damage/s |
| Berry Snack | Campfire | 3 Berries | A snack (R: +35 HP) |
| Stone Ring | Campfire | 10 Wood + 5 Stone | Camp rank 2 (see "Camp rank"); by day only |
| Stone Hearth | Campfire | 5 Clay + 8 Stone + 2 Scrap | Camp rank 3, once rank 2 is reached; by day only |
| Bandage | Table | 2 Berries + 1 Wood | X next to the companion: +25 HP, or a revive |
| Sturdy Stick | Table | 4 Wood + 2 Scrap | Leo's tool tier 1 (see below) |
| Ember Stick | Table | 3 Wood + 2 Scrap + 2 Glow Shards | Leo's tier 2 |
| Blaze Stick | Table | 3 Scrap + 3 Clay + 4 Glow Shards | Leo's tier 3 |
| Slingshot | Table | 3 Wood + 2 Scrap | Nela's tool tier 1 (see below) |
| Double Sling | Table | 3 Wood + 2 Scrap + 2 Glow Shards | Nela's tier 2 |
| Glow Sling | Table | 3 Scrap + 3 Clay + 4 Glow Shards | Nela's tier 3 |
| Trap Refill | Table | 1 Wood + 1 Scrap | Gives every Snap Trap and Wide Trap all 5 snaps back |

These numbers live in the `CraftingRecipe` resources
(`game/resources/recipes/`).

### Tool tiers (feature 040)

![The Crafting Table with Leo's Blaze Stick (tier 3) on offer](screenshots/tool-tiers-crafting.png)

Each hero has a signature tool that upgrades in three tiers, crafted at
the Crafting Table one tier at a time. A tier is listed once the hero
owns the tier before it, and leaves the list once it is crafted, so the
panel shows at most one tool per hero. It works for the hero as
the played hero and as the companion. Tiers are per run, like every
craft, and owned tiers add up: tier 3 keeps tier 2's effect.

| Hero | Tier | Tool | Effect |
|------|------|------|--------|
| Leo | 1 | Sturdy Stick | +2 attack. |
| Leo | 2 | Ember Stick | Hits leave a burn (1 damage/s for 3 s; a new hit restarts it). A small personal light at night (3 m), off inside a torch's light, with no mob slow. |
| Leo | 3 | Blaze Stick | The burn also splashes onto every mob within 1.6 m of the target (burn only, no hit damage). The light reaches 4.2 m. |
| Nela | 1 | Slingshot | +1 attack, and reach &times;2.0. |
| Nela | 2 | Double Sling | Every 3rd shot fires a second pebble at the same target. |
| Nela | 3 | Glow Sling | A pebble pierces on to the next mob in its line (within 3 m) and lights the target for 1.5 s. |

These numbers are each tier's `ToolTier` fields in `leo.tres` and
`nela.tres`.

- **The shard trade-off.** Tiers 2 and 3 cost 6 Glow Shards between
  them, per hero, and every shard spent there is one the Moon Lantern
  doesn't get (it needs 11 in Chapter 1).
- **The tool in the hand** grows with its tier (living wood: horns, an
  ember, a flame; fern curls, a second fork, crystals), so it shows who
  has what (`HeroDefinition.tier_looks`, `ToolLook`).
- **The HUD** draws one small ember pip per owned tier under the attack
  slot:

  ![Leo's attack slot with three tier pips](screenshots/tool-tiers-hud-pips.png)

- The tiers are data on the hero (`HeroDefinition.signature_tiers`, one
  `ToolTier` each: recipe, label, damage bonus, range factors and
  effects), and every tier recipe uses the one `tool_tier` effect, so a
  new hero brings their own path. The save stores the tier as an int;
  older saves' `signature: true` (or `stick` / `slingshot`) load as
  tier 1.

### Prototype subset

Implement **one** recipe end-to-end (recommended: **Torch** &mdash; small,
useful at night, exercises three resources). The other recipes exist in
data only.

### Crafting flow

1. Player opens a crafting menu (key or by interacting with a station).
2. UI lists known recipes; locked recipes show their requirements.
3. Selecting a recipe checks resource availability and shows confirmation.
4. Confirming consumes resources, shows a small craft-time bar, and
   produces the item.
5. Crafting grants XP to the crafter.

## I. Mob system

### Mob catalog

| Mob              | Behavior summary                                              |
|------------------|---------------------------------------------------------------|
| Shadow Imp       | Small, fast, weak. Goes for the campfire; bites a hero only from close by. |
| Bramble Beast    | Slow, durable. Specializes in destroying fences.              |
| Night Crow       | Flying scout / harasser. Damages soft targets and flees. (Not planned: no place in the story.) |
| Mushroom Gremlin | Steals resources from the base, then runs.                    |

### Prototype subset

Implement **Shadow Imp** only.

*Feature 021:* the **Mushroom Gremlin** is in.
- It runs to the stash (a Storage Crate, else the campfire) and takes up
  to 4 of the most plentiful raw resource.
- Then it flees to its spawn point.
- Caught, it drops the loot as a pickup; escaped, the loot is gone.
- It has 8 HP, is fast, and ignores the kids.
- It slips round what it can. Shut out of the camp, or shut in with its
  loot, it gets nowhere for a second and then bites the fence or gate in
  its way (3 damage, a little less than an imp) until it is through.
- Waves: nights 1–3 have 0, 1, 1 gremlins, then +1 per night, in the
  first half of the wave.

*Feature 018:* the **Bramble Beast** is in.
- It walks to the nearest building and tears it down (×2 damage), then
  goes for the campfire (×3 damage). So with no fence up it is at the
  fire at once.
- It ignores the kids unless they come within 2 m, and barely flinches
  when hit.
- It has 40 HP and always drops a Glow Shard.
- Waves: nights 1, 2 and 3 have 0, 1 and 5 beasts, then +1 per night,
  spawned in the second half of the wave.

*Fun nights:* the **Shadow Imp** presses the campfire rather than the
kids.
- It has 15 HP and leaves a hero alone unless they come within 1.5 m.
- Its bite does ×2.5 damage to the campfire and ×0.5 to buildings, so
  fences buy time and an unwatched side is costly.
- Waves: nights 1, 2 and 3 have 4, 9 and 28 imps, then +2 per night.

### Mob lifecycle

1. **Spawning** &mdash; appears at a designated edge of the map at night.
2. **Moving to target** &mdash; uses Godot navigation to approach a target
   (closest building, campfire core, or character).
3. **Attacking** &mdash; melee or ranged hit on the current target.
4. **Dying** &mdash; HP at zero plays a short death effect, awards XP and
   possibly drops a resource, then frees the node (or returns it to a
   pool).

### Wave logic

A night's **wave** arrives as **pushes**, planned by `MobSpawner` at
nightfall. Its numbers live in `mob_spawner.gd`; the world scene sets only
the mobs. What a campsite has of its own is in its definition: the fewest
and the most sides of a push each night, and a list of imps a night if the
shared one does not suit it.

- **Pushes:** two on night 1 and three on later nights. Each comes from
  one or more of the camp's sides, picked from the run's seed:

  | Sides of a push | Night 1 | Night 2 | Night 3 on |
  |---|---|---|---|
  | Hollow Wood (four sides) | 1&ndash;2 | 1&ndash;2 | 2 |
  | The Lakeshore (three sides) | 1 | 2 | 2&ndash;3 |

  With two or more, one hero cannot meet a whole push and what is built
  must hold the other sides.
  Thieves come in the early pushes and Bramble Beasts in the late ones.
- **Warning:** 5 s before a push, a badge at the screen's edge and a ring
  of light in the world mark each side it comes from, with a sound.
- **Arrival:** the first push starts 7 s into the night, and the mobs of
  a push come 0.5 s apart. With 14 mobs on the field the others wait
  until there is room. Any still waiting when the next push is marked
  come with it, from its sides, so the marks always tell the truth.
- **Breather:** the next push comes 12 s after the last one is beaten.
  If one drags on, the next comes anyway: by 45 s and 83 s into the
  120 s night. From night 4 on they follow closer (below).
- **Dawn** comes early once the last push is beaten. Mobs still about at
  the end of the night are gone at dawn.
- **The Moon-Eater's night** has no pushes: it rises 2 s in, and its
  escort follows from any side, one every 2.5 s.

### Nights from 4 on

Nights 1 to 3 are the same in every run. Then each night presses the camp
harder, up to night 6, so that a camp has to go on growing to hold. Later
nights stay as night 6 is and only bring more mobs (and, in endless, 10%
more HP a night past night 7).

| | Nights 1&ndash;3 | Night 4 | Night 5 | Night 6 on |
|---|---|---|---|---|
| The breather after a push | 12 s | 6 s | 5 s | 5 s |
| The latest start of the second and third push | 45 and 83 s | 37 and 67 s | 32 and 57 s | 27 and 47 s |
| HP | &times;1 | &times;1.3 | &times;2.3 | &times;3.9 |
| Speed | &times;1 | &times;1.2 | &times;1.4 | &times;1.6 |
| Damage to the campfire | &times;1 | &times;1.6 | &times;2.6 | &times;3.6 |
| Damage to heroes | &times;1 | &times;0.8 | &times;0.55 | &times;0.4 |

- The factors are for imps and Bramble Beasts. A bite hurts a hero less
  because a tougher mob lives to bite more often: what grows is the danger
  to the campfire, which is what a better camp protects.
- Gremlins stay as they are, so that they can be caught, and the
  Moon-Eater's night has none of this.
- As many mobs come as before, so a night gives about as much XP and as
  many Glow Shards.

### Omens

Most nights have an **omen**, a twist told that morning with a tip. Each
is a `.tres` under `game/resources/omens/`, numbers included.

| Omen | What changes | Tip |
|---|---|---|
| Swarm Night | 60% more imps, each with 60% HP | Build traps and lanterns! |
| Thieves' Night | 3 more gremlins | Guard the stash! |
| Stomping Night | 2 more Bramble Beasts, 30% fewer imps | Build fences far from camp and fight there! |
| Dark Night | Torches and Glow Lanterns reach 75% as far through the night, light and mob effects both; the moon and sky give 70% of their light | Torches shine less far. Build more! |

- Night 1 and the Moon-Eater's night have none. The others are dealt like
  cards: all four before any comes again, and never the same one twice
  running. Chapter 1's night 2 is always Swarm or Thieves' Night.
- The run's omen seed is saved, so Continue keeps tonight's omen.
- Swarm Night brings no extra Glow Shards: only as many imps as on a plain
  night can drop one, spread over its pushes.
- The Moon Lantern is not dimmed on Dark Night.
- **Telling the player:** a banner in the morning ("Tonight: Thieves'
  Night!") with the icon and the tip. It waits its turn after Mum's note,
  any perk pick, "Day N" and the day chest's banner. The icon then stays
  right of the clock until dawn (name and tip on hover), also after
  Continue.

### Pacing

*Playtest 1 (feature 044) slowed the game down.* Testers found the
movement, fights and day/night cycle too fast.

| | Before | Since 044 |
|---|---|---|
| Day / sunset / night / dawn | 120 / 10 / 75 / 5 s | 200 / 12 / 120 / 6 s |
| Hero and companion speed | 5.0 and 4.8–4.9 m/s | 4.0 and 3.9 m/s |
| Imp / bramble / gremlin / Moon-Eater speed | 2.4 / 1.5 / 3.1 / 0.9 | 1.9 / 1.2 / 2.5 / 0.75 |
| Attack cooldowns | Leo 0.5, Nela 0.6, mobs 1.0–3.0 s | ×1.25 (Leo 0.65, Nela 0.75) |
| Hero regen | 1.5 HP/s | 1.2 HP/s |

Fun nights made the imp a little faster again (2.2 m/s), so that it
reaches the fire if nobody meets it.

The slower spawn interval of 044 never took effect (the world scene set
its own, 2.5 s). Pushes replaced it (see "Wave logic").

HP and damage did not change, so a fight takes the same number of hits
but more time. The durations live in `TimeManager`, the speeds in the
hero and mob `.tres` files.

### Difficulty (fun nights)

Chapter 1 is tuned with the balance sim so that preparing decides night
3. "Prepared" is modest: by night 3, 4 fences, 1 Snap Trap, 2 torches
and tool tier 1. Night 1 is gentle for everyone. The levers, in the order
of preference:

- how the mobs press the camp (two sides at once, and at the fire);
- what preparing is worth (a torch burns imps for 2 damage/s, the trap,
  the first tool tier, fences that imps chew slowly);
- how many mobs come. Their HP hardly changed.

Nights 4 to 7 are tuned the same way, for two players who were equal at
dawn 3: one goes on to camp rank 3 and upgrades, the other keeps the
"prepared" camp. The first should mostly dawn on night 6, the second
mostly not ([ticket 14](../../.scratch/camp-building/issues/14-harder-nights.md)
has the measured rates).

XP and Glow Shards per imp were cut as the imps became more, so a run
gives about as much of both as before. There is no difficulty menu. The
measured win rates are in
[ticket 08](../../.scratch/fun-nights/issues/08-tuning-and-docs.md).

## J. XP and leveling

### XP sources

Characters gain XP from:

- Defeating mobs.
- Building structures.
- Crafting items.
- Gathering resources.
- Repairing base objects.
- Surviving nights (lump sum per night survived).

### Leveling rules

- Every character has an XP value and a level.
- When XP reaches a threshold, the character levels up.
- Each level grants at least one stat improvement.
- The XP threshold curve is data-driven via a
  `CharacterStatsDefinition` resource. Starting curve (placeholder):

```
level_1 = 0
level_2 = 100
level_3 = 250
level_4 = 500
level_5 = 900
... (level_n = level_n-1 + 150 * n until rebalanced)
```

- Skill trees are **out of scope**. Levels give a small flat bump plus
  a perk card (below).

### Flat bump per level

| Hero | Base HP / damage | Per level (since 039) | Before 039 |
|------|------------------|-----------------------|------------|
| Leo  | 50 / 4           | +3 HP, +1 damage      | +5 HP, +1  |
| Nela | 40 / 3           | +3 HP, +1 damage      | +4 HP, +1  |

The HP bump was made smaller when perk cards arrived, so that a run
with perks lands near the pre-perk balance in the balance sim
(`game/tests/sim/balance_sim.gd`). The damage bump stays at +1: at +1
every other level, or three levels in four, the sim's fighting player
started losing night 3 (perk cards ticket 07).

### Perk cards (feature 039)

![The perk picker over a night](screenshots/perk-picker.png)

- On each level-up the played hero picks **1 of 3 cards**: click a
  card or press 1/2/3. The game slows to 10% while the picker is open,
  and after 10 s of real time the first card is taken, so the picker
  never hides a fight for long. The centre banner hides while it is up.
- The companion takes a **random card** from its own pool when it
  levels up, shown on a small toast. It is never dealt Ember Heart or
  Berry Belly, which only work through the played hero's own actions.
- A card is not offered again once taken, unless it stacks. Perks are
  saved with the run, and so are Ember Heart torches that outlast the
  dawn. A card still being picked when the dawn autosave lands is dealt
  again on Continue.
- The cards are data (`game/resources/perks/*.tres`):

| Pool | Card | Effect |
|------|------|--------|
| Shared | Quick Hands | Gather 30% faster. |
| Shared | Ember Heart | Torches burn a night longer and light 40% wider. |
| Shared | Berry Belly | Snacks heal 50% more. |
| Shared | Builder's Knack | Buildings cost 1 Wood less. |
| Leo | Big Swing | Each swing hits up to 2 mobs. |
| Leo | Stand Firm | 25% less damage taken near the fire. |
| Nela | Ricochet | A pebble bounces to a second mob. |
| Nela | Eagle Eye | Shoots from 20% further away. |
| Sibling | Twin Strike | +50% damage on a mob the other hero just hit. |
| Sibling | Cheer Up | On a level-up, the other hero heals a quarter of their health. |

## K. Camera and controls

### Camera

- **Top-down / isometric 3D.** Fixed angle, no free rotation in the
  prototype.
- Camera follows the player with a slight smoothing.
- Optional second mode (debug-only): free fly for development.

### Controls (prototype)

| Action               | Input                  |
|----------------------|------------------------|
| Move boy             | **W / A / S / D**      |
| Sprint               | **Shift** (later)      |
| Interact / gather    | **E** (later)          |
| Attack               | **Left mouse** (later) |
| Toggle build mode    | **B**                  |
| Choose a building    | **1&ndash;9, 0** / click on the build bar |
| Place building       | **Left mouse**; hold and drag for a row of fences or walls |
| Turn it              | **R**                  |
| Cancel build         | **Right mouse / Esc**  |
| Open a building's card | **Left mouse**       |
| Select companion     | **Left mouse**         |
| Assign task          | Hotkey / HUD button    |
| Open crafting menu   | **C** (later)          |
| Pause / menu         | **Esc**                |

WASD movement is the default. Click-to-move can be evaluated later if a
more strategic feel is wanted.

## L. Art direction

The concrete target look (golden-hour tilt-shift diorama, palette, props)
is in [`art-direction.md`](art-direction.md), distilled from the team's
concept art in `art/reference/concept-2026-10/`.

- **Stylized 3D.** Low-poly, hand-painted-feeling textures, clear
  silhouettes.
- **Strong readability** from the top-down / iso camera: characters and
  mobs stand on a flat plane; key shapes are recognizable in two seconds.
- **Cozy day / spooky night.** The same scene reads as warm and inviting
  by day, tense and dangerous at night. Achieve this with lighting,
  fog, and sound &mdash; not gore.
- **Strong color coding.** Each mob type has a distinct palette; each
  resource has a distinct icon color; buildings read as a team.
- **No copyrighted assets.** League of Legends is a visual *reference*
  only: stylized 3D shapes, polished but non-photorealistic rendering,
  readable colors. No characters, art, names, or assets are copied.

### Placeholder strategy

- Boy = capsule / small box with hat shape.
- Companions = differently colored capsules.
- Mobs = dark cubes or low-poly silhouettes.
- Buildings = simple primitive shapes.
- Resources = colored crystals / cylinders.

## M. Audio direction

Initial audio targets (placeholders welcome):

- Cozy forest ambience during day (birds, wind in leaves).
- Tension layer at sunset (low rumble, less wildlife).
- Night ambient (distant howls, creaking branches, mob hisses).
- Campfire crackle near the core.
- Build / craft feedback chimes.
- Companion confirmation sounds (short, friendly).
- Mob attack and death sounds.

Music can be ambient / atmospheric. No vocals.

*Implemented in feature 016.* Everything is synthesized by `art/audio/`:
- a campfire-guitar day tune and a D-minor night drone with a heartbeat;
- birds and wind by day, crickets by night;
- a 3D crackle at every fire;
- an owl call and a warm screen pulse at sunset;
- one-shots for every gameplay beat.

Deferred: night howls and creaking branches, and imp hisses while they
walk (they have spawn and death sounds only).

## N. First vertical slice definition

A successful first vertical slice means:

- [ ] The player can move the boy around a small test map.
- [ ] The map contains a campfire core.
- [ ] The UI shows time of day, base health, and all resources (6 since
      playtest 1).
- [ ] The player can gather at least 3 resource types
      (recommended: Wood, Stone, Berries).
- [ ] The player can place at least one Wooden Fence.
- [ ] At least one companion can follow the player or guard the camp.
- [ ] At night, Shadow Imps spawn and attack the campfire or fences.
- [ ] The player and/or companion can defeat mobs.
- [ ] Defeating mobs awards XP.
- [ ] At least one character can level up.
- [ ] The game returns to day after the night ends.

When all of these check boxes are true, the vertical slice is complete and
we move from prototype to focused production.
