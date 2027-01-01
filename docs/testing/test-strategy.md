# Test strategy

> Lightweight, pragmatic testing approach for an indie prototype that must
> stay fast to iterate on. As features stabilize the testing surface
> grows.

## Layers

### 1. Manual smoke testing (always)

- Every spec and ticket in `.scratch/` lists its acceptance criteria as
  checkboxes. Checks that need a person playing go in a `ready-for-human`
  ticket; the standing list is `.scratch/hand-play-backlog/`.
- Smoke testing covers: project opens, main scene runs, no errors on
  startup, key controls work, no obvious visual regressions.

### 2. Manual playtest checklists (per feature)

- Each feature folder includes a `test-plan.md` with concrete acceptance
  criteria from the roadmap, expressed as checkboxes a human can run
  through in a few minutes.

### 3. Data validation (as systems land)

- Once `.tres` resources matter (recipes, mob defs, building defs), we
  add a validation tool under `tools/` that loads every `.tres` under
  `game/resources/`, checks required fields, and verifies referenced IDs
  exist.
- Wired into a dev-only menu option or a CLI script.

### 4. Script-level tests (the unit pass)

- Unit tests of pure-logic GDScript (the run config's rules, the
  profile's verbs and unlocks, the badge rule) through a module's
  public interface, in a small runner of our own (no add-on). See
  "Writing unit tests" below.

### 5. Integration / smoke scenes (later)

- Dedicated scenes that script-drive a system in isolation (e.g. a
  &ldquo;mob aggro&rdquo; scene that spawns three Shadow Imps and a
  campfire and runs them for 30 seconds while logging events).

## Acceptance criteria pattern

Each roadmap phase ends in &ldquo;Acceptance criteria&rdquo;. The matching
spec or ticket in `.scratch/` reproduces those criteria as checkboxes the
tester ticks. A ticket is &ldquo;done&rdquo; only when its checkboxes are
all green and its `Status:` line says `done`. (Features 000&ndash;048 kept
them in `test-plan.md` files, archived in `docs/history/features/`.)

## What exists today

- `tools/check.sh` runs the whole headless suite. Run it before every
  push:
  - `game/tools/validate_project.tscn` is the data validator from
    layer 3. It also fails on any script, scene, or resource that
    doesn't load.
  - `game/tests/unit/unit_run.tscn` is the unit-test pass from layer 4,
    a small runner of our own (no add-on). It plays every
    `game/tests/unit/test_*.gd` script (extending `unit_test.gd`, with
    `check` and `check_eq`) and each `test_*` method in it, on a fresh
    instance, then its `after_each()`, with the autoloads up but no
    gameplay scene. A new module adds its own test script.
    `-- --unit <name>` plays just one script. See "Writing unit tests".
  - `game/tests/automated/smoke_run.tscn` is the integration smoke
    scene from layer 5. It plays every scenario script in
    `game/tests/automated/scenarios/` (one per feature: `chapter_1.gd`
    plays a whole won and a lost Chapter 1 run, `tool_tiers.gd`,
    `endless.gd`, `badges.gd` and so on), sorted by file name, each
    from a clean slate. `-- --scenario <name>` plays just one, and
    `-- --shard 1/3` every third one: `tools/check.sh` plays each pass as
    three parts side by side, so none nears the 300 s limit.
  - The same scene again with `-- --frame-stall 150`, beside the
    plain pass: it blocks 150 ms on every 4th frame, so the frame after
    is long. It adds about 25 s to `tools/check.sh`.
  - With `SMOKE_FRAME_DELAY=40` (as CI runs it), a third pass sleeps
    40 ms every frame.
- **Frame budget** (`game/tests/sim/frame_budget.tscn`, the last step of
  `tools/check.sh`, about 20 s). It draws a set day view and a set night
  view with 14 mobs, on each graphics quality, and the four groves at both times, and fails when their draw calls or triangles pass
  the budget in its script (`-- lakeshore` measures that campsite instead
  of Hollow Wood), or when the ground was not painted, or not
  painted anew for another campsite. The counts are the same on every run, but
  for a draw call or two in the groves and at night, and
  need no graphics card, only `xvfb-run`: without it the step says
  SKIPPED, and with `FRAME_BUDGET=required` (CI) it fails. If the
  software renderer stops with "Illegal instruction", set
  `GALLIUM_OVERRIDE_CPU_CAPS=avx`; the counts stay the same. How long a
  frame takes is never pass/fail; for that, see the `frames` lines a real
  machine writes to the playtest log, or press F3 in the game.
- **Balance sim** (a tuning aid, not pass/fail). `tools/balance_sim.sh`
  plays `game/tests/sim/balance_sim.tscn` over many seeds, one process
  per seed, and sums each setup up: wins, the night and reason of each
  loss, night lengths in game seconds, HP at each dawn, and mobs that
  never arrived, the XP and Glow Shards a night gave, uses of the signature moves and rescues a run, with a
  line for each omen a night had. With no arguments it plays Chapter 1 as Leo and as
  Nela, prepared and unprepared, 20 seeds each (about a minute a setup
  on 4 cores). Each argument is one setup:
  `SEEDS=40 tools/balance_sim.sh "hero=nela chapter=2 prepared"`.
  - **Who plays:** by default a hero who fights: chases the nearest mob
    without tiring, uses the signature move on a bunch after a person's
    reaction time (`sim_reflex.gd`) and helps the sibling up. `idle` is
    the weaker player: stays by the fire, only auto-fights, never presses
    Space. Tune against both; `hold` and `no_moves` lie between.
  - `upgraded` is the camp that goes on growing after night 3, to camp rank
    3 and upgrades; `without=wide_trap` (or another) leaves one upgrade out.
    Up to night 3 it is the `prepared` camp, so with the same seeds the two
    start night 4 alike. `start=4 level=5` skips to there while tuning.
  - `endless last=10` plays an endless run to night 10. `FIRST=101` starts
    at another seed: explore on some seeds, and take the final numbers on
    fresh ones.
  - `campsite=lakeshore` plays a run there (3 nights, of no chapter), or
    with `endless` an endless one; the camp is built across that campsite's
    lanes. `walled` is the prepared camp with every fence a Reinforced Wall
    by night 3, so the two differ in the walls (and in rank 2 a day
    earlier):
    `tools/balance_sim.sh "hero=leo campsite=lakeshore walled" "hero=leo campsite=lakeshore prepared"`.
  - The options, and what the prepared camp has on each night, are in the
    header of `balance_sim.gd`, with what the sim leaves out. Read that
    before trusting a number.
  - A seed fixes the whole run, however busy the machine is: the script
    runs Godot with `--fixed-fps 60`, and `sim_dice.gd` keeps
    gameplay's global random picks (the Moon-Eater's summons, the
    sibling's sidestep) apart from cosmetic ones. The pushes' sides come
    from the run config's `wave_seed`, and the omens from its
    `omen_seed` (`omen=swarm` forces one, `omen=none` switches them off). Gameplay code that draws from
    the global random stream (`randi()`, `randf()`) needs its node watched
    there; code with its own seeded generator needs nothing.
  - Its pure parts (the three camps, the summary) have a unit test,
    `test_balance_sim.gd`.
- **Dressing checks** (in the validator, `game/tools/dressing_checks.gd`).
  They open every campsite and hold what is only there to look at to its rules:
  no colliders, makes way for buildings, below the knee where they fight,
  hides no mob in a lane, off what can be gathered, the same every time.
- **Campsite checks** (in the validator, `game/tools/campsite_checks.gd`).
  They bake every campsite's paths and walk its plan: what can be gathered,
  the day chest's spots and where mobs rise are on dry land and can be
  walked to from the fire, the lanes are open ground, and no path leads
  into the water.
- **Prop models** (`_validate_prop_models` in the validator): each of the
  Lakeshore's models is there, painted, and within its triangle budget.
- **Hero clip checks** (in the validator, `game/tools/clip_checks.gd`).
  For every hero, each mapped state must have its clip in the model
  (always enforced). Then, measured as data with no scene or Blender:
  - **loop:** idle, walk and run's last pose against their first (the
    largest joint jump and bone turn at the wrap; limits 1 cm, 3°);
  - **slide:** how far a foot slides per stride, at the speed the game
    moves the hero, with the clip at the speed the game plays it (walk
    at `CharacterVisual.walk_speed`, scaled by `walk_play_speed`; run at
    the hero's `move_speed` and `companion_move_speed`, scaled by
    `run_play_speed`, the worse of the two). A foot counts as down
    within 2 cm of its lowest point (limit 4 cm);
  - **duration:** each action's length at its gameplay play speed
    (the hero data's `action_play_speeds()`) against its gameplay
    length (`ACTION_SECONDS`, the stock lengths; ±0.05 s). The idle
    fidgets play at 1x and are held to the lengths they were authored
    at;
  - **handoff:** the getup's first pose against the death clip's last
    (the held down pose), and each fidget's first and last poses
    against the idle's first (limits 1 cm, 3°).
  - **contact time:** a hero's `attack_contact_time` must come within
    the wind-up cap at play speed, inside the attack clip, and, for a
    hand-made clip, equal the clip script's: `art/characters/hero_clips.py`
    records each clip it keys in `<kid>_clips.json` beside the model
    (`_validate_hero_clip_records`). Always enforced.
  - **stride speed:** a hand-made walk or run cycle's reference speed in
    the hero data (`walk_reference_speed`, `reference_speed`) must be
    the clip script's recorded stride at the hero's model scale over
    the clip's length (`ClipChecks.stride_problems`, within 0.01 m/s).
    Always enforced.

  Each check reports until `ENFORCED` (hero, state, checks) switches
  it to failing the validator (so far, for both kids: the duration of
  every action clip (attack, hit, death, getup, cheer, gather, chop,
  pick, tinker, hammer) and of each fidget, the getup's and the fidgets'
  handoffs, the idle loop, and the walk and run loop and slide). A hero's
  listed idle `fidgets` must be states in its clip map (always enforced).
  **Hero models** (`_validate_hero_models`, always enforced): each
  hero's model stays within the 40k triangle budget, and each of its
  `spring_chains` has sane tuning and names a chain of bones in the
  model, each the child of the one before, that no clip moves. Mum's
  model (`MumArrival.SPRINGS`) is held to the same. Each kid has a
  `face_atlas` with all five face states (open, closed, happy, hurt,
  dazed), Mum's has open and closed, every atlas texture is at most
  1024 a side, and each model's head mesh has the atlas's face surface
  with its face-plane UVs (`_validate_face_atlas`).
  `tools/check.sh` shows one summary line;
  `godot --headless --path game res://tools/validate_project.tscn -- --clips`
  prints every number. The pure measures have unit tests
  (`test_clip_checks.gd`).
- **Hero captures** (review, not pass/fail): `game/tools/hero_capture.tscn`
  records a hero playing states in the game, as the player and as the
  companion, and writes PNG strips (or every frame, for a GIF). Besides
  the clip states it records two motions for the spring chains, `turn`
  (a sudden turn while running) and `stop`. The hero `mum` records Mum
  as the story beats show her (`turn`, `stop`, `wave`, `cheer`).
  `--face` frames the head close up instead (the blink and the
  expressions; from above for `death`). It also
  stacks an old capture over a new one. Usage is in its header:
  `xvfb-run -a godot --path game --resolution 320x180 --fixed-fps 30 res://tools/hero_capture.tscn -- <out_dir> leo walk attack`.
  The clay contact sheets come from Blender (`art/review/clip_sheet.py`,
  see `art/README.md`). The game numbers they use are committed in
  `art/review/game_numbers.json`; the validator fails when that file
  no longer matches the game (`game/tools/clip_review_data.gd`), and
  `-- --write-clip-review` writes it again.
- `game/tests/sim/screenshots.tscn` captures the key screens under
  Xvfb for visual review; `-- <out folder> help` takes only the help
  screens and every loading tip, to see that the words still fit.
- **World views** (review, not pass/fail): `tools/world_views.sh <out folder>
  [low|medium|high] [campsite] [view ...]` takes the camp by day, at sunset, at night
  and in a staged night fight, always from the same spots, in about 25 s.
  Two runs of the same build give the same pictures, so what differs
  between two builds is the change. It also prints the day's brightness
  beside the style target's. `groves`, `close` and `lanes` (imps coming in
  down each mob lane, and the forest edge) are taken when asked for. The
  options are in its header.
