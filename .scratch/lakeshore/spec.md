# The Lakeshore, a second campsite

Status: ready-for-agent

Agreed with the user on 2026-12-31 in the `/grill-with-docs` session on camp building and progression, as the second of its two projects ([the first](../camp-building/spec.md) is done). The user played the first on 2027-01-01 and found the gameplay fine, so nothing in the outline changed. The outline left some things open; what was filled in here without the user is listed under Further Notes. Terms are in `GLOSSARY.md`.

## Problem Statement

Every run is played on the same **campsite**. After a few runs the player knows where each tree and lane is, and builds the same ring in the same place. Winning Chapter 1 opens new buildings, but no new ground to use them on. Endless, the mode played most often once the story is done, has only this one place too.

## Solution

A second campsite, the **Lakeshore**: a camp on a lake. The water closes the north side, so mobs come from three sides and press those harder. There is much stone and clay and little wood, and no Moon Lantern to help. It is the builder's campsite, and a harder one.

- Winning Chapter 1 opens it as a run of 3 nights, started from its own button on the title.
- Once Endless is open, it can be played on either campsite, each with its own record.
- It has an opening card and a closing card, and otherwise no story.

## User Stories

**Opening and choosing it**

1. As a player who has won Chapter 1, I want the end screen to tell me the Lakeshore is open, so that I know there is somewhere new to go.
2. As a player who won Chapter 1 before this existed, I want the Lakeshore to be open at once, so that I need not win it again.
3. As a new player, I want to see the Lakeshore on the title with what opens it, so that I have something to look forward to.
4. As a player, I want a Lakeshore button beside the chapters, so that I can start it in one click.
5. As a player, I want to choose my hero and companion for it as for a chapter, so that nothing new has to be learned.
6. As an Endless player, I want to be asked which campsite to play before I choose my hero, so that I can pick the ground I like.
7. As an Endless player, I want to see my record for each campsite where I choose, so that I know what to beat.
8. As an Endless player, I want my present record to stay with the first campsite, so that I lose nothing.
9. As a player, I want Continue to say where my saved run is, so that I know what I go back to.
10. As a player with a save from before, I want it to go on where it was, so that the update costs me no run.
11. As a player, I want Again on the end screen to start on the same campsite, so that I can retry at once.
12. As a player who deletes the profile, I want the Lakeshore locked again, so that a fresh start is one.

**Playing it**

13. As a player, I want the lake to close the whole north side, so that I can see at a glance where nothing will come from.
14. As a player, I want mobs to come from the east, south and west only, so that I can use the water in my defence.
15. As a player, I want each open side to be pressed harder than in the forest, so that the water is no free win.
16. As a player, I want the push warnings to point at the sides of this campsite, so that I can trust them.
17. As a builder, I want plenty of stone and clay, so that I can build walls and raise the camp rank early.
18. As a builder, I want wood to be scarce but never impossible to get, so that I have to choose what to spend it on.
19. As a player, I want berries and scrap to be there too, so that I can heal and reach camp rank 3.
20. As a player, I want the heroes, mobs and buildings to stay out of the water, so that nothing gets stuck or lost in it.
21. As a player, I want to fence right up to the water, so that the shore closes my ring.
22. As a player, I want loot never to fall where I cannot reach it, so that no shard is lost to the lake.
23. As a player, I want my companion to gather and build here as in the forest, so that it is as useful.
24. As a player, I want no Moon Lantern and no mention of one here, so that I do not look for it.
25. As a player, I want shards to go to Glow Lanterns, the Big Lantern and tools, so that they still matter.
26. As a player, I want omens, perks, ranks, upgrades and unlocked buildings to work as I know them, so that what I learned counts.

**Look and sound**

27. As a player, I want the Lakeshore to look like a place of its own by day and by night, so that going there feels like a trip.
28. As a player, I want it to belong to the same painted world, so that it is the same game.
29. As a player, I want each corner to be known by its look and its resource, so that I find my way without a map.
30. As a player, I want nothing to hide a mob from the camera, so that I lose no fight to the scenery.
31. As a player on a laptop, I want it to run as smoothly as the forest, so that I can play it at all.

**Story and keepsakes**

