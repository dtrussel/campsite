# 03: Leo's Big Whirl

Status: ready-for-agent
Blocked by: 01

**What to build:** playing Leo, Space makes him spin, hitting and knocking back everything around him. The HUD shows the move and its cooldown. This also builds the signature move on the shared Hero and its data, for ticket 04.

- [ ] Smoke: with three mobs around Leo, Space hurts all three and pushes them away; a mob out of reach is untouched.
- [ ] Smoke: it can't be used again until the cooldown ends, nor while down. Used with no mob near, the cooldown still runs.
- [ ] Smoke: a Bramble Beast is hurt but barely moves; the Moon-Eater is hurt and does not move.
- [ ] Smoke: with the Ember Stick the move leaves a burn; with Big Swing it hits each mob once.
- [ ] Space no longer attacks the nearest mob. Clicking a mob and auto-fight still do, and Space still turns storybook pages.
- [ ] The HUD slot shows Space, the icon, the cooldown and when it is ready; the attack slot's text no longer mentions Space.
- [ ] Validate: a hero with a signature move has sane numbers. Until ticket 04, Space as Nela does nothing and her slot is hidden.
- [ ] `tools/check.sh` passes.

## Comments
