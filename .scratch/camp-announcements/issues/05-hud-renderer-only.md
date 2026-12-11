# 05: The HUD becomes a renderer only

Status: ready-for-agent
Blocked by: 02, 03, 04

**What to build:** with every announcement routed through Announcements, the HUD keeps only drawing. Its test-only methods (boss bar visible, banner hidden, banner subtitle) and any rule state left over go. No module looks the HUD up by group to announce. The HUD finds both heroes through the **Party** and reads the companion's task through a typed accessor on the companion role, not by reading a property by name. The smoke tests read no HUD private field and call no HUD private handler; one check still confirms the real HUD draws a banner, a story card and a toast it is handed.

- [ ] The three test-only HUD methods are gone, and no test reads a HUD private field or calls a private handler.
- [ ] No module outside the HUD looks it up by group to announce or pick perks.
- [ ] The HUD finds the heroes through the Party; the companion's task is read through a typed accessor.
- [ ] One smoke check: the real HUD draws a banner, a story card and a toast handed to it.
- [ ] The architecture doc's HUD section describes it as the display; Announcements' section lists the rules it owns and its run state; the glossary's **Announcement** matches.
- [ ] `tools/check.sh` is green, including `SMOKE_FRAME_DELAY=40`.

## Comments
