"""Nela, the little sister: a champion made from camping gear (the hero
restyle, .scratch/hero-restyle). Modelled from her champion sheet
(art/reference/concept-2026-10/21): honey-blond hair swept up into a big
bouncy bun, two loose locks round a cheeky grin, a white tee with a blue
heart, puffy purple trousers with one big diamond a leg, hiking boots, a
plum pack with her plush bunny on top, a shepherd's crook rising from it
with a brass lantern always lit, and a great root-wood slingshot.

Built on the KayKit adventurer rig so its 76 animations work, plus her
own clips (hero_clips.py). Everything is modelled in the final, stretched
space with the champion kit (planar.py). Her hair, bun, pack and lantern
swing on spring chains (CHAINS).
Output: nela.glb, nela_clips.json and her face atlas.

The body, the bake and the export are champion.py's (DRAFT=1 there)."""

import math
import os
import sys

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

import bpy  # noqa: E402,F401 (bmesh comes with it)
import bmesh  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

from lib import common  # noqa: E402
from characters import champion, chibi, face_paint, head_loft, planar  # noqa: E402
from characters.champion import (GOLD, GOLD_DARK, GOLD_LIGHT, HAIR, HAIR_ROOT, HAIR_TIP, LEATHER, LEATHER_DARK, LEATHER_LIGHT,  # noqa: E402
                                 WOOD, WOOD_DARK, WOOD_LIGHT)
from characters.planar import F, U, X, Kit, shade, slab  # noqa: E402

PROP = chibi.Proportions(legs=1.62, spine=1.02, arms=1.08)
HEAD_SCALE = 1.3        # 3.6 heads to the hairline, as the sheet
FIG = champion.Figure(PROP)
Z, AX = FIG.Z, FIG.AX

TEE, TEE_LIGHT, TEE_DARK = (0.86, 0.87, 0.93), (1.0, 0.99, 0.97), (0.58, 0.58, 0.74)
HEART, HEART_LIGHT = (0.1, 0.46, 0.9), (0.34, 0.68, 1.0)
PANTS, PANTS_LIGHT, PANTS_DARK = (0.49, 0.18, 0.5), (0.7, 0.36, 0.7), (0.25, 0.08, 0.31)
DIAMOND = (0.98, 0.88, 0.72)
PACK, PACK_LIGHT, PACK_DARK = (0.5, 0.13, 0.36), (0.72, 0.28, 0.52), (0.26, 0.05, 0.2)
BAND, BAND_LIGHT, BAND_DARK = (0.46, 0.16, 0.52), (0.66, 0.34, 0.74), (0.24, 0.06, 0.32)
PINK, PINK_LIGHT = (0.88, 0.24, 0.38), (1.0, 0.5, 0.58)
RED, RED_LIGHT = (0.86, 0.16, 0.16), (1.0, 0.42, 0.32)
PLUSH, PLUSH_LIGHT, PLUSH_DARK = (0.92, 0.83, 0.68), (1.0, 0.96, 0.86), (0.66, 0.52, 0.42)
BRASS, BRASS_LIGHT, BRASS_DARK = (0.72, 0.48, 0.14), (1.0, 0.84, 0.42), (0.38, 0.21, 0.07)
GLOW = common.srgb((1.0, 0.6, 0.2))             # as the camp's lantern posts

SHOULDER_Z, NECK_Z = FIG.shoulder_z, FIG.neck_z
HEM = Z(0.7)                                    # the tee's
PACK_SIZE = (0.54, 0.32, 0.54)                  # (width, depth, height)
PACK_FRONT, PACK_BOTTOM = 0.155, NECK_Z - 0.58
CHEST_FRONT = -0.186
HOOK = Vector((0.74, 0.3, 1.93))                # where the lantern hangs: the game looks down from the front, so well out past her hair

HEAD = chibi.HeadFrame((0, -0.02, 1.49), (0.215, 0.235, 0.225))
GROW = champion.grow(NECK_Z, HEAD_SCALE)
# The bun sits on the back of the crown and leans back.
BUN, _ = HEAD.point(math.pi, 0.98, 0.028)
BUN_AXIS = Vector((0.0, 0.62, 0.78)).normalized()

