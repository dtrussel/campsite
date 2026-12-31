# 13: Title and hero select, final pictures, and the art direction

Status: done
Blocked by: 11, 12

**What to build:** The first screens look right in the new world, the user approves the whole, and the next modeller can follow the new look from the docs.

- [x] The title (also with Mum home and the little golem by the fire) and hero select look right, and their texts are easy to read. The way from the loading paintings into the camp looks right too.
- [x] The tent and outfit tints still look right.
- [x] The user approves the final pictures.
- [x] The art direction and the art README describe the new ground, plants, day colours and dressing rules, with the palette measured again.
- [ ] The spec is `done` and the roadmap row updated.

## Comments

**2026-12-31, built.** Pictures, the code from before the feature on the left and now on the right, all on Medium: `captures/final-day.webp`, `final-sunset`, `final-night`, `final-night-fight`, `final-title` (as it opens, from the back, with Mum home), `final-hero-select` (the same save on both sides: a new one, and one with badges) and `final-groves` (the four groves by day).

**Left for the user:** the first three boxes. **Left open on purpose:** the spec and this ticket are not `done` before the final pictures are approved, the laptop test (ticket 10) is made and the code is reviewed; the roadmap row says so.

- **Title:** seen from seven sides of its slow round, with Continue, a locked chapter, Endless, and Mum and the golem. Its right side was bare, and from the back the edge of the ground showed as a black strip. Now a ring of woods stands behind the wall, for the title and hero select only (`WorldDressing.close_horizon`), and their ground runs on into the fog. The small lines under the buttons have a wider dark outline, as the canvas behind them is paler now. The golem sits on the picnic blanket.
- **Hero select:** a jack-o'-lantern that ticket 12 moved touched the end of "Survive 3 nights by the campfire"; it is hidden there.
- **Loading into the camp:** the painting fades into the help screen over the camp, without a flash or a wrong frame. No change. One painting's fade was looked at.
- **Tints:** all six outfits and five tents, on hero select and in the camp by day. No change needed.
- **Resin pines:** the tips are closed to a golden point instead of an open ring of dark leaves. Same triangles and size; the green pines' files are untouched.
- **The camp is as approved:** its day picture differs in 850 of 921,600 pixels, all at the pine in the top left corner; sunset, night and night fight in 400 to 620.
- **Sunset in the groves and lanes, and Low and High by night:** looked at in all four groves, four lanes and four edges on every level. Nothing broken, nothing changed. `tools/world_views.sh` now takes `groves` and `lanes` at sunset too.

**Measured, title and hero select** (draw calls / triangles in thousands, the most of seven title views): before the feature 349 / 925 on Medium and 223 / 562 on Low, now 372 / 878 and 242 / 538. Hero select 379 / 781 → 392 / 745 and 278 / 447 → 299 / 433.

**Still weak**

- At sunset the forest's leaf floor is a strong wine red, more than before the feature, and the clay pits are orange on orange. On High the Fairy Ring and the ends of the east and south lanes lie wholly in the far trees' shadow then (the mobs' own glow still shows them). On Low some ferns are nearly black at sunset. The knobs would be `leaves_tint` (also changes the day) and the sunset palette (also changes the approved camp), so this is the user's call.
- The title's far woods are dark shapes with little detail, and the picture is darker at the top than it was.
- On hero select, with many badges, the "Start with" row lies over the heroes' hair and forehead. It did before.
- The Woodlot's trees and one northern pine still hide a hero behind them.

**Not checked:** a real graphics card, title and hero select on High. (Other window sizes, the omens' nights and the boss night: see below.)

**2026-12-31, after the code review**

- **Load time** against `4032b57` (before the feature), in ms, software renderer at 1280x720 on Medium, a temporary scene as in ticket 06, seven starts of each in turn. Median (lowest to highest):

  | | Before | Now |
  |---|---|---|
  | Load the scene | 757 (739-811) | 919 (798-1151) |
  | Build the camp | 654 (645-724) | 688 (672-990) |
  | First frame drawn | 1151 (1049-1531) | 1113 (1043-1417) |
  | **First open, all** | **2593 (2454-3058)** | **2733 (2553-3423)** |
  | Open the camp again | 733 (630-829) | 723 (671-1068) |

  About where it was: some 0.15 s more on the first open, nearly all of it in loading the scene, and nothing the second time. Not fixed. A real graphics card is not measured.
- **Makes way:** the pond's boulders, the old stump, the jack-o'-lanterns and the two patches of brown mushrooms could be built on and stayed visible; they make way now. Trees, pines, lantern posts and the signpost can still be built on and stay. The Moon Lantern's shrine has no collider either: a building can stand in it. The validator names any dressing that does neither.
- **Lamps on the ground:** on Low their picture is half as fine and painted every other frame; no pixel in the four camp views differs by more than 3%. On every level it is painted only when a lamp has changed.
- **The approved camp is unchanged:** in the four views on Medium 99 to 445 of 921,600 pixels differ from the build before this review, at most 7 of them by more than 3%.
- **Also looked at:** all four omens' nights and the Moon-Eater's night in Chapter 2 on Medium, and the title, hero select, day, night and boss at 1920x1080, 1024x768 and 1280x800. The game keeps 16:9 and puts bars above and below, so the layout is the same everywhere. No new clashes. Low and High at sunset, at night and in a night fight: `captures/camp-final-levels-dusk-night.webp`.

**2026-12-31: the user approved the final pictures** (`captures/final-*.webp`), title and hero select among them. The tints and the fade from the loading paintings were judged by the implementer, not shown to the user.

- **Sunset outside the camp stays as it is.** The user was offered a fix first (wine-red leaf floor, clay pits hard to see, places wholly in shadow on High) and approved without it.
- **Last box:** the roadmap row is updated; the spec becomes `done` with ticket 10, the laptop test.
