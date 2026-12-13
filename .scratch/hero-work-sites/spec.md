# Hero work sites

Status: done

From the `/improve-codebase-architecture` review of 2026-12-10 (candidate 1, "Hero owns working a site") and its grilling (Q1–Q5, Q11–Q13). Built before the sibling spec, `.scratch/camp-announcements/spec.md`, which leans on the cleaner Hero this leaves.

## Problem Statement

The glossary says a **Role** adds only what differs: the shared **Hero** module holds how a hero attacks, gathers and heals, whichever role it plays. Building and repairing break that rule. The player's hero and the companion each carry their own copy of working a **Work site**: the walk into reach, the hammer beat, the repair taps, finishing the build. They also each repeat the same per-frame steps: the attack and health ticks, stopping work when **Down**, and the feed of speed and facing to the visual.

The copies have drifted, and the player can see it:

- **Different reach.** The companion repairs from 1.9 away and builds from 1.3 off the footprint; the player's hero needs to be within 1.4 and 0.75.
- **No cheer.** Only the player's hero cheers when a blueprint is finished.
- **Different repair pace, in code.** The companion's slower taps are hard-coded in its role, beside the shared repair rules, not in the hero data.
- **Different out-of-wood handling.** The player's hero taps, fails and shows a wood popup; the companion never starts.

Every fix to building or repairing has to be made twice, and a change to one copy silently misses the other. There is no test that checks both roles work a site the same way.

## Solution

