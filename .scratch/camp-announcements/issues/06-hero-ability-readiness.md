# 06: The player's hero answers ability readiness

Status: ready-for-agent
Blocked by: hero work sites 03 (`.scratch/hero-work-sites/issues/03-hero-repairs-a-building.md`)

**What to build:** the player's hero answers whether it can eat now (a snack, or enough berries for a meal), bandage now (a bandage, and the companion in reach and hurt) and place a torch now. Its own actions use the same answers, refusing exactly when the answer is no. The HUD's eat, bandage and torch slots light from those answers and keep showing their counts; it no longer works readiness out itself (no copy of the meal's berry cost). The attack, gather, craft and build slots are unchanged.

- [ ] The player's hero answers can-eat, can-bandage and can-place-torch; the actions use the same answers.
- [ ] The HUD's eat, bandage and torch slots light from those answers.
- [ ] Unit tests: eat with a snack, with two berries, with one berry; bandage with the companion in and out of reach, hurt and whole; torch with and without one; each action refuses exactly when its answer is no.
- [ ] Smoke: the eat slot is unlit with one berry and lit with two.
- [ ] `tools/check.sh` is green, including `SMOKE_FRAME_DELAY=40`.

## Comments
