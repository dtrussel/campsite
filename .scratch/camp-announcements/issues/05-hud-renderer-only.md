# 05: The HUD becomes a renderer only

Status: done
Blocked by: 02, 03, 04

**What to build:** with every announcement routed through Announcements, the HUD keeps only drawing. Its test-only methods (boss bar visible, banner hidden, banner subtitle) and any rule state left over go. No module looks the HUD up by group to announce. The HUD finds both heroes through the **Party** and reads the companion's task through a typed accessor on the companion role, not by reading a property by name. The smoke tests read no HUD private field and call no HUD private handler; one check still confirms the real HUD draws a banner, a story card and a toast it is handed.

- [x] The three test-only HUD methods are gone, and no test reads a HUD private field or calls a private handler.
- [x] No module outside the HUD looks it up by group to announce or pick perks.
- [x] The HUD finds the heroes through the Party; the companion's task is read through a typed accessor.
- [x] One smoke check: the real HUD draws a banner, a story card and a toast handed to it.
- [x] The architecture doc's HUD section describes it as the display; Announcements' section lists the rules it owns and its run state; the glossary's **Announcement** matches.
- [x] `tools/check.sh` is green, including `SMOKE_FRAME_DELAY=40`.

## Comments

- **2026-12-12, done:** the HUD left the `hud` group; nothing looks it up by group (the smoke base's `_hud()` takes `Main/HUD`). Its `toasts()` is private, `story_card()` is gone (the HUD closes its own card at the run's end; the screenshot sim finds the card in the scene), and its unused phase colours went. It finds both heroes through `Party` (typed `Hero`/`Companion`) and reads the task with the new `Companion.get_task()`. Tests read no HUD private field: tool tiers, perks (build hint costs, companion toast), chapter 1 (moons), heroes (hero-bar portrait), dawn notes and run lifecycle use public widgets found in the scene and the new smoke helpers `_hud()`, `_label_shown()`, `_toasts_shown()` and `_slot_for_key()` (moved from `ability_slots.gd`). `announcements.gd`'s `_shown_label` copy is gone; its one HUD rendering check hands the real HUD a banner, a story card and a toast and finds them on screen, with the toast layout and fade checks moved there from `perks.gd`. `Announcements` has one `node_added` handler. Architecture doc: the Announcements section lists the rules it owns and its run state (the mob arrivals paragraph had been lost in a merge), and a new "The HUD: the display" section; the glossary's **Announcement** names the display and what is not one.
