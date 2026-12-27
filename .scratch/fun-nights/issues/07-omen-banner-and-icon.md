# 07: The omen banner and clock icon

Status: done
Blocked by: 06

**What to build:** each morning, after Mum's note, a banner names tonight's omen and gives one tip ("Thieves' Night: guard the stash!"). Its icon stays beside the clock until dawn, with the name and tip on hover.

- [x] Smoke: the banner comes after the dawn story card, not over it, and waits for an open perk pick.
- [x] Smoke: the icon shows from morning to dawn, and right after Continue; there is none on night 1 or the Moon-Eater's night.
- [x] Smoke: Continue shows the omen without replaying Mum's note.
- [x] The four icons can be told apart at HUD size, and the tips read easily for a 7-year-old (screenshots under Comments).
- [x] Announcements decides when the banner shows; the HUD only draws it.
- [x] `tools/check.sh` passes.

## Comments

**2026-12-26, done.** The banner reads "Tonight: Thieves' Night!" with the omen's icon and tip under it. The icon stays right of the clock strip from the morning until dawn, with the name and tip on hover.

- **When the banner comes** is decided in `Announcements`: a short queue, "the morning's news", holds the day chest's banner and then the omen's. Each is handed once no story card or perk pick is open and the banner before it has gone. If a level-up cuts one off before it could be read, it comes again. Nightfall drops what is left.
- **The day chest's banner was never seen before this:** "Day N" was raised right after it and replaced it at once. It now has its turn between "Day N" and the omen, so the omen comes about 11 s into such a morning (about 4.5 s otherwise, or later if Mum's note is still open).
- **The display seam changed:** `show_banner(text, color, subtitle, icon)`; `icon` may be null.
- **Icons** (`omen_*.png`, 128 px, made by `render_icons.gd` from existing models and icons): three imps, the gremlin with an armful of wood, the Bramble Beast, and a torch in the black.
- **Stomping Night's tip** is now "Build fences far from camp and fight there!". The spec's "decoy" is a hard word for a 7-year-old.
- **Dark Night is darker:** the moon and sky give 70% of their light (`OmenDefinition.night_light_factor`, *start*). At 55% the gremlin and the beast were hard to see on the grass away from the fire.
- **Push badges** rise above the rescue plate while it shows: the bottom badge was almost wholly hidden behind it. The same goes for the build plate, which sits in the same place (not checked in a picture).
- New scenario `omen_banner.gd`; the banner check in `omens.gd` moved there. `screenshots.tscn -- <folder> omens` takes the pictures below, but for the mobs, which were staged for it.

![The four banners, and their icons enlarged](../captures/07-omen-banners-and-icons.png)

![Mobs away from the fire on a plain night, and on Dark Night](../captures/07-plain-night-and-dark-night.png)

![The push badge and the rescue plate, before and after](../captures/07-push-badge-and-rescue-plate-before-after.png)
