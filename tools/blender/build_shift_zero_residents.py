"""Three original Shift Zero residents with editable skeletons and in-place motion."""
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector

ROOT = Path(sys.argv[sys.argv.index("--")+1]).resolve()
M = {}
Z = Vector((0,0,1))
CAST = {
    "mara_shift_worker": ("Mara / shift fitter", 1.78, .97, "925F46", "35656C", "293943", "D28B43", "work"),
    "soren_borough_clerk": ("Soren / print clerk", 1.85, 1.04, "BC8B69", "594745", "39474E", "DEBD79", "clerk"),
    "iman_courier": ("Iman / bike courier", 1.67, .91, "764B3C", "A45C3B", "323741", "6FA0A0", "courier"),
}


def clear():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    bpy.ops.outliner.orphans_purge(do_recursive=True)
    M.clear()


def paint(name, value, rough=.67, metallic=0):
    values=[int(value[i:i+2],16)/255 for i in (0,2,4)]
    c=tuple(v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in values)
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*c,1)
    m.use_nodes=True
    p=m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value=(*c,1)
    p.inputs["Roughness"].default_value=rough
    p.inputs["Metallic"].default_value=metallic
    M[name]=m


def surface(name, point, scale, mat, bone):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,location=point)
    obj=bpy.context.object
    obj.name=name
    obj.scale=scale
    obj.data.materials.append(M[mat])
    for p in obj.data.polygons:
        p.use_smooth=True
    obj["bone"]=bone
    return obj


def block(name, point, size, mat, bone, bevel=.012):
    bpy.ops.mesh.primitive_cube_add(size=1,location=point)
    obj=bpy.context.object
    obj.name=name
    for v in obj.data.vertices:
        v.co=tuple(v.co[i]*size[i] for i in range(3))
    obj.data.materials.append(M[mat])
    mod=obj.modifiers.new("Rounded edge","BEVEL")
    mod.width=bevel
    mod.segments=3
    mod=obj.modifiers.new("Plane normals","WEIGHTED_NORMAL")
    mod.keep_sharp=True
    obj["bone"]=bone
    return obj


def loft(name, axis_start, axis_end, profiles, mat, bone, slices=16):
    start,end=Vector(axis_start),Vector(axis_end)
    direction=(end-start).normalized()
    x_axis=Vector((1,0,0))-direction*direction.x
    x_axis.normalize()
    y_axis=direction.cross(x_axis)
    verts,faces=[],[]
    for frac, width, depth, offset in profiles:
        center=start+(end-start)*frac+y_axis*offset
        for i in range(slices):
            a=math.tau*i/slices
            verts.append(center + width*math.cos(a)*x_axis + depth*math.sin(a)*y_axis)
    for r in range(len(profiles)-1):
        for i in range(slices):
            j=(i+1)%slices
            k=r*slices
            faces.append((k+i,k+j,k+j+slices,k+i+slices))
    faces.extend((tuple(reversed(range(slices))),tuple(range(len(verts)-slices,len(verts)))))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(M[mat])
    for p in mesh.polygons:
        p.use_smooth=True
    obj["bone"]=bone


def skinned_limb(name, start, joint, end, profiles, material, upper, lower):
    start,joint,end=map(Vector,(start,joint,end))
    vertices,faces=[],[]
    weights=[]
    sides=20
    for t,width,depth,offset in profiles:
        center=start.lerp(joint,t*2) if t<.5 else joint.lerp(end,(t-.5)*2)
        center.y+=offset
        blend=max(0,min(1,(t-.408)/.184))
        blend=blend*blend*(3-2*blend)
        for i in range(sides):
            a=math.tau*i/sides
            vertices.append(center+Vector((math.cos(a)*width,math.sin(a)*depth,0)))
            weights.append(blend)
    for row in range(len(profiles)-1):
        for i in range(sides):
            k=row*sides
            j=(i+1)%sides
            faces.append((k+i+sides,k+j+sides,k+j,k+i))
    faces.extend((tuple(range(sides)),tuple(reversed(range(len(vertices)-sides,len(vertices))))))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(vertices,[],faces)
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(M[material])
    for p in mesh.polygons:
        p.use_smooth=True
    a=obj.vertex_groups.new(name=upper)
    b=obj.vertex_groups.new(name=lower)
    for i,blend in enumerate(weights):
        if blend<1:
            a.add([i],1-blend,"REPLACE")
        if blend>0:
            b.add([i],blend,"REPLACE")


