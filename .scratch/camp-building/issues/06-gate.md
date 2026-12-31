# 06: Gate

Status: ready-for-agent
Blocked by: 03

**What to build:** A Gate that closes a ring of fences without locking the heroes in: heroes walk through it, mobs must chew it down.

- [ ] The Gate is in the build bar at rank 1 for 4 wood, with 40 HP (*start* values), its own model in the world restyle's look and an icon. If ticket 02 is not in yet, it is simply on offer.
- [ ] Both heroes walk through it in either role, by WASD, by click and on the companion's tasks, and paths lead through it.
- [ ] Mobs are blocked by it and attack it as they do a fence. They do not seek it out.
- [ ] It opens as a hero comes near and closes behind them, for looks only.
- [ ] It snaps end to end with fences and walls. Dragging does not lay a line of gates.
- [ ] It is repaired, dismantled, saved and restored like a fence, and dressing makes way under it.
- [ ] It is part of the warm-up, and the validator accepts its data.
- [ ] A smoke scenario closes a ring with one: a hero gets out and back in, a mob does not get in until the Gate is down.
- [ ] `tools/check.sh` passes.

## Comments
