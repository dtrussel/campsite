# Camp building and progression

Status: done

Agreed with the user on 2026-12-31 in a `/grill-with-docs` session on "improve base building and add progression". The terms (camp rank, upgrade, unlock, campsite, blueprint, work site) are in `GLOSSARY.md`. Tickets 01&ndash;15 are in `issues/`; 01, 03 and 04 can start at once. This is the first of two projects; the second, a new campsite, is outlined under Further Notes and gets its own spec after the user has played this one.

## Problem Statement

All seven buildings are on offer from the first minute, held back only by their cost. A building is placed once and never gets better, and once finished it can be neither moved nor taken down. So after about day 2 there is little left to decide, and every run's camp grows the same way.

Placing is fiddly: fences are laid one by one and do not line up. There is no build menu to look at, only number keys to remember.

Nothing about building carries over between runs, so winning a chapter does not change how the next camp is built.

The balance adds to it. In the sim, a prepared player who gets past night 3 finds nights 4&ndash;10 no harder, so a stronger camp would have nothing to stand up to.

## Solution

- The camp has a **camp rank** from 1 to 3, raised by improving the campfire. Each rank opens buildings and upgrades. Every run starts at rank 1.
- Defensive buildings have **upgrades**, hammered up in place. The Watch Post offers a choice of two.
- A **Gate** lets heroes through a closed ring of fences.
- Winning chapters and earning the Gatherer badge **unlock** three new buildings for good: the Scarecrow, the Berry Planter and the Camp Bell.
- Fences snap together and are drawn as a line. By day, finished buildings can be moved or dismantled.
- **B** opens a build bar with pictures, costs and padlocks. A click on a building opens a card with what can be done to it.
- Nights from 4 on get harder, so rank 3 and upgrades matter.

## User Stories

**Camp rank**

1. As a player, I want my camp to grow in ranks, so that I have something to work toward each day.
2. As a new player, I want only a few buildings at first, so that I am not lost in choices.
3. As a player, I want to choose when to raise the rank, so that I can weigh it against building more now.
4. As a player, I want to see the campfire change with each rank, so that I can see how far my camp has come.
5. As a player, I want to be told what a new rank opened, so that I try it.
6. As a player, I want each rank to make the campfire tougher, so that ranking up helps at once.
7. As a player, I want what I need for night 3 to open early, so that a first run can be won.
8. As a player who continues a run, I want my camp rank kept.
9. As a player with a run saved before this change, I want to keep everything I had, with nothing locked away.
10. As a player starting a new run, I want to start again at rank 1, so that every run has a build-up.

**Upgrades**

11. As a builder, I want to upgrade a building where it stands, so that good spots stay useful.
12. As a builder, I want my early fences to become walls for only the difference in cost, so that they were not wasted.
13. As a builder, I want to choose what my Watch Post becomes, so that my camp suits my plan.
14. As a player, I want an upgraded building to look different, so that I can read my camp at a glance.
15. As a player, I want a building to keep working while it is upgraded, so that upgrading does not open a hole.
16. As a player, I want my sibling to work on upgrades on the Repair task, so that they are useful helpers.
17. As a player, I want to take back an upgrade nobody has started on, so that a wrong click costs nothing.

**Placing**

18. As a builder, I want fences to snap end to end, so that there are no gaps I did not mean.
19. As a builder, I want to drag a whole line of fence, so that a wall takes one move.
20. As a builder, I want to see how much of a line I can pay for, so that I am not surprised.
21. As a builder, I want a gate, so that I can close my ring without locking myself in.
22. As a player, I want a gate to be a weak spot, so that where I put it matters.
23. As a builder, I want to move a finished building by day, so that I can answer the night's omen or fix a mistake.
24. As a builder, I want part of the cost back when I dismantle something, so that I can change my plan.
25. As a player, I want moving to be off at night, so that fights are about what I prepared.

**The screen**

