# 02: Hero works a blueprint, in both roles

Status: done
Blocked by: 01

**What to build:** building a **Blueprint** moves into the shared **Hero** module. Hero answers whether it is in reach of a **Work site** (for a blueprint, within 0.75 of its footprint, for both kids) and works it for a frame once in reach: the hammer beat in time with build progress, facing the site, and a report of how the frame went (still working, finished, or the site is gone). Finishing a blueprint plays the cheer for either kid. Hero reports the site as its work target, so the head look-at needs no role override. The player's hero still builds from a pointer command, walking into reach with its nav path; the companion's Repair task still builds waiting blueprints first, walking into reach with its own walker. Neither role touches the hammer beat or build progress any more.

- [x] One build reach for both roles (0.75 from the footprint); the companion's second build reach is gone.
- [x] Both kids cheer when they finish a blueprint.
- [x] Hero's interface uses the glossary's words: a hero works a work site.
- [x] New smoke scenario `hero_work_sites`, running the same checks against the player's hero and the companion: a blueprint in reach is built to completion and the kid cheers; the kid works from within the build reach; going Down mid-build stops the work at once; the head looks at the site while building.
- [x] Existing build and blueprint checks (chapter run, run lifecycle, blueprint save, companion tasks) pass unchanged.
- [x] The architecture doc says Hero owns building a site.
- [x] `tools/check.sh` is green, including `SMOKE_FRAME_DELAY=40`.

## Comments

- **2026-12-11, implemented:**
  - **Hero's interface** (new "Work sites" section in `hero.gd`):
    `can_work(site)`, `in_work_reach(site)` and
    `work_site(site, delta) -> WorkReport` (`WORKING`, `FINISHED`,
    `GONE`). `Hero.BUILD_REACH` is 0.75 from the footprint for both
    kids. `work_site` marks the site (look target, hammer beat), runs
    `BuildBeat` facing the site, adds build progress, and on finishing
    stops the beat and plays the cheer. `_set_down` now stops the beat
    and clears the worked site at once (before, it waited for the next
    physics frame, which a run ending that frame pauses).
  - **Roles:** the player's BUILD command is `can_work` -> walk with its
    nav path until `in_work_reach` -> `work_site`, dropping the command
    on anything but `WORKING`; its `BUILD_REACH` constant is gone. The
    companion's Repair task walks its walker until `in_work_reach`,
    then `_stop()` and `work_site`; its second build reach
    (`REPAIR_REACH - 0.6`, 1.3) is gone. The companion's walker gets to
    0.75 without tuning in the new scenario and in `chapter_1`.
  - **Smoke:** new `scenarios/hero_work_sites.gd`, Leo played and Nela
    as the companion, the same checks for both: a fence blueprint is
    built to completion from within the build reach (worst distance
    sampled on frames with progress), with the head on the site, and
    the kid cheers; going Down mid-build puts the hammer away on the
    same frame and the site gets no more progress (the test unpauses
    after the player's Down, which ends the run, so only the hero stops
    the work). Red before (companion at 1.21 m, no cheer; both kids
    still showing the hammer when Down), green after.
  - **Docs:** the architecture doc's Hero section has "Work sites"; the
    role paragraphs say they choose and walk while Hero builds.
  - **For ticket 03:** `in_work_reach`, `can_work` and `work_site` only
    know blueprints today (`_blueprint_of`); add the damaged-building
    branch (repair reach 1.4 + radius, the tap timer, `OUT_OF_WOOD` on
    `WorkReport`) there. Repair still uses `_work_site_this_frame` and
    `_build_beat.swing` from the roles. The scenario's helpers
    (`_send_to_build`, `_stand_down`) are the place to add a repair
    entry (`command_repair` / Repair task with no blueprint waiting).

