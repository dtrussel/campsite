"""Leo, the big brother (the player): a champion made from camping gear
(the hero restyle, .scratch/hero-restyle). Modelled from his champion
sheet (art/reference/concept-2026-10/20): blond hair bursting out of a
backwards navy cap, a cocky grin, a blue tee with a pine badge, teal
shorts with fat cuffs, big hiking boots, a brass compass, a pack with
the bedroll across the top like shoulder armour, and a walking stick
with a knotted root head that he swings like a hammer.

Built on the KayKit adventurer rig so its 76 animations work, plus his
own clips (hero_clips.py). Everything is modelled in the final, stretched
space with the champion kit (planar.py). His hair and pack swing on
spring chains (CHAINS).
Output: leo.glb, leo_clips.json and his face atlas.

DRAFT=1 previews without the bake or the export (about 30 s)."""

import math
import os
import sys

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

from lib import common, paint_bake, preview  # noqa: E402
from characters import chibi, face_atlas, face_paint, head_loft, hero_clips, planar  # noqa: E402
from characters.planar import F, U, X, Kit, lock, lock_paint, ramp, roll, shade, slab  # noqa: E402

PROP = chibi.Proportions(legs=1.38, spine=1.08, arms=1.12)
HEAD_SCALE = 1.32       # 3.4 heads tall; the sheet is 3.3
FIST, BOOT = 1.14, 1.42

SKIN, SKIN_SHADE = (0.99, 0.72, 0.53), (0.82, 0.43, 0.32)
ARM, ARM_SHADE = (0.93, 0.63, 0.46), (0.73, 0.36, 0.25)     # the same skin; the head is graded deeper than the outfit
HAIR_TIP, HAIR, HAIR_ROOT = (0.98, 0.84, 0.46), (0.9, 0.6, 0.2), (0.52, 0.26, 0.08)
TEE, TEE_LIGHT, TEE_DARK = (0.22, 0.55, 0.96), (0.5, 0.8, 1.0), (0.12, 0.29, 0.7)
SHORTS, SHORTS_LIGHT, SHORTS_DARK = (0.06, 0.47, 0.5), (0.2, 0.68, 0.64), (0.03, 0.24, 0.32)
CUFF, CUFF_LIGHT, CUFF_DARK = (0.3, 0.7, 0.64), (0.5, 0.86, 0.76), (0.12, 0.42, 0.44)
CAP, CAP_LIGHT, CAP_DARK = (0.13, 0.18, 0.46), (0.28, 0.36, 0.74), (0.06, 0.08, 0.24)
CREAM, GOLD, GOLD_DARK = (0.98, 0.92, 0.74), (0.98, 0.74, 0.26), (0.62, 0.36, 0.1)
LEATHER, LEATHER_LIGHT, LEATHER_DARK = (0.54, 0.29, 0.13), (0.78, 0.47, 0.21), (0.29, 0.14, 0.07)
PACK, PACK_LIGHT, PACK_DARK = (0.42, 0.47, 0.18), (0.62, 0.66, 0.28), (0.22, 0.26, 0.11)
RED, RED_LIGHT, RED_DARK = (0.86, 0.27, 0.16), (1.0, 0.5, 0.26), (0.5, 0.11, 0.1)
WOOD, WOOD_LIGHT, WOOD_DARK = (0.5, 0.29, 0.14), (0.82, 0.57, 0.3), (0.26, 0.13, 0.07)
SOCK, SOCK_DARK = (0.97, 0.92, 0.8), (0.72, 0.62, 0.5)
LEAF, LEAF_LIGHT, LEAF_DARK = (0.46, 0.76, 0.2), (0.8, 0.95, 0.35), (0.16, 0.42, 0.14)
ROPE, ROPE_DARK = (0.95, 0.78, 0.46), (0.6, 0.4, 0.18)


def Z(z):
    """A rest-pose height -> its height on the stretched rig."""
    return PROP.z(z)


def AX(x):
    """A rest-pose distance out along the arm -> on the stretched rig."""
    return abs(PROP.x(x, 1.1))


SHOULDER_Z, NECK_Z = Z(1.107), Z(1.22)
# The pack and the bedroll: (width, depth, height), and (length, radius).
PACK_SIZE, ROLL = (0.64, 0.34, 0.64), (0.96, 0.135)
PACK_FRONT, PACK_BOTTOM = 0.175, Z(0.62) + 0.02

HEAD = chibi.HeadFrame((0, -0.02, 1.49), (0.215, 0.235, 0.225))
# The head is modelled at the kit's size (1.24 is the neck) and grown.
GROW = Matrix.Translation(Vector((0, 0, NECK_Z + 0.045))) @ Matrix.Scale(HEAD_SCALE, 4) @ Matrix.Translation(-Vector((0, 0, 1.24)))

# Spring chains: what hangs or sticks out swings on two short bones each,
# moved by the game's SpringChainModifier (tuned in resources/heroes/
# leo.tres). name -> (parent bone, joints; the hair's before GROW). The
# locks weight along their own centre lines.
CHAINS = {
    "hair.front": ("head", [(0, -0.21, 1.64), (0, -0.29, 1.62), (0, -0.33, 1.54)]),
    "hair.back": ("head", [(0, 0.2, 1.49), (0, 0.27, 1.4), (0, 0.34, 1.3)]),
    "hair.l": ("head", [(0.2, 0.03, 1.54), (0.26, 0.05, 1.46), (0.33, 0.08, 1.37)]),
    "hair.r": ("head", [(-0.2, 0.03, 1.54), (-0.26, 0.05, 1.46), (-0.33, 0.08, 1.37)]),
    "pack": ("chest", [(0, 0.3, NECK_Z - 0.03), (0, 0.375, (NECK_Z + PACK_BOTTOM) / 2), (0, 0.45, PACK_BOTTOM)]),
}


def chain_bones(chain):
    return chibi.chain_bones(chain, CHAINS[chain][1])


