# 03: Hero repairs a damaged building, in both roles

Status: done
Blocked by: 02

**What to build:** repairing moves into the shared **Hero** module, completing "Hero works a **Work site**". In reach (1.4 plus the target's radius, for both kids), Hero taps the damaged building back each tap interval, spending wood, with the hammer swing; the player's hero taps every 0.7 s and the companion every 1.0 s, now a `companion_` setting in the hero data instead of a constant in the companion's role. When the wood runs out mid-repair, Hero shows the wood popup for either kid and reports it; the player's hero then drops its command and stands idle, and the companion goes to guard the camp. The companion still checks for wood, and for a mob in reach, before it chooses to repair. After this ticket neither role keeps a hammer beat, a repair timer, a work-site override or a tool-busy flag.

- [x] One repair reach for both roles (1.4 plus the target's radius); the companion's 1.9 is gone.
- [x] The companion's repair interval is hero data (`companion_` field), checked positive by the validator, and its role constant is gone.
- [x] Out of wood mid-repair: the wood popup for either kid; the player's hero ends idle, the companion guards.
- [x] The role scripts hold no site-work state.
- [x] Smoke (`hero_work_sites`), for both roles: a damaged building in reach is repaired, spending wood per tap at that role's interval; running out of wood stops the work with the popup and the role's follow-up; the kid works from within the repair reach; going Down mid-repair stops the work; the head looks at the building.
- [x] Existing repair checks (chapter run, run lifecycle, companion Repair task) pass unchanged.
- [x] The architecture doc's Hero section lists working a site (build and repair) and the role hook; the role sections lose their build and repair parts.
- [x] `tools/check.sh` is green, including `SMOKE_FRAME_DELAY=40`.

## Comments

- **2026-12-11, implemented:**
  - **Hero:** `can_work`, `in_work_reach` and `work_site` know a
    damaged building too (`_damaged_of`): `Hero.REPAIR_REACH` 1.4 plus
    the building's radius for both kids, a tap each tap interval with
    the hammer swing (the interval ticks in the shared frame, so a kid
    arriving at a site taps at once), facing the building. `WorkReport`
    gained `OUT_OF_WOOD`: a tap with no wood shows the wood popup for
    either kid. `FINISHED` also means the building is whole again.
  - **Hero data:** `HeroDefinition.companion_repair_tap_seconds` (1.0,
    "Work" group) and `repair_tap_seconds(companion)` (the player's is
    the shared `Repair.TAP_SECONDS`); the validator checks it positive.
  - **Roles:** the player's REPAIR command shares the BUILD arm
    (`can_work` -> walk -> `work_site`, dropping the command on anything
    but `WORKING`); its `REPAIR_REACH` and `_repair_timer` are gone. The
    companion's Repair task walks until `in_work_reach`, then
    `work_site`; its `REPAIR_REACH` (1.9), `REPAIR_TAP_SECONDS` and
    `_repair_timer` are gone. It still checks for wood (and a mob in
    reach) when choosing a building, but not while it carries on
    repairing the one it worked last frame (`_repairing`), so running
    out mid-repair taps once more, pops the wood popup, and the next
    frame's wood check sends it to guard.
  - **Smoke:** `hero_work_sites` gains, for both roles: a fence at
    2 HP is fixed in four taps, one wood each, at 0.7 s (player) /
    1.0 s (companion), from within the repair reach, the head on the
    fence; with wood for two taps, the popup shows over that kid and the
    player's hero ends idle / the companion walks back within its guard
    radius; going Down mid-repair puts the hammer away at once and the
    fence gets no more taps. Red before: the companion repaired from
    2.50 m and never showed the popup.
  - **Visible changes:** the companion stands closer to a building it
    repairs (2.2 m from a fence's centre, was 2.7) and shows the wood
    popup when it runs out mid-repair. The player's hero re-commanded
    to repair within 0.7 s of its last tap waits out the interval
    instead of tapping at once.
  - **Docs:** the architecture doc's Work sites section covers repair
    and the role paragraphs lose their repair ticks; the design spec's
    repair section states the reach, the tap intervals and out of wood.