26. As a young kid, I want to pick buildings by their picture, so that I do not need to remember numbers.
27. As a player, I want to see locked buildings and what opens them, so that I know what comes next.
28. As a player, I want to see what each building costs and whether I can pay, so that I can plan my gathering.
29. As a player who knows the keys, I want number keys to work still.
30. As a player, I want one click on a building to show what I can do with it, so that upgrading is easy to find.
31. As a player, I want right-click to repair and to craft as before, so that my habits still work.

**Unlocks**

32. As a returning player, I want winning Chapter 1 to open a new building, so that the next run plays differently.
33. As a returning player, I want unlocked buildings to be other ways to play and not simply better, so that a new player is not far behind.
34. As a player, I want to be told when I unlock a building, so that I look forward to using it.
35. As a player who won chapters before this change, I want the unlocks I have already earned.
36. As a player, I want a Scarecrow that draws imps off the campfire, so that I can choose where to fight.
37. As a player, I want a Berry Planter, so that I can spend my day on something other than berries.
38. As a player, I want the planter to tempt gremlins, so that it needs guarding.
39. As a player, I want a Camp Bell to ring once a night, so that I can save a bad moment.

**Difficulty**

40. As a player in Chapter 2 or Endless, I want later nights to grow harder, so that upgrading my camp pays off.
41. As a Chapter 1 player, I want nights 1&ndash;3 as fair as they are now.
42. As a kid of about 7, I want to be able to win Chapter 1 without any upgrades.

## Implementation Decisions

Numbers marked *start* are first values to tune. They live in data or exported fields, not in logic.

**Camp rank**

- The camp rank is run state, held by the campfire, which already is a saving system. It never drops during a run and resets to 1.
- It is raised at the campfire's crafting panel and finishes at once, as the Stone Hearth does today. The Stone Hearth recipe is replaced by two rank recipes, and only the next rank is listed (as tool tiers are).
- Raising the rank heals the campfire fully, so it works only by day: in the day and sunset phases, not at night or dawn. At night the recipe is listed but says "By day only".

| Rank | *Start* cost | Campfire max HP | Opens |
|---|---|---|---|
| 1 | &ndash; | 150 | Wooden Fence, Gate, Storage Crate, Crafting Table (and torches and the first tool tier, as now) |
| 2 | 10 wood, 5 stone | 175 | Snap Trap, Watch Post, Reinforced Wall, the unlocked buildings; upgrades of the Wooden Fence, Gate and Snap Trap |
| 3 | 5 clay, 8 stone, 2 scrap | 225 | Glow Lantern; upgrades of the Watch Post, Reinforced Wall and Glow Lantern |

- Costs must fit the stash cap of 20 without a Storage Crate.
- Rank 2 has a look of its own (a ring of stones); rank 3 is the present Stone Hearth. The panel calls them "Stone Ring" and "Stone Hearth".
- The rank a building or upgrade needs is a field in its data. One place answers whether a building is on offer now, and the build bar, the number keys, placing and the card all ask it.
- A banner through Announcements names what a new rank opened.
- Tool tiers are not tied to the rank.

**Old saves**

- A save without a camp rank continues at rank 3, with a campfire maximum of 225 HP, its saved HP (no free heal) and all its buildings.
- A finished building whose paid cost is unknown counts as having cost its definition's cost.

**Upgrades**

- An upgrade is data on the building definition: what it becomes, its cost and its rank. A building may offer more than one; only the Watch Post does. The result is a building definition of its own that is not offered in the build bar unless it was before (the Reinforced Wall is).

