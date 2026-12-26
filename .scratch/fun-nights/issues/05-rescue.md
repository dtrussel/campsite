# 05: Rescue

Status: done
Blocked by: 01

**What to build:** when your hero goes down, your sibling runs over and gets you up. You can do the same for them. Each hero can be rescued once a night.

- [x] Smoke: the player's hero goes down and the run goes on; the companion drops its task, arrives, and after 3 s the hero is up with 40% HP. The companion then goes back to its task.
- [x] Smoke: the run ends when both are down, when the hero goes down again the same night, and when 20 s pass with no rescue started. The countdown stops during a rescue.
- [x] Smoke: the player gets a downed companion up by standing beside them and by right-clicking them, once a night. A bandage still works and does not use the rescue up.
- [x] Smoke: mobs leave a downed hero alone; hitting the rescuer does not stop the rescue, but downing them does.
- [x] Smoke: dawn gets a downed hero up and gives the rescues back; a winning dawn with the hero down still wins; the autosave holds no downed hero.
- [x] While down, the player sees the time left and the rescue's progress, and commands and Space do nothing.
- [x] The end screen and loss story lines still fit each way of losing. No new voice recordings.
- [x] `tools/check.sh` passes.

## Comments

- **2026-12-26, done:** the rules are in `game/scripts/characters/rescue.gd` (`Rescue`, one node Main adds; its numbers are exported there for ticket 08). GameManager only listens to its `lost(reason)`. The companion's rescue comes before its task, which it keeps; the player's hero has a `RESCUE` command, and standing close is enough. The HUD draws `RescuePlate`. The checks are in the smoke script `rescue.gd`.
  - **Reaching the hero.** With the hero down inside a closed ring of fences there was no path in, and the companion's stuck watchdog never fired, so the 20 s always ran out. On a rescue the companion now climbs over after 2.5 s without getting closer.
  - **"The rescuer going down interrupts it"** always means both heroes are down, so the run ends then; the smoke test checks that.
  - **Added to the spec:** the countdown stops once the Moon-Eater is calmed, since the win is seconds away. Down, crafting and building are off too. The companion's task buttons still work, but the task waits until the rescue is over. Getting up at dawn is at full HP for both.
  - **Changed on the way:** a level-up gave a downed hero HP while still down; no longer. A click now picks at its own position, not at the cursor's position when it is handled.
  - **Story and voice:** the loss line ("[Hero] was too tired to stand. [Companion] needs you tomorrow.") fits all three ways of losing. The `companion_down` and `companion_up` barks now also play when it is the player's hero who goes down or gets up. No new recordings.
  - **Left for 08:** the help screen, loading tips and playtest README.
  - **With ticket 03 merged:** Space does nothing while down and spends no cooldown, and the attack, gather and move slots go dark. The player can use the move while helping the companion up; it does not stop the rescue.
  - **Smoke races fixed on the way:** in `barks.gd` a live imp could bite Nela before her warning. `signature_moves.gd` no longer cuts Leo's `down_changed`, as going down alone does not end the run. `hero_animation.gd` tries a hit again when one long frame swallows the whole hit-stop.