# Spring chains: what hangs or sticks out swings on short bones, moved by
# the game's SpringChainModifier (tuned in resources/heroes/nela.tres).
# name -> (parent bone, joints; the hair's before GROW). The locks weight
# along their own centre lines.
CHAINS = {
    "hair.front": ("head", [(0, -0.21, 1.66), (0, -0.29, 1.63), (0, -0.32, 1.54)]),
    "hair.l": ("head", [(0.22, -0.12, 1.55), (0.27, -0.17, 1.38), (0.3, -0.18, 1.2)]),
    "hair.r": ("head", [(-0.22, -0.12, 1.55), (-0.27, -0.17, 1.38), (-0.3, -0.18, 1.2)]),
    "hair.bun": ("head", [tuple(BUN), tuple(BUN + BUN_AXIS * 0.27)]),
    "pack": ("chest", [(0, 0.27, NECK_Z - 0.06), (0, 0.33, NECK_Z - 0.32), (0, 0.38, PACK_BOTTOM)]),
    # The crook is lashed to her back; only the lantern swings.
    "lantern": ("chest", [tuple(HOOK), tuple(HOOK - Vector((0, 0, 0.4)))]),
}


def chain_bones(chain):
    return chibi.chain_bones(chain, CHAINS[chain][1])


# From the sheet's face close-up: big round blue eyes, short arched brows
# with one cocked high, a wide open grin, rosy cheeks and four big
# freckles a side. Rounder and softer than Leo's.
FACE = face_paint.FaceLayout(
    size=0.3, eye_x=0.09, eye_z=-0.034, eye_w=0.054, eye_h=0.049, eye_tilt=0.1, lid=0.14, iris_r=0.035, look=(0.003, 0.0),
    iris=(0.16, 0.7, 1.0), iris_dark=(0.0, 0.14, 0.62), lash=(0.16, 0.07, 0.05), lash_width=0.013, wing=0.009, lower_lash=0.15,
    eyeshadow_alpha=0.0, socket=(0.86, 0.5, 0.4), socket_alpha=0.3, lid_fold=0.3, nose_shadow=0.15, nostril_alpha=0.15,
    brows=((0.032, 0.36, 0.019, 0.016), (0.014, 0.3, 0.019, 0.01)), brow_len=0.062, brow_colour=(0.42, 0.2, 0.07), brow_alpha=1.0,
    nose_z=-0.1, nose_w=0.02, mouth_z=-0.154, mouth_w=0.068, smile=6.0, smirk=0.2, open_mouth=0.036, lip_upper=0.003,
    lip_lower=0.007, lip_colour=(0.92, 0.48, 0.42), lip_dark=(0.34, 0.07, 0.07), tongue=(0.92, 0.36, 0.32), chin_z=-0.215,
    skin_shadow=(0.8, 0.42, 0.32), light_colour=(1.0, 0.9, 0.76), blush=(1.0, 0.4, 0.34), blush_alpha=0.6, blush_pos=(0.125, -0.095),
    contour=0.08, plane_light=0.8, face_half_w=0.198, catch2=0.0, flush_alpha=0.35, freckle_colour=(0.8, 0.33, 0.2), teeth=0.55,
    freckles=[(s * x + dx * 0.0015, z + dz * 0.0015) for s in (-1, 1) for x, z in ((0.1, -0.09), (0.124, -0.086), (0.112, -0.108), (0.136, -0.104))
              for dx, dz in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1))])
# Leo's build, rounder: fuller low cheeks and a small soft chin.
LOFT = head_loft.HeadLoft(
    sections=((0.228, 0.02, -0.02, 0.02, 2.0, 2.0), (0.215, 0.1, -0.1, 0.115, 2.0, 2.0), (0.185, 0.158, -0.16, 0.18, 2.05, 2.05),
              (0.13, 0.196, -0.2, 0.222, 2.15, 2.1), (0.08, 0.209, -0.222, 0.234, 2.25, 2.15), (0.03, 0.213, -0.23, 0.232, 2.35, 2.2),
              (-0.03, 0.216, -0.232, 0.215, 2.4, 2.25), (-0.08, 0.219, -0.235, 0.195, 2.4, 2.3), (-0.125, 0.207, -0.235, 0.17, 2.4, 2.3),
              (-0.165, 0.178, -0.23, 0.14, 2.4, 2.3), (-0.195, 0.138, -0.218, 0.1, 2.4, 2.25), (-0.215, 0.09, -0.19, 0.06, 2.3, 2.2),
              (-0.228, 0.03, -0.14, 0.03, 2.2, 2.1)),
    nose_top=-0.052, nose_tip_z=-0.094, nose_base_z=-0.113, nose_h=0.006, nose_bridge_h=0.0, nose_w=(0.005, 0.012),
    nose_side=0.02, alae=0.0, cheek=0.01, cheek_pos=(0.12, -0.1), eye_inset=0.005, eye_plate=(1.1, 1.3), brow_shelf=0.005)


