shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/painted_common.gdshaderinc"
#include "res://shaders/painted_world_light.gdshaderinc"
#include "res://shaders/ground_glow.gdshaderinc"

// The small things that lie in the yard (YardThings): the painted props'
// finish, lit like the ground they lie on. The instance colour is each
// one's own shade.

uniform sampler2D albedo_texture : source_color, hint_default_white, filter_linear_mipmap;

varying vec3 local_pos;
varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 glow;

void vertex() {
	local_pos = VERTEX;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	glow = ground_glow_at(world_pos);
}

void fragment() {
	vec3 up = normalize(world_normal);
	ALBEDO = painted_finish(texture(albedo_texture, UV).rgb * COLOR.rgb, local_pos, world_pos, up);
	// Lamps shine from above: the sides get less of them.
	EMISSION = ALBEDO * glow * mix(0.6, 1.0, clamp(up.y, 0.0, 1.0));
	ROUGHNESS = 1.0;
}
