# 09: New models: rowing boat, jetty, birch, torn awning

Spec: [the Lakeshore](../spec.md)

**What to build:** Four models from the Blender pipeline in the present painted look.

**Blocked by:** None (can start immediately)

**Status:** done

- [x] Upturned rowing boat, old jetty, birch (at least two shapes) and torn awning, built by script as the other props are
- [x] Within the prop budget; the art README lists them
- [x] Green of the birch does not read as the Resin trees' orange, nor as something to gather unless it is
- [x] Pictures beside existing props, by day and by night, kept for the user under the feature's directory

## Comments

Done. `art/props/shore.py` builds `rowing_boat` (712 triangles), `jetty` (544) and `torn_awning` (1,078); `art/nature/birch.py` builds `birch_a` and `birch_b` (3.6k each). Props may have 1.5k and trees 5.2k; the validator holds these five to that, and to being painted.

- **Pictures:** [from the game's camera](../captures/09-models-day-night.webp) and [zoomed in](../captures/09-models-near.webp), by day and by night, in Hollow Wood beside what stands there. The models were put there only for the pictures.
- **Birches give no wood:** white, thin trunks and a narrow crown in tiers, against the thick brown trunk and single round crown of the trees to chop. Their green is a little paler than the broadleaf trees'.
- **Awning:** the stall's stripes, bleached, so that it is not taken for a stall.

For ticket 10:

- Birches sway only with `Stylize.FOLIAGE_META`; `WorldDressing._spawn_model` sets it by name, for `tree_` and `pine_` only.
- The jetty starts at its origin and runs 4.4 m to the north; the deck is 0.36 m over the origin and its posts go 0.8 m under it. Nothing has a collider.
- The boat is 3.3 m long with its bow to +X, and its raised side, with the oar, faces south. The awning is 1.9 m high and faces south.
- The pictures show the models without `WOOD_TINT`, the darker tint of the camp's crates.
