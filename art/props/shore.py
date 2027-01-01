"""The Lakeshore's landmarks (.scratch/lakeshore): an upturned rowing boat,
an old jetty and a torn awning. All three are only there to look at.

Each is built twice from the same numbers: dense with its colours to bake
from, and a hand-made low twin to export, so that thin boards and cloth keep
their shape within the 1.5k prop budget.

Run: python art/props/shore.py [rowing_boat] [jetty] [torn_awning]"""

import math
import os
import random
import sys

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

import bpy  # noqa: E402,F401  (must precede bmesh / mathutils)
import bmesh  # noqa: E402
from mathutils import Euler, Matrix, Vector, noise  # noqa: E402

from lib import common, detail  # noqa: E402
from props.camp import (EARTH, END_GRAIN, MOSS, WOOD, WOOD_DARK, WOOD_LIGHT, _apply, _clamp, board,  # noqa: E402
                       helix, low_log, nail, place, rope_tube, wood_colour)

# Wood that has stood in sun and water: paler and greyer than the camp's.
WORN = (0.52, 0.41, 0.31)
WORN_LIGHT = (0.7, 0.57, 0.42)
WORN_DARK = (0.3, 0.22, 0.17)
WET = (0.2, 0.17, 0.13)
ALGAE = (0.3, 0.4, 0.17)
# The boat's old paint.
TEAL = (0.17, 0.43, 0.42)
TEAL_LIGHT = (0.36, 0.62, 0.54)
CREAM = (0.93, 0.85, 0.66)
# The awning's stripe: the stall's red after years of sun and rain.
FADED = (0.6, 0.33, 0.3)
FADED_LIGHT = (0.72, 0.49, 0.43)


class Twin:
    """A prop's dense parts and their low twins."""

    def __init__(self):
        self.dense = []
        self.low = []

    def add(self, dense, low=None):
        self.dense.append(dense)
        if low is not None:
            self.low.append(low)
        return dense

    def board(self, size, location, rotation=(0, 0, 0), seed=0, **look):
        look = dict(dict(base=WORN, light=WORN_LIGHT, dark=WORN_DARK, step=0.025, carve=0.006), **look)
        return self.add(board(size, location, rotation, seed, **look), box(size, location, rotation))

    def pole(self, a, b, radius, seed, taper=0.9, sides=7):
        """A bark pole from a to b."""
        a, b = Vector(a), Vector(b)
        turn = Vector((1, 0, 0)).rotation_difference((b - a).normalized()).to_euler()
        length, middle = (b - a).length, (a + b) / 2
        return self.add(detail.bark_log(length, radius, middle, turn, taper=taper, seed=seed, segments=40),
                        low_log(length, radius * 0.97, middle, turn, segments=sides, taper=taper))

    def rope(self, points, thickness, sides=4):
        return self.add(rope_tube(points, thickness), low_tube(points, thickness, sides))

    def nails(self, *at):
        for location, normal in at:
            self.add(nail(location, normal, radius=0.016))

    def turn(self, matrix):
        """Moves everything so far."""
        for obj in self.dense + self.low:
            obj.matrix_world = matrix @ obj.matrix_basis

    def bake(self, name, **options):
        # The origin stays on the ground: the game shades a prop's foot by
        # its height over it.
        for obj in self.dense + self.low:
            _apply(obj)
        detail.bake_prop_lows([], name, budget=0, lows=self.low, dense_only=self.dense,
                              **dict(dict(size=512, ray=0.04, edge_strength=0.35), **options))


def box(size, location=(0, 0, 0), rotation=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Diagonal((*size, 1.0)))
    return place(common.mesh_object("low_box", bm), location, rotation)


def skin(rings, name="skin", closed=False, smooth=50):
    """A sheet through rows of points, one row per ring; `closed` joins each
    row's end to its start. Faces point away from (ring) x (along)."""
    bm = bmesh.new()
    rows = [[bm.verts.new(p) for p in ring] for ring in rings]
    for a, b in zip(rows, rows[1:]):
        n = len(a)
        for i in range(n if closed else n - 1):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    obj = common.mesh_object(name, bm)
    common.shade_smooth(obj, auto_angle=smooth)
    return obj


