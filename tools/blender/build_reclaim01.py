r"""Build a first-pass industrial RECLAIM-01 terminal in Blender 5.2 LTS.

Requires bpy from Blender. Run:
blender --background --factory-startup --python tools/blender/build_reclaim01.py -- --project-root C:\NoWaste

This generator is source for an ART PILOT, not a finished approved game asset.
"""
import argparse
import json
import math
import sys
from pathlib import Path

import bpy

HEX = {
    "petroleum": "#17343D", "teal": "#287785", "orange": "#E87939",
    "amber": "#E9AF59", "concrete": "#8E9998", "graphite": "#263039",
    "steel": "#4E6267", "cream": "#D4DDDA", "recess": "#10242B"
}
MATERIALS = {}
CREATED = []


def create_material(name, color, metallic=0.0, roughness=0.55, emission=0.0):
    color = tuple(int(color[n:n + 2], 16) / 255.0 for n in (1, 3, 5))
    mat = bpy.data.materials.new("NW_" + name)
    mat.use_nodes = True
    mat.diffuse_color = (*color, 1.0)
    node = mat.node_tree.nodes.get("Principled BSDF")
    node.inputs["Base Color"].default_value = (*color, 1.0)
    node.inputs["Metallic"].default_value = metallic
    node.inputs["Roughness"].default_value = roughness
    if emission:
        node.inputs["Emission Color"].default_value = (*color, 1.0)
        node.inputs["Emission Strength"].default_value = emission
    return mat


def cube(name, center, dimensions, material, bevel=0.025, angle=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=center)
    ob = bpy.context.object
    ob.name = name
    ob.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    ob.rotation_euler[1] = angle
    ob.data.materials.append(MATERIALS[material])
    if bevel:
        mod = ob.modifiers.new("Corner highlights", "BEVEL")
        mod.width = bevel
        mod.segments = 2
    CREATED.append(ob)
    return ob


def cylinder(name, center, radius, length, material, direction="z", vertices=24):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=length, location=center)
    ob = bpy.context.object
    ob.name = name
    if direction == "x":
        ob.rotation_euler[1] = math.pi / 2
    elif direction == "y":
        ob.rotation_euler[0] = math.pi / 2
    ob.data.materials.append(MATERIALS[material])
    bevel = ob.modifiers.new("Machined rim", "BEVEL")
    bevel.width = 0.014
    bevel.segments = 2
    CREATED.append(ob)
    return ob


def lettering(name, content, center, size=0.19, material="cream"):
    data = bpy.data.curves.new(name, "FONT")
    data.body = content
    data.size = size
    data.align_x = "CENTER"
    data.extrude = 0.002
    ob = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(ob)
    ob.location = center
    ob.rotation_euler[0] = math.pi / 2
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.convert(target="MESH")
    ob = bpy.context.object
    ob.data.materials.append(MATERIALS[material])
    CREATED.append(ob)
    return ob


