# 02: Health bars only on the hurt, smaller damage numbers

Status: done
Blocked by: 01

**What to build:** In a fight the player sees bars only over those who are hurt, and a big number means a big hit. No rules change.

- [x] Heroes, mobs and buildings show a health bar only below full health. It appears with the first hit and goes when healed.
- [x] A hero's level goes with their bar; the HUD portraits still show it.
- [x] The campfire has no floating bar; the top strip shows its health.
- [x] The progress bars of building and gathering stay as they are.
- [x] Ordinary damage numbers are smaller; signature moves and finishing hits keep big ones. Healing and level-up texts stay readable.
- [x] Speech bubbles sit right over a hero with and without a bar.
- [x] Smoke scenario: the bar over a hero and a mob on the first hit, and gone after healing; none on the campfire.

## Comments

Built. Heroes and mobs hide their bar at full health as buildings already did,
a hero's level with it. An ordinary hit's number is 0.6 of the old size;
signature moves and any finishing hit (a trap's or a torch's too, and the one
that knocks a hero out) keep the old one, as do healing and level-up texts.
A bubble sits just over the head and moves up when a bar appears.

Two faults came to light and are fixed: after Continue the top strip showed
the campfire at full health, and the Moon-Eater's own bar appeared over it
beside the boss bar.

Smoke: `health_bars.gd`. The bubbles' places among each other and the banner
are ticket 03's.
