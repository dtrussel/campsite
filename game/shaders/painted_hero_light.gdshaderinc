// How light falls on the heroes (hero restyle): the camp's light is
// strongly coloured, and on them it would turn skin, blond hair and lime
// cloth all the same yellow. So they answer to a more neutral version of
// each light, as bright as the real one, and keep the colours of their
// concept sheets while the camp around them stays golden.
// Wrap-lit like diffuse_lambert_wrap at full roughness.

// How far the sun's and the moon's colour is taken out, and the fires'.
uniform float sun_neutral : hint_range(0.0, 1.0) = 0.95;
uniform float lamp_neutral : hint_range(0.0, 1.0) = 0.5;
// What the taken-out colour becomes: cool, because the grade warms all.
uniform vec3 neutral_tint = vec3(1.02, 0.94, 1.25);
// Below 1 it keeps gold from clipping to lemon in the sun.
uniform float light_gain = 0.7;
// The paint's own saturation: tonemap and grade add some back.
uniform float paint_saturation : hint_range(0.0, 1.0) = 0.8;
// Lifts near-black cloth, or it is a hole in the night.
uniform vec3 paint_lift = vec3(0.010, 0.010, 0.014);
// A flat fill from every light, so shaded faces still read: from the sun
// and moon, and more from the fires, which are all there is at night.
uniform float fill_amount = 0.06;
uniform float lamp_fill_amount = 0.11;
// A real rim along the silhouette, on the lit side.
uniform float edge_amount = 0.3;

vec3 hero_paint(vec3 paint) {
	return mix(vec3(dot(paint, vec3(0.2126, 0.7152, 0.0722))), paint, paint_saturation) + paint_lift;
}

void light() {
	float brightness = dot(LIGHT_COLOR, vec3(0.2126, 0.7152, 0.0722));
	vec3 colour = mix(LIGHT_COLOR, brightness * neutral_tint, LIGHT_IS_DIRECTIONAL ? sun_neutral : lamp_neutral) * light_gain;
	float facing = dot(NORMAL, LIGHT);
	float wrap = max(0.0, (facing + 1.0) * 0.25) / PI;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * smoothstep(-0.2, 0.6, facing);
	DIFFUSE_LIGHT += colour * ATTENUATION * (wrap + edge * edge_amount / PI);
	DIFFUSE_LIGHT += colour * (LIGHT_IS_DIRECTIONAL ? fill_amount : lamp_fill_amount);
}
