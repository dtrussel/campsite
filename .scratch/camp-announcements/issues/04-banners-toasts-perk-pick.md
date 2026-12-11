# 04: The other banners and toasts, the restore hold, and the perk pick

Status: ready-for-agent
Blocked by: 01

**What to build:** the rest of the announcements move into Announcements: the Moon Lantern's glow stages, the first torch crafted, a companion going down, a day chest appearing, and "Level up!" for the player's hero, which is held back while a saved run is being restored. Toasts for a badge earned, a journal page found and a hero taking a perk go through it too; the perk system announces its toast instead of looking up the HUD. The perk pick becomes a separate request to Announcements that answers with the chosen perk (or the auto-pick); the HUD's picker draws it as today, and the recorder answers at once with the first card. No banner shows while a perk pick is open.

- [ ] Lantern, torch, companion down, day chest and level-up banners from Announcements, as today; no level-up banner during a restore.
- [ ] Badge, journal page and perk toasts from Announcements.
- [ ] The perk system requests the pick from Announcements and gets the perk back; it no longer looks up the HUD for the picker or toasts.
- [ ] No banner shows while a perk pick is open.
- [ ] Smoke (recorder): each banner and toast; no level-up banner while restoring; no banner during a pick; the pick answered by the recorder.
- [ ] Existing perks, badges, journal and starting-perks smoke checks pass, moved off HUD private fields where they touch these.
- [ ] `tools/check.sh` is green, including `SMOKE_FRAME_DELAY=40`.

## Comments
