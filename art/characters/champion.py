"""What every champion hero shares (the hero restyle): the figure's
measures and weights, arms, legs, fists, boots and pack straps, the head,
and the way from the parts to the game model. The forms and the paint
come from planar.py; each hero's own script (leo.py, nela.py) adds the
clothes, the hair and the hero gear.

DRAFT=1 previews without the bake or the export (about 40 s);
CLIPS=Leo_Idle,... keys only the clips named."""

import os

import bpy
from mathutils import Matrix, Vector

from characters import chibi, face_atlas, face_paint, head_loft, hero_clips, planar
from characters.planar import F, U, X, ramp, roll, shade, slab  # noqa: F401
from lib import common, paint_bake, preview

LEATHER, LEATHER_LIGHT, LEATHER_DARK = (0.54, 0.29, 0.13), (0.78, 0.47, 0.21), (0.29, 0.14, 0.07)
CREAM, GOLD, GOLD_DARK = (0.98, 0.92, 0.74), (0.98, 0.74, 0.26), (0.62, 0.36, 0.1)
GOLD_LIGHT = (1.0, 0.94, 0.6)
SOCK, SOCK_DARK = (0.97, 0.92, 0.8), (0.72, 0.62, 0.5)
WOOD, WOOD_LIGHT, WOOD_DARK = (0.5, 0.29, 0.14), (0.82, 0.57, 0.3), (0.26, 0.13, 0.07)
SKIN, SKIN_SHADE = (0.99, 0.72, 0.53), (0.82, 0.43, 0.32)
ARM, ARM_SHADE = (0.93, 0.63, 0.46), (0.73, 0.36, 0.25)     # the same skin; the head is graded deeper than the outfit
HAIR_TIP, HAIR, HAIR_ROOT = (0.98, 0.84, 0.46), (0.9, 0.6, 0.2), (0.52, 0.26, 0.08)