| Building | Becomes | *Start* effect | Rank |
|---|---|---|---|
| Wooden Fence | Reinforced Wall | as today (150 HP) | 2 |
| Gate | Reinforced Gate | 150 HP | 2 |
| Snap Trap | Wide Trap | each snap catches up to 3 imps, still one of its 5 snaps | 2 |
| Watch Post | Long Sling Post | reach 8 m instead of 5 m | 3 |
| Watch Post | Boulder Sling Post | hits every mob within 1.5 m of its target | 3 |
| Reinforced Wall | Bramble Wall | a mob that bites it takes 2 damage a bite | 3 |
| Glow Lantern | Big Lantern | reach 7 m instead of 5 m, light and mob effects both | 3 |

- The fence's upgrade costs what the wall costs less what the fence costs, item by item and never below 0. Other upgrade costs are *start* values the implementer picks at about the building's own cost, using clay, scrap and shards where they fit.
- Ordering an upgrade pays for it and makes the building a **work site**. A hero hammers it up as they do a blueprint: the player's hero by going to the oldest site or by right-click, the companion on the Repair task, which builds before it repairs. The new shape shows as a ghost over the old one.
- Until it is finished the building works, blocks and takes damage as the old one. When it is finished, the damage it had carries over as missing HP, so upgrading is no free repair, and a Snap Trap keeps the snaps it has used.
- An upgrade nobody has started on can be taken back for a full refund, as a blueprint can. If the building is destroyed first, what was paid is lost.
- Upgrades can be ordered at any time, as buildings can be placed at any time. Only moving, dismantling and ranking up are limited to the day.
- A finished upgrade gives the build XP. It does not count toward the Builder badge.
- Builder's Knack takes its 1 Wood off an upgrade's cost too. All costs go through the same function as today.
- Upgrades under way are saved and restored with their progress and what was paid.

**Gate**

- *Start:* 40 HP, 4 wood, the width of a fence, rank 1. Heroes walk through it in either role; mobs are blocked and chew it. Paths lead through it. It opens as a hero comes near, for looks only.
- Mobs keep walking straight at their target: they do not seek the gate out.

**Placing**

- Fences, walls and gates form one family that snaps end to end: near the end of a standing one or of a blueprint, the ghost lines up with it, in the same direction or at a right angle. R still turns it.
- Dragging with the left button places a straight line of the chosen fence or wall (not gates). Each piece is its own blueprint with its own cost. Pieces that do not fit or cannot be paid for are red and are skipped, counted from where the drag began. A plain click still places one.
- **Move** (day and sunset): the building becomes the placement ghost, with no cost and no hammering. It keeps its HP, snaps and upgrades. Cancelling, or nightfall, leaves it where it was. A building being upgraded cannot be moved.
- **Dismantle** (day and sunset): gives back half of everything paid for it, upgrades included, rounded down per item, whatever its HP. What does not fit in the stash is lost, and the card shows what comes back before the click. So finished buildings must keep and save what was paid. A building being upgraded must have its upgrade taken back or finished first.
- The nav mesh and the dressing that makes way follow a moved, dismantled or upgraded building.

**Build bar and building card**

- B opens and closes build mode as now, with a bar of buildings along the bottom: picture, cost, and a dimmed look when it cannot be paid. It replaces today's build hint.
- Buildings the rank does not open yet are shown with a padlock and "Needs camp rank 2". Choosing one says so and does not place it.
- Buildings the profile has not unlocked are not in the bar. How to unlock them is told in the scrapbook, on the badge or chapter that opens them.
- Number keys follow the bar: 1&ndash;9, then 0. An eleventh building is by click only.
- Outside build mode, left-clicking a finished building opens a small card beside it with its name, HP, upgrades (cost, rank, effect), Move and Dismantle, and the reason when one is off. It closes on Esc, a click elsewhere, or when the building is gone. The game does not pause.
- Right-click repairs a damaged building, sends the hero to a work site and opens crafting at the Crafting Table, as now. Left-click on a building no longer does those; on a blueprint, a mob, a resource and the campfire it stays as it is.

**Unlocked buildings**

