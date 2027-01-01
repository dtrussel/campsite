shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

// Hover highlight overlay: a bright fresnel rim plus a faint body tint,
// used as material_overlay on whatever the pointer is over. `most` caps
// what it adds: without that, sunlit wood burns out to white wherever it
// faces a little away.

uniform vec4 rim_color : source_color = vec4(1.0, 0.3, 0.2, 1.0);
uniform float rim_power = 2.2;
uniform float body = 0.1;
uniform float most = 0.34;

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float pulse = 0.85 + 0.15 * sin(TIME * 6.0);
	ALBEDO = rim_color.rgb * min(fresnel * 1.6 + body, most) * pulse;
}