def low_tube(points, radius, sides=4):
    pts = [Vector(p) for p in points]
    rings = []
    for i, p in enumerate(pts):
        along = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        side = along.cross(Vector((0, 0, 1)) if abs(along.z) < 0.9 else Vector((1, 0, 0))).normalized()
        up = side.cross(along)
        rings.append([p + (side * math.cos(a) + up * math.sin(a)) * radius
                      for a in (math.tau * k / sides for k in range(sides))])
    return outwards(skin(rings, "low_tube", closed=True))


def outwards(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(obj.data)
    bm.free()
    return obj


# --- The rowing boat ---------------------------------------------------------

STRAKES = 5
LAP = 0.024


def _beam(t):
    """Half the boat's width, from the stern (0) to the bow (1)."""
    if t < 0.4:
        return 0.43 + 0.15 * math.sin(math.pi / 2 * t / 0.4)
    return 0.015 + 0.565 * (1.0 - ((t - 0.4) / 0.6) ** 2.3)


def _height(t):
    """From the gunwale, which lies on the ground, up to the keel."""
    return 0.5 - 0.16 * _clamp((t - 0.62) / 0.38) ** 2 - 0.05 * _clamp((0.3 - t) / 0.3) ** 2


def _hull(t, s, out=0.0):
    """A point of the upturned hull: s goes from the keel (0) to the gunwale
    (1), on the side of its sign."""
    a = abs(s) * math.pi / 2
    w, h = _beam(t), _height(t)
    y, z = math.sin(a) ** 0.85 * w, math.cos(a) ** 0.8 * h if a < math.pi / 2 - 1e-6 else 0.0
    n = Vector((0, math.sin(a), math.cos(a)))
    x = -1.25 + 2.4 * t + 0.2 * abs(s) * t ** 5
    p = Vector((x, y, z)) + n * out
    return Vector((p.x, p.y if s >= 0 else -p.y, p.z))


def _clinker(steps):
    """The hull's section as (s, out), its planks lapped like shingles: each
    has its upper edge outside the one above it."""
    side = []
    for k in range(STRAKES):
        for i in range(steps + 1):
            f = i / steps
            side.append(((k + f) / STRAKES, (LAP if k else 0.008) * (1.0 - f) + 0.004))
    return [(-s, out) for s, out in reversed(side)] + side


def _old_paint(p, n):
    """Teal to just above the gunwale, a cream plank there, and bare wood
    where the paint has gone: along the planks, and most by the keel."""
    s = p.z / 0.5
    wood = wood_colour(3, WORN, WORN_LIGHT, WORN_DARK)(p, n)
    cream = p.z < 0.155
    blotch = noise.noise(Vector((p.x * 1.6, p.y * 3.0, p.z * 3.0)))
    grain = noise.noise(Vector((p.x * 3.0, p.y * 26.0, p.z * 26.0)))
    c = common.lerp(CREAM, (0.78, 0.66, 0.48), _clamp(0.3 + blotch)) if cream \
        else common.lerp(TEAL, TEAL_LIGHT, _clamp(0.4 + blotch * 0.7 + grain * 0.35))
    bare = blotch * 0.9 + grain * 0.75 + (0.28 if s > 0.88 else 0.0) - 0.34
    c = common.lerp(c, wood, _clamp(bare * 7.0))
    damp = _clamp((0.1 - p.z) / 0.1 + noise.noise(p * 5.0) * 0.6 - 0.25)
    return common.lerp(c, MOSS, damp * 0.6)


def _strip(path, width, depth, across, name="strip"):
    """A squared timber along `path`; `across` is its width's direction and
    it stands `depth` out from the path."""
    rings = []
    for i, p in enumerate(path):
        along = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        side = (across - along * across.dot(along)).normalized()
        out = side.cross(along).normalized()
        rings.append([p + side * sx * width / 2 + out * d for sx, d in ((-1, -0.02), (1, -0.02), (1, depth), (-1, depth))])
    obj = skin(rings, name, closed=True, smooth=40)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=4)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(obj.data)
    bm.free()
    return obj


