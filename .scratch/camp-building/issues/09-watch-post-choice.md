# 09: The Watch Post's choice

Status: claimed
Blocked by: 07

**What to build:** At rank 3 a Watch Post's card offers two upgrades, and the player picks one: the Long Sling Post or the Boulder Sling Post.

- [x] The card shows both, each with its cost and one line on what it does. Ordering one takes the other off the card for good.
- [x] The Long Sling Post reaches 8 m instead of 5 m.
- [x] The Boulder Sling Post hits every mob within 1.5 m of its target, at the present reach.
- [x] Kills are credited as a Watch Post's are now.
- [x] The card with two upgrades fits the smallest supported window (checked with a capture).
- [x] The two are told apart, and from a plain Watch Post, at the game camera's distance. Both have models and icons, are not in the build bar, and are part of the warm-up.
- [x] *Start* costs and damage are noted under Comments.
- [x] Smoke checks cover a mob hit at 7 m by the one and not by a plain post, and a group hit by the other. Continue keeps the choice.
- [ ] `tools/check.sh` passes.

## Comments

- *Start* costs: Long Sling Post 4 wood and 2 scrap; Boulder Sling Post 2 wood, 5 stone and 2 clay. When nobody knows what was paid, each counts as the Watch Post's cost and its upgrade's together.
- *Start* damage: 2 every 1.2 s for both, as the Watch Post, and to every mob the boulder hits. Both keep its 80 HP and take its 4 s of hammering.
- Both are data and exported fields of `building.gd`: `auto_attack_range = 8` for the one, the new `auto_attack_splash = 1.5` for the other. The boulder throws up stone chips where it lands; a Watch Post's own shots still show nothing in flight.
- The card in one column was 602 px high at its fullest (damaged, at night, everything off), over the 476 px it has, and ran into the help and pause buttons. A card with more than three actions now has two columns: 542 x 368 px. The smallest window is the 1280 x 720 layout, as the window's stretch mode scales the screen as a whole. Headless runs give labels other heights than the real renderer, so the smoke check only sees that the two stand side by side.
- A card that wide can lie over the building it is for, when the building is near the middle of the screen.
- Taking back an unstarted upgrade puts both on the card again.
- Looks: the Long Sling Post keeps the roof and has a slingshot on top; the Boulder Sling Post has no roof, a stout slingshot with a boulder on the deck and stones round its legs. 1,472 triangles each. Compared with a Watch Post in game captures.