- One list says which building is unlocked by what, in the manner of the starting perks' list, and asks the profile. Nothing new is stored: a profile that has already won a chapter or earned the badge has its buildings at once, and deleting the profile locks them again.
- All three need camp rank 2. The end screen names a building unlocked by the run; one unlocked by a badge mid-run is told by toast and can be built in that run.

| Building | Unlocked by | *Start* behaviour |
|---|---|---|
| Scarecrow | winning Chapter 1 | Imps within 6 m go for it instead of the campfire until it falls. An imp still turns on a hero who comes close. Beasts treat it as any building, gremlins ignore it, the Moon-Eater too. One at a time. |
| Berry Planter | the Gatherer badge | Grows 2 berries every 40 s and holds up to 6. A hero picks them as at a berry bush, and so does the companion on Gather. A gremlin goes for a planter with berries on it before the stash, and takes them. |
| Camp Bell | winning Chapter 2 | A hero rings it by hand, once a night: mobs within 8 m are stunned for 3 s, not the Moon-Eater. It is ready again at dawn, and whether it was rung is saved. One at a time. |

- Costs and HP of the three are the implementer's *start* values, about those of a Watch Post.
- Berries picked count as gathered. The Gatherer badge already unlocks Quick Hands; it now unlocks both.

**Difficulty**

- Nights 1&ndash;3 keep their numbers. From night 4 on, waves grow faster, in Chapter 2 and Endless. The levers and their order are those of fun-nights: how the mobs press the camp, what preparing is worth, then how many come.
- Chapter 1's targets stand, in the sim, over at least 20 seeds, for a hero who fights, as Leo and as Nela: prepared wins at least 70%, unprepared at most 30%, neither loses night 1. "Prepared" stays 4 fences, 1 Snap Trap, 2 torches and tool tier 1, which needs rank 2 by night 3 and no upgrades. Its campfire has rank 2's HP.
- New target for nights 4&ndash;7 of Chapter 2, without the Moon-Eater's night: of the runs that dawn on night 3, a camp at rank 3 with upgrades dawns on night 6 in at least 70%, and the "prepared" camp that never grew further in at most 30%.
- Endless to night 10 has no sudden wall for the upgraded camp.

**Art**

- New models from the Blender pipeline in the world restyle's look, within the prop budget: Gate, Reinforced Gate, Wide Trap, Long Sling Post, Boulder Sling Post, Bramble Wall, Big Lantern, Scarecrow, Berry Planter, Camp Bell and the rank 2 stone ring. Upgrades should reuse and add to the model they grow from. Each building gets its icon.
- Everything new is part of the warm-up, so nothing loads mid-night.

**Words**

- The help screen, loading tips, playtest README, HUD tooltips and building descriptions explain ranks, upgrades, the build bar, moving and dismantling. The descriptions that mention the Stone Hearth recipe change.

## Testing Decisions

- Test what a player would see, not how it is done. No new seams are needed; use the existing ones:
  - **Unit tests** for rules with no scene: which buildings are on offer at a rank and for a profile, upgrade costs, the dismantle refund, where a fence snaps and how a line is split and paid for, and the campfire's rank after save, load, reset and an old save. Prior art: the profile, run config and run rules tests.
  - **Smoke scenarios**, one new script per feature: ranking up (and not at night), upgrades (works meanwhile, damage carries over, saved half-done), the gate (a hero passes, a mob does not), lines, moving and dismantling, the build bar and the card, and each unlocked building. Prior art: the tool tiers, hero work sites, blueprint save and starting perks scenarios. Wait on conditions, not durations.
  - **The validator** for the new data: ranks from 1 to 3, upgrade targets that exist and lead in no circle, costs of known items within the stash cap, icons, and an unlock list naming real badges, chapters and buildings.
  - **The balance sim** for tuning: it learns the rank and the upgraded camp. It stays a tuning aid, not pass/fail.
  - **The frame budget**, which must still hold with an upgraded camp.