# ---------------------------------------------------------------- body


def torso(kit):
    FIG.neck(kit)
    top = NECK_Z
    h = top - HEM

    def ring(t, w, d, sq, y=0.0):
        return ((0, y, HEM + t * h), w, d, sq)
    tee = planar.planar([ring(0.0, 0.226, 0.182, 2.7, -0.005), ring(0.12, 0.224, 0.18, 2.7, -0.004), ring(0.4, 0.206, 0.168, 2.6),
                         ring(0.66, 0.226, 0.175, 2.7, -0.005), ring(0.84, 0.215, 0.158, 2.6), ring(0.95, 0.168, 0.132, 2.3, 0.005),
                         ring(1.0, 0.126, 0.112, 2.2, 0.01)], name="tee", sides=12, bevel=0.03)

    def tee_colour(p, n):
        c = shade(TEE_LIGHT, TEE, TEE_DARK, HEM - 0.25 * h, top + 0.02)(p, n)
        return common.lerp(c, TEE_DARK, 0.45) if p.z < HEM + 0.035 else c
    kit.add(tee, tee_colour, FIG.torso_weights, edges=0.2)
    hz, hr = HEM + 0.52 * h, 0.1

    def heart_colour(p, n):
        u, w = p.x / hr * 1.25, (p.z - hz) / hr * 1.25 + 0.08
        heart = (u * u + w * w - 0.62) ** 3 < 1.6 * u * u * w ** 3
        return common.lerp(HEART, HEART_LIGHT, max(0.0, min(1.0, 0.4 + 0.6 * w))) if heart else tee_colour(p, n)
    kit.add(planar.patch(tee, (0, -1, hz), (0, 1, 0), hr), heart_colour, FIG.torso_weights, detail=0.003, edges=0)
    kit.add(chibi.torus((0, 0.008, top - 0.004), 0.114, 0.017, name="collar", segs=(20, 6)), common.lerp(TEE_DARK, TEE, 0.6), "chest")
    waist = shade(PANTS_LIGHT, PANTS, PANTS_DARK, Z(0.4), Z(0.85))
    seat = planar.planar([((0, 0, Z(0.5)), 0.19, 0.15), ((0, 0, Z(0.56)), 0.24, 0.185), ((0, 0, HEM + 0.03), 0.205, 0.162)], name="seat", sides=12,
                         bevel=0.02)
    kit.add(seat, waist, "hips", edges=0.3)


def limbs(kit, rig):
    for s in (-1, 1):
        def along(*a):
            return FIG.along(s, *a)
        cuff = 0.385
        sleeve = planar.planar([(along(0.1, -0.02), 0.1, 0.082), (along(0.21, -0.004), 0.118, 0.112), (along(cuff - 0.045), 0.126, 0.124),
                                (along(cuff), 0.131, 0.129)], F, U, "sleeve", sides=10, bevel=0.02)
        edge = AX(cuff - 0.045)
        body = shade(TEE_LIGHT, TEE, TEE_DARK, SHOULDER_Z - 0.17, SHOULDER_Z + 0.1)
        kit.add(sleeve, lambda p, n: common.lerp(body(p, n), TEE_DARK, 0.45) if abs(p.x) > edge or n.x * s > 0.9 else body(p, n), FIG.arm_weights,
                edges=0.2)
        FIG.arm(kit, s)
        FIG.leg(kit, s)
        trousers(kit, s)
        FIG.sock(kit, s)
        FIG.boots(kit, s, PINK, PINK_LIGHT)
    FIG.hands(kit, rig, GRIP * 1.25)