def _timber(twin, path_at, count, width, depth, across, seed):
    """A strip in both densities; path_at(f) with f from 0 to 1."""
    fine = _strip([path_at(i / 120) for i in range(121)], width, depth, across)
    mod = fine.modifiers.new("Subsurf", "SUBSURF")
    mod.subdivision_type, mod.levels = "SIMPLE", 2
    common.apply_all_modifiers(fine)
    common.color_by(fine, wood_colour(seed, WORN, WORN_LIGHT, WORN_DARK))
    twin.add(fine, _strip([path_at(i / count) for i in range(count + 1)], width, depth, across))


def rowing_boat():
    """Upside down with one side up on two logs, its bow to +X: lapped
    planks in flaking teal, a patch nailed on, and an oar beside it."""
    common.reset(91)
    twin = Twin()
    fine, coarse = _clinker(6), _clinker(1)
    stations = 120
    hull = outwards(skin([[_hull(i / stations, s, out) for s, out in fine] for i in range(stations + 1)], "hull", smooth=35))
    common.color_by(hull, _old_paint)
    low_at = [0.0, 0.14, 0.3, 0.46, 0.6, 0.72, 0.83, 0.92, 1.0]
    twin.add(hull, outwards(skin([[_hull(t, s, out) for s, out in coarse] for t in low_at], "low_hull", smooth=35)))

    # The inside, which shows under the raised side.
    def inside(ts, n):
        return skin([[_hull(t, s / n, -0.035) for s in range(n, -n - 1, -1)] for t in ts], "inside")
    lining = inside([i / 40 for i in range(41)], 12)
    common.color_by(lining, lambda p, n: WORN_DARK if (p.x * 3.0) % 1.0 > 0.16 else WOOD_DARK)
    twin.add(lining, inside(low_at[::2], 3))

    # The transom: the section at the stern, filled.
    def transom(section, rings):
        edge = [_hull(0.0, s, out) for s, out in section]
        return skin([[Vector((p.x, p.y * k / rings, p.z * k / rings)) for p in edge] for k in range(rings + 1)], "transom")
    back = transom(fine, 24)
    low_back = transom(coarse, 1)
    for obj in (back, low_back):
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        if sum(f.normal.x * f.calc_area() for f in bm.faces) > 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
        bm.to_mesh(obj.data)
        bm.free()
    common.color_by(back, lambda p, n: WORN_DARK if (p.z / 0.155) % 1.0 < 0.07 else _old_paint(p, n))
    twin.add(back, low_back)

    def keel(f):
        # Along the keel, then down the stem.
        return _hull(f / 0.8, 0.0) if f < 0.8 else _hull(1.0, (f - 0.8) / 0.2 * 0.98)
    _timber(twin, keel, 15, 0.055, 0.05, Vector((0, 1, 0)), seed=5)
    for side in (-1, 1):
        _timber(twin, lambda f: _hull(f * 0.985, side * 0.97), 8, 0.06, 0.035 * side, Vector((0, 0, 1)), seed=6 + side)

    # A patch over a stove-in plank.
    at, up = _hull(0.42, -0.5), Vector((0, -1, 1)).normalized()
    turn = (math.radians(48), 0, math.radians(3))
    twin.board((0.42, 0.2, 0.025), at + up * 0.03, turn, seed=12, base=WOOD, light=WOOD_LIGHT, dark=WOOD_DARK, carve=0.0)
    m = Euler(turn).to_matrix()
    for x in (-0.17, 0.17):
        for y in (-0.06, 0.06):
            twin.nails((at + up * 0.03 + m @ Vector((x, y, 0.0135)), m @ Vector((0, 0, 1))))

    # Up on the logs: heeled about the far gunwale.
    heel = math.radians(-11)
    edge = Vector((0, 0.56, 0))
    twin.turn(Matrix.Translation(edge) @ Matrix.Rotation(heel, 4, "X") @ Matrix.Translation(-edge))
    for x in (-0.72, 0.45):
        twin.pole((x - 0.03, -0.72, 0.085), (x + 0.03, -0.12, 0.085), 0.1, seed=int(x * 10) + 9)

    # The oar, its blade on the ground and its shaft on the hull.
    blade, grip = Vector((0.95, -0.98, 0.03)), Vector((-0.95, -0.62, 0.34))
    along = (grip - blade).normalized()
    tip = blade - along * 0.2
    oar = rope_tube([blade, grip], 0.026, strands=0, seg=10, spacing=0.02)
    common.color_by(oar, lambda p, n: common.lerp(WORN_LIGHT, WORN, _clamp(0.5 + noise.noise(p * 9.0))))
    twin.add(oar, low_tube([blade, grip], 0.026, 5))
    turn = Vector((1, 0, 0)).rotation_difference(along).to_euler()
    twin.board((0.5, 0.19, 0.03), tip + along * 0.2, turn, seed=14, base=CREAM, light=(0.98, 0.93, 0.8), dark=WORN,
               carve=0.0, bevel=0.01)
    # Modelled 2.6 m long, which looks like a toy beside the kids.
    twin.turn(Matrix.Scale(1.25, 4))
    twin.bake("rowing_boat", ao_distance=0.3, preview_elevation=35)


