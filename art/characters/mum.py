"""Mum, the forest ranger: a grown-up champion made from camping gear
(the hero restyle, .scratch/hero-restyle). Modelled from her champion
sheet (art/reference/concept-2026-10/22): golden-blond hair swept back
into a low bun, two long wavy locks over her shoulders, freckles and a
warm open smile; a lime ranger jacket with a mountain badge over a black
top, a thick tan scarf, a broad belt, charcoal cargo trousers tucked into
tall laced boots; an olive pack with a blue bedroll and a big tin mug.

Built on the same KayKit adventurer rig as the kids, much longer in the
legs, so its 76 animations work, plus a hand-keyed Wave: she is only seen
in the true ending and on the title screen (story/mum_arrival.gd). Her
hair, pack and mug swing on spring chains (CHAINS).
Output: mum.glb and her face atlas (open and closed).

The body, the bake and the export are champion.py's (DRAFT=1 there)."""

import math
import os
import sys

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

import bpy  # noqa: E402,F401 (bmesh comes with it)
import bmesh  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

from lib import common  # noqa: E402
from characters import champion, chibi, face_paint, head_loft, planar, rig_anims  # noqa: E402
from characters.champion import GOLD, GOLD_DARK, GOLD_LIGHT, LEATHER, LEATHER_DARK, LEATHER_LIGHT  # noqa: E402
from characters.planar import F, U, X, Kit, shade, slab  # noqa: E402

PROP = chibi.Proportions(legs=3.1, spine=0.95, arms=1.16, shins=3.7)
HEAD_SCALE = 1.06       # 5 heads tall, as the sheet
FIG = champion.Figure(PROP, fist=1.3, boot=1.62)
Z, AX = FIG.Z, FIG.AX

JACKET, JACKET_LIGHT, JACKET_DARK = (0.6, 0.76, 0.1), (0.8, 0.95, 0.3), (0.32, 0.45, 0.08)     # greener than drawn: the camp's light is warm
TOP, TOP_LIGHT, TOP_DARK = (0.2, 0.17, 0.2), (0.34, 0.29, 0.33), (0.1, 0.08, 0.11)
SCARF, SCARF_LIGHT, SCARF_DARK = (0.52, 0.39, 0.32), (0.74, 0.58, 0.47), (0.3, 0.2, 0.18)
PANTS, PANTS_LIGHT, PANTS_DARK = (0.28, 0.22, 0.22), (0.43, 0.35, 0.34), (0.15, 0.11, 0.12)
PACK, PACK_LIGHT, PACK_DARK = (0.46, 0.38, 0.16), (0.66, 0.56, 0.26), (0.25, 0.2, 0.1)
WOOL, WOOL_LIGHT, WOOL_DARK = (0.2, 0.34, 0.66), (0.38, 0.54, 0.86), (0.09, 0.15, 0.38)
RED, RED_LIGHT = (0.86, 0.17, 0.14), (1.0, 0.42, 0.3)
TIN, TIN_LIGHT, TIN_DARK = (0.68, 0.7, 0.75), (0.95, 0.97, 1.0), (0.38, 0.4, 0.48)
BADGE, SNOW = (0.24, 0.2, 0.23), (0.98, 0.9, 0.78)

SHOULDER_Z, NECK_Z = FIG.shoulder_z, FIG.neck_z
HIP, BOOT_TOP = Z(0.52), 0.5
HEM, BELT = 1.27, 1.44                          # the jacket's, and the middle of the belt
PACK_SIZE, ROLL = (0.6, 0.32, 0.56), (0.84, 0.142)      # (width, depth, height); (length, radius)
PACK_FRONT, PACK_BOTTOM = 0.2, 1.2
CHEST_FRONT = -0.225
MUG = Vector((PACK_SIZE[0] / 2 + 0.105, PACK_FRONT + 0.17, 1.64))       # its clip, on her left