- Exported builds support `-- --selftest` to prove the PCK loads its
  data, that every campsite opens with its plan, dressing and its own
  ground, and that the ground's material kept its paintings. Exporting can
  lose things that running from source never shows: text resources are
  shipped as text (`project.godot`, `[editor]`), because their binary
  form dropped every setting of a material whose shader reads a global
  uniform.
- CI (`.github/workflows/build.yml`) runs `tools/check.sh` and
  `tools/export_playtest.sh` (including the Linux self-test) on every
  push and pull request.
- Headless tests run as **scenes**, not `-s` scripts, because `-s`
  runs without autoloads.

## Writing smoke and validator checks

- **Seams:** a ticket's smoke and validator checkboxes are its agreed
  seams. Test there; the tdd skill's "confirm the seams with the user"
  is already done when the ticket is `ready-for-agent`.
- **Where a smoke check goes:** in its feature's script under
  `game/tests/automated/scenarios/`. A new feature adds a new script
  and touches nothing shared. The script extends
  `res://tests/automated/smoke_scenario.gd` and defines `run()`, which
  awaits its scenarios in order. The shared helpers live in that base:
  `_start_fresh_run`, `_continue_from`, `_config`, `_wait`,
  `_wait_until`, `_check`, `_spawn_mob` and the rest. Move a helper
  there only once a second script needs it.
