# 03: Story cards

Status: ready-for-agent
Blocked by: 01

**What to build:** Announcements owns story cards. It opens the first Glow Shard's card the first time a run gains a shard (decided from the run's events, not by reading the stats from the HUD) and the dawn beat's card, each with the lantern hint. A card still talking is never cut short: a new one waits in Announcements' queue and opens when the display reports the open card dismissed. The queue is dropped when the run ends. Announcements answers whether a story card is open, and the bark director asks it instead of looking up the HUD.

- [ ] The first Glow Shard of a run and each dawn beat open a story card, as today.
- [ ] A second card waits for the first to be dismissed; the queue empties when the run ends.
- [ ] The bark director asks Announcements whether a story card is open; it still checks the story book itself.
- [ ] The HUD keeps no story queue; it draws a card it is handed and reports its dismissal.
- [ ] Smoke (recorder): first shard card, dawn card, queueing, queue dropped at run end, barks held while a card is open.
- [ ] Existing story, dawn notes and barks smoke checks pass, moved off HUD private fields where they touch story cards.
- [ ] `tools/check.sh` is green, including `SMOKE_FRAME_DELAY=40`.

## Comments