HEAD = chibi.HeadFrame((0, -0.02, 1.49), (0.21, 0.232, 0.225))
GROW = champion.grow(NECK_Z, HEAD_SCALE)
# The low bun, at the back of the head just above the nape.
BUN, _ = HEAD.point(math.pi, -0.3, 0.035)
BUN_AXIS = Vector((0.0, 0.97, -0.22)).normalized()

# Spring chains: name -> (parent bone, joints; the hair's before GROW),
# tuned in game/scripts/story/mum_arrival.gd.
CHAINS = {
    "hair.l": ("head", [(0.22, -0.13, 1.55), (0.28, -0.22, 1.34), (0.2, -0.27, 1.09)]),
    "hair.r": ("head", [(-0.22, -0.13, 1.55), (-0.28, -0.22, 1.34), (-0.2, -0.27, 1.09)]),
    "hair.bun": ("head", [tuple(BUN), tuple(BUN + BUN_AXIS * 0.2)]),
    "pack": ("chest", [(0, 0.3, NECK_Z - 0.05), (0, 0.36, 1.55), (0, 0.4, PACK_BOTTOM)]),
    "mug": ("chest", [tuple(MUG), tuple(MUG - Vector((0, 0, 0.36)))]),
}


def chain_bones(chain):
    return chibi.chain_bones(chain, CHAINS[chain][1])


# From the sheet's face close-up: a grown-up's calm, open face. Smaller
# eyes than the kids', soft arched brows, long lashes, a wide warm smile
# and big freckles.
FACE = face_paint.FaceLayout(
    size=0.3, eye_x=0.086, eye_z=-0.032, eye_w=0.05, eye_h=0.043, eye_tilt=0.08, lid=0.16, iris_r=0.031, look=(0.003, 0.0),
    iris=(0.18, 0.62, 0.95), iris_dark=(0.02, 0.14, 0.52), lash=(0.16, 0.07, 0.05), lash_width=0.013, wing=0.011, lower_lash=0.15,
    eyeshadow_alpha=0.0, socket=(0.86, 0.5, 0.4), socket_alpha=0.3, lid_fold=0.35, nose_shadow=0.18, nostril_alpha=0.18,
    brows=((0.034, 0.02, 0.019, 0.014), (0.03, 0.02, 0.019, 0.013)), brow_len=0.066, brow_colour=(0.44, 0.22, 0.08), brow_alpha=1.0,
    nose_z=-0.1, nose_w=0.019, mouth_z=-0.153, mouth_w=0.066, smile=7.0, smirk=0.08, open_mouth=0.031, lip_upper=0.003,
    lip_lower=0.007, lip_colour=(0.9, 0.46, 0.4), lip_dark=(0.34, 0.07, 0.07), tongue=(0.9, 0.36, 0.32), chin_z=-0.22,
    skin_shadow=(0.8, 0.42, 0.32), light_colour=(1.0, 0.9, 0.76), blush=(1.0, 0.42, 0.34), blush_alpha=0.45, blush_pos=(0.12, -0.095),
    contour=0.14, plane_light=0.8, face_half_w=0.195, catch2=0.0, flush_alpha=0.25, freckle_colour=(0.8, 0.35, 0.2), teeth=0.6,
    freckles=[(s * x + dx * 0.0013, z + dz * 0.0013) for s in (-1, 1) for x, z in ((0.094, -0.086), (0.12, -0.082), (0.106, -0.104), (0.132, -0.1))
              for dx, dz in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1))])
