# 01: The map's plan becomes a campsite's data

Spec: [the Lakeshore](../spec.md)

**What to build:** Everything the fixed map plan says today (groves, pond, paths, lanes, spawn sides, chest spots, resource places, landmarks, what the forest wall is made of) comes from a **campsite definition**, and whatever asks the plan asks the campsite in play. Only Hollow Wood exists yet, and a player sees no difference at all.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] One campsite definition holds Hollow Wood's plan; ground painting, grass, flowers, bushes, grove plants, yard, dressing, chest, spawner and the checks read it from the campsite in play
- [ ] What only Hollow Wood has (pond, woodlot, fairy ring, the tent's yard) is its own scene or dressing, not a condition in shared code
- [ ] Heroes, campfire, camera, lighting, navigation and spawner are shared, so that a second campsite needs none of them again
- [ ] The ground is painted for the campsite when a run loads; the title and hero select show Hollow Wood
- [ ] The world pictures (camp, groves, lanes, edges; day, sunset, night) are the same before and after, apart from what drifts by itself; the comparison is noted under Comments
- [ ] Frame budget numbers are unchanged, and the exported build's selftest still finds the ground's three paintings
