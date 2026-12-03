"""Generate the editable RECLAIM-01 art pilot and its Godot glTF export.

Run in Blender 5.2 LTS:
blender --background --factory-startup --python-exit-code 1 --python tools/blender/build_reclaim01.py -- --project-root .
"""
import argparse
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

MATERIAL_SPECS = {
    # sRGB swatch, metalness, roughness, emission strength
    "Petroleum": ("17343D", 0.20, 0.62, 0.0),
    "Oxidized Teal": ("287785", 0.28, 0.54, 0.0),
    "Enamel Orange": ("E87939", 0.14, 0.38, 0.0),
    "Amber Signal": ("E9AF59", 0.00, 0.31, 2.2),
    "Graphite": ("263039", 0.22, 0.67, 0.0),
    "Brushed Steel": ("75868A", 0.62, 0.36, 0.0),
    "Ivory Stencil": ("EBE5D5", 0.00, 0.55, 0.0),
    "Intake Shadow": ("132229", 0.00, 0.80, 0.0),
    "Oxide": ("835B42", 0.18, 0.76, 0.0),
    "Console Glass": ("263F42", 0.25, 0.27, 0.0),
}
TRIANGLE_BUDGET = 12_000


def linear_channel(channel):
    value = int(channel, 16) / 255
    return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4


def make_materials():
    materials = {}
    for name, (swatch, metallic, roughness, emission) in MATERIAL_SPECS.items():
        rgba = (*[linear_channel(swatch[i:i + 2]) for i in (0, 2, 4)], 1.0)
        material = bpy.data.materials.new("NW_" + name)
        material.diffuse_color = rgba
        shader = material.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = rgba
        shader.inputs["Metallic"].default_value = metallic
        shader.inputs["Roughness"].default_value = roughness
        shader.inputs["Emission Color"].default_value = rgba
        shader.inputs["Emission Strength"].default_value = emission
        materials[name] = material
    return materials


