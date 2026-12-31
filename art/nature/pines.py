"""Stylized pines: a slim trunk carrying stacked, drooping tiers of broad
pointed boughs, laid like shingles as the trees' and bushes' leaves are.

- pine_a/b.glb: the autumn Resin trees, painted from deep red underneath
  to glowing orange and golden tips.
- pine_c/d.glb (feature 031): green border pines after the October
  concept art, a cooler, darker green than the broadleaf trees."""

import math
import os
import random
import sys

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Vector, noise  # noqa: E402

from lib import common, detail, paint_bake, preview  # noqa: E402

BARK = (0.42, 0.27, 0.18)
BARK_LIGHT = (0.58, 0.4, 0.26)
BARK_DARK = (0.24, 0.15, 0.1)
# The boughs, from between the tiers to the sunlit tips.
AUTUMN = [(0.32, 0.09, 0.06), (0.48, 0.14, 0.06), (0.6, 0.2, 0.06), (0.71, 0.29, 0.08), (0.82, 0.41, 0.13)]
GREEN = [(0.04, 0.14, 0.11), (0.06, 0.22, 0.13), (0.1, 0.31, 0.15), (0.16, 0.4, 0.17), (0.28, 0.51, 0.19)]


def slope(z, radius, height, droop, t):
    """(distance from the trunk, height) at `t` of the way from a tier's
    apex to its hem: steep at the top, sagging toward the hem."""
    return radius * t, z + height * (1.0 - t) - droop * t * t


def shell(z, radius, height, droop, tone):
    """The dark cone under a tier's boughs, closed below."""
    sides = 12
    rings = [slope(z, radius * 0.8, height * 0.94, droop, t) for t in (0.0, 0.5, 1.0)]
    bm = bmesh.new()
    apex = bm.verts.new((0, 0, rings[0][1]))
    under = bm.verts.new((0, 0, rings[2][1] + height * 0.22))
    loops = [[bm.verts.new((math.cos(i / sides * math.tau) * r, math.sin(i / sides * math.tau) * r, h))
              for i in range(sides)] for r, h in rings[1:]]
    for i in range(sides):
        j = (i + 1) % sides
        bm.faces.new((apex, loops[0][i], loops[0][j]))
        bm.faces.new((loops[0][i], loops[1][i], loops[1][j], loops[0][j]))
        bm.faces.new((loops[1][j], loops[1][i], under))
    bmesh.ops.triangulate(bm, faces=bm.faces)
    obj = common.mesh_object("shell", bm)
    common.color_by(obj, lambda pos, normal: tone)
    return obj


# Half the outline of a bough from its foot to its tip, (along, across).
BOUGH = [(0.0, 0.22), (0.4, 0.5), (0.74, 0.32)]


def tip_glow(level, tiers):
    """How far tier `level` is lifted out of the dark: 1 at the tree's tip,
    a half below it, 0 further down."""
    return max(0.0, 1.0 - 0.5 * (len(tiers) - 1 - level))


def boughs(rng, tiers, tones, glowing_tip):
    """Broad pointed boughs laid down every tier in rows like shingles, the
    last ones past its hem. One side of each is a shade darker, and each is
    of one of `tones`: lighter to the hem and to the tree's tip. With
    `glowing_tip` the dark feet of the boughs fade out up there."""
    bm = bmesh.new()
    colours = []
    for level, (z, radius, height, droop) in enumerate(tiers):
        up_tree = level / max(len(tiers) - 1, 1)
        rows = 3
        for row in range(rows):
            t = (0.3, 0.6, 0.88)[row]
            r, h = slope(z, radius, height, droop, t)
            long = (0.48, 0.52, 0.6)[row] * (1.0 - 0.3 * up_tree)
            wide = (0.34, 0.42, 0.42)[row] * (1.0 - 0.3 * up_tree)
            count = max(5, round(math.tau * r / (wide * 0.66)))
            turn = rng.random() * math.tau
            lift = (0.0, 0.2, 0.7)[row]  # the hem stands out from the tree
            r1, h1 = slope(z, radius, height, droop, t + 0.05)
            down = Vector((r1 - r, h1 - h)).normalized()
            for k in range(count):
                a = turn + (k + rng.uniform(-0.25, 0.25)) / count * math.tau
                out = Vector((math.cos(a), math.sin(a), 0.0))
                along = (out * (down.x + lift) + Vector((0, 0, down.y - rng.uniform(-0.1, 0.15)))).normalized()
                across = Vector((-out.y, out.x, 0.0))
                up = across.cross(along) if across.cross(along).z > 0 else along.cross(across)
                size = rng.uniform(0.8, 1.2)
                foot = out * r + Vector((0, 0, h)) - along * long * 0.45 + up * 0.03
                reach = long * size
                if glowing_tip and level == len(tiers) - 1 and row == 0:
                    # Closed to a point: from the side an open ring of feet
                    # shows its dark inside.
                    end = foot + along * reach
                    foot = out * 0.02 + Vector((0, 0, foot.z + 0.08))
                    reach = (end - foot).length
                    along = (end - foot).normalized()
                    up = across.cross(along) if across.cross(along).z > 0 else along.cross(across)
                light = 0.2 + 0.27 * row + 0.2 * up_tree + rng.uniform(-0.12, 0.12)
                light += 0.15 * (level == len(tiers) - 1)  # no dark hat
                if glowing_tip:
                    light += 0.45 * tip_glow(level, tiers) ** 2
                tone = max(1, min(len(tones) - 1, int(light * len(tones))))
                rib = [foot + along * reach * x + up * wide * 0.13 * (1.0 - x) for x in (0.0, 0.42)]
                tip = foot + along * reach - Vector((0, 0, 0.07))
                for side in (1.0, -1.0):
                    edge = [foot + along * reach * x + across * wide * size * y * side - up * wide * 0.1 for x, y in BOUGH]
                    shade = 1.07 if side > 0 else 0.86
                    for tri in ((rib[0], edge[0], edge[1]), (rib[0], edge[1], rib[1]), (rib[1], edge[1], edge[2]),
                                (rib[1], edge[2], tip)):
                        # Wound to face outward: the game shades the back as well.
                        if (tri[1] - tri[0]).cross(tri[2] - tri[0]).dot(up) < 0:
                            tri = tri[::-1]
                        bm.faces.new([bm.verts.new(p) for p in tri])
                        for p in tri:
                            x = max(0.0, min(1.0, (p - foot).dot(along) / reach))
                            foot_tone = tones[max(tone - 2, 0)]
                            if glowing_tip:
                                foot_tone = common.lerp(foot_tone, tones[tone], 0.9 * tip_glow(level, tiers))
                            c = common.lerp(foot_tone, tones[tone], min(1.0, x * 1.5))
                            colours.append(tuple(min(1.0, v * shade) for v in c))
    obj = common.mesh_object("boughs", bm)
    for poly in obj.data.polygons:
        poly.use_smooth = False
    common.color_by(obj, lambda pos, normal: (0, 0, 0))
    col = obj.data.color_attributes["Col"]
    for loop in obj.data.loops:
        col.data[loop.index].color = (*common.srgb(colours[loop.vertex_index]), 1.0)
    # Lit as one round shape that looks at the sky, not bough by bough: a
    # tree this steep would else be dark all day.
    obj.data.normals_split_custom_set([
        (poly.normal * 0.35 + Vector((poly.center.x, poly.center.y, 0)).normalized() * 0.5 + Vector((0, 0, 0.8))).normalized()
        for poly in obj.data.polygons for _ in poly.loop_indices])
    near = obj.data.attributes.new("cage_near", "FLOAT", "POINT")
    for value in near.data:
        value.value = 1.0
    return obj


