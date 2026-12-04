"""Build Issue #89 editable masters and both Godot-ready detail levels.

Coordinates in the authoring calls are Godot metres, +Z toward the approach.
Blender stores them as X, -Z, Y. Lettering uses Blender's built-in Bfont.
"""

from pathlib import Path
import math

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[2]
PALETTE = {
    "concrete": ("8e9998", .87, 0), "brick": ("785b4e", .91, 0),
    "fireclay": ("99715a", .85, 0), "teal": ("287785", .55, .36),
    "teal pale": ("528d87", .65, .24), "deep blue": ("17343d", .53, .45),
    "graphite": ("263039", .47, .5), "rubber": ("202528", .96, 0),
    "oxide": ("ab6245", .75, .2), "hazard": ("e87939", .54, .18),
    "brass": ("e9af59", .45, .48), "ivory": ("ecdbbd", .68, .05),
    "timber": ("935e3d", .84, 0), "fabric": ("647963", .96, 0),
    "painted floor": ("535c56", .86, 0), "panel seam": ("232e2d", .87, 0),
    "warm glass": ("af8051", .31, .32, "e9a65e", .34),
    "amber lamp": ("ffce86", .38, .05, "ffbb68", 1.75),
    "asphalt": ("38454b", .83, 0), "porcelain": ("c8c6af", .38, .24),
    "titanium": ("79949c", .31, .60), "dark glass": ("294653", .26, .55),
    "blue glass": ("456474", .29, .50), "cold glass": ("6b9ca5", .31, .40, "79adbb", .46),
    "crown light": ("c3f2ed", .29, .18, "91f0e6", 1.55),
    "beacon": ("ef8b4b", .37, .06, "ff7940", 1.3),
}