class Figure:
    """A hero's measures on the stretched rig, and the body parts drawn
    to them."""

    def __init__(self, prop, fist=1.14, boot=1.42):
        self.prop, self.fist, self.boot = prop, fist, boot
        self.shoulder_z, self.neck_z = self.Z(1.107), self.Z(1.22)

    def Z(self, z):
        """A rest-pose height -> its height on the stretched rig."""
        return self.prop.z(z)

    def AX(self, x):
        """A rest-pose distance out along the arm -> on the stretched rig."""
        return abs(self.prop.x(x, 1.1))

    def along(self, s, x, z=0.0, y=0.0):
        """A point on the arm of side `s` (-1 right, 1 left)."""
        return Vector((s * self.AX(x), y, self.shoulder_z + z))

    # -- weights by position

    def arm_weights(self, p):
        s, ax, AX = ("l" if p.x > 0 else "r"), abs(p.x), self.AX
        out, low, hand = ramp(ax, AX(0.21), 0.07), ramp(ax, AX(0.45), 0.05), ramp(ax, AX(0.77), 0.03)
        return {"chest": 1 - out, "upperarm." + s: out * (1 - low), "lowerarm." + s: out * low * (1 - hand), "wrist." + s: out * hand}

    def leg_weights(self, p):
        s = "l" if p.x > 0 else "r"
        thigh, shin = 1 - ramp(p.z, self.Z(0.52), 0.08), 1 - ramp(p.z, self.Z(0.292), 0.06)
        return {"hips": 1 - thigh, "upperleg." + s: thigh * (1 - shin), "lowerleg." + s: thigh * shin}

    def torso_weights(self, p):
        a, b = ramp(p.z, self.Z(0.62), 0.08), ramp(p.z, self.Z(0.9), 0.1)
        return {"hips": 1 - a, "spine": a * (1 - b), "chest": a * b}

    # -- body parts

    def neck(self, kit):
        z = self.neck_z
        kit.add(planar.planar([((0, 0.01, z - 0.12), 0.1, 0.095, 2), ((0, 0.0, z + 0.1), 0.095, 0.09, 2)], name="neck", sides=10),
                shade(ARM, ARM_SHADE, ARM_SHADE, z - 0.05, z + 0.35), "chest")

    def arm(self, kit, s):
        """Slim above the elbow, a strong forearm: a champion's weight is
        at the ends of the limbs. A fat leather bracer hides the wrist."""
        side, z = "l" if s > 0 else "r", self.shoulder_z

        def along(*a):
            return self.along(s, *a)
        arm = planar.planar([(along(0.27), 0.078, 0.078), (along(0.4), 0.072, 0.074), (along(0.45), 0.072, 0.072),
                             (along(0.53, 0.0, 0.004), 0.092, 0.088), (along(0.66), 0.088, 0.082), (along(0.8), 0.076, 0.07)], F, U, "arm",
                            sides=10, bevel=0.02)
        kit.add(arm, shade(ARM, ARM, ARM_SHADE, z - 0.11, z + 0.05), self.arm_weights, edges=0.3)
        band = planar.planar([(along(0.615), 0.098, 0.092), (along(0.635), 0.109, 0.103), (along(0.735), 0.113, 0.107), (along(0.755), 0.102, 0.096)],
                             F, U, "bracer", sides=10, bevel=0.01)
        kit.add(band, shade(LEATHER_LIGHT, LEATHER, LEATHER_DARK, z - 0.11, z + 0.1), "lowerarm." + side)

    def leg(self, kit, s):
        """The skin that shows between the trousers and the sock."""
        lx, knee, hip = s * 0.17, self.Z(0.292), self.Z(0.52)
        leg = planar.planar([((lx, 0, 0.16), 0.075, 0.08), ((lx, 0.012, 0.16 + (knee - 0.16) * 0.55), 0.092, 0.1),
                             ((lx, -0.004, knee), 0.085, 0.09), ((lx, 0, knee + (hip - knee) * 0.4), 0.096, 0.1), ((lx * 0.9, 0, hip), 0.1, 0.1)],
                            name="leg", sides=10, bevel=0.02)
        kit.add(leg, shade(ARM, ARM, ARM_SHADE, 0.1, hip), self.leg_weights, edges=0.3)

    def sock(self, kit, s):
        lx, top = s * 0.17, 0.222 * self.boot * 0.85
        sock = planar.planar([((lx, 0.01, top - 0.03), 0.1, 0.105), ((lx, 0.01, top), 0.122, 0.127), ((lx, 0.01, top + 0.045), 0.124, 0.129),
                              ((lx, 0.01, top + 0.068), 0.098, 0.102)], name="sock", sides=10, bevel=0.014)
        kit.add(sock, shade(SOCK, SOCK, SOCK_DARK, top - 0.03, top + 0.05), "lowerleg." + ("l" if s > 0 else "r"))

    def hands(self, kit, rig, grip):
        """Big closed fists: the right one round a tool of radius `grip`
        (in the hand slot's frame, so it fits whatever the arm does), the
        left loose."""
        z = self.shoulder_z

        def skin(lo, hi, axis):
            return shade(ARM, ARM, ARM_SHADE, lo, hi, axis)
        slot = chibi.bone_frame(rig, "handslot.r")
        first = len(kit.low)
        for part in planar.grip_fist(grip, self.fist):
            kit.add(part, skin(-0.16, 0.08, 2), "hand.r")
        kit.transform(slot, first)
        # A ball of wrist, so the fist never parts from the bracer.
        ball = chibi.ellipsoid((-self.AX(0.775), 0, z), (0.075, 0.078, 0.07), name="wrist", segs=(10, 8))
        kit.add(ball, ARM, "wrist.r")
        first = len(kit.low)
        for part in planar.fist(self.fist):
            kit.add(part, skin(-0.15, 0.04, 2), "hand.l")
        kit.transform(Matrix.Translation((self.AX(0.765), 0, z)), first)

    def boots(self, kit, s, lace_colour, lace_light):
        """A planar hiking boot: one wedge-shaped upper, a padded collar, a
        thick pale sole and two fat laces."""
        k, h, x = self.boot, 0.85 * self.boot, s * 0.172
        bone = "foot." + ("l" if s > 0 else "r")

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
            kit.add(lace, lambda p, n: common.lerp(lace_colour, lace_light, max(0.0, n.z) * 0.7), bone)

    def straps(self, kit, pack_front, front, x0=0.155):
        """Two broad leather pack straps, `x0` from the middle; `front`:
        how far the chest reaches forward (y)."""
        top, Z = self.neck_z - 0.035, self.Z
        for s in (-1, 1):
            x = s * x0
            path = [Vector((x, pack_front + 0.02, top - 0.1)), Vector((x, 0.06, top + 0.014)), Vector((x, -0.09, top - 0.01)),
                    Vector((x * 1.02, front + 0.018, top - 0.12)), Vector((x * 1.08, front - 0.002, self.shoulder_z - 0.12)),
                    Vector((x * 1.32, front + 0.045, Z(0.76))), Vector((x * 1.62, -0.05, Z(0.67)))]
            normals = [(0, 0.7, 0.7), (0, 0.2, 1), (0, -0.4, 1), (0, -1, 0.5), (0, -1, 0), (s * 0.4, -1, 0), (s, -0.5, 0)]
            strap = chibi.webbing(path, normals, width=0.05, thick=0.02, name="harness")
            kit.add(strap, shade(LEATHER_LIGHT, LEATHER, LEATHER_DARK, Z(0.66), top + 0.03), "chest")


