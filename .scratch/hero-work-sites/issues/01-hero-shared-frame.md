# 01: Hero runs the shared per-frame step

Status: ready-for-agent
Blocked by: none (can start immediately)

**What to build:** a behaviour-preserving prefactor that makes the work-site tickets easy. Each physics frame, the shared **Hero** module ticks the attack cooldown and health; when the hero is **Down** it stops the hammer beat and does nothing else. Otherwise it asks the **Role** for its own step through one hook, stops the hammer beat if no site was worked that frame, and feeds the visual its speed and facing, and the gather facing and clip. The role hook is the only per-frame thing a role defines: the player's hero keeps its input, pointer commands, auto-attack scanning, acceleration, friction and play-area limit; the companion keeps its tasks and its walker with the stuck watchdog. One visible change: the companion plays the gather clip for the node it gathers (chop, pick or gather) at its gather play speed, as the player's hero already does.

- [ ] Hero owns the per-frame step; neither role script repeats the attack tick, health tick, Down handling or the speed and facing feed to the visual.
- [ ] Each role supplies its step through one hook, and moves its own body in it as today.
- [ ] Gathering's facing and clip are in the shared step; the companion plays the node's own gather clip.
- [ ] Smoke: the companion gathering a tree plays the chop clip, and a bush the pick clip.
- [ ] Every existing smoke check passes unchanged (combat, gathering, building, repairing, companion tasks, `hero_animation`), as the proof nothing else changed.
- [ ] The architecture doc's Hero and role sections describe the shared step and the role hook.
- [ ] `tools/check.sh` is green, including `SMOKE_FRAME_DELAY=40`.

## Comments
