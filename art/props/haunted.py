"""Feature 025: painted replacements for the last KayKit environment
models, in the same chunky hand-painted style as camp.py / forage.py.
Each matches the footprint of the model it replaces, so the world
dressing keeps its positions and (mostly) its scales.

- jack_o_lantern (+ glowing face) / pumpkin_small: ribbed pumpkins
- camp_lantern:    a floor lantern with a warm glowing flame
- water_bucket:    staved bucket with iron bands and water
- dead_tree_a/b/c: bare, clawed trees at the haunted ends of the lanes
- hill_a/b/c, mountain_a/b: far wooded mounds
  (unit-sized like the KayKit hex tiles; the dressing scales them up)

Run: python art/props/haunted.py [prop ...]"""

import math
import os
import random
import sys

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Vector, noise  # noqa: E402

from lib import common, detail, paint_bake, preview  # noqa: E402
from props.camp import IRON, WOOD, WOOD_DARK, WOOD_LIGHT, block, colour_wood, rope_ring  # noqa: E402
from props.forage import (_decimate_to, _place, _wood_grain, board, dense_block, dense_cylinder, displace,  # noqa: E402
                          finish_prop, iron_colour, rivets, torus)

PUMPKIN = (0.95, 0.5, 0.12)
PUMPKIN_DARK = (0.66, 0.26, 0.06)
PUMPKIN_YELLOW = (0.98, 0.78, 0.25)
STEM = (0.38, 0.42, 0.16)
CARVED = (0.18, 0.07, 0.03)
GLOW = (1.0, 0.62, 0.18)
AMBER = (1.0, 0.6, 0.2)  # sRGB, converted for flat_material
BRASS = (0.78, 0.58, 0.26)
BRASS_DARK = (0.42, 0.28, 0.12)
DEAD_BARK = (0.33, 0.24, 0.24)
DEAD_BARK_LIGHT = (0.5, 0.39, 0.35)
DEAD_BARK_DARK = (0.2, 0.13, 0.16)
DEAD_MOSS = (0.27, 0.31, 0.15)
DIRT = (0.5, 0.38, 0.26)
ROCK = (0.55, 0.53, 0.52)
# The trees' leaves (nature/trees.py), a step deeper: they stand behind.
FAR_TONES = [(0.05, 0.15, 0.13), (0.08, 0.25, 0.15), (0.15, 0.36, 0.17), (0.26, 0.48, 0.19), (0.42, 0.6, 0.23)]
WATER = (0.3, 0.55, 0.75)


# --- Pumpkins -------------------------------------------------------------------

FLESH = (0.98, 0.78, 0.38)