# From the sheet's face close-up: blue eyes under low thick brows, one
# cocked; a round button nose; a lopsided grin with teeth; three big
# freckles a side. The features are a touch bigger than drawn, so the
# attitude survives the game's camera.
FACE = face_paint.FaceLayout(
    size=0.3, eye_x=0.09, eye_z=-0.032, eye_w=0.055, eye_h=0.044, eye_tilt=0.1, lid=0.22, iris_r=0.034, look=(0.003, 0.0),
    iris=(0.16, 0.68, 1.0), iris_dark=(0.0, 0.12, 0.6), lash=(0.18, 0.08, 0.05), lash_width=0.012, wing=0.003, lower_lash=0.15,
    eyeshadow_alpha=0.0, socket=(0.84, 0.46, 0.36), socket_alpha=0.4, lid_fold=0.3, nose_shadow=0.2, nostril_alpha=0.2,
    brows=((0.024, 0.42, 0.025, 0.012), (0.01, 0.42, 0.025, 0.008)), brow_len=0.072, brow_colour=(0.33, 0.14, 0.05), brow_alpha=1.0,
    nose_z=-0.1, nose_w=0.022, mouth_z=-0.156, mouth_w=0.066, smile=5.5, smirk=0.3, open_mouth=0.028, lip_upper=0.003,
    lip_lower=0.007, lip_colour=(0.88, 0.46, 0.38), lip_dark=(0.3, 0.06, 0.06), tongue=(0.88, 0.34, 0.3), chin_z=-0.215,
    skin_shadow=(0.78, 0.38, 0.28), light_colour=(1.0, 0.9, 0.74), blush=(1.0, 0.42, 0.32), blush_alpha=0.45, blush_pos=(0.125, -0.1),
    contour=0.16, plane_light=0.8, face_half_w=0.198, catch2=0.0, flush_alpha=0.35, freckle_colour=(0.72, 0.31, 0.18), teeth=0.6,
    freckles=[(s * x + dx * 0.0015, z + dz * 0.0015) for s in (-1, 1) for x, z in ((0.098, -0.092), (0.124, -0.098), (0.108, -0.114))
              for dx, dz in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1))])
# A round cranium, full cheeks low on the face and a short, firm jaw.
LOFT = head_loft.HeadLoft(
    sections=((0.228, 0.02, -0.02, 0.02, 2.0, 2.0), (0.215, 0.1, -0.1, 0.115, 2.0, 2.0), (0.185, 0.158, -0.16, 0.18, 2.05, 2.05),
              (0.13, 0.196, -0.2, 0.222, 2.2, 2.1), (0.08, 0.209, -0.222, 0.234, 2.35, 2.15), (0.03, 0.212, -0.23, 0.232, 2.5, 2.2),
              (-0.03, 0.213, -0.232, 0.215, 2.55, 2.25), (-0.08, 0.214, -0.234, 0.195, 2.55, 2.3), (-0.125, 0.2, -0.235, 0.17, 2.55, 2.3),
              (-0.165, 0.176, -0.232, 0.14, 2.65, 2.35), (-0.195, 0.143, -0.222, 0.1, 2.7, 2.3), (-0.215, 0.096, -0.194, 0.06, 2.4, 2.2),
              (-0.228, 0.03, -0.14, 0.03, 2.2, 2.1)),
    nose_top=-0.052, nose_tip_z=-0.094, nose_base_z=-0.113, nose_h=0.008, nose_bridge_h=0.002, nose_w=(0.006, 0.014),
    nose_side=0.02, alae=0.0, cheek=0.008, cheek_pos=(0.12, -0.095), eye_inset=0.006, eye_plate=(1.1, 1.3), brow_shelf=0.009)


# ------------------------------------------------------------- weights


def arm_weights(p):
    s, ax = ("l" if p.x > 0 else "r"), abs(p.x)
    out, low, hand = ramp(ax, AX(0.21), 0.07), ramp(ax, AX(0.45), 0.05), ramp(ax, AX(0.77), 0.03)
    return {"chest": 1 - out, "upperarm." + s: out * (1 - low), "lowerarm." + s: out * low * (1 - hand), "wrist." + s: out * hand}


def leg_weights(p):
    s = "l" if p.x > 0 else "r"
    thigh, shin = 1 - ramp(p.z, Z(0.52), 0.08), 1 - ramp(p.z, Z(0.292), 0.06)
    return {"hips": 1 - thigh, "upperleg." + s: thigh * (1 - shin), "lowerleg." + s: thigh * shin}


def torso_weights(p):
    a, b = ramp(p.z, Z(0.62), 0.08), ramp(p.z, Z(0.9), 0.1)
    return {"hips": 1 - a, "spine": a * (1 - b), "chest": a * b}


# ---------------------------------------------------------------- body


