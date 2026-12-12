# 03: Story cards

Status: done
Blocked by: 01

**What to build:** Announcements owns story cards. It opens the first Glow Shard's card the first time a run gains a shard (decided from the run's events, not by reading the stats from the HUD) and the dawn beat's card, each with the lantern hint. A card still talking is never cut short: a new one waits in Announcements' queue and opens when the display reports the open card dismissed. The queue is dropped when the run ends. Announcements answers whether a story card is open, and the bark director asks it instead of looking up the HUD.

- [x] The first Glow Shard of a run and each dawn beat open a story card, as today.
- [x] A second card waits for the first to be dismissed; the queue empties when the run ends.
- [x] The bark director asks Announcements whether a story card is open; it still checks the story book itself.
- [x] The HUD keeps no story queue; it draws a card it is handed and reports its dismissal.
- [x] Smoke (recorder): first shard card, dawn card, queueing, queue dropped at run end, barks held while a card is open.
- [x] Existing story, dawn notes and barks smoke checks pass, moved off HUD private fields where they touch story cards.
- [x] `tools/check.sh` is green, including `SMOKE_FRAME_DELAY=40`.

## Comments

- **2026-12-12, implemented:** `Announcements` has a "Story cards" section: it opens the first Glow Shard's card on the first `glow_shards` gain of a run (`resource_changed`; due is set at `run_started` from the run's shard stat, so a Continue that already had shards gets no card, as before; nothing opens while restoring) and each `dawn_beat_played` card, with the lantern hint. It queues a card behind the open one and opens the next when the display calls `on_dismissed`; a serial ignores a dismissal from a display that has gone. The queue is cleared on `run_ended` and `run_started`; with no display, cards wait in it. `is_story_open()` is what the bark director asks now. The HUD's `show_story(beat, hint, on_dismissed)` only draws (replacing a card still fading) and reports the dismissal; its queue, shard check, dawn handler and `_lantern_hint` are gone. `story_card()` stays on the HUD for its own run-end dismiss and the screenshot sim (ticket 05 can decide its fate). Smoke: `announcement_story_cards.gd` (recorder); story, barks, dawn notes and chapter 1 now find the card in the scene via `_story_card_shown()` in the smoke base instead of calling the HUD. Architecture doc updated.