# --- The jetty -------------------------------------------------------------

JETTY_LENGTH = 4.4


def _deck(y):
    """The height of the jetty's deck: it has sunk at the far end."""
    return 0.36 - 0.14 * (max(0.0, y) / JETTY_LENGTH) ** 2.5


def _wet(obj, above=0.0):
    """Dark and green where the water has been."""
    place_matrix = obj.matrix_basis.copy()

    def amount(p, n):
        z = (place_matrix @ p).z
        return _clamp((0.1 + above - z) / 0.14 + noise.noise(p * 6.0) * 0.5)
    common.grime(obj, WET, lambda p, n: amount(p, n) * 0.75)
    common.grime(obj, ALGAE, lambda p, n: _clamp(amount(p, n) - 0.15) * _clamp(0.45 + noise.noise(p * 9.0)) * 0.7)


def jetty():
    """Old boards on leaning posts. It starts at the origin on the shore and
    runs 4.4 m out along +Y, which is north in the game; the posts go 0.8
    below the ground line. Two boards are gone, one is broken, and the far
    end has sunk to one side."""
    common.reset(92)
    rng = random.Random(92)
    twin = Twin()
    pitch = 0.22
    count = int(JETTY_LENGTH / pitch)
    for k in range(count):
        y = (k + 0.5) * pitch
        if k in (8, 14):
            continue
        width = 1.3 + rng.uniform(-0.07, 0.07)
        x = rng.uniform(-0.03, 0.03)
        tilt = rng.uniform(-0.02, 0.02)
        roll = 0.0
        z = _deck(y)
        if k == 13:  # broken off short
            width, x, tilt = 0.72, -0.3, 0.1
            z -= 0.02
        if k >= count - 3:
            roll = math.radians(4 + 3 * (k - count + 3))
        if k == count - 1:  # hanging on by one nail
            tilt, x = 0.24, 0.05
        twin.add(board((width, pitch - 0.035, 0.05), (x, y, z + 0.025), (0, roll, tilt), seed=k + 1, base=WORN,
                       light=WORN_LIGHT, dark=WORN_DARK, step=0.03, carve=0.008, bevel=0.014),
                 box((width, pitch - 0.035, 0.05), (x, y, z + 0.025), (0, roll, tilt)))
        if k not in (13, count - 1):
            twin.nails(*(((sx * 0.46, y, z + 0.052 - math.sin(roll) * sx * 0.46), (0, 0, 1)) for sx in (-1, 1)))
    # The bearers under the boards, in three lengths that follow the deck.
    joints = [0.05, 1.7, 3.1, JETTY_LENGTH - 0.05]
    for sx in (-1, 1):
        for a, b in zip(joints, joints[1:]):
            drop = math.atan2(_deck(b) - _deck(a), b - a)
            bearer = twin.board((b - a + 0.06, 0.09, 0.11), (sx * 0.46, (a + b) / 2, (_deck(a) + _deck(b)) / 2 - 0.06),
                                (0, -drop, math.pi / 2), seed=int(a * 10) + 40 + sx, base=WORN_DARK, light=WORN)
            _wet(bearer)
    # The posts: (y, how far over the deck on the left and the right).
    for i, (y, left, right) in enumerate(((0.32, 0.1, 0.16), (1.7, 0.2, 0.44), (3.1, 0.5, 0.14), (4.2, 0.22, 0.6))):
        for sx, over in ((-1, left), (1, right)):
            lean = Vector((sx * 0.06 + rng.uniform(-0.03, 0.05), rng.uniform(-0.05, 0.08), 0))
            foot, head = Vector((sx * 0.6, y, -0.8)), Vector((sx * 0.6, y, _deck(y) + over))
            post = twin.pole(foot - lean, head + lean, 0.085, seed=i * 2 + (sx > 0), taper=0.92)
            _wet(post, above=0.06)
            # Bleached where it stands dry.
            m = post.matrix_basis.copy()
            common.grime(post, WORN_LIGHT, lambda p, n, m=m: _clamp(((m @ p).z - 0.2) / 0.2) * 0.45)
    # The mooring rope: three turns on the tall post and an end that hangs
    # into the water.
    top = Vector((0.66, 4.27, _deck(4.2) + 0.34))
    turns = helix(0.097, top.z - 0.06, top.z + 0.05, 3.0, centre=(top.x, top.y))
    hang = [top + Vector((0.1, -0.02, -0.05)), top + Vector((0.16, -0.05, -0.25)), top + Vector((0.13, -0.12, -0.5)),
            top + Vector((0.18, -0.2, -0.85))]
    twin.add(rope_tube(turns, 0.021))
    twin.low.append(low_log(0.15, 0.116, (top.x, top.y, top.z - 0.005), (0, math.pi / 2, 0), segments=8))
    twin.rope(hang, 0.021)
    # A board up from the shore.
    twin.board((0.62, 0.34, 0.05), (0.05, -0.2, 0.2), (0, math.radians(-33), math.pi / 2), seed=77, step=0.03)
    twin.bake("jetty", ray=0.05, ao_distance=0.3, preview_elevation=35)