def torso(kit):
    kit.add(planar.planar([((0, 0.01, NECK_Z - 0.12), 0.1, 0.095, 2), ((0, 0.0, NECK_Z + 0.1), 0.095, 0.09, 2)], name="neck", sides=10),
            shade(ARM, ARM_SHADE, ARM_SHADE, NECK_Z - 0.05, NECK_Z + 0.35), "chest")
    # The tee: a boxy, slightly flared kid's shirt, broad planes front and
    # back, softened by wide round edges.
    hem, top = Z(0.55), NECK_Z
    h = top - hem

    def ring(t, w, d, sq, y=0.0):
        return ((0, y, hem + t * h), w, d, sq)
    tee = planar.planar([ring(0.0, 0.262, 0.212, 2.8, -0.01), ring(0.1, 0.26, 0.21, 2.8, -0.007), ring(0.36, 0.232, 0.19, 2.6),
                         ring(0.64, 0.262, 0.205, 2.8, -0.01), ring(0.84, 0.245, 0.175, 2.7), ring(0.95, 0.18, 0.14, 2.3, 0.005),
                         ring(1.0, 0.13, 0.115, 2.2, 0.01)], name="tee", sides=12, bevel=0.03)
    ez, er = hem + 0.45 * h, 0.108

    def tee_colour(p, n):
        c = shade(TEE_LIGHT, TEE, TEE_DARK, hem - 0.2 * h, top + 0.06)(p, n)
        if p.z < hem + 0.05:
            c = common.lerp(c, TEE_DARK, 0.45)
        elif p.z > top - 0.022:
            c = common.lerp(TEE_DARK, TEE, 0.5)
        return c
    kit.add(tee, tee_colour, torso_weights, edges=0.4)

    def badge_colour(p, n):
        # A pine in a cream round: one shape, readable small.
        u, w = p.x / er, (p.z - ez) / er
        pine = any(lo <= w <= hi and abs(u) < half * (hi - w) / (hi - lo)
                   for lo, hi, half in ((-0.5, 0.15, 0.62), (-0.1, 0.5, 0.5), (0.25, 0.82, 0.36)))
        trunk = -0.75 < w < -0.45 and abs(u) < 0.12
        return (0.1, 0.4, 0.26) if pine else LEATHER if trunk else CREAM
    kit.add(planar.patch(tee, (0, -1, ez), (0, 1, 0), er), badge_colour, torso_weights, detail=0.003)
    kit.add(chibi.torus((0, 0.008, top - 0.004), 0.118, 0.018, name="collar", segs=(20, 6)), common.lerp(TEE_DARK, TEE, 0.6), "chest")
    seat = planar.planar([((0, 0, Z(0.46)), 0.2, 0.15), ((0, 0, Z(0.52)), 0.235, 0.18), ((0, 0, Z(0.6)), 0.238, 0.186)], name="seat", sides=12)
    kit.add(seat, shade(SHORTS_LIGHT, SHORTS, SHORTS_DARK, Z(0.42), Z(0.75)), "hips")


def limbs(kit, rig):
    for s in (-1, 1):
        side = "l" if s > 0 else "r"

        def along(x, z=0.0, y=0.0):
            return Vector((s * AX(x), y, SHOULDER_Z + z))
        cuff = 0.4
        sleeve = planar.planar([(along(0.1, -0.02), 0.112, 0.09), (along(0.22, -0.004), 0.132, 0.126), (along(cuff - 0.05), 0.142, 0.14),
                                (along(cuff), 0.147, 0.146)], F, U, "sleeve", sides=10, bevel=0.022)
        edge = AX(cuff - 0.05)
        body = shade(TEE_LIGHT, TEE, TEE_DARK, SHOULDER_Z - 0.17, SHOULDER_Z + 0.15)
        kit.add(sleeve, lambda p, n: common.lerp(body(p, n), TEE_DARK, 0.45) if abs(p.x) > edge or n.x * s > 0.9 else body(p, n), arm_weights,
                edges=0.4)
        # Slim above the elbow, a strong forearm: a champion's weight is at
        # the ends of the limbs. A fat leather bracer hides the wrist.
        arm = planar.planar([(along(0.27), 0.078, 0.078), (along(0.4), 0.072, 0.074), (along(0.45), 0.072, 0.072),
                             (along(0.53, 0.0, 0.004), 0.092, 0.088), (along(0.66), 0.088, 0.082), (along(0.8), 0.076, 0.07)], F, U, "arm",
                            sides=10, bevel=0.02)
        kit.add(arm, shade(ARM, ARM, ARM_SHADE, SHOULDER_Z - 0.11, SHOULDER_Z + 0.05), arm_weights, edges=0.3)
        band = planar.planar([(along(0.615), 0.098, 0.092), (along(0.635), 0.109, 0.103), (along(0.735), 0.113, 0.107), (along(0.755), 0.102, 0.096)],
                             F, U, "bracer", sides=10, bevel=0.01)
        kit.add(band, shade(LEATHER_LIGHT, LEATHER, LEATHER_DARK, SHOULDER_Z - 0.11, SHOULDER_Z + 0.1), "lowerarm." + side)
        # Leg: skin shows only between the shorts and the sock.
        lx = s * 0.17
        knee, hip = Z(0.292), Z(0.52)
        leg = planar.planar([((lx, 0, 0.16), 0.075, 0.08), ((lx, 0.012, 0.16 + (knee - 0.16) * 0.55), 0.092, 0.1),
                             ((lx, -0.004, knee), 0.085, 0.09), ((lx, 0, knee + (hip - knee) * 0.4), 0.096, 0.1), ((lx * 0.9, 0, hip), 0.1, 0.1)],
                            name="leg", sides=10, bevel=0.02)
        kit.add(leg, shade(ARM, ARM, ARM_SHADE, 0.1, hip), leg_weights, edges=0.3)
        # Shorts: a stiff flared trapezoid with a thick turned-up cuff.
        lo = knee + 0.02
        short = planar.planar([((s * 0.18, -0.003, lo + 0.05), 0.138, 0.152, 3.0), ((s * 0.172, 0, (lo + hip) / 2 + 0.03), 0.137, 0.157, 2.9),
                               ((s * 0.137, 0, hip), 0.13, 0.16, 2.7), ((s * 0.09, 0, hip + 0.05), 0.12, 0.14, 2.6)], name="shorts",
                              sides=12, bevel=0.022)

        def shorts_colour(p, n):
            # A pocket's stitched mouth, front and outside.
            c = shade(SHORTS_LIGHT, SHORTS, SHORTS_DARK, lo, hip + 0.16)(p, n)
            r = math.hypot(p.x - s * 0.27, p.z - (hip + 0.03))
            return common.lerp(c, SHORTS_LIGHT, 0.7) if p.y < -0.05 and abs(r - 0.12) < 0.005 else c
        kit.add(short, shorts_colour, leg_weights, detail=0.008, edges=0.5)
        cuffs = planar.planar([((s * 0.183, -0.005, lo), 0.15, 0.163, 3.2), ((s * 0.183, -0.005, lo + 0.012), 0.162, 0.176, 3.2),
                               ((s * 0.181, -0.005, lo + 0.082), 0.157, 0.171, 3.2), ((s * 0.18, -0.005, lo + 0.092), 0.142, 0.156, 3.2)],
                              name="cuff", sides=12, bevel=0.01)
        kit.add(cuffs, shade(CUFF_LIGHT, CUFF, CUFF_DARK, lo - 0.04, lo + 0.13), leg_weights)
        top = 0.222 * BOOT * 0.85
        sock = planar.planar([((lx, 0.01, top - 0.03), 0.1, 0.105), ((lx, 0.01, top), 0.122, 0.127), ((lx, 0.01, top + 0.045), 0.124, 0.129),
                              ((lx, 0.01, top + 0.068), 0.098, 0.102)], name="sock", sides=10, bevel=0.014)
        kit.add(sock, shade(SOCK, SOCK, SOCK_DARK, top - 0.03, top + 0.05), "lowerleg." + side)
        boot(kit, s, side)
    hands(kit, rig)


