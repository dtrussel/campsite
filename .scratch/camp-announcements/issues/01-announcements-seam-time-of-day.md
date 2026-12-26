# 01: Announcements seam, with the time-of-day banners

Status: done
Blocked by: none (can start immediately; by the user's order, after hero work sites)

**What to build:** the tracer bullet through the new seam. A new **Announcements** autoload listens to the time of day and turns the day, sunset, night and dawn into banners (same texts and colours as today), handing each to the registered display. The HUD registers itself as the display when it enters the camp and unregisters when it leaves; it draws a banner it is handed exactly as today. A test recorder is the second display: it records what it was handed. With no display registered, banners are dropped. The sunset vignette pulse stays in the HUD.

- [x] Announcements is an autoload with a display interface: show a banner, show a story card (and hear back when it is dismissed), show a toast, show or hide the boss bar, run a perk pick that answers with the chosen perk. Only the banner is used in this ticket.
- [x] The HUD is a display; a test recorder is the other.
- [x] The day, sunset, night and dawn banners come from Announcements; the HUD no longer handles those time-of-day events itself (apart from the vignette).
- [x] Smoke: with the recorder registered, a day passing through sunset, night and dawn records those four banners in order with today's texts.
- [x] Smoke: the real HUD shows a banner handed to it.
- [x] The architecture doc adds Announcements to the autoload table with a short section on the display seam.
- [x] `tools/check.sh` is green, including `SMOKE_FRAME_DELAY=40`.

## Comments

- **2026-12-12, implemented:** `Announcements` autoload (`game/scripts/core/announcements.gd`) turns `day_started`, `sunset_warning`, `night_started` and `dawn_started` into today's banners and hands them to the registered display. The HUD registers in `_ready` and unregisters in `_exit_tree`; it keeps `sunset_warning` only for the vignette. `AnnouncementRecorder` (`game/scripts/core/announcement_recorder.gd`) implements the whole display interface (story cards answer through an `on_dismissed` callable, the perk pick through `on_picked`); the HUD only implements `show_banner` so far, the rest lands with the later tickets. Registering a display replaces the previous one; unregistering only clears it if it is still current. Smoke checks in `game/tests/automated/scenarios/announcements.gd`. Architecture doc: autoload row plus "Announcements and the display seam".
