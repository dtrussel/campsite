shader_type spatial;
render_mode cull_disabled, specular_disabled;

#include "res://shaders/painted_world_light.gdshaderinc"
#include "res://shaders/ground_glow.gdshaderinc"

// Wildflowers, reeds and lily pads for a MultiMesh (the grass is
// plant.gdshader). Blades sway in a slow wind
// that travels across the field; colour grades from a dark base to the
// per-instance tip colour (INSTANCE COLOR), which also lets a few tufts
// read as flowers. Feature 031 M4: a deeper base and sunlit tips give
// the blade texture of the HD-2D target.

uniform vec4 base_color : source_color = vec4(0.18, 0.3, 0.1, 1.0);
uniform float wind_strength = 0.12;
uniform float wind_speed = 1.3;
// Height (m) where the instance colour has fully taken over; flowers
// (feature 031) use a low value so their heads read as solid colour.
uniform float color_height = 0.45;
uniform float tip_glow = 0.12;

varying float blade_height;
varying vec3 glow;

void vertex() {
	blade_height = clamp(VERTEX.y / color_height, 0.0, 1.0);
	vec3 world = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	glow = ground_glow_at(world);
	float wave = sin(world.x * 0.35 + world.z * 0.2 + TIME * wind_speed)
		+ 0.5 * sin(world.x * 1.1 - TIME * wind_speed * 1.7);
	VERTEX.x += wave * wind_strength * blade_height * blade_height;
	VERTEX.z += wave * wind_strength * 0.5 * blade_height * blade_height;
	// Point normals up so tufts light like the ground they sit on.
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	// Two-sided blades: light back faces like front faces.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 tip = COLOR.rgb;
	tip *= 1.0 + tip_glow * smoothstep(0.6, 1.0, blade_height);
	ALBEDO = mix(base_color.rgb, tip, smoothstep(0.0, 0.9, blade_height));
	EMISSION = ALBEDO * glow;
	ROUGHNESS = 1.0;
}
