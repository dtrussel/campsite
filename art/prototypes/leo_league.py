"""PROTOTYPE, throwaway (.scratch/hero-restyle, ticket 01): three rough
Leos in the League-champion look, to pick proportions and gear sizes.
Not part of the art build and never written into game/.

    VARIANT=a|b|c [DRAFT=1] .venv-blender/bin/python art/prototypes/leo_league.py <out_dir>

Writes <out_dir>/leo_<variant>.glb (on the real rig, with his real clips)
and Cycles previews. DRAFT=1 skips the bake and the export.

Unlike leo.py, everything is modelled in the final, stretched space, so
a limb's thickness does not depend on its length, and forms are planar
lofts with bevelled edges instead of voxel-fused ellipsoids."""

import math
import os
import sys

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

OUT = os.path.abspath(sys.argv[1])
os.environ["ART_PREVIEW_DIR"] = OUT
from lib import common, paint_bake, preview  # noqa: E402
from characters import chibi, face_paint, head_loft, hero_clips  # noqa: E402

common.PREVIEW_DIR = OUT
KEY = os.environ.get("VARIANT", "a")
DRAFT = bool(os.environ.get("DRAFT"))

VARIANTS = {
    # A, the all-rounder: about 3.6 heads.
    "a": dict(legs=1.38, spine=1.08, arms=1.12, head=1.27, limb=1.0, hand=1.5, boot=1.42, torso=1.0,
              pack=(0.66, 0.36, 0.66), pack_z=0.02, roll=(0.96, 0.135), roll_z=-0.03, roll_back=0.06, stick="staff"),
    # B, the scout: about 4 heads, long legs, light pack, a very long staff.
    # The bedroll is slung slantwise, its end up behind his left shoulder.
    "b": dict(legs=1.9, spine=1.08, arms=1.24, head=1.12, limb=0.88, hand=1.5, boot=1.5, torso=0.86,
              pack=(0.44, 0.24, 0.42), pack_z=0.06, roll=(1.0, 0.115), roll_z=-0.16, roll_back=0.2, slant=-42, stick="crook"),
    # C, the little tank: about 3.1 heads, gear bigger than he is.
    "c": dict(legs=1.0, spine=1.0, arms=1.0, head=1.42, limb=1.12, hand=1.72, boot=1.5, torso=1.08,
              pack=(0.8, 0.44, 0.78), pack_z=0.02, roll=(1.12, 0.17), roll_z=-0.05, roll_back=0.25, stick="club"),
}
V = VARIANTS[KEY]
PROP = chibi.Proportions(legs=V["legs"], spine=V["spine"], arms=V["arms"])

SKIN, SKIN_SHADE = (1.0, 0.73, 0.54), (0.82, 0.42, 0.32)
HAIR_TIP, HAIR, HAIR_ROOT = (1.0, 0.9, 0.5), (0.98, 0.7, 0.24), (0.6, 0.31, 0.09)
TEE, TEE_LIGHT, TEE_DARK = (0.22, 0.55, 0.96), (0.5, 0.8, 1.0), (0.12, 0.27, 0.66)
SHORTS, SHORTS_LIGHT, SHORTS_DARK = (0.06, 0.47, 0.5), (0.2, 0.68, 0.64), (0.03, 0.24, 0.32)
CAP, CAP_LIGHT, CAP_DARK = (0.12, 0.17, 0.42), (0.27, 0.36, 0.72), (0.06, 0.08, 0.22)
CREAM, GOLD, GOLD_DARK = (0.98, 0.92, 0.74), (0.98, 0.74, 0.26), (0.62, 0.36, 0.1)
LEATHER, LEATHER_LIGHT, LEATHER_DARK = (0.52, 0.27, 0.12), (0.76, 0.45, 0.2), (0.28, 0.13, 0.07)
PACK, PACK_LIGHT, PACK_DARK = (0.4, 0.45, 0.18), (0.6, 0.63, 0.28), (0.21, 0.25, 0.11)
ROLL, ROLL_LIGHT = (0.86, 0.27, 0.16), (1.0, 0.5, 0.26)
WOOD, WOOD_LIGHT, WOOD_DARK = (0.5, 0.29, 0.14), (0.82, 0.57, 0.3), (0.26, 0.13, 0.07)
SOCK = (0.95, 0.9, 0.78)
LEAF = (0.46, 0.76, 0.2)

F, U = Vector((0, -1, 0)), Vector((0, 0, 1))


def Z(z):
    return PROP.z(z)


def AX(x):
    """Distance out along the arm (rest space) -> final space."""
    return abs(PROP.x(x, 1.1))


SHOULDER_Z = Z(1.107)
NECK_Z = Z(1.22)


def shade(light, mid, dark, lo, hi, power=1.0):
    """Painted gradient from `dark` at height lo to `light` at hi."""
    def fn(p, n):
        t = max(0.0, min(1.0, (p.z - lo) / (hi - lo))) ** power
        return common.lerp(dark, mid, t * 2) if t < 0.5 else common.lerp(mid, light, t * 2 - 1)
    return fn


def planar(sections, right, fwd, name, sides=8, bevel=0.012, dense=2, turn=0.5):
    """The kit's basic form: polygon sections lofted into flat planes, the
    edges bevelled. sections: (centre, half width along `right`, half
    depth along `fwd`[, squareness]). `turn` spins the polygon (0.5: a
    flat faces forward)."""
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
    return harden(common.mesh_object(name, bm), bevel, dense)


def harden(obj, bevel, dense=0, angle=16):
    if dense:
        # Plain subdivision for painted gradients; the planes stay flat.
        sub = obj.modifiers.new("Sub", "SUBSURF")
        sub.subdivision_type = "SIMPLE"
        sub.levels = dense
    if bevel:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(angle)
    common.apply_all_modifiers(obj)
    common.shade_smooth(obj, auto_angle=30)
    common.apply_all_modifiers(obj)
    return obj


