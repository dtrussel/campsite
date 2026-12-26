# 04: The other banners and toasts, the restore hold, and the perk pick

Status: done
Blocked by: 01

**What to build:** the rest of the announcements move into Announcements: the Moon Lantern's glow stages, the first torch crafted, a companion going down, a day chest appearing, and "Level up!" for the player's hero, which is held back while a saved run is being restored. Toasts for a badge earned, a journal page found and a hero taking a perk go through it too; the perk system announces its toast instead of looking up the HUD. The perk pick becomes a separate request to Announcements that answers with the chosen perk (or the auto-pick); the HUD's picker draws it as today, and the recorder answers at once with the first card. No banner shows while a perk pick is open.

- [x] Lantern, torch, companion down, day chest and level-up banners from Announcements, as today; no level-up banner during a restore.
- [x] Badge, journal page and perk toasts from Announcements.
- [x] The perk system requests the pick from Announcements and gets the perk back; it no longer looks up the HUD for the picker or toasts.
- [x] No banner shows while a perk pick is open.
- [x] Smoke (recorder): each banner and toast; no level-up banner while restoring; no banner during a pick; the pick answered by the recorder.
- [x] Existing perks, badges, journal and starting-perks smoke checks pass, moved off HUD private fields where they touch these.
- [x] `tools/check.sh` is green, including `SMOKE_FRAME_DELAY=40`.

## Comments

- **2026-12-12, implemented:** `Announcements` gains a "Progress" section (level-up, held while restoring; lantern stages and torch; companion down, hooked through `node_added` on heroes and the lantern; day chest banner and page toast; badge toast) and a public `toast(text, icon, color)`, which `PerkManager` uses for the companion's perk. The perk pick is `Announcements.pick_perk(cards, auto_pick_seconds, on_picked) -> bool` (false with no display, and the caller takes the first card), with `is_picking_perk()` and `close_perk_pick()`; banners are dropped while a pick is open. The display interface gains an optional `close_perk_pick()`. The HUD implements `pick_perk`/`close_perk_pick` (its `show_perk_picker` and `is_banner_hidden` are gone) and keeps the lantern chime. `PerkManager.picker()` is gone (tests use `PerkPicker.find(tree)`), `picker_opened` now carries the cards, and `close_picker()` drops level-ups queued behind the pick instead of re-dealing them. The recorder can hold a pick open (`hold_perk_picks`, `answer_perk_pick`). Smoke: `scenarios/announcements_progress.gd`; badges and journal toasts assert on the recorder; the perk banner check reads the HUD's labels through the new `_label_on_screen` helper in `smoke_scenario.gd` (`announcements.gd` keeps its own `_shown_label` copy, for the HUD cleanup to fold in).