def hands(kit, rig):
    """Big closed fists: the right one round the staff (in the hand slot's
    frame, so it fits the grip whatever the arm does), the left loose."""
    def skin(lo, hi, axis):
        return shade(ARM, ARM, ARM_SHADE, lo, hi, axis)
    slot = chibi.bone_frame(rig, "handslot.r")
    first = len(kit.low)
    for part in planar.grip_fist(GRIP * 1.3, FIST):
        kit.add(part, skin(-0.16, 0.08, 2), "hand.r")
    kit.transform(slot, first)
    # A ball of wrist, so the fist never parts from the bracer.
    ball = chibi.ellipsoid((-AX(0.775), 0, SHOULDER_Z), (0.075, 0.078, 0.07), name="wrist", segs=(10, 8))
    kit.add(ball, ARM, "wrist.r")
    first = len(kit.low)
    for part in planar.fist(FIST):
        kit.add(part, skin(-0.15, 0.04, 2), "hand.l")
    kit.transform(Matrix.Translation((AX(0.765), 0, SHOULDER_Z)), first)


def boot(kit, s, side):
    """A planar hiking boot: one wedge-shaped upper, a padded collar, a
    thick pale sole and two fat red laces."""
    k, h, x = BOOT, 0.85 * BOOT, s * 0.172
    bone = "foot." + side

    def sec(y, z, w, d):
        return ((x, y * k, z * h), w * k, d * h)
    upper = planar.planar([sec(-0.215, 0.062, 0.056, 0.032), sec(-0.168, 0.078, 0.092, 0.056), sec(-0.09, 0.094, 0.099, 0.074),
                           sec(-0.03, 0.112, 0.09, 0.092), sec(0.06, 0.112, 0.085, 0.092), sec(0.108, 0.1, 0.064, 0.076)], X, U, "upper",
                          sides=10, bevel=0.018)

    def leather(p, n):
        c = shade(LEATHER_LIGHT, LEATHER, LEATHER_DARK, -0.02, 0.26 * h)(p, n)
        # A darker toe cap and heel counter.
        return common.lerp(c, LEATHER_DARK, 0.4) if p.y < -0.158 * k + 0.3 * (p.z - 0.08) or p.y > 0.078 * k else c
    kit.add(upper, leather, bone)
    collar = planar.planar([sec(0.008, 0.186, 0.088, 0.093 / 0.85), sec(0.008, 0.2, 0.097, 0.102 / 0.85), sec(0.008, 0.218, 0.097, 0.102 / 0.85),
                            sec(0.008, 0.23, 0.086, 0.09 / 0.85)], X, F, "collar", sides=10, bevel=0.01)
    kit.add(collar, shade(LEATHER_LIGHT, LEATHER_LIGHT, LEATHER, 0.17 * h, 0.23 * h), bone)
    sole = chibi.sole_slab(x, -0.053 * k, 0.112 * k, 0.184 * k, 0.055 * h, 0.028 * h, bevel=0.014, segments=18)
    for v in sole.data.vertices:
        v.co.z += 0.03 * k * max(0.0, (-v.co.y - 0.13 * k) / (0.1 * k)) ** 2
    kit.add(sole, shade(SOCK, common.lerp(SOCK, LEATHER, 0.25), common.lerp(SOCK, LEATHER, 0.6), 0.0, 0.055 * h), bone)
    for i in range(2):
        lace = slab((0.135 * k, 0.036 * k, 0.03 * k), (x, (-0.132 + 0.048 * i) * k, (0.155 + 0.03 * i) * h), bevel=0.012, rot=Matrix.Rotation(-0.65, 4, "X"),
                    name="lace")
        kit.add(lace, lambda p, n: common.lerp(RED, RED_LIGHT, max(0.0, n.z) * 0.7), bone)


# ----------------------------------------------------------------- head


def skull():
    """The head and ears, before GROW (the face atlas reads it there)."""
    face_paint.paint_face(FACE, FACE_PNG)
    obj = head_loft.build_head(HEAD, FACE, LOFT, SKIN, SKIN_SHADE, SKIN_SHADE)
    chibi.face_uv(obj, HEAD, FACE)
    ears = [head_loft.ear(HEAD, s, yaw=1.5, pitch=-0.22, size=1.75, tilt=0.6, colour=SKIN, shade=SKIN_SHADE) for s in (-1, 1)]
    # A round button nose, turned up a little.
    nose = chibi.ellipsoid(HEAD.c + Vector((0, -0.238, -0.099)), (0.034, 0.03, 0.0235), name="nose", segs=(20, 14), rot=Matrix.Rotation(0.25, 3, "X"))
    common.color_by(nose, lambda p, n: common.lerp(common.lerp(SKIN, (1.0, 0.52, 0.4), 0.42), SKIN_SHADE, 0.7 * max(0.0, -n.z)))
    for part in ears + [nose]:
        chibi.no_face_uv(part)
    return common.join([obj] + ears + [nose], "Leo_Head")


FACE_PNG = os.path.join(common.ROOT, "build", "art_faces", "leo_face.png")


