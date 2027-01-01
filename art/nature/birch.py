"""The Lakeshore's birches: slender white trunks with dark bands and a
narrow crown in tiers that one can see through, light green. They give no
wood, so nothing about them is like the trees that do (trees.py): those have
a thick brown trunk under one round crown. Outputs birch_a.glb (one tall
trunk) and birch_b.glb (two trunks from one foot).

Run: python art/nature/birch.py [birch_a] [birch_b]"""

import math
import os
import random
import sys

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

import bpy  # noqa: E402,F401  (must precede bmesh / mathutils)
import bmesh  # noqa: E402
from mathutils import Vector, noise  # noqa: E402

from lib import common, detail  # noqa: E402
from props.camp import _clamp, _vertex_colours  # noqa: E402

BARK = (0.93, 0.9, 0.84)
BARK_SHADE = (0.74, 0.69, 0.64)
BARK_PEEL = (0.9, 0.74, 0.6)
MARK = (0.17, 0.14, 0.14)
MOSS = (0.36, 0.46, 0.2)
# The leaves, from between the lobes to the crown: a cooler, paler green
# than the broadleaf trees', as far from the Resin trees' orange as it goes.
TONES = [(0.07, 0.22, 0.16), (0.14, 0.37, 0.21), (0.27, 0.52, 0.23), (0.44, 0.68, 0.29), (0.64, 0.8, 0.39)]
LEAVES = 42
TREE_BUDGET = 3600


def curve(points, count):
    """`count` + 1 points along a smooth line through `points`."""
    pts = [Vector(p) for p in points]
    pts = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    spans = len(pts) - 3
    out = []
    for k in range(count + 1):
        f = k / count * spans
        i = min(int(f), spans - 1)
        t = f - i
        a, b, c, d = pts[i:i + 4]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out


def limb(points, radius, tip, sides, rings, seed, flare=0.0, paint=True):
    """A tapering trunk or branch through `points`. Painted, it gets the
    bark: dark dashes around it, a few black scars, a cracked black foot."""
    line = curve(points, rings)
    bm = bmesh.new()
    colours = []
    rows = []
    length = sum((b - a).length for a, b in zip(line, line[1:]))
    side = Vector((1, 0, 0))
    scars = random.Random(seed)
    marks = [(scars.uniform(0.16, 0.95), scars.uniform(0, math.tau), scars.uniform(0.6, 1.2))
             for _ in range(int(length * 4.5))] if paint else []
    for i, p in enumerate(line):
        t = i / rings
        along = (line[min(i + 1, rings)] - line[max(i - 1, 0)]).normalized()
        side = (side - along * side.dot(along)).normalized()
        other = along.cross(side)
        r = radius + (tip - radius) * t ** 0.9
        row = []
        for k in range(sides):
            a = math.tau * k / sides
            foot = math.exp(-t * length / 0.16) * flare
            rr = r * (1.0 + foot * (0.8 + 0.45 * math.cos(a * 4.0 + seed)))
            if paint:
                s = t * length
                q = Vector((math.cos(a) * 1.3, math.sin(a) * 1.3, s * 16.0 + seed))
                dash = noise.noise(q) + noise.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, s * 42.0))) * 0.45
                c = common.lerp(BARK, BARK_SHADE, _clamp(0.25 + noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, s * 2.5 + seed))) * 0.9))
                peel = noise.noise(Vector((math.cos(a) * 1.5, math.sin(a) * 1.5, s * 3.0 + seed * 2)))
                c = common.lerp(c, BARK_PEEL, _clamp((peel - 0.2) * 3.0) * 0.55)
                c = common.lerp(c, MARK, _clamp((dash - 0.42) * 7.0) * 0.8)
                for at, turn, size in marks:
                    # A scar: wide in the middle and drooping at its ends.
                    d = abs((a - turn + math.pi) % math.tau - math.pi) / (0.85 * size)
                    h = (s - at * length + 0.05 * size * d * d) / (0.045 * size)
                    if d < 1.0 and abs(h) < 1.0 - d * d:
                        c = common.lerp(c, MARK, 0.92)
                        rr *= 0.975
                crack = abs(noise.noise(Vector((math.cos(a) * 3.2, math.sin(a) * 3.2, s * 2.2 + seed))))
                low = _clamp((0.42 - s) / 0.35) if flare else 0.0
                c = common.lerp(c, MARK, low * _clamp(1.25 - crack * 4.0) * 0.9)
                if flare and s < 0.28:
                    c = common.lerp(c, MOSS, _clamp(0.28 - s) * 3.0 * _clamp(0.5 + peel))
                colours.append(c)
            row.append(bm.verts.new(p + (side * math.cos(a) + other * math.sin(a)) * rr))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for k in range(sides):
            j = (k + 1) % sides
            bm.faces.new((a[k], a[j], b[j], b[k]))
    bm.faces.new(rows[-1])
    obj = common.mesh_object("limb", bm)
    common.shade_smooth(obj)
    if paint:
        _vertex_colours(obj, colours)
    return obj


