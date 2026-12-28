"""The heroes' tool tiers (hero restyle, ticket 10): what each tier of
Leo's staff and Nela's slingshot adds to the tool they start with. The
wood is alive and grows: horns and leaves, then embers or a second fork,
then a flame or glow shard crystals.

    .venv-blender/bin/python art/characters/tool_tiers.py leo      # or nela

Writes game/assets/custom/<hero>_tiers.glb: a painted mesh "Tier<n>" per
tier, whole in itself (only the owned one shows), and "Tier<n>_Glow", its
unlit parts: vertex colours, and how far each point sways in the wind of
the flame in UV.x (shaders/tool_glow.gdshader). Everything is modelled in
the handslot.r frame like the tools (+X runs down the tool, +Y is
forward, -Z toward the hero) and left in the rig's rest pose, where the
game hangs it on the hand (ToolLook).
"""

import math
import os
import sys

import bpy  # noqa: I001 (before bmesh)
import bmesh
from mathutils import Vector, noise

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from lib import common  # noqa: E402
from characters import chibi, leo, nela, planar  # noqa: E402
from characters.planar import Kit, lock, lock_paint, roll, shade  # noqa: E402

ROPE, ROPE_LIGHT, ROPE_DARK = (0.8, 0.6, 0.36), (0.96, 0.8, 0.54), (0.45, 0.29, 0.17)
FIRE_LEAF = ((1.0, 0.62, 0.16), (0.88, 0.28, 0.08), (0.45, 0.08, 0.06))
# Unlit colours, from the base to the tip.
EMBER = ((1.0, 0.34, 0.05), (1.0, 0.5, 0.1), (1.0, 0.74, 0.28))
FLAME = ((1.0, 0.92, 0.52), (1.0, 0.7, 0.18), (1.0, 0.38, 0.06))
CORE = ((1.0, 0.95, 0.7), (1.0, 0.86, 0.42), (1.0, 0.66, 0.16))
CRYSTAL = ((0.1, 0.62, 0.5), (0.3, 0.95, 0.72), (0.82, 1.0, 0.92))


class Tier:
    """One tier's parts: painted ones and glowing ones."""

    def __init__(self, n):
        self.name = "Tier%d" % n
        self.kit = Kit(self.name)
        self.glow = []

    def add(self, obj, colour, **kw):
        self.kit.add(obj, colour, "hand.r", **kw)

    def shine(self, obj, colours, base, tip, sway=0.0):
        """An unlit part, coloured from `base` to `tip`."""
        base, axis = Vector(base), Vector(tip) - Vector(base)

        def along(p):
            return max(0.0, min(1.0, (p - base).dot(axis) / axis.length_squared))

        def colour(p, n):
            u = along(p)
            return common.lerp(colours[0], colours[1], u * 2) if u < 0.5 else common.lerp(colours[1], colours[2], u * 2 - 1)
        mesh = obj.data
        for layer in list(mesh.uv_layers):
            mesh.uv_layers.remove(layer)
        weight = mesh.uv_layers.new(name="Sway")
        for loop in mesh.loops:
            weight.data[loop.index].uv = (sway * along(mesh.vertices[loop.vertex_index].co) ** 1.5, 0.0)
        common.color_by(obj, colour, smooth=True)
        self.glow.append(obj)


def bark(root, tip, wood):
    """Bark from `root` (dark) to `tip` (light), with a grain."""
    dark, mid, light = wood
    root, axis = Vector(root), Vector(tip) - Vector(root)

    def colour(p, n):
        t = max(0.0, min(1.0, (p - root).dot(axis) / axis.length_squared))
        c = common.lerp(dark, mid, min(1.0, 0.35 + t * 1.6)) if t < 0.5 else common.lerp(mid, light, (t - 0.5) * 1.5)
        g = noise.noise(Vector((p.x * 9, p.y * 24, p.z * 24)))
        return common.lerp(c, dark if g > 0 else light, min(0.35, abs(g) * 0.7))
    return colour


def branch(tier, root, controls, r0, r1, wood, steps=8, sides=7):
    """A tapering branch; returns its tip."""
    path = chibi.sweep(Vector(root), [Vector(c) for c in controls], steps=steps)
    radii = [r0 + (r1 - r0) * (i / (len(path) - 1)) ** 1.2 for i in range(len(path))]
    up = (0, 0, 1) if abs((path[-1] - path[0]).normalized().z) < 0.8 else (0, 1, 0)
    tier.add(roll(path, radii, up, name="branch", sides=sides, flat=1.0), bark(path[0], path[-1], wood))
    return path[-1]


