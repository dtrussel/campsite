shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/painted_world_light.gdshaderinc"

// Hand-painted ground: tiling painted textures baked by
// art/ground/textures.py (grass, packed dirt, autumn leaf litter). Where
// each shows, and in which tint, comes from ground_plan.gdshader, painted
// once by GroundPaint. Two rotated samples per texture, blended by
// large-scale noise, hide the tiling. Fine texel mottling (HD-2D target).

uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaves_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grass_tile = 7.0;
uniform float dirt_tile = 5.0;
uniform float leaves_tile = 5.5;
uniform vec4 mud_color : source_color = vec4(0.22, 0.18, 0.13, 1.0);
uniform float texel_size = 0.06;
uniform float texel_amount = 0.12;
// Set by GroundPaint.apply_to(): the parts of ground_plan.gdshader.
uniform sampler2D plan_grass : filter_linear, repeat_disable;
uniform sampler2D plan_leaves : filter_linear, repeat_disable;
uniform sampler2D plan_dirt : filter_linear, repeat_disable;
uniform float plan_extent = 120.0;
uniform float plan_brightest = 1.125;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Two differently rotated/scaled samples, cross-faded by `second`.
vec3 untiled(sampler2D tex, vec2 p, float tile, float second) {
	vec2 uv_a = p / tile;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	vec2 uv_b = rot * p / (tile * 1.37) + vec2(0.37, 0.71);
	vec3 a = texture(tex, uv_a).rgb;
	vec3 b = texture(tex, uv_b).rgb;
	return mix(a, b, second);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 plan_uv = p / plan_extent + vec2(0.5);
	vec4 grass = texture(plan_grass, plan_uv);
	vec4 leaves = texture(plan_leaves, plan_uv);
	vec3 dirt = texture(plan_dirt, plan_uv).rgb;
	vec3 color = untiled(grass_tex, p, grass_tile, grass.a) * grass.rgb
		+ untiled(leaves_tex, p, leaves_tile, grass.a) * leaves.rgb
		+ untiled(dirt_tex, p, dirt_tile, grass.a) * dirt
		+ mud_color.rgb * leaves.a;
	color *= plan_brightest;

	// Crisp painted texels.
	color *= 1.0 + (hash(floor(p / texel_size)) - 0.5) * texel_amount;
	ALBEDO = color;
	ROUGHNESS = 1.0;
}