# --- The torn awning ---------------------------------------------------------

COLUMNS, ROWS = 16, 12
CORNERS = {"back_left": Vector((-1.2, 0.85, 1.75)), "back_right": Vector((1.15, 0.9, 1.5)),
           "front_left": Vector((-1.25, -0.85, 1.25)), "front_right": Vector((1.25, -1.15, 0.0))}


def _rip(v):
    """Where the long tear runs, across the cloth."""
    return 0.44 + 0.05 * math.sin(v * 8.0)


def _cloth(u, v):
    """The cloth from left to right (u) and from the back to the front (v):
    up on three corners, the fourth down on the ground."""
    c = CORNERS
    p = c["back_left"].lerp(c["back_right"], u).lerp(c["front_left"].lerp(c["front_right"], u), v)
    p.z -= 0.24 * math.sin(math.pi * u) * math.sin(math.pi * v)
    p.z += 0.035 * math.sin(u * 25.0 + v * 2.0) * (0.3 + v)
    # The sides of the tear hang.
    p.z -= 0.45 * max(0.0, v - 0.5) * math.exp(-abs(u - _rip(v)) / 0.07)
    # Drawn in between its corners, and heaped where it lies.
    p.y += 0.12 * math.sin(math.pi * u) * (v - 0.5)
    p.z = max(p.z, 0.05 + 0.035 * math.sin(u * 19.0) * math.cos(v * 17.0))
    return p