- Existing scenarios that place rank 2 or 3 buildings at once, craft the Stone Hearth or left-click a building to repair change with the ticket that changes the behaviour.
- Whether it is fun is judged by a person: a new hand-play ticket (see Further Notes).

## Out of Scope

- The new campsite (below) and making the world's layout swappable.
- A camp that carries over between runs, or into the next chapter.
- Decorating the camp.
- Upgrades of the Storage Crate and the Crafting Table.
- New mobs, perks, omens, badges (the scrapbook's 15 places are full), voice recordings and story beats.
- Mobs that find their way round walls or to the gate.

## Further Notes

- **Not from the user directly:** the night 4&ndash;7 win rates, the look of rank 2, the *start* numbers without a source in the grilling (the Gate's, the planter's store of 6, the walls' and slings' damage), that a damaged building refunds in full measure, and that locked-by-profile buildings are hidden rather than padlocked. Change them freely in tuning or review.
- **The sim gathers nothing,** so it cannot tell whether rank 2 is affordable by day 2 and rank 3 by day 3 or 4. A person has to play that.
- **Play before the next project.** When this is built, the user plays Chapter 1, ideally with a kid, before work on the campsite starts. The questions for that sheet: Did you know what to do next each day? Did you notice what a new rank opened? Did you upgrade, and which? Did you find Move and Dismantle? Did you close a ring, and use the gate? Is night 3 still fair? The older sheet in the hand-play backlog (ticket 11, fun nights) is still open and can be played in the same sitting.

### *Start* values that changed

The tables above hold the values agreed before building. Every other *start* value in them was built as written; these were changed in tuning (ticket 14), and the design spec has the final numbers:

| What | *Start* | Now | Ticket |
|---|---|---|---|
| Bramble Wall, damage to a mob a bite | 2 | 4 | 14 |
| Long and Boulder Sling Post, damage a shot | as the Watch Post, 2 | 4 | 09, 14 |
| Big Lantern, damage a second | as the Glow Lantern, 2 | 3 | 10, 14 |
| Night 4 on: "waves grow faster" | more mobs | as many mobs, but tougher, quicker and closer together, up to night 6 | 14 |

Values the spec left open (upgrade costs, the three unlocked buildings' costs and HP, snapping reach, the longest row, build times) are under the Comments of tickets 03 and 06&ndash;14.

### Settled in review

- **A stunned mob's blow is cancelled,** also one already on its way. That includes a Bramble Beast caught in a Snap Trap, so nights 2 and 3 are a touch easier.
- **The card shows an upgrade's rank only while it is not reached.** After that only the price is left to say.
- **Gremlins chew what shuts them out.** One that makes no headway for a second bites the building in its way, a closed Gate too, and one shut in with its loot bites its way out. They still slip round a fence they can pass.
- **Corners are judged by the fence line,** not by how deep a wall is. Walls at a corner stand where fences would, so an upgraded ring has no hole that cannot be filled. A piece close alongside another still needs its full depth.

### Agreed for the second project: the Lakeshore

Settled in the same session. It now has [its own spec](../lakeshore/spec.md), which counts where the two differ.

- One new **campsite**, with water on one side, so mobs come from three sides and press those harder. Much stone and clay, few trees.
- No Moon Lantern there: the story has one, by the tent at the first camp. Shards go to Glow Lanterns and tools. It is the builder's campsite, and a harder one.
- Played as a 3-night run without chapter story, opened by winning Chapter 1, and in Endless, opened with Endless itself. Each campsite keeps its own Endless record; the present record belongs to the first one.
- One opening card ("Mum's map shows a second camp by the lake. Maybe she came this way.") and one closing card. No dawn notes and no new clue.
- It does not count for the chapter badges. The others can be earned there, except Lantern Lighter.
- The title gets a Lakeshore button beside the chapters, and Endless asks for the campsite before hero select.
- Technically the first step is to make the world's layout, now fixed for one map, swappable.