def leaf(tier, root, tip, width, face, colours=(leo.LEAF_LIGHT, leo.LEAF, leo.LEAF_DARK)):
    root, tip, face = Vector(root), Vector(tip), Vector(face)
    bow = face.normalized() * (tip - root).length * 0.18
    obj, pts = lock(root, [root.lerp(tip, 0.45) + bow, tip], width, face, thick=0.28, steps=7, blunt=0.15, name="leaf")
    tier.add(obj, lock_paint(pts, face, *colours, streaks=0.5))


def rope(tier, turns):
    """Turns of rope: (middle, radius) down the tool."""
    for middle, r in turns:
        w = 0.021
        ring = planar.planar([(middle + Vector((-w, 0, 0)), r * 0.93, r * 0.93, 2), (middle + Vector((-w * 0.4, 0, 0)), r, r, 2),
                              (middle + Vector((w * 0.4, 0, 0)), r, r, 2), (middle + Vector((w, 0, 0)), r * 0.93, r * 0.93, 2)],
                             (0, 1, 0), (0, 0, 1), "rope", sides=10, bevel=0.0)

        def twist(p, n, x=middle.x, y=middle.y, z=middle.z):
            a = math.atan2(p.z - z, p.y - y) / math.tau * 9 + (p.x - x) * 16
            return ROPE_DARK if a % 1.0 < 0.2 else common.lerp(ROPE, ROPE_LIGHT, max(0.0, n.y) * 0.8)
        tier.add(ring, twist)


def crystal(tier, root, direction, length, r):
    root, d = Vector(root), Vector(direction).normalized()
    side = d.orthogonal().normalized()
    obj = planar.planar([(root, r * 0.72, r * 0.72, 2), (root + d * length * 0.6, r, r, 2), (root + d * length, r * 0.1, r * 0.1, 2)],
                        side, d.cross(side), "crystal", sides=6, bevel=0.0)
    tier.shine(obj, CRYSTAL, root, root + d * length)


# ------------------------------------------------------------ Leo's staff


# The horns round the staff's head: (angle, 0 = forward and a quarter turn
# = away from him; size). The one toward his face stays small.
HORNS = ((1.35, 1.0), (2.75, 0.86), (-0.35, 0.72))


def leo_tier(n, rig):
    tier = Tier(n)
    down = chibi.idle_hand_height(rig)
    end = leo.staff_at(down, -leo.STAFF_TOP)[0]
    wood = (leo.WOOD_DARK, leo.WOOD, leo.WOOD_LIGHT)

    def at(up, out=0.0, angle=0.0):
        return end + Vector((-up, math.cos(angle) * out, math.sin(angle) * out))
    # 1: the root grows horns, bound on with rope. 3: they open for the flame.
    wide, tall = {1: (0.23, 0.36), 2: (0.27, 0.46), 3: (0.29, 0.46)}[n]
    for angle, size in HORNS:
        w, h = wide * (0.6 + 0.4 * size), tall * size
        curl = 0.5 if n < 3 else 1.12
        branch(tier, at(-0.1, 0.05, angle), [at(-0.05, w * 0.95, angle), at(h * 0.45, w * 1.2, angle), at(h, w * curl, angle)], 0.078 * (0.7 + 0.3 * size), 0.02, wood)
        if n > 1:                                                  # a thorn on each horn
            branch(tier, at(h * 0.2, w * 1.05, angle), [at(h * 0.26, w * 1.45, angle), at(h * 0.48, w * 1.7, angle)], 0.036, 0.011, wood, steps=5, sides=6)
    rope(tier, [(m, r * 1.12 + 0.02) for m, r in (leo.staff_at(down, x) for x in (-0.43, -0.468, -0.506, -0.544))])
    for x, angle, length in ((-0.46, 1.1, 0.25), (-0.52, 2.6, 0.22)):
        middle, r = leo.staff_at(down, x)
        d = Vector((-0.45, math.cos(angle), math.sin(angle))).normalized()
        leaf(tier, middle + d * r, middle + d * (r + length), 0.075, Vector((-0.8, 0, 0)) + d * 0.5)
    if n >= 2:
        # 2: an ember between the horns, and its heat in the wood's cracks.
        r = 0.15
        coal = planar.finish(chibi.ellipsoid(at(0.22), (r * 1.08, r, r), name="ember", segs=(9, 7)), 0.0)
        tier.shine(coal, EMBER, at(0.07), at(0.38))
        for k, angle in enumerate((0.4, 1.6, 3.0, 4.6)):
            points = []
            for i in range(5):
                x = -0.6 - 0.05 * i - 0.012 * k
                middle, r = leo.staff_at(down, x)
                a = angle + (0.28 if i % 2 else -0.1)
                points.append(middle + Vector((0, math.cos(a), math.sin(a))) * r * 1.09)
            tier.shine(roll(points, [0.007, 0.013, 0.015, 0.013, 0.007], (0, math.cos(angle), math.sin(angle)), name="crack", sides=5), EMBER, points[0], points[-1])
    if n == 3:
        # 3: a tall flame out of a crown of burning leaves.
        for angle, length in ((0.5, 0.2), (1.9, 0.27), (3.3, 0.22), (4.7, 0.13)):
            leaf(tier, at(0.02, 0.09, angle), at(0.13, 0.09 + length, angle), 0.07, at(1, -0.4, angle) - end, FIRE_LEAF)
        flame(tier, at, 0.08, 0.68, 0.125, 0.0, 0.6, FLAME)
        flame(tier, at, 0.09, 0.4, 0.09, 0.06, 0.3, CORE)
        for angle, height, out in ((1.3, 0.42, 0.13), (2.9, 0.5, 0.12), (4.6, 0.34, 0.09), (0.1, 0.36, 0.12)):
            flame(tier, at, 0.07, height, 0.07, out, angle, FLAME)
    return tier