def build_mesh(height, width, flavor):
    f=height/1.78
    w=width
    hip,knee,ankle,shoulder,elbow,wrist=(v*f for v in (.925,.515,.112,1.443,1.183,.942))
    loft("Utility jacket", (0,0,.875*f),(0,0,1.465*f),
         [(0,.152*w,.104,0),(.16,.166*w,.106,0),(.44,.151*w,.096,0),
          (.72,.193*w,.114,0),(.91,.191*w,.094,0),(1,.103*w,.080,0)],"jacket","Torso")
    loft("Hip gusset",(0,0,hip-.116),(0,0,hip+.087),[(0,.145*w,.085,0),(.50,.164*w,.108,0),(1,.154*w,.098,0)],"trouser","Root")
    block("Front closure",(0,-.110,1.160*f),(.021,.014,.46*f),"detail","Torso",.004)
    block("Contractor chest mark",(-.093*w,-.112,1.344*f),(.086,.018,.047),"accent","Torso",.007)
    for s in [-1,1]:
        block("Top-stitched welt pocket",(.106*w*s,-.087,1.057*f),(.055,.026,.078),"detail","Torso",.009)
    surface("Neck",(0,0,1.478*f),(.057,.055,.093*f),"skin","Head")
    loft("Face and cranial silhouette",(0,0,1.481*f),(0,0,1.758*f),
         [(0,.025,.029,-.012),(.16,.074,.067,-.019),(.34,.089,.082,-.009),
          (.65,.089,.083,.004),(.87,.071,.067,.001),(1,.030,.039,.009)],"skin","Head",28)
    surface("Bridge of nose",(0,-.078,1.604*f),(.024,.025,.036),"skin","Head")
    surface("Nose tip",(0,-.099,1.585*f),(.027,.018,.017),"skin","Head")
    surface("Upper lip",(0,-.082,1.548*f),(.042,.014,.010),"lip","Head")
    surface("Lower lip",(0,-.080,1.540*f),(.035,.012,.006),"skin","Head")
    for s in [-1,1]:
        surface("Outer ear",(.082*s,.003,1.597*f),(.018,.026,.037),"skin","Head")
        surface("Eye socket",(.041*s,-.074,1.631*f),(.030,.014,.017),"lip","Head")
        surface("Eyes",(.041*s,-.084,1.630*f),(.017,.007,.008),"cream","Head")
        surface("Iris",(.042*s,-.091,1.632*f),(.007,.003,.007),"dark","Head")
        surface("Brow",(.043*s,-.079,1.653*f),(.026,.014,.0075),"hair","Head")
    if flavor=="work":
        surface("Fabric beanie crown",(0,.003,1.730*f),(.095,.095,.054),"accent","Head")
        loft("Folded beanie rib",(0,0,1.681*f),(0,0,1.717*f),
             [(0,.092,.09,0),(.4,.097,.091,0),(1,.092,.091,0)],"accent","Head",32)
        for x in (-1,1):
            block("Hi-vis shoulder tape",(x*.142*w,-.071,1.400*f),(.060,.067,.079),"cream","Torso")
    elif flavor=="clerk":
        surface("Hair brushed to side",(-.021,.027,1.728*f),(.092,.087,.049),"hair","Head")
        surface("Side fringe",(-.062,-.043,1.704*f),(.039,.050,.038),"hair","Head")
        for x in (-1,1):
            for z in (1.619,1.647):
                block("Glasses rim",(.041*x,-.100,z*f),(.057,.012,.009),"dark","Head",.002)
            for side in (-.026,.026):
                block("Glasses eye corner",(.041*x+side,-.099,1.634*f),(.009,.010,.030),"dark","Head",.002)
        block("Glasses bridge",(0,-.104,1.640*f),(.033,.008,.007),"dark","Head",.002)
        block("Print clerk body satchel",(.178,.055,1.094*f),(.127,.135,.244),"accent","Torso",.020)
        strap=block("Canvas satchel strap",(0,-.118,1.255*f),(.032,.016,.42),"detail","Torso",.004)
        strap.rotation_euler.y=-.72
    else:
        surface("Shaved hair silhouette",(0,.028,1.706*f),(.084,.071,.064),"hair","Head")
        surface("Ear-length twist",(-.049,.068,1.665*f),(.042,.041,.064),"hair","Head")
        surface("Twist knot",(0,.112,1.669*f),(.047,.048,.043),"hair","Head")
        block("Courier's soft rucksack",(0,.158,1.240*f),(.258,.167,.388),"accent","Torso",.054)
        block("Rolled flap",(0,.220,1.374*f),(.232,.104,.087),"detail","Torso",.024)
    for sign,suffix in [(-1,".L"),(1,".R")]:
        leg_x=.086*w*sign
        shoulder_x=.169*w*sign
        elbow_x=.225*w*sign
        wrist_x=.243*w*sign
        skinned_limb("Continuous trouser leg"+suffix,(leg_x,0,hip),(leg_x,0,knee),(leg_x,0,ankle),
            [(-.10,.063,.067,0),(-.015,.085,.090,0),(.12,.083,.086,0),(.30,.069,.073,.003),
             (.42,.059,.062,.001),(.50,.057,.058,-.003),(.60,.060,.058,.002),
             (.74,.055,.054,.005),(.92,.044,.043,0),(1.025,.042,.047,0)],"trouser","Thigh"+suffix,"Shin"+suffix)
        block("Molded outsole"+suffix,(leg_x,-.058,.021*f),(.123,.231,.040*f),"dark","Foot"+suffix,.014)
        surface("Work boot upper"+suffix,(leg_x,-.043,.065*f),(.060,.111,.061*f),"detail","Foot"+suffix)
        for i in range(3):
            block("Laced vamp"+suffix,(leg_x,-.025-i*.019,(.105-i*.006)*f),(.060,.012,.009),"cream","Foot"+suffix,.003)
        skinned_limb("Continuous jacket sleeve"+suffix,(shoulder_x,0,shoulder),(elbow_x,0,elbow),(wrist_x,0,wrist),
            [(-.102,.026,.040,0),(-.071,.049,.060,0),(.02,.068,.074,0),(.15,.066,.067,0),
             (.37,.053,.057,0),(.50,.048,.051,0),(.63,.051,.048,0),(.81,.044,.042,0),
             (.96,.037,.037,0),(1.012,.036,.035,0)],"jacket","UpperArm"+suffix,"Forearm"+suffix)
        surface("Palm"+suffix,(wrist_x,-.003,wrist-.033),(.039,.024,.047),"skin","Hand"+suffix)
        surface("Thumb"+suffix,(wrist_x-.028*sign,-.013,wrist-.028),(.014,.015,.032),"skin","Hand"+suffix)
        for finger in range(4):
            surface("Finger "+str(finger)+suffix,(wrist_x+(finger-1.5)*.015,-.002,wrist-.062),
                    (.010,.013,.023-(.005 if finger==3 else 0)),"skin","Hand"+suffix)


