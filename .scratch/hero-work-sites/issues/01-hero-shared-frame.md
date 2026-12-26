# 01: Hero runs the shared per-frame step

Status: done
Blocked by: none (can start immediately)

**What to build:** a behaviour-preserving prefactor that makes the work-site tickets easy. Each physics frame, the shared **Hero** module ticks the attack cooldown and health; when the hero is **Down** it stops the hammer beat and does nothing else. Otherwise it asks the **Role** for its own step through one hook, stops the hammer beat if no site was worked that frame, and feeds the visual its speed and facing, and the gather facing and clip. The role hook is the only per-frame thing a role defines: the player's hero keeps its input, pointer commands, auto-attack scanning, acceleration, friction and play-area limit; the companion keeps its tasks and its walker with the stuck watchdog. One visible change: the companion plays the gather clip for the node it gathers (chop, pick or gather) at its gather play speed, as the player's hero already does.

- [x] Hero owns the per-frame step; neither role script repeats the attack tick, health tick, Down handling or the speed and facing feed to the visual.
- [x] Each role supplies its step through one hook, and moves its own body in it as today.
- [x] Gathering's facing and clip are in the shared step; the companion plays the node's own gather clip.
- [x] Smoke: the companion gathering a tree plays the chop clip, and a bush the pick clip.
- [x] Every existing smoke check passes unchanged (combat, gathering, building, repairing, companion tasks, `hero_animation`), as the proof nothing else changed.
- [x] The architecture doc's Hero and role sections describe the shared step and the role hook.
- [x] `tools/check.sh` is green, including `SMOKE_FRAME_DELAY=40`.

## Comments

- **2026-12-11, implemented** (branch `worktree-agent-a48306b61a20a2a28`):
  - **Hero's frame:** `Hero._physics_process` ticks attack and health,
    stops the hammer beat and returns when Down, else calls the role
    hook `_role_step(delta)`, stops the hammer beat if the role marked
    no site, then `_feed_visual(delta)` (speed, facing, and while
    gathering the node's facing and its own `gather_animation` clip at
    `HeroDefinition.gather_speed(companion)`). `_build_beat` moved into
    Hero; a role marks the site it works with
    `_work_site_this_frame(site)`, which is also Hero's `_work_target`
    for the look, so both role overrides of `_work_target` and their
    `_tool_busy` flags are gone. The build and repair ticks themselves
    stay in the roles for tickets 02 and 03.
  - **Roles:** the player's `_role_step` keeps auto-attack scanning,
    keyboard / pointer commands, acceleration, friction and the
    play-area limit; the companion's runs its task with its walker
    (`definition == null` still makes it do nothing, though Hero now
    ticks and feeds the visual for it).
  - **Visible change:** the companion plays chop / pick at its
    `companion_gather_play_speed`; `action_play_speeds(true)` maps chop
    and pick to that speed too (the player's map is unchanged, so the
    clip checks are too).
  - **Smoke:** `hero_animation.gd`'s new gather-clip scenario: both
    roles, tree -> chop, bush -> pick. Red before (companion played
    `gather`), green after.
  - **Docs:** the architecture doc's Hero section has "The shared
    frame", the role hooks list `_role_step`, and the role paragraphs
    say what their step keeps.
  - **Checks:** `SMOKE_FRAME_DELAY=40 tools/check.sh` green.