def hair_and_cap(kit):
    c, r = HEAD.c, HEAD.r
    cc = c + Vector((0, 0.018, 0.03))
    cr = Vector((r.x + 0.048, r.y + 0.045, r.z + 0.035))
    slope, bz = 0.2, c.z + 0.055

    def band_z(y):
        return bz - slope * (y - c.y)

    def seam(p):
        """0..1: how close to one of the cap's six panel seams."""
        a = math.atan2(p.x - cc.x, p.y - cc.y) / (math.tau / 6) + 0.5
        return max(0.0, 1 - abs((a % 1.0) - 0.5) * 2 * 0.52 * math.hypot(p.x - cc.x, p.y - cc.y) / 0.008)
    dome = chibi.ellipsoid(cc, cr, name="cap", segs=(28, 18))
    bm = bmesh.new()
    bm.from_mesh(dome.data)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, c.y, bz), plane_no=Vector((0, slope, 1)).normalized(),
                           clear_inner=True)
    bm.to_mesh(dome.data)
    bm.free()
    cloth = shade(CAP_LIGHT, CAP, CAP_DARK, bz - 0.03, cc.z + cr.z + 0.03)
    kit.add(dome, lambda p, n: common.lerp(cloth(p, n), CAP_DARK, 0.75 * seam(p)), "head", detail=0.006)
    kit.add(chibi.ellipsoid(cc + Vector((0, 0, cr.z)), (0.036, 0.036, 0.022), name="button", segs=(8, 6)), GOLD, "head")
    ring = chibi.hem_ring((0, 0, 0), (cr.x - 0.002, cr.y - 0.002), 0.02, name="band", segs=(28, 6))
    ring.data.transform(Matrix.Translation((cc.x, cc.y, band_z(cc.y) + 0.008)) @ Matrix.Rotation(-math.atan(slope), 4, "X"))
    kit.add(ring, common.lerp(CAP_DARK, CAP, 0.4), "head")
    # The brim: long, thick and kicked up behind, off to his left.
    brim = chibi.ellipsoid((0, 0, 0), (0.19, 0.18, 0.026), name="brim", segs=(20, 8))
    for v in brim.data.vertices:
        v.co.z -= v.co.x ** 2 * 1.9
    brim.data.transform(Matrix.Translation(Vector((0.05, c.y + cr.y - 0.03, band_z(c.y + cr.y) + 0.02))) @ Matrix.Rotation(-0.22, 4, "Z")
                        @ Matrix.Rotation(math.radians(28), 4, "X") @ Matrix.Translation((0, 0.1, 0)))
    side = (Matrix.Rotation(-0.22, 3, "Z") @ Matrix.Rotation(math.radians(28), 3, "X")) @ U
    kit.add(brim, lambda p, n: common.lerp(RED_DARK, RED, 0.6) if n.dot(side) < -0.35 else common.lerp(CAP, CAP_LIGHT, 0.4), "head")
    # Close hair at the temples and nape, under the locks, and the mound of
    # it that has pushed out of the cap's opening.
    shell = chibi.ellipsoid(c + Vector((0, 0.03, 0.0)), (r.x + 0.014, r.y + 0.006, r.z), name="shell", segs=(20, 14))
    bm = bmesh.new()
    bm.from_mesh(shell.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y < c.y - 0.03 or v.co.z < c.z - 0.13], context="VERTS")
    bm.to_mesh(shell.data)
    bm.free()
    kit.add(shell, HAIR_ROOT, "head")
    mound = chibi.ellipsoid(c + Vector((-0.01, -0.155, 0.135)), (0.165, 0.115, 0.085), name="mound", segs=(16, 10))
    kit.add(mound, lambda p, n: common.lerp(common.lerp(HAIR_ROOT, HAIR, 0.55), HAIR_ROOT, max(0.0, min(1.0, 0.5 + noise.noise(p * 40)))), "head")

    def P3(x, y, z):
        return c + Vector((x, y, z))

    def strand(chain, root, controls, width, up, **shape):
        obj, pts = lock(root, controls, width, up, **shape)
        kit.add(obj, lock_paint(pts, up, HAIR_TIP, HAIR, HAIR_ROOT), (pts, "head", chain_bones(chain)), detail=0.008, soften=6)
    # Few, big, banana-shaped locks. The fringe sweeps up and to his right
    # in one rhythm: big, medium, small; one quiff stands straight up.
    up = F + U * 0.5
    strand("hair.front", P3(0.085, -0.19, 0.16), [P3(0.04, -0.37, 0.25), P3(-0.14, -0.37, 0.13), P3(-0.2, -0.29, 0.0)], 0.076, up)
    strand("hair.front", P3(0.12, -0.19, 0.135), [P3(0.14, -0.33, 0.2), P3(0.07, -0.35, 0.12), P3(0.005, -0.3, 0.05)], 0.058, up)
    strand("hair.front", P3(0.0, -0.17, 0.17), [P3(-0.09, -0.32, 0.3), P3(-0.27, -0.3, 0.2), P3(-0.3, -0.22, 0.06)], 0.07, up)
    strand("hair.front", P3(0.14, -0.17, 0.12), [P3(0.22, -0.28, 0.16), P3(0.23, -0.28, 0.08), P3(0.18, -0.25, 0.02)], 0.046, up)
    strand("hair.front", P3(0.06, -0.15, 0.19), [P3(0.08, -0.24, 0.36), P3(-0.03, -0.29, 0.4), P3(-0.15, -0.28, 0.33)], 0.062, F + U * 0.3, peak=0.5)
    strand("hair.r", P3(-0.17, -0.13, 0.09), [P3(-0.25, -0.2, 0.11), P3(-0.28, -0.19, 0.02), P3(-0.26, -0.15, -0.04)], 0.045, (-1, -0.6, 0.3))
    for s, chain in ((-1, "hair.r"), (1, "hair.l")):
        for (x, y, z), (dx, dy, dz), w in (((0.2, -0.1, 0.075), (0.035, -0.03, -0.165), 0.042), ((0.2, 0.09, 0.05), (0.15, 0.03, -0.15), 0.052),
                                           ((0.17, 0.14, 0.0), (0.12, 0.08, -0.17), 0.056)):
            a = P3(s * x, y, z)
            strand(chain, a, [a + Vector((s * dx * 0.9, dy * 0.4, dz * 0.4)), a + Vector((s * dx * 0.9, dy, dz * 0.85)),
                              a + Vector((s * dx * 1.35, dy * 1.4, dz))], w, (s, 0, 0.2))
    for x, drop, w in ((-0.13, 0.15, 0.058), (0.0, 0.19, 0.066), (0.13, 0.15, 0.058)):
        a = P3(x, 0.19, 0.0)
        strand("hair.back", a, [a + Vector((0, 0.06, -drop * 0.4)), a + Vector((x * 0.3, 0.07, -drop)), a + Vector((x * 0.7, 0.14, -drop * 1.15))], w,
               (0, 1, 0.2))


