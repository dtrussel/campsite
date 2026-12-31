// The light of the lamps and fires where the ground is `world`. Add it
// to EMISSION, times the ALBEDO. GroundGlow.light() sets the uniforms and
// keeps Godot's own lamps off the node.

uniform sampler2D ground_glow : filter_linear, repeat_disable, hint_default_black;
uniform float ground_glow_extent = 52.0;

vec3 ground_glow_at(vec3 world) {
	// The Compatibility renderer turns ALBEDO and EMISSION from picture
	// brightness into light itself, after fragment(); so this stays one too.
	// 2.573 is the brightness of a light of 8, the most the texture holds.
	return texture(ground_glow, world.xz / ground_glow_extent + vec2(0.5)).rgb * 2.573;
}