def bark_trunk(height):
    """A dense trunk with vertical bark ridges."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=48, radius1=0.24, radius2=0.1, depth=height)
    side = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) > height * 0.5]
    bmesh.ops.subdivide_edges(bm, edges=side, cuts=30, use_grid_fill=True)
    bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, height / 2 - 0.05))
    for v in bm.verts:
        r = Vector((v.co.x, v.co.y)).length
        if r > 0.02:
            a = math.atan2(v.co.y, v.co.x)
            ridge = min(1.0, abs(noise.noise(Vector((math.cos(a) * 2.5, math.sin(a) * 2.5, v.co.z * 1.4)))) * 5.0)
            s = (r - (1.0 - ridge) * 0.02) / r
            v.co.x *= s
            v.co.y *= s
    obj = common.mesh_object("trunk", bm)
    common.shade_smooth(obj)
    return obj


def paint_bark(obj):
    def colour(pos, normal):
        a = math.atan2(pos.y, pos.x)
        ridge = min(1.0, abs(noise.noise(Vector((math.cos(a) * 2.5, math.sin(a) * 2.5, pos.z * 1.4)))) * 5.0)
        c = common.lerp(BARK, BARK_LIGHT, 0.5 + noise.noise(pos * 6.0) * 0.5)
        return common.lerp(BARK_DARK, c, 0.3 + 0.7 * ridge)
    common.color_by(obj, colour)


def build(name, seed, count, base_radius, total, tones=AUTUMN):
    """A slim trunk under `count` tiers of boughs, each tier a dark cone
    with broad boughs laid over it."""
    common.reset(seed)
    rng = random.Random(seed)
    trunk = bark_trunk(total * 0.5)
    paint_bark(trunk)
    z = total * 0.18
    step = (total - z) / (count + 0.4)
    tiers = []
    for i in range(count):
        radius = base_radius * 0.72 * (1.0 - i / max(count - 1, 1) * 0.62)
        tiers.append((z, radius, step * 1.55, step * 0.45))
        z += step
    # Dark red between the boughs reads as burnt at the narrow tip, where
    # there is more cone than bough; dark green reads as shade.
    glowing_tip = tones is AUTUMN
    cones = common.join([shell(*tier, common.lerp(tones[0], tones[4], tip_glow(level, tiers)) if glowing_tip else tones[0])
                         for level, tier in enumerate(tiers)], "cones")
    laid = boughs(rng, tiers, tones, glowing_tip)
    lows = [cones, laid]
    dense = []
    for obj in lows:
        copy = obj.copy()
        copy.data = obj.data.copy()
        obj.users_collection[0].objects.link(copy)
        dense.append(copy)
    budget = common.triangle_count(lows) + 160
    detail.bake_prop_lows([trunk], name, budget, lows=lows, dense_only=dense, size=1024, ray=0.08, ao_distance=0.5,
                          ao_strength=0.25, edge_strength=0.0, noise_scale=2.5, stroke_strength=0.1, cavity=0.3)
    preview.render([bpy.data.objects[name]], name, elevation=35)


SPECS = {
    "pine_a": (11, 4, 1.35, 3.8, AUTUMN),
    "pine_b": (23, 5, 1.2, 4.4, AUTUMN),
    "pine_c": (31, 4, 1.3, 4.0, GREEN),
    "pine_d": (47, 5, 1.15, 4.8, GREEN),
}

if __name__ == "__main__":
    for name in (sys.argv[1:] or SPECS.keys()):
        build(name, *SPECS[name])