class Terminal:
    def __init__(self):
        self.materials = make_materials()
        self.objects = []
        self.collection = None

    def section(self, name):
        self.collection = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(self.collection)

    def finish(self, ob, name, material, bevel, segments=2):
        ob.name = name
        ob.data.name = name
        if self.collection not in ob.users_collection:
            previous = list(ob.users_collection)
            self.collection.objects.link(ob)
            for collection in previous:
                collection.objects.unlink(ob)
        ob.data.materials.append(self.materials[material])
        if bevel:
            rim = ob.modifiers.new("Machined edges", "BEVEL")
            rim.width = bevel
            rim.segments = segments
            rim.harden_normals = True
        self.objects.append(ob)
        return ob

    def box(self, name, center, size, material, bevel=0.016, tilt=0):
        bpy.ops.mesh.primitive_cube_add(size=1, location=center)
        ob = bpy.context.object
        ob.dimensions = size
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        ob.rotation_euler.y = tilt
        return self.finish(ob, name, material, bevel, segments=1 if bevel <= 0.010 else 2)

    def cylinder_between(self, name, start, end, radius, material,
                         vertices=16, bevel=0.006):
        start, end = Vector(start), Vector(end)
        axis = end - start
        bpy.ops.mesh.primitive_cylinder_add(
            vertices=vertices, radius=radius, depth=axis.length, location=(start + end) / 2
        )
        ob = bpy.context.object
        ob.rotation_euler = axis.to_track_quat("Z", "Y").to_euler()
        for face in ob.data.polygons:
            face.use_smooth = len(face.vertices) == 4
        return self.finish(ob, name, material, bevel, segments=1)

    def mesh(self, name, vertices, faces, material, bevel=0):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(vertices, [], faces)
        mesh.update()
        ob = bpy.data.objects.new(name, mesh)
        self.collection.objects.link(ob)
        return self.finish(ob, name, material, bevel)

    def plate(self, name, profile, front, back, material, bevel=0.012):
        """Extrude a counterclockwise X/Z outline from front to back."""
        count = len(profile)
        vertices = [(x, y, z) for y in (front, back) for x, z in profile]
        faces = [tuple(range(count)), tuple(reversed(range(count, count * 2)))]
        faces.extend(((i + 1) % count, i, i + count, (i + 1) % count + count)
                     for i in range(count))
        return self.mesh(name, vertices, faces, material, bevel)

    def text(self, name, body, center, size, material="Ivory Stencil", rear=False):
        data = bpy.data.curves.new(name, "FONT")
        data.body = body
        data.align_x = "CENTER"
        data.size = size
        data.resolution_u = 3
        ob = bpy.data.objects.new(name, data)
        self.collection.objects.link(ob)
        ob.location = center
        ob.rotation_euler = (math.pi / 2, 0, math.pi if rear else 0)
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.convert(target="MESH")
        return self.finish(bpy.context.object, name, material, 0)

    def build(self):
        self.section("01 Chassis and cladding")
        self.box("01_Chassis", (0, 0, 0.25), (2.40, 1.74, 0.29), "Graphite", 0.044)
        for x in (-0.91, 0.91):
            for y in (-0.57, 0.57):
                self.box("FootPad", (x, y, 0.036), (0.41, 0.46, 0.072), "Brushed Steel", 0.012)
                self.box("LoadBearingFoot", (x, y, 0.13), (0.27, 0.31, 0.18), "Petroleum", 0.027)
        self.box("02_MainHousing", (0, 0.33, 1.29), (2.16, 1.05, 1.98), "Oxidized Teal", 0.065)
        self.box("LowerCabinet", (0, -0.355, 0.645), (2.15, 0.99, 0.61), "Oxidized Teal", 0.058)
        self.plate("03_TopCrown", [
            (-1.275, 2.20), (1.275, 2.20), (1.275, 2.33), (1.04, 2.50),
            (-1.04, 2.50), (-1.275, 2.33),
        ], -0.90, 0.925, "Petroleum", 0.024)
        self.plate("CrownFace", [
            (-1.09, 2.225), (1.09, 2.225), (0.94, 2.439), (-0.94, 2.439),
        ], -0.917, -0.882, "Graphite", 0.009)
        self.text("NameBadge", "RECLAIM-01", (0.035, -0.919, 2.257), 0.220)
        self.box("BadgeRegistration", (-0.916, -0.918, 2.305), (0.12, 0.006, 0.037),
                 "Enamel Orange", 0.002)
        self.box("SignalSocket", (-0.76, -0.60, 2.50), (0.38, 0.26, 0.058),
                 "Graphite", 0.012)
        self.box("StatusBeacon", (-0.76, -0.60, 2.558), (0.30, 0.17, 0.084),
                 "Amber Signal", 0.020)
        self.box("CrownRidge", (0.33, 0.14, 2.49), (0.79, 1.17, 0.11), "Oxidized Teal", 0.048)
        for x in (-1.01, 1.01):
            self.box("CornerStanchion", (x, -0.54, 1.30), (0.30, 0.55, 1.89),
                     "Petroleum", 0.046)
            self.box("CornerShoe", (x, -0.66, 0.43), (0.34, 0.34, 0.20), "Graphite", 0.025)

        self.section("02 Intake and drive")
        self.box("IntakeBackWall", (0, -0.205, 1.55), (1.84, 0.15, 1.30),
                 "Intake Shadow", 0.028)
        self.box("RecessedRoof", (0, -0.55, 2.062), (1.82, 0.58, 0.35), "Graphite", 0.027)
        self.box("IntakeShadowCeiling", (0, -0.56, 1.894), (1.58, 0.55, 0.04),
                 "Intake Shadow", 0.008)

        for side in (-1, 1):
            outline = [(0.755, 1.03), (0.93, 1.03), (1.01, 1.19), (1.01, 1.84),
                       (0.89, 2.01), (0.74, 2.01), (0.81, 1.83), (0.81, 1.23)]
            if side < 0:
                outline = [(-x, z) for x, z in reversed(outline)]
            self.plate("IntakeJamb", outline, -0.921, -0.715, "Enamel Orange", 0.027)
            self.box("BearingWall", (side * 0.805, -0.51, 1.53), (0.15, 0.62, 0.85),
                     "Petroleum", 0.021)
            self.box("CavityGuide", (side * 0.722, -0.51, 1.26), (0.057, 0.52, 0.18),
                     "Brushed Steel", 0.012)

        self.plate("IntakeHeader", [
            (-0.895, 1.915), (0.895, 1.915), (0.78, 2.08), (-0.78, 2.08),
        ], -0.923, -0.73, "Enamel Orange", 0.017)
        self.plate("IntakeSill", [
            (-0.86, 0.955), (0.86, 0.955), (0.94, 1.115), (-0.94, 1.115),
        ], -0.925, -0.70, "Enamel Orange", 0.018)
        self.box("FeedRamp", (0, -0.56, 1.112), (1.50, 0.58, 0.08),
                 "Brushed Steel", 0.016)
        for x in (-0.53, -0.27, 0, 0.27, 0.53):
            self.box("ThresholdWearStrip", (x, -0.615, 1.157), (0.07, 0.36, 0.014),
                     "Graphite", 0.003)
        for x in (-0.76, -0.63, -0.50, 0.50, 0.63, 0.76):
            self.plate("HazardSlash", [
                (x - 0.042, 0.98), (x + 0.018, 0.98),
                (x + 0.071, 1.08), (x + 0.011, 1.08),
            ], -0.926, -0.924, "Graphite", 0)
        self.text("IntakeLabel", "FEED HERE", (0, -0.927, 0.996), 0.113, "Graphite")
        for y, z in ((-0.705, 1.335), (-0.543, 1.600)):
            self.cylinder_between("FeedRoller", (-0.716, y, z), (0.716, y, z),
                                  0.108, "Graphite", vertices=24)
            for x in (-0.57, -0.38, -0.19, 0.0, 0.19, 0.38, 0.57):
                self.cylinder_between("RollerTractionRing", (x - 0.018, y, z),
                                      (x + 0.018, y, z), 0.116, "Brushed Steel", vertices=16, bevel=0)
            for side in (-1, 1):
                self.cylinder_between("FeedAxle", (side * 0.69, y, z), (side * 0.85, y, z),
                                      0.063, "Brushed Steel")

        self.section("03 Operator deck")
        self.box("FrontServiceDoor", (-0.43, -0.855, 0.643), (1.00, 0.081, 0.43),
                 "Petroleum", 0.035)
        for x in (-0.83, -0.03):
            self.box("DoorHinge", (x, -0.897, 0.63), (0.055, 0.026, 0.20), "Brushed Steel", 0.008)
        self.box("SerialPlate", (-0.43, -0.901, 0.66), (0.54, 0.025, 0.16), "Graphite", 0.009)
        self.text("SerialStencil", "SHIFT 00", (-0.43, -0.915, 0.644), 0.105)
        self.box("ConsoleFrame", (0.54, -0.857, 0.699), (0.70, 0.119, 0.47),
                 "Graphite", 0.031)
        self.box("ConsoleReadout", (0.472, -0.917, 0.743), (0.414, 0.023, 0.247),
                 "Console Glass", 0.006)
        self.text("ReadyLegend", "READY", (0.473, -0.931, 0.731), 0.10, "Amber Signal")
        self.cylinder_between("OperatorButton", (0.79, -0.905, 0.720), (0.79, -0.934, 0.720),
                              0.053, "Enamel Orange")
        self.box("ConsoleLowerTrim", (0.542, -0.918, 0.521), (0.52, 0.025, 0.031),
                 "Brushed Steel", 0.006)
        self.box("IntakeTaskLight", (0, -0.842, 1.921), (0.62, 0.073, 0.037),
                 "Amber Signal", 0.007)

        self.section("04 Cooling and hydraulic return")
        for side in (-1, 1):
            x = side * 1.10
            self.box("SideServicePanel", (x, 0.29, 1.26), (0.105, 0.99, 1.31),
                     "Petroleum", 0.035)
            self.box("SideVentWell", (side * 1.151, 0.48, 1.43), (0.043, 0.45, 0.61),
                     "Intake Shadow", 0.013)
            for z in (1.22, 1.33, 1.44, 1.55, 1.66):
                self.box("SideCoolingLouver", (side * 1.176, 0.48, z),
                         (0.067, 0.40, 0.049), "Brushed Steel", 0.006)
            self.box("DiagonalLoadBrace", (side * 1.09, -0.27, 0.93), (0.16, 0.69, 1.27),
                     "Petroleum", 0.031, side * 0.095)
            for z, material in ((0.52, "Oxide"), (2.04, "Brushed Steel")):
                self.cylinder_between("RiserSocket", (side * 1.04, 0.026, z),
                                      (side * 1.205, 0.026, z), 0.105, material)
            self.cylinder_between("PressureRiser", (side * 1.195, 0.026, 0.52),
                                  (side * 1.195, 0.026, 2.04), 0.051, "Brushed Steel")
            for z in (0.57, 1.75, 1.99):
                self.cylinder_between("CompressionFitting", (side * 1.195, 0.026, z - 0.035),
                                      (side * 1.195, 0.026, z + 0.035), 0.072, "Oxide", 12)

        self.box("RearAccess", (0, 0.847, 1.25), (1.82, 0.115, 1.63), "Petroleum", 0.043)
        self.box("RearCoolingWell", (-0.25, 0.904, 1.29), (1.16, 0.028, 1.10),
                 "Intake Shadow", 0.009)
        for i in range(7):
            self.box("RearCoolingLouver", (-0.25, 0.912, 0.87 + 0.14 * i),
                     (1.08, 0.025, 0.061), "Brushed Steel", 0.010)
        for x in (-0.81, 0.81):
            for z in (0.57, 1.94):
                self.cylinder_between("RearFastener", (x, 0.894, z), (x, 0.917, z),
                                      0.032, "Brushed Steel", 8, 0.003)
        self.box("RearRatingPlate", (0.58, 0.901, 1.56), (0.42, 0.039, 0.32),
                 "Graphite", 0.012)
        self.text("RearUnitMark", "01", (0.59, 0.923, 1.489), 0.204, rear=True)
        self.box("RearWarningMark", (0.58, 0.922, 1.456), (0.24, 0.006, 0.023),
                 "Enamel Orange", 0.002)
        self.box("RearDisconnect", (0.56, 0.87, 0.93), (0.40, 0.102, 0.35),
                 "Oxidized Teal", 0.021)
        self.box("RearServiceHandle", (0.56, 0.922, 0.94), (0.19, 0.012, 0.043),
                 "Oxide", 0.004)