32. As a player, I want a card at the start that says why the kids are here, so that it belongs to their story.
33. As a player, I want a card when I win, so that it ends like something I did.
34. As a player in the middle of the story, I want no clue here that the chapters have not given, so that nothing is spoiled.
35. As a badge collector, I want to earn badges here that are not about a chapter or the Moon Lantern, so that playing here counts.
36. As a badge collector, I want winning here not to give me a chapter badge or open Chapter 2 or Endless, so that those stay earned.

**For those who build it**

37. As a developer, I want a campsite to be one piece of data and its scene, so that a third one needs no changes across the code.
38. As a developer, I want the first campsite to look and play exactly as before, so that the change is safe.
39. As a developer, I want the balance sim, the frame budget and the picture tools to take a campsite, so that the Lakeshore is measured like the forest.

## Implementation Decisions

**The campsite, as part of the run**

- The run config gets the campsite, fixed until the run ends. It is saved, and Again keeps it. A save without one is on the first campsite; a save naming an unknown one is treated as unreadable, as any bad save is today.
- A Lakeshore run of 3 nights belongs to **no chapter**. So nothing that asks for the chapter (story cards, the chapter badges, what a win opens) answers to it. An Endless run keeps its rules on either campsite.
- The run config also answers whether the campsite has a Moon Lantern. Nothing else asks for the campsite by name in order to decide a rule.
- On screen the first campsite is called **Hollow Wood**, and the second **the Lakeshore**. The names are needed only where one chooses.

**The layout, swappable (the first step)**

