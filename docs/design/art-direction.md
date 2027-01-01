# Art direction: the "golden diorama" look

This guide distils the team's October 2026 concept art
([`art/reference/concept-2026-10/`](../../art/reference/concept-2026-10/README.md)).
It refines §L of the [game design spec](game-design-spec.md#l-art-direction).
Readability over realism (NFR-6) still wins every conflict.

## The look in one line

The camp should look like a **warm miniature diorama in golden-hour light**.
By night it becomes **a deep blue world with warm pools of fire and lantern light**.

## Pillars

1. **Tilt-shift miniature.**
   - The camera looks down at about 42°, close to the kids, with a fairly narrow lens. Zoomed in, it lowers to 28° and looks across the camp (044).
   - The top and bottom of the frame blur softly; the play band in the middle stays crisp. Since playtest 1 (044) the default blur is Soft (half the old radius, a wider crisp band); Strong keeps the original look. The full look described here is the High graphics quality; Medium, the default, leaves out the blur, the ink line on props and the far forest's shadows, and Low also the sun shadows, the glow and half the grass.
   - The UI is never blurred.
2. **Golden hour by day.**
   - The gold is in the sunlight on lit tops, not a wash over the picture: the day's sun is only slightly golden, so grass is fresh green, wood red-brown and canvas pale, each apart from the ochre dirt. The heavy amber belongs to sunset.
   - Shadows are deep but warm: brown and plum, never grey or black. Each phase of `world_lighting.gd` has their colour (`shadow`); the ground and the grass take it through `painted_world_light.gdshaderinc`.
   - The dirt clearing glows orange-ochre.
3. **Dense, flowery nature.**
   - Flowers grow in clusters, never as single stalks: white daisies, yellow buttercups and purple lupine spikes. Round bushes of broad leaves stand behind them.
   - Few, big, clear shapes in broad flat planes, as on the heroes. No thin blades, and no noise that reads as grain.
   - Trees, pines and bushes carry the same broad leaves, laid downward like shingles, dark at the foot and lighter at the tip. Pines are a cooler **green** than the broadleaf trees. Only the Resin trees are orange, golden toward a pointed tip.
   - Rocks are rounded, warm beige-grey and mossy on top.
4. **A lived-in camp.**
   - Wood and canvas, crates, barrels, lanterns on posts, log and stump seats around a stone fire ring.
   - A cooking tripod with a pot, a carved tent-glyph signpost, a red/white striped stall and a stone well with a red tile roof.
   - Clutter frames the clearing but never blocks the play space.
5. **Night is cozy-tense, not black.**
   - Moon-blue ambient light and a visible moon.
   - The fire is the key light; lanterns and the tent interior glow warm.
   - Fireflies drift in the dark.
   - Mobs bring their own glow (imp eyes, beast eyes, Glow Shards).

## The HD-2D finish (milestone 4)

Reference `13_style_target_village.webp` sets the finish on top of the pillars:

- **Contrast.** Lit tops glow; sides and undersides fall into deep warm-brown shade.
  - Day frame target: median brightness about 120–125 of 255, darkest 5 % near 50, brightest 5 % near 190.
  - Colour balance about R:G:B = 1 : 0.77 : 0.30.
  - The day today, on Medium: 51 / 127 / 187 and 1 : 0.77 : 0.32. `tools/world_views.sh` prints the brightness beside the target every time. Low is paler in the darks (66), as it has no sun shadows.
- **Painted detail.** Props and trees carry fine texel and blotch noise (`painted_common.gdshaderinc`), so that they never read as plastic. The ground has none: it shows brush strokes instead.
- **Ink line.** Props get a thin warm-brown inverted-hull outline; heroes a thin one tinted by their own colours (dark gold around the hair, dark blue around the shirt); imps a heavy purple one.
- **Tilt-shift.** A crisp middle band with a light sharpen; the foreground blurs more than the background, into soft bokeh.
- **Grade on luminance.** Contrast and the S-curve act on brightness only, so the hues survive. The grade fades to neutral at night, where the blue world and warm pools come from the lighting.

## Palette

Measured in the game on Medium after the world restyle (December 2026),
from the pictures `tools/world_views.sh` takes: the median of a patch, and
where there are three, its darker, middle and lighter parts. So these are
colours as they arrive on the screen, with light and grade, and not what to
paint: a texture is paler and cooler than its day colour here. Use them to
check a new prop in a picture of the game. The accents are picked by eye.

| Role | Day | Sunset | Night |
|------|-----|--------|-------|
| Dirt of the yard | `#d48435`, `#df913a`, `#e79b3f` | `#a74620` | `#b8603f` (firelit) |
| Grass, brightest by the paths | `#69791f`, `#8d9d26`, `#9dab2a` | `#705b1e` | `#55782d` (lamplit) |
| Grass, open meadow | `#6f7425` | `#78421c` | `#0b2a28` |
| Shade on grass | `#423c14` | `#47281a` | `#12372d` |
| Shade on dirt | `#723215`, `#90581e` | `#86431e` | `#5a2b28` |
| Leaf floor of the forest | `#683d1a` | `#7a2b1b` | `#040c21` |
| Wood (crates, logs) | `#4d220e`, `#974a1e`, `#c66a29` | `#af3714` | `#4c151c` |
| Canvas (default tent) | `#e7d7a9` | `#eec05d` | `#e0a693` |
| Stone; rocks to gather | `#c69973`; `#dcba70` | `#d56a2e`; `#f08a2f` | `#583e5c`; `#655c5c` |
| Green pines | `#283614`, `#3c561c`, `#617a24` | `#654014` | `#04141e` |
| Resin trees | `#ae3807`, `#cc500a`, `#d96b10` | `#db340d` | `#540e12` |
| Pond | `#57846b` | `#704e33` | `#053b83` |
| Accents | Awning red `#c8402e`, daisy white, lupine purple `#8a62c8` | | Lantern amber `#ffb455`, moon `#e8ecf4` |

The targets these came from were sampled from the concept art's camp (01–03):
lit dirt `#f6b65f` to `#ce9357`, foliage `#766d3f` to `#303d28`, canvas
`#c6a968`. The game's grass is a clearly fresher green and its canvas paler,
on purpose, so that each stands apart from the dirt.

## Construction (feature 045)

An unfinished building must never read as a finished one.

- **Blueprint ghost:** pale cyan-blue (about `#61adff`), see-through, unshaded, with a bright fresnel edge, thin stripes drifting upward and a slow pulse (`shaders/blueprint_ghost.gdshader`). It is the only cool, glowing thing in the warm camp, so it stands out by day and at sunset.
- **Rising solid:** the real painted building is cut off at the build line (`shaders/painted_prop_build.gdshader`), so it grows from the ground up inside the ghost. A thin warm glow marks the line, and fresh timber just under it is paler.
- **Site:** four wooden stakes with a twine line, a faint dirt patch, and a small crossed pile of planks (stones, clay, scrap or shards to match the cost). Simple boxes styled as props; they sink away when the building is done.
- **Mallet:** a kid-sized barrel mallet (`art/props/camp.py` `hammer`, about 500 tris) held in the right hand while building or repairing.

## Storybook and story props (feature 047)

- **Storybook paintings:** 16:9, painted in the key art's storybook style:
  golden-hour warmth, deep-blue nights, the kids exactly as on their
  turnarounds. In game they are cover-fitted at 1600×900 under a dark text
  band over the bottom third, so faces and key props sit in the top two
  thirds (`story_art.py` can `lift` a painting that needs it).
- **Expression portraits:** the head and shoulders, cut into a 192 px round with
  a brass ring, the same for Mum and the kids.
- **Moon Lantern:** weathered granite, about 1.9 m tall. A tapered plinth of
  stone courses with a carved crescent on the front, then an iron-framed
  glass lamp, a stepped stone roof and a pointed finial. Moss and ivy grow on
  the tops and joints. Its light is moon-blue: shards inside the glass, a
  soft core, and the crescent glowing warm gold at the top stage.
- **Little golem:** knee-high and chibi, in warmer versions of the
  Moon-Eater's materials, with a head 0.42 of its height. It has a rounded face
  of upright planks with tall, deep-set amber eyes and a small smile, under a
  shaggy shingle bob with a round plank-slice ear on each side, and stick
  pegs and a sprout on top. Its shield-shaped plank trunk has a big amber
  window with a pale gold crescent. Chunky arms of stones and planks hang
  to its hips, and its legs are stacked stones. It is the only warm glow of
  its own by the fire.

## Mum (feature 043)

Mum follows her champion sheet
(`art/reference/concept-2026-10/22_mum_champion_sheet.webp`), drawn from
the team's first sheet (`14_mum_character_sheet.webp`): a grown-up on the
kids' rig, five heads tall and much longer in the legs, with empty hands
(her lantern stays in the camp). The palette is a lime jacket, a black
top, a tan scarf, charcoal trousers, brown boots with red laces, an olive
pack, a blue bedroll and a tin mug. Her storybook portraits are cut from
the first sheet's expressions. The beagle isn't adopted.

## Heroes: champions made from camping gear

The heroes are styled like a MOBA's in-game champions, child-sized
(the hero restyle, `.scratch/hero-restyle/spec.md`); Mum is their
grown-up match.

- **About 3.5 heads tall** (Mum 5), with oversized hands and boots, and clearly
  still children: hurt, dazed and cheering faces stay soft.
- **About five bold features each, no clutter.** Leo's are the hair
  bursting out of a backwards cap, the brass compass, the pack with a
  bedroll wider than his shoulders, the knotted root staff and the
  boots. Nela's are the big bouncy bun, the brass lantern always lit on
  a shepherd's crook, the great root-wood slingshot, the puffy trousers
  with one diamond a leg, and the bunny on her pack. Mum's are the long
  wavy locks, the lime jacket, the thick scarf, the blue bedroll with the
  big tin mug, and the tall red-laced boots.
- **Hero gear is camping gear** made heroic, never armour.
- **Broad flat planes with rounded edges**, a little softer on cloth.
- **They keep their own colours.** The camp's light is golden, but the
  kids and Mum answer to a more neutral version of it
  (`painted_hero_light.gdshaderinc`), so skin, blond hair and cloth stay
  as on their sheets. Judge their paint in the game, not in Blender.
- **Their tools are living wood** and grow with every tier: Leo's root
  sprouts horns, then holds an ember, then burns with a tall flame;
  Nela's prongs curl like ferns, then grow a second fork, then glow
  shard crystals. Fire is Leo's, shard green is Nela's.
- **Light is painted in**: warm and bright on the head and shoulders,
  cooler and darker towards the feet, with crisp light edges.

## Hero motion

The kids move like kids, not the rig's stock adult adventurers. Their
own clips are hand-keyed (`art/characters/hero_clips.py`) and follow
the animation principles: a short anticipation, a strike on the
contact frame, follow-through and overlap, and chibi-sized
exaggeration.

- **Leo** is bouncy and eager: a little more hop, bigger arm swings, a
  slight forward lean. His attack is a two-handed overhead swing
  with his staff: up over his right shoulder, the big knotted end down
  in front of him, then low while his head lags. The left hand lets go
  on the way back.
- **Nela** is lighter and more careful: less bounce, smaller swings, a
  more upright stance, with her slingshot held steady as she runs. Her
  attack is an aimed shot: the fork straight out in her right fist, the
  pouch drawn to her chin, then her empty hand flicks open.

Standing still, each kid has their own idle and now and then a fidget
(every 6-12 s, never the same one twice running):

- **Leo** bobs on his knees and rocks foot to foot, impatient to go.
  He shades his eyes and scans the camp, scratches his head, or lifts
  his staff to look it over and plants it back with a tap.
- **Nela** breathes slowly with a gentle sway and a listening tilt of
  the head. She squints through her slingshot's fork left and right,
  stretches her free arm up, or tucks her hair behind her ear.

Both kids share one walk and one run, varied by those knobs. The feet
stay planted: each cycle is authored for a known stride (Leo's longer
legs take longer, slower steps than Nela's quick little ones), and the
game plays it faster or slower with the kid's real speed. The run
leans in, with a short flight between steps and the knees driving up.

Being hit, going down and getting back up are shared too, sized to
each kid and scaled by their bounce. A hit is a flinch: knocked back
a little, hands up in front of the face, the knees giving, then a
wobble back to standing. Going down is a kid's flop: knocked back, a
plop onto the bottom, then flat on the back with the arms flung out
and the head rolled aside, the staff or slingshot lying beside them.
Getting up starts from exactly that pose: a dazed shake of the head,
up to sitting on the hands, another shake, a push up through a crouch,
and a quick dust-off of the front. Each kid cheers in their own way:

- **Leo** crouches and leaps with his staff thrust high and his other
  fist up, then hops into two fist pumps.
- **Nela** hugs the slingshot to her chest, makes a light little hop
  with both arms up in a V (the slingshot held high), and waves her
  free hand over her head while she sways.

The camp work is shared and takes as long as the stock clips did.
Chopping is a twist back and a forehand whack across into the trunk at
waist height, a jolt off it and a shake of the stung hand (Leo's staff
lands flat on the trunk; Nela's slingshot stays upright). Picking up is a
squat with the free left hand to the ground, a look at the find and a
pat into the pocket. Gathering is a lean in with both hands, two tugs
and a hug of the haul. Building swings the barrel mallet in one hand,
up over the shoulder and down onto the plank the other hand steadies,
landing on the blow's impact frame; between blows the kid bends to
wiggle a peg in and seats it with two light taps.

The wind-up stays within 0.1 s at play speed, so attacks still feel
instant. On the attack's contact frame the attacker holds their pose
for a blink (hit-stop), and so does the target as the hit lands, with
a little squash: one moment for Leo's swing, while Nela freezes as
she lets go and her target when the pebble lands. The camera
never shakes. Each kid turns their head toward what they are dealing
with: the mob they fight, the tree or building they work on, a mob
nearby at night, or now and then the other kid.

What hangs off a kid swings and settles on short spring chains: Leo's
fringe, nape and side tufts and his pack; Nela's fringe, locks and
top bun, her pack with the bunny riding on it, and the lantern on its
crook; Mum's long locks and bun, her pack and her tin mug. Leo's springs are a little
stiffer, so his tufts flick; Nela's hair and lantern are softer and
sway longer. They keep swinging through a hit-stop while the rest of
the pose holds, so a freeze still reads as alive.

The faces stay painted, in the same hand-painted style as the head,
and change by swapping the painted eyes and mouth:

- **Blink:** every 2-6 s, now and then a quick double blink.
- **Hit:** a wince, eyes screwed shut (`> <`) under knitted brows and
  a gritted frown, for as long as the flinch plays.
- **Cheer:** a beam, the eyes squeezed into smiling arcs and a wide
  open grin.
- **Down:** dazed, swirly eyes, one brow up and a wobbly mouth, until
  the kid is back up.

Mum blinks too; her story beats keep her neutral face.

## Mobs

The mob sheets in the concept set (06–08) are **not** adopted. The Shadow Imp,
Bramble Beast and Mushroom Gremlin keep the designs from features 026–028.
Each mob still reads by its own palette against the warm ground (spec §L, colour coding).

## Map layout (feature 032)

The camp sits in a forest clearing. Four mob lanes come in along the axes as open, trodden trails. The corners between them are four groves, each with its resource, ground, landmark and forest wall:

| Corner | Grove | What one knows it by |
|---|---|---|
| NW | Pine Grove | dark green pines over the glowing autumn ones, ferns on rusty needles, a fallen trunk |
| NE | Stony Pond | water lilies, beds of cattails, a bare gravel shore, dark mossy stones |
| SW | Woodlot | cut stumps, split firewood and boards round a woodpile, fallen leaves |
| SE | Fairy Ring | the giant old stump in a ring of red toadstools, flowers everywhere |

Footpaths lead to each grove, and the old road runs south.

This is Hollow Wood, the first campsite. Its plan is its campsite definition, `game/resources/campsites/hollow_wood.tres` (`CampsiteDefinition`), and its own props and plants are in `HollowWoodDressing`, `HollowWoodYard` and `HollowWoodPlants`. `GroundPaint` paints the plan on the ground when a run (or the title) opens the campsite (`ground_plan.gdshader`); change paths, groves and their tints there, not in `painted_ground.gdshader`, which holds only the overall tint of each texture (the knobs for the day's brightness). The rules and the map are in [`docs/history/features/032-world-layout/plan.md`](../history/features/032-world-layout/plan.md).

The Lakeshore is the second (`lakeshore.tres`, `LakeshoreDressing`, `LakeshoreYard`, `LakeshorePlants`): a lake along the whole north side (`Lake`), drawn with the pond's water, and a corner each of reeds, boulders, an old camp and stumps. So far it has existing models only.

### Ground, grass and lamplight

- **Calm, and visibly painted.** Broad brush strokes and little fans of blades, no grain, no thin single blades. Dark tufts are few and soft, so that heroes, mobs and pickups stand out.
- **A crisp edge.** Grass meets dirt in whole painted blades with a plum shade under them; small clumps lean over the edge. `CampsiteDefinition.dirt_edge()` is that line for anything placed along it (the same wobble is in `ground_plan.gdshader`: change both).
- **Plants** are `PlantField`s, one per kind, of meshes built with `PlantMesh` (broad folded leaves in vertex colours). `GrassField` places the grass, `GrovePlants` what grows only in the groves (`HollowWoodPlants` adds Hollow Wood's reeds, lily pads and toadstools). The camp's bushes and flowers go on into the groves, so that there is no seam.
- **What can be gathered is the brighter one.** Rocks to gather are pale and warm, stones of the dressing darker and cooler (`STONE_TINT`); Resin trees are orange among green pines.
- **What dressing may do.** It has no collider, blocks no building spot and stands in the same place on every start. In the yard and the lanes it stays below a hero's knee (`CampsiteDefinition.KNEE`, 0.24 m); bigger bushes and flower beds frame the edge. It keeps off everything that can be gathered, and red berries grow only on bushes that can be picked: other bushes have white or yellow flowers at most. What one can build on makes way for the building (`MakesWay`); only trees, posts and the signpost stay. `validate_project` and the smoke scenario `dressing_makes_way` check this, but not the berries.
- **Dressing makes way.** What stands under a building, a blueprint or a torch is hidden while that stands. `PlantField`s take part by themselves; any other small thing joins with one call, `MakesWay.join(node)`. Give it no collider.
- **Lamps light the ground through `GroundGlow`.** Godot lights one object with at most eight lamps and drops the rest in no set order, which could put the campfire out on the ground. `GroundGlow` paints every lamp's light into one small texture that the ground and the plants look up, the campfire first, up to 32 lamps. New lamps take part by themselves; a new ground or plant shader has to include `ground_glow.gdshaderinc`. Models are still lit by Godot, 16 lamps at most each (`max_lights_per_object`): nine reach the campfire, and with Godot's eight its stones could lose the fire's own light.
- **The yard is lived in.** Small things lie by the prop they belong to and say what the kids were just doing: a story on the blanket, a cart with its wheel off, firewood half split, washing day at the well (`HollowWoodYard`). They stay below the knee, have no collider and make way for buildings; the floor south of the fire stays empty to fight on.
- **Mob lanes** are trails of dark plum leaves that taper off toward the camp; footpaths and the road are bare warm dirt. No flowers grow on a trail, and nothing in a lane is over the knee. At the far end bare clawed trees and a lit jack-o'-lantern stand *beside* the lane: that is where mobs come from. Nothing may stand between the camera, which looks north, and a mob in a lane; the validator casts that ray.
- **The forest wall** has the trees of the grove before it, with clumps of bushes at their feet (`BushField.build_wall`). In the south and south of the lanes from the side its edge is bushes only, so that no crown covers who stands there. The far hills are wooded in the same leaves, a step deeper; no orange, which is the Resin trees' alone. The title and hero select, whose low camera looks out to the horizon every way, get one more ring of woods (`WorldDressing.close_horizon`).

## UI: "campcraft" (feature 033)

The HUD and menus are built from the same camp materials as the world, not a
cold overlay.

- **Plates.** Dark walnut with plank grain, a brass rim (`#c9974a`), an ink
  inner line and brass rivets in the corners. Shadows are warm brown.
- **Accents.** Cream canvas (`#efe2c4`) for key tabs, level badges, tooltips,
  the imp tag and the event ribbon. Ember orange for fire and highlights,
  moon-blue for night.
- **Bars.** Rounded, in a warm dark trough with a brass rim: HP leaf-green
  (`#6cc04a`), campfire ember, XP lavender. World health bars match,
  and show only over the hurt; the campfire's is in the top strip alone.
- **Numbers.** An ordinary hit puts up a small number; a signature move or
  the hit that finishes someone a big one.
- **Type.** Cinzel for titles, Nunito Sans for body. Text is cream with a dark
  brown (`#28180e`) outline, never pure black or grey-white.
- **Footprint.** The HUD stays in the corners and edges, out of the play band.
  The top centre is one slim strip (moons, day dial, campfire; the lantern dial on its left and the omen's icon on its right), and banners
  appear on a ribbon just below it, or low above the hero bar when fighters
  stand there. Speech bubbles make way for all of it.
- **Rings on the ground.** Thin and faint, so the fighters stand out. Only
  the rings that warn of a coming hit (`Telegraph`: the stomp, the push
  marks) are bold.
- **Artwork.** `art/ui/hud_kit.py` generates the 9-slice pieces into
  `game/assets/ui/hud/`; `UiKit` and `HudWidgets` use them.

## Out of scope for now

The river, waterfall and bridge (10), the ruins (11) and the village houses (12)
are reference for future biomes, not for the camp.