def trousers(kit, s):
    """Puffy trousers, fullest low down, gathered into a padded band."""
    lo, hip = Z(0.31) + 0.02, Z(0.52)
    x = s * 0.182

    def at(t, dx=0.0):
        return (x + s * dx, -0.004, lo + 0.05 + t * (hip - lo - 0.05))
    puff = planar.planar([(at(-0.08), 0.122, 0.13, 2.3), (at(0.07), 0.172, 0.18, 2.5), (at(0.24, 0.004), 0.184, 0.192, 2.6), (at(0.6, -0.004), 0.164, 0.178, 2.6),
                          (at(1.0, -0.03), 0.15, 0.174, 2.6), (at(1.45, -0.065), 0.132, 0.165, 2.6)], name="puff", sides=12, bevel=0.03)
    cloth = shade(PANTS_LIGHT, PANTS, PANTS_DARK, lo - 0.02, hip + 0.22)

    def folds(p, n):
        # Two soft gathers running down into the band.
        a = math.atan2(p.x - x, p.y)
        near = max(0.0, 1.0 - (p.z - lo) / 0.16)
        return common.lerp(cloth(p, n), PANTS_DARK, 0.45 * near * max(0.0, math.sin(a * 7 + s)))
    kit.add(puff, folds, FIG.leg_weights, detail=0.01, edges=0.25)
    band = planar.planar([((s * 0.176, 0, lo - 0.012), 0.112, 0.12, 2.4), ((s * 0.176, 0, lo + 0.004), 0.134, 0.143, 2.4),
                          ((s * 0.176, 0, lo + 0.052), 0.136, 0.145, 2.4), ((s * 0.176, 0, lo + 0.068), 0.115, 0.124, 2.4)], name="band", sides=12, bevel=0.012)
    kit.add(band, shade(PANTS_LIGHT, common.lerp(PANTS, PANTS_LIGHT, 0.4), PANTS, lo - 0.03, lo + 0.09), FIG.leg_weights, edges=0.6)
    # One big cream diamond a leg, front and back.
    dz, r = at(0.5)[2], 0.128
    for face in (-1, 1):
        dx = x + s * 0.02

        def diamond(p, n):
            d = abs(p.x - dx) / 0.088 + abs(p.z - dz) / 0.118
            return DIAMOND if 0.68 < d < 1.0 else cloth(p, n)
        kit.add(planar.patch(puff, (dx, face, dz), (0, -face, 0), r, rings=5), diamond, FIG.leg_weights, detail=0.0035, edges=0)


# ----------------------------------------------------------------- hair


def hair(kit):
    c, r = HEAD.c, HEAD.r

    def P3(x, y, z):
        return c + Vector((x, y, z))

    # The hair swept up to the bun is one form, gathered into broad
    # ridges that run to it, like a pumpkin's.
    axis = (BUN - c).normalized()
    e1 = axis.cross(X).normalized()

    def ridge(p):
        """0 in a groove, 1 on a ridge."""
        d = p - c
        return abs(math.cos(math.atan2(d.dot(X), d.dot(e1)) * 5))

    def colour(p, n):
        d = p - c
        g = noise.noise(Vector((math.atan2(d.dot(X), d.dot(e1)) * 6, d.length, 2.0)))
        base = common.lerp(HAIR_ROOT, HAIR, max(0.3, min(1.0, 0.6 + (p.z - c.z) * 2.6)))
        base = common.lerp(base, HAIR_TIP, 0.35 * ridge(p) ** 3)
        base = common.lerp(base, HAIR_ROOT, 0.7 * (1 - ridge(p)) ** 2)
        return common.lerp(base, HAIR_TIP if g > 0 else HAIR_ROOT, min(0.25, abs(g) * 0.6))
    shell = chibi.ellipsoid(c + Vector((0, 0.024, 0.008)), (r.x + 0.034, r.y + 0.03, r.z + 0.03), name="shell", segs=(56, 30))
    for v in shell.data.vertices:
        d = v.co - c
        rim = max(0.0, 1.0 - max(0.0, d.normalized().dot(axis)) ** 6)
        v.co += d.normalized() * 0.022 * (ridge(v.co) ** 0.6 - 0.6) * rim
    bm = bmesh.new()
    bm.from_mesh(shell.data)
    # Open at the face, over the ears and below the nape.
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if (v.co.y < c.y - 0.02 and v.co.z < c.z + 0.1) or v.co.z < c.z - 0.2
                               or (v.co.y < c.y + 0.07 and v.co.z < c.z + 0.02)], context="VERTS")
    bm.to_mesh(shell.data)
    bm.free()
    chibi.decimate_tris(shell, 1500)
    kit.add(shell, colour, "head", soften=2, edges=0)

    def strand(chain, root, controls, width, up, **shape):
        champion.strand(kit, chain, chain_bones(chain), root, controls, width, up, **shape)

    # Two locks a side tucked back over the ear close its edge.
    for s in (-1, 1):
        for root, controls, width in (((0.2, -0.13, 0.12), ((0.29, -0.02, 0.17), (0.3, 0.13, 0.08), (0.17, 0.25, 0.02)), 0.07),
                                      ((0.215, -0.02, 0.07), ((0.275, 0.07, 0.09), (0.27, 0.14, -0.08), (0.13, 0.23, -0.2)), 0.052)):
            up = (s, 0.15, 0.25)
            obj, pts = planar.lock(P3(s * root[0], *root[1:]), [P3(s * x, y, z) for x, y, z in controls], width, up, thick=0.6)
            kit.add(obj, planar.lock_paint(pts, up, HAIR_TIP, HAIR, HAIR_ROOT), "head", detail=0.008, soften=6)
    # The fringe: parted high on her left, sweeping down to her right in
    # two great locks, a smaller one falling to her left.
    up = F + U * 0.6
    strand("hair.front", P3(0.09, -0.12, 0.215), [P3(-0.03, -0.33, 0.27), P3(-0.24, -0.33, 0.16), P3(-0.3, -0.19, -0.03)], 0.088, up)
    strand("hair.front", P3(0.13, -0.15, 0.185), [P3(0.06, -0.36, 0.22), P3(-0.09, -0.37, 0.12), P3(-0.17, -0.3, 0.02)], 0.075, up)
    strand("hair.front", P3(0.02, -0.06, 0.24), [P3(-0.14, -0.22, 0.31), P3(-0.31, -0.18, 0.17), P3(-0.31, -0.08, 0.0)], 0.078, U + F * 0.2)
    strand("hair.front", P3(0.1, -0.13, 0.205), [P3(0.2, -0.29, 0.21), P3(0.27, -0.25, 0.1), P3(0.25, -0.17, 0.0)], 0.07, up + X * 0.4)
    strand("hair.front", P3(0.08, -0.05, 0.235), [P3(0.2, -0.17, 0.27), P3(0.3, -0.12, 0.13), P3(0.28, -0.05, 0.02)], 0.068, U + X * 0.6)
    # The two loose locks in front of her ears, down past the chin.
    for s, chain, drop in ((-1, "hair.r", 0.34), (1, "hair.l", 0.31)):
        a = P3(s * 0.222, -0.105, 0.085)
        strand(chain, a, [a + Vector((s * 0.09, -0.09, -drop * 0.3)), a + Vector((s * 0.075, -0.12, -drop * 0.7)), a + Vector((-s * 0.09, -0.12, -drop * 0.95)),
                          a + Vector((s * 0.1, -0.06, -drop * 1.25))], 0.05, (s * 0.6, -1, 0.1), steps=13, peak=0.4)
    bun(kit)


