# 02: A bare Lakeshore you can play

Spec: [the Lakeshore](../spec.md)

**What to build:** A run of 3 nights on the Lakeshore can be started, played, saved, continued, won and lost. It is plain: existing models only. It starts from a test or debug setting; the title button is ticket 05.

**Blocked by:** 01

**Status:** ready-for-agent

- [ ] The run config holds the campsite: saved, kept by Again, Hollow Wood for a save without one; a save naming an unknown campsite is treated as unreadable
- [ ] A 3-night Lakeshore run belongs to no chapter and deals its omens as Chapter 1 does
- [ ] The lake takes the whole north side, drawn with the pond's water; lanes run east, south and west; no mob spawns in the north
- [ ] Resources stand in the four corners in the spec's start amounts
- [ ] The run config answers whether the campsite has a Moon Lantern, and none stands at the Lakeshore
- [ ] The warm-up loads what the campsite in play needs, and only that
- [ ] The validator checks every campsite: resources, lanes and chest spots reachable and on dry land, lanes clear, nothing hides a mob
- [ ] The exported build's selftest loads both campsites and their ground
- [ ] A smoke scenario plays a Lakeshore run to a win, and through save and Continue
