# 06: The player's hero answers ability readiness

Status: done
Blocked by: hero work sites 03 (`.scratch/hero-work-sites/issues/03-hero-repairs-a-building.md`)

**What to build:** the player's hero answers whether it can eat now (a snack, or enough berries for a meal), bandage now (a bandage, and the companion in reach and hurt) and place a torch now. Its own actions use the same answers, refusing exactly when the answer is no. The HUD's eat, bandage and torch slots light from those answers and keep showing their counts; it no longer works readiness out itself (no copy of the meal's berry cost). The attack, gather, craft and build slots are unchanged.

- [x] The player's hero answers can-eat, can-bandage and can-place-torch; the actions use the same answers.
- [x] The HUD's eat, bandage and torch slots light from those answers.
- [x] Unit tests: eat with a snack, with two berries, with one berry; bandage with the companion in and out of reach, hurt and whole; torch with and without one; each action refuses exactly when its answer is no.
- [x] Smoke: the eat slot is unlit with one berry and lit with two.
- [x] `tools/check.sh` is green, including `SMOKE_FRAME_DELAY=40`.

## Comments

- **2026-12-12, done:** the player's hero (`player_controller.gd`) answers `can_place_torch()`, `can_eat()` and `can_bandage()`; `try_place_torch()`, `try_eat_berries()` and `try_use_bandage()` refuse exactly when the answer is no. The companion gained `needs_bandage()` (hurt or down), which `apply_bandage()` and `can_bandage()` share. The HUD's torch, eat and bandage slots light from the answers and keep their counts; its berry-cost copy is gone. To keep "lit exactly when the action works", the answers include the actions' existing refusals the ticket did not list: `can_eat()` is no at full health, and `can_place_torch()` is no mid-gather, so those slots now go unlit then (before, they lit on stock alone). Unit tests in `game/tests/unit/test_player_readiness.gd` (real heroes in the tree); smoke in `game/tests/automated/scenarios/ability_slots.gd`.
