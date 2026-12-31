shader_type spatial;
render_mode cull_disabled, specular_disabled;

#include "res://shaders/painted_world_light.gdshaderinc"
#include "res://shaders/ground_glow.gdshaderinc"

// The plants of the painted world (PlantField), in the vertex colours
// PlantMesh gave them times the instance colour. A plant's normals are
// its own round shape's, so it lights as one and not leaf by leaf.
// UV.x: how far a vertex sways (0 rooted). UV.y: how much sun gold.

uniform float wind_strength = 0.05;
uniform float wind_speed = 1.3;
uniform vec4 gold : source_color = vec4(1.0, 0.86, 0.42, 1.0);
uniform float gold_amount = 0.25;

varying float gilt;
varying vec3 glow;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	// A slow wind that travels across the field.
	float wave = sin(root.x * 0.35 + root.z * 0.2 + TIME * wind_speed)
		+ 0.5 * sin(root.x * 1.1 + VERTEX.x * 2.0 - TIME * wind_speed * 1.7);
	VERTEX.x += wave * wind_strength * UV.x;
	VERTEX.z += wave * wind_strength * 0.5 * UV.x;
	gilt = UV.y * gold_amount;
	glow = ground_glow_at(root);
	// Matches vertex colours to the painted ground's under the camp's grade.
	COLOR.rgb = pow(COLOR.rgb, vec3(1.3));
}

void fragment() {
	// Leaves are lit from both sides alike.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = COLOR.rgb * mix(vec3(1.0), gold.rgb * 1.5, gilt);
	EMISSION = ALBEDO * glow;
	ROUGHNESS = 1.0;
}
