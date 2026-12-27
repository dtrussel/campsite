shader_type canvas_item;
render_mode unshaded, blend_disabled;

// The map plan, painted once into textures for painted_ground.gdshader
// (GroundPaint runs this, one PART after the other). The ground's colour
// is always the three painted textures, each times a tint, plus mud; so
// those tints are all it needs:
//   part 0: grass tint, and in alpha which of the two samples to show
//   part 1: leaf litter tint, and in alpha the pond's mud
//   part 2: dirt tint
// A worn dirt clearing around the campfire with a ragged edge, footpaths,
// a ground per grove, trodden mob lanes, the pond's mud bank and a
// darker, cooler "haunted" forest floor toward the edge where the night
// mobs come from.

uniform int part = 0;
// Metres of ground from side to side, and the tint stored as 1.0.
uniform float extent = 120.0;
uniform float brightest = 1.125;
uniform vec3 edge_tint = vec3(0.56, 0.5, 0.54);
uniform vec3 needle_tint = vec3(0.72, 0.5, 0.36);
uniform vec3 stone_tint = vec3(0.8, 0.8, 0.84);
uniform vec3 lush_tint = vec3(0.84, 1.0, 0.78);
uniform float lane_start = 10.0;
uniform float lane_width = 1.4;
uniform float edge_start = 17.0;
uniform float edge_end = 30.0;
// Set by WorldLayout.apply_to_ground(): path segments (ax, az, bx, bz)
// with half-widths, groves (cx, cz, radius, zone) and the pond
// (cx, cz, radius).
uniform float clearing_radius = 5.4;
uniform vec4 path_segments[24];
uniform float path_widths[24];
uniform int path_count = 0;
uniform vec4 groves[4];
uniform vec3 pond = vec3(0.0, 0.0, 0.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(17.0, 9.0);
		a *= 0.5;
	}
	return v;
}

// Distance to the nearest path minus its half-width (negative inside).
float path_distance(vec2 p) {
	float best = 1000.0;
	for (int i = 0; i < 24; i++) {
		if (i >= path_count) {
			break;
		}
		vec4 seg = path_segments[i];
		vec2 ab = seg.zw - seg.xy;
		float t = clamp(dot(p - seg.xy, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
		best = min(best, length(p - seg.xy - ab * t) - path_widths[i]);
	}
	return best;
}

// The colour so far: how much of each painting, by colour channel.
struct Mix {
	vec3 grass;
	vec3 leaves;
	vec3 dirt;
};

Mix tinted(Mix m, vec3 tint) {
	return Mix(m.grass * tint, m.leaves * tint, m.dirt * tint);
}

Mix cover_leaves(Mix m, vec3 tint, float w) {
	m = tinted(m, vec3(1.0 - w));
	m.leaves += tint * w;
	return m;
}

Mix cover_dirt(Mix m, vec3 tint, float w) {
	m = tinted(m, vec3(1.0 - w));
	m.dirt += tint * w;
	return m;
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * extent;
	float macro = fbm(p * 0.07);
	float tint = fbm(p * 0.035 + vec2(40.0, 11.0));
	float ragged = (fbm(p * 0.8) - 0.5) * 1.6;
	float patchy = smoothstep(0.38, 0.62, fbm(p * 0.55 + vec2(3.0, 8.0)));

	// Broad sunny / shady meadow patches.
	Mix m = Mix(mix(vec3(0.82, 0.86, 0.9), vec3(1.1, 1.06, 0.92), smoothstep(0.3, 0.7, tint)),
		vec3(0.0), vec3(0.0));

	// Grove grounds (zone ids from WorldLayout.Zone).
	for (int i = 0; i < 4; i++) {
		vec4 g = groves[i];
		if (g.z <= 0.0) {
			continue;
		}
		float d = length(p - g.xy) + (fbm(p * 0.45 + float(i) * 7.0) - 0.5) * 3.0;
		float w = 1.0 - smoothstep(g.z * 0.4, g.z, d);
		int zone = int(g.w + 0.5);
		if (zone == 2) {
			// Pine grove: rusty needle litter.
			m = cover_leaves(m, needle_tint, w * mix(0.6, 0.9, patchy));
		} else if (zone == 3) {
			// Stony pond: bare, cooler, gravelly patches.
			m = cover_dirt(m, stone_tint, w * 0.65 * patchy);
		} else if (zone == 4) {
			// Woodlot: warm fallen leaves under the trees.
			m = cover_leaves(m, vec3(1.06, 0.98, 0.84), w * 0.55 * patchy);
		} else if (zone == 5) {
			// Berry hollow: lush, deep green.
			m = tinted(m, mix(vec3(1.0), lush_tint, w));
		}
	}

	// Mob lanes: trodden, darker trails in from the forest gaps.
	float lane_along = max(abs(p.x), abs(p.y));
	float lane_across = min(abs(p.x), abs(p.y)) + sin(lane_along * 0.45) * 0.5 * sign(p.x * p.y);
	float lane_mask = (1.0 - smoothstep(lane_width * 0.4, lane_width, lane_across + ragged * 0.6))
		* smoothstep(lane_start, lane_start + 5.0, lane_along);
	m = cover_leaves(m, vec3(0.72, 0.66, 0.74), lane_mask * 0.75);

	// Dirt clearing around the campfire, with a ragged painted edge,
	// and the footpaths out to the groves.
	float r = length(p);
	float dirt_mask = 1.0 - smoothstep(clearing_radius - 0.5, clearing_radius + 0.3, r + ragged);
	float path_d = path_distance(p) + ragged * 0.3;
	float path_mask = 1.0 - smoothstep(-0.22, 0.22, path_d);
	dirt_mask = max(dirt_mask, path_mask);
	// Paths: a paler, worn centre and darker trodden edges.
	vec3 dirt = vec3(mix(1.0, mix(1.08, 0.88, smoothstep(-0.7, 0.0, path_d)), path_mask));
	// Darker scorched ring right around the fire.
	dirt = mix(dirt * vec3(0.5, 0.45, 0.42), dirt, smoothstep(0.7, 1.9, r));
	// A soft darker rim where the grass is trampled.
	float rim = smoothstep(clearing_radius - 1.2, clearing_radius, r + ragged) * dirt_mask;
	dirt *= 1.0 - rim * 0.18;
	m = cover_dirt(m, dirt, dirt_mask);

	// Haunted edge: toward the forest, leaf litter takes over and
	// colours cool and darken.
	float edge_d = max(abs(p.x), abs(p.y)) + ragged * 2.0;
	float litter = smoothstep(edge_start - 5.0, edge_start + 3.0, edge_d + (fbm(p * 0.3) - 0.5) * 6.0);
	m = cover_leaves(m, vec3(1.0), litter * 0.85);
	float edge = smoothstep(edge_start, edge_end, edge_d);
	m = tinted(m, mix(vec3(1.0), edge_tint, edge * 0.65));

	// The pond's dark mud bank (the water mesh sits on top).
	float mud = 0.0;
	if (pond.z > 0.0) {
		float bank = 0.85 * (1.0 - smoothstep(pond.z - 0.2, pond.z + 1.1, length(p - pond.xy) + ragged * 0.5));
		m = tinted(m, vec3(1.0 - bank));
		mud = (0.8 + 0.4 * macro) * bank;
	}

	if (part == 0) {
		COLOR = vec4(m.grass / brightest, smoothstep(0.35, 0.65, macro));
	} else if (part == 1) {
		COLOR = vec4(m.leaves, mud) / brightest;
	} else {
		COLOR = vec4(m.dirt / brightest, 1.0);
	}
}
