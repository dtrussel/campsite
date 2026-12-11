# 01: Announcements seam, with the time-of-day banners

Status: ready-for-agent
Blocked by: none (can start immediately; by the user's order, after hero work sites)

**What to build:** the tracer bullet through the new seam. A new **Announcements** autoload listens to the time of day and turns the day, sunset, night and dawn into banners (same texts and colours as today), handing each to the registered display. The HUD registers itself as the display when it enters the camp and unregisters when it leaves; it draws a banner it is handed exactly as today. A test recorder is the second display: it records what it was handed. With no display registered, banners are dropped. The sunset vignette pulse stays in the HUD.

- [ ] Announcements is an autoload with a display interface: show a banner, show a story card (and hear back when it is dismissed), show a toast, show or hide the boss bar, run a perk pick that answers with the chosen perk. Only the banner is used in this ticket.
- [ ] The HUD is a display; a test recorder is the other.
- [ ] The day, sunset, night and dawn banners come from Announcements; the HUD no longer handles those time-of-day events itself (apart from the vignette).
- [ ] Smoke: with the recorder registered, a day passing through sunset, night and dawn records those four banners in order with today's texts.
- [ ] Smoke: the real HUD shows a banner handed to it.
- [ ] The architecture doc adds Announcements to the autoload table with a short section on the display seam.
- [ ] `tools/check.sh` is green, including `SMOKE_FRAME_DELAY=40`.

## Comments
