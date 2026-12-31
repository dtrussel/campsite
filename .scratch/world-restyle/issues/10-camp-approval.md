# 10: The user approves the camp

Status: ready-for-human
Blocked by: 02, 03, 09

**What to build:** The user looks at the finished camp in pictures and plays it on their laptop, before the look goes on to the rest of the map.

- [x] The user approves the day, sunset, night and night-fight pictures.
- [ ] Played on the user's laptop: a steady 60 fps on Medium and at least 30 on Low, with a full night on the field. The laptop's model and the numbers are noted below.
- [ ] Nothing in play feels worse: walking, building, gathering, seeing mobs.
- [ ] Whether the mobs look out of place is noted; if so, they get their own feature.

## Comments

**2026-12-31, to watch on Low:** `max_lights_per_object` is 16 instead of 8 (ticket 09). It is a project-wide setting that Godot reads once at start-up, so Low cannot have its own value. If Low is slower than 30 fps at night in a camp full of torches, try 8 in `game/project.godot` first; the campfire's stones may then turn blue-grey again.

**2026-12-31: ready for the user.** Pictures: `captures/camp-final-*.webp`. For the laptop, also look at a camp full of torches and lanterns at night: tickets 06 and 09 changed how lamps light the ground (`GroundGlow`) and let 16 lamps instead of 8 light a model. High is darker than Medium at sunset; it already was at the start (`captures/light-sunset-before-after.webp`).

**The user approved the look from the pictures** (asked to check the ground and the berry bush in particular), which also closes the look boxes of 06 and 07. Still open: the laptop test, so 11 and 12 stay blocked. Build to try: CI run 52902643255, artifact `Campsite-0.25.0-playtest1`, kept until 2027-01-14.

**The user chose to start 11 and 12 before the laptop test**, knowing some of it may need redoing if Medium is too slow. This ticket stays open for the test.

**Build to try now:** CI run 52937848428, artifact `Campsite-0.25.0-playtest1` (commit 8f7f793, the whole finished map), kept until 2027-01-14. It replaces the one above. When the test is in and fine: tick the boxes, set this ticket and the spec to `done`, and update the roadmap row.
