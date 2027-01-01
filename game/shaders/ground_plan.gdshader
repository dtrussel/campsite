shader_type canvas_item;
render_mode unshaded, blend_disabled;

// The map plan, painted once into textures for painted_ground.gdshader
// (GroundPaint runs this, one PART after the other). Each part is the
// tint of one painted texture, and in alpha where it shows:
//   part 0: grass, and how much leaf litter lies on it
//   part 1: leaf litter, and the water's mud
//   part 2: dirt, and a ramp across its edge: 0.5 on it, 1.6 m from 0 to
//           1. The ground shader cuts it along the painted blades.
// A worn dirt clearing around the campfire, footpaths, a ground per
// grove, trodden mob lanes, the water's mud bank and a darker, cooler
// "haunted" forest floor toward the edge where the night mobs come from.

uniform int part = 0;
// Metres of ground from side to side, and the tint stored as 1.0.
uniform float extent = 120.0;
uniform float brightest = 1.125;
uniform vec3 edge_tint = vec3(0.56, 0.5, 0.54);
uniform vec3 lane_tint = vec3(0.80, 0.72, 0.80);
uniform vec3 glade_tint = vec3(1.1, 1.0, 0.86);
uniform vec3 needle_tint = vec3(1.0, 0.68, 0.52);
uniform vec3 stone_tint = vec3(0.82, 0.92, 1.08);
uniform vec3 lush_tint = vec3(0.84, 1.0, 0.78);
uniform vec3 ring_tint = vec3(0.68, 0.8, 0.72);
uniform vec3 shore_tint = vec3(0.86, 1.02, 1.12);
uniform float lane_start = 10.0;
uniform float lane_width = 1.4;
uniform float edge_start = 17.0;
uniform float edge_end = 30.0;
// Set by CampsiteDefinition.apply_to_ground(): path segments (ax, az, bx,
// bz) with half-widths, groves (cx, cz, radius, ground), the sides that
// have a mob lane (north, east, south, west: 1 or 0), the pond (cx, cz,
// radius) and the z a lake lies north of (0: none), the shore of both,
// and a ring of darker grass.
uniform float clearing_radius = 5.2;
uniform vec4 path_segments[24];
uniform float path_widths[24];
uniform int path_count = 0;
uniform vec4 groves[4];
uniform vec4 lane_sides = vec4(0.0);
uniform vec3 pond = vec3(0.0, 0.0, 0.0);
uniform float lake_line = 0.0;
uniform float shore = 0.9;
uniform vec2 ring_middle = vec2(0.0, 0.0);
uniform float ring_radius = 0.0;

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

