# 06: The four omens

Status: done
Blocked by: 02

**What to build:** most nights have a twist: Swarm Night, Thieves' Night, Stomping Night or Dark Night. This ticket makes the nights play differently and keeps the omen through Continue; ticket 07 shows it properly. Until then a plain banner in the morning is enough.

- [x] Unit: none on night 1 or the Moon-Eater's night; Chapter 1's night 2 is Swarm or Thieves' Night; no repeats until all four are used; never the same on two omen nights running, in endless either.
- [x] Unit: the omen seed is saved, so every later night has the same omen after a save and load; a save without a seed loads and gets one; Again gives a fresh one.
- [x] Smoke: each omen changes its night as the spec's table says.
- [x] Smoke: on Dark Night, torches and Glow Lanterns reach less far (light and mob effects), including any placed during the night, and are back to normal at dawn. The Moon Lantern is unchanged.
- [x] Swarm Night's expected Glow Shards are no higher than the same night's without an omen.
- [x] Every push still starts by 85 s with each omen.
- [x] Validate: every omen has a name, tip, icon and sane numbers.
- [x] `tools/check.sh` passes.

## Comments

**2026-12-26, done.** An omen is a `.tres` in `game/resources/omens/` (`OmenDefinition`: name, tip, icon and numbers). `RunConfig.omen_on(night)` says which omen a night has, or null, dealt from the saved `omen_seed`; `RunSession.omen_tonight()` is tonight's.

- **Mobs:** the omen changes the spawner's counts, and `plan_night` cuts them into pushes as before. "Fewer imps" on Stomping Night is 30% fewer (*start*; the spec gives no number). `hp_multiplier` now takes the mob kind too, since only imps get weaker.
- **Glow Shards on Swarm Night:** only as many imps as on a plain night can drop one, spread over the pushes, so the expected number is the same if all are beaten. XP is not held back: the extra imps give theirs, so Swarm Night gives more.
- **Dark Night** dims torches and Glow Lanterns from nightfall to dawn: reach, ring and light. By day they show their full reach, and the banner is what warns of the change. `Torch.radius` stays the full reach (and is what is saved); `Torch.reach()` is the reach now. The rest of the world is no darker, so in the pictures the smaller rings and pools of light show, but the difference is mild.
- **The morning banner** for now: the "Day N" banner's subtitle, "Tonight: Thieves' Night. Guard the stash!". It also shows after Continue.
- **Icons** are existing ones, for ticket 07 to judge: the imp's portrait (Swarm), mushrooms (Thieves), tree (Stomping), torch (Dark).
- **Old saves:** the v2 fixture loads, gets a fresh seed, and keeps it from the next autosave (unit and smoke).
- **Forcing an omen:** `RunConfig.omen_override`, an omen's id or `RunConfig.NO_OMEN`; it is not saved. Smoke's `_config()` switches omens off. The sim takes `omen=swarm|thieves|stomping|dark|none` and sums each night up by omen; the seed deals them by default.
- `screenshots.tscn -- <folder> omens` takes the Dark Night pictures alone.

### Chapter 1 with omens

20 seeds each. HP is the mean at dawn. In brackets: the integration branch without omens (d878031, which has rescues and pushes; the sim does not use the signature move). Nothing was tuned. With `omen=none` the sim plays exactly as that branch does (8 seeds of two setups).

| Setup | Won | Night 2 / 3 length | Hero, night 2 | Hero, night 3 |
|---|---|---|---|---|
| Leo, unprepared | 20 (20) of 20 | 62 / 66 s (61 / 65) | 19 (17) | 17 (16) |
| Leo, prepared | 20 (20) of 20 | 62 / 62 s (60 / 61) | 22 (22) | 25 (21) |
| Nela, unprepared | 20 (20) of 20 | 65 / 69 s (63 / 70) | 29 (29) | 20 (23) |
| Nela, prepared | 20 (20) of 20 | 64 / 64 s (63 / 64) | 36 (36) | 40 (36) |

- **Every setup now wins every run, omens or not.** That comes from the rescues: before them (cfb3314) the unprepared won 14 (Leo) and 15 (Nela) of 20.
- Omens hardly change the mean difficulty. The hardest single case was Nela, unprepared, on a Swarm night 3: hero at 9 HP and fire at 125, over 3 runs only.
- 20 seeds give few runs for some night 3 omens (dark 8, stomping 7, swarm 3, thieves 2). Ticket 08 needs more seeds, or a forced omen; a forced one is on night 2 as well.