def bun(kit):
    """The big bouncy bun: fat loops of hair rising from a purple band."""
    axis = BUN_AXIS
    side = X
    back = axis.cross(side).normalized()
    back = back if back.y > 0 else -back

    def at(up, out=0.0, angle=0.0):
        return BUN + axis * up + (side * math.sin(angle) + back * math.cos(angle)) * out
    core = chibi.ellipsoid(at(0.115), (0.15, 0.15, 0.118), name="core", segs=(14, 10))
    kit.add(core, common.lerp(HAIR_ROOT, HAIR, 0.6), "hair.bun.1")
    # (turn about the axis, 0 behind; reach out; height; width)
    for angle, out, top, width in ((0.0, 0.165, 0.2, 0.115), (1.05, 0.17, 0.19, 0.115), (-1.05, 0.17, 0.19, 0.115), (2.1, 0.155, 0.215, 0.115),
                                   (-2.1, 0.155, 0.215, 0.115), (3.14, 0.13, 0.235, 0.105), (0.25, 0.09, 0.27, 0.088)):
        controls = [at(-0.02, out * 1.5, angle), at(top * 1.35, out * 1.6, angle), at(top * (1.2 if out > 0.14 else 0.92), -0.015, angle)]
        up = (at(0.12, 1.0, angle) - at(0.12)).normalized() + axis * 0.6
        obj, pts = planar.lock(at(0.0, 0.045, angle), controls, width, up, peak=0.6, blunt=0.5, thick=0.7, steps=10)
        kit.add(obj, planar.lock_paint(pts, up, HAIR_TIP, HAIR, HAIR_ROOT), "hair.bun.1", detail=0.008, soften=6)
    band = chibi.torus((0, 0, 0), 0.088, 0.03, name="band", segs=(18, 8))
    band.data.transform(Matrix.Translation(at(0.012)) @ Matrix((side, back, axis)).transposed().to_4x4())
    kit.add(band, shade(BAND_LIGHT, BAND, BAND_DARK, BUN.z - 0.08, BUN.z + 0.09), "head")