def _whole(u, v):
    """False where the cloth is gone."""
    if v > 0.45 and abs(u - _rip(v)) < 0.01 + 0.09 * (v - 0.45) / 0.55:
        return False
    return ((u - 0.74) / 0.1) ** 2 + ((v - 0.36) / 0.13) ** 2 > 1.0


def _sheet():
    """The cloth, one layer, in triangles, with u and v on its vertices."""
    rng = random.Random(5)
    bm = bmesh.new()
    lu, lv = bm.verts.layers.float.new("u"), bm.verts.layers.float.new("v")
    grid = []
    for j in range(ROWS + 1):
        for i in range(COLUMNS + 1):
            u, v = i / COLUMNS, j / ROWS
            at_u, at_v = u, v
            if 0 < i < COLUMNS and i % 2:  # every other line is a stripe's edge
                at_u += rng.uniform(-0.016, 0.016)
            if j == ROWS:  # frayed
                at_v += rng.uniform(-0.05, 0.03) if 0 < i < COLUMNS else 0.0
            elif 0 < j:
                at_v += rng.uniform(-0.02, 0.02)
            vert = bm.verts.new(_cloth(at_u, at_v))
            vert[lu], vert[lv] = u, v
            grid.append(vert)
    for j in range(ROWS):
        for i in range(COLUMNS):
            a = j * (COLUMNS + 1) + i
            quad = [grid[a], grid[a + COLUMNS + 1], grid[a + COLUMNS + 2], grid[a + 1]]
            tris = ((0, 1, 2), (0, 2, 3)) if (i + j) % 2 else ((0, 1, 3), (1, 2, 3))
            for tri in tris:
                vs = [quad[k] for k in tri]
                if _whole(sum(w[lu] for w in vs) / 3, sum(w[lv] for w in vs) / 3):
                    bm.faces.new(vs)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    return bm


def _thick(bm, name):
    obj = common.mesh_object(name, bm)
    mod = obj.modifiers.new("Solidify", "SOLIDIFY")
    mod.thickness = 0.022
    mod.offset = 0.0
    common.apply_all_modifiers(obj)
    common.shade_smooth(obj, auto_angle=50)
    return obj


def _faded_stripes(obj):
    mesh = obj.data
    us, vs = ([a.value for a in mesh.attributes[name].data] for name in ("u", "v"))
    attr = mesh.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    for poly in mesh.polygons:
        u = sum(us[i] for i in poly.vertices) / len(poly.vertices)
        v = sum(vs[i] for i in poly.vertices) / len(poly.vertices)
        p = poly.center
        red = int(u * 8) % 2 == 0
        stain = noise.noise(Vector((p.x * 1.7, p.y * 1.7, 3.0)))
        c = common.lerp(FADED, FADED_LIGHT, _clamp(0.35 + stain)) if red \
            else common.lerp((0.9, 0.84, 0.72), (0.76, 0.69, 0.57), _clamp(0.3 - stain))
        seam = min(u * 8 % 1.0, 1.0 - u * 8 % 1.0)
        if 0.07 < seam < 0.13 and int(v * 60) % 2 == 0:
            c = common.lerp(c, (0.4, 0.26, 0.18), 0.45)
        # Where the water stood: a tide line, mud below it.
        tide = 0.42 + 0.06 * noise.noise(Vector((p.x * 3.0, p.y * 3.0, 8.0)))
        if p.z < tide:
            c = common.lerp(c, (0.5, 0.36, 0.22), 0.35 + 0.35 * _clamp(1.0 - p.z / tide))
        elif p.z < tide + 0.035:
            c = common.lerp(c, (0.38, 0.26, 0.17), 0.55)
        if poly.normal.z < 0:
            c = common.lerp(c, (0.5, 0.36, 0.26), 0.25)
        for li in poly.loop_indices:
            attr.data[li].color = (*common.srgb(c), 1.0)
    mesh.color_attributes.active_color = attr