Hero owns working a site, and the shared per-frame step. A role does only what differs: it chooses which site to work (a pointer command for the player's hero, the Repair task for the companion), and it walks the hero into reach with its own walker. Once in reach, Hero does the work the same way for both kids: hammering a blueprint up, tapping a damaged building back, cheering when a build finishes and stopping with a wood popup when the wood runs out. One reach per job, and the companion's slower repair taps become a companion setting in the hero data.

For the player, both kids now stand in the same place at the work, both cheer when a build is finished, and both show the wood popup when they run out.

## User Stories

1. As a player, I want the companion to stand as close to a building it repairs as my hero does, so that the two kids look like they are doing the same job.
2. As a player, I want the companion to stand as close to a blueprint it builds as my hero does, so that its hammer reaches the build.
3. As a player, I want the companion to cheer when it finishes building a blueprint, so that its finished work feels as rewarding as mine.
4. As a player, I want my hero to keep cheering when it finishes a blueprint, so that nothing I already enjoy is lost.
5. As a player, I want the companion's repairs to stay a little slower than mine, so that the balance I already know does not change.
6. As a player, I want either kid to show the wood popup when a repair runs out of wood, so that I understand why the work stopped.
7. As a player, I want my hero to stand idle after running out of wood mid-repair, so that it doesn't keep hammering at nothing.
8. As a player, I want the companion to go and guard the camp after running out of wood mid-repair, so that it is still useful.
9. As a player, I want the companion to keep not starting a repair when there is no wood, so that it doesn't walk over only to give up.
10. As a player, I want the companion to still build waiting blueprints before repairing, so that its Repair task behaves as it does today.
11. As a player, I want the companion to still fight an imp that comes within reach while on the Repair task, so that camp work never leaves it defenceless.
12. As a player, I want my hero to still build or repair from a pointer command, so that the controls don't change.
13. As a player, I want either kid that goes Down to stop hammering at once, so that a Down kid never keeps working.
14. As a player, I want either kid's head to look at the site it works on, so that the look-at stays right after the change.
15. As a player, I want the hammer beat to stay in time with the build's progress for both kids, so that the work still reads as hammering.
16. As a player, I want the attack cooldown, healing over time and Down to behave exactly as before in both roles, so that fighting and recovering feel unchanged.
17. As a player, I want my hero's movement to keep its acceleration and the play-area limit, so that steering feels the same.
18. As a player, I want the companion to keep its nav walker, with its re-path, sidestep and hop-free, so that it doesn't get stuck more than today.
19. As a player, I want gathering to keep looking and facing right in both roles, so that the shared frame changes nothing on screen there.
20. As a developer, I want building and repairing to live once, in Hero, so that I fix a work bug in one place.
21. As a developer, I want one reach per job, so that the two roles can't drift apart again.
22. As a developer, I want the companion's repair pace in the hero data, so that tuning it doesn't mean editing gameplay code.
23. As a developer, I want each role to supply only its own movement each frame, so that the shared frame can't drift between roles.
24. As a developer, I want one smoke scenario to run the same work-site checks against both roles, so that a difference between them fails a test.
25. As a developer, I want the existing checks on how each role chooses its work to keep passing unchanged, so that the refactor proves it kept behaviour.
26. As a developer, I want Hero's interface to use the glossary's words (work site, works a site), so that code and docs agree.
27. As a developer, I want the architecture doc's Hero section to say Hero owns site work and the shared frame, so that the next reader knows where to look.

## Implementation Decisions

- **Hero owns working a site.** Hero answers whether it is in reach of a given work site, and works a site for one frame once in reach. For a blueprint, working means advancing the build with the hammer beat and facing the site; for a damaged building, a repair tap each tap interval (0.7 s for the player's hero) with the hammer swing. It reports how the frame went: still working, finished (the blueprint is built or the building is whole), out of wood, or the site is gone. Finishing a build plays the cheer for either kid. Running out of wood shows the wood popup for either kid. Hero also reports the site it works as its work target, so the head look-at needs no role override.
- **Roles choose and walk; Hero works.** A role picks the site and walks the hero into reach with its own walker. The player's hero keeps its nav-path steering under a pointer command; the companion keeps its walker with the stuck watchdog. Neither role touches the hammer beat, repair taps or build progress any more. On out of wood, the player's hero drops its command and stands idle; the companion falls back to guarding the camp. The companion still checks for wood, and for a mob in reach, before it chooses to repair: that check is about choosing a task, so it stays in the role.
- **One reach per job.** Repair reach is 1.4 plus the target's radius, and build reach is 0.75 from the blueprint's footprint, for both roles. If the companion's walker struggles to get that close, it is tuned in the walker, not given a second reach.
- **Repair pace is hero data.** The tap interval stays a shared repair rule (0.7 s). The companion's slower taps (1.0 s) become a `companion_` field on the hero data, read the same way the other companion tuning is, replacing the constant in the companion's role.
- **Hero runs the shared frame.** Each physics frame, Hero ticks the attack cooldown and health; if the hero is Down, it stops the work (and its hammer beat) and does nothing else. Otherwise it clears the frame's work state, asks the role for its own step through one hook (the role moves the body however it moves it: the player's acceleration, friction and play-area limit; the companion's walker and stops), stops the hammer beat if no site was worked this frame, and then feeds the visual its speed and facing, and the gather facing and clip. The role hook is the only per-frame thing a role defines.
- **Gathering in the shared frame.** Facing the node and playing the gather clip while gathering moves into the shared frame. Both roles play the gather clip for the node at the role's gather play speed: today the companion always plays the generic gather, while the player's hero plays the node's own clip (chop, pick or gather). See Further Notes.
- **What stays in each role.** The player's hero: input, pointer commands, auto-attack scanning, the campfire and crafting command, items and the play-area limit. The companion: its tasks and task choice, its walker and watchdog, following and guarding. Neither keeps a hammer beat, a repair timer, a work-site override or a tool-busy flag.
- **Glossary.** **Work site** is in the glossary under Building (added in the grilling). Hero's interface uses it.
- **Docs.** The architecture doc's Hero section says Hero owns working a site and the shared per-frame step, and lists the role hook; the role controller sections lose their build and repair parts.

## Testing Decisions

- **What a good test is here:** it drives a real hero, in a real camp, through Hero's interface or the role's normal entry (a pointer command, the Repair task), and checks what the player would see: build progress, a building's health, wood spent, the cheer, the popup, where the kid stands. It never reads a role's private timers or the hammer beat's state.
- **One new smoke scenario,** a `hero_work_sites` script, runs the same checks against the player's hero and the companion:
  - a blueprint in reach is built to completion, and the kid cheers;
  - a damaged building in reach is repaired, spending wood per tap, at the player's interval for the player's hero and the companion interval for the companion;
  - running out of wood mid-repair stops the work with the wood popup; the player's hero ends idle and the companion goes to guard;
  - both roles stand within the one reach for each job;
  - going Down mid-work stops the work at once;
  - the head looks at the site while working.
- **Existing checks keep passing unchanged:** the build, repair and blueprint checks in the chapter run, run lifecycle and blueprint save scenarios, the companion task checks, and `hero_animation`'s look-at and work-clip checks. They are the proof that the refactor kept behaviour.
- **Validator:** the new `companion_` repair field is checked to be positive, like the other companion tuning.
- **Prior art:** `hero_animation.gd` already runs one check list against both roles (`_check_hit_stop(player, companion)`), which is the pattern to follow; `chapter_1.gd` and `run_lifecycle.gd` stage blueprints and damaged buildings.

## Out of Scope

- **Camp announcements and ability readiness:** the sibling spec, `.scratch/camp-announcements/spec.md`.
- **Role tuning resolved once** (the review's candidate 5): Hero keeps reading `companion_` fields by role for now.
- **How the companion chooses work,** its task list and the Repair task's priorities (blueprints first, then the most damaged building, the campfire first when low): unchanged.
- **New work kinds** (tinkering as its own job, crafting at a site) and any change to repair costs or build times.
- **The role controllers' other duplication** (for example the bandage lookup by group): not part of site work or the shared frame.

## Further Notes

- **A default the grilling didn't ask about:** the shared frame makes the companion play the node's own gather clip (chopping a tree, picking a bush) instead of the generic gather. It follows from "a role adds only what differs", and the clips exist since the hero animation work. If the user prefers the companion's generic gather, the role can keep that one difference through the hero data.
- **Balance check:** the companion's shorter repair and build reach means it walks slightly closer before working. Watch the companion's Repair task in the hand-play backlog for any new stuck spots by buildings.

## Tickets

In `issues/`, a chain, since each rewrites the same per-frame work code:

1. `01-hero-shared-frame.md`: Hero runs the shared per-frame step (prefactor).
2. `02-hero-works-a-blueprint.md`: building in Hero, both roles; starts the `hero_work_sites` smoke scenario.
3. `03-hero-repairs-a-building.md`: repairing in Hero, both roles; the companion's repair pace as hero data.

## Comments

- **2026-12-10, grilling:** the user agreed: roles walk, Hero works (Q1); one reach per job at the player's values (Q2); the companion's slower taps kept as hero data (Q3); both kids cheer (Q4); out of wood reported by Hero, with each role choosing what next (Q5); Hero runs the shared frame through one role hook (Q11); **Work site** in the glossary (Q12); one smoke scenario for both roles (Q13). Delivery as two specs, this one first (Q10).
- **2026-12-11, to-tickets:** the user approved three chained tickets (01 → 02 → 03), keeping building and repairing separate.
- **2026-12-11, done:** all three tickets built. Hero runs the shared
  frame and works a site (build and repair) for both roles; the roles
  only choose and walk. The `hero_work_sites` smoke scenario runs the
  same build and repair checks against both kids. The balance check in
  Further Notes (the companion's Repair task by buildings) stays for
  hand-play.
- **2026-12-11, review fixes:** the companion's chosen repair
  (`_repairing`, now `_chosen_repair`, with `is_new_choice` for the old
  `choosing`) is cleared whenever the repair breaks off: a blueprint, a
  new task, going Down and a fresh run, so a companion back on Repair
  beside the same building checks the wood again (new smoke check:
  back on Repair with no wood, no tap and no popup). `BUILD_REACH`,
  `REPAIR_REACH` and `FACE_MOTION_SPEED` are `@export` tuning on Hero
  (`build_reach`, `repair_reach`, `face_motion_speed`), still one value
  per job; the no-definition fallbacks are named (`UNDEFINED_PLAY_SPEED`,
  `UNDEFINED_REPAIR_TAP_SECONDS`). `action_play_speeds` reads every
  gather through `gather_speed(companion)`, so the generic gather is
  measured at the player's speed (clip checks and
  `art/review/game_numbers.json` updated). Hero ticks the repair tap in
  the Work sites section (`_tick_work_sites`), and the
  `_work_site_this_frame` pass-through is inlined. In the smoke
  scenario, the player's out-of-wood idle is waited on, and the fence,
  send-to-work and Down checks share helpers. Follow-up: `hero.gd` is
  large (about 950 lines); split it into smaller scripts by section.
- **2026-12-13, decision (repair taps):** the user chose that the first
  tap of a newly started repair lands at once; the tap interval only
  paces taps within one continuing repair. Before, a kid ordered back
  onto a repair within the interval of its last tap waited out the
  rest of it. A repair goes on while Hero works the same building every
  frame; a frame off it starts the next one afresh. New smoke check: a
  repair re-ordered just after a tap taps again at once, in both roles.
- **2026-12-13, done (split):** the follow-up above is done. `hero.gd`
  is split by part, with no change in behaviour: Hero keeps the frame,
  health and Down, progress, saving, gathering and the queries, and
  composes `HeroWork` (work sites), `HeroAttack` (cooldown and contact
  frame), `HeroTool` (signature tool tiers) and `HeroLook` (the head
  look), each in its own script in `game/scripts/characters/`. Hero's
  interface is unchanged; the player's hero reads `_work.beat.hits` and
  starts its swing-at-nothing cooldown with `_attacks.start_cooldown()`.
