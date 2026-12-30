shader_type spatial;
// The kids and Mum: painted_prop's finish, lit so they keep their
// own colours (painted_hero_light.gdshaderinc).
render_mode specular_disabled;

#include "res://shaders/painted_common.gdshaderinc"
#include "res://shaders/painted_hero_light.gdshaderinc"

uniform sampler2D albedo_texture : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0);

varying vec3 local_pos;
varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	local_pos = VERTEX;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 c = texture(albedo_texture, UV) * albedo_color;
	ALBEDO = painted_finish(hero_paint(c.rgb), local_pos, world_pos, normalize(world_normal));
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}