- **At the Lakeshore:** `_start_fresh_run(_run_of(RunConfig.for_lakeshore()))`.
  Every other run is in Hollow Wood.
- **Smoke runs have no omens** unless a scenario sets its config's
  `omen_override` (`_run_of` switches them off), so the mobs of a night
  are the ones its lists say. `omens.gd` checks the omens,
  `omen_banner.gd` how the player is told.
- **Who guards the fire** is in `camp_defence.gd`: the companion on Guard
  and a hero on auto-fight each get to a mob at the far side of it, and
  the companion does not run out to a bunch meanwhile.
- **Camp building** has a script per feature (`build_bar.gd`, `camp_rank.gd`,
  `fence_lines.gd`, `building_card.gd`, `move_building.gd`, `gate.gd`,
  `upgrades.gd` and so on). Those about finished buildings extend
  `building_scenario.gd`, which has the card and the mouse.
- **No script depends on another.** Every script starts from a clean
  slate: no camp, nothing left on the test root, no save, a fresh
  profile and story, Leo with Nela on a 3-night story run. The scripts
  run in file-name order, but nothing relies on that. Steps that need
  the step before go in the same script, as `chapter_1.gd` does for
  the win, the chapter lock it opens, and Continue from its autosave.
- **Wait on a condition, not a duration.** A check that follows
  something in flight (a pebble's tween, a burn's ticks, a fade, a
  windup's hit timer) waits with
  `await _wait_until(func() -> bool: return <condition>, <game seconds>)` and
  asserts on its result. A fixed `_wait()` started beside a tween or a
  timer races it: Godot runs timers before tweens, so one long frame
  lets the wait win. The stalled pass in `tools/check.sh` makes those
  long frames, so such a check goes red locally. A steady frame delay
  (`SMOKE_FRAME_DELAY`) rarely catches it, because it does not make one
  long frame. To check a fix, run
  `godot --headless --path game res://tests/automated/smoke_run.tscn -- --scenario <name> --frame-stall 150`.
- **A short state can pass unseen.** Smoke runs at 4x speed, so one long
  frame covers about 0.53 game seconds: a state shorter than that (the
  signature move's 0.45 s) can begin and end between two looks of
  `_wait_until`. Check what it leaves behind, or, for a key press, call
  `Input.flush_buffered_events()` after it and look at once. To make every
  frame long, run
  `godot --headless --frame-delay 200 --path game res://tests/automated/smoke_run.tscn -- --scenario <name>`
  (it is the engine's option, so after `--` it does nothing).
- `tools/check.sh` gives every run its own `user://`, so parallel runs
  (one per worktree) never share save or profile files.

## Writing unit tests

- **Where:** a new `game/tests/unit/test_<module>.gd` per module (for
  example `test_run_config.gd`, `test_profile.gd`, `test_badges.gd`).
  It touches nothing shared: the runner finds every `test_*.gd` itself.
- **Shape:** the script extends `"res://tests/unit/unit_test.gd"` and
  defines `test_*` methods, each a few checks on one rule. The runner
  calls them in the order they are written, each on a fresh instance,
  synchronously (no `await`). The autoloads are up, but there is no
  gameplay scene or camp.
- **Checks:** `check(condition, what)` and
  `check_eq(actual, expected, what)`. `check_eq` compares types too, so
  a number read back from JSON is a float, not an int.
- **Setup and teardown:** build what a test needs in `_init()` or the
  test itself, and override `after_each()`, which the runner calls after
  every test method, to free it. For the profile, preload
  `res://scripts/core/profile.gd`, make a fresh one and call
  `use_memory()` (see `test_profile.gd`). A test of a module that reads
  the `Profile` autoload itself calls `Profile.use_memory()` first, and
  again in `after_each()`, so it never touches the player's file
  (`test_run_session.gd`). A test that needs a file keeps
  its own under `user://` and removes it in `after_each()`
  (`test_profile_file.gd`).
- **Run one script:**
  `godot --headless --path game res://tests/unit/unit_run.tscn -- --unit <name>`
  (`<name>` without `.gd`). Not `--test`, which Godot itself takes. On
  a fresh worktree, run `godot --headless --path game --import` first,
  or class names fail to load.
- **Read the output, not just the last line.** A test that calls a
  missing method (or hits any other script error) stops there but still
  ends with `unit: PASSED`. `tools/check.sh` fails the pass on any
  `SCRIPT ERROR` in its log; when you run the scene by hand, look for
  one yourself.

## Tools and conventions

- Manual smoke tests are run inside the Godot editor with **F5**.
- Console errors and warnings on startup are bugs.
- If a system depends on a `.tres` file, the data validator must pass
  before the system is considered done.

## What we explicitly do not test (yet)

- How long a frame takes (only what it draws is checked).
- Save / load round-trip across version migrations (waiting for save
  format to stabilize).
- Localization.
- Accessibility beyond readable HUD text.
