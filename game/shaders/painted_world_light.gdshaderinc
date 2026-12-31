// How the sun and the moon fall on the ground and the grass (world
// restyle): plain Lambert, but where they do not reach there is a
// colour, plum-brown by day and blue at night, never black. More ambient
// light cannot do that: the grade (post_tiltshift.gdshader) crushes it.
// WorldLighting sets the colour for each phase, as linear light.
// Lamps and fires are left out: they come from ground_glow.gdshaderinc.

global uniform vec3 sun_shadow_fill;

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float facing = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
		DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * facing / PI;
		// What the sun reaches keeps the sun's own colour, however low it stands.
		DIFFUSE_LIGHT += sun_shadow_fill * (1.0 - ATTENUATION * smoothstep(0.0, 0.25, facing));
	}
}
