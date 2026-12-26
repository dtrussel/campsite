# 05: Rescue

Status: ready-for-agent
Blocked by: 01

**What to build:** when your hero goes down, your sibling runs over and gets you up. You can do the same for them. Each hero can be rescued once a night.

- [ ] Smoke: the player's hero goes down and the run goes on; the companion drops its task, arrives, and after 3 s the hero is up with 40% HP. The companion then goes back to its task.
- [ ] Smoke: the run ends when both are down, when the hero goes down again the same night, and when 20 s pass with no rescue started. The countdown stops during a rescue.
- [ ] Smoke: the player gets a downed companion up by standing beside them and by right-clicking them, once a night. A bandage still works and does not use the rescue up.
- [ ] Smoke: mobs leave a downed hero alone; hitting the rescuer does not stop the rescue, but downing them does.
- [ ] Smoke: dawn gets a downed hero up and gives the rescues back; a winning dawn with the hero down still wins; the autosave holds no downed hero.
- [ ] While down, the player sees the time left and the rescue's progress, and commands and Space do nothing.
- [ ] The end screen and loss story lines still fit each way of losing. No new voice recordings.
- [ ] `tools/check.sh` passes.

## Comments
