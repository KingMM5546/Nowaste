"""Build the original NoWaste first-person collection kit with Blender 5.2.

Usage: blender -b -t 4 --factory-startup --python-exit-code 1
       --python tools/blender/build_physical_collection.py -- --project-root .
"""

import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector


FPS = 30
PALETTE = {
    "canvas": ("354653", .88, 0),
    "palm": ("222b32", .77, 0),
    "binding": ("141c22", .7, 0),
    "reinforcement": ("36464a", .57, 0),
    "sleeve": ("273f48", .86, 0),
    "thread": ("a4987d", .85, 0),
    "ink": ("e4d3b4", .72, 0),
    "orange": ("d97532", .56, 0),
    "teal": ("287785", .42, .28),
    "alloy": ("a9b3b0", .33, .75),
    "blackened": ("48565a", .49, .65),
}


def linear(channel):
    return ((channel + .055) / 1.055) ** 2.4 if channel > .04045 else channel / 12.92


def material_set():
    materials = {}
    for name, (color, roughness, metallic) in PALETTE.items():
        rgb = [linear(int(color[i:i + 2], 16) / 255) for i in (0, 2, 4)]
        material = bpy.data.materials.new(name.title())
        material.diffuse_color = (*rgb, 1)
        material.use_nodes = True
        shader = material.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = material.diffuse_color
        shader.inputs["Roughness"].default_value = roughness
        shader.inputs["Metallic"].default_value = metallic
        materials[name] = material
    return materials


