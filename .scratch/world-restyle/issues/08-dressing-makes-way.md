# 08: Dressing makes way for buildings

Status: done
Blocked by: 06

**What to build:** Nothing pokes through what the player builds. Dressing under a building or a blueprint is hidden while it stands, and comes back when it is gone.

- [x] Works for grass, flowers and small things, from the moment a blueprint is placed.
- [x] The dressing comes back when the building is destroyed or taken down.
- [x] The same after Continue, without a change to the save format.
- [x] Every spot that could be built on before still can.
- [x] Placing a building causes no visible hitch.
- [x] Smoke scenario: hidden, back, and the same after Continue.

## Comments

**2026-12-31, built.** `MakesWay.join(node)` for a single model, `MakesWay.join(multimesh_node, spots)` for many; every `PlantField` joins by itself. Buildings and planted torches carry a `Footprint` that tells them where it stands, also when moved. It takes the building's own footprint, turned as it is, plus the Watch Post's ladder, and hides whatever reaches into it by its own width.

- Also joined: the old flowers and reeds, and the low props one could already build on (crates, barrel, bucket, seats, tripod, camp lanterns, toadstools, flower bushes, stumps, small stones). A hidden camp lantern takes its light with it. Trees, lantern posts, the signpost and everything with a collider stay.
- Nothing is saved: Continue puts the buildings back and they hide the same things.
- Placing takes under 1 ms of work, once, measured in the cloud container.
- Smoke: `dressing_makes_way.gd`. `frame_budget.gd` checks with a renderer that the plant is really gone from what is drawn.
- Picture: `captures/08-makes-way-before-above-after-below.jpg`.
