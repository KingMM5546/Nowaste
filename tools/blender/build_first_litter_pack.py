"""Build editable originals and export the first six NoWaste litter assets.

Run from Blender 5.2 LTS with --background --python-exit-code 1 --python.
The optional --project-root argument follows Blender's -- separator.
"""

import argparse
import json
import sys
from math import cos, exp, pi, sin, sqrt, tau
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector


def color(hex_code):
    return [int(hex_code[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def material(name, tint, roughness, metallic=0, art=None):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color(tint), 1)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*[
        c / 12.92 if c < 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in color(tint)
    ], 1)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if art:
        image = bpy.data.images.new(name, art.size, art.size, alpha=False)
        image.pixels.foreach_set(art.pixels.astype(np.float32).ravel())
        image.pack()
        texture = mat.node_tree.nodes.new("ShaderNodeTexImage")
        texture.image = image
        mat.node_tree.links.new(texture.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


# Original block lettering. The same graphics are embedded in the GLB and packed in the master.
GLYPHS = {
    "0": (14, 19, 21, 21, 21, 25, 14), "4": (2, 6, 10, 18, 31, 2, 2),
    "A": (14, 17, 17, 31, 17, 17, 17), "B": (30, 17, 17, 30, 17, 17, 30),
    "C": (15, 16, 16, 16, 16, 16, 15), "E": (31, 16, 16, 30, 16, 16, 31),
    "F": (31, 16, 16, 30, 16, 16, 16), "H": (17, 17, 17, 31, 17, 17, 17),
    "I": (31, 4, 4, 4, 4, 4, 31), "M": (17, 27, 21, 21, 17, 17, 17),
    "P": (30, 17, 17, 30, 16, 16, 16), "R": (30, 17, 17, 30, 20, 18, 17),
    "S": (15, 16, 16, 14, 1, 1, 30), "T": (31, 4, 4, 4, 4, 4, 4),
    "U": (17, 17, 17, 17, 17, 17, 14), "Y": (17, 17, 10, 4, 4, 4, 4),
    "Z": (31, 1, 2, 4, 8, 16, 31), " ": (0, 0, 0, 0, 0, 0, 0),
}


class Artwork:
    size = 512

    def __init__(self, base):
        line = (np.arange(self.size) + 0.5) / self.size
        self.u, self.v = np.meshgrid(line, line)
        self.pixels = np.ones((self.size, self.size, 4), dtype=np.float32)
        self.pixels[..., :3] = color(base)

    def paint(self, mask, tint):
        self.pixels[mask, :3] = color(tint)

    def rect(self, x, y, width, height, tint, shear=0):
        u = self.u - shear * (self.v - y)
        self.paint((u >= x) & (u < x + width) & (self.v >= y) & (self.v < y + height), tint)

    def text(self, message, x, y, sx, sy, tint, shear=0):
        for k, char in enumerate(message):
            for row, bits in enumerate(GLYPHS[char][::-1]):
                for col in range(5):
                    if bits & (16 >> col):
                        self.rect(x + (6 * k + col) * sx + row * sy * shear,
                                  y + row * sy, sx, sy, tint, shear)

    def wear(self, seed, strength):
        rng = np.random.default_rng(seed)
        grain = rng.normal(0, strength, (self.size, self.size))
        self.pixels[..., :3] *= (1 + grain[..., None])
        np.clip(self.pixels, 0, 1, out=self.pixels)


def mesh(name, points, faces, mat, uv=None, smooth=True):
    data = bpy.data.meshes.new(name)
    data.from_pydata(points, [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(mat)
    for face in data.polygons:
        face.use_smooth = smooth
    if uv:
        layer = data.uv_layers.new(name="Print UV")
        for face, coords in zip(data.polygons, uv):
            for loop, coord in zip(face.loop_indices, coords):
                layer.data[loop].uv = coord
    return obj


def surface(name, nu, nv, sample, mat, *, wrap=False, reverse=False):
    stride = nu if wrap else nu + 1
    points = [sample(i / nu, j / nv) for j in range(nv + 1) for i in range(stride)]
    faces, uv = [], []
    for j in range(nv):
        for i in range(nu):
            i_next = (i + 1) % stride
            face = (j * stride + i, j * stride + i_next,
                    (j + 1) * stride + i_next, (j + 1) * stride + i)
            coords = ((i / nu, j / nv), ((i + 1) / nu, j / nv),
                      ((i + 1) / nu, (j + 1) / nv), (i / nu, (j + 1) / nv))
            faces.append(face[::-1] if reverse else face)
            uv.append(coords[::-1] if reverse else coords)
    return mesh(name, points, faces, mat, uv)


def radial(name, rings, deform, mat, sectors=64, reverse=False):
    def sample(u, v):
        return deform(rings[round(v * (len(rings) - 1))], tau * u)
    return surface(name, sectors, len(rings) - 1, sample, mat, wrap=True, reverse=reverse)


def thickness(obj, meters):
    mod = obj.modifiers.new("Physical sheet thickness", "SOLIDIFY")
    mod.thickness = meters


def can():
    art = Artwork("D24830")
    art.paint(np.abs((art.v - 0.19 * art.u) % 0.55 - 0.25) < 0.056, "EA783E")
    art.rect(0.29, 0.10, 0.42, 0.80, "A82B2C", 0.13)
    art.rect(0.30, 0.16, 0.37, 0.012, "FFD184", 0.13)
    art.text("SHIFT", 0.321, 0.32, 0.012, 0.046, "FFF2CF", 0.11)
    art.text("FIZZ", 0.376, 0.72, 0.007, 0.013, "FFD184")
    wear = (np.sin(171 * art.u + 62 * art.v) > 0.993) & (np.cos(22 * art.u - 38 * art.v) > 0.81)
    art.paint(wear, "D5C0AA")
    art.wear(21, 0.027)
    print_mat = material("SHIFT red lithograph", "D24830", 0.36, 0.28, art)
    bare = material("Drawn aluminum", "D5CCC0", 0.29, 0.72)
    dark = material("Opened can interior", "242B31", 0.43, 0.28)

    def body(ring, a):
        x, r = ring
        b = a - pi
        weight = exp(-((x + 0.012) / 0.038) ** 4)
        dent = weight * (0.49 * exp(-(b / 0.56) ** 2) + 0.19 * sin(3 * a + 120 * x) ** 4)
        fold = 0.004 * weight * sin(108 * x + 2 * a) * cos(4 * a)
        return (x + fold, (r * (1 - dent) + fold) * sin(a) + 0.003 * sin(31 * x),
                0.028 - (r * (1 - dent) + fold) * 0.87 * cos(a) + 0.004 * sin(37 * x))

    barrel = []
    for i in range(65):
        t = i / 64
        barrel.append((-0.064 + 0.122 * t, 0.031 + 0.002 * sin(pi * t)))
    radial("Buckled lithographed barrel", barrel, body, print_mat)

    def end(ring, a):
        x, r, center_x = ring
        _, y, z = body((center_x, r), a)
        return x, y, z

    radial("Rolled rim and recessed base", [(x, r, -0.064) for x, r in [
        (-0.0638, .0308), (-.065, .032), (-.067, .032), (-.068, .030),
        (-.067, .026), (-.065, .023), (-.063, .019), (-.061, .008), (-.061, .0001),
    ]], end, bare, reverse=True)
    radial("Rolled rim and scored lid", [(x, r, .058) for x, r in [
        (.0578, .0308), (.059, .032), (.061, .032), (.062, .030),
        (.061, .027), (.0595, .026), (.0596, .020), (.0598, .008), (.0598, .0001),
    ]], end, bare)

    def opening(u, v):
        a = tau * u
        return .0601, .002 + .010 * v * cos(a), .039 + .0066 * v * sin(a)

    surface("Dark torn sip opening", 40, 1, lambda u, v: opening(u, .001 + .999 * v), dark,
            wrap=True, reverse=True)

    def tab(u, v):
        a, b = tau * u, tau * v
        return (.062 + .0011 * sin(b), .002 + (.007 + .00135 * cos(b)) * cos(a),
                .028 + (.011 + .00135 * cos(b)) * sin(a))

    surface("Raised ring pull", 48, 12, tab, bare, wrap=True)


def bottle():
    art = Artwork("126A80")
    art.paint(np.abs(np.sin(tau * (3.5 * art.v + art.u))) < 0.27, "208B9B")
    art.rect(0.29, 0.12, 0.41, 0.76, "23476B", 0.14)
    art.text("PURE", 0.338, 0.29, 0.014, 0.058, "D6F1D3", 0.14)
    art.rect(0.34, 0.70, 0.26, 0.031, "A4E3C3", 0.14)
    art.wear(2, 0.018)
    pet = material("Scuffed glacier PET", "86C4CF", 0.29, 0.08)
    sleeve = material("PURE water sleeve", "126A80", 0.49, 0.04, art)
    cap = material("Cobalt HDPE closures", "2752A9", 0.43)

    def deform(row, a):
        x, r = row
        crush = 0.28 * exp(-((x + .043) / .047) ** 2) * exp(-((a - 3.62) / .56) ** 2)
        rib = .0007 * cos(5 * a + 80 * x) * exp(-((x + .066) / .035) ** 2)
        return (x + .002 * sin(46 * x + 2 * a) * exp(-((x + .053) / .044) ** 2),
                (r * (1 - crush) + rib) * sin(a) + .005 * sin(12 * x),
                .034 - (r * (1 - crush) + rib) * .87 * cos(a) + .003 * cos(48 * x))

    def waist(x):
        return .0344 - .0009 * cos((x + .046) * 145)

    rear = [(-.112, .0002), (-.114, .013), (-.117, .020), (-.115, .028), (-.111, .033)]
    rear.extend((x, .034 + .0016 * cos((x + .112) * 540))
                for x in np.linspace(-.108, -.052, 39))
    rear.append((-.049, waist(-.049)))
    radial("Petaloid base and crush ribs", rear, deform, pet)
    radial("Printed sleeve", [(x, waist(x)) for x in np.linspace(-.049, .038, 42)], deform, sleeve)
    shoulder = [(.038, waist(.038)), (.042, .034), (.046, .035), (.053, .034),
                (.06, .032), (.068, .028), (.075, .022), (.082, .015),
                (.088, .012), (.093, .0115), (.096, .013)]
    radial("Drawn shoulder and neck", shoulder, deform, pet)

    def knurl(row, a):
        x, r, tooth = row
        return deform((x, r + tooth * abs(cos(24 * a)) ** 1.7), a)

    radial("Fluted cap and tamper band", [(.091, .013, 0), (.092, .015, .0005),
           (.095, .015, .0005), (.096, .013, 0), (.097, .015, .0007),
           (.111, .015, .0007), (.113, .0145, 0), (.114, .012, 0), (.114, .0001, 0)],
           knurl, cap, sectors=144)


def cardboard():
    art = Artwork("BC8D53")
    art.paint(np.sin(295 * art.v + 4 * np.sin(19 * art.u)) > .85, "C59A60")
    art.rect(.04, .12, .88, .12, "B66033", .12)
    art.rect(.18, .34, .60, .51, "DBC394", .045)
    art.text("BAY 04", .23, .51, .014, .032, "334D50", .08)
    for i in range(17):
        art.rect(.26 + .026 * i, .39, .007 + .003 * (i % 3), .062, "334D50", .045)
    art.wear(19, .054)
    facing = material("Printed kraft liner", "BC8D53", .87, art=art)
    inner = material("Exposed corrugated pulp", "A47240", .94)
    edges = material("Torn kraft fibers", "D9AB6B", .93)

    def panel(u, v):
        jag = .0045 * sin(45 * v + 2 * sin(13 * v)) + .0022 * sin(121 * v)
        x = -.131 + u * (.253 + jag) - .014 * (1 - v) ** 6
        y = -.083 + .170 * v + .008 * sin(tau * u)
        z = .006 + .006 * sin(pi * v) + .015 * max(0, u - .76) / .24
        z += .020 * max(0, .2 - u) / .2 * (1 - v) ** 2 + .0025 * sin(14 * u + v)
        return x, y, z

    thickness(surface("Bent printed carton face", 40, 34, panel, facing), .0028)

    def return_flap(u, v):
        x, y, z = panel(u, 1)
        return x, y - .059 * v, z - .001 - .0029 * sin(pi * v) - .0027 * v

    thickness(surface("Folded rear flap", 40, 8, return_flap, inner, reverse=True), .0016)

    def corrugations(u, v):
        x, y, z = panel(1, u)
        return (x + .001 * (1 + sin(27 * u)) * sin(pi * v), y,
                z - .004 + .0015 * cos(tau * (38 * u + .5 * v)))

    thickness(surface("Open edge flutes", 192, 3, corrugations, edges), .00065)


def wrapper():
    art = Artwork("57338D")
    art.paint((art.u + .27 * art.v < .28) | (art.u + .27 * art.v > .96), "2F255D")
    art.paint(np.abs((art.u + .27 * art.v) - .58) < .29, "693B97")
    art.rect(.19, .24, .62, .52, "F0A63D", -.22)
    art.rect(.22, .28, .54, .44, "F7CE65", -.22)
    art.text("CRISP", .229, .36, .016, .040, "43265F", -.20)
    art.paint((art.u < .075) | (art.u > .928), "AA83BD")
    art.wear(33, .025)
    printed = material("Purple snack film", "57338D", .31, .20, art)
    inside = material("Exposed laminate foil", "D1C8D2", .30, .68)

    def sheet(u, v):
        zigzag = (abs((v * 13) % 1 - .5) - .25) * .005
        x = -.088 + .176 * u + zigzag * (2 * u - 1) ** 14
        y = (v - .5) * (.095 + .009 * sin(pi * u)) + .009 * sin(4 * u)
        z = .004 + .020 * sin(pi * u) ** 1.8 * sin(pi * v) ** 1.25
        z += .003 * sin(24 * u + 7 * v) * sin(pi * v) + .004 * sin(19 * v + 12 * u) ** 4
        z += .014 * (1 - u) ** 7 * v ** 5
        z += .0014 * cos(26 * pi * v) * (abs(2 * u - 1) ** 12)
        return x, y, z

    thickness(surface("Creased printed face and serrated seals", 78, 65, sheet, printed), .00045)

    def underside(u, v):
        x, y, z = sheet(u, v)
        return x, y, z - .0007 - .012 * sin(pi * u) ** 2 * sin(pi * v) ** 2

    thickness(surface("Collapsed underside", 65, 65, underside, printed, reverse=True), .0004)

    def peel(u, v):
        x, y, z = sheet(.76 + .21 * u, .78 + (.22 - .13 * u) * v)
        return x, y - .015 * v * v, z + .0008 + .019 * v ** 1.6 * (1 - .5 * u)

    thickness(surface("Curled torn foil corner", 20, 16, peel, inside), .00036)


def scrap():
    art = Artwork("889A9E")
    edges = 2.2 * abs(2 * art.u - 1) ** 4 + 1.1 * art.v ** 5
    patches = 1.55 * np.exp(-((art.u - .28) / .13) ** 2 - ((art.v - .62) / .17) ** 2)
    rust = (edges + patches + .52 * np.sin(24 * art.u + 19 * art.v + np.sin(41 * art.v))
            + .36 * np.sin(143 * art.u + 118 * art.v + np.cos(33 * art.u)))
    art.paint(rust > 2.20, "855234")
    art.paint(rust > 2.90, "AC693F")
    art.paint((rust > 1.64) & (rust < 2.2), "AD8D71")
    art.paint((np.cos(219 * art.u + 17 * art.v) > .986) & (rust < 1.8), "AFC0C0")
    art.wear(43, .045)
    steel = material("Oxidized galvanized steel", "889A9E", .56, .58, art)
    flange = material("Bent rust-darkened return", "A76B49", .64, .43)

    def apply(obj, mod):
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=mod.name)

    def plate(u, v):
        trim = .028 * (1 - v) ** 6 + .017 * v ** 8
        x = -.101 + u * (.204 - trim) + .004 * v
        y = -.046 + .093 * v + .009 * sin(4 * u)
        z = .006 + .009 * sin(pi * u) + .008 * v * v + .017 * u ** 5
        return x, y, z

    obj = surface("Bent perforated steel strap", 34, 19, plate, steel)
    thickness(obj, .0041)
    apply(obj, obj.modifiers[-1])
    for x, y, radius in [(-.062, -.004, .012), (-.010, .005, .016), (.048, .015, .012)]:
        bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=radius, depth=.15, location=(x, y, .014))
        cutter = bpy.context.object
        mod = obj.modifiers.new("Punched mounting hole", "BOOLEAN")
        mod.operation, mod.object = "DIFFERENCE", cutter
        apply(obj, mod)
        bpy.data.objects.remove(cutter, do_unlink=True)
    bevel = obj.modifiers.new("Rolled cut edges", "BEVEL")
    bevel.width, bevel.segments, bevel.angle_limit = .0012, 3, .5

    def folded_return(u, v):
        x, y, z = plate(u * .90, 1)
        turn = min(v * 4, 1) * pi / 2
        return (x + .004 * v, y + .007 * sin(turn) - .013 * max(v - .25, 0),
                z + .007 * (1 - cos(turn)) + (.043 + .010 * sin(pi * u)) * max(v - .25, 0))

    thickness(surface("Creased upright flange", 32, 12, folded_return, flange), .004)


def bag():
    art = Artwork("4F6669")
    band = np.cos(tau * (4 * art.u + .10 * np.sin(6 * art.v)))
    art.paint(band > .91, "5F7778")
    art.paint(band < -.94, "43575E")
    art.paint((art.v < .24) & (np.sin(17 * art.u - 20 * art.v) > .67), "606C68")
    art.wear(66, .022)
    film = material("Recycled slate polyethylene", "4F6669", .39, .10, art)
    tie = material("Stretched slate tie film", "678180", .37, .09)

    profile = [(0, .012), (.011, .081), (.019, .131), (.04, .165),
               (.077, .180), (.117, .175), (.152, .163), (.179, .149),
               (.202, .133), (.226, .115), (.244, .092), (.258, .070),
               (.269, .045), (.275, .026), (.289, .016), (.297, .010)]

    def sample(u, v):
        a = tau * u
        z = v * profile[-1][0]
        r = np.interp(z, [point[0] for point in profile], [point[1] for point in profile])
        sectors = sin(11 * a + 6 * z + .35 * cos(5 * a))
        pinch = (.006 + .009 * exp(-((z - .235) / .048) ** 2)) * sectors ** 7
        lump = .016 * exp(-((a - .78) / .43) ** 2 - ((z - .127) / .067) ** 2)
        recess = .013 * exp(-((a - 4.48) / .50) ** 2 - ((z - .167) / .062) ** 2)
        lobes = .013 * sin(3 * a + 9 * z) + .006 * cos(5 * a - 25 * z) + lump - recess
        r = max(.002, r + sin(pi * v) ** .7 * (pinch + lobes))
        center_x = -.018 + .044 * v * v
        depth = -.009 + .021 * v + .008 * sin(7 * z)
        return (center_x + r * cos(a), depth + r * .79 * sin(a),
                z + .006 * sin(2 * a + 12 * z) * sin(pi * v))

    surface("Settled sack with radial tension folds", 120, 85, sample, film, wrap=True)

    def knot(u, v):
        a, b = tau * u, pi * v
        radius = sin(b) * (.018 + .003 * cos(3 * a + b))
        return (.027 + .019 * cos(b), .017 + radius * cos(a), .288 + .011 * cos(b) + radius * .72 * sin(a))

    surface("Pinched tie knot", 48, 24, knot, tie, wrap=True, reverse=True)

    def loose_end(direction):
        def tail(u, v):
            return (.027 + direction * (.012 + (.049 if direction < 0 else .038) * u),
                    .017 + (v - .5) * (.014 + .026 * u) + .012 * u * direction,
                    .291 + (.039 if direction < 0 else .022) * sin(u * 2.05)
                    + (.006 + .007 * u) * cos(tau * (2 * v + .20 * u)) * u)
        thickness(surface("Folded tie tail", 30, 26, tail, tie, reverse=direction < 0), .00055)

    loose_end(-1)
    loose_end(1)


BUILDERS = {
    "litter_crushed_can": can, "litter_plastic_bottle": bottle,
    "litter_cardboard": cardboard, "litter_food_wrapper": wrapper,
    "litter_scrap_metal": scrap, "litter_refuse_bag": bag,
}


def build(root, name, builder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    builder()
    depsgraph = bpy.context.evaluated_depsgraph_get()
    pieces = list(scene.objects)
    vertices = [obj.matrix_world @ vert.co for piece in pieces
                for obj in [piece.evaluated_get(depsgraph)] for vert in obj.data.vertices]
    bottom = min(v.z for v in vertices)
    for piece in pieces:
        piece.location.z -= bottom
    # Frame the editable geometry in material display when opening each master.
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                space = area.spaces.active
                space.shading.color_type = "MATERIAL"
                space.region_3d.view_location = Vector((0, 0, (max(v.z for v in vertices) - bottom) / 2))
                space.region_3d.view_distance = max(max(v.x for v in vertices) - min(v.x for v in vertices),
                                                    max(v.z for v in vertices) - bottom) * 1.75
    source = root / "assets/source/litter" / (name + ".blend")
    export = root / "assets/models/litter" / (name + ".glb")
    source.parent.mkdir(parents=True, exist_ok=True)
    export.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(source))

    # Bake modifiers only in memory and batch by material in one GLB mesh.
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = pieces[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    model = bpy.context.object
    model.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    model.data.calc_loop_triangles()
    bpy.ops.export_scene.gltf(filepath=str(export), export_format="GLB", use_selection=True,
                              export_yup=True, export_lights=False, export_cameras=False)
    dims = [max(v[i] for v in vertices) - min(v[i] for v in vertices) for i in range(3)]
    print("LITTER_EXPORT", json.dumps({"id": name, "meters_wdh": dims,
          "triangles": len(model.data.loop_triangles), "materials": len(model.data.materials),
          "minimum_xyz": [min(v.x for v in vertices), min(v.y for v in vertices), 0.0]}))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--project-root", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--asset", choices=BUILDERS)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    for asset_name, builder in BUILDERS.items():
        if not args.asset or args.asset == asset_name:
            build(args.project_root, asset_name, builder)
