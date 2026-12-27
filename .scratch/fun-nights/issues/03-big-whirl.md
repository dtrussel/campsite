# 03: Leo's Big Whirl

Status: done
Blocked by: 01

**What to build:** playing Leo, Space makes him spin, hitting and knocking back everything around him. The HUD shows the move and its cooldown. This also builds the signature move on the shared Hero and its data, for ticket 04.

- [x] Smoke: with three mobs around Leo, Space hurts all three and pushes them away; a mob out of reach is untouched.
- [x] Smoke: it can't be used again until the cooldown ends, nor while down. Used with no mob near, the cooldown still runs.
- [x] Smoke: a Bramble Beast is hurt but barely moves; the Moon-Eater is hurt and does not move.
- [x] Smoke: with the Ember Stick the move leaves a burn; with Big Swing it hits each mob once.
- [x] Space no longer attacks the nearest mob. Clicking a mob and auto-fight still do, and Space still turns storybook pages.
- [x] The HUD slot shows Space, the icon, the cooldown and when it is ready; the attack slot's text no longer mentions Space.
- [x] Validate: a hero with a signature move has sane numbers. Until ticket 04, Space as Nela does nothing and her slot is hidden.
- [x] `tools/check.sh` passes.

## Comments

**2026-12-26, done.** The move is `SignatureMove` data on the hero (`HeroDefinition.signature_move`), performed by `HeroSignatureMove`, which Hero composes. The checks are in `signature_moves.gd`.

Choices the spec left open:

- **Knockback:** the move shoves 1.8 times as hard as a normal hit (`knockback`), which sends an imp about 1.4 m. The normal 0.6 m would leave it still in reach of Leo.
- **Timing:** the hits land on the attack clip's contact frame, about 0.08 s after Space. Leo is busy for 0.45 s: he can walk, but not attack, gather or work. An attack still in its wind-up is dropped.
- **Gather and work:** both are broken off, and Leo goes back to them after. A gather starts from the beginning.
- **HUD:** the Space slot also counts the seconds left. The attack slot's key tab now reads "Click". The controls overlay (H) lists the move.
- **Input:** the `attack` action is renamed `signature_move`, as nothing else used it.

The balance sim's hero does not use the move yet, so its numbers do not show it.

The smoke run's clean slate now also closes a storybook left open by a won run: it sat on the root and took the Space presses of the scenarios after it.
