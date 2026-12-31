"""The small things of a lived-in camp yard, all below a hero's knee: worn
flagstones, pebbles, boards, rope, split wood, and what the kids were just
busy with (a soapbox cart with one wheel off, a picnic blanket with a
picture book, the washing, supper, tomorrow's stew).

They are built like the heroes' gear (characters/planar.py): low forms in
broad flat planes with rounded edges, each painted on a dense twin of the
same surface. All share one texture, so that the game (yard_field.gd)
draws them with one material: yard.glb holds a mesh per kind, its origin
on the ground in its middle. Front is -Y, the side the camera sees.

Run: python art/props/yard.py            (about two minutes)
     PIECES=cart,boots DRAFT=1 python art/props/yard.py   previews, no bake"""

import math
import os
import random
import sys

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Euler, Matrix, Vector, noise  # noqa: E402

from lib import common, preview  # noqa: E402
from characters.planar import Kit, finish, planar, roll, slab  # noqa: E402

X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
STONE = [(0.54, 0.50, 0.49), (0.72, 0.67, 0.61), (0.88, 0.82, 0.71)]
SOIL, SOIL_LIGHT = (0.30, 0.19, 0.12), (0.42, 0.27, 0.16)
MOSS = (0.38, 0.47, 0.17)
WOOD = [(0.34, 0.20, 0.13), (0.55, 0.35, 0.21), (0.72, 0.50, 0.30)]
FRESH = [(0.68, 0.44, 0.24), (0.86, 0.63, 0.36), (0.96, 0.79, 0.51)]
BARK = [(0.21, 0.13, 0.09), (0.36, 0.23, 0.15), (0.50, 0.34, 0.21)]
IRON = [(0.20, 0.21, 0.26), (0.36, 0.38, 0.44), (0.60, 0.62, 0.66)]
ROPE = [(0.44, 0.30, 0.17), (0.72, 0.55, 0.31), (0.90, 0.75, 0.48)]
CREAM = [(0.68, 0.56, 0.42), (0.90, 0.81, 0.64), (0.99, 0.94, 0.81)]
RED = [(0.46, 0.09, 0.09), (0.74, 0.17, 0.13), (0.90, 0.33, 0.22)]
TEAL = [(0.08, 0.24, 0.30), (0.13, 0.42, 0.47), (0.30, 0.62, 0.62)]
GOLD = [(0.62, 0.36, 0.09), (0.90, 0.62, 0.17), (1.00, 0.82, 0.36)]
WEATHERED = [(0.36, 0.28, 0.24), (0.60, 0.49, 0.39), (0.80, 0.69, 0.54)]
LEATHER = [(0.30, 0.10, 0.08), (0.58, 0.20, 0.13), (0.80, 0.38, 0.23)]
ORANGE = [(0.70, 0.27, 0.05), (0.93, 0.46, 0.10), (1.00, 0.66, 0.26)]
GREEN = [(0.16, 0.33, 0.11), (0.31, 0.53, 0.16), (0.52, 0.70, 0.26)]


# ------------------------------------------------------------------- paint


def tone(tones, t):
    """Dark, middle and light, for t from 0 to 1."""
    t = max(0.0, min(1.0, t))
    return common.lerp(tones[0], tones[1], t * 2) if t < 0.5 else common.lerp(tones[1], tones[2], t * 2 - 1)


def step(value, count=4, soft=0.25):
    """Rounds 0..1 to clear steps with a short blend: brush planes, not a
    gradient."""
    scaled = max(0.0, min(0.9999, value)) * count
    whole, part = math.floor(scaled), scaled % 1.0
    return (whole + max(0.0, min(1.0, (part - 1 + soft) / soft))) / count


def grain(tones, along=X, seed=0, mean=0.5, lines=17.0):
    """Wood in broad brush strokes along `along`."""
    along = Vector(along).normalized()

    def colour(p, n):
        q = p - along * p.dot(along)
        s = noise.noise(q * lines + along * p.dot(along) * 1.6 + Vector((seed * 3.7, 0, 0)))
        lit = 0.22 * n.z
        crack = noise.noise(q * lines * 2.3 + along * p.dot(along) * 2.0 + Vector((0, seed * 2.1, 5)))
        c = tone(tones, step(mean + lit + s * 0.55))
        return common.lerp(c, tones[0], 0.7) if crack > 0.5 else c
    return colour


def dabs(tones, seed=0, scale=6.0, mean=0.5, lift=0.25, contrast=0.6):
    """Broad dabs of three tones, lighter on top."""
    def colour(p, n):
        s = noise.noise(p * scale + Vector((seed * 1.9, seed, 0)))
        return tone(tones, step(mean + lift * n.z + s * contrast))
    return colour


def rings(tones, centre, radius):
    """Sawn end grain."""
    centre = Vector(centre)

    def colour(p, n):
        d = (p - centre).length / radius
        if d > 0.88:
            return BARK[1]
        return tone(tones, step(0.75 - d * 0.35 + 0.18 * math.sin(d * 21 + noise.noise(p * 9) * 2.5), 5))
    return colour


# ------------------------------------------------------------------- forms


def outline(rng, sides, long, radius, jitter=0.12):
    """A stone's uneven outline, `long` times as long as wide."""
    points = []
    for i in range(sides):
        a = math.tau * (i + rng.uniform(-0.2, 0.2)) / sides
        r = radius * rng.uniform(1 - jitter, 1 + jitter * 0.5)
        points.append(Vector((math.cos(a) * r * long, math.sin(a) * r, 0)))
    return points


