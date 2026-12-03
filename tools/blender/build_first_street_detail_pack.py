"""Build editable First Street storefront masters and authored runtime LODs in Blender 5.2."""

import argparse
import json
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector


def linear_swatch(swatch):
    srgb = [int(swatch[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return tuple(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in srgb)


def finish_image(name, swatch, seed, wear, metal):
    """Bake original grain, bottom splash, edge wear and vertical runoff into one UV texture."""
    side = 512
    yy, xx = np.mgrid[0:1:512j, 0:1:512j]
    rng = np.random.default_rng(seed)
    fine = rng.normal(0, .021 if metal else .034, (side, side))
    mottle = np.zeros_like(xx)
    for rate, amplitude in ((2, .065), (4, .039), (11, .021), (27, .009)):
        a, b, c = rng.uniform(0, 2 * math.pi, 3)
        mottle += amplitude * np.sin(xx * rate * math.tau + a) * np.cos(yy * (rate + .75) * math.tau + b + .42*np.sin(xx * 9 + c))
    runoff = np.zeros_like(xx)
    for _ in range(24):
        x = rng.uniform(.016, .984)
        thickness = rng.uniform(.001, .013)
        length = rng.uniform(.05, .78)
        runoff += rng.uniform(.015, .13) * np.exp(-((xx-x)/thickness)**2) * np.exp(-(1-yy)/length)
    pooling = np.exp(-yy/.10) * (.16 + .06*np.sin(xx*54) + fine)
    edge = np.exp(-np.minimum(xx, 1-xx)/.016) * (.08 + fine)
    chips = np.maximum(0, fine - .015) * (.15 + np.exp(-yy/.14) + np.exp(-(1-yy)/.033))
    gain = 1 + fine + mottle + wear*(edge - pooling - runoff - chips)
    color = np.array([int(swatch[i:i+2], 16)/255 for i in (0, 2, 4)])
    dust = np.array([.27, .206, .15])
    blend = np.clip((pooling + runoff) * wear * .56, 0, .38)[..., None]
    pixels = np.empty((side, side, 4), dtype=np.float32)
    pixels[:, :, :3] = np.clip(color * gain[..., None] * (1-blend) + dust * blend, 0, 1)
    pixels[:, :, 3] = 1.
    image = bpy.data.images.new(name, width=side, height=side, alpha=False)
    image.pixels.foreach_set(pixels.ravel())
    image.pack()
    return image


MATERIALS = {
    "Limewashed concrete": ("B1A38B", .0, .94, 0, 1.1),
    "Cold cast concrete": ("8D9184", .0, .93, 0, 1.15),
    "Painted jade": ("397973", .26, .52, 0, .91),
    "Petroleum enamel": ("273F45", .27, .55, 0, .84),
    "Graphite metal": ("3D4546", .50, .51, 0, .8),
    "Iron oxide": ("A7593D", .25, .64, 0, .85),
    "Warm zinc": ("7D8580", .58, .49, 0, .65),
    "Olive brass": ("B29962", .58, .42, 0, .53),
    "Safety ochre": ("D7893D", .12, .48, 0, .72),
    "Ivory lettering": ("F0E3BF", .03, .53, 0, 0),
    "Recess": ("202C2E", .12, .88, 0, 0),
    "Daylight glass": ("526A68", .16, .31, .06, .46),
    "Shop glass amber": ("755233", .18, .29, .48, .35),
    "Light tube amber": ("FFD18A", .0, .33, 2.15, 0),
    "Primer patch": ("88765F", .08, .81, 0, .6),
}


class Facade:
    def __init__(self, low):
        self.low = low
        self.parts = []
        self.materials = {}
        self.section("Building shell")

    def section(self, name):
        self.collection = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(self.collection)

    def material(self, name):
        if name in self.materials:
            return self.materials[name]
        swatch, metallic, roughness, emission, wear = MATERIALS[name]
        material = bpy.data.materials.new(name)
        color = (*linear_swatch(swatch), 1.0)
        material.diffuse_color = color
        shader = material.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = color
        shader.inputs["Metallic"].default_value = metallic
        shader.inputs["Roughness"].default_value = roughness
        shader.inputs["Emission Color"].default_value = color
        shader.inputs["Emission Strength"].default_value = emission
        if wear:
            tex = material.node_tree.nodes.new("ShaderNodeTexImage")
            tex.location = (-385, 140)
            tex.image = finish_image(name + " original finish", swatch, sum(map(ord, name)), wear, metallic > .1)
            material.node_tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
        self.materials[name] = material
        return material

    def make(self, name, vertices, faces, center, material, bevel):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(vertices, [], faces)
        mesh.update()
        uv = mesh.uv_layers.new(name="Finish")
        for face in mesh.polygons:
            axis = max(range(3), key=lambda i: abs(face.normal[i]))
            u_axis, v_axis = ((1, 2), (0, 2), (0, 1))[axis]
            for index in face.loop_indices:
                point = mesh.vertices[mesh.loops[index].vertex_index].co
                uv.uv[index].vector = (point[u_axis]*.36 + .5, point[v_axis]*.40 + .5)
        obj = bpy.data.objects.new(name, mesh)
        obj.location = center
        self.collection.objects.link(obj)
        obj.data.materials.append(self.material(material))
        if bevel and not self.low:
            rim = obj.modifiers.new("Rolled and eased edges", "BEVEL")
            rim.width = bevel
            rim.segments = 3
            rim.harden_normals = True
        self.parts.append(obj)
        return obj

    def box(self, name, x, y, z, w, d, h, material, bevel=.012):
        vertices = [(a*w/2, b*d/2, c*h/2) for a,b,c in
                    ((-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1))]
        faces = [(0,3,2,1),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)]
        obj = self.make(name, vertices, faces, (x,y,z), material, bevel)
        mesh = obj.data
        for face in mesh.polygons:
            axis = max(range(3), key=lambda i: abs(face.normal[i]))
            u_axis, v_axis = ((1, 2), (0, 2), (0, 1))[axis]
            dimensions = (w,d,h)
            for index in face.loop_indices:
                point = mesh.vertices[mesh.loops[index].vertex_index].co
                uv = mesh.uv_layers.active.uv[index]
                uv.vector = (.5 + .98*point[u_axis]/dimensions[u_axis], .5 + .98*point[v_axis]/dimensions[v_axis])
        return obj

    def plate(self, name, profile, y0, y1, material, bevel=.012):
        n = len(profile)
        vertices = [(x, y, z) for y in (y0,y1) for x,z in profile]
        faces = [tuple(range(n)), tuple(reversed(range(n,n*2)))]
        faces.extend(((i+1)%n, i, i+n, (i+1)%n+n) for i in range(n))
        return self.make(name, vertices, faces, (0,0,0), material, bevel)

    def pipe(self, name, start, finish, radius, material, sides=24, bevel=.004):
        a, b = Vector(start), Vector(finish)
        span = b - a
        axis = span.normalized()
        u = axis.cross(Vector((0,1,0))) if abs(axis.y) < .95 else axis.cross(Vector((1,0,0)))
        u.normalize()
        v = axis.cross(u)
        sides = min(10, sides) if self.low else sides
        verts = [tuple(sign*span*.5 + radius*(math.cos(i*math.tau/sides)*u + math.sin(i*math.tau/sides)*v))
                 for sign in (-1,1) for i in range(sides)]
        faces = [tuple(reversed(range(sides))), tuple(range(sides, 2*sides))]
        faces.extend((i, (i+1)%sides, (i+1)%sides+sides, i+sides) for i in range(sides))
        obj = self.make(name, verts, faces, (a+b)*.5, material, bevel)
        for face in list(obj.data.polygons)[2:]:
            face.use_smooth = sides > 8
        return obj

    def text(self, name, value, x, y, z, size, material="Ivory lettering", spacing=1.02):
        data = bpy.data.curves.new(name, "FONT")
        data.body = value
        data.align_x = "CENTER"
        data.size = size
        data.space_character = spacing
        data.resolution_u = 3 if self.low else 9
        data.extrude = 0.0 if self.low else .003
        obj = bpy.data.objects.new(name, data)
        obj.location = (x,y,z)
        obj.rotation_euler.x = math.pi/2
        self.collection.objects.link(obj)
        obj.data.materials.append(self.material(material))
        self.parts.append(obj)
        return obj

    def bolt(self, x, y, z, material="Warm zinc"):
        self.pipe("Hex fastener", (x,y+.007,z), (x,y-.014,z), .028, material, sides=6, bevel=.003)

    def cavity(self, x, z, w, h, y, frame, glass):
        self.box("Deep aperture", x,y+.088,z,w,.24,h,"Recess",.025)
        self.box("Recessed glazing", x,y-.047,z,w-.10,.041,h-.10,glass,.009)
        for side in (-1,1):
            self.box("Glazing jamb", x+side*(w/2-.025),y-.105,z,.069,.100,h,frame)
            self.box("Glazing transom", x,y-.107,z+side*(h/2-.026),w,.105,.072,frame)
        self.box("Water-shedding sill", x,y-.140,z-h/2+.016,w+.14,.20,.066,"Olive brass")


def second_shift(f):
    b, t = f.box, f.text
    b("Continuous rear wall",0,.245,2.51,7.60,.40,5.02,"Limewashed concrete",.044)
    b("Cast ashlar plinth",0,-.035,.155,7.60,.21,.31,"Cold cast concrete",.029)
    b("Upper render",0,.025,3.96,7.55,.24,2.12,"Limewashed concrete",.038)
    b("Dentil cornice",0,-.115,4.87,7.60,.40,.18,"Petroleum enamel",.028)
    b("Cast coping",0,-.015,5.01,7.60,.50,.08,"Limewashed concrete",.020)
    for x,w in [(-3.62,.36),(-1.38,.22),(1.68,.21),(3.60,.39)]:
        b("Cast pilaster",x,-.095,1.80,w,.33,3.07,"Painted jade",.030)
        b("Pilaster shoe",x,-.15,.37,w+.085,.38,.22,"Cold cast concrete",.021)
        b("Capital collar",x,-.136,3.20,w+.085,.41,.14,"Olive brass",.009)
    for x,w in [(-2.54,1.90),(.15,2.79),(2.62,1.66)]:
        b("Storefront lower panel",x,-.062,.51,w,.19,.43,"Painted jade",.022)
    f.section("Shopfront and rolled canopy")
    f.cavity(-2.54,1.74,1.82,2.01,-.13,"Petroleum enamel","Shop glass amber")
    f.cavity(.15,1.74,2.75,2.01,-.13,"Petroleum enamel","Shop glass amber")
    for x in (-2.55,-.76,.15,1.06):
        b("Slender mullion",x,-.258,1.75,.048,.055,1.96,"Olive brass",.006)
    for x,w in [(-2.54,1.77),(.15,2.70)]:
        b("Upper light divider",x,-.253,2.25,w,.048,.043,"Olive brass",.005)
    b("Deep door recess",2.66,-.029,1.47,1.66,.25,2.55,"Recess",.020)
    b("Rust red timber door",2.66,-.184,1.33,1.42,.19,2.29,"Iron oxide",.029)
    f.cavity(2.66,1.77,1.13,.92,-.251,"Iron oxide","Shop glass amber")
    b("Solid lower door inset",2.66,-.288,.63,1.12,.060,.52,"Iron oxide",.021)
    b("Threshold",2.66,-.205,.083,1.68,.64,.085,"Cold cast concrete",.018)
    f.pipe("Pull handle",(3.11,-.326,.91),(3.11,-.326,1.26),.024,"Olive brass")
    for z in (.91,1.26):
        f.pipe("Handle return",(3.11,-.265,z),(3.11,-.326,z),.024,"Olive brass")
    b("Door lintel",2.66,-.096,2.80,1.68,.26,.15,"Painted jade",.012)
    b("Canopy body",-.37,-.306,3.06,6.42,.62,.15,"Petroleum enamel",.031)
    b("Beaded canopy lip",-.37,-.614,3.044,6.42,.15,.10,"Olive brass",.025)
    b("Continuous task-light housing",-.37,-.477,2.976,5.94,.085,.052,"Graphite metal",.010)
    b("Continuous amber task light",-.37,-.481,2.944,5.75,.046,.018,"Light tube amber",.006)
    for x in (-2.91,-1.33,.30,1.87,2.79):
        f.plate("Cast triangular canopy bracket",[(x-.041,2.77),(x+.041,2.77),(x+.041,2.99),(x-.041,2.99)],
                -.497,-.065,"Graphite metal")
    f.section("Second Shift sign shop")
    b("Sign recess",-.26,-.116,3.76,5.51,.25,1.08,"Petroleum enamel",.037)
    b("Raised backing enamel",-.26,-.251,3.76,5.31,.050,.91,"Painted jade",.019)
    b("Fine brass sign border",-.26,-.279,3.35,5.10,.021,.019,"Olive brass",.005)
    b("Fine brass sign border",-.26,-.279,4.17,5.10,.021,.019,"Olive brass",.005)
    t("Second Shift fascia", "SECOND SHIFT",-.25,-.282,3.697,.525,spacing=1.07)
    t("Trade legend","REPAIR  /  EXCHANGE",-.25,-.282,3.46,.154,"Ivory lettering",1.12)
    b("Unit plaque",3.06,-.128,3.78,.52,.12,.60,"Petroleum enamel",.038)
    t("Unit 04","04",3.06,-.193,3.699,.249)
    b("Lintel marquise",0,-.18,4.39,7.22,.13,.091,"Painted jade",.013)
    b("Original enamel medallion",0,-.153,4.66,.53,.15,.31,"Painted jade",.043)
    f.plate("Repair mark",[(-.139,4.59),(-.072,4.59),(.13,4.74),(.065,4.74)],-.237,-.225,"Ivory lettering",.002)
    f.plate("Exchange mark",[(-.13,4.74),(-.065,4.74),(.12,4.59),(.055,4.59)],-.238,-.229,"Olive brass",.003)
    f.section("Water goods and weathered details")
    f.pipe("Rainwater downpipe",(-3.58,-.255,.244),(-3.58,-.255,4.75),.073,"Warm zinc",32,.006)
    for z in (.30,1.49,2.71,3.98,4.67):
        f.pipe("Downpipe collar",(-3.58,-.255,z-.024),(-3.58,-.255,z+.024),.091,"Graphite metal")
        b("Collar anchor",-3.58,-.198,z,.19,.19,.063,"Graphite metal",.012)
    if not f.low:
        for x in (-2.77,2.36):
            for z in (3.40,4.13):
                f.bolt(x,-.278,z,"Olive brass")
    for i in range(8):
        x = -3.25 + i*.88
        b("Plinth masonry joint",x,-.142,.155,.018,.018,.239,"Recess",.002)
    if not f.low:
        for x in (-2.95,-2.12,-.81,.09,.99):
            b("Glass wire lower grille",x-.025,-.243,1.12,.033,.026,.56,"Warm zinc",.003)
        for x in (-3.425,1.49):
            for z in (1.01,2.41):
                f.bolt(x,-.287,z,"Olive brass")
        t("Door hours enamel","OPEN",2.66,-.342,1.642,.123)
        b("Painted threshold skid",2.66,-.453,.128,1.24,.055,.014,"Graphite metal",.004)


def intake_annex(f):
    b, t = f.box, f.text
    b("Continuous rear wall",0,.235,2.57,8.24,.42,5.14,"Cold cast concrete",.045)
    b("Precast foundation",0,-.043,.184,8.24,.30,.368,"Cold cast concrete",.023)
    b("Header transfer beam",0,-.027,3.70,8.20,.40,.61,"Cold cast concrete",.036)
    b("Left load column",-3.94,-.065,1.97,.36,.53,3.56,"Cold cast concrete",.032)
    b("Right load column",3.91,-.072,1.97,.41,.54,3.56,"Cold cast concrete",.033)
    f.plate("Stepped parapet",[(-4.12,4.65),(4.12,4.65),(4.12,5.15),(2.90,5.15),(2.56,5.44),(-4.12,5.44)],
            -.22,.445,"Petroleum enamel",.031)
    f.plate("Parapet cap metal",[(-4.12,5.37),(2.56,5.37),(2.90,5.08),(4.12,5.08),(4.12,5.15),(2.90,5.15),(2.56,5.44),(-4.12,5.44)],
            -.252,.442,"Graphite metal",.012)
    for x,w in [(-3.50,.56),(-2.66,1.08),(-1.38,1.34),(.05,1.42),(1.41,1.22),(2.54,.96),(3.52,.93)]:
        b("Folded cladding cassette",x,-.046,4.42,w,.22,.84,"Petroleum enamel",.019)
    f.section("Freight shutter and personnel entry")
    b("Deep shutter opening",-1.33,-.070,1.78,4.78,.30,3.14,"Recess",.022)
    b("Cold pressed shutter",-1.33,-.200,1.78,4.45,.11,2.99,"Graphite metal",.023)
    count = 26
    for i in range(count):
        z = .398 + (i+.5)*2.825/count
        b("Rolled shutter rib",-1.33,-.273,z,4.46,.062,2.825/count*.51,"Warm zinc",.011)
    for x in (-3.69,1.04):
        b("Shutter guide rail",x,-.278,1.77,.173,.27,3.24,"Petroleum enamel",.015)
        b("Guide channel bright edge",x,-.420,1.77,.039,.036,3.08,"Warm zinc",.006)
        for z in (.45,1.22,2.10,2.96):
            if not f.low:
                f.bolt(x,-.419,z)
    b("Shutter drum shroud",-1.33,-.216,3.31,5.02,.47,.39,"Graphite metal",.046)
    b("Shutter header hazard band",-1.33,-.452,3.29,4.74,.031,.121,"Safety ochre",.008)
    for i in range(14):
        x = -3.53+i*.326
        f.plate("Black safety chevron",[(x,3.242),(x+.145,3.242),(x+.228,3.34),(x+.083,3.34)],
                -.470,-.466,"Graphite metal",0)
    b("Shutter bottom bar",-1.33,-.320,.34,4.44,.14,.19,"Graphite metal",.018)
    b("Central shutter rail",-1.33,-.306,1.42,4.42,.081,.163,"Petroleum enamel",.017)
    b("Personnel door recess",2.68,-.05,1.43,1.77,.29,2.72,"Recess",.019)
    b("Safety enamel steel door",2.68,-.157,1.32,1.49,.17,2.35,"Safety ochre",.029)
    b("Door kickplate",2.68,-.247,.37,1.39,.038,.38,"Graphite metal",.017)
    f.cavity(2.68,1.86,1.09,.54,-.227,"Graphite metal","Shop glass amber")
    b("Lever lock plate",3.13,-.251,1.093,.12,.083,.25,"Graphite metal",.017)
    f.pipe("Personnel lever",(2.90,-.305,1.111),(3.15,-.305,1.111),.025,"Warm zinc")
    b("Personnel threshold",2.68,-.197,.047,1.60,.61,.094,"Cold cast concrete",.012)
    for x in (1.56,3.68):
        b("Cast impact-plate support",x,-.066,.76,.32,.20,1.25,"Cold cast concrete",.021)
        b("Replaceable impact plate",x,-.218,.82,.22,.14,1.07,"Iron oxide",.024)
        if not f.low:
            for z in (.48,1.14):
                f.bolt(x,-.288,z)
    f.section("Intake signs and lighting")
    b("Corporate fascia carrier",-.69,-.213,4.40,5.79,.25,1.07,"Graphite metal",.037)
    b("Deep sign field",-.69,-.343,4.40,5.64,.035,.90,"Petroleum enamel",.022)
    b("Hazard orange registration bar",-3.20,-.368,4.41,.128,.019,.64,"Safety ochre",.006)
    t("Corporate intake title","NOTRASH INTAKE",-.645,-.367,4.386,.443,spacing=1.045)
    t("Intake ordinance subtitle","VALUE RECOVERY DIVISION",-.642,-.367,4.105,.145,"Ivory lettering",1.07)
    b("Load number plate",-1.33,-.356,1.66,.81,.053,.39,"Safety ochre",.019)
    t("Freight bay number","BAY 02",-1.33,-.387,1.601,.161,"Graphite metal",1.08)
    b("Staff plaque",2.68,-.258,1.435,.81,.032,.216,"Petroleum enamel",.011)
    t("Staff door label","STAFF",2.68,-.279,1.396,.139)
    b("Personnel awning",2.68,-.282,2.758,1.92,.48,.11,"Petroleum enamel",.023)
    b("Awning amber practical",2.68,-.372,2.686,1.48,.079,.044,"Light tube amber",.010)
    for x in (-2.96,.42):
        b("Bay downlight casing",x,-.317,3.871,.45,.32,.112,"Graphite metal",.019)
        b("Bay downlight diffuser",x,-.386,3.806,.35,.13,.038,"Light tube amber",.006)
    f.section("Extraction grille and exposed conduit")
    b("Extractor recess",2.84,-.170,4.44,1.12,.26,.66,"Recess",.026)
    for i in range(7):
        z=4.18+i*.083
        louver=b("Slanted extractor louver",2.84,-.301,z,1.045,.115,.053,"Warm zinc",.010)
        louver.rotation_euler.x=math.radians(-26)
    f.pipe("Utility riser",(3.82,-.270,.29),(3.82,-.270,4.88),.046,"Warm zinc",28)
    f.pipe("Capped conduit return",(3.82,-.270,4.88),(3.48,-.270,4.88),.046,"Warm zinc",28)
    for z in (.64,2.35,3.72,4.74):
        b("Conduit anchor",3.82,-.219,z,.128,.15,.091,"Graphite metal",.012)
    if not f.low:
        for x, front in ((-4.03,-.330),(3.95,-.342)):
            for z in (.96,2.63,3.52):
                f.bolt(x,front,z)
        for x in (-3.47,3.44):
            b("Weathered header repair paint",x,-.230,3.685,.23,.014,.12,"Primer patch",.006)


def clear_scene():
    for obj in list(bpy.context.scene.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for collection in list(bpy.context.scene.collection.children):
        bpy.data.collections.remove(collection)
    bpy.data.orphans_purge(do_recursive=True)


def export_mesh(facade, asset, path):
    deps = bpy.context.evaluated_depsgraph_get()
    bpy.ops.object.select_all(action="DESELECT")
    temporary = []
    for original in facade.parts:
        evaluated = original.evaluated_get(deps)
        data = bpy.data.meshes.new_from_object(evaluated, preserve_all_data_layers=True, depsgraph=deps)
        if not data.polygons:
            bpy.data.meshes.remove(data)
            continue
        copy = bpy.data.objects.new(original.name + " export", data)
        bpy.context.scene.collection.objects.link(copy)
        copy.matrix_world = original.matrix_world
        copy.select_set(True)
        temporary.append(copy)
    batch = temporary[0]
    bpy.context.view_layer.objects.active = batch
    bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    batch.name = asset
    batch.data.name = asset
    batch.data.calc_loop_triangles()
    triangles = len(batch.data.loop_triangles)
    coordinates = np.empty(len(batch.data.vertices)*3, dtype=np.float32)
    batch.data.vertices.foreach_get("co",coordinates)
    points=coordinates.reshape(-1,3)
    materials=sorted({slot.material.name for slot in batch.material_slots if slot.material})
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", use_selection=True,
                              export_apply=True, export_animations=False, export_materials="EXPORT")
    print("DETAIL_PACK_EXPORT", json.dumps({
        "asset": asset, "triangles": triangles, "materials": materials,
        "bounds_min_xyz": points.min(0).round(4).tolist(), "bounds_max_xyz": points.max(0).round(4).tolist(),
    }))
    bpy.data.objects.remove(batch, do_unlink=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--project-root", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    root = args.project_root.resolve()
    if bpy.app.version[:2] != (5,2) or not (root / "project.godot").is_file():
        raise RuntimeError("Use Blender 5.2 LTS and an existing NoWaste Godot project root")
    source, output = root / "assets/source", root / "assets/models"
    source.mkdir(parents=True, exist_ok=True)
    output.mkdir(parents=True, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    for asset, build in (("second_shift_storefront", second_shift),("notrash_intake_annex", intake_annex)):
        for low in (False, True):
            clear_scene()
            scene = bpy.context.scene
            scene.unit_settings.system = "METRIC"
            facade = Facade(low)
            build(facade)
            bpy.context.view_layer.update()
            if not low:
                for screen in bpy.data.screens:
                    for area in screen.areas:
                        if area.type != "VIEW_3D":
                            continue
                        view = area.spaces.active
                        view.shading.color_type = "MATERIAL"
                        view.region_3d.view_location = (0, 0, 2.7)
                        view.region_3d.view_distance = 11.5
                        view.region_3d.view_rotation = Vector((5,-12,2.2)).to_track_quat("Z","Y")
                bpy.ops.wm.save_as_mainfile(filepath=str(source / (asset + ".blend")))
            name = asset + ("_lod1" if low else "")
            export_mesh(facade, name, output / (name + ".glb"))


if __name__ == "__main__":
    main()