# ----------------------------------------------------------------- gear


def pack(kit):
    """The plum pack with her bunny riding on top."""
    pw, pd, ph = PACK_SIZE
    front, bottom = PACK_FRONT, PACK_BOTTOM
    cy, cz, back = front + pd / 2, bottom + ph / 2, front + pd
    bind = (CHAINS["pack"][1], "chest", chain_bones("pack"))
    canvas = shade(PACK_LIGHT, PACK, PACK_DARK, bottom - 0.05, bottom + ph + 0.05)
    leather = shade(LEATHER_LIGHT, LEATHER, LEATHER_DARK, bottom, bottom + ph)

    def add(obj, colour, **kw):
        kit.add(obj, colour, bind, **kw)
    add(slab((pw, pd, ph), (0, cy, cz), taper=(0.88, 0.88), bevel=0.065, name="bag"), canvas)
    add(slab((pw * 0.95, pd * 1.1, ph * 0.18), (0, cy + 0.012, bottom + ph * 0.96), taper=(0.9, 0.86), bevel=0.04, name="lid",
             rot=Matrix.Rotation(-0.08, 4, "X")), shade(PACK_LIGHT, PACK_LIGHT, PACK, bottom + ph * 0.8, bottom + ph * 1.08))
    add(slab((pw * 0.66, 0.11, ph * 0.4), (0, back + 0.028, bottom + ph * 0.27), taper=(0.94, 0.8), bevel=0.032, name="pocket"), canvas)
    add(slab((pw * 0.7, 0.13, ph * 0.12), (0, back + 0.032, bottom + ph * 0.48), bevel=0.026, name="flap"),
        shade(PACK_LIGHT, PACK_LIGHT, PACK, bottom + ph * 0.4, bottom + ph * 0.54))
    for s in (-1, 1):
        add(slab((0.11, pd * 0.7, ph * 0.42), (s * (pw / 2 + 0.024), cy, bottom + ph * 0.26), taper=(0.88, 0.9), bevel=0.032, name="side"), canvas)
        add(slab((0.062, 0.03, ph * 0.5), (s * pw * 0.24, back + 0.01, bottom + ph * 0.8), bevel=0.01, name="strap", rot=Matrix.Rotation(0.1, 4, "X")), leather)
        add(slab((0.1, 0.045, 0.085), (s * pw * 0.24, back + 0.056, bottom + ph * 0.62), bevel=0.014, name="buckle"),
            shade(GOLD_LIGHT, GOLD, GOLD_DARK, bottom + ph * 0.52, bottom + ph * 0.7))
    bunny(add, Vector((-0.17, cy + 0.03, bottom + ph * 1.05 + 0.125)))


def bunny(add, at):
    """Her plush bunny, leaning out behind her right shoulder (the lantern
    has the left), its long ears hanging."""
    fur = shade(PLUSH_LIGHT, PLUSH, PLUSH_DARK, at.z - 0.2, at.z + 0.14)
    turn = Matrix.Translation(at) @ Matrix.Rotation(math.pi + 0.55, 4, "Z")      # -Y, its face, turned to look behind and to her right

    def put(obj, colour, **kw):
        obj.data.transform(turn)
        add(obj, colour, **kw)
    put(chibi.ellipsoid((0, 0, 0), (0.148, 0.128, 0.122), name="bunny", segs=(18, 12)), fur)
    put(chibi.ellipsoid((0, -0.085, -0.035), (0.075, 0.06, 0.055), name="muzzle", segs=(12, 8)), PLUSH_LIGHT)
    put(chibi.ellipsoid((0, -0.145, -0.012), (0.024, 0.014, 0.016), name="bunnynose", segs=(8, 6)), (0.95, 0.5, 0.54))
    for s in (-1, 1):
        put(chibi.ellipsoid((s * 0.068, -0.112, 0.018), (0.021, 0.015, 0.027), name="bunnyeye", segs=(10, 8)), (0.12, 0.05, 0.05))
        put(chibi.ellipsoid((s * 0.07, -0.05, -0.14), (0.05, 0.055, 0.045), name="paw", segs=(10, 8)), PLUSH)
        ear = planar.planar([((s * 0.07, 0.0, 0.095), 0.04, 0.032), ((s * 0.15, 0.0, 0.1), 0.05, 0.036), ((s * 0.205, 0.0, 0.0), 0.066, 0.036),
                             ((s * 0.222, 0.0, -0.13), 0.074, 0.036), ((s * 0.226, 0.0, -0.23), 0.058, 0.032), ((s * 0.226, 0.0, -0.265), 0.03, 0.02)],
                            name="ear", sides=10, bevel=0.012)
        put(ear, fur)


