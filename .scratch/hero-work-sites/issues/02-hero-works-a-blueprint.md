# 02: Hero works a blueprint, in both roles

Status: ready-for-agent
Blocked by: 01

**What to build:** building a **Blueprint** moves into the shared **Hero** module. Hero answers whether it is in reach of a **Work site** (for a blueprint, within 0.75 of its footprint, for both kids) and works it for a frame once in reach: the hammer beat in time with build progress, facing the site, and a report of how the frame went (still working, finished, or the site is gone). Finishing a blueprint plays the cheer for either kid. Hero reports the site as its work target, so the head look-at needs no role override. The player's hero still builds from a pointer command, walking into reach with its nav path; the companion's Repair task still builds waiting blueprints first, walking into reach with its own walker. Neither role touches the hammer beat or build progress any more.

- [ ] One build reach for both roles (0.75 from the footprint); the companion's second build reach is gone.
- [ ] Both kids cheer when they finish a blueprint.
- [ ] Hero's interface uses the glossary's words: a hero works a work site.
- [ ] New smoke scenario `hero_work_sites`, running the same checks against the player's hero and the companion: a blueprint in reach is built to completion and the kid cheers; the kid works from within the build reach; going Down mid-build stops the work at once; the head looks at the site while building.
- [ ] Existing build and blueprint checks (chapter run, run lifecycle, blueprint save, companion tasks) pass unchanged.
- [ ] The architecture doc says Hero owns building a site.
- [ ] `tools/check.sh` is green, including `SMOKE_FRAME_DELAY=40`.

## Comments