# ----------------------------------------------------------------- gear


def pack(kit):
    """The pack and the bedroll across it (the big shape behind him)."""
    pw, pd, ph = PACK_SIZE
    front, bottom = PACK_FRONT, PACK_BOTTOM
    cy, cz, back = front + pd / 2, bottom + ph / 2, front + pd
    bind = (CHAINS["pack"][1], "chest", chain_bones("pack"))
    canvas = shade(PACK_LIGHT, PACK, PACK_DARK, bottom - 0.05, bottom + ph + 0.05)
    leather = shade(LEATHER_LIGHT, LEATHER, LEATHER_DARK, bottom, bottom + ph)

    def add(obj, colour, **kw):
        kit.add(obj, colour, bind, **kw)
    add(slab((pw, pd, ph), (0, cy, cz), taper=(0.86, 0.88), bevel=0.07, name="bag"), canvas)
    add(slab((pw * 0.96, pd * 1.12, ph * 0.2), (0, cy + 0.015, bottom + ph * 0.96), taper=(0.9, 0.85), bevel=0.045, name="lid",
             rot=Matrix.Rotation(-0.08, 4, "X")), shade(PACK_LIGHT, PACK_LIGHT, PACK, bottom + ph * 0.8, bottom + ph * 1.08))
    add(slab((pw * 0.62, 0.12, ph * 0.42), (0, back + 0.03, bottom + ph * 0.29), taper=(0.94, 0.8), bevel=0.035, name="pocket"), canvas)
    add(slab((pw * 0.66, 0.14, ph * 0.13), (0, back + 0.035, bottom + ph * 0.51), bevel=0.028, name="flap"),
        shade(PACK_LIGHT, PACK_LIGHT, PACK, bottom + ph * 0.42, bottom + ph * 0.56))
    for s in (-1, 1):
        add(slab((0.13, pd * 0.72, ph * 0.44), (s * (pw / 2 + 0.03), cy, bottom + ph * 0.27), taper=(0.88, 0.9), bevel=0.035, name="side"), canvas)
        add(slab((0.06, 0.03, ph * 0.5), (s * pw * 0.22, back + 0.012, bottom + ph * 0.83), bevel=0.01, name="strap", rot=Matrix.Rotation(0.1, 4, "X")), leather)
        add(slab((0.1, 0.045, 0.09), (s * pw * 0.22, back + 0.06, bottom + ph * 0.65), bevel=0.014, name="buckle"),
            shade((1.0, 0.92, 0.55), GOLD, GOLD_DARK, bottom + ph * 0.55, bottom + ph * 0.72))
    # The bedroll: red wool with cream bands, its rolled layers at the ends.
    length, rad = ROLL
    rz, ry = bottom + ph * 1.06 + rad * 0.86 - 0.03, cy + 0.03

    def ring(x, r):
        return ((x, ry, rz), rad * r, rad * r, 2)
    wool = planar.planar([ring(-length / 2, 0.84), ring(-length / 2 + 0.03, 1.0), ring(-length * 0.27, 1.02), ring(-length * 0.22, 0.88),
                          ring(-length * 0.17, 1.03), ring(length * 0.17, 1.03), ring(length * 0.22, 0.88), ring(length * 0.27, 1.02),
                          ring(length / 2 - 0.03, 1.0), ring(length / 2, 0.84)], F, U, "bedroll", sides=14, bevel=0.012)

    def wool_colour(p, n):
        d, a = math.hypot(p.y - ry, p.z - rz) / rad, math.atan2(p.z - rz, p.y - ry) / math.tau
        if abs(p.x) > length / 2:
            return RED_DARK if ((d * 2.8 - a) % 1.0) < 0.28 else common.lerp(RED, RED_LIGHT, 0.4)
        c = shade(RED_LIGHT, RED, RED_DARK, rz - rad, rz + rad)(p, n)
        band = 0.35 < abs(p.x) / length < 0.43
        return common.lerp(CREAM, c, 0.25) if band else c
    add(wool, wool_colour)
    for s in (-1, 1):
        add(planar.patch(wool, (s, ry, rz), (-s, 0, 0), rad * 0.76, rings=3), wool_colour, detail=0.004)
        belt = planar.planar([ring(s * length * 0.22 - 0.03, 1.06), ring(s * length * 0.22 + 0.03, 1.06)], F, U, "belt", sides=14, bevel=0.01)
        add(belt, shade(LEATHER_LIGHT, LEATHER, LEATHER_DARK, rz - rad, rz + rad))
    # A rope coil on his right, a tin mug on his left.
    zc = bottom + ph * 0.48
    for i in range(2):
        add(chibi.torus((-(pw / 2 + 0.115 + 0.034 * i), cy, zc), 0.12 - i * 0.012, 0.027, name="rope", axis="X", segs=(18, 6)),
            lambda p, n: common.lerp(ROPE, ROPE_DARK, 0.6 * (math.sin(math.atan2(p.z - zc, p.y - cy) * 26) > 0)))
    mx = pw / 2 + 0.15
    mug = planar.planar([((mx, cy, bottom + ph * 0.36), 0.068, 0.068, 2), ((mx, cy, bottom + ph * 0.55), 0.08, 0.08, 2), ((mx, cy, bottom + ph * 0.57), 0.08, 0.08, 2),
                         ((mx, cy, bottom + ph * 0.55), 0.06, 0.06, 2)], X, F, "mug", sides=12, bevel=0.006)
    add(mug, shade((0.95, 0.97, 1.0), (0.7, 0.75, 0.83), (0.4, 0.44, 0.56), bottom + ph * 0.32, bottom + ph * 0.58))


