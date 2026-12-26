# 01: A prepared player in the balance sim, and today's numbers

Status: ready-for-agent
Blocked by: none

**What to build:** the balance sim can play as an unprepared or a modestly prepared hero over many seeds, and prints a summary to tune against. Then record how today's game does, before anything changes.

- [ ] A "prepared" option gives the camp, by night 3, 4 fences, 1 Snap Trap, 2 torches and tool tier 1, building up over the days (state in the sim's header what it has on each night).
- [ ] One seed fixes everything random in the sim: spawn sides, loot and perks, not only the perk deal.
- [ ] A summary gives, per setup: wins, the night and reason of each loss, night lengths in game seconds, and fire and hero HP at each dawn.
- [ ] Separate seeds can run as separate processes at once, each with its own `user://`, so a batch takes about a minute.
- [ ] Under Comments: Chapter 1 over at least 20 seeds, prepared and unprepared, for Leo and for Nela; and nights 5&ndash;7 of Chapter 2, with how many planned mobs never arrived before dawn.
- [ ] `tools/check.sh` passes.

## Comments