def slab(size, centre, taper=(1.0, 1.0), bevel=0.03, name="slab", rot=None, dense=2):
    """A box, tapered at the top (x, y), bevelled."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        t = v.co.z + 0.5
        v.co.x *= size[0] * (1 + (taper[0] - 1) * t)
        v.co.y *= size[1] * (1 + (taper[1] - 1) * t)
        v.co.z *= size[2]
    obj = common.mesh_object(name, bm)
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = bevel
    mod.segments = 2
    harden(obj, 0, dense)
    obj.data.transform(Matrix.Translation(Vector(centre)) @ (rot or Matrix.Identity(4)))
    return obj


def shard(root, controls, width, up, thick=0.5, steps=6, colours=None, name="shard"):
    """A big hair spike: a ridge down its top, sharp edges, a point."""
    pts = chibi.sweep(root, controls, steps=steps)
    up = Vector(up).normalized()
    bm = bmesh.new()
    rings = []
    for i, p in enumerate(pts):
        u = i / (steps - 1)
        t = (pts[min(steps - 1, i + 1)] - pts[max(0, i - 1)]).normalized()
        b = t.cross(up).normalized()
        n = b.cross(t).normalized()
        if i == steps - 1:
            rings.append([bm.verts.new(p)])
            continue
        w = width * (0.72 + 1.1 * u) * (1 - u ** 1.7) if u < 0.4 else width * 1.16 * (1 - ((u - 0.4) / 0.6) ** 1.4 * 0.98)
        h = w * thick
        rings.append([bm.verts.new(p + o) for o in (b * w, b * w * 0.3 + n * h, -b * w * 0.3 + n * h, -b * w, -n * h * 0.5)])
    for a, c in zip(rings, rings[1:]):
        for k in range(5):
            if len(c) == 1:
                bm.faces.new((a[k], a[(k + 1) % 5], c[0]))
            else:
                bm.faces.new((a[k], a[(k + 1) % 5], c[(k + 1) % 5], c[k]))
    bm.faces.new(list(reversed(rings[0])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = harden(common.mesh_object(name, bm), 0.006, 1)
    tip, mid, dark = colours or (HAIR_TIP, HAIR, HAIR_ROOT)
    root, length = Vector(root), sum((b - a).length for a, b in zip(pts, pts[1:]))

    def colour(p, n):
        t = min(1.0, (p - root).length / length * 1.15)
        c = common.lerp(dark, mid, min(1.0, t * 2.2)) if t < 0.45 else common.lerp(mid, tip, (t - 0.45) / 0.55)
        return c
    common.color_by(obj, colour)
    return obj


def weigh(obj, fn):
    """Skin weights by position: fn(world pos) -> {bone: weight}."""
    groups = {}
    for v in obj.data.vertices:
        for bone, w in fn(v.co).items():
            if w > 0.001:
                if bone not in groups:
                    groups[bone] = obj.vertex_groups.new(name=bone)
                groups[bone].add([v.index], w, "REPLACE")
    return obj


def ramp(v, at, half):
    t = max(0.0, min(1.0, (v - at + half) / (2 * half)))
    return t * t * (3 - 2 * t)


def arm_weights(p):
    s, ax = ("l" if p.x > 0 else "r"), abs(p.x)
    out, low = ramp(ax, AX(0.21), 0.07), ramp(ax, AX(0.45), 0.05)
    hand = ramp(ax, AX(0.76), 0.02)
    return {"chest": 1 - out, "upperarm." + s: out * (1 - low), "lowerarm." + s: out * low * (1 - hand),
            "hand." + s: hand}


def leg_weights(p):
    s = "l" if p.x > 0 else "r"
    thigh, shin = 1 - ramp(p.z, Z(0.52), 0.08), 1 - ramp(p.z, Z(0.292), 0.06)
    return {"hips": 1 - thigh, "upperleg." + s: thigh * (1 - shin), "lowerleg." + s: thigh * shin}


def torso_weights(p):
    a, b = ramp(p.z, Z(0.62), 0.08), ramp(p.z, Z(0.9), 0.1)
    return {"hips": 1 - a, "spine": a * (1 - b), "chest": a * b}


# ---------------------------------------------------------------- body

def body():
    """Returns [(object, bone or None when it is weighted already)]."""
    out = []
    k, T = V["limb"], V["torso"]
    X = Vector((1, 0, 0))
    # Neck.
    neck = planar([((0, 0.01, NECK_Z - 0.12), 0.085, 0.08, 2), ((0, 0.0, NECK_Z + 0.1), 0.08, 0.075, 2)], X, F, "neck")
    common.color_by(neck, shade(SKIN, SKIN_SHADE, SKIN_SHADE, NECK_Z - 0.05, NECK_Z + 0.4))
    out.append((neck, "chest"))
    # Tee: a boxy, slightly flared kid's shirt, broad planes front and back.
    hem, top = Z(0.55), NECK_Z
    h = top - hem
    tee = planar([((0, -0.01, hem), 0.265 * T, 0.215 * T, 3.0), ((0, -0.005, hem + 0.1 * h), 0.262 * T, 0.213 * T, 3.0),
                  ((0, 0, hem + 0.36 * h), 0.225 * T, 0.186 * T, 2.8), ((0, -0.012, hem + 0.66 * h), 0.268 * T, 0.205 * T, 3.0),
                  ((0, 0.0, hem + 0.86 * h), 0.25 * T, 0.17 * T, 2.8), ((0, 0.01, top), 0.125, 0.11, 2.2)],
                 X, F, "tee", dense=5, bevel=0.018)
    ez, er = hem + 0.52 * h, 0.105 * T

    def tee_colour(p, n):
        c = shade(TEE_LIGHT, TEE, TEE_DARK, hem - 0.12 * h, top + 0.08)(p, n)
        if p.z < hem + 0.055:
            c = common.lerp(c, TEE_DARK, 0.75)
        if n.y < -0.2:
            u, w = p.x / er, (p.z - ez) / er
            # A bold pine in a cream round: one shape, readable small.
            if u * u + w * w < 1.0:
                tree = any(lo <= w <= hi and abs(u) < half * (hi - w) / (hi - lo)
                           for lo, hi, half in ((-0.5, 0.15, 0.62), (-0.1, 0.5, 0.5), (0.25, 0.82, 0.36)))
                trunk = -0.75 < w < -0.45 and abs(u) < 0.12
                c = (0.1, 0.4, 0.3) if tree else LEATHER if trunk else CREAM
        return c
    common.color_by(tee, tee_colour)
    out.append((weigh(tee, torso_weights), None))
    for s in (-1, 1):
        S = Vector((s, 0, 0))
        side = "l" if s > 0 else "r"

        def along(x, z=0.0, y=0.0):
            return Vector((s * AX(x), y, SHOULDER_Z + z))
        # Sleeve: a wide flared cone, its cuff a thick band.
        cuff = 0.41
        sleeve = planar([(along(0.12, 0.0), 0.12, 0.11), (along(0.24, 0.012), 0.142 * k, 0.142 * k),
                         (along(cuff - 0.035), 0.148 * k, 0.15 * k), (along(cuff), 0.15 * k, 0.152 * k)], F, U, "sleeve",
                        dense=2, bevel=0.016)
        edge = AX(cuff - 0.045)
        common.color_by(sleeve, lambda p, n: common.lerp(TEE_DARK, TEE, 0.25) if abs(p.x) > edge else
                        shade(TEE_LIGHT, TEE, TEE_DARK, SHOULDER_Z - 0.17, SHOULDER_Z + 0.16)(p, n))
        out.append((weigh(sleeve, arm_weights), None))
        # Arm: slim above the elbow, a strong forearm (League gives the
        # weight to the ends of the limbs), a leather bracer at the wrist.
        arm = planar([(along(0.27), 0.07 * k, 0.07 * k), (along(0.4), 0.064 * k, 0.066 * k), (along(0.45), 0.062 * k, 0.062 * k),
                      (along(0.53, 0.0, 0.004), 0.084 * k, 0.078 * k), (along(0.64), 0.08 * k, 0.072 * k),
                      (along(0.78), 0.066 * k, 0.058 * k)], F, U, "arm", dense=2)
        common.color_by(arm, shade(SKIN, SKIN, SKIN_SHADE, SHOULDER_Z - 0.09, SHOULDER_Z + 0.06))
        out.append((weigh(arm, arm_weights), None))
        band = planar([(along(0.64), 0.09 * k, 0.08 * k), (along(0.67), 0.097 * k, 0.087 * k), (along(0.75), 0.097 * k, 0.087 * k),
                       (along(0.78), 0.086 * k, 0.076 * k)], F, U, "bracer", dense=1)
        common.color_by(band, shade(LEATHER_LIGHT, LEATHER, LEATHER_DARK, SHOULDER_Z - 0.1, SHOULDER_Z + 0.09))
        out.append((band, "lowerarm." + side))
        hand = chibi.sculpted_hand(s, SKIN, SKIN_SHADE, size=V["hand"])
        for v in hand.data.vertices:            # chunkier than the kit's flat palm
            v.co.z = 1.107 + (v.co.z - 1.107) * 1.35
            v.co.y *= 1.12
        hand.data.transform(Matrix.Translation((s * (AX(0.77) - 0.77 - 0.01), 0, SHOULDER_Z - 1.107)))
        out.append((hand, "hand." + side))
        # Leg: skin only shows between shorts and sock.
        lx = 0.17
        knee, hip = Z(0.292), Z(0.52)
        leg = planar([((s * lx, 0, 0.16), 0.066 * k, 0.07 * k), ((s * lx, 0.012, 0.16 + (knee - 0.16) * 0.55), 0.083 * k, 0.092 * k),
                      ((s * lx, -0.004, knee), 0.074 * k, 0.08 * k), ((s * lx, 0, knee + (hip - knee) * 0.4), 0.092 * k, 0.095 * k),
                      ((s * lx * 0.9, 0, hip), 0.1 * k, 0.1 * k)], X, F, "leg", dense=2)
        common.color_by(leg, shade(SKIN, SKIN, SKIN_SHADE, 0.1, hip))
        out.append((weigh(leg, leg_weights), None))
        # Shorts leg: a stiff flared trapezoid, a thick turned-up cuff.
        lo = knee + 0.03
        short = planar([((s * 0.182, -0.005, lo), 0.158 * k, 0.17 * k, 3.2), ((s * 0.18, -0.005, lo + 0.075), 0.155 * k, 0.167 * k, 3.2),
                        ((s * 0.178, -0.003, lo + 0.08), 0.14 * k, 0.152 * k, 3.0),
                        ((s * 0.135 * T, 0, hip), 0.13 * T, 0.16 * T, 2.8), ((s * 0.09 * T, 0, hip + 0.05), 0.12 * T, 0.14 * T, 2.6)], X, F, "shorts",
                       dense=2, bevel=0.014)
        common.color_by(short, lambda p, n: common.lerp(SHORTS_LIGHT, CREAM, 0.15) if p.z < lo + 0.076 else
                        shade(SHORTS_LIGHT, SHORTS, SHORTS_DARK, lo, hip + 0.18)(p, n))
        out.append((weigh(short, leg_weights), None))
        # Sock roll and a big hiking boot with a pale sole and red laces.
        B = V["boot"]
        sock = planar([((s * lx, 0.01, 0.19 * B * 0.85), 0.085 * k, 0.09 * k), ((s * lx, 0.01, 0.215 * B * 0.85), 0.108 * k, 0.114 * k),
                       ((s * lx, 0.01, 0.255 * B * 0.85), 0.108 * k, 0.114 * k), ((s * lx, 0.01, 0.275 * B * 0.85), 0.085 * k, 0.09 * k)],
                      X, F, "sock", dense=1)
        common.set_color(sock, SOCK)
        out.append((sock, "lowerleg." + side))
        out += [(part, "foot." + side) for part in boot(s, B)]
    seat = planar([((0, 0, Z(0.46)), 0.2, 0.15), ((0, 0, Z(0.52)), 0.235 * T, 0.182 * T), ((0, 0, Z(0.6)), 0.24 * T, 0.19 * T)], X, F, "seat")
    common.color_by(seat, shade(SHORTS_LIGHT, SHORTS, SHORTS_DARK, Z(0.42), Z(0.75)))
    out.append((seat, "hips"))
    return out


def boot(s, k):
    """A planar hiking boot: one wedge-shaped upper, a toe cap, a thick
    sole and three fat laces."""
    X = Vector((s * 0.17, 0, 0))
    h = 0.85 * k
    parts = []
    # Lofted front to back.
    upper = planar([((X.x, -0.21 * k, 0.062 * h), 0.05 * k, 0.03 * h), ((X.x, -0.165 * k, 0.075 * h), 0.083 * k, 0.052 * h),
                    ((X.x, -0.09 * k, 0.09 * h), 0.09 * k, 0.07 * h), ((X.x, -0.03 * k, 0.12 * h), 0.083 * k, 0.1 * h),
                    ((X.x, 0.06 * k, 0.12 * h), 0.08 * k, 0.1 * h), ((X.x, 0.105 * k, 0.1 * h), 0.06 * k, 0.075 * h)],
                   (1, 0, 0), U, "upper", dense=2, bevel=0.012)
    common.color_by(upper, lambda p, n: common.lerp(LEATHER_DARK, LEATHER, 0.3) if p.y < -0.15 * k or p.y > 0.07 * k else
                    shade(LEATHER_LIGHT, LEATHER, LEATHER_DARK, 0.0, 0.28 * h)(p, n))
    parts.append(upper)
    collar = planar([((X.x, 0.012, 0.19 * h), 0.085 * k, 0.09 * k), ((X.x, 0.012, 0.205 * h), 0.086 * k, 0.092 * k),
                     ((X.x, 0.012, 0.225 * h), 0.086 * k, 0.092 * k), ((X.x, 0.012, 0.236 * h), 0.076 * k, 0.082 * k)], (1, 0, 0), F, "collar", dense=1)
    common.set_color(collar, LEATHER_LIGHT)
    parts.append(collar)
    sole = chibi.sole_slab(X.x, -0.052 * k, 0.1 * k, 0.178 * k, 0.05 * h, 0.026 * h, bevel=0.012, segments=16)
    for v in sole.data.vertices:
        v.co.z += 0.03 * k * max(0.0, (-v.co.y - 0.13 * k) / (0.1 * k)) ** 2
    common.color_by(sole, lambda p, n: common.lerp(CREAM, LEATHER, 0.35), smooth=False)
    parts.append(sole)
    for i in range(3):
        lace = slab((0.095 * k, 0.026 * k, 0.022 * k), (X.x, (-0.135 + 0.04 * i) * k, (0.148 + 0.03 * i) * h), bevel=0.007,
                    rot=Matrix.Rotation(-0.6, 4, "X"), dense=0)
        common.set_color(lace, (0.9, 0.24, 0.14))
        parts.append(lace)
    return parts


# ----------------------------------------------------------------- head

HEAD = chibi.HeadFrame((0, -0.02, 1.49), (0.232, 0.235, 0.225))
LOFT = head_loft.HeadLoft(
    # Big round cranium, full cheeks low on the face, a short firm jaw.
    sections=((0.228, 0.02, -0.02, 0.02, 2.0, 2.0), (0.215, 0.1, -0.1, 0.115, 2.0, 2.0), (0.185, 0.165, -0.16, 0.18, 2.05, 2.05),
              (0.13, 0.21, -0.2, 0.222, 2.2, 2.1), (0.08, 0.226, -0.222, 0.234, 2.35, 2.15), (0.03, 0.23, -0.232, 0.232, 2.5, 2.2),
              (-0.03, 0.233, -0.234, 0.215, 2.6, 2.25), (-0.08, 0.235, -0.234, 0.195, 2.6, 2.3), (-0.125, 0.217, -0.234, 0.17, 2.6, 2.3),
              (-0.165, 0.182, -0.23, 0.14, 2.8, 2.35), (-0.195, 0.138, -0.22, 0.1, 2.9, 2.3), (-0.215, 0.08, -0.19, 0.06, 2.5, 2.2),
              (-0.228, 0.03, -0.14, 0.03, 2.2, 2.1)),
    nose_top=-0.055, nose_tip_z=-0.093, nose_base_z=-0.107, nose_h=0.026, nose_bridge_h=0.003, nose_w=(0.006, 0.014),
    nose_side=0.017, alae=0.0, cheek=0.008, cheek_pos=(0.13, -0.095), eye_inset=0.006, eye_plate=(1.1, 1.3), brow_shelf=0.009)
FACE = face_paint.FaceLayout(
    size=0.3, eye_x=0.098, eye_z=-0.028, eye_w=0.058, eye_h=0.044, eye_tilt=0.06, lid=0.24, iris_r=0.036, look=(0.004, 0.0),
    iris=(0.3, 0.78, 1.0), iris_dark=(0.02, 0.18, 0.5), lash=(0.2, 0.09, 0.05), lash_width=0.011, wing=0.002, lower_lash=0.12,
    eyeshadow_alpha=0.0, socket=(0.84, 0.46, 0.36), socket_alpha=0.45, lid_fold=0.4, nose_shadow=0.35, nostril_alpha=0.3,
    # Brows: thick, low at the nose; one cocked higher.
    brows=((0.03, 0.34, 0.022, 0.012), (0.018, 0.3, 0.022, 0.008)), brow_len=0.068, brow_colour=(0.62, 0.32, 0.08), brow_alpha=1.0,
    nose_z=-0.1, nose_w=0.017, mouth_z=-0.152, mouth_w=0.062, smile=5.0, smirk=0.24, open_mouth=0.018, lip_upper=0.004,
    lip_lower=0.007, lip_colour=(0.86, 0.44, 0.36), lip_dark=(0.42, 0.13, 0.1), tongue=(0.85, 0.36, 0.34), chin_z=-0.215,
    skin_shadow=(0.78, 0.38, 0.28), light_colour=(1.0, 0.9, 0.74), blush=(1.0, 0.42, 0.32), blush_alpha=0.5, blush_pos=(0.14, -0.1),
    contour=0.2, plane_light=1.0, face_half_w=0.215, catch2=0.8, flush_alpha=0.35, freckle_colour=(0.7, 0.33, 0.18),
    # Few and big enough to read: three a side.
    freckles=[(s * x, z) for s in (-1, 1) for x, z in ((0.1, -0.092), (0.125, -0.1), (0.108, -0.114))])


def head():
    """(the head with its ears, the hair and cap), scaled about the neck."""
    png = os.path.join(OUT, "leo_%s_face.png" % KEY)
    face_paint.paint_face(FACE, png)
    skull = head_loft.build_head(HEAD, FACE, LOFT, SKIN, SKIN_SHADE, SKIN_SHADE)
    chibi.face_uv(skull, HEAD, FACE)
    ears = [head_loft.ear(HEAD, s, yaw=1.5, pitch=-0.18, size=1.45, tilt=0.6, out=0.0, colour=SKIN, shade=SKIN_SHADE) for s in (-1, 1)]
    for ear in ears:
        chibi.no_face_uv(ear)
    skull = common.join([skull] + ears, "Leo_Head")
    hair = common.join(hair_and_cap(), "Leo_Hair")
    pivot = Vector((0, 0, 1.24))
    grow = Matrix.Translation(Vector((0, 0, NECK_Z + 0.02))) @ Matrix.Scale(V["head"], 4) @ Matrix.Translation(-pivot)
    for obj in (skull, hair):
        obj.data.transform(grow)
    return skull, hair, png, grow


def hair_and_cap():
    c, r = HEAD.c, HEAD.r
    parts = []
    cc = c + Vector((0, 0.015, 0.03))
    cr = Vector((r.x + 0.045, r.y + 0.045, r.z + 0.035))
    slope, bz = 0.2, c.z + 0.055

    def band_z(y):
        return bz - slope * (y - c.y)
    # Crown: six domed panels, cut along a band that rises to the front.
    dome = chibi.ellipsoid(cc, cr, name="cap", segs=(48, 24))
    for v in dome.data.vertices:
        rel = v.co - cc
        a = math.atan2(rel.x, rel.y)
        seam = abs(((a / (math.tau / 6)) % 1.0) - 0.5) * 2          # 1 on a seam
        k = 1 - 0.045 * max(0.0, seam - 0.7) / 0.3
        v.co = cc + Vector((rel.x * k, rel.y * k, rel.z * (1.0 if rel.y < 0 else 0.97)))
    bm = bmesh.new()
    bm.from_mesh(dome.data)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, c.y, bz), plane_no=Vector((0, slope, 1)).normalized(),
                           clear_inner=True)
    # The snapback opening over his forehead, where the fringe bursts out.
    hole = [f for f in bm.faces if (q := f.calc_center_median()).y < c.y - 0.1
            and (q.x / 0.12) ** 2 + ((q.z - band_z(q.y) - 0.01) / 0.105) ** 2 < 1]
    bmesh.ops.delete(bm, geom=hole, context="FACES")
    bm.to_mesh(dome.data)
    bm.free()
    mod = dome.modifiers.new("Solid", "SOLIDIFY")
    mod.thickness = 0.03
    common.apply_all_modifiers(dome)
    common.shade_smooth(dome, auto_angle=40)
    common.apply_all_modifiers(dome)
    common.color_by(dome, shade(CAP_LIGHT, CAP, CAP_DARK, bz - 0.05, cc.z + cr.z + 0.02))
    parts.append(dome)
    button = chibi.ellipsoid(cc + Vector((0, 0, cr.z)), (0.034, 0.034, 0.022), name="button", segs=(8, 6))
    common.set_color(button, GOLD)
    parts.append(button)
    # A fat gold-edged band all round; across the opening it is the strap.
    ring = chibi.hem_ring((0, 0, 0), (cr.x - 0.004, cr.y - 0.004), 0.019, name="band", segs=(40, 6))
    ring.data.transform(Matrix.Translation((cc.x, cc.y, band_z(cc.y) + 0.008)) @ Matrix.Rotation(-math.atan(slope), 4, "X"))
    common.set_color(ring, CAP_DARK)
    parts.append(ring)
    # The brim: long, thick and kicked up behind, off to his left.
    brim = chibi.ellipsoid((0, 0, 0), (0.2, 0.19, 0.02), name="brim", segs=(20, 8))
    for v in brim.data.vertices:
        v.co.z -= v.co.x ** 2 * 1.9
    brim.data.transform(Matrix.Translation(Vector((0.07, c.y + cr.y - 0.03, band_z(c.y + cr.y) + 0.02))) @ Matrix.Rotation(-0.3, 4, "Z")
                        @ Matrix.Rotation(math.radians(34), 4, "X") @ Matrix.Translation((0, 0.1, 0)))
    common.color_by(brim, lambda p, n: ROLL if n.z < -0.25 else CAP_LIGHT if n.z > 0.75 else CAP)
    parts.append(brim)
    # Close hair at the temples and nape, under the shards.
    shell = chibi.ellipsoid(c + Vector((0, 0.03, 0.0)), (r.x + 0.012, r.y + 0.006, r.z), name="shell", segs=(24, 16))
    bm = bmesh.new()
    bm.from_mesh(shell.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y < c.y - 0.03 or v.co.z < c.z - 0.12], context="VERTS")
    bm.to_mesh(shell.data)
    bm.free()
    common.set_color(shell, HAIR_ROOT)
    parts.append(shell)

    # Hair: a dozen big shards instead of strands. The fringe sweeps up
    # and to his right in one rhythm: big, medium, small.
    def P3(x, y, z):
        return c + Vector((x, y, z))
    fringe = (((0.05, -0.2, 0.145), (0.03, -0.33, 0.2), (-0.12, -0.36, 0.12), (-0.2, -0.3, 0.035), 0.068),
              ((0.1, -0.19, 0.13), (0.14, -0.32, 0.19), (0.08, -0.35, 0.12), (0.0, -0.31, 0.075), 0.054),
              ((-0.03, -0.2, 0.15), (-0.08, -0.32, 0.22), (-0.2, -0.32, 0.19), (-0.29, -0.23, 0.11), 0.06),
              ((0.12, -0.18, 0.12), (0.2, -0.28, 0.17), (0.24, -0.28, 0.09), (0.2, -0.24, 0.02), 0.046),
              ((0.0, -0.19, 0.17), (0.02, -0.28, 0.27), (-0.04, -0.31, 0.32), (-0.12, -0.29, 0.31), 0.042))
    for root, a, b, tip, w in fringe:
        parts.append(shard(P3(*root), [P3(*a), P3(*b), P3(*tip)], w, F + U * 0.4))
    for s in (-1, 1):
        for (x, y, z), (dx, dy, dz), w in (((0.215, -0.07, 0.06), (0.05, -0.05, -0.17), 0.05), ((0.225, 0.03, 0.05), (0.13, 0.02, -0.14), 0.056),
                                           ((0.205, 0.12, 0.02), (0.13, 0.08, -0.17), 0.058)):
            root = P3(s * x, y, z)
            parts.append(shard(root, [root + Vector((s * dx * 0.8, dy * 0.4, dz * 0.45)), root + Vector((s * dx * 0.8, dy, dz * 0.9)),
                                      root + Vector((s * dx * 1.35, dy * 1.4, dz))], w, (s, 0, 0.2)))
    for x, drop, w in ((-0.13, 0.15, 0.06), (0.0, 0.19, 0.068), (0.13, 0.15, 0.06)):
        root = P3(x, 0.2, -0.0)
        parts.append(shard(root, [root + Vector((0, 0.06, -drop * 0.4)), root + Vector((x * 0.3, 0.07, -drop)), root + Vector((x * 0.7, 0.15, -drop * 1.15))],
                           w, (0, 1, 0.2)))
    return parts


# ----------------------------------------------------------------- gear

def gear():
    """The pack and bedroll (the big shape behind him) and the harness."""
    T = V["torso"]
    pw, pd, ph = V["pack"]
    back = 0.17 * T
    bottom = Z(0.62) + V["pack_z"]
    cy, cz = back + pd / 2, bottom + ph / 2
    pack = []

    def add(obj, colour, smooth=True):
        common.color_by(obj, colour, smooth=smooth)
        pack.append(obj)
    canvas = shade(PACK_LIGHT, PACK, PACK_DARK, bottom - 0.05, bottom + ph + 0.05)
    add(slab((pw, pd, ph), (0, cy, cz), taper=(0.84, 0.86), bevel=0.07, name="bag"), canvas)
    # Lid: overhangs, a lighter plane that catches the light.
    add(slab((pw * 0.96, pd * 1.12, ph * 0.2), (0, cy + 0.015, bottom + ph * 0.96), taper=(0.9, 0.85), bevel=0.045, name="lid",
             rot=Matrix.Rotation(-0.08, 4, "X")), shade(PACK_LIGHT, PACK_LIGHT, PACK, bottom + ph * 0.8, bottom + ph * 1.08))
    add(slab((pw * 0.6, 0.12, ph * 0.42), (0, back + pd + 0.03, bottom + ph * 0.3), taper=(0.92, 0.8), bevel=0.035, name="pocket"), canvas)
    add(slab((pw * 0.64, 0.14, ph * 0.13), (0, back + pd + 0.035, bottom + ph * 0.52), bevel=0.028, name="pflap"), lambda p, n: PACK_LIGHT)
    for s in (-1, 1):
        add(slab((0.13, pd * 0.72, ph * 0.44), (s * (pw / 2 + 0.03), cy, bottom + ph * 0.28), taper=(0.85, 0.9), bevel=0.035, name="side"), canvas)
        add(slab((0.055, 0.03, ph * 0.72), (s * pw * 0.22, back + pd + 0.045, bottom + ph * 0.72), bevel=0.01, name="strap",
                 rot=Matrix.Rotation(0.07, 4, "X")), shade(LEATHER_LIGHT, LEATHER, LEATHER_DARK, bottom, bottom + ph))
        add(slab((0.095, 0.04, 0.085), (s * pw * 0.22, back + pd + 0.075, bottom + ph * 0.66), bevel=0.012, name="buckle"), lambda p, n: GOLD)
    # Bedroll across the top: his shoulder armour.
    length, rad = V["roll"]
    rz = bottom + ph * 1.06 + rad * 0.86 + V["roll_z"]
    ry = cy - 0.03 + V.get("roll_back", 0.0)
    first = len(pack)
    roll = planar([((-length / 2, ry, rz), rad * 0.82, rad * 0.82, 2), ((-length / 2 + 0.03, ry, rz), rad, rad, 2),
                   ((-length * 0.27, ry, rz), rad * 1.02, rad * 1.02, 2), ((-length * 0.22, ry, rz), rad * 0.88, rad * 0.88, 2),
                   ((-length * 0.17, ry, rz), rad * 1.03, rad * 1.03, 2), ((length * 0.17, ry, rz), rad * 1.03, rad * 1.03, 2),
                   ((length * 0.22, ry, rz), rad * 0.88, rad * 0.88, 2), ((length * 0.27, ry, rz), rad * 1.02, rad * 1.02, 2),
                   ((length / 2 - 0.03, ry, rz), rad, rad, 2), ((length / 2, ry, rz), rad * 0.82, rad * 0.82, 2)], F, U, "roll", sides=10,
                  bevel=0.012, dense=3)

    def roll_colour(p, n):
        if abs(n.x) > 0.8 and abs(p.x) > length / 2 - 0.02:
            d = math.hypot(p.y - ry, p.z - rz)
            a = math.atan2(p.z - rz, p.y - ry) / math.tau
            return CREAM if ((d / rad * 2.6 + a) % 1.0) < 0.45 else ROLL       # the rolled layers
        if 0.36 < abs(p.x) / length < 0.42:
            return CREAM
        return shade(ROLL_LIGHT, ROLL, common.lerp(ROLL, (0.2, 0.03, 0.08), 0.6), rz - rad, rz + rad)(p, n)
    add(roll, roll_colour)
    for s in (-1, 1):
        belt = planar([((s * length * 0.22 - 0.028, ry, rz), rad * 1.05, rad * 1.05, 2), ((s * length * 0.22 + 0.028, ry, rz), rad * 1.05, rad * 1.05, 2)],
                      F, U, "belt", sides=10, bevel=0.008, dense=1)
        add(belt, shade(LEATHER_LIGHT, LEATHER, LEATHER_DARK, rz - rad, rz + rad))
    if V.get("slant"):
        spin = Matrix.Translation((0, ry, rz)) @ Matrix.Rotation(math.radians(V["slant"]), 4, "Y") @ Matrix.Translation((0, -ry, -rz))
        for obj in pack[first:]:
            obj.data.transform(spin)
    # A rope coil on his right side and a tin mug on the left.
    for i, x in enumerate((0.0, 0.032)):
        coil = chibi.torus((-(pw / 2 + 0.12 + x), cy, bottom + ph * 0.48), 0.12 - i * 0.012, 0.026, name="rope", axis="X", segs=(18, 7))
        add(coil, lambda p, n: common.lerp((0.95, 0.78, 0.46), (0.6, 0.4, 0.18), 0.6 * (math.sin(math.atan2(p.z - bottom - ph * 0.48, p.y - cy) * 26) > 0)))
    mug = planar([((pw / 2 + 0.16, cy, bottom + ph * 0.36), 0.066, 0.066, 2), ((pw / 2 + 0.16, cy, bottom + ph * 0.56), 0.075, 0.075, 2)],
                 (1, 0, 0), F, "mug", sides=10, bevel=0.012, dense=1)
    add(mug, shade((0.95, 0.97, 1.0), (0.66, 0.72, 0.8), (0.34, 0.38, 0.5), bottom + ph * 0.3, bottom + ph * 0.58))

    # Harness: two broad straps, one big brass compass. No small clutter.
    harness = []
    sz, front = NECK_Z - 0.035, -0.225 * T
    for s in (-1, 1):
        x = s * 0.15 * T
        path = [Vector((x, back + 0.02, sz - 0.1)), Vector((x, 0.06, sz + 0.012)), Vector((x, -0.09, sz - 0.012)), Vector((x * 1.02, front + 0.02, sz - 0.12)),
                Vector((x * 1.08, front, SHOULDER_Z - 0.12)), Vector((x * 1.35, front + 0.055, Z(0.76))), Vector((x * 1.7, -0.02, Z(0.68)))]
        nrm = [(0, 0.7, 0.7), (0, 0.2, 1), (0, -0.4, 1), (0, -1, 0.5), (0, -1, 0), (s * 0.4, -1, 0), (s, -0.4, 0)]
        strap = chibi.webbing(path, nrm, width=0.042, thick=0.018, name="harness")
        common.shade_smooth(strap, auto_angle=30)
        common.apply_all_modifiers(strap)
        common.color_by(strap, shade(LEATHER_LIGHT, LEATHER, LEATHER_DARK, Z(0.7), sz + 0.03))
        harness.append(strap)
    dial = Vector((0.155 * T, front - 0.035, SHOULDER_Z - 0.12))
    case = planar([(dial + Vector((0, 0.03, 0)), 0.07, 0.07, 2), (dial, 0.082, 0.082, 2), (dial - Vector((0, 0.022, 0)), 0.074, 0.074, 2)],
                  (1, 0, 0), U, "compass", sides=12, bevel=0.008, dense=3)

    def dial_colour(p, n):
        u, w = p.x - dial.x, p.z - dial.z
        if n.y < -0.9 and math.hypot(u, w) < 0.055:
            a, b = (u + w) * 0.7071, (w - u) * 0.7071
            if abs(b) < 0.014 * (1 - abs(a) / 0.05):
                return (0.9, 0.16, 0.1) if a > 0 else CAP
            return CREAM
        return shade((1.0, 0.92, 0.55), GOLD, GOLD_DARK, dial.z - 0.08, dial.z + 0.08)(p, n)
    common.color_by(case, dial_colour, smooth=False)
    harness.append(case)
    return pack, harness


def stick(rig):
    """The walking stick as a great weapon, in the handslot.r frame
    (+X points down in idle)."""
    down = chibi.idle_hand_height(rig)
    kind = V["stick"]
    top = {"staff": 0.92, "crook": 1.18, "club": 0.86}[kind]
    grip = {"staff": 0.036, "crook": 0.034, "club": 0.044}[kind]
    head_r = {"staff": 0.105, "crook": 0.06, "club": 0.185}[kind]
    parts, secs, n = [], [], 13
    for i in range(n):
        t = i / (n - 1)
        x = down - t * (down + top)
        up = max(0.0, -x) / top                      # 0 at the hand .. 1 at the top
        r = grip * (0.95 + 0.25 * max(0.0, x) / down) + (head_r - grip) * up ** (2.6 if kind == "club" else 3.2)
        away = min(1.0, abs(x) / 0.25)                # straight where he holds it
        wob = Vector((0, noise.noise(Vector((t * 5, 1, 0))), noise.noise(Vector((t * 5, 5, 0))))) * 0.07 * away
        if kind == "crook":
            wob += Vector((0, -0.09 * up ** 2, 0.11 * math.sin(up * 5.5) * up))
        secs.append((Vector((x, 0, 0)) + wob, r * (1 + 0.14 * (i % 2)), r * (1 + 0.14 * ((i + 1) % 2)), 2.2))
    shaft = planar(secs, (0, 1, 0), (0, 0, 1), "stick", sides=6, bevel=0.01, dense=2)
    parts.append(shaft)
    end = secs[-1][0]
    if kind == "club":
        # A burl: knots like studs round the head.
        for i in range(7):
            a, x = i * 2.4, -top + 0.07 + 0.045 * i
            r = head_r * (1.0 - i * 0.055)
            parts.append(knot(Vector((x, math.cos(a) * r, math.sin(a) * r)) + secs[-2][0] * Vector((0, 1, 1)), 0.062 - i * 0.003))
        parts.append(knot(end, head_r * 0.86))
    elif kind == "staff":
        # A knotted fist of root wood.
        parts.append(knot(end + Vector((-0.02, 0.0, 0)), 0.125))
        for a in (0.4, 2.5, 4.4):
            parts.append(knot(end + Vector((0.1, math.cos(a) * 0.1, math.sin(a) * 0.1)), 0.058))
        parts.append(shard(end + Vector((0.02, 0.05, 0.03)), [end + Vector((-0.12, 0.17, 0.05)), end + Vector((-0.26, 0.13, 0.04))], 0.05, (0, 0, 1),
                           thick=0.8, colours=(WOOD_LIGHT, WOOD, WOOD_DARK)))
    else:
        # A fork, like antlers.
        for dy, dz, ln, w in ((0.22, 0.1, 0.34, 0.052), (-0.2, -0.04, 0.26, 0.05), (0.02, -0.16, 0.2, 0.04)):
            parts.append(shard(end + Vector((0.06, 0, 0)), [end + Vector((-0.04, dy, dz)), end + Vector((-ln, dy * 0.8, dz * 0.8))], w, (0, 0, 1),
                               thick=0.85, colours=(WOOD_LIGHT, WOOD, WOOD_DARK)))
    wood = common.join(parts, "wood")

    def bark(p, n):
        t = max(0.0, min(1.0, (down - p.x) / (down + top)))
        c = common.lerp(WOOD_DARK, WOOD, min(1.0, t * 1.8)) if t < 0.55 else common.lerp(WOOD, WOOD_LIGHT, (t - 0.55) / 0.45)
        return common.lerp(c, WOOD_DARK, 0.45 * (noise.noise(Vector((p.x * 5, p.y * 34, p.z * 34))) > 0.22))
    common.color_by(wood, bark)
    pieces = [wood]
    wrap = planar([((-0.2, 0, 0), grip * 1.3, grip * 1.3, 2), ((0.2, 0, 0), grip * 1.3, grip * 1.3, 2)], (0, 1, 0), (0, 0, 1), "wrap", sides=8, bevel=0.006, dense=4)
    common.color_by(wrap, lambda p, n: ROLL if (p.x * 13 + math.atan2(p.z, p.y) / math.tau) % 1.0 < 0.72 else common.lerp(ROLL, LEATHER_DARK, 0.7))
    pieces.append(wrap)
    # One bright sprig: this branch is still alive.
    at = end + Vector((0.3, 0.0, 0.0)) if kind != "crook" else end + Vector((0.12, 0, 0))
    for a, b in ((0.9, 0.5), (1.7, 0.15), (2.6, 0.55)):
        d = Vector((-b * 0.6, math.cos(a), math.sin(a)))
        pieces.append(shard(at + d * head_r * 0.5, [at + d * (head_r + 0.1) + Vector((-0.06, 0, 0)), at + d * (head_r + 0.2)], 0.05, (-1, 0, 0), thick=0.25,
                            colours=((0.8, 0.95, 0.35), LEAF, (0.16, 0.42, 0.14))))
    obj = common.join(pieces, "Leo_Stick")
    obj.data.transform(chibi.bone_frame(rig, "handslot.r"))
    return obj


def knot(at, r):
    obj = chibi.ellipsoid(at, (r, r * 0.95, r * 0.9), name="knot", segs=(7, 5))
    return harden(obj, r * 0.12, 1, angle=10)


# ---------------------------------------------------------------- build

def build():
    os.makedirs(OUT, exist_ok=True)
    rig = chibi.load_rig()
    PROP.stretch_rig(rig)
    pieces = body()
    pack, harness = gear()
    skull, hair, png, grow = head()
    club = stick(rig)
    # The spring-chain bones the hero data names (simplified: whole pieces).
    top, low = Vector((0, 0.3, NECK_Z - 0.03)), Vector((0, 0.45, Z(0.62)))
    chains = {"pack": ("chest", [top, top.lerp(low, 0.5), low])}
    for name, root, tip in (("hair.front", (0, -0.21, 1.64), (0, -0.33, 1.54)), ("hair.back", (0, 0.2, 1.49), (0, 0.34, 1.3)),
                            ("hair.l", (0.2, 0.03, 1.54), (0.33, 0.08, 1.37)), ("hair.r", (-0.2, 0.03, 1.54), (-0.33, 0.08, 1.37))):
        a, b = grow @ Vector(root), grow @ Vector(tip)
        chains[name] = ("head", [a, a.lerp(b, 0.5), b])
    for name, (parent, joints) in chains.items():
        chibi.add_chain(rig, name, joints, parent)
    for obj in pack:
        chibi.weight_along(obj, chains["pack"][1], "chest", chibi.chain_bones("pack", chains["pack"][1]))
        pieces.append((obj, None))
    pieces += [(obj, "chest") for obj in harness]
    for obj, bone in pieces:
        if bone:
            chibi.rigid(obj, bone)
    torso = common.join([obj for obj, _ in pieces], "Leo")
    chibi.rigid(skull, "head")
    chibi.rigid(hair, "head")
    chibi.rigid(club, "hand.r")
    meshes = [torso, skull, hair, club]
    for obj in meshes:
        obj.parent = rig
        obj.modifiers.new("Armature", "ARMATURE").object = rig
    # Shorter legs take shorter steps: strides follow the leg, hip to ankle.
    ratio = (Z(0.52) - 0.145) / (chibi.Proportions(legs=1.85).z(0.52) - 0.145)
    style = hero_clips.STYLES["leo"]
    for gait in ("walk", "run"):
        old = getattr(style, gait)
        object.__setattr__(style, gait, type(old)(**dict(vars(old), stride=old.stride * ratio)))
    print("PROTO stride ratio %.3f" % ratio)
    hero_clips.add_clips(rig, "leo", only=("Leo_Idle", "Leo_Attack") if DRAFT else None)
    chin, crown = NECK_Z + 0.02, (grow @ Vector((0, 0, HEAD.c.z + 0.228))).z
    chin = (grow @ Vector((0, 0, HEAD.c.z - 0.228))).z
    print("PROTO %s: crown %.2f m, head %.2f, %.2f heads, %d tris" % (KEY, crown, crown - chin, crown / (crown - chin), common.triangle_count(meshes)))
    if DRAFT:
        for mesh in meshes:
            chibi.quick_material(mesh, overlay=(png, "FaceUV") if mesh is skull else None)
    else:
        budget = {torso: 26000, hair: 9000, club: 3500}
        params = dict(size=1024, ao_distance=0.22, ao_strength=0.7, edge_strength=0.6, edge_radius=0.014, noise_scale=5.0, stroke_strength=0.1,
                      light=(1.16, 1.07, 0.94), shadow=(0.42, 0.34, 0.62), foot_darken=0.45, foot_height=crown * 0.55, key_light=(-0.45, -0.6, 0.8),
                      key_strength=0.55, cavity=0.35, curvature_tint=((0.72, 0.52, 0.55), (1.12, 1.1, 1.1), 0.85))
        for mesh in meshes:
            extra = {}
            if mesh is skull:
                extra = dict(ao_strength=0.4, ao_distance=0.06, overlay=(png, "FaceUV"), cavity=0.3, shadow=(0.86, 0.56, 0.5), key_strength=0.3,
                             edge_strength=0.2, curvature_tint=((0.9, 0.7, 0.64), (1.05, 1.03, 1.02), 0.45), foot_darken=0.0)
            elif mesh is not torso:
                extra = dict(foot_darken=0.0)
            high = chibi.lowpoly(mesh, budget[mesh]) if mesh in budget else None
            paint_bake.paint(mesh, source="attribute", high=high, **dict(params, **extra))
        rig.data.pose_position = "POSE"
        common.export_glb(os.path.join(OUT, "leo_%s.glb" % KEY), [rig] + meshes, animations=True, image_format="WEBP")
        print("PROTO tris", common.triangle_count(meshes))
    rig.data.pose_position = "POSE"
    rig.animation_data_create()
    rig.animation_data.action = bpy.data.actions["Leo_Idle"]
    name = "leo_%s" % KEY
    size = 420 if DRAFT else 900
    preview.render(meshes, name + "_front", frame=1, elevation=6, azimuth=22, size=size, samples=12)
    preview.render(meshes, name + "_back", frame=1, elevation=10, azimuth=160, size=size, samples=12)
    preview.render([skull, hair], name + "_face", frame=1, elevation=4, azimuth=14, size=size, samples=12)


build()