def harness(kit):
    """Two broad straps and one big brass compass. No small clutter."""
    top, front = NECK_Z - 0.035, -0.222
    for s in (-1, 1):
        x = s * 0.155
        path = [Vector((x, PACK_FRONT + 0.02, top - 0.1)), Vector((x, 0.06, top + 0.014)), Vector((x, -0.09, top - 0.01)),
                Vector((x * 1.02, front + 0.018, top - 0.12)), Vector((x * 1.08, front - 0.002, SHOULDER_Z - 0.12)),
                Vector((x * 1.32, front + 0.045, Z(0.76))), Vector((x * 1.62, -0.05, Z(0.67)))]
        normals = [(0, 0.7, 0.7), (0, 0.2, 1), (0, -0.4, 1), (0, -1, 0.5), (0, -1, 0), (s * 0.4, -1, 0), (s, -0.5, 0)]
        strap = chibi.webbing(path, normals, width=0.05, thick=0.02, name="harness")
        kit.add(strap, shade(LEATHER_LIGHT, LEATHER, LEATHER_DARK, Z(0.66), top + 0.03), "chest")
    dial = Vector((0.162, front - 0.04, SHOULDER_Z - 0.115))
    case = planar.planar([(dial + Vector((0, 0.035, 0)), 0.076, 0.076, 2), (dial, 0.092, 0.092, 2), (dial - Vector((0, 0.022, 0)), 0.082, 0.082, 2),
                          (dial - Vector((0, 0.012, 0)), 0.064, 0.064, 2)], X, U, "compass", sides=16, bevel=0.006)

    def dial_colour(p, n):
        u, w = p.x - dial.x, p.z - dial.z
        if math.hypot(u, w) < 0.0635 and p.y < dial.y - 0.005:
            a, b = u * 0.3 + w * 0.954, w * 0.3 - u * 0.954
            if abs(b) < 0.017 * (1 - abs(a) / 0.054):
                return (0.9, 0.16, 0.1) if a > 0 else CAP
            return CREAM
        return shade((1.0, 0.94, 0.6), GOLD, GOLD_DARK, dial.z - 0.09, dial.z + 0.09)(p, n)
    kit.add(case, dial_colour, "chest", detail=0.004)


# The staff: how far its head reaches above the hand, and its radii.
STAFF_TOP, GRIP, KNOB = 0.88, 0.04, 0.105


def staff(kit, rig):
    """His walking stick, a great weapon with a knotted root for a head,
    in the handslot.r frame (+X runs down it). Leo_Attack strikes with
    the head (hero_clips.LEO_STAFF_HEAD)."""
    down = chibi.idle_hand_height(rig)
    secs, n = [], 13
    for i in range(n):
        t = i / (n - 1)
        x = down - t * (down + STAFF_TOP)
        up = max(0.0, -x) / STAFF_TOP
        r = GRIP * (0.95 + 0.25 * max(0.0, x) / down) + (KNOB - GRIP) * up ** 3
        away = min(1.0, max(0.0, abs(x) - 0.12) / 0.2)            # straight where he holds it
        bend = Vector((0, noise.noise(Vector((t * 5, 1, 0))), noise.noise(Vector((t * 5, 5, 0))))) * 0.08 * away
        secs.append((Vector((x, 0, 0)) + bend, r * (1 + 0.12 * (i % 2)), r * (1 + 0.12 * ((i + 1) % 2)), 2.2))

    def bark(p, n):
        t = max(0.0, min(1.0, (down - p.x) / (down + STAFF_TOP)))
        c = common.lerp(WOOD_DARK, WOOD, min(1.0, t * 1.8)) if t < 0.55 else common.lerp(WOOD, WOOD_LIGHT, (t - 0.55) / 0.45 * 0.7)
        g = noise.noise(Vector((p.x * 3.5, p.y * 30, p.z * 30)))
        return common.lerp(c, WOOD_DARK if g > 0 else WOOD_LIGHT, min(0.4, abs(g) * 0.8))

    def add(obj, colour, **kw):
        kit.add(obj, colour, "hand.r", **kw)
    first = len(kit.low)
    add(planar.planar(secs, (0, 1, 0), (0, 0, 1), "stick", sides=8, bevel=0.01), bark)
    end = secs[-1][0]
    add(knot(end + Vector((-0.02, 0, 0)), 0.135), bark)
    for a in (0.4, 2.5, 4.4):
        add(knot(end + Vector((0.105, math.cos(a) * 0.105, math.sin(a) * 0.105)), 0.062), bark)
    # A curled root like a horn, and one bright sprig: this branch is alive.
    horn, _ = lock(end + Vector((0.05, 0.05, 0.03)), [end + Vector((-0.1, 0.24, 0.06)), end + Vector((-0.25, 0.23, 0.05)), end + Vector((-0.31, 0.11, 0.03))],
                   0.062, (0, 0, 1), thick=1.1, name="horn")
    add(horn, bark)
    at = end + Vector((0.32, 0, 0))
    d, face = Vector((0, 0.35, 0.94)), Vector((-0.5, 0.8, -0.3))
    leaf, pts = lock(at + d * 0.03, [at + d * 0.14 + Vector((-0.12, 0, 0)), at + d * 0.3 + Vector((-0.02, 0, 0))], 0.062, face, thick=0.28, blunt=0.15,
                     name="leaf")
    add(leaf, lock_paint(pts, face, LEAF_LIGHT, LEAF, LEAF_DARK, streaks=0.5))
    # Red cord above and below the fist.
    r = GRIP * 1.32
    wrap = planar.planar([((-0.24, 0, 0), r, r, 2), ((0.24, 0, 0), r, r, 2)], (0, 1, 0), (0, 0, 1), "wrap", sides=10, bevel=0.006)
    add(wrap, lambda p, n: RED_DARK if (p.x * 15 + 0.35 * math.atan2(p.z, p.y) / math.tau) % 1.0 < 0.16 else shade(RED_LIGHT, RED, RED, -0.06, 0.06)(p, n))
    kit.transform(chibi.bone_frame(rig, "handslot.r"), first)