- Today's fixed plan (groves, pond, paths, lanes, spawn sides, chest spots, resource places, landmarks and what the forest wall is made of) becomes data of a campsite: a *campsite definition*. What asks the plan today (ground painting, grass, flowers, bushes, grove plants, yard, dressing, checks) asks the campsite in play.
- What only the first campsite has (its pond, woodlot and fairy ring, the tent's yard) is built by its own scene or dressing, not by conditions in the shared code.
- The heroes, campfire, camera, lighting, navigation and spawner are shared by both.
- **Nothing may change on the first campsite.** Its dressing stands in the same places and its frames draw the same; the pictures before and after are compared.
- The ground is painted for the campsite when a run loads, not once when the game starts, and the title and hero select keep showing the first.

**The Lakeshore**

- The lake takes the whole north side, from the east edge to the west, a few metres beyond the camp yard. The camera looks north, so the water is always in view behind the camp and hides nothing.
- Three lanes: east, south and west. The east and west lanes run along the shore.
- The corners, in the manner of the first campsite's groves. *Start* amounts:

| Where | What is there | Look |
|---|---|---|
| NW shore | 2 clay pits, 2 rocks | reeds, mud, an upturned rowing boat |
| NE shore | 3 rocks, 1 clay pit | boulders and gravel, an old jetty |
| SE | 2 berry bushes, 1 mushroom patch, 1 junk pile | a washed-out old camp: a torn awning, crates |
| SW | 2 trees, 1 pine | a few birches by stumps |

- For comparison, Hollow Wood has 4 trees, 3 pines, 3 rocks, 2 clay pits, 3 berry bushes, 2 mushroom patches and 2 junk piles.
- Wood must still pay for camp rank 2 (10 wood) and a few fences by the evening of day 2. If it does not, respawn times change before amounts.
- The water is not walkable and not buildable for anyone. A fence may stand with its end at the waterline, and then nothing passes between them. Loot that would fall into the water lands on the shore, and a stunned or knocked mob never ends up in it.
- No Moon Lantern stands there: no HUD counter, hint, prompt, bark or shard card speaks of one. In Endless there is no lit lantern either, which makes it harder than Hollow Wood's.
- No day chest: its pages are clues about Mum and the lantern.
- Shards drop as in the forest.

**Nights**

- Each campsite has its own numbers for the sides a push comes from, and may have its own wave sizes. Everything else about waves, omens and the later nights is shared.
- *Start:* as many mobs as Chapter 1, but every push from night 2 on comes from two sides at least, and night 3's may come from all three. So the most sides a push can have, two today, becomes a campsite's number.
- Night 1 stays gentle: one side.
- Omens are dealt as in Chapter 1, starting with an easy one.

**Opening, title and records**

- The Lakeshore is open when Chapter 1 has been won. The profile is asked each time and nothing new is stored, as for the unlocked buildings. Playtest builds open it, as they do the chapters.
- The end screen names it among what the run has opened.
- The title shows three buttons in a row: both chapters and the Lakeshore. Locked, it says "Win Chapter 1 first". The title must still fit with Continue, Endless and its record showing.
- Endless opens a small choice of campsite first, each with a picture, its name and its record; a click goes on to hero select. Esc goes back.
- The profile keeps an Endless record (night and hero) per campsite. The present one is read as Hollow Wood's.

**Story**

- One opening card: "Mum's map shows a second camp by the lake. Maybe she came this way." One closing card on winning; the implementer drafts it, it must give no clue, and `story.md` is its source.
- Losing uses the present cards. Dawns have no card. In Endless neither card shows.
- First sightings of mobs and barks stay, apart from those on the Moon Lantern.

**Badges**

- A win here counts for Fire Keeper and for Both Heroes, and its nights and totals count as anywhere. It does not count for Chapter 1, Chapter 2 or Lantern Lighter.

**Art**

- New models from the Blender pipeline in the present look and prop budget: rowing boat, jetty, birch, torn awning. Reeds, rocks, stumps, crates and the pond's water shader are used again.
- The lake is water to the horizon with a far wooded shore, not an edge where the world stops. At night it takes the moonlight.
- The day's ambience gets lapping water if the audio pipeline can make it; otherwise it stays as it is.
- Everything new is part of the warm-up, and only what the campsite in play needs is loaded.

**Words**

- Help, loading tips, the playtest README, the design docs and the glossary get the second campsite. Loading tips about the Moon Lantern do not show on the way to the Lakeshore.

## Testing Decisions

- Test what a player would see. No new seams; the present ones take a campsite:
  - **Unit tests:** the run config (campsite saved, kept by Again, missing in an old save), what opens the Lakeshore, records per campsite and the old one carried over, which badges a win counts for, and the sides a push may have. Prior art: the run config, profile, badges and wave plan tests.
  - **Smoke scenarios:** a Lakeshore run from the title to a win with both cards; its save and Continue; Endless with the choice; no mob from the north; nobody walks into the water and a fence closes at the shore; no word of the Moon Lantern. The present scenarios stay on Hollow Wood.
  - **The validator:** for every campsite, each resource, lane and chest spot is reachable and on dry land, lanes are clear, nothing hides a mob from the camera, and dressing makes way.
  - **The frame budget:** the Lakeshore by day and by night on each graphics quality, within the forest's numbers.
  - **Pictures:** the first campsite before and after the layout becomes swappable; the Lakeshore's corners, lanes and lake by day, at sunset and at night.
  - **The balance sim** for tuning, not pass or fail.
- **The exported build** is checked too: its selftest loads both campsites and their ground. The white ground showed only there.
- *Start* targets in the sim, over at least 20 seeds, as Leo and as Nela: a camp at rank 2 with upgraded fences wins at least 70%, Chapter 1's "prepared" camp at most 50%, and neither loses night 1.

## Out of Scope

- A third campsite, and choosing a campsite for the chapters.
- Swimming, boats that can be used, fishing, and mobs that come over the water.
- New mobs, buildings, perks, omens and badges (the scrapbook's 15 places are full).
- New voice recordings; the two cards are text only.
- Dawn notes, journal pages and any new clue.
- The Moon-Eater at the Lakeshore.
- The open questions of the camp building play sheet.

## Further Notes

- **Filled in without the user,** and free to change in review or tuning: that the water lies in the north, the corners and every amount, the name Hollow Wood, no day chest, no lit lantern in Endless there, pushes from up to three sides, the win rates, that a win counts for Both Heroes, and the look of the choice before Endless.
- **The sim gathers nothing,** so it cannot tell whether the wood is enough. A person has to play that: a new hand-play ticket asks it.
- **Order.** The swappable layout comes first and changes nothing on screen. Then a bare Lakeshore that can be played and measured, before its art.
- Winning Chapter 1 already opens Chapter 2 and the Scarecrow. With the Lakeshore the end screen names three things; they have to fit.