def plate(points, low, high, shrink=0.93, bevel=0.01, tilt=(0, 0)):
    """An upright prism on an outline, narrower on top."""
    bm = bmesh.new()
    middle = sum(points, Vector()) / len(points)
    foot = [bm.verts.new((p.x, p.y, low)) for p in points]
    top = []
    for p in points:
        q = middle + (p - middle) * shrink
        top.append(bm.verts.new((q.x, q.y, high + q.x * tilt[0] + q.y * tilt[1])))
    n = len(points)
    for k in range(n):
        bm.faces.new((foot[k], foot[(k + 1) % n], top[(k + 1) % n], top[k]))
    bm.faces.new(top)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(f.normal.z for f in bm.faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    return finish(common.mesh_object("plate", bm), bevel, angle=25)


def turned(profile, sides=12, centre=(0, 0, 0), rot=None, bevel=0.0, squash=1.0):
    """Turned on a lathe: [(radius, height), ...], up the outside and down
    the inside; a radius of 0 closes it."""
    bm = bmesh.new()
    loops = []
    for r, z in profile:
        loops.append([bm.verts.new((0, 0, z))] if r < 1e-5 else
                     [bm.verts.new((math.cos(a) * r, math.sin(a) * r * squash, z)) for a in ((k + 0.5) / sides * math.tau for k in range(sides))])
    for a, b in zip(loops, loops[1:]):
        for k in range(sides):
            j = (k + 1) % sides
            corners = [a[k % len(a)], a[j % len(a)], b[j % len(b)], b[k % len(b)]]
            bm.faces.new(list(dict.fromkeys(corners)))
    obj = finish(common.mesh_object("turned", bm), bevel, angle=35)
    obj.data.transform(Matrix.Translation(Vector(centre)) @ (rot or Matrix.Identity(4)))
    return obj


def spread(wide, tall=1.0):
    """Wider without growing over the knee."""
    return Matrix.Diagonal((wide, wide, tall, 1.0))


def turn(x=0.0, y=0.0, z=0.0):
    return Euler((math.radians(x), math.radians(y), math.radians(z))).to_matrix().to_4x4()


def at(x=0.0, y=0.0, z=0.0, rot=None):
    return Matrix.Translation((x, y, z)) @ (rot or Matrix.Identity(4))


def ball(centre, size, sides=8):
    """A pebble or an apple: a squat ball of flat planes."""
    x, y, z = size if hasattr(size, "__len__") else (size, size, size)
    c = Vector(centre)
    return planar([(c + Vector((0, 0, z * h)), x * r, y * r, 2.2) for h, r in ((-0.95, 0.45), (-0.6, 0.85), (0.0, 1.0), (0.55, 0.82), (0.92, 0.4))],
                  sides=sides, bevel=0.0)


# ------------------------------------------------------------------ pieces


def flagstone(kit, seed, long, radius):
    """A worn slab in its bed of soil."""
    rng = random.Random(seed)
    points = outline(rng, 7, long, radius)
    bed = [p * rng.uniform(1.05, 1.13) for p in points]
    kit.add(plate(bed, -0.02, 0.012, 0.95, bevel=0.0), dabs([SOIL, SOIL, SOIL_LIGHT], seed, 9, 0.4), detail=0.03, edges=0)
    crack = [Vector((rng.uniform(-0.9, -0.4) * radius, radius, 0)), Vector((rng.uniform(-0.2, 0.2) * radius, 0, 0)), Vector((radius * 0.7, -radius, 0))]

    def colour(p, n):
        s = noise.noise(Vector((p.x * 5.0, p.y * 7.0, seed))) * 0.7 + noise.noise(Vector((p.x * 13, p.y * 13, seed + 4))) * 0.25
        c = tone(STONE, step(0.42 + 0.22 * n.z + s, 5))
        flat = Vector((p.x, p.y, 0))
        for a, b in zip(crack, crack[1:]):
            d = b - a
            t = max(0.0, min(1.0, (flat - a).dot(d) / d.length_squared))
            miss = (flat - a - d * t).length + noise.noise(p * 24) * 0.008
            if seed % 2 and miss < 0.009:
                c = common.lerp(c, STONE[0], 0.8)
        edge = flat.length / radius
        if edge > 0.7 and noise.noise(Vector((p.x * 6, p.y * 6, seed + 9))) > 0.28:
            c = common.lerp(c, MOSS, 0.65)
        return common.lerp(SOIL, c, 0.45) if n.z < 0.3 else c
    kit.add(plate(points, 0.0, 0.055, 0.9, bevel=0.016, tilt=(rng.uniform(-0.03, 0.03), rng.uniform(-0.03, 0.03))), colour, detail=0.012, edges=0.8)


def pebbles(kit):
    for seed, (x, y, r) in enumerate([(0.0, 0.02, 0.085), (0.13, -0.05, 0.055), (-0.09, -0.09, 0.04)]):
        stone = ball((x, y, r * 0.42), (r * 1.2, r * 0.95, r * 0.62), sides=7)
        stone.data.transform(at(x, y) @ turn(z=seed * 70) @ at(-x, -y))
        kit.add(stone, dabs(STONE, seed + 3, 14, 0.45 + 0.1 * seed, 0.3), detail=0.015, edges=0.6)


def board(kit):
    plank = slab((1.25, 0.25, 0.05), (0, 0, 0.025), bevel=0.014)
    for v in plank.data.vertices:  # one end is sawn at a slant
        if v.co.x > 0.4:
            v.co.x += v.co.y * 0.45
    kit.add(plank, grain(WEATHERED, seed=2, mean=0.55, lines=13), detail=0.012, edges=1.0)
    for x in (-0.54, 0.45):
        for y in (-0.065, 0.065):
            kit.add(ball((x, y, 0.052), (0.017, 0.017, 0.007), 6), IRON[0], edges=0)


def rope(kit):
    """A coil of three turns with its end trailing off."""
    path = []
    for i in range(46):
        a = math.tau * i / 16
        lift = 0.032 + 0.036 * (i / 16) - 0.003 * math.sin(a * 2)
        r = 0.215 - 0.03 * (i / 16) + 0.01 * math.sin(a * 3 + i * 0.05)
        path.append(Vector((math.cos(a) * r, math.sin(a) * r, lift)))
    tail = [path[0] + Vector((0.01, -0.07, -0.004)), path[0] + Vector((0.06, -0.15, -0.006)), path[0] + Vector((0.15, -0.19, -0.006))]
    path = tail[::-1] + path

    def colour(p, n):
        a = math.atan2(p.y, p.x)
        twist = math.sin(a * 36 + (Vector((p.x, p.y)).length * 90) + p.z * 130)
        return tone(ROPE, step(0.5 + 0.25 * n.z + twist * 0.32))
    kit.add(roll(path, [0.033] * len(path), Z, sides=6, flat=1.0), colour, detail=0.01, edges=0)


def split_log(length, radius, seed, matrix):
    """A quarter of a log, bark outside, turned by `matrix` and laid down at
    its height; returns (mesh, colour)."""
    bm = bmesh.new()
    arc = [(0.0, 0.0)] + [(math.cos(a) * radius, math.sin(a) * radius) for a in (math.radians(d) for d in (0, 32, 64, 96))]
    ends = [[bm.verts.new((s * length / 2, y, z)) for y, z in arc] for s in (-1, 1)]
    n = len(arc)
    for k in range(n):
        bm.faces.new((ends[0][k], ends[0][(k + 1) % n], ends[1][(k + 1) % n], ends[1][k]))
    bm.faces.new(ends[0])
    bm.faces.new(ends[1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = finish(common.mesh_object("split", bm), 0.008, angle=40)
    lowest = min((matrix @ v.co).z for v in obj.data.vertices)
    matrix = at(0, 0, matrix.translation.z - lowest) @ matrix
    pale, rough = grain(FRESH, seed=seed, mean=0.5, lines=22), grain(BARK, seed=seed, mean=0.55, lines=26)
    inverse = matrix.inverted()

    def colour(p, n):
        q = inverse @ p
        m = (inverse.to_3x3() @ n).normalized()
        out = Vector((0, q.y, q.z))
        if abs(m.x) < 0.6 and out.length > radius * 0.86 and m.dot(out.normalized()) > 0.5:
            return rough(q, Vector((0, 0, n.z)))
        return pale(q, Vector((0, 0, n.z)))
    obj.data.transform(matrix)
    return obj, colour


def chips(kit, spots, seed):
    rng = random.Random(seed)
    for x, y in spots:
        chip = slab((rng.uniform(0.07, 0.11), rng.uniform(0.04, 0.055), 0.016), (0, 0, 0.012), taper=(0.7, 0.8), bevel=0.0)
        chip.data.transform(at(x, y, 0, turn(rng.uniform(-9, 9), rng.uniform(-9, 9), rng.uniform(0, 360))))
        kit.add(chip, FRESH[2] if rng.random() < 0.5 else FRESH[1], detail=0.05, edges=0)


def kindling(kit):
    """Split wood dropped in a heap by the woodpile."""
    lay = [(-0.02, 0.12, 0.0, 8, 0), (0.05, -0.08, 0.0, -12, 180), (-0.06, -0.28, 0.0, 14, 120), (0.0, 0.02, 0.1, 48, 200), (0.44, -0.14, 0.0, 74, 150)]
    for i, (x, y, z, yaw, tip) in enumerate(lay):
        kit.add(*split_log(0.6 - 0.04 * (i % 3), 0.115, i, at(x, y, z + 0.006, turn(z=yaw)) @ turn(x=tip)), detail=0.014, edges=0.8)
    chips(kit, [(-0.42, -0.2), (0.2, -0.42), (-0.18, -0.46)], 4)


def chopping_block(kit):
    """A low round with the hatchet left in it, and the last log split."""
    r = 0.27
    trunk = turned([(r * 1.1, 0.0), (r * 1.02, 0.04), (r, 0.1), (r * 0.94, 0.113)] + [(r * k, 0.113) for k in (0.7, 0.45, 0.2, 0.0)], 12)
    rough, sawn = grain(BARK, Z, 5, 0.5, 24), rings(FRESH, (0, 0, 0.113), r)
    kit.add(trunk, lambda p, n: sawn(p, n) if n.z > 0.7 else rough(p, n), detail=0.012, edges=0.8)
    # The hatchet: its head bites in, the handle comes out to the front left.
    pose = at(0.05, 0.0, 0.13, turn(z=208)) @ turn(y=-7)
    handle = planar([(Vector((x, 0, z)), 0.021, 0.025, 2.6) for x, z in ((-0.05, 0.03), (0.1, 0.036), (0.3, 0.022), (0.47, 0.026), (0.53, 0.012))],
                    Y, Z, sides=8, bevel=0.0)
    wood = grain(WOOD, X, 8, 0.75)
    inverse = pose.inverted()
    handle.data.transform(pose)
    kit.add(handle, lambda p, n: tone(RED, 0.5 + 0.4 * n.z) if (inverse @ p).x > 0.36 else wood(inverse @ p, n), detail=0.012, edges=0.8)
    head = slab((0.12, 0.06, 0.078), (0.0, 0, 0.028), bevel=0.008)
    blade = plate([Vector((-0.055, 0, 0)), Vector((0.055, 0, 0)), Vector((0.095, 0.13, 0)), Vector((-0.095, 0.13, 0))], -0.02, 0.02, 1.0, bevel=0.0)
    for v in blade.data.vertices:  # thin at the edge
        v.co.z *= 1.0 - v.co.y * 7.0
    blade.data.transform(turn(x=-62) @ at(0, 0.015, 0))
    for part in (head, blade):
        part.data.transform(at(0, 0, 0.028))
        part.data.transform(pose)
    kit.add(head, dabs(IRON, 1, 12, 0.35, 0.3), detail=0.015, edges=1.0)
    kit.add(blade, dabs(IRON, 2, 12, 0.7, 0.3), detail=0.015, edges=1.0)
    kit.add(*split_log(0.36, 0.13, 11, at(-0.46, -0.1, 0.006, turn(z=62))), detail=0.014, edges=0.8)
    kit.add(*split_log(0.36, 0.13, 12, at(0.44, -0.2, 0.006, turn(z=-28)) @ turn(x=165)), detail=0.014, edges=0.8)
    chips(kit, [(-0.2, -0.4), (0.06, -0.44), (0.2, -0.36), (-0.06, -0.35), (0.38, 0.14)], 9)


BLANKET = (1.6, 1.05)
STRIPES = [RED, RED, CREAM, TEAL, TEAL, CREAM, GOLD, CREAM, TEAL, TEAL, CREAM, RED, RED]


def blanket(kit):
    """A striped blanket, a corner turned over: a picture book lies open on
    it, with an apple and Nela's best pebbles, sorted by size."""
    wide, deep = BLANKET
    bm = bmesh.new()
    cols, rows = 14, 9
    grid = []
    for j in range(rows + 1):
        line = []
        for i in range(cols + 1):
            u, v = i / cols, j / rows
            x, y = (u - 0.5) * wide, (v - 0.5) * deep
            z = 0.014 + 0.013 * noise.noise(Vector((x * 4.2, y * 4.2, 3))) + 0.011 * math.sin(x * 11 + y * 3) * abs(v - 0.5) * 2
            y += 0.022 * math.sin(x * 5 + 1)
            line.append(bm.verts.new((x, y, max(z, 0.006))))
        grid.append(line)
    for j in range(rows):
        for i in range(cols):
            bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
    cloth = common.mesh_object("cloth", bm)
    mod = cloth.modifiers.new("Solidify", "SOLIDIFY")
    mod.thickness, mod.offset = 0.012, 0.0
    common.apply_all_modifiers(cloth)
    finish(cloth)

    def weave(p, n):
        i = max(0, min(len(STRIPES) - 1, int((p.x / wide + 0.5) * len(STRIPES))))
        fold = noise.noise(Vector((p.x * 4.2, p.y * 4.2, 3))) * 0.9
        c = tone(STRIPES[i], step(0.5 + fold + 0.1 * n.z + 0.12 * noise.noise(Vector((p.x * 9, p.y * 44, 1))), 5))
        if STRIPES[i] is TEAL and STRIPES[i - 1] is TEAL and abs((p.y / deep * 9) % 1.0 - 0.5) < 0.2 and abs(((p.x / wide + 0.5) * len(STRIPES)) - i) < 0.35:
            return CREAM[1]  # a row of little diamonds
        return c
    kit.add(cloth, weave, detail=0.012, edges=0)
    for s in (-1, 1):
        for k in range(11):
            y = (-0.46 + k * 0.092) * deep
            x = s * wide / 2
            y += 0.022 * math.sin(x * 5 + 1)
            tassel = plate([Vector((x, y - 0.02, 0)), Vector((x, y + 0.02, 0)), Vector((x + s * 0.075, y + 0.012 * math.sin(k * 2.0), 0))], 0.0, 0.013, 1.0, 0)
            kit.add(tassel, CREAM[1], detail=0.05, edges=0)
    book(kit, at(-0.2, -0.04, 0.03, turn(z=14)))
    for i in range(4):
        r = 0.028 + 0.009 * i
        kit.add(ball((0.27 + 0.09 * i + 0.005 * i * i, -0.3 + 0.012 * i, 0.028 + r * 0.6), (r * 1.1, r, r * 0.8), 7),
                dabs(STONE, i, 20, 0.5 + 0.08 * (i % 2), 0.3), detail=0.012, edges=0.5)
    apple(kit, Vector((0.38, 0.14, 0.03)), RED, 0.08)


def book(kit, place, wide=0.25, deep=0.33):
    """Open at a drawing of the camp."""
    inverse = place.inverted()
    cover = slab((wide * 2 + 0.03, deep + 0.03, 0.014), (0, 0, 0.007), bevel=0.004)
    cover.data.transform(place)
    kit.add(cover, lambda p, n: tone(TEAL, 0.4 + 0.3 * n.z), detail=0.03, edges=1.0)
    for s in (-1, 1):
        bm = bmesh.new()
        curve = [(0.0, 0.016), (0.22, 0.037), (0.5, 0.036), (1.0, 0.024)]
        tops = [[bm.verts.new((s * u * wide, v * deep / 2, z)) for u, z in curve] for v in (-1, 1)]
        feet = [[bm.verts.new((s * u * wide, v * deep / 2, 0.012)) for u, z in curve] for v in (-1, 1)]
        for k in range(3):
            bm.faces.new((tops[0][k], tops[0][k + 1], tops[1][k + 1], tops[1][k]))
            bm.faces.new((feet[0][k], feet[0][k + 1], tops[0][k + 1], tops[0][k]))
            bm.faces.new((feet[1][k], feet[1][k + 1], tops[1][k + 1], tops[1][k]))
        bm.faces.new((feet[0][3], feet[1][3], tops[1][3], tops[0][3]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if sum(f.normal.z for f in bm.faces) < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
        page = finish(common.mesh_object("page", bm))
        page.data.transform(place)

        def ink(p, n, s=s):
            q = inverse @ p
            u, v = abs(q.x) / wide, q.y / deep + 0.5
            paper = common.lerp(CREAM[2], CREAM[0], max(0.0, 0.5 - u * 2.6))
            if n.z < 0.5 or not (0.14 < u < 0.92 and 0.1 < v < 0.9):
                return paper
            if s > 0:  # lines of writing
                return common.lerp(paper, WOOD[0], 0.6) if (v * 8) % 1.0 < 0.3 and u < 0.86 - 0.3 * (int(v * 8) % 3 == 0) else paper
            across = 0.92 - u
            if (Vector((across - 0.62, (v - 0.73) * 1.3))).length < 0.13:
                return GOLD[1]
            if v < 0.62 and abs(across - 0.32) < (0.62 - v) * 0.52:
                return RED[1] if abs(across - 0.32) > (0.46 - v) * 0.4 else WOOD[0]
            return GREEN[1] if v < 0.2 else paper
        kit.add(page, ink, detail=0.008, edges=0)


def apple(kit, spot, tones, r=0.055):
    fruit = planar([(spot + Vector((0, 0, r * h)), r * w, r * w, 2) for h, w in ((0.0, 0.5), (0.35, 0.88), (0.95, 1.0), (1.45, 0.86), (1.72, 0.5), (1.62, 0.14))],
                   sides=8, bevel=0.0)
    kit.add(fruit, dabs(tones, spot.x * 9, 11, 0.42, 0.35, 0.4), detail=0.015, edges=0)
    stem = planar([(spot + Vector((0, 0, r * 1.6)), 0.007, 0.007), (spot + Vector((0.008, 0, r * 2.1)), 0.006, 0.006)], sides=5, bevel=0)
    kit.add(stem, BARK[0], detail=0.05, edges=0)


def supper(kit):
    """A bowl of stew with its spoon in it, and a tin mug."""
    bowl = turned([(0.06, 0.0), (0.075, 0.012), (0.125, 0.06), (0.14, 0.1), (0.128, 0.104), (0.115, 0.082), (0.075, 0.084), (0.035, 0.084), (0.0, 0.084)], 14, (-0.09, 0.02, 0))

    def stew(p, n):
        d = Vector((p.x + 0.09, p.y - 0.02)).length
        if d < 0.117 and p.z > 0.075 and n.z > 0.5:
            bit = noise.noise(p * 34)
            return ORANGE[1] if bit > 0.28 else GREEN[1] if bit < -0.36 else common.lerp((0.55, 0.27, 0.10), (0.72, 0.40, 0.16), 0.5 + bit)
        band = 0.068 < p.z < 0.088 and d > 0.12
        return CREAM[2] if band else tone(TEAL, step(0.55 + 0.25 * n.z + 0.3 * noise.noise(p * 16)))
    kit.add(bowl, stew, detail=0.012, edges=0)
    spoon = planar([(Vector(c), w, 0.009) for c, w in (((-0.1, 0.03, 0.082), 0.024), ((-0.055, 0.06, 0.112), 0.014), ((0.03, 0.12, 0.16), 0.012), ((0.055, 0.137, 0.174), 0.019))],
                   (0.6, -0.8, 0), Z, sides=6, bevel=0)
    kit.add(spoon, grain(FRESH, (0.6, 0.4, 0.4), 1, 0.6), detail=0.02, edges=0)
    c = Vector((0.13, -0.06, 0))
    mug = turned([(0.056, 0.0), (0.064, 0.008), (0.064, 0.112), (0.07, 0.12), (0.058, 0.12), (0.054, 0.09), (0.0, 0.088)], 12, c)

    def tin(p, n):
        if p.z > 0.114:
            return TEAL[0]
        if n.z > 0.5 and p.z > 0.05:
            return (0.33, 0.17, 0.09)
        return tone(CREAM, step(0.62 - 0.35 * n.x + 0.12 * noise.noise(p * 16)))
    kit.add(mug, tin, detail=0.012, edges=0)
    kit.add(roll([c + Vector(v) for v in ((0.058, -0.02, 0.095), (0.1, -0.034, 0.09), (0.105, -0.036, 0.045), (0.06, -0.02, 0.028))], [0.011] * 4, Y, sides=6), CREAM[1], detail=0.03, edges=0)


def boot(kit, place, tones):
    """A child's boot, toe to the front."""
    inverse = place.inverted()
    sole = planar([(Vector((0, y, 0.014)), w, 0.016, 2.6) for y, w in ((0.075, 0.042), (0.03, 0.05), (-0.05, 0.05), (-0.115, 0.06), (-0.17, 0.046))], X, Z, sides=8, bevel=0)
    foot = planar([(Vector((0, y, 0.026 + h / 2)), w, h / 2, 2.5) for y, w, h in ((0.075, 0.044, 0.085), (0.02, 0.05, 0.105), (-0.05, 0.05, 0.095), (-0.11, 0.057, 0.076), (-0.16, 0.044, 0.05))],
                  X, Z, sides=10, bevel=0)
    shaft = planar([(Vector((0, 0.028 + lean, z)), w, d, 2.3) for z, w, d, lean in ((0.07, 0.049, 0.058, 0), (0.13, 0.05, 0.057, 0.003), (0.186, 0.054, 0.061, 0.005))],
                   X, Y, sides=10, bevel=0)
    cuff = planar([(Vector((0, 0.034, z)), w, w * 1.1, 2.3) for z, w in ((0.166, 0.056), (0.171, 0.061), (0.193, 0.062), (0.198, 0.056), (0.198, 0.046), (0.19, 0.04))], X, Y, sides=10, bevel=0)

    def hide(p, n):
        q = inverse @ p
        lace = abs(q.x) < 0.026 and -0.045 < q.y < 0.01 and q.z > 0.09 and (q.z * 48 + q.y * 30) % 1.0 < 0.42
        return CREAM[1] if lace else tone(tones, step(0.42 + 0.3 * n.z + 0.4 * noise.noise(q * 13)))
    for part, colour in ((sole, tone(WOOD, 0.3)), (foot, hide), (shaft, hide),
                         (cuff, lambda p, n: (0.10, 0.06, 0.05) if max(abs((inverse @ p).x), abs((inverse @ p).y - 0.034) / 1.1) < 0.041 else tone(CREAM, step(0.6 + 0.3 * n.z)))):
        part.data.transform(place)
        kit.add(part, colour, detail=0.012, edges=0)


def boots(kit):
    """Kicked off before the tent, one of them over on its side."""
    boot(kit, at(-0.08, 0.02, 0, turn(z=-14)) @ Matrix.Scale(1.12, 4), LEATHER)
    boot(kit, at(0.15, -0.02, 0.062, turn(z=38)) @ turn(y=88) @ Matrix.Scale(1.12, 4), LEATHER)


def wheel(kit, place, r=0.115):
    inverse = place.inverted()
    disc = turned([(0.0, -0.02), (r * 0.94, -0.02), (r, -0.012), (r, 0.012), (r * 0.94, 0.02), (0.0, 0.02)], 14)
    disc.data.transform(place)

    def spokes(p, n):
        q = inverse @ p
        d = Vector((q.x, q.y)).length / r
        if d > 0.8:
            return IRON[1]
        if d < 0.24:
            return GOLD[1]
        return RED[1] if (math.atan2(q.y, q.x) / math.tau * 6) % 1.0 < 0.42 or d > 0.68 else WOOD[0]
    kit.add(disc, spokes, detail=0.01, edges=0)
    hub = turned([(0.02, 0.0), (0.02, 0.032), (0.0, 0.036)], 7)
    hub.data.transform(place)
    kit.add(hub, IRON[2], detail=0.05, edges=0)


def cart(kit):
    """The kids' soapbox cart. Its front wheel is off: that and the mallet
    lie beside it."""
    start = len(kit.low)
    for k in range(3):
        kit.add(slab((0.64, 0.112, 0.03), (0, (k - 1) * 0.117, 0.105), bevel=0.008), grain(FRESH, seed=k + 20, mean=0.42), detail=0.012, edges=0.8)
    for s in (-1, 1):
        kit.add(slab((0.46, 0.028, 0.07), (-0.09, s * 0.17, 0.146), taper=(0.92, 1), bevel=0.008), grain([TEAL[0], TEAL[1], TEAL[2]], seed=s + 5, mean=0.55), detail=0.012, edges=0.8)
    kit.add(slab((0.028, 0.34, 0.08), (-0.315, 0, 0.15), taper=(1, 0.9), bevel=0.008), grain(TEAL, Y, 9, 0.55), detail=0.014, edges=0.8)
    for x in (-0.2, 0.22):
        kit.add(slab((0.045, 0.42, 0.035), (x, 0, 0.078), bevel=0.006), grain(WOOD, Y, 3, 0.45), detail=0.02, edges=0.6)
    kit.transform(spread(1.4), start)
    for x, s in ((-0.28, -1), (-0.28, 1), (0.31, 1)):
        wheel(kit, at(x, s * 0.315, 0.104, turn(x=90 * s)))
    kit.transform(at(0, 0, 0.002, turn(y=4)), start)
    wheel(kit, at(0.44, -0.46, 0.022, turn(x=4, z=20)))
    pull = [Vector(p) for p in ((0.44, 0.03, 0.05), (0.51, 0.06, 0.02), (0.58, 0.12, 0.02), (0.66, 0.13, 0.02), (0.69, 0.07, 0.02), (0.65, 0.0, 0.02), (0.6, -0.06, 0.02), (0.63, -0.13, 0.02), (0.72, -0.16, 0.02))]
    kit.add(roll(pull, [0.018] * len(pull), Z, sides=6, flat=1.0), lambda p, n: tone(ROPE, step(0.55 + 0.35 * math.sin(p.x * 200 + p.y * 160))), detail=0.01, edges=0)
    # The mallet.
    place = at(-0.02, -0.52, 0.06, turn(z=-24)) @ Matrix.Scale(1.3, 4)
    head = slab((0.105, 0.17, 0.1), (-0.14, 0, 0), bevel=0.014)
    grip = planar([(Vector((x, 0, z)), 0.017, 0.017, 2.4) for x, z in ((-0.12, 0.0), (0.12, -0.022), (0.2, -0.03))], Y, Z, sides=7, bevel=0)
    for part, colour in ((head, grain(WOOD, Y, 14, 0.62)), (grip, grain(FRESH, X, 15, 0.45))):
        part.data.transform(place)
        kit.add(part, colour, detail=0.014, edges=0.9)


def carrot(kit, place, length=0.2, r=0.028):
    root = planar([(Vector((x * length, 0, r)), r * w, r * w, 2) for x, w in ((0.0, 0.55), (0.08, 1.0), (0.45, 0.78), (0.85, 0.36), (1.0, 0.1))], Y, Z, sides=7, bevel=0)
    root.data.transform(place)
    kit.add(root, dabs(ORANGE, length * 40, 24, 0.45, 0.3, 0.4), detail=0.014, edges=0)
    for k in (-1, 0, 1):
        top = planar([(Vector((0, 0, r)), 0.008, 0.008), (Vector((-0.05, k * 0.022, r + 0.012)), 0.016, 0.007), (Vector((-0.1, k * 0.045, r + 0.004)), 0.006, 0.005)], Y, Z, sides=5, bevel=0)
        top.data.transform(place)
        kit.add(top, tone(GREEN, 0.5 + 0.25 * k), detail=0.05, edges=0)


def cutting_board(kit):
    """Carrots for the stew, half of them sliced."""
    points = [Vector((x, y, 0)) for x, y in ((-0.23, -0.14), (0.23, -0.14), (0.23, 0.14), (-0.23, 0.14))]
    kit.add(plate(points, 0.0, 0.034, 0.97, bevel=0.01), grain(FRESH, seed=31, mean=0.45), detail=0.012, edges=1.0)
    carrot(kit, at(-0.1, 0.085, 0.034, turn(z=6)))
    carrot(kit, at(-0.34, -0.12, 0.0, turn(z=118)), 0.18)
    for i, x in enumerate((-0.13, -0.075, -0.02, 0.02)):
        slice_ = turned([(0.029, 0.0), (0.029, 0.013), (0.0, 0.013)], 8, (x, -0.05 - 0.02 * (i % 2), 0.034))
        kit.add(slice_, lambda p, n, c=Vector((x, -0.05 - 0.02 * (i % 2), 0)): ORANGE[2] if (Vector((p.x, p.y, 0)) - c).length < 0.015 else ORANGE[1], detail=0.006, edges=0)
    place = at(0.1, -0.04, 0.036, turn(z=-38))
    blade = plate([Vector((0, -0.022, 0)), Vector((0.14, -0.022, 0)), Vector((0.17, 0.018, 0)), Vector((0, 0.022, 0))], 0.0, 0.009, 1.0, 0)
    grip = slab((0.09, 0.034, 0.024), (-0.042, 0, 0.012), bevel=0.006)
    for part, colour in ((blade, lambda p, n: IRON[2]), (grip, grain(LEATHER, X, 2, 0.5))):
        part.data.transform(place)
        kit.add(part, colour, detail=0.02, edges=0.8)


def basket(kit):
    """A woven basket of apples and pears."""
    body = turned([(0.17, 0.0), (0.21, 0.03), (0.24, 0.11), (0.262, 0.12), (0.262, 0.146), (0.226, 0.146), (0.21, 0.1), (0.0, 0.095)], 14)

    def weave(p, n):
        a = math.atan2(p.y, p.x) / math.tau
        if Vector((p.x, p.y)).length < 0.216 and n.z > 0.4:
            return WOOD[0]
        if p.z > 0.12:
            return tone(ROPE, step(0.5 + 0.4 * math.sin(a * 150 + p.z * 60)))
        row = int(p.z / 0.024)
        return tone([WOOD[0], ROPE[0], ROPE[1]], step(0.55 + 0.5 * math.sin(a * math.tau * 14 + math.pi * (row % 2)) * (0.4 + math.sin((p.z / 0.024 % 1.0) * math.pi) * 0.6)))
    kit.add(body, weave, detail=0.009, edges=0)
    pear = [(0.42, 0.52, 0.12), (0.72, 0.74, 0.22), (0.90, 0.87, 0.42)]
    for i in range(6):
        a = i / 5 * math.tau
        spot = Vector((math.cos(a) * 0.122, math.sin(a) * 0.122, 0.085)) if i < 5 else Vector((0.0, 0.0, 0.104))
        apple(kit, spot, (RED, pear, GOLD, RED, pear, RED)[i], 0.064)


def washtub(kit):
    """Washing day by the well: suds, a sock and a shirt over the rim, the
    brush beside it."""
    tub = turned([(0.2, 0.0), (0.215, 0.01), (0.245, 0.15), (0.25, 0.165), (0.226, 0.165), (0.22, 0.13), (0.15, 0.132), (0.08, 0.133), (0.0, 0.133)], 16)

    def staves(p, n):
        d = Vector((p.x, p.y)).length
        if d < 0.222 and n.z > 0.5 and p.z > 0.1:
            foam = noise.noise(p * 13 + Vector((2, 0, 0))) + 0.4 * noise.noise(p * 34)
            return (0.97, 0.96, 0.92) if foam > 0.02 else (0.78, 0.88, 0.88) if foam > -0.12 else tone(TEAL, 0.75)
        if 0.035 < p.z < 0.062 or 0.108 < p.z < 0.132:
            return IRON[1]
        k = (math.atan2(p.y, p.x) / math.tau * 16) % 1.0
        if k < 0.08 or k > 0.92:
            return WOOD[0]
        return grain(WOOD, Z, int(math.atan2(p.y, p.x) / math.tau * 16 + 16), 0.6)(p, n)
    kit.add(tub, staves, detail=0.01, edges=0)
    for x, y, r in ((0.05, 0.05, 0.055), (-0.08, 0.02, 0.042), (0.0, -0.08, 0.036), (0.11, -0.05, 0.03)):
        kit.add(ball((x, y, 0.135), (r, r, r * 0.75), 8), lambda p, n: common.lerp((0.72, 0.84, 0.88), (1.0, 0.99, 0.96), max(0.0, 0.35 + n.z)), detail=0.02, edges=0)
    # Cloth over the rim: a strip from the water, over and down outside.
    for angle, width, tones, length in ((-118, 0.13, RED, 0.12), (-52, 0.085, CREAM, 0.1)):
        place = turn(z=angle)
        line = [(0.15, 0.135), (0.215, 0.168), (0.24, 0.182), (0.262, 0.17), (0.27, 0.17 - length * 0.5), (0.285, 0.17 - length)]
        strip = planar([(Vector((x, 0, z)), width / 2 * (1 + 0.12 * (k % 2)), 0.012, 2.6) for k, (x, z) in enumerate(line)], Y, (0.6, 0, 0.8), sides=8, bevel=0)
        strip.data.transform(place)
        stripe = tones is CREAM
        kit.add(strip, lambda p, n, tones=tones, stripe=stripe: tone(TEAL, 0.6) if stripe and (p.z * 26) % 1.0 < 0.4 else tone(tones, step(0.55 + 0.25 * n.z + 0.6 * noise.noise(p * 15))),
                detail=0.012, edges=0)
    place = at(0.34, -0.17, 0.0, turn(z=35))
    for part, colour in ((slab((0.15, 0.062, 0.03), (0, 0, 0.045), bevel=0.01), grain(FRESH, seed=40, mean=0.5)),
                         (slab((0.13, 0.05, 0.03), (0, 0, 0.016), bevel=0.0), lambda p, n: CREAM[1])):
        part.data.transform(place)
        kit.add(part, colour, detail=0.02, edges=0.8)


PIECES = {
    "FlagstoneA": lambda kit: flagstone(kit, 1, 1.35, 0.27), "FlagstoneB": lambda kit: flagstone(kit, 4, 1.15, 0.24),
    "Pebbles": pebbles, "Board": board, "Rope": rope, "Kindling": kindling, "ChoppingBlock": chopping_block, "Blanket": blanket,
    "Supper": supper, "Boots": boots, "Cart": cart, "CuttingBoard": cutting_board, "Basket": basket, "Washtub": washtub,
}
# How much wider and taller than built, to be seen from the game's camera.
SPREAD = {"Supper": (1.3, 1.12), "Boots": (1.25, 1.05), "CuttingBoard": (1.3, 1.2), "Washtub": (1.35, 1.2)}
# Metres between two pieces while they are painted.
APART = 3.0


class YardKit(Kit):
    """All pieces in one mesh; each part knows its piece by vertex group."""

    def add(self, obj, colour, **options):
        return super().add(obj, colour, self.piece, **options)


def split(mesh, name, offset):
    """The piece `name` of the painted mesh, back at the origin."""
    piece = mesh.copy()
    piece.data = mesh.data.copy()
    piece.name = piece.data.name = name
    common.link(piece)
    group = mesh.vertex_groups[name].index
    bm = bmesh.new()
    bm.from_mesh(piece.data)
    layer = bm.verts.layers.deform.verify()
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if group not in v[layer]], context="VERTS")
    bmesh.ops.translate(bm, verts=bm.verts, vec=-offset)
    bm.to_mesh(piece.data)
    bm.free()
    piece.vertex_groups.clear()
    return piece


def main():
    wanted = os.environ.get("PIECES", ",".join(PIECES)).lower().split(",")
    draft = bool(os.environ.get("DRAFT"))
    common.reset(9)
    kit = YardKit("yard")
    offsets = {}
    for name, build in PIECES.items():
        if name.lower() not in wanted:
            continue
        kit.piece = name
        start = len(kit.low)
        build(kit)
        kit.transform(spread(*SPREAD.get(name, (1.0, 1.0))), start)
        offsets[name] = Vector((APART * len(offsets), 0, 0))
        print(name, "tris:", common.triangle_count(kit.low[start:]), "top: %.3f" % max(v.co.z for o in kit.low[start:] for v in o.data.vertices))
        kit.transform(Matrix.Translation(offsets[name]), start)
    if draft:
        for name in offsets:
            show([o for o in kit.high if o.vertex_groups.get(name)] or
                 [h for h, low in zip(kit.high, kit.low) if low.vertex_groups.get(name)], name)
        return
    mesh = kit.join()
    kit.paint(size=1024, ao_distance=0.12, ao_strength=0.6, noise_scale=9.0, light=(1.08, 1.03, 0.94), shadow=(0.5, 0.42, 0.5))
    pieces = [split(mesh, name, offset) for name, offset in offsets.items()]
    bpy.data.objects.remove(mesh)
    common.export_glb(os.path.join(common.OUT_DIR, "yard.glb"), pieces)
    print("yard tris:", common.triangle_count(pieces))


def show(objects, name):
    """The painted twins, unbaked."""
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    tree = material.node_tree
    paint = tree.nodes.new("ShaderNodeVertexColor")
    paint.layer_name = "Col"
    tree.links.new(paint.outputs["Color"], tree.nodes["Principled BSDF"].inputs["Base Color"])
    tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
    for other in bpy.data.objects:
        if other.type == "MESH":
            other.hide_render = other not in objects
    for obj in objects:
        obj.data.materials.clear()
        obj.data.materials.append(material)
    preview.render(objects, "yard_" + name, elevation=48, azimuth=8, samples=16)


if __name__ == "__main__":
    main()
