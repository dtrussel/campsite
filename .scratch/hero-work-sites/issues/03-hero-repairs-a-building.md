# 03: Hero repairs a damaged building, in both roles

Status: ready-for-agent
Blocked by: 02

**What to build:** repairing moves into the shared **Hero** module, completing "Hero works a **Work site**". In reach (1.4 plus the target's radius, for both kids), Hero taps the damaged building back each tap interval, spending wood, with the hammer swing; the player's hero taps every 0.7 s and the companion every 1.0 s, now a `companion_` setting in the hero data instead of a constant in the companion's role. When the wood runs out mid-repair, Hero shows the wood popup for either kid and reports it; the player's hero then drops its command and stands idle, and the companion goes to guard the camp. The companion still checks for wood, and for a mob in reach, before it chooses to repair. After this ticket neither role keeps a hammer beat, a repair timer, a work-site override or a tool-busy flag.

- [ ] One repair reach for both roles (1.4 plus the target's radius); the companion's 1.9 is gone.
- [ ] The companion's repair interval is hero data (`companion_` field), checked positive by the validator, and its role constant is gone.
- [ ] Out of wood mid-repair: the wood popup for either kid; the player's hero ends idle, the companion guards.
- [ ] The role scripts hold no site-work state.
- [ ] Smoke (`hero_work_sites`), for both roles: a damaged building in reach is repaired, spending wood per tap at that role's interval; running out of wood stops the work with the popup and the role's follow-up; the kid works from within the repair reach; going Down mid-repair stops the work; the head looks at the building.
- [ ] Existing repair checks (chapter run, run lifecycle, companion Repair task) pass unchanged.
- [ ] The architecture doc's Hero section lists working a site (build and repair) and the role hook; the role sections lose their build and repair parts.
- [ ] `tools/check.sh` is green, including `SMOKE_FRAME_DELAY=40`.

## Comments