def crown(rng, line, count, low, spread, size):
    """[centre, radius] of the lobes on one trunk: a narrow spindle around
    its upper part, from `low` of its height to the tip, loose enough for the
    trunk to show between them."""
    lobes = []
    for k in range(count):
        t = k / (count - 1)
        out = spread * math.sin(math.pi * (0.22 + 0.78 * t)) ** 0.8 if t < 1.0 else 0.0
        a = k * 2.39996 + rng.uniform(-0.3, 0.3)
        at = line[round((len(line) - 1) * (low + (1.0 - low) * t))]
        lobes.append((at + Vector((math.cos(a) * out, math.sin(a) * out, 0.05)), size * (1.0 - 0.32 * t) * rng.uniform(0.92, 1.08)))
    return lobes


def build_birch(name, seed, trunks):
    """`trunks`: [(points, radius, lobes, low, spread, size)]: a trunk from
    the ground up, and its crown()."""
    common.reset(seed)
    rng = random.Random(seed)
    dense, lows, balls = [], [], []

    def grow(points, radius, tip, sides, rings, k, flare=0.0):
        dense.append(limb(points, radius, tip, 44, 190 if flare else 50, seed + k, flare))
        lows.append(limb(points, radius, tip, sides, rings, seed + k, flare, paint=False))
    for k, (points, radius, count, low, spread, size) in enumerate(trunks):
        grow(points, radius, 0.025, 7, 9, k, flare=0.55)
        line = curve(points, 40)
        for i, (middle, r) in enumerate(crown(rng, line, count, low, spread, size)):
            balls.append((middle, r))
            # Each of the lower lobes hangs on a branch.
            if i < count * 0.6:
                near = min(line, key=lambda p: (p - middle + Vector((0, 0, 0.42))).length)
                grow([near, near.lerp(middle, 0.6) + Vector((0, 0, 0.06)), middle], 0.036, 0.016, 4, 3, 20 + k * 20 + i)
    clumps = [detail.leaf_clump(c, r * 0.8, seed * 31 + i, tufts=11, bump=0.08, squash=0.8, under=10.0, wobble=0.06,
                                noise_offset=(i * 3.1, seed, i), subdivisions=3, name="clump%d" % i)
              for i, (c, r) in enumerate(balls)]
    detail.cull_hidden(clumps, clumps, margin=0.04)
    shell = common.join(clumps, "canopy")
    common.shade_smooth(shell)
    zs = [v.co.z for v in shell.data.vertices]
    lo, hi = min(zs), max(zs)
    detail.colour_foliage(shell, TONES[0], TONES[1], TONES[1], seed, lo=lo, hi=hi, fleck=0.0)
    lines = [curve(trunk[0], 40) for trunk in trunks]

    def middle_of(c):
        # The trunk at the height of a lobe, or under the topmost ones.
        return min((p for line in lines for p in line), key=lambda p: (p - c).length) - Vector((0, 0, 0.1))
    leaves = detail.shingle_leaves(
        rng, balls, LEAVES, (0.3, 0.38), (0.25, 0.31), TONES, lambda c: (c - middle_of(c)).normalized() + Vector((0, 0, 0.25)),
        lambda spot, out: 0.3 + (spot.z - lo) / (hi - lo) * 0.22 + out.z * 0.48)
    leaves_high = leaves.copy()
    leaves_high.data = leaves.data.copy()
    leaves.users_collection[0].objects.link(leaves_high)
    detail.bake_prop_lows([shell], name, TREE_BUDGET, lows=[leaves] + lows, dense_only=[leaves_high] + dense, size=1024,
                          ray=0.06, ao_distance=0.35, ao_strength=0.35, edge_strength=0.0, noise_scale=2.5,
                          stroke_strength=0.08, cavity=0.25, preview_elevation=30)


BIRCHES = {
    "birch_a": (411, [([(0, 0, -0.1), (0.1, 0.03, 1.2), (-0.04, 0.0, 2.6), (0.1, 0.0, 4.0)], 0.125, 11, 0.47, 0.45, 0.42)]),
    "birch_b": (422, [([(0.08, 0, -0.1), (0.3, 0.02, 0.9), (0.42, 0.05, 2.0), (0.72, 0.05, 3.3)], 0.11, 7, 0.58, 0.4, 0.39),
                      ([(-0.08, 0.02, -0.1), (-0.26, -0.03, 0.8), (-0.6, -0.08, 1.7), (-0.72, -0.05, 2.8)], 0.095, 5, 0.66, 0.32,
                       0.38)]),
}

if __name__ == "__main__":
    for birch in (sys.argv[1:] or BIRCHES.keys()):
        build_birch(birch, *BIRCHES[birch])