def flame(tier, at, base, height, width, out, angle, colours, rings=11, sides=8):
    """A tongue of fire: a teardrop that leans `out` and flicks its thin
    tip the other way."""
    side = Vector((0, -math.sin(angle), math.cos(angle)))
    bm = bmesh.new()
    loops = []
    for i in range(rings):
        u = i / (rings - 1)
        lean = out * (0.4 + 0.9 * math.sin(min(1.0, u * 1.25) * math.pi / 2)) + 0.03 * math.sin(u * 5.0)
        middle = at(base + height * u, lean, angle) + side * 0.1 * width / 0.125 * math.sin(u * 4.4) * u
        if i in (0, rings - 1):
            loops.append([bm.verts.new(middle)])
            continue
        r = width * math.sin(math.pi * u ** 0.55) ** 0.9
        loops.append([bm.verts.new(middle + Vector((0, math.cos(a), math.sin(a))) * r) for a in (k / sides * math.tau for k in range(sides))])
    for a, b in zip(loops, loops[1:]):
        for k in range(sides):
            ring = [a[k % len(a)], a[(k + 1) % len(a)], b[(k + 1) % len(b)], b[k % len(b)]]
            bm.faces.new(list(dict.fromkeys(ring)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    root, tip = loops[0][0].co.copy(), loops[-1][0].co.copy()
    tier.shine(common.mesh_object("flame", bm), colours, root, tip, sway=1.0)


# -------------------------------------------------------- Nela's slingshot


def nela_tier(n, rig):
    tier = Tier(n)
    wood = (nela.WOOD_DARK, nela.WOOD, nela.WOOD_LIGHT)
    tips = [Vector((-nela.FORK, 0, s * nela.SPREAD)) for s in (-1, 1)]
    for s, tip in zip((-1, 1), tips):
        # 1: the prongs grow on and curl like young ferns, with a leaf each.
        def at(up, out, forward=0.0):
            return tip + Vector((-up, forward, s * out))
        k = 1.0 if s > 0 else 0.8                                   # smaller beside her chest
        branch(tier, at(-0.05, 0), [at(0.11 * k, -0.005), at(0.26 * k, 0.05 * k), at(0.26 * k, 0.2 * k), at(0.13 * k, 0.2 * k)], 0.056, 0.02, wood, steps=9)
        leaf(tier, at(-0.13, 0.03), at(0.0, 0.26 * k), 0.07, (-0.6, 0.6, 0))
    rope(tier, [(Vector((x, 0, 0)), r) for x, r in ((-0.225, 0.074), (-0.262, 0.084))])
    if n >= 2:
        # 2: a second, wider fork in front, with its own band.
        ends = []
        for s in (-1, 1):
            k = 2.15 if s > 0 else 1.75
            wide = s * nela.SPREAD * k
            end = branch(tier, (-0.19, 0.03, s * 0.02), [(-0.24, 0.09, wide * 0.6), (-0.33, 0.12, wide * 1.02), (-nela.FORK + 0.06, 0.12, wide)], 0.046, 0.034, wood)
            tie = end + Vector((0.045, 0, 0))
            tier.add(planar.planar([(tie + Vector((-0.022, 0, 0)), 0.048, 0.048, 2), (tie + Vector((0.022, 0, 0)), 0.048, 0.048, 2)], (0, 1, 0), (0, 0, 1),
                                   "tie", sides=8, bevel=0.006), shade(nela.BAND_LIGHT, nela.BAND, nela.BAND_DARK, -0.05, 0.12, 1))
            ends.append(tie)
        a, b = ends
        path = chibi.sweep(a + Vector((0, 0.045, 0)), [a + Vector((0.05, 0.07, 0.12)), b + Vector((0.05, 0.07, -0.12)), b + Vector((0, 0.045, 0))], steps=9)
        band = roll(path, [0.022 if n == 2 else 0.026] * len(path), (1, 0, 0), name="band", sides=6, flat=0.8)
        if n == 2:
            tier.add(band, common.lerp(nela.BAND, nela.BAND_LIGHT, 0.4))
        else:
            tier.shine(band, (CRYSTAL[1], CRYSTAL[1], CRYSTAL[1]), path[0], path[-1])
    if n == 3:
        # 3: glow shards grow out of every tip and the fork.
        for s, tip in zip((-1, 1), tips):
            crystal(tier, tip + Vector((-0.02, 0.03, -s * 0.01)), (-1, 0.12, -s * 0.12), 0.25, 0.05)
            crystal(tier, tip + Vector((0.0, 0.04, -s * 0.03)), (-0.8, 0.35, -s * 0.6), 0.14, 0.034)
        for s, end in zip((-1, 1), ends):
            crystal(tier, end + Vector((-0.06, 0, 0)), (-1, 0.1, s * 0.3), 0.2, 0.043)
            crystal(tier, end + Vector((-0.05, 0.02, 0)), (-0.7, 0.5, s * 0.7), 0.12, 0.03)
        crystal(tier, (-0.25, 0.07, 0), (-0.75, 1, 0.1), 0.16, 0.042)
        crystal(tier, (-0.235, 0.07, 0.03), (-0.2, 1, 0.7), 0.1, 0.028)
    return tier


# ------------------------------------------------------------------ build


def build(hero):
    """Bakes and writes one hero's tiers."""
    rig = chibi.load_rig()
    {"leo": leo, "nela": nela}[hero].PROP.stretch_rig(rig)
    to_rest = chibi.bone_frame(rig, "handslot.r")
    tiers = [{"leo": leo_tier, "nela": nela_tier}[hero](n, rig) for n in (1, 2, 3)]
    out = []
    for tier in tiers:
        tier.kit.transform(to_rest)
        mesh = tier.kit.join()
        out.append(mesh)
        if tier.glow:
            shining = common.join(tier.glow, tier.name + "_Glow")
            shining.data.transform(to_rest)
            common.shade_smooth(shining)
            chibi.quick_material(shining)
            shining.data.materials[0].name = "tool_glow"
            out.append(shining)
    for obj in out:
        obj.vertex_groups.clear()
        obj.hide_render = True
    for tier in tiers:
        tier.kit.mesh.hide_render = False
        tier.kit.paint(size=512, ao_distance=0.12, ao_strength=0.6, noise_scale=6.0, stroke_strength=0.1, light=(1.16, 1.07, 0.94),
                       shadow=(0.42, 0.34, 0.62), foot_darken=0.0, key_light=(-0.45, -0.6, 0.8), key_strength=0.5, cavity=0.3,
                       curvature_tint=((0.72, 0.52, 0.55), (1.12, 1.1, 1.1), 0.7))
        tier.kit.mesh.hide_render = True
    for obj in out:
        obj.hide_render = False
        print("%s %s: %d tris" % (hero, obj.name, common.triangle_count([obj])))
    path = os.path.join(common.OUT_DIR, hero + "_tiers.glb")
    common.select_only(out)
    # Vertex colours too: the glowing parts have nothing else.
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_vertex_color="ACTIVE",
                              export_image_format="WEBP", export_all_vertex_colors=False)


if __name__ == "__main__":
    build(sys.argv[1])