def model():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for name, color in HEX.items():
        METALLIC = 0.3 if name in ("teal", "steel", "graphite") else 0.05
        ROUGHNESS = 0.4 if name in ("steel", "amber") else 0.65
        MATERIALS[name] = create_material(name, color, METALLIC, ROUGHNESS,
                                         0.95 if name == "amber" else 0.0)

    # Cabinet / floor-grounded feet (Z-up Blender; glTF performs axis conversion).
    cube("01_Chassis", (0, 0, 0.22), (2.43, 1.78, 0.33), "graphite", 0.065)
    for x in (-0.93, 0.93):
        for y in (-0.57, 0.57):
            cube("Foot", (x, y, 0.085), (0.31, 0.42, 0.16), "steel", 0.027)
    cube("02_MainHousing", (0, 0.04, 1.28), (2.26, 1.57, 2.02), "teal", 0.10)
    cube("03_TopCrown", (0, 0.02, 2.37), (2.55, 1.85, 0.22), "petroleum", 0.035)
    cube("04_FrontFacePlate", (0, -0.805, 1.39), (2.02, 0.075, 1.58), "petroleum", 0.045)

    # Deep mechanical mouth with orange intake frame.
    cube("05_IntakeRecess", (0, -0.858, 1.50), (1.67, 0.055, 0.86), "recess", 0.025)
    for x in (-0.83, 0.83):
        cube("MouthVerticalRail", (x, -0.899, 1.50), (0.075, 0.085, 1.02), "orange", 0.012)
    for z in (0.99, 2.01):
        cube("MouthHorizontalRail", (0, -0.899, z), (1.77, 0.085, 0.075), "orange", 0.012)
    for z in (1.28, 1.51, 1.74):
        cylinder("FeedRoller", (0, -0.91, z), 0.084, 1.40, "steel", "x", 24)
        for x in (-0.66, -0.35, 0.0, 0.35, 0.66):
            cylinder("FeedRollerCollar", (x, -0.91, z), 0.092, 0.040, "graphite", "x", 16)

    # Operator console, service doors, and contrasted readouts.
    cube("ConsoleFrame", (0.72, -0.88, 0.67), (0.46, 0.12, 0.37), "steel", 0.025)
    cube("ConsoleScreen", (0.72, -0.952, 0.69), (0.35, 0.018, 0.20), "amber", 0.006)
    cube("ServiceDoor", (-0.57, -0.85, 0.64), (0.72, 0.05, 0.41), "graphite", 0.02)
    cylinder("ServiceDoorLatch", (-0.25, -0.905, 0.64), 0.075, 0.07, "steel", "y", 16)

    # Long side pipework is physically attached to the housing.
    for side in (-1, 1):
        x = side * 1.19
        cylinder("PressureRiser", (x, 0.22, 1.28), 0.074, 1.68, "steel", "z", 20)
        cylinder("ValveRing", (x, 0.22, 1.84), 0.127, 0.085, "orange", "z", 24)
        cube("SideServicePanel", (x, -0.08, 1.10), (0.08, 0.83, 1.24), "petroleum", 0.025)
        for j in range(5):
            cube("VentSlat", (x + side * 0.052, -0.08, 0.73 + 0.16 * j),
                 (0.036, 0.64, 0.044), "steel", 0.008)
    for x in (-0.87, 0.87):
        for z in (0.50, 2.21):
            cylinder("FrontHousingBolt", (x, -0.89, z), 0.048, 0.05, "steel", "y", 12)

    # Illuminated signal head and deliberately understated serial plaque.
    cube("CorporatePlinth", (0, -0.83, 2.21), (1.5, 0.045, 0.20), "graphite", 0.012)
    lettering("NameBadge", "RECLAIM / 01", (0, -0.87, 2.17), 0.18)
    for i, x in enumerate((-0.47, 0.0, 0.47)):
        cube("StatusBeacon" + str(i), (x, -0.80, 2.47), (0.21, 0.24, 0.12),
             "amber" if i == 1 else "orange", 0.02)

    # REAR-facing engineered cooling panel (not a freestanding floating ornament).
    cube("RearAccess", (0, 0.86, 1.23), (1.76, 0.065, 1.58), "petroleum", 0.035)
    for i in range(6):
        cube("RearVent" + str(i), (0, 0.914, 0.79 + i * 0.18),
             (1.36, 0.05, 0.065), "steel", 0.006)


def evaluate():
    deps = bpy.context.evaluated_depsgraph_get()
    triangles = 0
    for ob in CREATED:
        evaluated = ob.evaluated_get(deps)
        mesh = evaluated.to_mesh()
        triangles += sum(max(0, len(face.vertices) - 2) for face in mesh.polygons)
        evaluated.to_mesh_clear()
    return triangles


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--project-root", required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    if bpy.app.version < (4, 5, 0):
        raise RuntimeError("Blender 4.5+ required; 5.2 LTS is the pinned production version")
    root = Path(args.project_root).resolve()
    if not (root / "project.godot").exists():
        raise RuntimeError("Path is not a Godot project root: " + str(root))
    src = root / "assets" / "source"
    out = root / "assets" / "models"
    src.mkdir(parents=True, exist_ok=True)
    out.mkdir(parents=True, exist_ok=True)

    model()
    triangles = evaluate()
    if triangles > 12000:
        raise RuntimeError(f"Art pilot exceeds 12k triangles: {triangles}")
    blend = src / "reclaim_01_terminal.blend"
    glb = out / "reclaim_01_terminal.glb"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend))
    bpy.ops.object.select_all(action="DESELECT")
    for ob in CREATED:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(glb), export_format="GLB", use_selection=True, export_apply=True
    )
    if not blend.is_file() or not glb.is_file() or glb.stat().st_size < 1000:
        raise RuntimeError("Blender did not emit both valid output files")
    print("NOWASTE_BLENDER_EXPORT_OK:", json.dumps({
        "source_blend": str(blend), "export_glb": str(glb),
        "objects": len(CREATED), "triangles": triangles, "authoring_tool": bpy.app.version_string
    }))


if __name__ == "__main__":
    main()