def linear_color(code):
    srgb = [int(code[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in srgb) + (1,)


def material(name, color, roughness, metal, emission=None, strength=0):
    mat = bpy.data.materials.new(name.title())
    mat.diffuse_color = linear_color(color)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = mat.diffuse_color
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metal
    if emission:
        shader.inputs["Emission Color"].default_value = linear_color(emission)
        shader.inputs["Emission Strength"].default_value = strength
    return mat


def z_up(point):
    x, y, z = point
    return Vector((x, -z, y))


class Building:
    def __init__(self, collection, detailed, materials):
        self.collection = collection
        self.detailed = detailed
        self.materials = materials

    def finish(self, obj, name, mat, bevel=0):
        obj.name = name
        for collection in list(obj.users_collection):
            collection.objects.unlink(obj)
        self.collection.objects.link(obj)
        obj.data.materials.append(self.materials[mat])
        if self.detailed and bevel:
            modifier = obj.modifiers.new("Edge radii", "BEVEL")
            modifier.width = bevel
            modifier.segments = 3
            modifier.harden_normals = True
            obj.modifiers.new("Weighted face normals", "WEIGHTED_NORMAL")
        return obj

    def box(self, name, pos, size, mat, bevel=.025):
        x, y, z = (dimension * .5 for dimension in size)
        corners = [(-x,-y,-z), (x,-y,-z), (x,y,-z), (-x,y,-z),
                   (-x,-y,z), (x,-y,z), (x,y,z), (-x,y,z)]
        faces = [(3,2,1,0), (4,5,6,7), (0,1,5,4), (1,2,6,5), (2,3,7,6), (3,0,4,7)]
        return self.mesh(name, corners, faces, mat, pos, bevel)

    def mesh(self, name, vertices, faces, mat, pos=(0, 0, 0), bevel=0):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([z_up(v) for v in vertices], [], faces)
        mesh.update()
        obj = bpy.data.objects.new(name, mesh)
        obj.location = z_up(pos)
        return self.finish(obj, name, mat, bevel)

    def tube(self, name, start, end, radius, mat, vertices=16):
        first, last = z_up(start), z_up(end)
        delta = last - first
        bpy.ops.mesh.primitive_cylinder_add(vertices=vertices if self.detailed else 8,
                                           radius=radius, depth=delta.length, location=(first + last) * .5)
        obj = bpy.context.object
        obj.rotation_mode = 'QUATERNION'
        obj.rotation_quaternion = delta.to_track_quat('Z', 'Y')
        return self.finish(obj, name, mat, min(.025, radius * .18))

    def text(self, name, value, pos, width, size, mat, angle=0):
        curve = bpy.data.curves.new(name, 'FONT')
        curve.body = value
        curve.align_x = 'CENTER'
        curve.space_character = 1.1
        curve.size = size
        curve.extrude = .009 if self.detailed else .001
        curve.resolution_u = 6 if self.detailed else 3
        obj = bpy.data.objects.new(name, curve)
        obj.location = z_up(pos)
        obj.rotation_euler = (math.pi / 2, 0, math.radians(angle))
        self.finish(obj, name, mat)
        bpy.context.view_layer.update()
        obj.scale.x = width / obj.dimensions.x if angle in (0, 180) else width / obj.dimensions.y


def workshop_shell(b):
    p = b.box
    p("Flush workshop slab", (0,.027,0), (14,.054,10), "painted floor")
    p("Rear brick wall", (0,2.05,-4.84), (14,4.1,.32), "brick")
    for sign in (-1, 1):
        p("Side workshop wall", (6.84*sign,2.05,0), (.32,4.1,9.68), "teal")
        p("Side masonry plinth", (6.91*sign,.43,0), (.36,.86,9.98), "brick")
        p("Side eaves", (7.02*sign,4.33,0), (.36,.2,10.35), "deep blue")
        p("Corner riveted post", (6.77*sign,2.03,5.01), (.37,4.06,.29), "deep blue")
    # The front cladding and upper wall bridge a 2.25 m clear walk-through.
    for x, width in [(-2.43,9.14),(5.69,2.62)]:
        p("Lower masonry", (x,.46,4.85), (width,.92,.30), "brick")
        p("Upper apron", (x,3.60,4.85), (width,1.03,.30), "teal")
        p("Window-wall backing", (x,2.04,4.82), (width,2.26,.21), "deep blue")
    p("Clear-entry header", (3.25,3.44,4.84), (2.25,1.34,.33), "teal")
    p("Front eave", (0,4.19,5.03), (14.35,.24,.31), "deep blue")
    p("Rear eave", (0,4.19,-5.04), (14.35,.24,.26), "deep blue")
    for x in (1.99, 4.51):
        p("Entry jamb", (x,1.39,5.03), (.17,2.78,.31), "hazard")
    p("Entry awning", (3.25,2.96,5.45), (3.47,.23,1.65), "oxide", .065)
    p("Awning lip", (3.25,2.89,6.23), (3.48,.21,.14), "hazard")
    p("Under-awning lamp", (3.25,2.82,5.74), (1.15,.08,.2), "amber lamp")
    p("Apron threshold", (3.25,.022,5.16), (2.23,.044,.35), "concrete")
    # Two north-light roofs keep the low workshop recognizable from the block.
    for x in (-3.48,3.48):
        a, c = x - 3.48, x + 3.48
        verts = [(a,4.28,-5.07),(c,4.28,-5.07),(a+1.6,5.82,-5.07),
                 (a,4.28,5.07),(c,4.28,5.07),(a+1.6,5.82,5.07)]
        b.mesh("Folded north-light roof", verts, [(2,1,0),(3,4,5),(0,1,4,3),(0,3,5,2),(1,2,5,4)],
               "teal pale", bevel=.045)
        p("Roof crest flashing", (a+1.6,5.82,0), (.22,.18,10.38), "deep blue")
        for j in range(3):
            p("Clerestory glass", (a+1.73+j*.83,5.12-j*.24,5.09), (.74,.24,.045), "warm glass")
        if b.detailed:
            for z in range(-4, 5):
                b.tube("Raised roof seam", (a+1.64,5.83,z),(c,4.30,z),.032,"deep blue",8)
    b.tube("Workshop chimney", (-5.85,4.34,-2.83),(-5.85,6.39,-2.83),.24,"oxide")
    b.tube("Rain hood", (-5.85,6.35,-2.83),(-5.85,6.52,-2.83),.35,"deep blue")
    for x, w, glass in [(-5.28,2.44,"warm glass"),(-2.05,3.12,"deep blue"),(.77,1.86,"warm glass"),(5.72,1.47,"teal pale")]:
        p("Inset window or service hatch", (x,2.05,4.99), (w,1.97,.15), glass)
        p("Deep painted sill", (x,1.01,5.07), (w+.16,.14,.29), "concrete")
        p("Upper window channel", (x,3.08,5.035), (w+.13,.12,.16), "deep blue")
        if glass == "warm glass":
            for dx in (-w/3,0,w/3):
                p("Workshop mullion", (x+dx,2.06,5.09), (.072,1.96,.075), "deep blue")
            p("Workshop transom", (x,2.23,5.10), (w,.082,.073), "deep blue")
        if glass == "deep blue":
            for y in range(0,11,1 if b.detailed else 3):
                p("Rolled steel shutter slat", (x,1.15+y*.17,5.08), (w,.077,.058), "teal")
    p("Hand-painted sign board", (-2.44,3.63,5.09), (7.65,.85,.17), "deep blue", .045)
    p("Sign underline", (-2.44,3.32,5.193), (7.15,.04,.027), "hazard")
    b.text("Eli's shop lettering", "ELI'S  OPERATIONS HUB", (-2.44,3.54,5.197), 6.92,.52,"ivory")
    p("Entry plaque", (3.25,3.42,5.025), (1.6,.42,.10), "deep blue")
    b.text("Entry designation", "CREW ENTRY", (3.25,3.35,5.09),1.33,.23,"ivory")
    p("Hatch shop mark", (5.72,2.16,5.083), (1.22,.29,.06),"deep blue")
    b.text("Hatch designation", "REPAIR", (5.72,2.10,5.127), .93,.19,"ivory")
    if b.detailed:
        for x in (-6.32,-5.19,-4.08,-2.96,-1.84,-.73,.39,1.53,4.79,5.74,6.61):
            p("Masonry bond patch", (x,.26,5.006), (.54,.17,.022), "fireclay", .007)
            p("Masonry bond patch", (x+.15,.69,5.007), (.61,.16,.022), "fireclay", .007)
        for sign in (-1,1):
            for z in range(-4,5):
                p("Side cladding seam", (sign*7.009,2.51,z), (.027,3.13,.044), "deep blue")
            b.tube("Corner drainpipe", (sign*6.61,.22,5.18),(sign*6.61,4.11,5.18), .066,"oxide")


def workshop_interior(b):
    p = b.box
    p("Rubber entry mat", (3.25,.062,3.68),(1.81,.02,1.23),"rubber")
    p("Sealed ceiling deck", (0,4.15,0),(13.96,.16,9.72),"deep blue")
    # Each activity occupies the edge of the room, leaving a central turning bay.
    p("Upgrade bench steel frame", (-4.98,.46,-3.81), (2.8,.82,.96),"deep blue")
    p("Upgrade bench hardwood top", (-4.98,.94,-3.81), (2.98,.16,1.08),"timber")
    p("Bench tool board", (-4.98,1.83,-4.58), (2.92,1.15,.14),"teal pale")
    p("Bench task light", (-4.98,2.51,-4.49), (2.75,.10,.22),"amber lamp")
    p("Bench vise base", (-4.02,1.07,-3.62), (.49,.1,.4),"graphite")
    p("Bench vise jaws", (-4.02,1.17,-3.62), (.34,.13,.27),"oxide")
    p("Notebook desk body", (-.87,.49,-4.0),(1.91,.86,.91),"oxide")
    p("Notebook desk counter", (-.87,.96,-4.0),(2.02,.12,1.05),"timber")
    p("Skills notebook cover", (-.89,1.034,-3.78),(.49,.035,.37),"teal")
    p("Skills notebook paper", (-.83,1.052,-3.78),(.38,.016,.32),"ivory")
    p("Shift note corkboard", (-.87,1.77,-4.65),(1.87,.92,.13),"timber")
    p("Corkboard route sheet", (-.85,1.80,-4.567),(.64,.63,.021),"ivory")
    p("Shift board header", (-.87,2.15,-4.558),(1.66,.15,.035),"deep blue")
    b.text("Painted shift board label", "SHIFT LOG", (-.87,2.11,-4.534),1.18,.095,"ivory")
    p("Tool locker body", (6.28,1.07,-2.48),(1.08,2.14,2.32),"teal")
    for z in (-3.25,-2.48,-1.71):
        p("Tool locker door", (5.716,1.07,z),(.09,1.94,.70),"teal pale")
        p("Locker pull", (5.64,1.08,z+.23),(.11,.23,.045),"graphite")
    p("Rest nook daybed frame", (5.28,.26,1.24),(1.30,.47,2.13),"oxide")
    p("Rest nook mattress", (5.28,.54,1.24),(1.26,.14,2.07),"fabric")
    p("Rest nook pillow", (5.28,.655,2.01),(1.11,.14,.39),"ivory", .063)
    p("Rest nook blanket", (5.28,.627,.93),(1.28,.06,1.26),"teal")
    p("Rest nook privacy screen", (5.94,1.18,2.62),(1.88,2.28,.11),"teal pale")
    p("Screen perforated frame", (5.96,2.32,2.62),(1.90,.13,.14),"deep blue")
    for x in (-4.4,0,4.4):
        p("Exposed roof joist", (x,3.92,0),(.18,.18,9.8),"deep blue")
        p("Long workshop lighting", (x,3.79,-.74),(.24,.11,2.02),"amber lamp")
    if b.detailed:
        for x, length, head, color in [(-6.03,.37,.24,"hazard"),(-5.56,.31,.11,"oxide"),
                                       (-5.14,.48,.17,"brass"),(-4.71,.29,.31,"hazard")]:
            p("Hanging hand-tool handle", (x,2.0-length*.5,-4.47),(.076,length,.078),color)
            p("Hanging hand-tool head", (x,2.0,-4.44),(head,.085,.115),"titanium")
        for j in range(7):
            p("Hand-ruled shift sheet", (-.85,1.57+j*.065,-4.553),(.53,.006,.003),"teal")
        for j in range(4):
            p("Notebook ruled line", (-.82,1.062,-3.88+j*.045),(.27,.004,.004),"teal")
        for z in (-3.25,-2.48,-1.71):
            for gap in range(3):
                p("Locker vent", (5.667,1.78+gap*.066,z),(.015,.022,.37),"deep blue")
        for x in (-6.64, 6.64):
            for z in (-3.34,-1.06,1.22,3.50):
                p("Sidewall reinforcement", (x,2.31,z),(.20,3.43,.19),"deep blue")
        for x in (-3.72,-3.27,1.38,1.83,2.28):
            p("Interior brick repair", (x,1.95+x*.09,-4.672),(.35,.14,.029),"fireclay")
            p("Interior brick repair", (x+.21,2.13+x*.09,-4.672),(.34,.14,.029),"fireclay")
        b.tube("Surface-mounted electrical conduit", (-6.42,3.18,-4.55),(6.37,3.18,-4.55),.052,"oxide")
        for x in (-5.98,-2.92,.16,3.24,6.31):
            p("Conduit saddle", (x,3.18,-4.556),(.091,.19,.11),"titanium")
        b.tube("Bench service drop", (-6.16,1.14,-4.55),(-6.16,3.18,-4.55),.039,"oxide")
        p("Bench outlet casing", (-6.16,1.20,-4.48),(.23,.26,.16),"deep blue")
        for j in range(4):
            p("Drawer lip", (-.87,.33+j*.16,-3.51),(1.46,.055,.10),"deep blue")
        for j in range(12):
            p("Entry mat rib", (3.25,.078,3.17+j*.09),(1.70,.014,.024),"painted floor")
        for x in (-6.1,-4.58,-3.05,-1.52,0,1.52,3.05,4.58,6.1):
            p("Concrete slab control joint", (x,.055,-.05),(.018,.003,9.81),"panel seam")


def headquarters(b):
    p = b.box
    p("Street-level podium", (0,.025,.12),(21.60,.05,15.80),"porcelain", .02)
    p("Recessed podium core", (0,2.76,-.28),(20.25,5.12,13.79),"graphite", .075)
    p("Cantilevered podium lintel", (0,5.48,.14),(21.23,.79,15.24),"porcelain", .095)
    p("Setback mechanical gallery", (0,6.58,-.53),(17.93,1.42,12.51),"deep blue", .07)
    p("Setback coping", (0,7.32,-.53),(18.05,.23,12.64),"titanium", .045)
    p("Entry airlock wall", (0,2.05,6.67),(5.32,3.62,.23),"dark glass")
    for x in (-2.62,-1.32,0,1.32,2.62):
        p("Monumental portal mullion", (x,2.09,6.86),(.14,3.78,.24),"titanium")
    for x in (-2.79,2.79):
        p("Entry portal stone pier", (x,2.23,7.25),(.42,4.06,1.35),"porcelain", .056)
        p("Entry lantern", (x,2.07,7.938),(.14,1.87,.058),"crown light")
    p("Entry canopy", (0,4.46,7.09),(6.05,.63,1.90),"graphite", .056)
    p("Entry canopy fascia light", (0,4.47,8.055),(5.58,.10,.044),"crown light")
    for x in (-8.50,-6.61,-4.73,4.73,6.61,8.50):
        p("Podium glass bay", (x,2.67,6.64),(1.55,3.68,.15),"cold glass" if abs(x)<7 else "blue glass")
        p("Podium gallery mast", (x,2.63,7.18),(.16,4.82,.24),"titanium")
    p("Ground plaque", (0,5.46,7.795),(10.30,.57,.17),"graphite")
    b.text("Headquarters podium name", "NOTRASH  |  EXECUTIVE OFFICES", (0,5.35,7.91),9.48,.36,"ivory")

    # The crown cantilevers over the upper setbacks. The central strip reads as a service spine.
    for sign in (-1,1):
        x = 5.30 * sign
        upper = 30.4 if sign < 0 else 26.2
        p("Setback outer office wing", (x,(7.35+upper)*.5,-.48),(6.93,upper-7.35,10.85),"deep blue",.065)
        p("Office wing coping", (x,upper,-.48),(7.13,.32,11.08),"porcelain",.051)
        for pier in (2.44, 4.21, 5.97, 7.74):
            p("Continuous pale front rib", (sign*pier,(7.37+upper)*.5,5.08),(.33,upper-7.37,.67),"titanium",.043)
        for pier in (-4.51,-2.32,-.13,2.06,4.25):
            p("Continuous pale side rib", (sign*8.81,(7.37+upper)*.5,pier),(.33,upper-7.37,.36),"titanium",.043)
        for i, lane in enumerate((3.31,5.09,6.86)):
            if b.detailed:
                for floor in range(int((upper-7.7)/2.02)):
                    selected = (floor*7 + i*3 + sign) % 11
                    mat = "cold glass" if selected < 2 else "blue glass" if selected < 7 else "dark glass"
                    p("Recessed office light bay", (sign*lane,8.72+floor*2.02,5.024),(1.39,1.36,.18),mat,.034)
                    p("Window transom", (sign*lane,8.28+floor*2.02,5.132),(1.39,.048,.07),"graphite")
            else:
                p("Distance office glass ribbon", (sign*lane,(8+upper)*.5,5.023),(1.39,upper-8,.18),"blue glass")
                for y in (10.44, 17.37, 23.45):
                    p("Distant occupied floors", (sign*lane,y,5.136),(1.39,.43,.048),"cold glass")
        for y in range(10,int(upper),2):
            if b.detailed or y % 6 == 4:
                p("Side shadow course", (sign*8.83,y,-.48),(.42,.15,10.7),"graphite")
                p("Front shadow course", (x,y,5.095),(6.98,.15,.37),"graphite")
        p("Outer wing night edge", (sign*8.68,(upper+7.7)*.5,5.22),(.10,upper-7.7,.15),"cold glass")
        p("Rear wing window wall", (x,(upper+7.7)*.5,-5.95),(5.84,upper-7.7,.12),"dark glass")
        for z in (-3.58,-1.38,.82,3.02):
            p("Side blue glass ribbon", (sign*8.81,(upper+8.0)*.5,z),(.20,upper-8.0,1.68),"blue glass")

    p("Tall elevator spine", (0,20.60,-.47),(4.13,26.82,10.64),"graphite",.075)
    for x in (-1.72,1.72):
        p("White elevator rail", (x,20.81,5.20),(.29,26.65,.65),"porcelain",.042)
        p("Continuous elevator status light", (x*.81,20.72,5.247),(.092,25.98,.092),"crown light")
    p("Central blue elevator curtain", (0,20.62,5.02),(2.21,26.03,.28),"blue glass")
    if b.detailed:
        for y in range(9,34):
            p("Elevator curtain gaskets", (0,y,5.184),(2.20,.083,.07),"graphite")
    p("Executive bridge crown", (0,34.67,-.47),(12.96,3.06,10.85),"graphite",.11)
    p("Floating crown cap fascia", (0,36.30,-.47),(13.44,.46,11.23),"porcelain",.092)
    p("Crown lower continuous eave", (0,33.28,-.47),(13.15,.25,11.20),"titanium",.051)
    p("Crown front light blade", (0,33.27,5.16),(12.81,.095,.073),"crown light")
    for sign in (-1,1):
        p("Crown flank light blade", (sign*6.60,33.27,-.47),(.096,.095,10.99),"crown light")
        for z in (-4.4,-2.3,-.2,1.9,4.0):
            p("Executive gallery glazing", (sign*6.51,34.75,z),(.16,1.94,1.79),"blue glass")
    for z, rotation in [(5.009,0),(-5.949,180)]:
        b.text("Crown wordmark", "NOTRASH", (0,34.30,z),9.83,1.77,"crown light", rotation)
    p("Roof communications housing", (0,36.90,-.47),(3.29,.74,3.57),"titanium")
    b.tube("Antenna mast", (0,37.22,-.47),(0,39.31,-.47),.084,"graphite")
    b.tube("Aviation beacon", (0,39.31,-.47),(0,39.5,-.47),.136,"beacon")
    if b.detailed:
        for sign in (-1,1):
            for j in range(16):
                p("Mechanical gallery louver", (sign*(3.1+j*.35),6.62,5.795),(.12,1.04,.092),"graphite")
        b.text("Corporate copy", "A CLEANER BOTTOM LINE", (0,3.958,8.052),3.75,.26,"porcelain")


def export_collection(collection, path):
    # Merge evaluated copies for runtime batching. The source objects and live text stay editable.
    scene = bpy.context.scene
    graph = bpy.context.evaluated_depsgraph_get()
    copies = []
    bpy.ops.object.select_all(action='DESELECT')
    for source in collection.objects:
        evaluated = source.evaluated_get(graph)
        mesh = bpy.data.meshes.new_from_object(evaluated, depsgraph=graph)
        obj = bpy.data.objects.new(source.name + " export", mesh)
        scene.collection.objects.link(obj)
        obj.matrix_world = source.matrix_world
        obj.select_set(True)
        copies.append(obj)
    bpy.context.view_layer.objects.active = copies[0]
    bpy.ops.object.join()
    combined = bpy.context.object
    combined.name = path.stem
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    combined.data.calc_loop_triangles()
    print(f"LANDMARK EXPORT {path.name}: {len(combined.data.loop_triangles)} triangles", flush=True)
    bpy.ops.export_scene.gltf(filepath=str(path), export_format='GLB', use_selection=True,
                              export_normals=True, export_cameras=False, export_lights=False)
    bpy.data.objects.remove(combined, do_unlink=True)


def build(name, author, front):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = 'METRIC'
    bpy.context.scene["NoWaste art"] = "Original for Issue #89. Unit scale is one metre; Godot front is +Z."
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.preferences.filepaths.file_preview_type = 'NONE'
    mats = {key: material(key, *palette) for key, palette in PALETTE.items()}
    for suffix, label in [("", "01 · Editable architectural master"), ("_lod1", "02 · Authored distance geometry")]:
        collection = bpy.data.collections.new(label)
        bpy.context.scene.collection.children.link(collection)
        author(Building(collection, not suffix, mats))
        bpy.context.view_layer.update()
        export_collection(collection, ROOT / "assets" / "models" / (name + suffix + ".glb"))
        collection.hide_viewport = bool(suffix)
        collection.hide_render = bool(suffix)

    # Open the master at a useful three-quarter inspection angle.
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'VIEW_3D':
                view = area.spaces.active.region_3d
                view.view_location = z_up(front)
                view.view_rotation = Vector((.6,1,-.38)).to_track_quat('-Z','Y')
                view.view_distance = 33 if name.startswith("eli") else 65
                area.spaces.active.shading.color_type = 'MATERIAL'
    bpy.ops.outliner.orphans_purge(do_local_ids=True, do_linked_ids=False, do_recursive=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "assets" / "source" / (name + ".blend")))


def hub(building):
    workshop_shell(building)
    workshop_interior(building)


if __name__ == "__main__":
    build("eli_operations_hub", hub, (0,2.5,0))
    build("notrash_headquarters", headquarters, (0,16,0))