# ----------------------------------------------------------------- head


def grow(neck_z, scale):
    """The head is modelled at the kit's size (z 1.24 is the neck) and
    grown onto the figure with this."""
    return Matrix.Translation(Vector((0, 0, neck_z + 0.045))) @ Matrix.Scale(scale, 4) @ Matrix.Translation(-Vector((0, 0, 1.24)))


def skull(name, frame, face, loft, ears, nose):
    """The head, ears and nose, before `grow` (the face atlas reads it
    there). `ears`: head_loft.ear's settings; `nose`: (centre from the
    head's, radii) of the round button nose, turned up a little."""
    png = face_png(name)
    face_paint.paint_face(face, png)
    obj = head_loft.build_head(frame, face, loft, SKIN, SKIN_SHADE, SKIN_SHADE)
    chibi.face_uv(obj, frame, face)
    extra = [head_loft.ear(frame, s, colour=SKIN, shade=SKIN_SHADE, **ears) for s in (-1, 1)]
    tip = chibi.ellipsoid(frame.c + Vector(nose[0]), nose[1], name="nose", segs=(20, 14), rot=Matrix.Rotation(0.25, 3, "X"))
    common.color_by(tip, lambda p, n: common.lerp(common.lerp(SKIN, (1.0, 0.52, 0.4), 0.42), SKIN_SHADE, 0.7 * max(0.0, -n.z)))
    for part in extra + [tip]:
        chibi.no_face_uv(part)
    return common.join([obj] + extra + [tip], name.capitalize() + "_Head")


def face_png(name):
    return os.path.join(common.ROOT, "build", "art_faces", name + "_face.png")


def strand(kit, chain, bones, root, controls, width, up, **shape):
    """A hair lock on the spring chain `bones`."""
    obj, pts = planar.lock(root, controls, width, up, **shape)
    kit.add(obj, planar.lock_paint(pts, up, HAIR_TIP, HAIR, HAIR_ROOT), (pts, "head", bones), detail=0.008, soften=6)


# ---------------------------------------------------------------- build


