# 11: Unlocked buildings, starting with the Scarecrow

Status: ready-for-agent
Blocked by: 02

**What to build:** Winning Chapter 1 opens the Scarecrow for good. From rank 2 on, it can be built, and imps near it go for it instead of the campfire.

- [ ] One list says which building is unlocked by which badge or chapter, and asks the profile. Nothing new is stored in the profile.
- [ ] A profile that already won Chapter 1 has the Scarecrow at once. Deleting the profile locks it again.
- [ ] A building not yet unlocked is not in the build bar. One that is unlocked shows a padlock below rank 2.
- [ ] The end screen of the run that unlocks a building names it. One unlocked by a badge during a run is told by toast and can be built in that run.
- [ ] The scrapbook says what opens a building: on the badge, or, for a chapter, on the chapter's badge.
- [ ] Imps within 6 m go for the Scarecrow instead of the campfire until it falls, and still turn on a hero who comes close. Beasts treat it as any building. Gremlins and the Moon-Eater ignore it.
- [ ] Only one can stand or be under construction at a time; the bar says so.
- [ ] It is saved, repaired, moved and dismantled like other buildings. A run in progress keeps one it has, whatever the profile says.
- [ ] It has a model, an icon and a place in the warm-up. Its *start* cost and HP are noted under Comments.
- [ ] Unit tests cover the list against a fresh and a won profile. The validator fails on an unknown badge, chapter or building. Smoke checks cover the lure, and that a beast and a gremlin are not lured.
- [ ] `tools/check.sh` passes.

## Comments
