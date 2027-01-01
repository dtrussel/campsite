# 06: Gate

Status: done
Blocked by: 03

**What to build:** A Gate that closes a ring of fences without locking the heroes in: heroes walk through it, mobs must chew it down.

- [x] The Gate is in the build bar at rank 1 for 4 wood, with 40 HP (*start* values), its own model in the world restyle's look and an icon. If ticket 02 is not in yet, it is simply on offer.
- [x] Both heroes walk through it in either role, by WASD, by click and on the companion's tasks, and paths lead through it.
- [x] Mobs are blocked by it and attack it as they do a fence. They do not seek it out.
- [x] It opens as a hero comes near and closes behind them, for looks only.
- [x] It snaps end to end with fences and walls. Dragging does not lay a line of gates.
- [x] It is repaired, dismantled, saved and restored like a fence, and dressing makes way under it.
- [x] It is part of the warm-up, and the validator accepts its data.
- [x] A smoke scenario closes a ring with one: a hero gets out and back in, a mob does not get in until the Gate is down.
- [x] `tools/check.sh` passes.

## Comments

- `Gate` (`game/scripts/buildings/gate.gd`) stands on a physics layer of its own, 6 "gates": mobs collide with it, heroes do not, the ghost and the mouse see it, and the navigation mesh does not. At many angles the gap it leaves between two fences is too narrow for the mesh, so a `NavigationLink3D` leads paths through its middle.
- It lets heroes through as a blueprint too, and mobs are stopped by the blueprint as by a fence's.
- *Start* values: 4 wood, 40 HP, 2 s to build, 1.6 x 1.2 x 0.3 m. It opens when a hero is within 0.9 m of the footprint, shuts at 1.3 m, and swings 100 degrees in 0.25 s.
- It is second on the bar (`sort_order` 12), so the number keys after 1 move up by one. It is on offer at camp rank 1, the default of `needs_camp_rank`.
- For 08: a scene with `gate.gd`, collision layer 32, its own definition, models and Collision box, and the leaf's hinge at `Visual/Leaf`. The models are `gate_posts` (600 triangles) and `gate_leaf` (850) in `art/props/camp.py`.
- The small gap that ring halves drawn from both ends can leave (03) is still there: a Gate is as wide as a fence and does not close it.