def crook(kit):
    """A shepherd's crook lashed to the pack, for the lantern."""
    foot = Vector((0.15, 0.31, PACK_BOTTOM + 0.36))
    path = chibi.sweep(foot, [Vector((0.33, 0.4, 1.62)), Vector((0.4, 0.4, 2.42)), Vector((0.8, 0.33, 2.5)), HOOK + Vector((0.1, -0.01, 0.1)),
                              HOOK + Vector((-0.035, 0.005, -0.02))], steps=13)
    stick = planar.roll(path, [0.047 - 0.0012 * i for i in range(len(path))], (-0.3, 1, 0), name="crook", sides=8, flat=1.0)

    def bark(p, n):
        c = common.lerp(WOOD_DARK, WOOD, max(0.0, min(1.0, (p.z - 1.3) / 0.5)))
        g = noise.noise(Vector((p.x * 22, p.y * 22, p.z * 4)))
        c = common.lerp(c, WOOD_DARK if g > 0 else WOOD_LIGHT, min(0.45, abs(g) * 0.9))
        return common.lerp(c, WOOD_LIGHT, 0.4 * max(0.0, n.z))
    kit.add(stick, bark, "chest")


def lantern(kit):
    """The brass lantern on the crook. Returns its glass, which glows."""
    def ring(z, r):
        return (HOOK + Vector((0, 0, z)), r, r, 2)
    brass = shade(BRASS_LIGHT, BRASS, BRASS_DARK, HOOK.z - 0.42, HOOK.z + 0.02)

    def add(obj, **kw):
        kit.add(obj, brass, "lantern.1", **kw)
    add(chibi.torus(HOOK + Vector((0, 0, -0.035)), 0.042, 0.012, name="ring", axis="Y", segs=(14, 6)))
    add(planar.planar([ring(-0.07, 0.03), ring(-0.095, 0.036), ring(-0.1, 0.062), ring(-0.145, 0.1), ring(-0.155, 0.128), ring(-0.185, 0.128),
                       ring(-0.192, 0.09)], X, F, "cap", sides=12, bevel=0.007))
    add(planar.planar([ring(-0.352, 0.09), ring(-0.36, 0.124), ring(-0.392, 0.124), ring(-0.402, 0.096), ring(-0.422, 0.09)], X, F, "base", sides=12,
                      bevel=0.007))
    for k in range(6):
        a = (k + 0.5) / 6 * math.tau
        o = Vector((math.cos(a), math.sin(a), 0)) * 0.1
        add(planar.planar([ring(-0.185, 0.0125), ring(-0.362, 0.0125)], X, F, "bar", sides=4, bevel=0))
        for part in (kit.low[-1], kit.high[-1]):
            part.data.transform(Matrix.Translation(o))
    glass = planar.planar([ring(-0.18, 0.084), ring(-0.27, 0.09), ring(-0.36, 0.084)], X, F, "Nela_LanternGlow", sides=12, bevel=0)
    chibi.rigid(glass, "lantern.1")
    return glass


# The slingshot's grip radius; how far the fork's tips reach above the
# fist, how wide they stand and how far the handle goes below.
GRIP, FORK, SPREAD, TAIL = 0.042, 0.54, 0.165, 0.27


