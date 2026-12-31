# 01: The same views, before and after

Status: done
Blocked by: None (can start immediately)

**What to build:** One command takes the pictures this feature is judged by, always from the same spots: the camp by day, at sunset, at night, and in a night fight. It can take them at a chosen graphics quality, and reports the day view's brightness beside the style target's.

- [x] Two runs of the same build give the same framing, mobs and messages in every view.
- [x] The night fight shows both heroes, several mobs, a hurt building, a banner and a speech bubble at once.
- [x] The darkest 5%, median and brightest 5% of the day view are printed beside 52 / 122 / 187. A guide, never a pass or fail.
- [x] It finishes in about a minute, so it can run after every change.
- [x] The pictures of today's game on Medium are saved as this feature's baseline, replacing the first ones.

## Comments

Done. `tools/world_views.sh <out folder> [low|medium|high] [view ...]` (the scene is `game/tests/sim/world_views.gd`) saves `day`, `sunset`, `night` and `night-fight` as PNG.

- All four take about 25 s on the 4-core container. Two runs of one build gave the same pictures pixel for pixel, and a view taken alone matches the one from a full run.
- Each picture prints a line with its camera, health, mobs and messages. The command fails if the night fight lacks anything listed above.
- The fight has Leo unhurt and Nela hurt, five imps (two hurt, one slowed), a Bramble Beast at a battered wall, the lantern's ring, two damage numbers, a banner with a subtitle, and both heroes' bubbles. As in today's game, the banner covers Leo's bubble: ticket 03's case.
- **Day brightness today on Medium: 45 / 118 / 180**, not the spec's 72 / 119 / 173. That was another frame, with blur on Soft and the day banner up. In this framing the shadows are already darker than the target's 52, so compare new pictures with 45 / 118 / 180. (High 39 / 118 / 179, Low 83 / 124 / 177.)
- The brightness measure has a unit test, `test_view_brightness.gd`, which holds it to the spec's numbers for the style target.
