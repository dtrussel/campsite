# 10: Bramble Wall and Big Lantern

Status: done
Blocked by: 07

**What to build:** The other two upgrades that rank 3 opens.

- [x] A Reinforced Wall upgrades to a Bramble Wall: a mob that bites it takes 2 damage a bite. Its HP stays the wall's.
- [x] A fence that became a wall can go on to a Bramble Wall, and dismantling then gives back half of all three payments.
- [x] A Glow Lantern upgrades to a Big Lantern: 7 m instead of 5 m, for its light and its effect on mobs alike.
- [x] Dark Night shortens the Big Lantern as it does the Glow Lantern. Slows still do not add up.
- [x] The banner for a new camp rank also names the upgrades it opens, within the banner's room at rank 2 and 3. Found by ticket 07.
- [x] Both have models that grow from the present ones, and icons. They are not in the build bar, and are part of the warm-up. The frame budget holds with several Big Lanterns lit.
- [x] *Start* costs are noted under Comments.
- [x] Smoke checks cover a mob hurt by biting the wall and a mob slowed at 6 m by the lantern.
- [x] `tools/check.sh` passes.

## Comments

- **Bramble Wall** (*start*): 4 wood and 2 scrap, rank 3, 3 s of hammering, 150 HP. Its own cost is the sum of all it took (5 wood, 3 stone, 2 clay, 2 scrap), so the option's `cost` stays empty. `bramble_wall.gd` pricks any mob that hurts it for 2 (`thorn_damage`), the Moon-Eater's blows and the bite that fells it included. The pricks do not push the mob back, which would also slow its biting, and a mob they finish gives no XP unless a hero had hit it.
- **Big Lantern** (*start*): 2 glow shards, 2 scrap and 1 clay, rank 3, 3 s, 60 HP as before. The reach is 7 m, the light 9.8 m (1.4 times the Glow Lantern's 7) and a third brighter, as it hangs higher. Slow and zaps are the Glow Lantern's.
- **Rank banner:** a second line, "Upgrades: ...", from `BuildOffer.upgrades_opened_by(rank)`, which reads the data, so later upgrades follow by themselves. A list goes on a new line after four names. Checked in a capture at 1280x720 (the canvas always has that size) at both ranks.
- **Frame budget:** `frame_budget.gd` now also measures the camp by night with 4 Big Lanterns lit: 659 of 680 draw calls on High, 552 of 565 on Medium, 412 of 420 on Low. To fit, props that glow no longer cast a shadow (`Stylize`), which also takes 8 off the plain camp (643 to 635). No budget was raised.
- With the Watch Post's two upgrades the rank 3 banner is 675 px wide, the widest so far (x 303 to 978 of 1280, two lines, seen under xvfb). One badge toast beside it is clear. When the banner is in its high place, a second toast under the first can touch its edge by about 6 px.
- The new scenario file moved `perks.gd` into another third of the smoke tests, which brought out a race there: its blueprint stood where an earlier script had left the mouse, 1 m from the hero, who started on it before the test took it back. It now stands at a fixed spot out of reach.
- With all three unlocked buildings the rank 2 banner takes three lines (607 by 99 px) and fits too.