def skeleton(height,width):
    f=height/1.78
    rig_data=bpy.data.armatures.new("Shift Zero resident skeleton")
    rig=bpy.data.objects.new("ResidentRig",rig_data)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active=rig
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    table={
        "Root":((0,0,.925*f),(0,0,1.04*f),None),
        "Torso":((0,0,1.014*f),(0,0,1.46*f),"Root"),
        "Head":((0,0,1.471*f),(0,0,1.73*f),"Torso"),
    }
    for sign,s in [(-1,".L"),(1,".R")]:
        leg_x=.086*width*sign
        arm_x=.169*width*sign
        elbow_x=.225*width*sign
        wrist_x=.243*width*sign
        table.update({
            "Thigh"+s:((leg_x,0,.925*f),(leg_x,0,.515*f),"Root"),
            "Shin"+s:((leg_x,0,.515*f),(leg_x,0,.112*f),"Thigh"+s),
            "Foot"+s:((leg_x,0,.112*f),(leg_x,-.149,.034*f),"Shin"+s),
            "UpperArm"+s:((arm_x,0,1.443*f),(elbow_x,0,1.183*f),"Torso"),
            "Forearm"+s:((elbow_x,0,1.183*f),(wrist_x,0,.942*f),"UpperArm"+s),
            "Hand"+s:((wrist_x,0,.942*f),(wrist_x,-.006,.870*f),"Forearm"+s),
        })
    for name,(head,tail,parent) in table.items():
        bone=rig_data.edit_bones.new(name)
        bone.head=head
        bone.tail=tail
        if parent:
            bone.parent=rig_data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    rig.show_in_front=True
    return rig