def knot(at, r):
    return planar.finish(chibi.ellipsoid(at, (r, r * 0.95, r * 0.9), name="knot", segs=(9, 6)), r * 0.12, angle=10)


# ---------------------------------------------------------------- build


def build():
    draft = bool(os.environ.get("DRAFT"))
    rig = chibi.load_rig()
    PROP.stretch_rig(rig)
    outfit, top, weapon = Kit("Leo"), Kit("Leo_Hair"), Kit("Leo_Stick")
    torso(outfit)
    limbs(outfit, rig)
    pack(outfit)
    harness(outfit)
    hair_and_cap(top)
    top.transform(GROW)
    staff(weapon, rig)
    kits = [outfit, top, weapon]
    meshes = [kit.join() for kit in kits]
    head = skull()
    head.data.transform(GROW)
    chibi.rigid(head, "head")
    for chain, (parent, joints) in CHAINS.items():
        place = GROW if chain.startswith("hair") else Matrix.Identity(4)
        chibi.add_chain(rig, chain, [place @ Vector(j) for j in joints], parent)
    dense_head = chibi.lowpoly(head, 6000)
    meshes.insert(1, head)
    for obj in meshes:
        obj.parent = rig
        obj.modifiers.new("Armature", "ARMATURE").object = rig
    only = os.environ.get("CLIPS")
    clips = hero_clips.add_clips(rig, "leo", only=only.split(",") if only else None)

    crown, chin = ((GROW @ Vector((0, 0, HEAD.c.z + z))).z for z in (0.228, -0.228))
    print("leo: crown %.3f m, %.2f heads tall" % (crown, crown / (crown - chin)))
    chibi.report(meshes)
    if draft:
        for kit in kits:
            chibi.quick_material(kit.twin)
            kit.twin.hide_render = False
            transfer_colour(kit)
        chibi.quick_material(head, overlay=(FACE_PNG, "FaceUV"))
        previews(rig, meshes, 480)
        return
    params = dict(size=1024, ao_distance=0.2, ao_strength=0.62, noise_scale=5.0, stroke_strength=0.1,
                  light=(1.16, 1.07, 0.94), shadow=(0.42, 0.34, 0.62), foot_darken=0.45, foot_height=crown * 0.55, key_light=(-0.45, -0.6, 0.8),
                  key_strength=0.55, cavity=0.3, curvature_tint=((0.72, 0.52, 0.55), (1.12, 1.1, 1.1), 0.7))
    for kit in kits:
        kit.paint(**dict(params, foot_darken=0.28 if kit is outfit else 0.0))
    # The head: warm shadows, soft occlusion, and every state of the face.
    skin = dict(params, ao_strength=0.4, ao_distance=0.06, overlay=(FACE_PNG, "FaceUV"), cavity=0.3, shadow=(0.86, 0.56, 0.5), key_strength=0.3,
                edge_strength=0.15, curvature_tint=((0.9, 0.7, 0.64), (1.05, 1.03, 1.02), 0.45), foot_darken=0.0)
    deep = (1.05, 1.15, 0.92)
    cells = face_atlas.bake_cells(head, dense_head, FACE, skin, name="leo")
    face_uvs = face_atlas.save_face_uv(head)
    paint_bake.paint(head, source="attribute", high=dense_head, **skin)
    planar.grade_material(head, *deep)
    face_atlas.finish(head, face_uvs, FACE, {state: planar.grade(cell, *deep) for state, cell in cells.items()}, "leo")

    rig.data.pose_position = "POSE"
    common.export_glb(os.path.join(common.OUT_DIR, "leo.glb"), [rig] + meshes, animations=True, image_format="WEBP")
    if not only:
        hero_clips.write_record("leo", clips)
    print("leo tris:", common.triangle_count(meshes))
    previews(rig, meshes, 900)


def transfer_colour(kit):
    """Draft previews: the twin's colours, posed with the low mesh's
    weights."""
    twin = kit.twin
    mod = twin.modifiers.new("Weights", "DATA_TRANSFER")
    mod.object = kit.mesh
    mod.use_vert_data = True
    mod.data_types_verts = {"VGROUP_WEIGHTS"}
    mod.vert_mapping = "POLYINTERP_NEAREST"
    for group in kit.mesh.vertex_groups:
        twin.vertex_groups.new(name=group.name)
    common.apply_all_modifiers(twin)
    twin.parent = kit.mesh.parent
    twin.modifiers.new("Armature", "ARMATURE").object = kit.mesh.parent
    kit.mesh.hide_render = True


def previews(rig, meshes, size):
    rig.data.pose_position = "POSE"
    rig.animation_data_create()
    shown = [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.hide_render]
    rig.animation_data.action = bpy.data.actions["Leo_Idle"]
    for name, azimuth, elevation in (("front", 0, 4), ("three_quarter", 24, 6), ("side", 90, 4), ("back", 180, 8)):
        preview.render(shown, "leo_" + name, frame=1, elevation=elevation, azimuth=azimuth, size=size, samples=12)
    face = [o for o in shown if o.name.startswith(("Leo_Head", "Leo_Hair"))]
    preview.render(face, "leo_face", frame=1, elevation=4, azimuth=14, size=size, samples=12)


if __name__ == "__main__":
    build()
