# 03: Fainter rings; banners and bubbles keep apart

Status: done
Blocked by: 01

**What to build:** The player can read every message in a night fight and still see the fighters.

- [x] Ground rings are thinner and fainter by day and by night. Rings that warn of a coming hit (the Moon-Eater's stomp, the push marks) stay as clear as now.
- [x] A banner, with or without a subtitle, and a speech bubble never overlap, nor do two bubbles.
- [x] Banners and bubbles keep off the fighters where there is room.
- [x] The Announcements module still decides when a message shows; only its place on the display changes.
- [x] Also holds with the boss bar up, and at the closest zoom.
- [x] Smoke scenario: a banner and a bubble raised together do not overlap.
- [x] Before and after pictures of the night fight, with ticket 02's changes, for the user.

## Comments

**Built.** Smoke: `banners_and_bubbles.gd`.

- **Rings:** the lantern's ring, the attack range, the slowed mob's ring, the Star Shot's and the click markers are about half as wide and a good deal fainter. `Telegraph` (stomp, sweep, push marks) is untouched.
- **Banner:** under the clock as before, or low above the hero bar when it would hide fighters there and hides fewer below. It chooses as it comes up and then stays; it only goes back up if a story card, the rescue plate or build mode's hints need the low place.
- **Bubbles:** clear of the banner, each other and every HUD plate (boss bar, tray, toasts, story card) wherever they are, by the nearest free place to the speaker. They start off the fighters where that is not far, and the tail points at the speaker from any side.
- `Announcements` is unchanged. Placement is in `ui/screen_room.gd`, `hud.gd` and `speech_bubble.gd`.
- Fighters who walk under a banner or a bubble already up do not move it.
- In a fight the banner also leaves the room over the heroes' heads to their bubbles, so it goes low more readily. A bubble never covers its speaker or their health bar.
- "LEVEL UP!" over a hero starts lower, so its rise ends below the banner.
- Before (top) and after (bottom), with ticket 02: `../captures/night-fight-before-after.jpg`. The user has not judged it yet.