def bind(rig):
    for obj in list(bpy.context.scene.objects):
        if obj.type!="MESH":
            continue
        if "bone" in obj:
            group=obj.vertex_groups.new(name=obj["bone"])
            group.add(list(range(len(obj.data.vertices))),1.0,"REPLACE")
        obj.parent=rig
        modifier=obj.modifiers.new("Resident deformation","ARMATURE")
        modifier.object=rig
    for bone in rig.pose.bones:
        bone.rotation_mode="XYZ"


def set_pitch(bones,name,value):
    bone=bones[name]
    axis=bone.bone.matrix_local.to_3x3().inverted()@Vector((1,0,0))
    bone.rotation_euler=axis*value


def rotation(bones,name,angle,axis):
    bone=bones[name]
    local_axis=bone.bone.matrix_local.to_3x3().inverted()@Vector(axis)
    bone.rotation_euler=local_axis*angle


def reach(bones,suffix,ankle_y,ankle_z,hip_drop,scale,foot_pitch=0):
    # Inverse kinematics baked to local rotations. Both foot sections use the same stride domain.
    hip=.925*scale-hip_drop
    thigh=.410*scale
    calf=.403*scale
    down=hip-ankle_z
    dist=min(math.hypot(down,ankle_y),thigh+calf-.0005)
    center=math.atan2(ankle_y,down)
    upper=center-math.acos(max(-1,min(1,(thigh*thigh+dist*dist-calf*calf)/(2*thigh*dist))))
    lower=math.pi-math.acos(max(-1,min(1,(thigh*thigh+calf*calf-dist*dist)/(2*thigh*calf))))
    set_pitch(bones,"Thigh"+suffix,upper)
    set_pitch(bones,"Shin"+suffix,lower)
    set_pitch(bones,"Foot"+suffix,foot_pitch-(upper+lower))


