# 02: Mob arrivals and the boss bar

Status: done
Blocked by: 01

**What to build:** Announcements owns everything about mobs arriving. The first of each mob kind in a run is introduced with its description as the banner subtitle; the mob kinds met are **Run state**, so Announcements becomes a **Saving system** that saves, loads and resets them in the Run session's order (an old save without them loads as none met). It raises the banners for a boss rising, a building-breaker, a thief and the thief's theft and escape, holds a plain first sighting (the imp) about 2.5 s so the "Night" banner reads first (dropped if the run has ended by then), shows the boss bar when the boss rises, announces its phase changes and hides the bar when it is calmed. The HUD stops listening to mob spawns and forgets its first-sighting memory.

- [x] First sightings: introduced once in a run, again in a new run, not again after a Continue.
- [x] Met mob kinds saved and restored with the run; an old save loads as none met.
- [x] Banners for boss, building-breaker, thief, theft and escape as today; the imp's introduction comes after the "Night" banner.
- [x] The boss bar shown when the boss rises, phase banners, hidden when it is calmed.
- [x] Smoke (recorder): each of the above, including the save and Continue case.
- [x] Existing boss and chapter smoke checks pass, moved off HUD private fields where they touch these banners or the boss bar.
- [x] The architecture doc and the Run session's list of saving systems include Announcements.
- [x] `tools/check.sh` is green, including `SMOKE_FRAME_DELAY=40`.

## Comments

- **2026-12-12, implemented:** `Announcements` connects to each `MobSpawner` as it enters the tree (`SceneTree.node_added`) and owns the mob banners (boss, building-breaker, thief, theft, escape, the imp held `FIRST_SIGHTING_DELAY` and dropped once the run has ended), the boss's reach banner and its calming, and hands the display `show_boss_bar` / `hide_boss_bar`. It is a saving system (`"met_mobs"`, last of `RunSession.autoload_systems()`, before the world); the validator's saving-system check covers it. The HUD implements `show_boss_bar` / `hide_boss_bar` (its bar still follows health, the reach bar and the summoning pulse); its spawn listener, `_met_mobs`, `boss_bar_visible()` and `banner_subtitle()` are gone. Smoke: `announcements.gd` (first sightings, thief, Continue, old save, new run, imp after "Night", imp dropped at the run's end), `boss.gd` asserts the boss bar and its banners on the recorder (re-registering the HUD after the calm); the HUD-handler checks in `story.gd` moved into `announcements.gd`. Docs: architecture doc ("Mob arrivals and the boss bar", saving-systems table, restore order). Behaviour change: the met kinds now reset on a new run, not at the run's end.
