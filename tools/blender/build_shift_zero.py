"""Original Shift Zero architecture, street fixtures, and yard equipment."""
import argparse
import math
import random
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

ROOT = Path(argparse.ArgumentParser().parse_known_args(
    sys.argv[sys.argv.index("--") + 1:])[1][0]).resolve()
M = {}


def color(hex_value):
    rgb = [int(hex_value[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in rgb)


def image(name, data, srgb=False):
    edge = data.shape[0]
    result = bpy.data.images.new(name, edge, edge, alpha=False)
    if not srgb:
        result.colorspace_settings.name = "Non-Color"
    rgba = np.ones((edge, edge, 4), dtype=np.float32)
    rgba[:, :, :3] = np.clip(data, 0, 1)
    result.pixels.foreach_set(rgba.reshape(-1))
    result.update()
    result.pack()
    return result


def finish(name, hex_value, rough=.7, metal=0, glow=0, surface=None):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    rgba = (*color(hex_value), 1)
    material.diffuse_color = rgba
    shader = material.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = rgba
    shader.inputs["Roughness"].default_value = rough
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Emission Color"].default_value = rgba
    shader.inputs["Emission Strength"].default_value = glow
    if surface:
        texture_surface(material, shader, name, rgba, surface)
    M[name] = material


def texture_surface(material, shader, name, rgba, surface):
    n = 512
    y, x = np.indices((n, n), dtype=np.float32) / n
    rng = np.random.default_rng(472)
    dust = (np.sin(2 * np.pi * (8*x + 3*y)) + np.cos(2 * np.pi * (2*x - 9*y))) * .025
    dust += np.sin(2 * np.pi * (x + 2*y + .3*np.sin(2*np.pi*y))) * .034
    grit = rng.normal(0, .017, size=(n, n))
    joints = np.zeros((n, n))
    height = .07*dust + .04*grit
    tint = .97 + dust + grit
    if surface == "brick":
        row = np.floor(y * 40)
        horizontal = (x*16 + .5*(row % 2)) % 1
        vertical = (40*y) % 1
        inset = np.minimum(np.minimum(horizontal, 1-horizontal) * 2.5, np.minimum(vertical, 1-vertical))
        joint = np.clip(inset / .065, 0, 1)
        brick_var = .13*np.sin((np.floor(x*16 + .5*(row % 2)) * 17 + row * 9) % 71)
        tint = (.77 + dust*2 + brick_var + grit*1.2)*joint + 1.15*(1-joint)
        joints = 1 - joint
        height += .013*joint
    elif surface == "zinc":
        seam = np.clip(np.abs(np.sin(2*np.pi*6*x)) * 17, 0, 1)
        tint += .072*np.cos(2*np.pi*24*x) + .065*np.sin(2*np.pi*8*x) - .1*(1-seam)
        height += .004*seam
    elif surface == "concrete":
        tint += .032*np.cos(2*np.pi*(3*x + 4*y))
        height += .003*np.cos(2*np.pi*(7*x + 4*y))
    else:
        tint += .024*np.sin(2*np.pi*(13*x + 5*y))
    base = np.asarray(rgba[:3])[None, None, :] * tint[:, :, None]
    if surface == "brick":
        base = base * (1 - .68*joints[:, :, None]) + np.asarray([.13,.115,.097])[None,None,:] * .68*joints[:, :, None]
    # Blender's generated sRGB image accepts linear floats. Packed export preserves the result.
    dye = image(name + " baked color", base, True)
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 12
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 12
    axis = np.ones_like(dx)
    normal = np.stack((-dx, -dy, axis), axis=-1)
    normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
    bump = image(name + " baked normal", normal*.5 + .5)
    nodes = material.node_tree.nodes
    links = material.node_tree.links
    albedo = nodes.new("ShaderNodeTexImage")
    albedo.image = dye
    albedo.location = (-600, 140)
    bump_texture = nodes.new("ShaderNodeTexImage")
    bump_texture.image = bump
    bump_texture.location = (-600, -180)
    normal_map = nodes.new("ShaderNodeNormalMap")
    normal_map.inputs["Strength"].default_value = .73
    normal_map.location = (-280, -140)
    links.new(albedo.outputs["Color"], shader.inputs["Base Color"])
    links.new(bump_texture.outputs["Color"], normal_map.inputs["Color"])
    links.new(normal_map.outputs["Normal"], shader.inputs["Normal"])


def materials():
    finish("Kiln brick", "86574B", .87, surface="brick")
    finish("Pale refractory brick", "A99077", .84, surface="brick")
    finish("Glazed blue brick", "45717A", .76, surface="brick")
    finish("Damp brick", "654A44", .90, surface="brick")
    finish("Precast sill", "9B9D91", .87, surface="concrete")
    finish("Patinated zinc", "4D7779", .52, .32, surface="zinc")
    finish("Foundry enamel", "315B64", .54, .29, surface="paint")
    finish("Petroleum iron", "263A42", .55, .32, surface="paint")
    finish("Carbon recess", "172522", .79)
    finish("Cold glazing", "42616D", .36, .39, .05)
    finish("Dusky glazing", "36454C", .39, .24, .05)
    finish("Lived in glass", "AA8255", .56, .12, .38)
    finish("Safety enamel", "D77740", .59, .21, surface="paint")
    finish("Porcelain lettering", "E0D7BD", .62, .08, .04)
    finish("Frosted lamp glass", "F4C986", .42, .01, 1.55)
    finish("Paper posted notices", "C1AD87", .87)
    finish("Treated timber", "805A3F", .85, surface="paint")
    finish("Baled brown paper", "9B7653", .91, surface="concrete")
    finish("Strapped PET flakes", "638F87", .85, surface="concrete")
    for n, dye in enumerate(("6A5738", "8C633F", "A97748", "B68B56", "986B3C", "595B38")):
        finish(f"Autumn leaf {n}", dye, .89)


def item(obj, name, material):
    obj.name = name
    obj.data.materials.append(M[material])
    return obj


def planar_uv(obj):
    mesh = obj.data
    uv = mesh.uv_layers.active or mesh.uv_layers.new()
    for face in mesh.polygons:
        normal = face.normal
        axis = max(range(3), key=lambda i: abs(normal[i]))
        for loop_index in face.loop_indices:
            point = mesh.vertices[mesh.loops[loop_index].vertex_index].co
            u, v = ((point.y, point.z) if axis == 0 else
                    (point.x, point.z) if axis == 1 else (point.x, point.y))
            uv.data[loop_index].uv = (u / 4.8, v / 4.8)


def box(name, location, size, material, radius=.025, angle=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    obj = item(bpy.context.object, name, material)
    for vertex in obj.data.vertices:
        for axis in range(3):
            vertex.co[axis] *= size[axis]
    obj.data.update()
    obj.rotation_euler.z = angle
    planar_uv(obj)
    if radius > 0:
        bevel = obj.modifiers.new("Rolled or cast edges", "BEVEL")
        bevel.width = min(radius, min(size) * .28)
        bevel.segments = 3
        normals = obj.modifiers.new("Weighted corner normals", "WEIGHTED_NORMAL")
        normals.keep_sharp = True
    return obj


def tube(name, start, end, r1, material, r2=None, sides=14):
    a, b = Vector(start), Vector(end)
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=r1, radius2=r1 if r2 is None else r2,
                                   depth=(b-a).length, location=(a+b)*.5)
    obj = item(bpy.context.object, name, material)
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = (b-a).to_track_quat("Z", "Y")
    return obj


def text(name, value, x, y, z, size, material="Porcelain lettering"):
    bpy.ops.object.text_add(location=(x, y, z), rotation=(math.pi/2, 0, 0))
    obj = item(bpy.context.object, name, material)
    obj.data.body = value
    obj.data.align_x = "CENTER"
    obj.data.align_y = "CENTER"
    obj.data.space_character = 1.12
    obj.data.size = size
    obj.data.extrude = .005
    obj.data.bevel_depth = .001
    return obj


def band(name, x, z, width, depth, height, material):
    return box(name, (x, -depth/2, z), (width, depth, height), material, .024)


def board(name, caption, small, x, height, width, y=-.28, plaque="Petroleum iron"):
    box(name + " enamel panel", (x, y, height), (width, .09, .83), plaque, .029)
    for edge in (-.34, .34):
        box("Porcelain pinstripe", (x, y-.051, height+edge), (width-.14, .024, .022), "Precast sill", 0)
    text(name, caption, x, y-.06, height+.064, min(.35, width/(len(caption)*.72)))
    text(name + " legend", small, x, y-.062, height-.20, min(.13, width/(len(small)*.67)))
    for end in (-1, 1):
        tube("Enamel sign rivet", (x+end*(width/2-.12), y-.075, height),
             (x+end*(width/2-.12), y-.032, height), .026, "Precast sill", sides=9)


def sash(x, bottom, width, height, variant):
    z = bottom+height/2
    box("Shadowed window reveal", (x, .20, z), (width+.10,.15,height+.12), "Carbon recess")
    box("Cast mullion window surround", (x, -.022, z), (width, .155, height), "Petroleum iron")
    for col in range(3):
        for row in range(2):
            name = "Lived in glass" if variant == (col + row*3) else ("Dusky glazing" if (col+row+variant)%3 == 0 else "Cold glazing")
            box("Individual factory glass", (x+(col-1)*width/3,-.111,z+(row-.5)*height/2),
                (width/3-.053,.024,height/2-.068), name, .008)
    band("Drip sill", x, bottom-.045, width+.30, .25, .12, "Precast sill")
    band("Riveted lintel", x, bottom+height+.1, width+.33, .18, .20, "Precast sill")



def party_wall_letters(name, small, sign, height, material):
    x=10.513*sign
    plaque_y=2.9
    plaque_z=min(height-2.35,7.1)
    turn=math.pi/2*sign
    box("Borough corner enamel wall plaque",(x,plaque_y,plaque_z),
               (4.35,.11,1.83),"Foundry enamel",.031,turn)
    for dy in (-.72,.72):
        box("Painted porcelain edge",(x+.065*sign,plaque_y,plaque_z+dy),
            (4.09,.022,.042),material,.004,turn)
    for caption,z,size in ((name,plaque_z+.18,.39),(small,plaque_z-.43,.151)):
        label=text("Wayfinding street-end lettering",caption,x+.071*sign,plaque_y,z,size,material)
        label.rotation_euler.z=turn
    for z in (2.6,4.48):
        box("Recessed settlement grille",(x,plaque_y+2.6,z),(1.18,.078,.73),"Petroleum iron",.011,turn)
        for slot in range(7):
            box("Pressed grille blade",(x+.062*sign,plaque_y+2.6,z-.26+slot*.082),
                (1.01,.052,.028),"Patinated zinc",.008,turn)


def facade(label, name, small, height, masonry, base=0, service=False, alternate=False):
    width, depth = 21, 10.4
    # The original shell spans 21 × 10.4 m. These walls take its exact collision envelope.
    front = .00 if base > 0 else .055
    bays = (-7.8, -3.9, 0, 3.9, 7.8)
    levels = [height-3.34] if height < 12.5 else [height-3.32, height-6.23]
    if base == 0:
        levels.append(4.62)
    levels = sorted(set(round(v, 2) for v in levels))
    levels = [v for i,v in enumerate(levels) if v >= base+.26 and (i==0 or v-levels[i-1]>2.10)]
    box("Structurally backed recesses", (0, .61, (height+base)/2),
        (width-.05,.40,height-base), "Carbon recess")
    box("Rear wall", (0, depth-.15, (height+base)/2),
        (width,.30,height-base), masonry)
    for x in (-10.37,10.37):
        box("Weathered end wall", (x, depth/2, (height+base)/2),
            (.26,depth-.06,height-base), masonry)
        box("Tall corner pilaster", (x, .086, (height+base)/2),
            (.32,.32,height-base), "Pale refractory brick")
        for z in range(4, int(height), 3):
            if z > base:
                box("Wraparound cast belt", (x, depth/2, z), (.32,depth,.14), "Precast sill")
    for x in (-9.82,9.82):
        box("Corner infill", (x,front+.18,(height+base)/2),(.97,.44,height-base),masonry)
    if base > 0:
        for x in (-7.53,7.53):
            box("Shop flank masonry", (x,.071,base/2),(5.98,.40,base),masonry)
            portal(x,2.76,False)
        box("Continuous plinth return",(0,depth-.145,base/2),(21,.32,base),masonry)
        for x in (-10.37,10.37):
            box("Continuous masonry return",(x,depth/2,base/2),(.25,depth,base),masonry)
    if base>0:
        party_wall_letters("SECOND SHIFT" if masonry=="Kiln brick" else "CLAIMS / 03",
            "BOROUGH CO-OPERATIVE" if masonry=="Kiln brick" else "NOTRASH CUSTOMER SERVICES",
            -1 if masonry=="Kiln brick" else 1,height,"Porcelain lettering")
    elif service:
        party_wall_letters("RECOVERY / 04","WEST RECEIVING AND SORTING",-1,height,"Porcelain lettering")
    else:
        party_wall_letters("PRINT & PERMITS" if masonry=="Pale refractory brick" else "METER EXCHANGE",
            "NIGHT QUEUE AT FRONT",1,height,"Porcelain lettering")
    for center in bays:
        for direction in (-1,1):
            box("Tall salt-stained pier", (center + direction*1.51, front+.20, (height+base)/2),
                (.56,.44,height-base), masonry)
        last = base
        for i, bottom in enumerate(levels):
            box("Spandrel under factory sash", (center, front+.20,(last+bottom)/2),
                (2.49,.44,bottom-last), masonry)
            sash(center,bottom,2.38,1.89,(i*7 + int(center)*5 + int(alternate)*3)%10)
            last=bottom+1.89
        box("Brickhead above clerestory", (center,front+.2,(last+height)/2),
            (2.49,.44,height-last), masonry)
    for index in range(4):
        x = (bays[index]+bays[index+1])/2
        box("Stone-faced pilaster", (x, -.06, (height+base)/2),
            (.46,.26,height-base), "Pale refractory brick")
        for y in (base+.27,height-1.0):
            band("Pilaster cap", x,y,.61,.44,.17,"Precast sill")
    for trim in sorted({base+.10, height-1.92, height-.45, *(p-.17 for p in levels)}):
        band("Continuous sill and stringcourse", 0, trim,21.12,.33,.11,"Precast sill")
    box("Standing-seam coping", (0,depth/2,height-.11), (21.15,depth+.12,.24), "Patinated zinc")
    for x in (-8.1,7.9):
        box("Ventilator curb", (x,5.0,height+.26), (2.82,2.22,.62), "Petroleum iron")
        for blade in range(8):
            box("Louver", (x,3.87,height+.04+.064*blade),(2.58,.08,.04),"Patinated zinc")
        box("Rolled overhang", (x,4.99,height+.61), (3.08,2.46,.16), "Patinated zinc")
    for x in ((-7,-4,1,4,7) if alternate else (-6,-2,4)):
        tube("Rooftop extraction riser",(x,7.1,height-.15),(x,7.1,height+1.3),.23,"Petroleum iron")
        tube("Rain cap",(x,7.1,height+1.24),(x,7.1,height+1.35),.36,"Patinated zinc",.31)
    band("Street enamel lintel", 0, base+3.58 if base==0 else base+.55, 20.75,.43,.25,"Foundry enamel")
    if base == 0:
        for x in (0,5.67,-5.67):
            portal(x, 3.63 if x==0 else 2.63, service and x==0)
        for x in (-9.08,9.08):
            drainpipe(x,height-.32)
        board(label,name,small,0,3.705 if service else 3.91,9.6, -2.189 if service else -.345,
              "Foundry enamel" if service else "Petroleum iron")
        if service:
            loading_canopy()
        else:
            notice(-3.32, 1.51, "NEXT SHIFT")
            notice(3.33, 1.51, "PUNCH IN")
    else:
        # The enamel fascia is 0.43 m proud of the masonry. Mount over its face.
        board(label,name,small,0,base+.64,10.4,-.474)
    bpy.context.scene["scope"] = "21 m original lot frontage; north +Z presentation in Godot; no new room"


def portal(x, width, service):
    height=3.15 if service else 2.64
    y=-.093
    box("Recess framed in black iron",(x,y,height/2),(width+.31,.26,height+.13),"Petroleum iron")
    box("Reinforced loading shutter",(x,y-.15,height/2),(width-.17,.09,height-.24),"Patinated zinc")
    for row in range(1, int(height/.104)-1):
        box("Rolled shutter rib",(x,y-.207,row*.104),(width-.21,.032,.026),"Foundry enamel",.005)
    for side in (-1,1):
        band("Enamel bay jamb",x+side*(width/2+.048),height/2,.13,.47,height,"Safety enamel" if service else "Precast sill")
    if not service:
        text("Door number", f"{int(abs(x)*4+24):02}", x,y-.237,2.28,.32)
        box("Shutter safety notice",(x+.45,y-.233,1.34),(.22,.04,.29),"Paper posted notices")
    box("Pressed shutter head",(x,y-.085,height+.087),(width+.43,.38,.24),"Precast sill")
    box("Receiver wall pack",(x,-.344,height+.21),(.44,.22,.12),"Petroleum iron")
    box("Receiver lamp lens",(x,-.473,height+.19),(.29,.046,.08),"Frosted lamp glass")


def notice(x, z, headline, y=-.24):
    box("Permit rail",(x,y,z),(.59,.08,.65),"Petroleum iron")
    box("Faded paper print",(x,y-.056,z),(.51,.032,.54),"Paper posted notices")
    text("Print header",headline,x,y-.077,z+.154,.074,"Petroleum iron")
    for i,w in enumerate((.37,.35,.40,.31,.24)):
        box("Small-print rule",(x,y-.077,z+.056-i*.061),(w,.006,.013),"Petroleum iron",0)


def drainpipe(x,height):
    tube("Rainwater pipe",(x,-.155,.19),(x,-.155,height),.066,"Petroleum iron")
    tube("Rainwater shoe",(x,-.155,.23),(x,-.35,.10),.072,"Petroleum iron")
    for z in (1,3,5,7,9,11):
        if z<height:
            box("Downpipe standoff",(x,-.097,z),(.26,.18,.078),"Precast sill")


def loading_canopy():
    for x in (-4.1,-1.35,1.35,4.1):
        box("Cantilever cross member",(x,-1.07,3.34),(.135,2.09,.15),"Petroleum iron")
        tube("Triangulated tieback",(x,-.15,4.72),(x,-1.92,3.37),.026,"Precast sill")
        box("Steel backplate",(x,-.218,4.72),(.24,.17,.31),"Petroleum iron")
    box("Zinc loading awning",(0,-1.12,3.46),(8.6,2.05,.13),"Patinated zinc")
    box("Gutter rail",(0,-2.151,3.43),(8.64,.13,.17),"Petroleum iron")
    for x in (-3.2,0,3.2):
        box("Canopy amber housing",(x,-1.66,3.28),(.74,.25,.12),"Petroleum iron")
        box("Canopy frosted lens",(x,-1.66,3.207),(.59,.14,.035),"Frosted lamp glass")


def yard():
    # Warehouse prop centered on grade. Bundled solids have one matching Godot exclusion.
    for x in (-1.18,0,1.18):
        box("Slatted recovery pallet",(x,.10,.087),(1.02,1.06,.17),"Treated timber")
        for plank in range(6):
            box("Pallet deck slat",(x,.10+(plank-2.5)*.16,.185),(.99,.122,.055),"Treated timber")
        for dx in (-.37,.37):
            for y in (-.29,.10,.48):
                box("Pallet load foot",(x+dx,y,.066),(.12,.13,.135),"Treated timber")
        for tier in range(2 if x != 0 else 1):
            z=.45+tier*.47
            fill="Baled brown paper" if x < .1 else "Strapped PET flakes"
            box("Recovered stock bale",(x,.10,z),(.91,.87,.47),fill,.075)
            for tick in range(9):
                box("Compressed layer edge",(x,-.343,z-.175+tick*.042),(.77,.025,.016),fill,.008)
            for offset in (-.28,.28):
                box("Bale strap front",(x+offset,-.348,z),(.039,.024,.47),"Petroleum iron")
                box("Bale strap crown",(x+offset,.105,z+.239),(.039,.91,.016),"Petroleum iron")
    box("Yard inventory placard",(0,-.463,.64),(.62,.046,.29),"Foundry enamel")
    text("Materials stock label","BALES / READY",0,-.492,.67,.076)
    text("Lot receipt number","W-29 / 03",0,-.492,.58,.055)


def lamp():
    tube("Ductile iron plinth",(0,0,0),(0,0,.23),.145,"Petroleum iron",.124)
    tube("Pole shaft",(0,0,.18),(0,0,4.94),.096,"Petroleum iron",.056)
    for z in (.34,3.9):
        tube("Shaft collar",(0,0,z),(0,0,z+.08),.109,"Foundry enamel")
    path=[(0,0,4.65),(0,0,4.94),(0,-.16,5.07),(0,-.47,5.10),(0,-.90,5.10)]
    for a,b in zip(path,path[1:]):
        tube("Bent luminaire arm",a,b,.061,"Petroleum iron")
    box("Lens housing",(0,-.96,5.055),(.36,.51,.13),"Petroleum iron")
    box("Recessed frosted lens",(0,-.96,4.977),(.235,.36,.031),"Frosted lamp glass")
    box("Service plate",(0,-.084,.78),(.113,.028,.25),"Patinated zinc")


def bench():
    for x in (-.77,.77):
        box("Cast foot",(x,0,.085),(.18,.48,.17),"Petroleum iron")
        tube("Bowed cast upright",(x,.12,.11),(x,.04,.48),.036,"Petroleum iron")
        tube("Backrest upright",(x,.15,.33),(x,.22,.85),.032,"Petroleum iron")
        tube("Armrest support",(x,-.10,.44),(x,-.10,.66),.027,"Petroleum iron")
        box("Rolled armrest",(x,.023,.67),(.088,.36,.045),"Petroleum iron")
    for y in (-.16,-.05,.06,.17):
        box("Seat plank",(0,y,.464),(1.90,.096,.07),"Treated timber",.021)
    for z in (.65,.79):
        box("Backrest plank",(0,.235,z),(1.90,.075,.105),"Treated timber",.018)
    for x in (-.62,.62):
        for z in (.65,.79):
            tube("Black oxide bolt",(x,.19,z),(x,.193,z),.018,"Petroleum iron",sides=12)


def tree():
    rng=random.Random(47)
    tube("Trunk",(0,0,.45),(.03,0,3.51),.18,"Treated timber",.118,15)
    tube("Crown leader",(.03,0,3.26),(.22,.09,5.53),.121,"Treated timber",.034,13)
    verts, polygons, indices = [],[],[]
    for i in range(14):
        a=i*2.399
        r=rng.uniform(.65,1.5)
        cx,cy=math.cos(a)*r,math.sin(a)*r
        z=4.1+rng.random()*1.52
        tube("Forking branch",(.03,0,z-1.05),(cx,cy,z),.063,"Treated timber",.016,10)
        for _ in range(135):
            px,py,pz=cx+rng.gauss(0,.28),cy+rng.gauss(0,.29),z+rng.gauss(0,.26)
            az=rng.random()*math.tau
            lift=rng.uniform(-.50,.60)
            length=rng.uniform(.065,.141)
            right=Vector((math.cos(az),math.sin(az),lift))*length
            up=Vector((-math.sin(az),math.cos(az),1.8*lift))*length*.36
            mid=Vector((px,py,pz))
            o=len(verts)
            outline=(-right,-right*.36+up,right*.72+up*.59,right,right*.72-up*.59,-right*.36-up)
            verts.extend(tuple(mid+v) for v in (*outline,Vector((0,0,.026))))
            for j in range(6):
                tri=(o+j,o+(j+1)%6,o+6)
                polygons.extend((tri,tri[::-1]))
                tone=rng.randrange(6)
                indices.extend((tone,tone))
    mesh=bpy.data.meshes.new("Individual two-sided autumn leaves")
    mesh.from_pydata(verts,[],polygons)
    obj=bpy.data.objects.new("Copper leaves",mesh)
    bpy.context.collection.objects.link(obj)
    for index in range(6):
        mesh.materials.append(M[f"Autumn leaf {index}"])
    for face, idx in zip(mesh.polygons,indices):
        face.material_index=idx


def workshop():
    # Eli's local coordinates, with the existing 54 mm slab used as datum.
    box("Rear limewash and brick lining",(0,4.65,2.085),(13.50,.079,4.04),"Pale refractory brick")
    box("Painted equipment dado",(0,4.594,.66),(13.50,.032,1.21),"Foundry enamel")
    box("Rub rail",(0,4.56,1.29),(13.62,.084,.094),"Petroleum iron")
    for side in (-1,1):
        box("Side ashlar lining",(side*6.68,0,2.08),(.075,8.99,4.03),"Glazed blue brick")
        box("Wall cable tray",(side*6.56,.2,3.24),(.091,8.72,.11),"Petroleum iron")
    for z in (2.62,2.79):
        tube("Exposed compressed air service",(-6.46,4.44,z),(6.48,4.44,z),.042,"Safety enamel")
        for x in (-5.9,-3.1,-.3,2.5,5.4):
            box("Copper stand-off saddle",(x,4.47,z),(.062,.20,.093),"Petroleum iron")
    tube("Distribution downleg",(3.88,4.44,2.63),(3.88,4.44,1.31),.048,"Safety enamel")
    box("Industrial valve body",(3.88,4.40,1.72),(.20,.17,.17),"Petroleum iron")
    tube("E stop handwheel",(3.88,4.27,1.72),(3.88,4.33,1.72),.107,"Safety enamel",sides=20)
    board("Borough works classification","MATERIALS CONTROL","RECOVER / WEIGH / RECORD",2.32,2.29,3.56,
          y=4.51,plaque="Petroleum iron")
    notice(4.73,1.67,"SHIFT TALLY",4.49)
    notice(-3.03,1.93,"SORT DRY STOCK",4.54)
    # Mounted on the existing upgrade counter, behind its interaction marker.
    for i in range(4):
        x=-5.8+i*.27
        box("Open parts tote",(x,4.03,1.13),(.23,.36,.19),"Foundry enamel" if i%2 else "Safety enamel")
        box("Spilled spare washers",(x,3.99,1.232),(.137,.17,.018),"Precast sill")
        box("Tote hand slot",(x,3.82,1.16),(.105,.034,.044),"Carbon recess")
    box("Floor stock rack rear",(2.64,4.421,1.03),(2.24,.17,1.92),"Petroleum iron")
    for x in (1.55,3.73):
        box("Bolted rack upright",(x,4.057,1.029),(.099,.56,1.95),"Safety enamel")
    for tier,z in enumerate((.17,.65,1.16,1.85)):
        box("Galvanized rack shelf",(2.64,4.033,z),(2.24,.64,.086),"Patinated zinc")
        if tier==3:
            continue
        for col in range(5):
            x=1.84+col*.396
            finish_name=("Baled brown paper","Strapped PET flakes","Foundry enamel")[(col+tier)%3]
            box("Recovery sample box",(x,4.055,z+.189),(.32,.48,.289),finish_name,.029)
            box("Paper inventory label",(x,3.808,z+.204),(.147,.022,.09),"Paper posted notices")
    text("Rack stencilling","HOLD FOR SORTING",2.64,3.692,1.845,.11)
    for x in (-5,-1.67,1.67,5):
        box("Box-section ceiling beam",(x,0,3.83),(.22,9.26,.24),"Petroleum iron")
    for x in (-3.75,0,3.75):
        for y in (-2.2,2.25):
            tube("Tray lamp hanger",(x,y,3.96),(x,y,3.65),.024,"Petroleum iron")
            box("Fluorescent enamel tray",(x,y,3.613),(1.28,.27,.11),"Foundry enamel")
            box("Fluorescent diffuser",(x,y,3.551),(1.12,.19,.046),"Frosted lamp glass")


def batch_static():
    # Keep editable source assemblies. Export one mesh per finish and zone.
    depsgraph=bpy.context.evaluated_depsgraph_get()
    meshes={}
    for source in [o for o in bpy.context.scene.objects if o.type in {"MESH","FONT"}]:
        evaluated=source.evaluated_get(depsgraph)
        mesh=evaluated.to_mesh()
        if len(mesh.vertices)==0:
            evaluated.to_mesh_clear()
            continue
        matrix=source.matrix_world.copy()
        zone="assembly"
        if abs(source.location.x)>5 or source.location.y>2.2:
            zone="end and flank" if source.location.y<5.6 else "upper and rear"
        for polygon in mesh.polygons:
            material=mesh.materials[polygon.material_index]
            key=(zone,material.name)
            vertices,faces,uvs,smooth=meshes.setdefault(key,([],[],[],[]))
            face=[]
            for loop in polygon.loop_indices:
                face.append(len(vertices))
                vertices.append(matrix@mesh.vertices[mesh.loops[loop].vertex_index].co)
                uvs.append(tuple(mesh.uv_layers.active.data[loop].uv) if mesh.uv_layers.active else (0,0))
            faces.append(tuple(face))
            smooth.append(polygon.use_smooth)
        evaluated.to_mesh_clear()
    bpy.ops.object.select_all(action="DESELECT")
    for (zone,name),(vertices,faces,uvs,smooth) in meshes.items():
        mesh=bpy.data.meshes.new(f"{zone} - {name}")
        mesh.from_pydata(vertices,[],faces)
        obj=bpy.data.objects.new(mesh.name,mesh)
        bpy.context.collection.objects.link(obj)
        mesh.materials.append(bpy.data.materials[name])
        layer=mesh.uv_layers.new()
        for polygon,value in zip(mesh.polygons,smooth):
            polygon.use_smooth=value
        for loop in mesh.loops:
            layer.data[loop.index].uv=uvs[loop.vertex_index]
        obj.select_set(True)


def clear():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)


def export(key):
    source=ROOT/"assets"/"source"/"shift_zero"
    runtime=ROOT/"assets"/"models"/"shift_zero"
    for folder in (source,runtime):
        folder.mkdir(parents=True,exist_ok=True)
    bpy.context.scene.unit_settings.system="METRIC"
    bpy.context.scene.unit_settings.length_unit="METERS"
    bpy.context.scene["credit"]="Original NoWaste project art. No external model, textures or typography."
    bpy.context.preferences.filepaths.save_version=0
    # Shared textures are referenced only by the assemblies that use them.
    bpy.ops.outliner.orphans_purge(do_local_ids=True, do_linked_ids=False, do_recursive=False)
    bpy.ops.wm.save_as_mainfile(filepath=str(source/f"{key}.blend"))
    batch_static()
    bpy.ops.export_scene.gltf(filepath=str(runtime/f"{key}.glb"),export_format="GLB",use_selection=True,
                              export_apply=True,export_yup=True,export_lights=False)
    print("SHIFT_ZERO_EXPORT",key,flush=True)


def run():
    args = sys.argv[sys.argv.index("--")+1:]
    for key, build in {
        "recovery_works": lambda: facade("West recovery works","SHIFT ZERO RECOVERY","MATERIAL RECEIVING / WEST BAY 04",12,"Kiln brick",service=True),
        "municipal_print": lambda: facade("Municipal print works","BOROUGH PRINT WORKS","PERMITS / CIRCULARS / COLLECTION TAGS",13.8,"Pale refractory brick",alternate=True),
        "meter_exchange": lambda: facade("Meter exchange","METER EXCHANGE","TARIFF DISPUTES / QUEUE INSIDE",12,"Glazed blue brick",alternate=True),
        "second_shift_upper": lambda: facade("Second Shift occupied lofts","SECOND SHIFT CO-OPERATIVE","LOFTS / REPAIR / NIGHT WINDOW",13.8,"Kiln brick",base=5.21),
        "annex_upper": lambda: facade("NoTrash intake upper floor","NOTRASH CLAIMS ANNEX","ALL COMPLAINTS MUST BE SORTED",11.8,"Pale refractory brick",base=5.58,alternate=True),
        "baled_stock": yard,
        "hub_workshop_fitout": workshop,
        "cast_street_lamp": lamp,
        "cast_bench": bench,
        "street_pear": tree,
    }.items():
        if len(args)>1 and key not in args[1:]:
            continue
        clear()
        M.clear()
        materials()
        build()
        export(key)
        # The next assembly receives fresh material datablocks.
        clear()
        bpy.ops.outliner.orphans_purge(do_recursive=True)


if __name__ == "__main__":
    run()