def cycle(rig, animation, frames, height, role):
    scene=bpy.context.scene
    scene.frame_set(1)
    rig.animation_data_create()
    rig.animation_data.action=None
    bones=rig.pose.bones
    f=height/1.78
    for frame in range(frames+1):
        t=frame/frames
        a=math.tau*t
        walk=animation=="Walk"
        for bone in bones:
            bone.location=(0,0,0)
            bone.rotation_euler=(0,0,0)
        drop=(.046-.016*math.cos(2*a))*f if walk else (.019+.006*math.cos(a))*f
        bones["Root"].location=bones["Root"].bone.matrix_local.to_3x3().inverted()@(-drop*Z)
        rotation(bones,"Torso",(.044*math.sin(a) if walk else .019*math.sin(a)),(0,0,1))
        rotation(bones,"Head",(-.037*math.sin(a) if walk else .061*math.sin(a)),(0,0,1))
        for offset,s in enumerate((".L",".R")):
            phase=(t+offset*.5)%1
            if walk:
                stance=.61
                half=(.256 if role=="work" else .235 if role=="clerk" else .268)*f
                if phase<stance:
                    forward=-half+2*half*phase/stance
                    lift=0.0
                    pitch=.055*math.sin(math.pi*phase/stance)**4
                else:
                    q=(phase-stance)/(1-stance)
                    eased=q*q*(3-2*q)
                    forward=half-2*half*eased
                    lift=.108*f*math.sin(math.pi*q)**1.3
                    pitch=.24*math.sin(math.tau*q)
                reach(bones,s,forward,.112*f+lift,drop,f,pitch)
                set_pitch(bones,"UpperArm"+s,-.275*math.cos(math.tau*phase))
                set_pitch(bones,"Forearm"+s,-.21-.155*max(0,math.cos(math.tau*phase)))
                set_pitch(bones,"Hand"+s,.048*math.sin(math.tau*phase))
            else:
                reach(bones,s,(-.025 if offset else .024)*f,.112*f,drop,f)
                set_pitch(bones,"UpperArm"+s,.025*math.sin(a+offset))
                set_pitch(bones,"Forearm"+s,-.14-.037*math.sin(a+offset*1.4))
        for b in bones:
            b.keyframe_insert("location",frame=frame+1,group=b.name)
            b.keyframe_insert("rotation_euler",frame=frame+1,group=b.name)
    action=rig.animation_data.action
    action.name=animation
    rig.animation_data.action=None
    track=rig.animation_data.nla_tracks.new()
    track.name=animation
    track.strips.new(animation,1,action)
    track.mute=True


def export(key, profile):
    label,h,w,skin,jacket,trousers,accent,role=profile
    for name,shade in {
        "skin":skin,"jacket":jacket,"trouser":trousers,"accent":accent,"detail":"414343",
        "dark":"292B2D","hair":"302622","cream":"DCD2B9","lip":"744D40"
    }.items():
        paint(name,shade)
    build_mesh(h,w,role)
    rig=skeleton(h,w)
    bind(rig)
    cycle(rig,"Idle",96,h,role)
    cycle(rig,"Walk",28 if role=="work" else 30 if role=="clerk" else 26,h,role)
    bpy.context.scene.render.fps=30
    bpy.context.scene.frame_set(1)
    bpy.context.scene["credit"]="Original NoWaste art and animated pose data. Portrait and rig created for Shift Zero."
    bpy.context.scene["resident"]=label
    bpy.context.scene.unit_settings.system="METRIC"
    bpy.context.preferences.filepaths.save_version=0
    source=ROOT/"assets"/"source"/"shift_zero"
    runtime=ROOT/"assets"/"models"/"shift_zero"
    for folder in (source,runtime):
        folder.mkdir(parents=True,exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(source/f"{key}.blend"))
    # The artist opens the .blend in a clean rest pose. Export isolates NLA tracks.
    for track in rig.animation_data.nla_tracks:
        track.mute=False
    bpy.ops.export_scene.gltf(filepath=str(runtime/f"{key}.glb"),export_format="GLB",
                              export_yup=True,export_animation_mode="NLA_TRACKS",
                              export_force_sampling=True,export_skins=True,export_optimize_animation_size=True)
    print("SHIFT_ZERO_RESIDENT_EXPORT",key,flush=True)


if __name__=="__main__":
    for key,profile in CAST.items():
        clear()
        export(key,profile)
