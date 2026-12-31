"""Berry bush: a round mound of leafy lobes studded with big, glossy
cartoon berries (red with a white catch-light). Outputs berry_bush.glb
(full) and berry_bush_picked.glb (depleted, no berries). The bushes that
cannot be gathered are grown in the game (bush_field.gd)."""

import math
import os
import random
import sys

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Vector, noise  # noqa: E402

from lib import common, detail, paint_bake, preview  # noqa: E402

# From between the lobes to their crowns: fresher and lighter than the
# dressing's bushes (bush_field.gd), so that this is the one to walk to.
TONES = [(0.06, 0.2, 0.12), (0.12, 0.33, 0.14), (0.21, 0.47, 0.16), (0.36, 0.61, 0.19), (0.56, 0.74, 0.25)]
BERRY = (0.9, 0.08, 0.22)
BERRY_DARK = (0.5, 0.02, 0.12)
SHINE = (1.0, 0.9, 0.9)


def lobes(radius):
    """[centre, radius] of the bush's round lobes: a crown, four round it
    and seven at the ground."""
    out = [(Vector((0.02, 0.03, radius * 0.7)), radius * 0.4)]
    for ring, count, away, height, r in ((0, 4, 0.42, 0.5, 0.39), (1, 7, 0.64, 0.23, 0.33)):
        for i in range(count):
            a = i / count * math.tau + 0.4 + ring * 0.3
            out.append((Vector((math.cos(a) * away, math.sin(a) * away, height + 0.07 * (i % 2))) * radius, r * radius))
    return out


def leafy_mound(rng, radius, seed, budget, per_lobe=34):
    """Returns (low, high, leaves): the lobes as one dark shell decimated
    to `budget`, its dense copy, and the round leaves laid over them like
    shingles, painted in clear steps, which go into the low mesh as they
    are. The same build as the dressing's bushes (bush_field.gd)."""
    balls = lobes(radius)
    parts = [detail.leaf_clump(c, r * 0.84, seed * 17 + i, tufts=14, bump=0.08, squash=1.0, under=10.0, wobble=0.05,
                               noise_offset=(i, seed, 0), name="lobe%d" % i) for i, (c, r) in enumerate(balls)]
    for part in parts:
        for v in part.data.vertices:
            v.co.z = max(v.co.z, 0.0)
    detail.cull_hidden(parts, parts, margin=0.03)
    high = common.join(parts, "leaves_high")
    common.shade_smooth(high)
    zs = [v.co.z for v in high.data.vertices]
    detail.colour_foliage(high, TONES[0], TONES[1], TONES[2], seed, lo=min(zs), hi=max(zs), fleck=0.0)
    leaves = shingles(rng, balls, radius, per_lobe)
    low = high.copy()
    low.data = high.data.copy()
    low.name = "leaves"
    high.users_collection[0].objects.link(low)
    detail.decimate_tris(low, budget)
    return low, high, leaves


def shingles(rng, balls, radius, per_lobe):
    bm = bmesh.new()
    colours = []
    for middle, r in balls:
        outward = Vector((middle.x, middle.y, 0.1 + middle.z * 0.4)).normalized() if middle.z < radius * 0.68 else Vector((0, 0, 1))
        for k in range(per_lobe):
            z = 1.0 - 2.0 * (k + 0.3) / per_lobe
            ring = math.sqrt(1.0 - z * z)
            out = Vector((math.cos(k * 2.39996) * ring, math.sin(k * 2.39996) * ring, z))
            spot = middle + out * r
            if out.dot(outward) < -0.05 or spot.z < radius * 0.05:
                continue
            if any((spot - c).length < other * 0.86 for c, other in balls if c is not middle):
                continue
            down = Vector((rng.gauss(0, 0.35), rng.gauss(0, 0.35), -1.0)) + outward * 0.3
            along = ((down - out * down.dot(out)).normalized() + out * 0.26).normalized()
            across = along.cross(out).normalized()
            up = along.cross(across)
            if up.dot(out) < 0:
                up = -up
            length, width = radius * rng.uniform(0.27, 0.33), radius * rng.uniform(0.25, 0.3)
            light = 0.2 + spot.z / radius * 0.36 + z * 0.42 + rng.uniform(-0.06, 0.06)
            tone = max(0, min(len(TONES) - 1, int(light * len(TONES))))
            foot, tip = TONES[max(tone - 2, 0)], TONES[tone]
            base = spot - along * length * 0.42
            outline = [(0.0, 0.0), (0.4, 0.5), (0.85, 0.34), (1.0, 0.0), (0.85, -0.34), (0.4, -0.5)]
            vs = [bm.verts.new(base + along * length * a + across * width * b - (up * width * 0.12 if b else Vector()))
                  for a, b in outline]
            for tri in ((0, 1, 5), (1, 2, 4), (1, 4, 5), (2, 3, 4)):
                bm.faces.new([vs[i] for i in tri])
            for a, b in outline:
                c = common.lerp(foot, tip, a) if tone else TONES[0]
                shade = 1.07 if b > 0 else 0.88 if b < 0 else 1.0
                colours.append(tuple(min(1.0, x * shade) for x in c))
    obj = common.mesh_object("shingles", bm)
    for poly in obj.data.polygons:
        poly.use_smooth = False
    common.color_by(obj, lambda pos, normal: (0, 0, 0))
    col = obj.data.color_attributes["Col"]
    per_vertex = [common.srgb(c) for c in colours]
    for loop in obj.data.loops:
        col.data[loop.index].color = (*per_vertex[loop.vertex_index], 1.0)
    near = obj.data.attributes.new("cage_near", "FLOAT", "POINT")
    for a in near.data:
        a.value = 1.0
    return obj


