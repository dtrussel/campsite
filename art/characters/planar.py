"""The champion kit (the hero restyle, .scratch/hero-restyle): forms for
heroes drawn like League of Legends in-game champions, child-sized.

Every part is a low-poly form with broad flat planes and rounded edges,
modelled in the *final*, stretched space (chibi.Proportions), so a limb's
thickness does not depend on its length. Weights are set by position
(`weigh`), not guessed.

Paint: `Kit.add` colours a *dense twin* of each part, the same surface
subdivided flat, so painted gradients and small marks need no triangles
in the game mesh. `Kit.paint` bakes the twins onto the joined low mesh.
Because both are the same surface, the bake rays are kept very short and
never pick up a neighbouring part (the grey specks of a decimated bake)."""

import math

import bpy  # noqa: F401 (bmesh comes with it)
import bmesh
import numpy as np
from mathutils import Matrix, Vector, noise

from lib import common, paint_bake
from characters import chibi

F, U = Vector((0, -1, 0)), Vector((0, 0, 1))
X = Vector((1, 0, 0))


# ------------------------------------------------------------- colour


def shade(light, mid, dark, lo, hi, axis=2):
    """Painted gradient from `dark` at `lo` to `light` at `hi`."""
    def fn(p, n):
        t = max(0.0, min(1.0, (p[axis] - lo) / (hi - lo)))
        return common.lerp(dark, mid, t * 2) if t < 0.5 else common.lerp(mid, light, t * 2 - 1)
    return fn


def light_edges(obj, strength):
    """Lightens the painted colour on the rounded edges (the faces `finish`
    tagged). The bake's own bevel highlight would also draw a line
    wherever two parts cross."""
    mesh = obj.data
    lit = [i for poly in mesh.polygons if poly.material_index == EDGE for i in poly.loop_indices]
    attr = mesh.color_attributes["Col"]
    for i in lit:
        c = attr.data[i].color
        attr.data[i].color = (*(min(1.0, v * (1 + 0.55 * strength) + 0.015 * strength) for v in c[:3]), 1.0)


def grade(rgb, saturation, gamma, gain):
    """Deepens baked colours (an sRGB array, 0..1): the game's wrap light
    and warm grade wash a bright palette out."""
    grey = rgb.mean(-1, keepdims=True)
    return np.clip(grey + (rgb - grey) * saturation, 0.0, 1.0) ** gamma * gain