def evaluate(objects):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    bounds_min = [math.inf] * 3
    bounds_max = [-math.inf] * 3
    triangles = 0
    for ob in objects:
        evaluated = ob.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        mesh.calc_loop_triangles()
        triangles += len(mesh.loop_triangles)
        for vertex in mesh.vertices:
            point = evaluated.matrix_world @ vertex.co
            for axis in range(3):
                bounds_min[axis] = min(bounds_min[axis], point[axis])
                bounds_max[axis] = max(bounds_max[axis], point[axis])
        evaluated.to_mesh_clear()
    return triangles, bounds_min, bounds_max


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--project-root", required=True, type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    root = args.project_root.resolve()
    if bpy.app.version[:2] != (5, 2):
        raise RuntimeError("Use Blender 5.2 LTS to build this asset")
    if not (root / "project.godot").is_file():
        raise RuntimeError(f"Path is not a Godot project root: {root}")

    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.length_unit = "METERS"
    bpy.context.preferences.filepaths.save_version = 0
    terminal = Terminal()
    terminal.build()
    triangles, lower, upper = evaluate(terminal.objects)
    if triangles > TRIANGLE_BUDGET:
        raise RuntimeError(f"Art pilot exceeds {TRIANGLE_BUDGET} triangles: {triangles}")

    bpy.ops.object.select_all(action="DESELECT")
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                view = area.spaces.active
                view.shading.color_type = "MATERIAL"
                view.region_3d.view_location = (0, 0, 1.26)
                view.region_3d.view_distance = 4.95
                view.region_3d.view_rotation = Vector((2.3, -5.0, 1.4)).to_track_quat("Z", "Y")
    blend = root / "assets/source/reclaim_01_terminal.blend"
    glb = root / "assets/models/reclaim_01_terminal.glb"
    blend.parent.mkdir(parents=True, exist_ok=True)
    glb.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(blend))
    for ob in terminal.objects:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(glb), export_format="GLB", use_selection=True, export_apply=True,
        export_yup=True, export_cameras=False, export_lights=False,
    )
    if not blend.is_file() or not glb.is_file() or glb.stat().st_size < 1000:
        raise RuntimeError("Blender did not emit both output files")
    print("NOWASTE_BLENDER_EXPORT_OK:", json.dumps({
        "source_blend": str(blend), "export_glb": str(glb),
        "objects": len(terminal.objects), "triangles": triangles,
        "bounds_min_xyz_m": [round(v, 4) for v in lower],
        "bounds_max_xyz_m": [round(v, 4) for v in upper],
        "dimensions_wdh_m": [round(hi - lo, 4) for lo, hi in zip(lower, upper)],
        "blender_front": "-Y", "gltf_front": "+Z",
        "authoring_tool": bpy.app.version_string,
    }))


if __name__ == "__main__":
    main()
