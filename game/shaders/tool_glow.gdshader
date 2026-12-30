shader_type spatial;
// The glowing parts of the heroes' tool tiers (art/characters/
// tool_tiers.py): embers, flames and glow shard crystals. Unlit vertex
// colours that breathe a little; UV.x is how far a point sways (a
// flame's tip 1, embers and crystals 0). The mesh hangs on the hand in
// the rig's rest space, so the flame moves with the tool.
render_mode unshaded;

uniform float brightness = 1.45;
uniform float pulse_amount : hint_range(0.0, 1.0) = 0.12;
uniform float sway = 0.07;                                  // metres, at the model's own scale

void vertex() {
	float t = TIME * 6.0;
	float w = UV.x * sway;
	VERTEX += w * vec3(sin(t + VERTEX.y * 11.0) + 0.5 * sin(t * 2.3 + VERTEX.x * 17.0),
		0.6 * sin(t * 1.7 + VERTEX.x * 13.0),
		cos(t * 1.2 + VERTEX.y * 9.0) + 0.5 * sin(t * 2.7));
}

void fragment() {
	float pulse = 1.0 + pulse_amount * (0.6 * sin(TIME * 3.1) + 0.4 * sin(TIME * 7.3));
	ALBEDO = COLOR.rgb * brightness * pulse;
}