def grade_material(obj, *amounts):
    """`grade` on the painted texture of `obj`."""
    image = next(n for n in obj.data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE").image
    px = np.empty(len(image.pixels), np.float32)
    image.pixels.foreach_get(px)
    px = px.reshape(-1, 4)
    px[:, :3] = grade(px[:, :3], *amounts)
    image.pixels.foreach_set(px.ravel())
    image.update()
    image.pack()


# -------------------------------------------------------------- forms

EDGE = 1    # the material slot that tags a part's rounded-edge faces, until Kit.add has lit them


def finish(obj, bevel=0.0, angle=16, segments=2):
    if bevel:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = segments
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(angle)
        while len(obj.data.materials) <= EDGE:
            obj.data.materials.append(None)
        mod.material = EDGE
        common.apply_all_modifiers(obj)
        # Only sharp corners stay tagged, not the gentle turns between a
        # limb's facets.
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        for f in bm.faces:
            if f.material_index == EDGE and max((e.calc_face_angle(0.0) for e in f.edges), default=0.0) < math.radians(17):
                f.material_index = 0
        bm.to_mesh(obj.data)
        bm.free()
    common.shade_smooth(obj)
    return obj


def planar(sections, right=X, fwd=F, name="planar", sides=8, bevel=0.012, turn=0.5):
    """The basic form: polygon sections lofted into flat planes, their
    edges rounded. sections: (centre, half width along `right`, half depth
    along `fwd`[, squareness]). `turn` spins the polygon (0.5: a flat
    faces forward)."""
    right, fwd = Vector(right), Vector(fwd)
    bm = bmesh.new()
    rings = []
    for sec in sections:
        c, w, d = Vector(sec[0]), sec[1], sec[2]
        sq = sec[3] if len(sec) > 3 else 2.6
        ring = []
        for k in range(sides):
            a = (k + turn) / sides * math.tau
            ca, sa = math.cos(a), math.sin(a)
            ring.append(bm.verts.new(c + right * math.copysign(abs(ca) ** (2 / sq), ca) * w
                                     + fwd * math.copysign(abs(sa) ** (2 / sq), sa) * d))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return finish(common.mesh_object(name, bm), bevel)


def slab(size, centre=(0, 0, 0), taper=(1.0, 1.0), bevel=0.03, name="slab", rot=None):
    """A box, tapered at the top (x, y), its edges rounded."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        t = v.co.z + 0.5
        v.co.x *= size[0] * (1 + (taper[0] - 1) * t)
        v.co.y *= size[1] * (1 + (taper[1] - 1) * t)
        v.co.z *= size[2]
    obj = finish(common.mesh_object(name, bm), bevel, angle=30)
    obj.data.transform(Matrix.Translation(Vector(centre)) @ (rot or Matrix.Identity(4)))
    return obj


def roll(points, radii, up, name="roll", sides=6, flat=0.85):
    """A thick bent digit or cord: rounded ends, a flattened back."""
    pts = [Vector(p) for p in points]
    up = Vector(up).normalized()
    secs = []
    first, last = (pts[0] - pts[1]).normalized(), (pts[-1] - pts[-2]).normalized()
    line = [(pts[0] + first * radii[0] * 0.55, radii[0] * 0.6)] + list(zip(pts, radii)) + \
        [(pts[-1] + last * radii[-1] * 0.55, radii[-1] * 0.6)]
    bm = bmesh.new()
    for i, (p, r) in enumerate(line):
        a, b = line[max(0, i - 1)][0], line[min(len(line) - 1, i + 1)][0]
        t = (b - a).normalized()
        n = (up - t * up.dot(t)).normalized()
        s = t.cross(n)
        secs.append([bm.verts.new(p + s * math.cos(q) * r + n * math.sin(q) * r * flat)
                     for q in ((k + 0.5) / sides * math.tau for k in range(sides))])
    for a, b in zip(secs, secs[1:]):
        for k in range(sides):
            bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
    bm.faces.new(list(reversed(secs[0])))
    bm.faces.new(secs[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return finish(common.mesh_object(name, bm))


# A lock's section: (across, out). A broad ridge above, a shallow belly.
LOCK = ((1.0, 0.0), (0.74, 0.44), (0.27, 0.64), (-0.27, 0.64), (-0.74, 0.44), (-1.0, 0.0), (-0.5, -0.34), (0.5, -0.34))


def lock(root, controls, width, up, thick=0.8, steps=9, peak=0.42, blunt=0.62, name="lock"):
    """A big hair lock (also a leaf or a horn): blunt at the root, widest
    at `peak`, curling to a point. Returns (object, its centre line)."""
    pts = chibi.sweep(root, controls, steps=steps)
    up = Vector(up).normalized()
    bm = bmesh.new()
    rings = []
    for i, p in enumerate(pts):
        u = i / (steps - 1)
        if i == steps - 1:
            rings.append([bm.verts.new(p)])
            continue
        t = (pts[i + 1] - pts[max(0, i - 1)]).normalized()
        b = t.cross(up).normalized()
        n = b.cross(t).normalized()
        w = width * (blunt + (1 - blunt) * math.sin(u / peak * math.pi / 2) if u < peak
                     else math.cos((u - peak) / (1 - peak) * math.pi / 2) ** 0.85)
        rings.append([bm.verts.new(p + b * x * w + n * y * w * thick) for x, y in LOCK])
    sides = len(LOCK)
    for a, c in zip(rings, rings[1:]):
        for k in range(sides):
            if len(c) == 1:
                bm.faces.new((a[k], a[(k + 1) % sides], c[0]))
            else:
                bm.faces.new((a[k], a[(k + 1) % sides], c[(k + 1) % sides], c[k]))
    bm.faces.new(list(reversed(rings[0])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return finish(common.mesh_object(name, bm)), pts


def lock_paint(pts, up, tip, mid, dark, streaks=1.0):
    """A lock's colour: dark at the root and under the belly, light along
    the crest and the tip, with a few broad brush streaks along it."""
    up = Vector(up).normalized()
    spans = [(a, b - a) for a, b in zip(pts, pts[1:])]
    total = sum(d.length for _, d in spans)
    seed = pts[0].x * 7.3 + pts[0].y * 3.1 + pts[0].z * 5.7

    def colour(p, n):
        best, at, run, side = 1e9, 0.0, 0.0, 0.0
        for a, d in spans:
            t = max(0.0, min(1.0, (p - a).dot(d) / d.length_squared))
            miss = p - (a + d * t)
            if miss.length < best:
                best, at = miss.length, run + t * d.length
                side = miss.dot(d.cross(up).normalized())
            run += d.length
        u = at / total
        c = common.lerp(dark, mid, min(1.0, 0.25 + u * 2.6)) if u < 0.3 else common.lerp(mid, tip, (u - 0.3) / 0.7 * 0.8)
        c = common.lerp(c, tip, 0.35 * max(0.0, n.dot(up)) ** 2)
        c = common.lerp(c, dark, 0.6 * max(0.0, -n.dot(up)))
        s = noise.noise(Vector((side * 26.0, u * 0.8, seed)))
        return common.lerp(c, tip if s > 0 else dark, min(0.3, abs(s) * 0.5) * streaks)
    return colour


def patch(target, origin, direction, radius, lift=0.004, name="patch", rings=4, sides=24):
    """A round patch lying on `target`'s surface, seen from `origin` along
    `direction` (a badge: its own part, so its paint can be fine)."""
    direction = Vector(direction).normalized()
    a = direction.orthogonal().normalized()
    b = direction.cross(a)
    bm = bmesh.new()

    def on(q):
        hit, at, normal, _ = target.ray_cast(q, direction)
        if not hit:
            raise ValueError("planar.patch: %s misses %s" % (name, target.name))
        return bm.verts.new(at - direction * lift)
    centre = on(Vector(origin))
    loops = [[on(Vector(origin) + (a * math.cos(t) + b * math.sin(t)) * radius * (i + 1) / rings)
              for t in (k / sides * math.tau for k in range(sides))] for i in range(rings)]
    for k in range(sides):
        bm.faces.new((centre, loops[0][k], loops[0][(k + 1) % sides]))
        for p, q in zip(loops, loops[1:]):
            bm.faces.new((p[k], q[k], q[(k + 1) % sides], p[(k + 1) % sides]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(f.normal.dot(direction) for f in bm.faces) > 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    return finish(common.mesh_object(name, bm))


# -------------------------------------------------------------- hands


def grip_fist(rod, size=1.0):
    """A closed right hand round a rod along +X (the handslot.r frame:
    +X runs down the tool, +Y is forward and +Z the back of the hand while
    the arm hangs): four fingers wrapped over the front, the thumb closing
    from inside. `rod` is the rod's radius. Returns the parts."""
    k = size
    parts = [slab((0.25 * k, 0.15 * k, 0.105 * k), (-0.005, -0.045 * k, rod + 0.055 * k), taper=(0.92, 0.8), bevel=0.034 * k, name="palm")]
    for i in range(4):
        x = (-0.09 + 0.06 * i) * k
        r = (0.039, 0.041, 0.039, 0.035)[i] * k
        path = []
        for deg in (100, 55, 10, -35, -78):
            a, reach = math.radians(deg), rod + r * 0.86
            path.append((x, math.cos(a) * reach, math.sin(a) * reach + (0.016 * k if deg > 90 else 0.0)))
        # Knuckles: the finger is thickest where it leaves the palm.
        parts.append(roll(path, [r * 1.02, r * 1.08, r, r * 0.95, r * 0.86], (1, 0, 0), name="finger", sides=8, flat=0.98))
    thumb = []
    for deg, x, out in ((-190, -0.03, 0.02), (-150, -0.075, 0.03), (-112, -0.1, 0.034), (-74, -0.105, 0.03)):
        a, reach = math.radians(deg), rod + out * k + 0.012 * k
        thumb.append((x * k, math.cos(a) * reach, math.sin(a) * reach))
    parts.append(roll(thumb, [0.045 * k, 0.045 * k, 0.041 * k, 0.034 * k], (1, 0, 0), name="thumb", sides=8))
    return parts


def fist(size=1.0):
    """A loosely closed left hand along +X from the wrist at the origin,
    its back up (+Z) and thumb forward (-Y). Returns the parts."""
    k = size
    parts = [slab((0.155 * k, 0.2 * k, 0.12 * k), (0.085 * k, 0.0, 0.008 * k), bevel=0.04 * k, name="palm")]
    for i in range(4):
        y = (-0.076 + 0.052 * i) * k
        r = (0.0315, 0.033, 0.032, 0.028)[i] * k
        reach = (0.0, 0.008, 0.002, -0.01)[i] * k
        path = [(0.13 * k, y, 0.022 * k), (0.195 * k + reach, y, 0.012 * k), (0.222 * k + reach, y, -0.04 * k),
                (0.185 * k + reach, y, -0.082 * k), (0.13 * k, y, -0.076 * k)]
        parts.append(roll(path, [r, r * 1.08, r, r * 0.95, r * 0.85], (0, 1, 0), name="finger", sides=8, flat=0.98))
    parts.append(roll([(0.04 * k, -0.075 * k, -0.01 * k), (0.095 * k, -0.125 * k, -0.03 * k), (0.15 * k, -0.125 * k, -0.055 * k),
                       (0.18 * k, -0.095 * k, -0.08 * k)], [0.045 * k, 0.044 * k, 0.039 * k, 0.032 * k], (0, 0, 1), name="thumb", sides=8))
    return parts


def open_hand(size=1.0):
    """A relaxed open left hand, laid out as `fist`: the fingers together
    and a little bent. Returns the parts."""
    k = size
    parts = [slab((0.16 * k, 0.2 * k, 0.1 * k), (0.085 * k, 0.0, 0.004 * k), bevel=0.036 * k, name="palm")]
    for i in range(4):
        y = (-0.078 + 0.053 * i) * k
        r, reach = (0.0315, 0.0335, 0.0325, 0.0285)[i] * k, (0.0, 0.012, 0.005, -0.016)[i] * k
        path = [(0.13 * k, y, 0.014 * k), (0.185 * k + reach * 0.5, y * 1.02, 0.008 * k), (0.225 * k + reach, y, -0.02 * k),
                (0.24 * k + reach, y * 0.96, -0.062 * k)]
        parts.append(roll(path, [r, r * 1.06, r, r * 0.84], (0, 1, 0), name="finger", sides=8, flat=0.98))
    parts.append(roll([(0.035 * k, -0.07 * k, -0.012 * k), (0.085 * k, -0.125 * k, -0.026 * k), (0.135 * k, -0.15 * k, -0.04 * k),
                       (0.18 * k, -0.15 * k, -0.056 * k)], [0.045 * k, 0.043 * k, 0.038 * k, 0.03 * k], (0, 0, 1), name="thumb", sides=8))
    return parts


# ------------------------------------------------------------ weights


def ramp(v, at, half):
    t = max(0.0, min(1.0, (v - at + half) / (2 * half)))
    return t * t * (3 - 2 * t)


def weigh(obj, fn):
    """Skin weights by position: fn(position) -> {bone: weight}."""
    groups = {}
    for v in obj.data.vertices:
        for bone, w in fn(v.co).items():
            if w > 0.001:
                if bone not in groups:
                    groups[bone] = obj.vertex_groups.new(name=bone)
                groups[bone].add([v.index], w, "REPLACE")
    return obj


# ---------------------------------------------------------------- kit


class Kit:
    """The parts of one game mesh, each with its painted dense twin."""

    def __init__(self, name):
        self.name = name
        self.low, self.high = [], []

    def add(self, obj, colour, bind, smooth=True, detail=0.012, edges=1.0, soften=0):
        """Adds a part. `colour`: an sRGB colour or fn(position, normal).
        `bind`: a bone name, a weight function (`weigh`), or (points,
        anchor, bones) for a spring chain. `detail`: the twin's edge
        length, about, for painted marks (metres); `edges`: how much its
        rounded edges catch the light; `soften`: smoothing steps that
        round the twin's facets off (hair)."""
        twin = obj.copy()
        twin.data = obj.data.copy()
        obj.users_collection[0].objects.link(twin)
        longest = max((obj.data.vertices[a].co - obj.data.vertices[b].co).length for a, b in obj.data.edge_keys)
        levels = max(0, min(5, math.ceil(math.log2(max(1.0, longest / detail)))))
        while levels > 1 and len(obj.data.polygons) * 4 ** levels > 60000:
            levels -= 1
        if levels:
            sub = twin.modifiers.new("Sub", "SUBSURF")
            sub.subdivision_type = "SIMPLE"
            sub.levels = levels
            common.apply_all_modifiers(twin)
        if soften:
            mod = twin.modifiers.new("Soften", "SMOOTH")
            mod.factor, mod.iterations = 0.5, soften
            common.apply_all_modifiers(twin)
        if callable(colour):
            common.color_by(twin, colour, smooth=smooth)
        else:
            common.set_color(twin, colour)
        if edges:
            light_edges(twin, edges)
        for part in (obj, twin):
            for poly in part.data.polygons:
                poly.material_index = 0
            part.data.materials.clear()
        if isinstance(bind, str):
            chibi.rigid(obj, bind)
        elif callable(bind):
            weigh(obj, bind)
        else:
            chibi.weight_along(obj, *bind)
        self.low.append(obj)
        self.high.append(twin)
        return obj

    def transform(self, matrix, start=0):
        """Moves the parts added since `start` (their weights stay)."""
        for obj in self.low[start:] + self.high[start:]:
            obj.data.transform(matrix)

    def join(self):
        """The game mesh; its painted twin waits for `paint`."""
        self.mesh = common.join(self.low, self.name)
        self.twin = common.join(self.high, self.name + "_high")
        self.twin.hide_render = True
        common.shade_smooth(self.mesh)
        mod = self.mesh.modifiers.new("Normals", "WEIGHTED_NORMAL")
        mod.keep_sharp = True
        mod.weight = 80
        common.apply_all_modifiers(self.mesh)
        return self.mesh

    def paint(self, graded=(1.3, 1.15, 0.88), **params):
        paint_bake.paint_direct(self.mesh, self.twin, name=self.name, cage_extrusion=0.004, max_ray_distance=0.009, edge_strength=0.0, ao_local=True,
                                **params)
        grade_material(self.mesh, *graded)