def torn_awning():
    """Three poles still stand and hold what the water left of a striped
    cloth; the fourth has snapped, and its corner lies in the mud. Its open
    side is the front (-Y)."""
    common.reset(93)
    twin = Twin()
    fine = _sheet()
    bmesh.ops.subdivide_edges(fine, edges=fine.edges[:], cuts=7, use_grid_fill=True)
    bmesh.ops.triangulate(fine, faces=fine.faces[:])
    cloth = _thick(fine, "cloth")
    _faded_stripes(cloth)
    twin.add(cloth, _thick(_sheet(), "low_cloth"))
    for i, (corner, foot) in enumerate((("back_left", (-1.32, 0.98, -0.1)), ("back_right", (1.12, 1.08, -0.1)),
                                        ("front_left", (-1.2, -0.98, -0.1)))):
        top = CORNERS[corner]
        foot = Vector(foot)
        up = (top - foot).normalized()
        twin.pole(foot, top + up * 0.16, 0.05, seed=i + 3, sides=6)
        ring = helix(0.058, -0.035, 0.035, 2.0)
        turn = Vector((0, 0, 1)).rotation_difference(up)
        twin.add(rope_tube([top - up * 0.03 + turn @ Vector(p) for p in ring], 0.014),
                 low_log(0.1, 0.07, top - up * 0.03, Vector((1, 0, 0)).rotation_difference(up).to_euler(), segments=6))
    # The fourth: its stump, splintered, and the rest beside the cloth.
    twin.pole((1.42, -0.95, -0.1), (1.47, -0.93, 0.34), 0.055, seed=7, sides=6)
    for k in range(3):
        a = k * 2.1
        spike = Vector((1.47 + math.cos(a) * 0.025, -0.93 + math.sin(a) * 0.025, 0.3))
        height = 0.13 + 0.05 * k
        for made, sides in ((twin.dense, 6), (twin.low, 3)):
            bm = bmesh.new()
            bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=0.026, radius2=0.002, depth=height)
            made.append(place(common.mesh_object("splinter", bm), spike + Vector((0, 0, height / 2)), (0.1 * k, 0.12, 0)))
        common.set_color(twin.dense[-1], END_GRAIN)
    twin.pole((1.62, -0.62, 0.05), (1.5, 0.62, 0.05), 0.05, seed=8, sides=6)
    # A guy rope still holds the back corner; the front one has gone slack.
    top = CORNERS["back_left"] + Vector((0, 0, 0.04))
    peg = Vector((-2.0, 1.35, 0.06))
    twin.rope([top, peg], 0.013, sides=3)
    twin.pole(peg + Vector((-0.05, 0.03, 0.08)), peg + Vector((0.08, -0.05, -0.16)), 0.03, seed=9, sides=5)
    loose = [CORNERS["front_left"] + Vector((-0.05, 0, 0.0)), Vector((-1.36, -0.92, 0.7)), Vector((-1.36, -0.98, 0.05)),
             Vector((-1.55, -1.2, 0.015)), Vector((-1.5, -1.45, 0.015))]
    twin.rope(loose, 0.013, sides=3)
    for obj in twin.dense[1:]:
        m = obj.matrix_basis.copy()
        common.grime(obj, EARTH, lambda p, n, m=m: _clamp((0.3 - (m @ p).z) / 0.25) * 0.5)
    twin.bake("torn_awning", ray=0.03, ao_distance=0.35, edge_strength=0.25, preview_elevation=35)


PROPS = {"rowing_boat": rowing_boat, "jetty": jetty, "torn_awning": torn_awning}

if __name__ == "__main__":
    for prop in (sys.argv[1:] or PROPS.keys()):
        PROPS[prop]()