def pumpkin_body(radius, height, colour_main, colour_dark, seed):
    """A dense ribbed pumpkin on z = 0: 8 deep ribs with soft grooves,
    fine vertical striations, speckles and a blemish or two."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=128, v_segments=64, radius=1.0)
    for v in bm.verts:
        angle = math.atan2(v.co.y, v.co.x)
        g = 0.5 + 0.5 * math.cos(angle * 8)
        rib = 1.0 - 0.1 * (1.0 - g ** 0.6)  # rounded lobes, sharper grooves
        rib *= 1.0 + noise.noise(Vector((math.cos(angle) * 2, math.sin(angle) * 2, v.co.z + seed))) * 0.03
        v.co.x *= radius * rib
        v.co.y *= radius * rib
        v.co.z = (v.co.z * 0.5 + 0.5) * height  # sit on z = 0
        pinch = 1.0 - 0.18 * (abs(v.co.z / height - 0.5) * 2) ** 3
        v.co.x *= pinch
        v.co.y *= pinch
    bm.normal_update()
    obj = common.mesh_object("pumpkin", bm)
    common.shade_smooth(obj)

    def colour(pos, normal):
        angle = math.atan2(pos.y, pos.x)
        groove = 0.5 + 0.5 * math.cos(angle * 8)
        streak = noise.noise(Vector((math.cos(angle) * 30, math.sin(angle) * 30, pos.z * 2.0 + seed)))
        c = common.lerp(colour_dark, colour_main, min(1.0, groove * 1.2 + 0.15 + streak * 0.18
                                                      + noise.noise(pos * 5 + Vector((seed, 0, 0))) * 0.12))
        speck = noise.noise(pos * 60.0 + Vector((0, seed, 0)))
        if speck > 0.55:
            c = common.lerp(c, PUMPKIN_YELLOW, 0.5)
        blem = noise.noise(pos * 4.0 + Vector((seed * 3, 1, 2)))
        if blem > 0.55:
            c = common.lerp(c, (0.55, 0.42, 0.2), min(1.0, (blem - 0.55) * 6) * 0.5)  # weathered scar
        t = pos.z / height
        if t > 0.86 or t < 0.08:
            c = common.lerp(c, (0.5, 0.48, 0.2), 0.35 * min(1.0, abs(t - 0.5) * 5 - 1.8))  # greenish poles
        return c
    common.color_by(obj, colour, smooth=True)
    return obj


def pumpkin_stem(height, seed, scale=1.0, bend_deg=35.0):
    """A ridged, slightly curled stem with a cut, paler tip."""
    stem = dense_cylinder(0.07 * scale, 0.24 * scale, location=(0, 0, 0.12 * scale), segments=32, radius2=0.042 * scale)
    displace(stem, lambda p, n: (0.012 * scale * (math.cos(math.atan2(p.y, p.x) * 5) - 0.5)
                                 if abs(n.z) < 0.7 else 0.0) + noise.noise(p * 40.0 / scale) * 0.003 * scale)
    bend = stem.modifiers.new("Bend", "SIMPLE_DEFORM")
    bend.deform_method = "BEND"
    bend.angle = math.radians(bend_deg)
    bend.deform_axis = "Y"
    common.apply_all_modifiers(stem)
    common.shade_smooth(stem, auto_angle=60)

    def colour(p, n):
        if n.z > 0.75 and p.z > 0.2 * scale:
            return (0.78, 0.74, 0.5)
        a = math.atan2(p.y, p.x)
        ridge = 0.5 + 0.5 * math.cos(a * 5)
        c = common.lerp((0.26, 0.28, 0.1), STEM, ridge * 0.8 + noise.noise(Vector((math.cos(a) * 9, math.sin(a) * 9, p.z * 6 + seed))) * 0.2)
        if p.z < 0.04 * scale:
            c = common.lerp(c, (0.3, 0.26, 0.1), 0.5)
        return c
    common.color_by(stem, colour)
    stem.location = (0.02 * scale, 0, height + 0.085 * scale)
    stem.rotation_euler = (0, 0, 0.3 + seed)
    return stem


def _face_shapes():
    """The carved face as 2D outlines in (x / radius, z / height): two
    triangle eyes and a curved grin with two square teeth, jittered a
    little like a hand-cut carving."""
    shapes = []
    for side in (-1, 1):
        cx = side * 0.32
        shapes.append([(cx - 0.19, 0.54), (cx + 0.19, 0.54), (cx + side * 0.02, 0.75)])
    mouth = []
    for k in range(9):  # bottom edge, curved up at the corners
        x = -0.36 + 0.72 * k / 8
        mouth.append((x, 0.26))
    mouth += [(0.5, 0.44), (0.22, 0.44), (0.22, 0.36), (0.1, 0.36), (0.1, 0.44), (-0.1, 0.44), (-0.1, 0.36),
              (-0.22, 0.36), (-0.22, 0.44), (-0.5, 0.44)]
    mouth = [(x, z + 0.08 * (x / 0.5) ** 2) for x, z in mouth]
    shapes.append(mouth)
    out = []
    for i, shape in enumerate(shapes):
        out.append([(x + noise.noise(Vector((x * 7, z * 7, i))) * 0.012, z + noise.noise(Vector((z * 7, x * 7, i + 5))) * 0.012)
                    for x, z in shape])
    return out


def _surface_y(x, z, radius, height):
    """Front (-Y) surface of the pumpkin body at (x, z), lobe crest."""
    t = z / height
    pinch = 1.0 - 0.18 * (abs(t - 0.5) * 2) ** 3
    ring = radius * pinch * math.sqrt(max(0.0, 1.0 - (2 * t - 1) ** 2))
    return -math.sqrt(max(0.0, ring * ring - x * x))


def carve_face(body, radius, height, depth):
    """Boolean-cuts the face `depth` into the -Y side. Returns the glow
    (emissive copies of the pocket floors) and paints the pocket walls
    pale flesh."""
    bm = bmesh.new()
    floors = []
    for shape in _face_shapes():
        front = [bm.verts.new((x * radius, -radius * 1.3, z * height)) for x, z in shape]
        back = [bm.verts.new((x * radius, _surface_y(x * radius, z * height, radius, height) + depth, z * height))
                for x, z in shape]
        n = len(shape)
        bm.faces.new(front)
        bm.faces.new(list(reversed(back)))
        floors.append([v.co.copy() for v in back])
        for k in range(n):
            bm.faces.new((front[k], front[(k + 1) % n], back[(k + 1) % n], back[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    cutter = common.mesh_object("cutter", bm)
    mod = body.modifiers.new("Carve", "BOOLEAN")
    mod.operation = "DIFFERENCE"
    mod.solver = "EXACT"
    mod.object = cutter
    common.apply_all_modifiers(body)
    bpy.data.objects.remove(cutter)
    # Pocket walls and floors: pale, glow-lit flesh.
    shapes = _face_shapes()

    def in_cut(x, z, tol):
        for shape in shapes:
            pts = [(sx * radius, sz * height) for sx, sz in shape]
            inside = False
            near = False
            for k in range(len(pts)):
                (x1, z1), (x2, z2) = pts[k], pts[(k + 1) % len(pts)]
                if (z1 > z) != (z2 > z) and x < x1 + (z - z1) * (x2 - x1) / (z2 - z1):
                    inside = not inside
                ex, ez = x2 - x1, z2 - z1
                t = max(0.0, min(1.0, ((x - x1) * ex + (z - z1) * ez) / max(1e-9, ex * ex + ez * ez)))
                if math.hypot(x - x1 - ex * t, z - z1 - ez * t) < tol:
                    near = True
            if inside or near:
                return True
        return False
    pocket = [p.index for p in body.data.polygons
              if p.center.y < -radius * 0.4 and in_cut(p.center.x, p.center.z, 0.006)]
    common.set_color(body, FLESH, faces=pocket)
    # Glow: the floors, nudged toward the viewer.
    gm = bmesh.new()
    for floor in floors:
        gm.faces.new([gm.verts.new(co - Vector((0, 0.004, 0))) for co in floor])
    bmesh.ops.triangulate(gm, faces=gm.faces[:])
    glow = common.mesh_object("face_glow", gm)
    paint_bake.flat_material(glow, GLOW, emission=3.0, name="jack_glow")
    return glow


def jack_o_lantern():
    common.reset(41)
    r, h = 0.672, 1.15
    body = pumpkin_body(r, h, PUMPKIN, PUMPKIN_DARK, 1)
    glow = carve_face(body, r, h, 0.07)
    parts = [body, pumpkin_stem(h, 2, scale=1.15)]
    detail.bake_prop(parts, "jack_o_lantern", budget=1460, size=512, ray=0.08, extra=[glow], preview_elevation=15,
                     ao_distance=0.2, ao_strength=0.6, edge_strength=0.3)


def pumpkin_small():
    common.reset(42)
    body = pumpkin_body(0.285, 0.48, PUMPKIN_YELLOW, (0.8, 0.5, 0.12), 3)
    detail.bake_prop([body, pumpkin_stem(0.48, 4, scale=0.95, bend_deg=10.0)], "pumpkin_small", budget=1000, size=512, ray=0.02,
                     edge_strength=0.3)


# --- Lantern and bucket ------------------------------------------------------------

def brass_colour(seed):
    """Worn brass: warm yellow on the raised bits, dark in the creases."""
    def colour(p, n):
        t = noise.noise(p * 12.0 + Vector((seed, 0, 0))) * 0.5 + 0.5
        c = common.lerp(BRASS_DARK, BRASS, 0.45 + 0.55 * t)
        return common.lerp(c, (0.95, 0.8, 0.46), max(0.0, n.z) * 0.3)
    return colour


def camp_lantern():
    """A floor lantern: square base, four posts, an iron roof and cap and a
    brass ring to carry it by, with a warm flame inside (separate emissive
    mesh)."""
    common.reset(43)
    parts = []
    parts.append(dense_block((0.5, 0.5, 0.1), location=(0, 0, 0.05), bevel=0.02, density=0.012, colour=iron_colour(1, rust=0.12),
                             dent=0.003, seed=1))
    for sx in (-1, 1):
        for sy in (-1, 1):
            parts.append(board((0.55, 0.05, 0.05), location=(sx * 0.2, sy * 0.2, 0.37), rotation=(0, math.pi / 2, 0),
                               seed=sx + sy * 2 + 4, base=WOOD_DARK, light=WOOD, bevel=0.01, knots=False))
    parts.append(rivets([(sx * 0.2, sy * 0.2, 0.1) for sx in (-1, 1) for sy in (-1, 1)], 0.014))
    roof = dense_block((0.56, 0.56, 0.08), location=(0, 0, 0.68), bevel=0.02, density=0.012, colour=iron_colour(2, rust=0.12),
                       dent=0.003, seed=2)
    parts.append(roof)
    parts.append(rivets([(sx * 0.2, sy * 0.2, 0.72) for sx in (-1, 1) for sy in (-1, 1)], 0.014))
    parts.append(dense_block((0.3, 0.3, 0.1), location=(0, 0, 0.77), bevel=0.02, density=0.012,
                             colour=iron_colour(3, rust=0.2), dent=0.003, seed=3))
    # Vent holes around the cap.
    parts.append(rivets([((sx * 0.152, y, 0.77), (sx, 0, 0)) for sx in (-1, 1) for y in (-0.08, 0.0, 0.08)], 0.012,
                        colour=(0.1, 0.08, 0.08)))
    parts.append(torus(0.12, 0.018, location=(0, 0, 0.88), rotation=(math.pi / 2, 0, 0), segments=40, tube=10,
                       colour=brass_colour(4)))
    # M8: amber glass panes between the posts, lit from within (the old
    # candle sat in an open frame and read as an empty grey box).
    gm = bmesh.new()
    bmesh.ops.create_cube(gm, size=1.0)
    for v in gm.verts:
        v.co = Vector((v.co.x * 0.37, v.co.y * 0.37, 0.375 + v.co.z * 0.5))
    bmesh.ops.delete(gm, geom=[f for f in gm.faces if abs(f.normal.z) > 0.5], context="FACES")
    glass = common.mesh_object("lantern_glass", gm)
    paint_bake.flat_material(glass, common.srgb(AMBER), emission=2.0, name="lantern_glass_glow")
    # A mid bar across each pane.
    for sx, sy, rot in ((0, -1, 0), (0, 1, 0), (-1, 0, math.pi / 2), (1, 0, math.pi / 2)):
        parts.append(dense_block((0.4, 0.025, 0.025), location=(sx * 0.19, sy * 0.19, 0.4), rotation=(0, 0, rot),
                                 bevel=0.006, density=0.012, colour=iron_colour(sx + sy + 9), dent=0.0, seed=9))
    detail.bake_prop(parts, "camp_lantern", budget=1200, size=512, ray=0.02, extra=[glass], preview_elevation=25,
                     ao_distance=0.15, ao_strength=0.6, edge_strength=0.35, edge_radius=0.015)


def water_bucket():
    """Twelve staves (each its own tone), two riveted iron hoops, a
    rippled water surface sunk below the rim and a bail handle."""
    common.reset(44)
    staves = 12
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=96, radius1=0.2, radius2=0.25, depth=0.4)
    side = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) > 0.2]
    bmesh.ops.subdivide_edges(bm, edges=side, cuts=40, use_grid_fill=True)
    bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, 0.2))
    top = [f for f in bm.faces if f.normal.z > 0.9 and f.calc_center_median().z > 0.39]
    res = bmesh.ops.inset_region(bm, faces=top, thickness=0.022, depth=0.0)
    for f in top:
        for v in f.verts:
            v.co.z -= 0.035
    for v in bm.verts:
        a = math.atan2(v.co.y, v.co.x)
        f = (a / math.tau * staves) % 1.0
        if 0.012 < v.co.z < 0.385 and Vector((v.co.x, v.co.y)).length > 0.19 + v.co.z * 0.12:
            k = 1.0 - (0.012 if (f < 0.04 or f > 0.96) else 0.0) / max(0.05, Vector((v.co.x, v.co.y)).length)
            v.co.x *= k
            v.co.y *= k
    bm.normal_update()
    bucket = common.mesh_object("bucket", bm)
    common.shade_smooth(bucket, auto_angle=40)

    def colour(pos, normal):
        if normal.z > 0.9 and pos.z > 0.33 and pos.z < 0.38:
            ripple = math.sin(Vector((pos.x - 0.05, pos.y + 0.03)).length * 160.0)
            c = common.lerp(WATER, (0.55, 0.78, 0.9), max(0.0, ripple) * 0.5)
            return common.lerp(c, (0.18, 0.32, 0.45), max(0.0, noise.noise(pos * 10.0)) * 0.6)
        a = math.atan2(pos.y, pos.x)
        idx = int((a / math.tau * staves) % staves)
        f = (a / math.tau * staves) % 1.0
        if f < 0.05 or f > 0.95:
            return WOOD_DARK
        tone = (idx * 0.37) % 1.0
        g = noise.noise(Vector((math.cos(a) * 40, math.sin(a) * 40, pos.z * 3.0 + idx)))
        c = common.lerp(WOOD, WOOD_LIGHT, max(0.0, min(1.0, 0.25 + tone * 0.5 + g * 0.4)))
        if g < -0.4:
            c = common.lerp(c, WOOD_DARK, 0.5)
        if pos.z > 0.39 or normal.z > 0.9:
            c = common.lerp(c, (0.88, 0.7, 0.46), 0.4)  # end grain on the rim
        if pos.z < 0.05:
            c = common.lerp(c, (0.3, 0.22, 0.14), 0.5 * (1 - pos.z / 0.05))  # damp foot
        return c
    common.color_by(bucket, colour, smooth=True)
    # Water: a dense disc just below the sunk rim, rippling out from a drip.
    wm = bmesh.new()
    rings, segs, wr, wz = 10, 64, 0.226, 0.368
    centre = wm.verts.new((0, 0, wz))
    prev = None
    for i in range(1, rings + 1):
        row = [wm.verts.new((math.cos(k / segs * math.tau) * wr * i / rings, math.sin(k / segs * math.tau) * wr * i / rings,
                             wz)) for k in range(segs)]
        for k in range(segs):
            if prev is None:
                wm.faces.new((centre, row[k], row[(k + 1) % segs]))
            else:
                wm.faces.new((prev[k], row[k], row[(k + 1) % segs], prev[(k + 1) % segs]))
        prev = row
    water = common.mesh_object("water", wm)

    def water_colour(p, n):
        d = Vector((p.x - 0.05, p.y + 0.03)).length
        ripple = math.sin(d * 120.0) * max(0.0, 1.0 - d * 4.0)
        c = common.lerp(WATER, (0.62, 0.84, 0.94), max(0.0, ripple) * 0.6)
        c = common.lerp(c, (0.2, 0.36, 0.5), max(0.0, noise.noise(p * 9.0)) * 0.5)
        if Vector((p.x, p.y)).length > wr * 0.9:
            c = common.lerp(c, (0.22, 0.34, 0.4), 0.5)  # shade under the rim
        return c
    common.color_by(water, water_colour)
    parts = [bucket, water]
    for z, r in ((0.08, 0.212), (0.32, 0.242)):
        hoop = torus(r, 0.014, location=(0, 0, z), segments=64, tube=8, colour=iron_colour(int(z * 100), rust=0.3))
        for v in hoop.data.vertices:
            v.co.z *= 1.9
        parts.append(hoop)
        parts.append(rivets([((math.cos(a) * (r + 0.012), math.sin(a) * (r + 0.012), z), (math.cos(a), math.sin(a), 0))
                             for a in (0.3, 0.3 + math.tau / 3, 0.3 + 2 * math.tau / 3)], 0.008))
    parts.append(torus(0.24, 0.012, location=(0, 0, 0.42), rotation=(math.pi / 2, 0, 0), segments=48, tube=8,
                       colour=iron_colour(9)))
    for sx in (-1, 1):  # ear lugs holding the bail
        parts.append(dense_block((0.03, 0.05, 0.08), location=(sx * 0.245, 0, 0.37), bevel=0.008, density=0.008,
                                 colour=_wood_grain(sx + 3, base=WOOD_DARK, light=WOOD)))
    detail.bake_prop(parts, "water_bucket", budget=900, size=512, ray=0.02, edge_strength=0.35)


# --- Dead trees --------------------------------------------------------------------------

def tube(points, radii, sides, seed, bumps=0.0, steps=1):
    """A closed tube of flat planes through `points`, one ring a point.
    `steps` > 1 smooths the way between them and `bumps` roughens it: the
    dense twin of the same tube, to bake from."""
    rng = random.Random(seed)
    turn = rng.uniform(0, math.tau)
    skew = [rng.uniform(0.86, 1.12) for _ in range(sides)]
    rows = []
    for i in range((len(points) - 1) * steps + 1):
        k, t = min(i // steps, len(points) - 2), (i / steps) - min(i // steps, len(points) - 2)
        rows.append((points[k].lerp(points[k + 1], t), radii[k] + (radii[k + 1] - radii[k]) * t, i / steps))
    bm = bmesh.new()
    rings = []
    across = None
    around = sides * (6 if steps > 1 else 1)
    for i, (at, radius, along) in enumerate(rows):
        k = min(int(along), len(points) - 2)
        way = (points[min(k + 1, len(points) - 1)] - points[max(k - (1 if along == k else 0), 0)]).normalized()
        across = (across - way * across.dot(way)).normalized() if across else way.orthogonal().normalized()
        up = way.cross(across)
        ring = []
        for j in range(around):
            f = j / around * sides
            c0, c1 = int(f), (int(f) + 1) % sides
            # On the straight side between two corners, as in the low one.
            corner = [Vector((math.cos(turn + math.tau * c / sides), math.sin(turn + math.tau * c / sides))) * skew[c]
                      for c in (c0, c1)]
            q = corner[0].lerp(corner[1], f - c0)
            p = at + (across * q.x + up * q.y) * radius
            if bumps:
                n = noise.noise(Vector((q.x * 2.2, q.y * 2.2, along * 0.7 + seed)))
                p -= (across * q.x + up * q.y) * bumps * radius * max(0.0, 0.35 - abs(n) * 3.0)
            ring.append(bm.verts.new(p))
        rings.append(ring)
    for low, high in zip(rings, rings[1:]):
        for j in range(around):
            bm.faces.new((low[j], low[(j + 1) % around], high[(j + 1) % around], high[j]))
    bm.faces.new(rings[-1])
    bm.faces.new(list(reversed(rings[0])))
    obj = common.mesh_object("tube", bm)
    for poly in obj.data.polygons:
        poly.use_smooth = False
    return obj


def dead_tree(name, seed, height, limbs):
    """A bare old tree of broad flat planes: a leaning trunk on clawed
    roots, and limbs that crook outward and end in a hooked claw of blunt
    twigs. Plum-dark in the hollows, worn pale on the edges that face the
    sky, with moss on the foot."""
    common.reset(seed)
    rng = random.Random(seed)
    ways = []  # points, radii, sides
    fork = height * 0.42
    lean = Vector((rng.choice((-0.22, 0.22)), rng.uniform(-0.2, 0.2), 0))
    trunk = [Vector((0, 0, -0.12)), Vector((0, 0, 0.12)) + lean * 0.2, Vector((lean.x * 1.6, lean.y * 1.6, fork * 0.45)),
             Vector((lean.x * 0.3, lean.y * 0.3, fork * 0.8)), Vector((lean.x * 0.9, lean.y * 0.9, fork * 1.12))]
    ways.append((trunk, [0.42, 0.31, 0.22, 0.25, 0.19], 7))
    turn = rng.uniform(0, math.tau)
    for i in range(5):
        a = turn + i / 5 * math.tau + rng.uniform(-0.25, 0.25)
        out = Vector((math.cos(a), math.sin(a), 0))
        far = rng.uniform(0.6, 0.85)
        ways.append(([out * 0.1 + Vector((0, 0, 0.34)), out * 0.36 + Vector((0, 0, 0.13)), out * far + Vector((0, 0, -0.08))],
                     [0.17, 0.13, 0.05], 4))
    for i in range(limbs):
        a = turn + 0.6 + i / limbs * math.tau + rng.uniform(-0.3, 0.3)
        out = Vector((math.cos(a), math.sin(a), 0))
        aside = Vector((-out.y, out.x, 0)) * rng.choice((-1, 1))
        root = trunk[3].lerp(trunk[4], 0.2 + 0.8 * i / limbs)
        rise = (height - fork) * rng.uniform(0.72, 1.0) if i else height - fork * 1.05
        spread = rng.uniform(0.8, 1.1) if i else 0.5
        limb = [root, root + out * spread * 0.62 + Vector((0, 0, rise * 0.2)),
                root + out * spread * 0.86 + aside * 0.12 + Vector((0, 0, rise * 0.55)),
                root + out * spread * 0.7 + aside * 0.32 + Vector((0, 0, rise * 0.8)),
                root + out * spread * 1.05 + aside * 0.42 + Vector((0, 0, rise))]
        ways.append((limb, [0.17, 0.135, 0.1, 0.07, 0.025], 5))
        for k, (at, long) in enumerate(((1, 0.62), (2, 0.55), (3, 0.42))):
            side = (aside * (-1 if k % 2 else 1) + out * rng.uniform(0.3, 0.8)).normalized()
            start = limb[at]
            twig = [start, start + side * long * 0.55 + Vector((0, 0, long * 0.18)),
                    start + side * long * 0.8 + Vector((0, 0, long * 0.62)),
                    start + side * long * 0.62 + Vector((0, 0, long * 0.95))]
            ways.append((twig, [0.075 - k * 0.012, 0.058 - k * 0.01, 0.04, 0.014], 4))
    low = common.join([tube(p, r, n, seed * 40 + i) for i, (p, r, n) in enumerate(ways)], name + "_low")
    high = common.join([tube(p, r, n, seed * 40 + i, bumps=0.5, steps=7) for i, (p, r, n) in enumerate(ways)], "wood")

    def colour(pos, normal):
        n = noise.noise(Vector((pos.x * 2.0, pos.y * 2.0, pos.z * 0.8 + seed)))
        light = 0.42 + normal.z * 0.4 + n * 0.45 + pos.z / height * 0.12
        c = DEAD_BARK_DARK if light < 0.24 else DEAD_BARK if light < 0.62 else DEAD_BARK_LIGHT
        if pos.z < 0.42 and normal.z > 0.05 and noise.noise(pos * 3.0 + Vector((seed, 0, 0))) > -0.12:
            c = DEAD_MOSS
        return c
    common.color_by(high, colour)
    detail.bake_prop_lows([], name, 1400, lows=[low], dense_only=[high], size=512, preview_elevation=20, ray=0.05,
                          edge_strength=0.15, edge_radius=0.02, noise_scale=3.0, stroke_strength=0.1, cavity=0.7,
                          ao_distance=0.5, ao_strength=0.6)


# --- Far hills ---------------------------------------------------------------------------

def backdrop_mound(name, seed, width, height, clumps, rocky):
    """A mound about `width` across and `height` tall (KayKit hex tile
    scale: the dressing scales it by 6-9), wooded all over with round
    crowns: the forest's own leaves, but painted on, not modelled; rocky
    mountains show faceted stone bands between them. Kept cheap: it sits
    behind the forest wall."""
    common.reset(seed)
    rng = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=14, radius=1.0)
    for v in bm.verts:
        if v.co.z < 0:
            v.co.z = 0.0
        n = noise.noise(v.co * 2.0 + Vector((seed, 0, 0)))
        v.co.x *= width * 0.5 * (1 + n * 0.12)
        v.co.y *= width * 0.5 * (1 + n * 0.12)
        v.co.z *= height * (0.85 + n * 0.3 if rocky else 1.0 + n * 0.12)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.001)
    mound = common.mesh_object("mound", bm)
    common.shade_smooth(mound, auto_angle=50 if rocky else None)

    def colour(pos, normal):
        n = noise.noise(pos * 4.0 + Vector((seed, 0, 0)))
        patch = noise.noise(pos * 9.0 + Vector((0, seed, 0)))
        if rocky and normal.z < 0.55:
            band = math.sin(pos.z * 22.0 + n * 2.0) * 0.5 + 0.5
            c = common.lerp(ROCK, DIRT, max(0.0, min(1.0, 0.35 + n * 0.8)))
            return common.lerp(c, (0.68, 0.64, 0.6), band * 0.35 * max(0.0, normal.z + 0.2))
        return FAR_TONES[2] if n + patch * 0.5 > 0.1 else FAR_TONES[1]
    common.color_by(mound, colour, smooth=True)
    parts = [mound]
    crowns = []
    for i in range(clumps):
        a = i * 2.39996 + rng.uniform(-0.3, 0.3)
        r = math.sqrt((i + 0.5) / clumps) * 0.47
        x, y = math.cos(a) * r * width, math.sin(a) * r * width
        # Height of the mound at (x, y): ellipsoid.
        d = min(1.0, (x * x + y * y) / (width * 0.5) ** 2)
        z = height * math.sqrt(max(0.0, 1.0 - d)) * (0.9 if rocky else 1.0)
        size = rng.uniform(0.12, 0.17) * width
        crowns.append((Vector((x, y, z + size * 0.25)), size))
        crown = detail.leaf_clump(crowns[-1][0], size * 0.95, seed * 10 + i, tufts=7, bump=0.05, squash=1.0, under=10.0,
                                  wobble=0.05, noise_offset=(seed, 0, i), subdivisions=2)
        common.set_color(crown, FAR_TONES[1])
        parts.append(crown)
    leaves = detail.shingle_leaves(rng, crowns, 170, (0.085, 0.105), (0.08, 0.1), FAR_TONES, lambda c: Vector((0, 0, 1)),
                                   lambda spot, out: 0.12 + spot.z / height * 0.3 + out.z * 0.55)
    detail.bake_prop_lows(parts, name, 1300, dense_only=[leaves], size=512, preview_elevation=25, ray=0.05,
                          edge_strength=0.0, ao_distance=0.2, ao_strength=0.4, noise_scale=3.0, cavity=0.3)


PROPS = {
    "jack_o_lantern": jack_o_lantern,
    "pumpkin_small": pumpkin_small,
    "camp_lantern": camp_lantern,
    "water_bucket": water_bucket,
    "dead_tree_a": lambda: dead_tree("dead_tree_a", 51, 4.6, 3),
    "dead_tree_b": lambda: dead_tree("dead_tree_b", 52, 3.8, 4),
    "dead_tree_c": lambda: dead_tree("dead_tree_c", 53, 3.0, 2),
    "hill_a": lambda: backdrop_mound("hill_a", 61, 1.76, 0.75, 17, False),
    "hill_b": lambda: backdrop_mound("hill_b", 62, 1.76, 0.9, 18, False),
    "hill_c": lambda: backdrop_mound("hill_c", 63, 1.8, 1.0, 18, False),
    "mountain_a": lambda: backdrop_mound("mountain_a", 64, 1.86, 1.9, 13, True),
    "mountain_b": lambda: backdrop_mound("mountain_b", 65, 1.86, 1.6, 14, True),
}

if __name__ == "__main__":
    for name in (sys.argv[1:] or PROPS.keys()):
        random.seed(hash(name) & 0xFFFF)
        PROPS[name]()
