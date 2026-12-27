# 02: Cheaper sun shadows

Status: done
Blocked by: 01

**What to build:** the sun's shadows cost much less for everyone, and look the same in normal play.

- [x] The sun's reach fits what the camera can see, in fewer maps.
- [x] The far forest still casts.
- [x] A small trial says whether outlines can stay out of the shadow maps cleanly; done if so.
- [x] The frame budgets are lowered to the new counts.
- [x] Before-and-after pictures (day, sunset by the forest, night, zoomed out) are in `captures/`.
- [x] The user approves the pictures.

## Comments

- **2026-12-27, built; waiting for the user to approve `captures/02-shadows-before-after.jpg`.**
  - The sun uses 2 maps over 36 m (4 over 45 m before). The far edge of the picture is about 32 m away at the widest zoom, and shadows fade only from 90% of the reach. One map saved no more and changed more of the picture.
  - Outlines stay out of the shadow maps: `outline.gdshader` writes no depth, so Godot treats the hull as see-through and never casts it.
  - The far forest still casts.

  | | Draw calls | Triangles | Frame time, software rendering |
  |---|---|---|---|
  | Day | 963 to 542 | 1.75 M to 1.09 M | 474 to 373 ms |
  | Night, 14 mobs | 990 to 644 | 2.02 M to 1.39 M | 550 to 400 ms |
- **2026-12-27:** the user approved the pictures. CI is green. How much it helps on the user's laptop is still to be measured, with the playtest log of the builds before and after.
