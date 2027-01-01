shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/painted_world_light.gdshaderinc"
#include "res://shaders/ground_glow.gdshaderinc"

// Hand-painted ground: tiling textures painted by art/ground/textures.py
// (grass, packed dirt, autumn leaf litter). Where each shows, and in
// which tint, comes from ground_plan.gdshader, painted once by
// GroundPaint. The grass's alpha is how high its blades stand: where it
// meets dirt or litter they lap over in whole blades, with a plum shade
// under them on the dirt. No grain, and no second sample to hide the
// tiling: it would blur the brush strokes, and tints and plants break it.
// Filtered like the props' textures, not anisotropic: on a Radeon 780M
// under Windows the anisotropic ones, the only ones in the game, came out
// white. From the game's camera the two look the same.

uniform sampler2D grass_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D leaves_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float grass_tile = 7.6;
uniform float dirt_tile = 8.0;
uniform float leaves_tile = 7.0;
// Bring the paintings to the style target's brightness under the day's sun.
uniform vec3 grass_tint = vec3(0.655, 0.79, 0.78);
uniform vec3 dirt_tint = vec3(0.735, 0.70, 0.71);
uniform vec3 leaves_tint = vec3(0.92, 0.90, 0.92);
uniform vec4 mud_color : source_color = vec4(0.22, 0.18, 0.13, 1.0);
// How far the blades move the dirt's edge, how soft it is and how wide
// their shade: in the plan's ramp, 1.6 m to 1.
uniform float lap = 0.42;
uniform float edge_soft = 0.025;
uniform float shade_width = 0.1;
uniform vec3 shade_tint = vec3(0.51, 0.35, 0.33);
// Set by GroundPaint.apply_to(): the parts of ground_plan.gdshader.
uniform sampler2D plan_grass : filter_linear, repeat_disable;
uniform sampler2D plan_leaves : filter_linear, repeat_disable;
uniform sampler2D plan_dirt : filter_linear, repeat_disable;
uniform float plan_extent = 120.0;
uniform float plan_brightest = 1.125;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 plan_uv = p / plan_extent + vec2(0.5);
	vec4 grass_plan = texture(plan_grass, plan_uv);
	vec4 leaves_plan = texture(plan_leaves, plan_uv);
	vec4 dirt_plan = texture(plan_dirt, plan_uv);
	vec4 blades = texture(grass_tex, p / grass_tile);
	vec3 grass = blades.rgb * grass_plan.rgb * grass_tint;
	vec3 leaves = texture(leaves_tex, p / leaves_tile).rgb * leaves_plan.rgb * leaves_tint;
	vec3 dirt = texture(dirt_tex, p / dirt_tile).rgb * dirt_plan.rgb * dirt_tint;

	float litter = smoothstep(0.42, 0.58, grass_plan.a + (0.5 - blades.a) * 0.5);
	vec3 color = mix(grass, leaves, litter);
	// Above 0 the dirt shows.
	float bare = dirt_plan.a - 0.5 - (blades.a - 0.5) * lap;
	dirt *= mix(shade_tint, vec3(1.0), smoothstep(0.0, shade_width, bare));
	color = mix(color, dirt, smoothstep(-edge_soft, edge_soft, bare));
	color = mix(color * plan_brightest, mud_color.rgb, leaves_plan.a);
	ALBEDO = color;
	EMISSION = color * ground_glow_at(world_pos);
	ROUGHNESS = 1.0;
}