def build(name, rig, kits, head, face, chains, glow=None):
    """From the parts to the game model. `kits`: the outfit first; `head`:
    from `skull`, already grown; `chains`: name -> (parent bone, joints on
    the stretched rig); `glow`: (object, colour), an unlit light."""
    draft = bool(os.environ.get("DRAFT"))
    title = name.capitalize()
    meshes = [kit.join() for kit in kits]
    chibi.rigid(head, "head")
    for chain, (parent, joints) in chains.items():
        chibi.add_chain(rig, chain, joints, parent)
    dense_head = chibi.lowpoly(head, 6000)
    meshes.insert(1, head)
    for obj in meshes + ([glow[0]] if glow else []):
        obj.parent = rig
        obj.modifiers.new("Armature", "ARMATURE").object = rig
    only = os.environ.get("CLIPS")
    clips = hero_clips.add_clips(rig, name, only=only.split(",") if only else None)

    zs = [v.co.z for v in head.data.vertices]
    crown, chin = max(zs), min(zs)
    print("%s: crown %.3f m, %.2f heads tall" % (name, crown, crown / (crown - chin)))
    chibi.report(meshes)
    if glow:
        paint_bake.flat_material(glow[0], glow[1], emission=3.0, name="lantern_glow")
        meshes.append(glow[0])
    if draft:
        for kit in kits:
            chibi.quick_material(kit.twin)
            kit.twin.hide_render = False
            transfer_colour(kit)
        chibi.quick_material(head, overlay=(face_png(name), "FaceUV"))
        previews(rig, title, 480)
        return
    params = dict(size=1024, ao_distance=0.2, ao_strength=0.62, noise_scale=5.0, stroke_strength=0.1,
                  light=(1.16, 1.07, 0.94), shadow=(0.42, 0.34, 0.62), foot_darken=0.45, foot_height=crown * 0.55, key_light=(-0.45, -0.6, 0.8),
                  key_strength=0.55, cavity=0.3, curvature_tint=((0.72, 0.52, 0.55), (1.12, 1.1, 1.1), 0.7))
    for kit in kits:
        kit.paint(**dict(params, foot_darken=0.28 if kit is kits[0] else 0.0))
    # The head: warm shadows, soft occlusion, and every state of the face.
    skin = dict(params, ao_strength=0.4, ao_distance=0.06, overlay=(face_png(name), "FaceUV"), cavity=0.3, shadow=(0.86, 0.56, 0.5), key_strength=0.3,
                edge_strength=0.15, curvature_tint=((0.9, 0.7, 0.64), (1.05, 1.03, 1.02), 0.45), foot_darken=0.0)
    deep = (1.05, 1.15, 0.92)
    cells = face_atlas.bake_cells(head, dense_head, face, skin, name=name)
    face_uvs = face_atlas.save_face_uv(head)
    paint_bake.paint(head, source="attribute", high=dense_head, **skin)
    planar.grade_material(head, *deep)
    face_atlas.finish(head, face_uvs, face, {state: planar.grade(cell, *deep) for state, cell in cells.items()}, name)

    rig.data.pose_position = "POSE"
    common.export_glb(os.path.join(common.OUT_DIR, name + ".glb"), [rig] + meshes, animations=True, image_format="WEBP")
    if not only:
        hero_clips.write_record(name, clips)
    print("%s tris:" % name, common.triangle_count(meshes))
    previews(rig, title, 900)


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


def previews(rig, title, size):
    rig.data.pose_position = "POSE"
    rig.animation_data_create()
    shown = [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.hide_render]
    rig.animation_data.action = bpy.data.actions[title + "_Idle"]
    for name, azimuth, elevation in (("front", 0, 4), ("three_quarter", 24, 6), ("side", 90, 4), ("back", 180, 8)):
        preview.render(shown, title.lower() + "_" + name, frame=1, elevation=elevation, azimuth=azimuth, size=size, samples=12)
    face = [o for o in shown if o.name.startswith((title + "_Head", title + "_Hair"))]
    preview.render(face, title.lower() + "_face", frame=1, elevation=4, azimuth=14, size=size, samples=12)