# A longer oval than the kids', with cheekbones and a firm chin.
LOFT = head_loft.HeadLoft(
    sections=((0.228, 0.02, -0.02, 0.02, 2.0, 2.0), (0.215, 0.1, -0.1, 0.115, 2.0, 2.0), (0.185, 0.155, -0.158, 0.18, 2.05, 2.05),
              (0.13, 0.192, -0.198, 0.222, 2.15, 2.1), (0.08, 0.205, -0.22, 0.234, 2.25, 2.15), (0.03, 0.208, -0.229, 0.232, 2.35, 2.2),
              (-0.03, 0.208, -0.231, 0.215, 2.4, 2.25), (-0.08, 0.205, -0.233, 0.195, 2.4, 2.3), (-0.125, 0.186, -0.234, 0.17, 2.4, 2.3),
              (-0.17, 0.153, -0.23, 0.135, 2.45, 2.3), (-0.205, 0.114, -0.22, 0.095, 2.45, 2.25), (-0.23, 0.075, -0.196, 0.06, 2.3, 2.2),
              (-0.242, 0.028, -0.15, 0.03, 2.2, 2.1)),
    nose_top=-0.05, nose_tip_z=-0.096, nose_base_z=-0.114, nose_h=0.01, nose_bridge_h=0.003, nose_w=(0.005, 0.012),
    nose_side=0.02, alae=0.0, cheek=0.008, cheek_pos=(0.115, -0.085), eye_inset=0.006, eye_plate=(1.1, 1.3), brow_shelf=0.006)


# ---------------------------------------------------------------- body


def torso(kit):
    FIG.neck(kit)

    def ring(z, w, d, sq=2.6, y=0.0):
        return ((0, y, z), w, d, sq)
    # The black top, closed with one bold zip.
    top = planar.planar([ring(BELT - 0.06, 0.205, 0.165), ring(1.6, 0.21, 0.172), ring(1.74, 0.225, 0.172), ring(1.86, 0.2, 0.145, 2.4),
                         ring(NECK_Z, 0.12, 0.11, 2.2)], name="top", sides=12, bevel=0.025)
    black = shade(TOP_LIGHT, TOP, TOP_DARK, HEM, NECK_Z)
    kit.add(top, lambda p, n: TOP_DARK if abs(p.x) < 0.008 and p.y < 0 else black(p, n), FIG.torso_weights, detail=0.006, edges=0.3)
    kit.add(slab((0.034, 0.022, 0.06), (0, -0.18, 1.73), bevel=0.008, name="zip"), TIN, "chest")
    kit.add(jacket(), shade(JACKET_LIGHT, JACKET, JACKET_DARK, HEM - 0.1, SHOULDER_Z + 0.1), FIG.torso_weights, edges=0.6)
    # The belt with its one big buckle.
    belt = planar.planar([ring(BELT - 0.045, 0.21, 0.172), ring(BELT - 0.036, 0.222, 0.184), ring(BELT + 0.036, 0.222, 0.184), ring(BELT + 0.045, 0.21, 0.172)],
                         name="belt", sides=12, bevel=0.008)
    waist = FIG.torso_weights
    kit.add(belt, shade(LEATHER_LIGHT, LEATHER, LEATHER_DARK, BELT - 0.06, BELT + 0.06), waist)
    kit.add(slab((0.15, 0.035, 0.125), (0, -0.193, BELT), bevel=0.014, name="buckle"), shade(GOLD_LIGHT, GOLD, GOLD_DARK, BELT - 0.07, BELT + 0.07), waist)
    kit.add(slab((0.08, 0.014, 0.062), (0, -0.21, BELT), bevel=0.006, name="hole"), LEATHER_DARK, waist, edges=0)
    seat = planar.planar([ring(HIP - 0.11, 0.17, 0.15), ring(HIP - 0.01, 0.245, 0.19), ring(BELT - 0.05, 0.215, 0.172), ring(BELT, 0.2, 0.16)],
                         name="seat", sides=12, bevel=0.022)
    kit.add(seat, shade(PANTS_LIGHT, PANTS, PANTS_DARK, HIP - 0.25, BELT + 0.05), FIG.torso_weights, edges=0.3)