def bake_bush(low_parts, high_parts, name, size=512, **params):
    """Joins the low and dense parts, paints the dense look onto the low
    mesh and exports it (only the leaves are decimated; berries and
    blossoms are the same in both)."""
    low = common.join(low_parts, name)
    high = common.join(high_parts, name + "_high")
    p = dict(ao_distance=0.3, ao_strength=0.4, edge_strength=0.0, noise_scale=4.0, cavity=0.5,
             max_ray_distance=0.1, cage_extrusion=0.05)
    p.update(params)
    paint_bake.paint_direct(low, high, size=size, **p)
    common.export_glb(os.path.join(common.OUT_DIR, name + ".glb"), [low])
    print(name, "tris:", common.triangle_count([low]))
    preview.render([low], name)


def _dup(obj):
    c = obj.copy()
    c.data = obj.data.copy()
    obj.users_collection[0].objects.link(c)
    return c


def berries(rng, count, leaves):
    """Clusters of three berries sitting on the leaf surface (ray cast
    from outside toward the bush centre)."""
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromObject(leaves, bpy.context.evaluated_depsgraph_get())
    zs = [v.co.z for v in leaves.data.vertices]
    center = Vector((0, 0, (min(zs) + max(zs)) * 0.5))
    parts = []
    hits = []
    for i in range(count * 4):
        if len(hits) == count:
            break
        # All round it, low and high by turns, so that some show from anywhere.
        a = i * 2.39996 + rng.uniform(-0.2, 0.2)
        el = (0.12, 0.9, 0.5)[i % 3] + rng.uniform(-0.08, 0.08)
        direction = Vector((math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el)))
        hit, normal, _, _ = tree.ray_cast(center + direction * 4.0, -direction)
        if hit is None or any((hit - other).length < 0.36 for other in hits):
            continue
        hits.append(hit)
        side = normal.cross(Vector((0, 0, 1)))
        if side.length < 0.01:
            side = Vector((1, 0, 0))
        side.normalize()
        up = normal.cross(side)
        for k in range(3):
            offset = side * math.cos(k * 2.09) * 0.095 + up * math.sin(k * 2.09) * 0.095
            bm = bmesh.new()
            bmesh.ops.create_uvsphere(bm, u_segments=7, v_segments=5, radius=0.092)
            bmesh.ops.translate(bm, verts=bm.verts, vec=hit + normal * 0.17 + offset)
            parts.append(common.mesh_object("berry%d_%d" % (i, k), bm))
    return parts


def colour_berry(obj, center):
    def colour(pos, normal):
        light = Vector((-0.4, -0.5, 0.75)).normalized()
        d = normal.dot(light)
        if d > 0.9:
            return SHINE
        return common.lerp(BERRY_DARK, BERRY, max(0.0, min(1.0, 0.55 + normal.z * 0.5)))
    common.color_by(obj, colour, smooth=False)


def build(picked):
    seed = 5
    common.reset(seed)
    rng = random.Random(seed)
    radius = 0.95
    low, high, leaves = leafy_mound(rng, radius, seed, 300)
    lows, highs = [low, leaves], [high, _dup(leaves)]
    if not picked:
        for b in berries(rng, 9, high):
            common.shade_smooth(b)
            colour_berry(b, None)
            lows.append(b)
            highs.append(_dup(b))
    name = "berry_bush_picked" if picked else "berry_bush"
    bake_bush(lows, highs, name)


if __name__ == "__main__":
    only = sys.argv[1:]
    if not only or "berry_bush" in only:
        build(False)
    if not only or "berry_bush_picked" in only:
        build(True)
