# 11: Unlocked buildings, starting with the Scarecrow

Status: done
Blocked by: 02

**What to build:** Winning Chapter 1 opens the Scarecrow for good. From rank 2 on, it can be built, and imps near it go for it instead of the campfire.

- [x] One list says which building is unlocked by which badge or chapter, and asks the profile. Nothing new is stored in the profile.
- [x] A profile that already won Chapter 1 has the Scarecrow at once. Deleting the profile locks it again.
- [x] A building not yet unlocked is not in the build bar. One that is unlocked shows a padlock below rank 2.
- [x] The end screen of the run that unlocks a building names it. One unlocked by a badge during a run is told by toast and can be built in that run.
- [x] The scrapbook says what opens a building: on the badge, or, for a chapter, on the chapter's badge.
- [x] Imps within 6 m go for the Scarecrow instead of the campfire until it falls, and still turn on a hero who comes close. Beasts treat it as any building. Gremlins and the Moon-Eater ignore it.
- [x] Only one can stand or be under construction at a time; the bar says so.
- [x] It is saved, repaired, moved and dismantled like other buildings. A run in progress keeps one it has, whatever the profile says.
- [x] It has a model, an icon and a place in the warm-up. Its *start* cost and HP are noted under Comments.
- [x] Unit tests cover the list against a fresh and a won profile. The validator fails on an unknown badge, chapter or building. Smoke checks cover the lure, and that a beast and a gremlin are not lured.
- [x] `tools/check.sh` passes.

## Comments

Done. The list is `BuildingUnlocks.list` (`game/scripts/meta/building_unlocks.gd`): building id to `{CHAPTER: n}` or `{BADGE: id}`. A new building adds its line there and `one_at_a_time = true` in its data where it applies; the bar, the lock, the toast, the scrapbook line and the end screen follow.

*Start* values: the Scarecrow costs 6 Wood and 1 Scrap, has 80 HP (a Watch Post's), takes 4 s to build and lures from 6 m (`Scarecrow.lure_radius`). It stands last on the bar, so no number key moves.

Choices:
- An imp once lured stays with that Scarecrow until it falls or a hero comes close; afterwards the 6 m count again.
- Which mobs are lured is data (`MobDefinition.follows_lures`, imps only). A blueprint lures nobody.
- After the one Scarecrow is placed, build mode stays on with "Only one at a time" on the bar, so a click still takes the blueprint back.
- A profile imported from the old `story.cfg`, which never recorded a win, counts as having beaten Chapter 1 if it had started Chapter 2 (`Profile.has_beaten_chapter`), as the Chapter 2 and Endless locks do.
- Debug and playtest builds do not open the buildings, though they open every chapter.
- The balance sim does not build one yet.
- `chapter_1.gd`'s "the slam lands at impact" failed once in a stalled pass. It is a race in the test, shown on the code without this ticket too: its loop could give up in the very frame whose timers land the slam. It now lets that frame finish.
