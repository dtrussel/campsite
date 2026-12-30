# 08: The heroes keep their colours in the camp's light

Status: done

Blocked by: 07

The camp's warm light turned skin, blond hair and Mum's lime jacket the same yellow, and washed the faces out. The heroes should show the colours of their concept sheets by day, at sunset and at night, while the camp stays golden.

## Acceptance

- Faces, hair and clothes are told apart by colour in every phase.
- The camp, the mobs, the Moon-Eater and the little golem look as before.
- The user approves the before and after pictures.

## Comments

**2026-12-28: built, waiting for the user.**

- The kids and Mum have their own shader (`painted_hero.gdshader`, light in `painted_hero_light.gdshaderinc`, shared with the face). It takes most of the colour out of the sun and moon and half out of the fires.
- The old rim light was a flat fill: at full roughness Godot's rim covers the whole body and ignores shadow. It is now a small fill plus a real rim.
- The Moon-Eater and the little golem used the heroes' look and turned pinkish grey, so they have their own Stylize profile, `golem`, with the old light.
- Mum was baked again: jacket back to the sheet's lime (hue 49 in the game, 50 on the sheet), cooler trousers, no flat lace at the toe.
- The HUD portraits are rendered without the correction, because that stage has no warm grade.

**2026-12-28: approved by the user.**