def activate(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def mesh_object(name, vertices, faces, material=None):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if material is not None:
        obj.data.materials.append(material)
    for polygon in mesh.polygons:
        polygon.use_smooth = True
    return obj


def loft(name, rings, material=None, sides=24):
    """Elliptical sections along Y: (x, y, z, width radius, height radius, roll)."""
    vertices = []
    for x, y, z, rx, rz, roll in rings:
        for i in range(sides):
            angle = math.tau * i / sides
            a, b = rx * math.cos(angle), rz * math.sin(angle)
            vertices.append((x + a * math.cos(roll) - b * math.sin(roll), y,
                             z + a * math.sin(roll) + b * math.cos(roll)))
    faces = [tuple(range(sides))]
    for row in range(len(rings) - 1):
        for i in range(sides):
            a = row * sides + i
            b = row * sides + (i + 1) % sides
            faces.append((a, a + sides, b + sides, b))
    faces.append(tuple(reversed(range(len(vertices) - sides, len(vertices)))))
    return mesh_object(name, vertices, faces, material)


def box(name, at, size, material, bevel=.003, rotation=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at)
    obj = bpy.context.object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.rotation_euler.y = rotation
    obj.data.materials.append(material)
    beveler = obj.modifiers.new("Rounded edge", "BEVEL")
    beveler.width = bevel
    beveler.segments = 3
    bpy.ops.object.modifier_apply(modifier=beveler.name)
    normals = obj.modifiers.new("Face normals", "WEIGHTED_NORMAL")
    bpy.ops.object.modifier_apply(modifier=normals.name)
    return obj


def rod(name, a, b, radius, material, sides=20):
    start, end = Vector(a), Vector(b)
    direction = end - start
    bpy.ops.mesh.primitive_cylinder_add(vertices=sides, radius=radius, depth=direction.length,
                                       location=(start + end) * .5)
    obj = bpy.context.object
    obj.name = name
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = direction.to_track_quat("Z", "Y")
    obj.data.materials.append(material)
    for polygon in obj.data.polygons:
        polygon.use_smooth = len(polygon.vertices) == 4
    return obj


def badge(name, text, at, size, material, angle=0):
    font = bpy.data.curves.new(name, "FONT")
    font.body = text
    font.align_x = "CENTER"
    font.align_y = "CENTER"
    font.size = size
    font.extrude = .00018
    obj = bpy.data.objects.new(name, font)
    bpy.context.collection.objects.link(obj)
    obj.location = at
    obj.rotation_euler.z = angle
    obj.data.materials.append(material)
    return obj


def join(parts, name):
    activate(parts[0])
    for part in parts:
        part.select_set(True)
    if len(parts) > 1:
        bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    return obj


def make_rig(name, specs):
    data = bpy.data.armatures.new(name)
    rig = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(rig)
    rig.show_in_front = True
    activate(rig)
    bpy.ops.object.mode_set(mode="EDIT")
    for bone_name, head, tail, parent, deform in specs:
        bone = data.edit_bones.new(bone_name)
        bone.head, bone.tail = head, tail
        bone.align_roll(Vector((0, 0, 1)))
        bone.use_deform = deform
        if parent is not None:
            bone.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for bone in rig.pose.bones:
        bone.rotation_mode = "XYZ"
    return rig


def skin(obj, rig, weights):
    groups = {name: obj.vertex_groups.new(name=name) for name in rig.data.bones.keys()}
    for vert in obj.data.vertices:
        for name, weight in weights(obj.matrix_world @ vert.co):
            if weight > .0001:
                groups[name].add([vert.index], weight, "REPLACE")
    deform = obj.modifiers.new("Skin", "ARMATURE")
    deform.object = rig
    obj.parent = rig


def bind_parts(parts, rig, bone, name):
    for obj in parts:
        if obj.type != "MESH":
            activate(obj)
            bpy.ops.object.convert(target="MESH")
    obj = join(parts, name)
    skin(obj, rig, lambda _: [(bone, 1.0)])


def action(rig, name, frames, markers=()):
    clip = bpy.data.actions.new(name)
    clip.use_fake_user = True
    rig.animation_data_create()
    rig.animation_data.action = clip
    for frame, pose in frames:
        for bone_name, (location, rotation) in pose.items():
            bone = rig.pose.bones[bone_name]
            bone.location = location
            bone.rotation_euler = tuple(math.radians(angle) for angle in rotation)
            bone.keyframe_insert(data_path="location", frame=frame, group=bone_name)
            bone.keyframe_insert(data_path="rotation_euler", frame=frame, group=bone_name)
    for marker_name, frame in markers:
        clip.pose_markers.new(marker_name).frame = frame
    return clip


DIGITS = {
    "Index": ((-.030, .066, .003), (-.035, .100, .003), (-.036, .124, .002), (-.037, .143, .001)),
    "Middle": ((-.009, .073, .004), (-.010, .110, .004), (-.010, .137, .002), (-.010, .153, .000)),
    "Ring": ((.013, .068, .002), (.014, .103, .002), (.015, .128, .000), (.015, .143, -.002)),
    "Little": ((.032, .057, -.001), (.035, .087, -.001), (.037, .106, -.003), (.038, .120, -.004)),
    "Thumb": ((-.031, .016, -.005), (-.053, .033, -.008), (-.064, .053, -.010), (-.069, .070, -.012)),
}
WRISTS = {"R": (.245, .456, -.329), "L": (-.257, .420, -.374)}


def hand_point(side, point):
    x, y, z = point
    wrist = WRISTS[side]
    return (wrist[0] + (x if side == "R" else -x), wrist[1] + y, wrist[2] + z)


def hand_loft(side, name, sections, material=None):
    rings = []
    for x, y, z, rx, rz, roll in sections:
        absolute = hand_point(side, (x, y, z))
        rings.append((*absolute, rx, rz, roll if side == "R" else -roll))
    return loft(name, rings, material)


def hand_specs(side):
    def spec(name, a, b, parent=None, deform=True):
        return (name + "_" + side, hand_point(side, a), hand_point(side, b),
                parent + "_" + side if parent else None, deform)

    specs = [
        spec("Forearm", (0, -.21, -.045), (0, -.09, -.021)),
        spec("Wrist", (0, 0, 0), (0, .059, 0), "Forearm"),
    ]
    for name, joints in DIGITS.items():
        for i in range(3):
            specs.append(spec(f"{name}{i + 1}", joints[i], joints[i + 1],
                              "Wrist" if i == 0 else f"{name}{i}"))
    for name, at in {"Pinch": (-.039, .104, -.035), "Wrap": (-.020, .073, -.045),
                     "Support": (0, .071, -.048), "Tool": (-.015, .047, -.035)}.items():
        specs.append(spec("Socket" + name, at, (at[0], at[1] + .03, at[2]), "Wrist", False))
    return specs


def glove_shell(side, rig, mats):
    palm = hand_loft(side, "Palm source", [
        (0, -.031, 0, .029, .017, .10), (0, -.014, 0, .030, .018, .12),
        (-.003, .009, 0, .037, .021, .08), (-.002, .035, .001, .045, .023, .03),
        (.001, .053, .002, .045, .019, -.04), (.001, .069, .002, .039, .015, -.08),
        (-.004, .077, .002, .026, .010, -.06),
    ])
    sources = [palm]
    spans = {}
    for name, joints in DIGITS.items():
        radius = {"Thumb": .014, "Index": .0118, "Middle": .012,
                  "Ring": .0115, "Little": .0098}[name]
        points = tuple(Vector(p) for p in joints)
        base = points[0].lerp(points[1], -.30)
        near_tip = points[-1].lerp(points[-2], .13)
        sections = [(base, .98), (points[0], 1.0), (points[0].lerp(points[1], .55), .91),
                    (points[1], .91), (points[1].lerp(points[2], .55), .78), (points[2], .76),
                    (near_tip, .68), (points[-1], .37), (points[-1] + Vector((0, .003, 0)), .08)]
        sources.append(hand_loft(side, name + " source", [
            (*point, radius * scale, radius * .89 * scale, .1) for point, scale in sections
        ]))
        spans[name] = points

    shell = join(sources, "Seamless glove " + side)
    shell.data.remesh_voxel_size = .00145
    bpy.ops.object.voxel_remesh()
    smooth = shell.modifiers.new("Soften fused seam", "SMOOTH")
    smooth.factor, smooth.iterations = .57, 5
    bpy.ops.object.modifier_apply(modifier=smooth.name)
    for key in ("canvas", "palm", "binding"):
        shell.data.materials.append(mats[key])
    for polygon in shell.data.polygons:
        polygon.use_smooth = True
        if polygon.normal.z < -.23:
            polygon.material_index = 1
        elif polygon.center.y < WRISTS[side][1] - .018:
            polygon.material_index = 2

    def weights(point):
        x, y, z = point - Vector(WRISTS[side])
        point = Vector((x if side == "R" else -x, y, z))
        choices = []
        for name, joints in spans.items():
            for i, (a, b) in enumerate(zip(joints, joints[1:])):
                direction = b - a
                t = (point - a).dot(direction) / direction.length_squared
                nearest = a + direction * min(1, max(0, t))
                choices.append(((point - nearest).length_squared, name, i, t))
        _, name, i, t = min(choices)
        if i == 0 and t < .5:
            weight = min(1, max(0, (t + .14) / .64))
            return [("Wrist_" + side, 1 - weight), (f"{name}1_{side}", weight)]
        blend = min(.5, max(0, (.27 - t) / .54)) if i > 0 else 0
        if blend > 0:
            return [(f"{name}{i}_{side}", blend), (f"{name}{i + 1}_{side}", 1 - blend)]
        blend = min(.5, max(0, (t - .73) / .54)) if i < 2 else 0
        if blend > 0:
            return [(f"{name}{i + 1}_{side}", 1 - blend), (f"{name}{i + 2}_{side}", blend)]
        return [(f"{name}{i + 1}_{side}", 1)]

    skin(shell, rig, weights)


def glove_details(side, rig, mats):
    def at(x, y, z):
        return hand_point(side, (x, y, z))

    sleeve = hand_loft(side, "Gathered canvas sleeve", [
        (.061, -.36, -.14, .067, .059, .14), (.042, -.26, -.102, .059, .052, .17),
        (.024, -.18, -.068, .049, .040, .14), (.009, -.106, -.035, .041, .035, .1),
        (.004, -.083, -.026, .037, .032, .10), (.003, -.073, -.022, .042, .034, .14),
        (.001, -.062, -.019, .037, .027, .10), (0, -.046, -.013, .035, .023, .08),
        (0, -.033, -.010, .033, .019, .07),
    ], mats["sleeve"])
    cuff = hand_loft(side, "Orange gauntlet", [
        (0, -.075, -.022, .041, .036, .04), (0, -.071, -.021, .043, .037, .04),
        (0, -.062, -.017, .043, .034, .04), (0, -.043, -.011, .037, .026, .04),
        (0, -.022, -.005, .033, .022, .04), (0, -.016, -.003, .031, .021, .04),
    ], mats["orange"])
    collar = hand_loft(side, "Cuff binding", [
        (0, -.077, -.022, .041, .036, .04), (0, -.074, -.021, .045, .038, .04),
        (0, -.069, -.020, .044, .038, .04), (0, -.067, -.019, .042, .036, .04),
    ], mats["binding"])
    parts = [sleeve, cuff, collar, box("Wrist tab", at(.005, -.047, .016), (.047, .031, .006),
                                     mats["binding"], .002),
             badge("Eli crew cuff mark", "ELI / 01", at(.005, -.047, .0192), .008, mats["ink"])]
    for x in (-.026, .027):
        for i in range(7):
            y = -.063 + i * .0058
            z = .010 - i * .0005
            parts.append(rod("Locked cuff stitch", at(x, y, z), at(x, y + .0031, z),
                             .00068, mats["thread"], 8))
    bind_parts(parts, rig, "Forearm_" + side, "Sleeve and gauntlet " + side)

    dorsal = hand_loft(side, "Shaped impact panel", [
        (-.010, .009, .017, .010, .004, .03), (-.005, .019, .019, .026, .007, .03),
        (0, .037, .021, .034, .008, .03), (.003, .053, .019, .032, .007, -.06),
        (.001, .060, .016, .020, .004, -.06),
    ], mats["reinforcement"])
    parts = [dorsal]
    for i in range(4):
        y = .024 + i * .0068
        parts.append(box("Molded palm tread", at(-.003 + i * .002, y, -.0205),
                         (.055, .0025, .004), mats["binding"], .0012))
    for i in range(10):
        y = .013 + i * .0048
        x = .018 + math.sin(i / 9 * math.pi) * .015
        z = .020 + math.sin(i / 9 * math.pi) * .005
        for sign in (-1, 1):
            parts.append(rod("Back panel saddle stitch", at(x * sign, y, z),
                             at((x - .0006) * sign, y + .0025, z), .00065, mats["thread"], 8))
    bind_parts(parts, rig, "Wrist_" + side, "Knuckle shield and palm tread " + side)
    for name, joints in DIGITS.items():
        for i in range(3):
            p = Vector(joints[i]).lerp(Vector(joints[i + 1]), .46)
            x, y, z = p
            scale = .78 if name == "Little" else 1
            thickness = (.0115 - i * .00175) * scale
            cap = box("Segmented TPR", at(x, y, z + thickness),
                      ((.015 - i * .0025) * scale, (.017 - i * .003) * scale, .0050),
                      mats["reinforcement"] if i != 0 else mats["binding"], .0024)
            grip = box("Grip strip", at(x, y, z - thickness),
                       ((.013 - i * .002) * scale, .0035, .0042),
                       mats["binding"], .0014)
            bind_parts([cap, grip], rig, f"{name}{i + 1}_{side}", f"{name} pad {i + 1} {side}")


CURLS = {
    "open": ((9, 8, 5), (7, 8, 5), (11, 11, 7), (14, 12, 8), (9, 15, 8)),
    "pinch": ((39, 38, 15), (25, 53, 33), (30, 55, 36), (34, 56, 39), (46, 39, 18)),
    "wrap": ((49, 47, 20), (51, 53, 22), (56, 58, 25), (59, 56, 25), (36, 29, 21)),
    "support": ((24, 28, 15), (25, 28, 15), (29, 32, 17), (33, 38, 20), (27, 28, 14)),
    "tool": ((38, 47, 18), (64, 62, 27), (66, 62, 28), (69, 62, 30), (47, 40, 26)),
    "trigger": ((68, 59, 25), (65, 62, 27), (67, 62, 28), (69, 62, 30), (47, 40, 26)),
}
ZERO = (0, 0, 0)
RIGHT_LOW = ((.035, -.055, -.13), (13, 8, -9), (6, -5, -11), "open")
LEFT_LOW = ((-.07, -.085, -.27), (10, -8, 12), (4, 6, 12), "open")


def glove_pose(right, left=LEFT_LOW):
    poses = {}
    for side, (at, arm, wrist, grip) in zip(("R", "L"), (right, left)):
        poses["Forearm_" + side] = (at, arm)
        poses["Wrist_" + side] = (ZERO, wrist)
        for name, angles in zip(DIGITS, CURLS[grip]):
            for i, angle in enumerate(angles):
                opposition = (23 if grip != "open" else 2) if name == "Thumb" and i == 0 else 0
                roll = (23 if grip in ("pinch", "wrap", "tool", "trigger") else 2) if name == "Thumb" and i == 0 else 0
                mirror = 1 if side == "R" else -1
                poses[f"{name}{i + 1}_{side}"] = (ZERO, (-angle, roll * mirror, opposition * mirror))
    return poses


def hand_actions(rig):
    def pose(at=ZERO, arm=ZERO, wrist=ZERO, grip="open"):
        return at, arm, wrist, grip

    def clip(name, keys, markers=()):
        return action(rig, name, [(f, glove_pose(*p)) for f, *p in keys], markers)

    idle = clip("Idle", [
        (0, RIGHT_LOW), (21, pose((.037, -.050, -.120), (15, 9, -8), (5, -4, -12))),
        (42, RIGHT_LOW),
    ])
    pick = {
        "Pinch": (5, 10, 13, 23, pose((-.095, .235, -.075), (-11, 18, 17), (-7, -22, -12), "pinch"),
                  pose((-.008, .011, -.010), (8, 19, 1), (-6, -18, -8), "pinch"), LEFT_LOW, LEFT_LOW),
        "Wrap": (6, 12, 16, 27, pose((-.081, .213, -.107), (-9, 6, 18), (3, -6, 0), "wrap"),
                 pose((.002, .019, -.036), (7, 15, 0), (3, -6, 0), "wrap"), LEFT_LOW, LEFT_LOW),
        "Support": (7, 15, 21, 33, pose((-.063, .180, -.153), (-13, 34, 15), (11, 12, -15), "support"),
                    pose((-.005, -.025, -.086), (1, 32, 0), (8, 12, -15), "support"),
                    pose((.105, .242, -.137), (-14, -29, -15), (9, -24, 9), "support"),
                    pose((.100, .013, -.037), (1, -29, -3), (10, -21, 9), "support")),
    }
    for style, (anticipation, contact, loaded, end, reach, carry, assist_reach, assist) in pick.items():
        clip("Pickup" + style, [
            (0, RIGHT_LOW), (anticipation, pose((-.017, .048, -.086), (-4, 7, 5), (3, 0, -5))),
            (contact - 2, (*reach[:3], "open"), assist_reach),
            (contact, reach, assist_reach), (loaded, reach, assist_reach), (end, carry, assist),
        ], (("PickupContact", contact),))
        at, arm, wrist, grip = carry
        high = tuple(a + b for a, b in zip(at, (-.006, .008, .008)))
        clip("Carry" + style, [(0, carry, assist), (24, pose(high, arm, wrist, grip), assist),
                              (48, carry, assist)])

        lower = pose((at[0] - .024, at[1] + .06, at[2] - .08), (arm[0] - 9, arm[1], 4), wrist, grip)
        if style == "Support":
            place_assist = pose((.104, .058, -.095), (-9, -29, -3), (9, -21, 9), "support")
        else:
            place_assist = LEFT_LOW
        release = 12 if style == "Support" else 8
        clip("Release" + style, [
            (0, carry, assist), (release - 2, lower, place_assist),
            (release, (*lower[:3], "open"), (*place_assist[:3], "open")),
            (release + 4, (*lower[:3], "open"), LEFT_LOW), (release + 12, RIGHT_LOW),
        ], (("DropRelease", release),))

        feed = pose((-.122, .215, -.010), (-1, arm[1], 18), (-9, wrist[1], wrist[2]), grip)
        feed_assist = (pose((.138, .209, -.008), (-1, -28, -16), (8, -21, 12), "support")
                       if style == "Support" else LEFT_LOW)
        offer = 14 if style == "Support" else 11
        release = offer + 4
        clip("Feed" + style, [
            (0, carry, assist), (6, pose((-.054, .062, .031), (9, arm[1], 5), wrist, grip), assist),
            (offer, feed, feed_assist),
            (release - 1, pose((-.125, .254, -.012), (-1, arm[1], 17), feed[2], grip), feed_assist),
            (release, pose((-.125, .258, -.018), (-3, arm[1], 17), feed[2]),
             (*feed_assist[:3], "open")), (release + 5, pose((-.071, .13, -.055), (2, 8, 9)), LEFT_LOW),
            (release + 15, RIGHT_LOW),
        ], (("IntakeOffer", offer), ("DepositRelease", release)))

    clip("Walk", [
        (0, RIGHT_LOW), (6, pose((.045, -.038, -.109), (15, 7, -11), (7, -6, -11))),
        (12, RIGHT_LOW), (18, pose((.025, -.072, -.145), (11, 9, -7), (6, -4, -10))),
        (24, RIGHT_LOW),
    ])
    clip("JumpLand", [
        (0, RIGHT_LOW), (4, pose((.024, -.031, -.166), (8, 11, -5))),
        (10, pose((.032, -.048, -.115), (15, 6, -9))),
        (16, pose((.041, -.087, -.182), (4, 11, -5))),
        (21, pose((.031, -.053, -.119), (15, 8, -8))), (28, RIGHT_LOW),
    ], (("LandCompression", 16),))
    stow = pose((-.218, .038, -.079), (7, 2, 46), (7, 11, -6), "wrap")
    clip("HarnessStow", [
        (0, pick["Wrap"][5]), (9, stow), (12, (*stow[:3], "open")), (24, RIGHT_LOW),
    ], (("HarnessTransfer", 12),))
    tool = pose((.011, -.128, -.045), (8, 3, 0), (1, -1, 4), "tool")
    aim = pose((-.111, .005, -.052), (-9, 2, 11), (2, -1, 0), "tool")
    clip("ToolReady", [(0, tool), (24, pose((.010, -.123, -.038), tool[1], tool[2], "tool")), (48, tool)])
    clip("ToolWalk", [(0, tool), (6, pose((.026, -.110, -.037), (10, 5, 2), tool[2], "tool")),
                      (12, tool), (18, pose((-.003, -.144, -.059), (6, 1, -2), tool[2], "tool")),
                      (24, tool)])
    clip("ToolJumpLand", [(0, tool), (4, pose((.013, -.108, -.073), (5, 3, 0), tool[2], "tool")),
                          (10, pose((.011, -.116, -.033), (11, 2, 0), tool[2], "tool")),
                          (16, pose((.022, -.155, -.093), (2, 4, -2), tool[2], "tool")),
                          (21, pose((.010, -.119, -.031), (11, 2, 1), tool[2], "tool")), (28, tool)],
         (("LandCompression", 16),))
    clip("ToolGrab", [(0, tool), (8, aim), (12, (*aim[:3], "trigger")),
                      (17, (*aim[:3], "trigger")), (26, (*tool[:3], "trigger"))],
         (("JawContact", 12),))
    clip("ToolRelease", [(0, (*tool[:3], "trigger")), (7, (*aim[:3], "trigger")), (11, aim),
                         (20, tool)], (("JawRelease", 11),))
    return idle


def glove_asset(mats):
    rig = make_rig("CollectionHands", hand_specs("R") + hand_specs("L"))
    for side in WRISTS:
        previous = set(rig.children)
        glove_shell(side, rig, mats)
        glove_details(side, rig, mats)
        parts = [obj for obj in rig.children if obj not in previous]
        parts.sort(key=lambda obj: not obj.name.startswith("Seamless"))
        join(parts, "Skinned glove " + side)
    return rig, hand_actions(rig)


def harness_asset(mats):
    rig = make_rig("CarryHarness", [
        ("HarnessRoot", (0, 0, 0), (0, .12, 0), None, True),
        ("Retainer", (0, -.014, .014), (0, .037, .014), "HarnessRoot", True),
        ("SocketHarness", (0, .050, .018), (0, .088, .018), "HarnessRoot", False),
    ])
    parts = [
        box("Stamped chassis", (0, .033, -.016), (.244, .148, .021), mats["blackened"], .010),
        box("Recessed dirty liner", (0, .038, -.003), (.226, .124, .016), mats["binding"], .006),
        box("Eli latch plate", (0, -.049, .005), (.118, .045, .028), mats["teal"], .005),
        badge("Carry harness model", "ELI  /  H-02", (0, -.050, .020), .014, mats["ink"]),
    ]
    for side in (-1, 1):
        x = side * .115
        joints = [(x * .88, -.033, -.014), (x, -.013, .005), (x, .071, .019),
                  (x * .94, .113, .040), (x * .72, .120, .042)]
        for a, b in zip(joints, joints[1:]):
            parts.append(rod("Rolled retaining rail", a, b, .011, mats["alloy"]))
        for y in (.005, .073):
            parts.append(box("High visibility rail boot", (x, y, .012), (.031, .028, .027),
                             mats["orange"], .004))
        for y in (-.031, .089):
            parts.append(rod("Chassis rivet", (x * .79, y, -.008), (x * .79, y, .006),
                             .005, mats["alloy"], 12))
        for step in range(9):
            y = -.025 + step * .014
            parts.append(box("Liner rib", (x * .47, y, .005), (.072, .0038, .006),
                             mats["reinforcement"], .0013))
    bind_parts(parts, rig, "HarnessRoot", "Carry cradle")
    retainer = [
        box("Orange load strap", (0, .052, .043), (.205, .036, .012), mats["orange"], .004),
        box("Quick-release frame", (.025, .055, .052), (.060, .041, .014), mats["binding"], .004),
        box("Alloy buckle insert", (.029, .055, .060), (.035, .024, .008), mats["alloy"], .002),
        box("Buckle button", (.057, .055, .059), (.014, .017, .011), mats["teal"], .002),
    ]
    for i in range(9):
        x = -.091 + i * .010
        for y in (.040, .065):
            retainer.append(rod("Contrast bar tack", (x, y, .050), (x + .0042, y, .050),
                                .00075, mats["ink"], 8))
    bind_parts(retainer, rig, "Retainer", "Quick release and webbing")

    def pose(ang=0, sway=ZERO, twist=ZERO):
        return {"HarnessRoot": (sway, twist), "Retainer": (ZERO, (ang, 0, 0))}

    ready = action(rig, "HarnessReady", [(0, pose()), (24, pose(-1)), (48, pose())])
    action(rig, "HarnessLatch", [(0, pose(40)), (7, pose(39)), (12, pose()), (15, pose(-5)),
                                 (21, pose())], (("HarnessTransfer", 12),))
    action(rig, "HarnessWalk", [(0, pose()), (6, pose(2, (.009, .003, .007), (2, -1, 2))),
                                 (12, pose()), (18, pose(2, (-.008, -.003, -.009), (-3, 2, -2))),
                                 (24, pose())])
    action(rig, "HarnessJumpLand", [(0, pose()), (4, pose(3, (0, .006, -.025), (-7, 0, 2))),
                                     (10, pose(2, (0, 0, .014), (4, 0, -1))),
                                     (16, pose(7, (0, -.021, -.040), (-10, 2, 4))),
                                     (21, pose(1, (.005, .006, .011), (5, -1, -2))), (28, pose())])
    return rig, ready


def grabber_asset(mats):
    rig = make_rig("LongReachGrabber", [
        ("ToolRoot", (0, 0, 0), (0, .12, 0), None, True),
        ("Trigger", (0, .042, -.032), (0, .108, -.032), "ToolRoot", True),
        ("JawLeft", (-.031, .600, .009), (-.031, .715, .009), "ToolRoot", True),
        ("JawRight", (.031, .600, .009), (.031, .715, .009), "ToolRoot", True),
        ("SocketJaw", (0, .688, .009), (0, .738, .009), "ToolRoot", False),
    ])
    parts = [
        box("Pistol grip", (.004, -.017, -.010), (.047, .089, .058), mats["binding"], .012),
        box("Glass nylon grip shell", (0, .035, .009), (.052, .109, .045), mats["teal"], .008),
        box("Front handle guard", (0, .078, -.018), (.055, .019, .048), mats["blackened"], .004),
        box("Guard return", (0, .057, -.041), (.047, .054, .011), mats["blackened"], .004),
        rod("Extruded reach shaft", (0, .083, .009), (0, .571, .009), .014, mats["alloy"], 12),
        rod("Bowden line", (.010, .080, -.006), (.010, .566, -.006), .0038, mats["binding"], 12),
        box("Head yoke", (0, .575, .009), (.096, .060, .032), mats["teal"], .008),
        box("Asset plate", (0, .143, .022), (.043, .123, .010), mats["blackened"], .004),
        badge("Eli tool mark", "ELI  /  R-01", (0, .146, .0272), .0115, mats["ink"], math.pi / 2),
    ]
    for y in (.206, .228, .498, .536):
        parts.append(rod("Orange shaft band", (0, y - .008, .009), (0, y + .008, .009), .0175,
                         mats["orange"]))
    for x in (-.032, .032):
        parts.append(rod("Captive pivot", (x, .596, -.012), (x, .596, .032), .009, mats["alloy"], 16))
    for i in range(5):
        parts.append(box("Knurled grip strip", (0, -.045 + i * .010, -.039), (.033, .004, .005),
                         mats["reinforcement"], .002))
    bind_parts(parts, rig, "ToolRoot", "Handle, yoke and extruded shaft")
    trigger = box("Orange trigger lever", (0, .068, -.027), (.023, .065, .014), mats["orange"], .005)
    bind_parts([trigger], rig, "Trigger", "Trigger lever")
    for side, bone in ((-1, "JawLeft"), (1, "JawRight")):
        outline = [(side * .031, .598, .009), (side * .048, .643, .009),
                   (side * .046, .678, .009), (side * .025, .710, .009)]
        parts = []
        for a, b in zip(outline, outline[1:]):
            parts.append(rod("Forged jaw", a, b, .0105, mats["blackened"], 16))
        parts.extend([
            box("Orange jaw finger", (side * .031, .691, .009), (.029, .056, .024), mats["orange"], .006),
            box("Replaceable grip pad", (side * .017, .697, .009), (.014, .043, .023), mats["binding"], .004),
        ])
        for i in range(5):
            parts.append(box("Jaw tooth", (side * .009, .681 + i * .006, .009), (.006, .0037, .020),
                             mats["reinforcement"], .0016))
        bind_parts(parts, rig, bone, "Jaw assembly " + bone)

    def pose(opening, squeeze=0, at=ZERO, tilt=ZERO):
        return {"ToolRoot": (at, tilt), "Trigger": (ZERO, (squeeze, 0, 0)),
                "JawLeft": (ZERO, (0, 0, opening)), "JawRight": (ZERO, (0, 0, -opening))}

    ready = action(rig, "GrabberReady", [(0, pose(21)), (1, pose(21))])
    action(rig, "GrabberClose", [(0, pose(21)), (8, pose(21, 0)), (12, pose(2, 21)),
                                (15, pose(2, 21)), (26, pose(2, 21))], (("JawContact", 12),))
    action(rig, "GrabberOpen", [(0, pose(2, 21)), (7, pose(2, 21)), (11, pose(22, 0)),
                               (20, pose(21, 0))], (("JawRelease", 11),))
    return rig, ready


def build(root, name, factory):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = FPS
    scene.unit_settings.system = "METRIC"
    scene.frame_start, scene.frame_end = 0, 48
    rig, preview = factory(material_set())
    rig.animation_data.action = preview
    scene.frame_set(0)
    bpy.context.view_layer.update()
    activate(rig)
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                space = area.spaces.active
                space.region_3d.view_location = (0, .36 if name != "eli_carry_harness" else .04, -.20)
                space.region_3d.view_distance = 1.04
                space.clip_start = .005
                space.shading.color_type = "MATERIAL"

    source = root / "assets" / "source" / "collection" / f"{name}.blend"
    export = root / "assets" / "models" / "collection" / f"{name}.glb"
    source.parent.mkdir(parents=True, exist_ok=True)
    export.parent.mkdir(parents=True, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(source), compress=True)
    bpy.ops.export_scene.gltf(filepath=str(export), export_format="GLB", export_yup=True,
                              export_animation_mode="ACTIONS", export_frame_range=False,
                              export_force_sampling=True, export_rest_position_armature=True,
                              export_def_bones=False)
    evaluated = bpy.context.evaluated_depsgraph_get()
    corners = [obj.matrix_world @ Vector(corner) for obj in scene.objects if obj.type == "MESH"
               for corner in obj.evaluated_get(evaluated).bound_box]
    size = [round(max(p[i] for p in corners) - min(p[i] for p in corners), 4) for i in range(3)]
    print(f"COLLECTION_ASSET {name} dimensions Blender XYZ {size}; preview {preview.name}", flush=True)


if __name__ == "__main__":
    factories = {"eli_work_gloves": glove_asset, "eli_carry_harness": harness_asset,
                 "eli_long_reach_grabber": grabber_asset}
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project-root", type=Path, required=True)
    parser.add_argument("--asset", choices=factories)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    for key in [args.asset] if args.asset else factories:
        build(args.project_root.resolve(), key, factories[key])