def slingshot(kit, rig):
    """A great fork of root wood in the handslot.r frame (+X runs down
    it, +Y is forward), spread to her sides, with one thick red band."""
    first = len(kit.low)

    def bark(p, n):
        t = max(0.0, min(1.0, (TAIL - p.x) / (TAIL + FORK)))
        c = common.lerp(WOOD_DARK, WOOD, min(1.0, t * 2.2)) if t < 0.45 else common.lerp(WOOD, WOOD_LIGHT, (t - 0.45) / 0.55 * 0.6)
        g = noise.noise(Vector((p.x * 4, p.y * 30, p.z * 30)))
        return common.lerp(c, WOOD_DARK if g > 0 else WOOD_LIGHT, min(0.4, abs(g) * 0.8))

    def add(obj, colour, **kw):
        kit.add(obj, colour, "hand.r", **kw)
    r = GRIP
    add(planar.planar([((TAIL, 0, 0), r * 1.08, r * 1.08, 2.2), ((0.1, 0, 0), r, r, 2.2), ((-0.16, 0, 0), r * 1.1, r * 1.12, 2.2), ((-0.25, 0, 0), r * 1.1, r * 1.7, 2.2)],
                      (0, 1, 0), (0, 0, 1), "handle", sides=8, bevel=0.01), bark)
    tips = []
    for s in (-1, 1):
        tip = Vector((-FORK, 0.0, s * SPREAD))
        path = chibi.sweep(Vector((-0.2, 0, s * 0.01)), [Vector((-0.3, 0, s * SPREAD * 0.75)), Vector((-0.4, 0, s * SPREAD * 1.08)), tip], steps=6)
        add(planar.roll(path, [0.05, 0.05, 0.047, 0.045, 0.045, 0.046], (0, 1, 0), name="prong", sides=8, flat=1.0), bark)
        # The pale cut end, and the band's turns round the prong.
        add(chibi.cylinder(tip + Vector((-0.024, 0, 0)), 0.034, 0.012, name="cut", axis="X", segments=8), common.lerp(WOOD_LIGHT, (1, 0.9, 0.66), 0.5))
        tie = tip + Vector((0.055, 0, 0))
        add(planar.planar([(tie + Vector((-0.024, 0, 0)), 0.056, 0.056, 2), (tie + Vector((0.024, 0, 0)), 0.056, 0.056, 2)], (0, 1, 0), (0, 0, 1), "tie", sides=8,
                          bevel=0.008), shade(RED_LIGHT, RED, RED, -0.05, 0.08, 1))
        tips.append(tie)
    a, b = tips
    band = chibi.sweep(a + Vector((0, -0.045, 0.02)), [a + Vector((0.05, -0.1, 0.09)), b + Vector((0.05, -0.1, -0.09)), b + Vector((0, -0.045, -0.02))], steps=7)
    add(planar.roll(band, [0.022] * 7, (1, 0, 0), name="rubber", sides=6, flat=0.8), common.lerp(RED, RED_LIGHT, 0.25))
    w = r * 1.28
    wrap = planar.planar([((-0.2, 0, 0), w, w, 2), ((0.2, 0, 0), w, w, 2)], (0, 1, 0), (0, 0, 1), "wrap", sides=10, bevel=0.006)
    add(wrap, lambda p, n: BAND_DARK if (p.x * 15 + 0.35 * math.atan2(p.z, p.y) / math.tau) % 1.0 < 0.16 else shade(BAND_LIGHT, BAND, BAND, -0.06, 0.06)(p, n))
    kit.transform(chibi.bone_frame(rig, "handslot.r"), first)


def buckles(kit):
    """The two square buckles on her pack straps."""
    z = SHOULDER_Z - 0.09
    for s in (-1, 1):
        at = Vector((s * 0.142, CHEST_FRONT - 0.024, z))
        add = kit.add
        add(slab((0.105, 0.03, 0.1), at, bevel=0.012, name="buckle"), shade(GOLD_LIGHT, GOLD, GOLD_DARK, z - 0.07, z + 0.07), "chest")
        add(slab((0.052, 0.012, 0.048), at + Vector((0, -0.015, 0)), bevel=0.005, name="hole"), LEATHER_DARK, "chest", edges=0)


def build():
    rig = chibi.load_rig()
    PROP.stretch_rig(rig)
    outfit, top, weapon = Kit("Nela"), Kit("Nela_Hair"), Kit("Nela_Sling")
    torso(outfit)
    limbs(outfit, rig)
    pack(outfit)
    crook(outfit)
    glass = lantern(outfit)
    FIG.straps(outfit, PACK_FRONT, CHEST_FRONT, x0=0.135)
    buckles(outfit)
    hair(top)
    top.transform(GROW)
    slingshot(weapon, rig)
    head = champion.skull("nela", HEAD, FACE, LOFT, dict(yaw=1.5, pitch=-0.22, size=1.6, tilt=0.5), ((0, -0.236, -0.098), (0.03, 0.026, 0.021)))
    head.data.transform(GROW)
    chains = {chain: (parent, [(GROW @ Vector(j)) if chain.startswith("hair") else Vector(j) for j in joints])
              for chain, (parent, joints) in CHAINS.items()}
    champion.build("nela", rig, [outfit, top, weapon], head, FACE, chains, glow=(glass, GLOW))


if __name__ == "__main__":
    build()
