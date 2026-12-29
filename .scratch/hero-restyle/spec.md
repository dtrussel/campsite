# Hero restyle: champions made from camping gear

Status: in-progress

Agreed with the user in a grilling session on 2026-12-27.

## Goal

Leo, Nela and Mum look like League of Legends **in-game champions, child-sized** (Mum grown-up): oversized shapes, big hands, boots and gear, crisp planes, and light painted into the texture. League stays a visual reference only (design spec §L). What makes them ours is the **hero gear** (`GLOSSARY.md`): everything heroic about them is a real camp object, oversized and a bit magical.

## Decisions

- **Proportions:** Leo is rough version A (ticket 01, picked 2026-12-28): 3.5 heads tall, a medium pack with the bedroll across the top, and a staff with a knotted root head. Nela and Mum follow from him.
- **Leo's swing:** the big end of the staff does the hitting: a new grip and a two-handed overhead swing, with the same contact time, so no rules change.
- **Finish:** the prototype's direction stays, with slightly softer planes on the shirt and shorts, and a stronger grin and brows that show in the game.
- **Concept sheets:** `04` and `05` still say who the kids are, no longer how they are drawn. About five bold features each, no small clutter.
  - Leo: backwards navy cap, blond tufts, blue shirt, pack with bedroll, stick.
  - Nela: messy bun, white shirt, purple patterned trousers, bunny, lantern.
- **Nela's weapon:** both, linked. The lantern always hangs from her pack on a crook and lights her pebbles; a big sling stays in her hand. No rules change. Her lantern-holding clips need rework, and `tool_hidden_parts` no longer hides the lantern.
- **Attitude:** little champions, confident and a bit cheeky, and clearly children. The hurt, dazed and cheering faces keep the softness.
- **Ink line:** thin, tinted from the colour beside it, in place of the thick dark one. Check it at night and in crowds.
- **Modelling:** Blender scripts and the current skeleton stay; bodies, heads and hair are built new from planar shapes. The Blender Studio base meshes (CC0) are used only if they beat ours. Fallback if this fails: image-to-3D, by hand on Meshy's free tier.
- **Free** means no payment, and licences that let us publish the game and its assets openly. That rules out Hunyuan3D (reportedly not licensed in the EU, UK or South Korea) and paid tiers. TRELLIS.2 needs a 24 GB GPU and a dependency (nvdiffrast) with a non-commercial licence.
- **Existing 2D art:** the key art and story paintings stay. The HUD portraits are rendered again from the new models. The expression portraits follow only if they clash. (They did: ticket 12.)

## Order

1. Three rough Leos; the user picks (ticket 01).
2. One concept image from that pick, made by the user from our prompt, to guide the painting.
3. Leo, finished, for the user's approval. Nothing else is built before it.
4. Nela, then Mum, each from a concept sheet like Leo's (Nela: tickets 04 and 05; Mum: tickets 06 and 07).
5. Small shader and colour changes so the world matches (ticket 08). Mobs and props only if they look out of place.
6. Visible tool tiers: each tier of the stick and the sling looks different. The tools are designed with room for it from step 3 (ticket 09: the rough looks; ticket 10: living wood, the user's pick; ticket 11: their icons).