def jacket():
    """The open ranger jacket: a thick shell from one front edge round the
    back to the other, its fronts swinging out at the hem."""
    # (height, half width, half depth, half the opening in front)
    rows = ((HEM, 0.292, 0.232, 0.165), (HEM + 0.025, 0.294, 0.234, 0.163), (1.45, 0.268, 0.212, 0.135), (1.62, 0.262, 0.206, 0.115),
            (1.76, 0.272, 0.206, 0.1), (1.86, 0.25, 0.18, 0.09), (1.92, 0.19, 0.145, 0.08))
    n, thick, power = 18, 0.03, 2 / 2.7
    bm = bmesh.new()
    loops = []
    for z, w, d, gap in rows:
        def at(a, inset):
            # a: 0 behind, +-pi in front.
            x, y = math.sin(a), math.cos(a)
            return Vector((math.copysign(abs(x) ** power, x) * (w - inset), math.copysign(abs(y) ** power, y) * (d - inset), z))
        end = math.pi - math.asin(min(1.0, (gap / w) ** (1 / power)))
        angles = [-end + 2 * end * i / (n - 1) for i in range(n)]
        loops.append([bm.verts.new(at(a, 0.0)) for a in angles] + [bm.verts.new(at(a, thick)) for a in reversed(angles)])
    for low, high in zip(loops, loops[1:]):
        for k in range(2 * n):
            m = (k + 1) % (2 * n)
            bm.faces.new((low[k], low[m], high[m], high[k]))
    for loop in (loops[0], loops[-1]):
        for k in range(n - 1):
            bm.faces.new((loop[k], loop[k + 1], loop[2 * n - 2 - k], loop[2 * n - 1 - k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return planar.finish(common.mesh_object("jacket", bm), 0.01)


def scarf(kit):
    """The thick scarf: three fat folds, deeper in front, the last one
    crossing over."""
    for k, (z, rx, ry, r, dip, tilt) in enumerate(((NECK_Z - 0.085, 0.232, 0.205, 0.07, 0.115, -0.16), (NECK_Z - 0.025, 0.19, 0.168, 0.07, 0.085, 0.14),
                                                   (NECK_Z + 0.035, 0.14, 0.132, 0.058, 0.045, -0.06))):
        loop = chibi.torus((0, 0, 0), 1.0, r, name="fold", segs=(18, 8))
        for v in loop.data.vertices:
            a = math.atan2(v.co.x, -v.co.y)                 # 0 in front
            out, up = math.hypot(v.co.x, v.co.y) - 1.0, v.co.z
            front = max(0.0, math.cos(a)) ** 2
            fat = 1.0 + 0.16 * front
            v.co = Vector((math.sin(a) * (rx + out * fat), -math.cos(a) * (ry + out * fat) - 0.025 * front - 0.008, z + up * fat - dip * front + tilt * math.sin(a) * rx))
        planar.finish(loop, 0.0)
        kit.add(loop, shade(SCARF_LIGHT, SCARF, SCARF_DARK, z - dip - 0.08, z + 0.1), "chest", detail=0.01, soften=2)


def limbs(kit, rig):
    for s in (-1, 1):
        def along(*a):
            return FIG.along(s, *a)
        # The black sleeve, puffed over its knitted cuff.
        sleeve = planar.planar([(along(0.3), 0.09, 0.09), (along(0.42), 0.108, 0.106), (along(0.56, -0.006), 0.122, 0.12), (along(0.66, -0.006), 0.122, 0.12),
                                (along(0.7), 0.1, 0.098)], F, U, "sleeve", sides=10, bevel=0.024)
        kit.add(sleeve, shade(TOP_LIGHT, TOP, TOP_DARK, SHOULDER_Z - 0.16, SHOULDER_Z + 0.16), FIG.arm_weights, edges=0.3)
        cuff = planar.planar([(along(0.685), 0.1, 0.098), (along(0.695), 0.112, 0.11), (along(0.76), 0.112, 0.11), (along(0.772), 0.098, 0.096)], F, U, "cuff",
                             sides=10, bevel=0.01)
        kit.add(cuff, shade(TOP_LIGHT, common.lerp(TOP, TOP_LIGHT, 0.4), TOP, SHOULDER_Z - 0.12, SHOULDER_Z + 0.12), "lowerarm." + ("l" if s > 0 else "r"))
        # The jacket's short wide sleeve.
        end = 0.47
        wide = planar.planar([(along(0.13, -0.02), 0.13, 0.105), (along(0.24, 0.0), 0.156, 0.145), (along(end - 0.05), 0.168, 0.166), (along(end), 0.174, 0.172)],
                             F, U, "wide", sides=10, bevel=0.024)
        edge, lime = AX(end - 0.045), shade(JACKET_LIGHT, JACKET, JACKET_DARK, SHOULDER_Z - 0.2, SHOULDER_Z + 0.17)
        kit.add(wide, lambda p, n: common.lerp(lime(p, n), JACKET_DARK, 0.6 if n.x * s > 0.9 else 0.3 if abs(p.x) > edge else 0.0), FIG.arm_weights, edges=0.5)
        if s > 0:
            badge(kit, along(0.33, 0.158))
        trousers(kit, s)
        FIG.boots(kit, s, RED, RED_LIGHT, shaft=BOOT_TOP)
    FIG.open_hands(kit)


def badge(kit, at):
    """The mountain badge on her left sleeve: two snowy peaks."""
    def colour(p, n):
        u, w = p.y - at.y, at.x - p.x + 0.005           # the arm hangs, so its length is the badge's height
        peak = any(lo < w < hi - abs(u - c) * 1.6 for c, lo, hi in ((-0.01, -0.034, 0.036), (0.03, -0.034, 0.008)))
        return SNOW if peak else BADGE
    kit.add(slab((0.125, 0.125, 0.026), at, bevel=0.012, name="badge"), colour, FIG.arm_weights, detail=0.004)


def trousers(kit, s):
    """Cargo trousers: straight to the knee, then bloused over the boots."""
    knee, x = Z(0.292), s * 0.172
    cloth = shade(PANTS_LIGHT, PANTS, PANTS_DARK, BOOT_TOP - 0.1, HIP + 0.3)
    leg = planar.planar([((x, 0.008, BOOT_TOP - 0.05), 0.125, 0.132, 2.4), ((x, 0.012, BOOT_TOP + 0.04), 0.172, 0.182, 2.5),
                         ((x, 0.008, BOOT_TOP + 0.14), 0.172, 0.182, 2.6), ((x, -0.004, knee + 0.07), 0.142, 0.152, 2.6),
                         ((x, -0.004, knee + 0.2), 0.15, 0.162, 2.6), ((x, 0.0, HIP - 0.14), 0.16, 0.176, 2.6),
                         ((s * 0.15, 0.0, HIP + 0.02), 0.145, 0.17, 2.6), ((s * 0.11, 0.0, HIP + 0.1), 0.11, 0.14, 2.5)], name="trouser", sides=12, bevel=0.028)
    kit.add(leg, cloth, FIG.leg_weights, detail=0.012, edges=0.3)
    # One big cargo pocket on the outside of the thigh, turned a little
    # to the front, with one brass button.
    side = "upperleg." + ("l" if s > 0 else "r")
    turn = Matrix.Translation((s * 0.31, -0.045, HIP - 0.27)) @ Matrix.Rotation(s * -0.45, 4, "Z")
    for size, z, out, colour in (((0.075, 0.19, 0.25), -0.03, 0.0, cloth), ((0.095, 0.205, 0.085), 0.085, 0.004, shade(PANTS_LIGHT, PANTS_LIGHT, PANTS, HIP - 0.24, HIP - 0.1))):
        part = slab(size, (s * out, 0, z), bevel=0.02, name="pocket")
        part.data.transform(turn)
        kit.add(part, colour, side)
    button = chibi.ellipsoid((s * 0.052, 0, 0.07), (0.012, 0.022, 0.022), name="button", segs=(10, 8))
    button.data.transform(turn)
    kit.add(button, GOLD, side)


# ----------------------------------------------------------------- hair


def hair(kit):
    c = HEAD.c

    def P3(x, y, z):
        return c + Vector((x, y, z))

    def strand(chain, root, controls, width, up, **shape):
        champion.strand(kit, chain, chain_bones(chain), root, controls, width, up, **shape)

    def still(root, controls, width, up, **shape):
        obj, pts = planar.lock(root, controls, width, up, **shape)
        kit.add(obj, planar.lock_paint(pts, up, champion.HAIR_TIP, champion.HAIR, champion.HAIR_ROOT), "head", detail=0.008, soften=6)
    champion.swept_hair(kit, HEAD, BUN)
    # The fringe, parted high on her left: one great wave over to her
    # right and down past the cheek, another behind it; on her left two
    # swept back over the ear into the bun.
    up = F + U * 0.7
    still(P3(0.09, -0.12, 0.2), [P3(-0.01, -0.36, 0.27), P3(-0.27, -0.33, 0.18), P3(-0.29, -0.2, -0.12)], 0.108, up, steps=11)
    still(P3(0.115, -0.15, 0.17), [P3(0.06, -0.35, 0.2), P3(-0.12, -0.36, 0.13), P3(-0.23, -0.27, -0.02)], 0.08, up)
    still(P3(0.05, -0.05, 0.235), [P3(-0.12, -0.17, 0.35), P3(-0.35, -0.12, 0.2), P3(-0.3, -0.02, -0.08)], 0.092, U + F * 0.2 - X * 0.3)
    still(P3(0.09, -0.11, 0.21), [P3(0.2, -0.32, 0.19), P3(0.28, -0.22, 0.08), P3(0.27, 0.0, 0.02)], 0.085, up + X * 0.5)
    still(P3(0.07, -0.03, 0.24), [P3(0.22, -0.1, 0.29), P3(0.31, 0.05, 0.13), P3(0.2, 0.2, -0.05)], 0.082, U + X * 0.7)
    for s in (-1, 1):
        still(P3(s * 0.205, 0.0, 0.09), [P3(s * 0.28, 0.1, 0.08), P3(s * 0.25, 0.2, -0.05), P3(s * 0.1, 0.25, -0.12)], 0.062, (s, 0.2, 0.2), thick=0.6)
    # Two long wavy locks in front of the ears, down over the scarf.
    for s, chain, drop in ((-1, "hair.r", 0.48), (1, "hair.l", 0.45)):
        a = P3(s * 0.215, -0.11, 0.1)
        strand(chain, a, [a + Vector((s * 0.2, -0.08, -drop * 0.22)), a + Vector((s * 0.1, -0.13, -drop * 0.55)), a + Vector((-s * 0.26, -0.16, -drop * 0.74)),
                          a + Vector((s * 0.02, -0.17, -drop * 1.0)), a + Vector((s * 0.06, -0.15, -drop * 1.12))], 0.058, (s * 0.5, -1, 0.1), steps=15, peak=0.5)
    champion.bun(kit, BUN, BUN_AXIS, 0.74)


# ----------------------------------------------------------------- gear


def pack(kit):
    """The olive pack, the blue bedroll across it and the tin mug."""
    pw, pd, ph = PACK_SIZE
    front, bottom = PACK_FRONT, PACK_BOTTOM
    cy, back = front + pd / 2, front + pd
    bind = (CHAINS["pack"][1], "chest", chain_bones("pack"))
    canvas = shade(PACK_LIGHT, PACK, PACK_DARK, bottom - 0.05, bottom + ph + 0.05)
    leather = shade(LEATHER_LIGHT, LEATHER, LEATHER_DARK, bottom + ph * 0.4, bottom + ph + 0.3)

    def add(obj, colour, **kw):
        kit.add(obj, colour, bind, **kw)

    def gold(z):
        return shade(GOLD_LIGHT, GOLD, GOLD_DARK, z - 0.06, z + 0.06)

    def buckle(x, y, z, w):
        add(slab((w, 0.04, w * 0.92), (x, y, z), bevel=0.012, name="buckle"), gold(z))
        add(slab((w * 0.5, 0.012, w * 0.44), (x, y + 0.02, z), bevel=0.005, name="hole"), LEATHER_DARK, edges=0)
    add(slab((pw, pd, ph), (0, cy, bottom + ph / 2), taper=(0.9, 0.9), bevel=0.07, name="bag"), canvas)
    add(slab((pw * 0.72, 0.12, ph * 0.56), (0, back + 0.03, bottom + ph * 0.36), taper=(0.94, 0.86), bevel=0.04, name="pocket"), canvas)
    add(slab((pw * 0.76, 0.145, ph * 0.28), (0, back + 0.034, bottom + ph * 0.6), taper=(0.92, 0.85), bevel=0.034, name="flap"),
        shade(PACK_LIGHT, PACK_LIGHT, PACK, bottom + ph * 0.42, bottom + ph * 0.7))
    add(slab((0.075, 0.03, ph * 0.3), (0, back + 0.092, bottom + ph * 0.34), bevel=0.01, name="tab"), leather)
    buckle(0, back + 0.112, bottom + ph * 0.48, 0.115)
    for s in (-1, 1):
        add(slab((0.1, pd * 0.72, ph * 0.5), (s * (pw / 2 + 0.018), cy, bottom + ph * 0.3), taper=(0.88, 0.9), bevel=0.034, name="side"), canvas)
    # The bedroll, its wool rolled in layers at the ends.
    length, rad = ROLL
    rz, ry = bottom + ph + rad * 0.86, cy + 0.02

    def ring(x, r):
        return ((x, ry, rz), rad * r, rad * r, 2)
    wool = planar.planar([ring(-length / 2, 0.86), ring(-length / 2 + 0.03, 1.0), ring(-0.2, 1.02), ring(-0.16, 0.92), ring(-0.12, 1.02), ring(0.12, 1.02),
                          ring(0.16, 0.92), ring(0.2, 1.02), ring(length / 2 - 0.03, 1.0), ring(length / 2, 0.86)], F, U, "bedroll", sides=14, bevel=0.012)

    def wool_colour(p, n):
        d, a = math.hypot(p.y - ry, p.z - rz) / rad, math.atan2(p.z - rz, p.y - ry) / math.tau
        if abs(p.x) > length / 2:
            return WOOL_DARK if ((d * 2.8 - a) % 1.0) < 0.28 else common.lerp(WOOL, WOOL_LIGHT, 0.4)
        return shade(WOOL_LIGHT, WOOL, WOOL_DARK, rz - rad, rz + rad)(p, n)
    add(wool, wool_colour)
    for s in (-1, 1):
        add(planar.patch(wool, (s, ry, rz), (-s, 0, 0), rad * 0.78, rings=3), wool_colour, detail=0.004)
        belt = planar.planar([ring(s * 0.16 - 0.036, 1.08), ring(s * 0.16 + 0.036, 1.08)], F, U, "belt", sides=14, bevel=0.01)
        add(belt, shade(LEATHER_LIGHT, LEATHER, LEATHER_DARK, rz - rad, rz + rad))
        add(slab((0.068, 0.03, 0.2), (s * 0.16, back + 0.008, bottom + ph * 0.83), bevel=0.01, name="strap"), leather)
        buckle(s * 0.16, back + 0.035, bottom + ph * 0.93, 0.105)
    mug(kit)


def mug(kit):
    """One oversized tin mug, hung by its handle from a red clip."""
    bone = "mug.1"
    clip = chibi.torus((0, 0, 0), 0.036, 0.0125, name="clip", axis="X", segs=(16, 8))
    for v in clip.data.vertices:
        v.co.z *= 1.75
    clip.data.transform(Matrix.Translation(MUG - Vector((0, 0, 0.055))))
    kit.add(clip, shade(RED_LIGHT, RED, RED, MUG.z - 0.12, MUG.z + 0.02), bone)
    at = MUG - Vector((0, 0, 0.265))
    first = len(kit.low)
    tin = shade(TIN_LIGHT, TIN, TIN_DARK, -0.12, 0.12)
    body = planar.planar([((0, 0, -0.105), 0.078, 0.078, 2), ((0, 0, -0.095), 0.09, 0.09, 2), ((0, 0, 0.075), 0.1, 0.1, 2), ((0, 0, 0.082), 0.108, 0.108, 2),
                          ((0, 0, 0.1), 0.108, 0.108, 2), ((0, 0, 0.1), 0.088, 0.088, 2), ((0, 0, 0.05), 0.084, 0.084, 2)], X, F, "mug", sides=14, bevel=0.006)
    kit.add(body, lambda p, n: TIN_DARK if math.hypot(p.x, p.y) < 0.088 and p.z > 0.04 else tin(p, n), bone)
    # It hangs by the bail over its rim.
    kit.add(chibi.torus((0, 0, 0.098), 0.062, 0.013, name="bail", axis="X", segs=(16, 6)), tin, bone)
    kit.transform(Matrix.Translation(at) @ Matrix.Rotation(0.14, 4, "X"), first)


def straps(kit):
    FIG.straps(kit, PACK_FRONT, CHEST_FRONT, x0=0.165)
    z = 1.7
    for s in (-1, 1):
        at = Vector((s * 0.182, CHEST_FRONT - 0.022, z))
        kit.add(slab((0.115, 0.032, 0.1), at, bevel=0.012, name="buckle"), shade(GOLD_LIGHT, GOLD, GOLD_DARK, z - 0.06, z + 0.06), "chest")
        kit.add(slab((0.06, 0.012, 0.048), at + Vector((0, -0.016, 0)), bevel=0.005, name="hole"), LEATHER_DARK, "chest", edges=0)


# ---------------------------------------------------------------- build


def wave_clip(rig):
    """Wave: her right hand up by her head, palm to the kids, the forearm
    swinging side to side, the left arm relaxed, a little lean and a nod.
    Cyclic."""
    rest = rig_anims.arms(down=72, elbow_l=14, elbow_r=0) + rig_anims.legs(wide=3) + rig_anims.torso(spine=-2, chest=0, head=4)

    def pose(swing, nod):
        return rest + rig_anims.P(upperarm_r=[("Y", 72 + 22)], lowerarm_r=[("Y", swing)], wrist_r=[("X", -75)], head=[("Y", -3), ("X", nod)], spine=[("Y", 3)])
    keys = [(0, pose(8, 0)), (6, pose(46, -3)), (12, pose(8, 0)), (18, pose(46, -3)), (24, pose(8, 0))]
    return rig_anims.action(rig, "Wave", keys, cyclic=True)


def build():
    rig = chibi.load_rig()
    PROP.stretch_rig(rig)
    outfit, top = Kit("Mum"), Kit("Mum_Hair")
    torso(outfit)
    scarf(outfit)
    limbs(outfit, rig)
    pack(outfit)
    straps(outfit)
    hair(top)
    top.transform(GROW)
    head = champion.skull("mum", HEAD, FACE, LOFT, dict(yaw=1.5, pitch=-0.2, size=1.5, tilt=0.5), ((0, -0.24, -0.1), (0.029, 0.027, 0.021)))
    head.data.transform(GROW)
    chains = {chain: (parent, [(GROW @ Vector(j)) if chain.startswith("hair") else Vector(j) for j in joints])
              for chain, (parent, joints) in CHAINS.items()}
    champion.build("mum", rig, [outfit, top], head, FACE, chains, animate=wave_clip, states=("open", "closed"))


if __name__ == "__main__":
    build()