// The same as in CampsiteDefinition.dirt_edge().
float wobble(vec2 p) {
	return 0.34 * sin(p.x * 1.3 + 1.7 * sin(p.y * 0.9)) + 0.24 * sin(p.y * 1.9 + p.x * 0.7 + 2.0)
		+ 0.12 * sin(p.x * 3.1 - p.y * 2.3);
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * extent;
	float tint = fbm(p * 0.035 + vec2(40.0, 11.0));
	float ragged = (fbm(p * 0.8) - 0.5) * 1.6;
	float patchy = smoothstep(0.38, 0.62, fbm(p * 0.55 + vec2(3.0, 8.0)));

	// Broad sunny / shady meadow patches.
	vec3 grass = mix(vec3(0.88, 0.93, 0.94), vec3(1.06, 1.03, 0.95), smoothstep(0.3, 0.7, tint));

	// Dirt: the clearing and the footpaths out to the groves, darker
	// where they are less trodden and scorched right around the fire.
	float r = length(p);
	float edge = min(r - clearing_radius + wobble(p), path_distance(p) + wobble(p) * 0.35);
	float ramp = clamp(0.5 - edge / 1.6, 0.0, 1.0);
	vec3 dirt = vec3(mix(0.86, 1.03, smoothstep(0.0, 1.4, -edge)));
	dirt = mix(dirt * vec3(0.55, 0.47, 0.42), dirt, smoothstep(0.8, 1.7, r + wobble(p * 1.7) * 0.4));

	// Haunted edge: toward the forest, leaf litter takes over and
	// colours cool and darken.
	float edge_d = max(abs(p.x), abs(p.y)) + ragged * 2.0;
	float litter = 0.85 * smoothstep(edge_start - 5.0, edge_start + 3.0,
		edge_d + (fbm(p * 0.3) - 0.5) * 9.0 + (fbm(p * 1.1 + vec2(5.0, 2.0)) - 0.5) * 5.0);
	vec3 leaves = vec3(1.0);
	vec3 forest = mix(vec3(1.0), edge_tint, smoothstep(edge_start, edge_end, edge_d) * 0.65);

	// Grove grounds (numbered as CampsiteGrove.Ground).
	for (int i = 0; i < 4; i++) {
		vec4 g = groves[i];
		if (g.z <= 0.0) {
			continue;
		}
		float d = length(p - g.xy) + (fbm(p * 0.45 + float(i) * 7.0) - 0.5) * 3.0;
		float w = 1.0 - smoothstep(g.z * 0.4, g.z, d);
		int ground = int(g.w + 0.5);
		if (ground == 0) {
			// Needles: rusty litter under pines.
			litter = max(litter, w * mix(0.7, 1.0, patchy));
			leaves = mix(leaves, needle_tint, w);
		} else if (ground == 1) {
			// Gravel: bare, cooler, gravelly patches.
			float bare = w * patchy;
			ramp = max(ramp, bare * 0.85);
			dirt = mix(dirt, stone_tint, w * smoothstep(-0.2, 0.2, edge));
		} else if (ground == 2) {
			// Leaves: warm, fallen leaves under the trees.
			litter = max(litter, w * 0.8 * patchy);
			leaves = mix(leaves, glade_tint, w);
		} else if (ground == 3) {
			// Lush: deep green.
			grass *= mix(vec3(1.0), lush_tint, w);
			if (ring_radius > 0.0) {
				float ring = abs(length(p - ring_middle) - ring_radius + wobble(p) * 0.25);
				grass *= mix(vec3(1.0), ring_tint, 1.0 - smoothstep(0.25, 0.6, ring));
			}
		}
	}

	// Mob lanes: trodden, darker trails in from the forest gaps. They
	// taper off toward the camp and break up into patches of leaves.
	float lane_along = max(abs(p.x), abs(p.y));
	float lane_across = min(abs(p.x), abs(p.y)) + sin(lane_along * 0.45) * 0.5 * sign(p.x * p.y);
	float lane_reach = smoothstep(lane_start - 2.5, lane_start + 5.0, lane_along);
	float lane_half = lane_width * (0.25 + 0.95 * lane_reach);
	float lane = (1.0 - smoothstep(lane_half * 0.4, lane_half, abs(lane_across) + ragged * 0.5))
		* (abs(p.x) > abs(p.y) ? (p.x > 0.0 ? lane_sides.y : lane_sides.w) : (p.y > 0.0 ? lane_sides.z : lane_sides.x))
		* clamp(lane_reach * 1.3 + (fbm(p * 0.9 + vec2(9.0, 4.0)) - 0.5) * 1.6 * (1.0 - lane_reach), 0.0, 1.0);
	litter = max(litter, lane);
	leaves = mix(leaves, lane_tint, lane);

	// The pale gravel shore, dark and wet at the water (the water
	// mesh sits on top).
	float mud = 0.0;
	if (pond.z > 0.0 || lake_line != 0.0) {
		float bank = pond.z > 0.0 ? length(p - pond.xy) - pond.z : 1000.0;
		if (lake_line != 0.0) {
			// The same as in CampsiteDefinition.lake_edge().
			bank = min(bank, p.y - lake_line - 0.55 * sin(p.x * 0.26 + 0.8) - 0.3 * sin(p.x * 0.71 + 2.1));
		}
		float gravel = clamp(0.5 - (bank - shore + wobble(p)) / 1.6, 0.0, 1.0);
		ramp = max(ramp, gravel);
		dirt = mix(dirt, shore_tint, smoothstep(0.3, 0.6, gravel) * smoothstep(-0.2, 0.2, edge));
		mud = 0.8 * (1.0 - smoothstep(0.1, 0.45, bank + ragged * 0.25));
	}

	if (part == 0) {
		COLOR = vec4(grass * forest / brightest, litter);
	} else if (part == 1) {
		COLOR = vec4(leaves * forest / brightest, mud);
	} else {
		COLOR = vec4(dirt * forest / brightest, ramp);
	}
}
