shader_type canvas_item;
render_mode unshaded, blend_disabled;

// The light of every lamp and fire on flat ground, seen from above
// (GroundGlow paints it when one of them changes). The same falloff as Godot's
// omni lights. ground_glow.gdshaderinc reads it.

uniform float extent = 52.0;
// GroundGlow.MOST_LAMPS.
uniform int lamp_count = 0;
uniform vec4 lamp_places[32];   // x, y, z, range
uniform vec4 lamp_colours[32];  // linear colour times energy, falloff

void fragment() {
	vec2 p = (UV - vec2(0.5)) * extent;
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 32; i++) {
		if (i >= lamp_count) {
			break;
		}
		vec4 place = lamp_places[i];
		vec3 to_lamp = vec3(place.x - p.x, max(place.y, 0.0), place.z - p.y);
		float away = max(length(to_lamp), 0.0001);
		float reach = away / place.w;
		reach *= reach;
		reach = max(1.0 - reach * reach, 0.0);
		glow += lamp_colours[i].rgb * (reach * reach * pow(away, -lamp_colours[i].a) * to_lamp.y / away);
	}
	// As a picture's brightness, not as light: see ground_glow.gdshaderinc.
	COLOR = vec4(pow(clamp(glow / 8.0, 0.0, 1.0), vec3(1.0 / 2.2)), 1.0);
}
