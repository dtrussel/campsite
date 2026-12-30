extends RefCounted

## How dark, middling and bright a picture is: the numbers the comparison
## views (world_views.gd) print beside the style target's. A guide for
## the eye, never a pass or fail.

## The darkest 5%, median and brightest 5% (0-255) of the style target,
## art/reference/concept-2026-10/13_style_target_village.webp.
const STYLE_TARGET: Array[int] = [52, 122, 187]
const SHARES: Array[float] = [0.05, 0.5, 0.95]
## The HUD's strips along the top and the bottom, as shares of the height.
const HUD_TOP: float = 0.13
const HUD_BOTTOM: float = 0.16


## The part of a game frame between the HUD's strips.
static func without_hud(frame: Image) -> Image:
	var top: int = ceili(frame.get_height() * HUD_TOP)
	var bottom: int = ceili(frame.get_height() * HUD_BOTTOM)
	return frame.get_region(Rect2i(0, top, frame.get_width(), frame.get_height() - top - bottom))


## The brightness (Rec. 709 luma, 0-255) that 5%, half and 95% of the
## pixels stay under.
static func measure(picture: Image) -> Array[int]:
	var rgb: Image = picture.duplicate() as Image
	if rgb.is_compressed():
		rgb.decompress()
	rgb.convert(Image.FORMAT_RGB8)
	var bytes: PackedByteArray = rgb.get_data()
	var counts: PackedInt32Array = PackedInt32Array()
	counts.resize(256)
	for i in range(0, bytes.size(), 3):
		counts[roundi(bytes[i] * 0.2126 + bytes[i + 1] * 0.7152 + bytes[i + 2] * 0.0722)] += 1
	var total: int = bytes.size() / 3
	var measured: Array[int] = []
	for share in SHARES:
		var under: int = 0
		var level: int = 0
		while level < 255 and under + counts[level] < total * share:
			under += counts[level]
			level += 1
		measured.append(level)
	return measured
