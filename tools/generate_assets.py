"""Original deterministic asset workshop for Endless Survival.

Run from any directory:
  blender --background --factory-startup --python tools/generate_assets.py
Requires Blender 4.3.x; generated GLBs and PBR PNGs are committed, so players and
normal game developers do not need Blender. No downloaded source artwork.
"""
from pathlib import Path
import bpy
import math
import random
import json
import hashlib
import numpy as np
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
MODELS = ROOT / 'assets' / 'models'
TEXTURES = ROOT / 'assets' / 'textures'
SEED = 73019
rng = random.Random(SEED)
MODELS.mkdir(parents=True, exist_ok=True)
TEXTURES.mkdir(parents=True, exist_ok=True)
manifest = {'schema_version': 1, 'seed': SEED, 'generator': 'tools/generate_assets.py',
            'generator_runtime': 'Blender 4.3.2', 'units': 'meters',
            'coordinates': 'glTF Y-up, character forward -Z, origin at ground',
            'provenance': 'Original procedural geometry and textures created for Endless Survival; no third-party artwork.',
            'status': 'Provisional benchmark assets; requires rendered art-direction review. Not hero-asset approval.',
            'assets': []}


def clean():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    for col in list(bpy.data.collections):
        if col.name != 'Collection' and col.users == 0:
            bpy.data.collections.remove(col)


def image_file(name, rgb):
    h, w, _ = rgb.shape
    im = bpy.data.images.new(name, width=w, height=h, alpha=False)
    rgba = np.concatenate((np.clip(rgb, 0, 1), np.ones((h, w, 1), dtype=np.float32)), axis=2)
    im.pixels.foreach_set(rgba.astype(np.float32).ravel())
    im.filepath_raw = str(TEXTURES / (name + '.png'))
    im.file_format = 'PNG'
    im.save()
    return im


def make_material(name, color, kind='stone', roughness=.84, metal=0.0):
    n = 512
    y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n
    nr = np.random.default_rng(SEED + sum(ord(c) for c in name))
    noise = nr.random((n, n), dtype=np.float32) - .5
    broad = (np.sin(x*31.4 + np.sin(y*18.85))*np.cos(y*25.13) + np.sin(x*12.56-y*18.85)) * .08
    grain = broad + noise*.13
    if kind == 'wood':
        grain += np.sin(y*615 + np.sin(x*25)*6) * .035 + np.sin(y*1634 + np.sin(x*15)*13)*.018
        grain -= np.maximum(0, np.sin(y*324+np.sin(x*50)*2)-.93)*.95
        knots = np.sqrt(((x-.36)*.6)**2+((y-.65)*2)**2)
        grain += np.sin(knots*460) * np.exp(-knots*17) * .08
    elif kind == 'metal':
        oxidation = np.clip((np.sin(x*37+np.sin(y*13))*np.cos(y*29) + broad*4 + noise*2 - .3), 0, 1)
        grain *= .5
    elif kind == 'cloth':
        grain = broad*.25 + noise*.05 + (np.sin(x*math.pi*n) + np.sin(y*math.pi*n))*.015
    elif kind == 'stone':
        grain += np.sin(y*120 + np.sin(x*20)*5)*.035
        grain -= np.maximum(0, np.sin(y*86+np.sin(x*16)*3)-.93)*.6
    rgb = np.zeros((n,n,3), dtype=np.float32)
    for c in range(3): rgb[:,:,c] = color[c] * (1+grain)
    if kind == 'metal':
        rust = np.array([.32,.14,.065])
        rgb = rgb*(1-oxidation[:,:,None]*.72)+rust*oxidation[:,:,None]*.72
    albedo = image_file(name+'_albedo', rgb)
    height = grain*.14
    gy,gx = np.gradient(height)
    normals=np.dstack((-gx*18,-gy*18,np.ones_like(gx)))
    normals /= np.linalg.norm(normals,axis=2)[:,:,None]
    normal = image_file(name+'_normal',normals*.5+.5)
    rough = np.repeat(np.clip(roughness+grain*.18, .25,1)[:,:,None],3,axis=2)
    rough_img=image_file(name+'_roughness',rough)
    mat=bpy.data.materials.new(name)
    mat.use_nodes=True
    bsdf=mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value=(*color,1)
    bsdf.inputs['Roughness'].default_value=roughness
    bsdf.inputs['Metallic'].default_value=metal
    tex=mat.node_tree.nodes.new('ShaderNodeTexImage'); tex.image=albedo
    mat.node_tree.links.new(tex.outputs['Color'],bsdf.inputs['Base Color'])
    rtex=mat.node_tree.nodes.new('ShaderNodeTexImage'); rtex.image=rough_img; rough_img.colorspace_settings.name='Non-Color'
    mat.node_tree.links.new(rtex.outputs['Color'],bsdf.inputs['Roughness'])
    ntex=mat.node_tree.nodes.new('ShaderNodeTexImage'); ntex.image=normal; normal.colorspace_settings.name='Non-Color'
    nmap=mat.node_tree.nodes.new('ShaderNodeNormalMap'); nmap.inputs['Strength'].default_value=.3
    mat.node_tree.links.new(ntex.outputs['Color'],nmap.inputs['Color']); mat.node_tree.links.new(nmap.outputs['Normal'],bsdf.inputs['Normal'])
    return mat


def plain(name, color, rough=.8, metallic=0):
    mat=bpy.data.materials.new(name); mat.use_nodes=True
    bsdf=mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value=(*color,1)
    bsdf.inputs['Roughness'].default_value=rough
    bsdf.inputs['Metallic'].default_value=metallic
    return mat


clean()
wood=make_material('waterlogged_ash',(.135,.117,.087),'wood')
wood_light=make_material('split_heartwood',(.255,.211,.139),'wood',.9)
stone=make_material('chalk_limestone',(.36,.37,.33),'stone',.95)
rockmat=make_material('basalt_lamination',(.185,.216,.205),'stone',.92)
iron=make_material('oxidized_iron',(.18,.19,.172),'metal',.67,.58)
roofmat=make_material('weathered_zinc',(.23,.26,.25),'metal',.7,.6)
coat=make_material('waxed_canvas',(.105,.13,.128),'cloth',.65)
leather=make_material('tanned_leather',(.16,.10,.057),'cloth',.79)
rust=plain('oxide_red',(.29,.095,.04),.87)
black=plain('tar_and_recesses',(.025,.033,.031),.86)
chalk=plain('instrument_ivory',(.62,.62,.49),.73)
reedmat=plain('winter_reed',(.33,.29,.16),.97)
skin=plain('surveyor_skin',(.38,.247,.158),.85)
cloth_pants=plain('wool_trousers',(.087,.095,.089),.94)
all_materials=[wood,wood_light,stone,rockmat,iron,roofmat,coat,leather,rust,black,chalk,reedmat,skin,cloth_pants]


def set_mat(obj, mat):
    obj.data.materials.append(mat)
    return obj


def bevel(obj, width=.03, segments=2):
    if width<=0:return
    mod=obj.modifiers.new('Light-catching worn edges','BEVEL');mod.width=width;mod.segments=segments
    mod.affect='EDGES'
    bpy.context.view_layer.objects.active=obj
    bpy.ops.object.modifier_apply(modifier=mod.name)
    for p in obj.data.polygons:p.use_smooth=False
    # Weighted normals retain broad manufactured planes while bevels catch light.
    mod=obj.modifiers.new('Weighted corner normals','WEIGHTED_NORMAL');mod.keep_sharp=True;mod.weight=40
    try:bpy.ops.object.modifier_apply(modifier=mod.name)
    except RuntimeError:pass


def box(name, loc, scale, mat, edge=.025, rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc,rotation=rot)
    ob=bpy.context.object;ob.name=name;ob.dimensions=scale
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    set_mat(ob,mat);bevel(ob,edge)
    return ob


def cyl(name,loc,radius,depth,mat,vertices=12,rot=(0,0,0),edge=.01):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=radius,depth=depth,location=loc,rotation=rot)
    ob=bpy.context.object;ob.name=name;set_mat(ob,mat);bevel(ob,edge)
    return ob


def ellipsoid(name,loc,scale,mat,segments=16,rings=8):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments,ring_count=rings,radius=1,location=loc)
    ob=bpy.context.object;ob.name=name;ob.scale=scale
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    set_mat(ob,mat)
    for p in ob.data.polygons:p.use_smooth=True
    return ob


def beam(name,a,b,width,mat,depth=None):
    a,b=Vector(a),Vector(b);d=b-a
    ob=box(name,(a+b)*.5,(width,depth or width,d.length),mat,min(width*.12,.025))
    ob.rotation_euler=d.to_track_quat('Z','Y').to_euler()
    return ob


def tube(name,points,radius,mat,resolution=1):
    curve=bpy.data.curves.new(name,'CURVE');curve.dimensions='3D';curve.resolution_u=resolution
    curve.bevel_depth=radius;curve.bevel_resolution=1;curve.resolution_u=1
    spline=curve.splines.new('POLY');spline.points.add(len(points)-1)
    for p,co in zip(spline.points,points):p.co=(*co,1)
    ob=bpy.data.objects.new(name,curve);bpy.context.collection.objects.link(ob);ob.data.materials.append(mat)
    bpy.context.view_layer.objects.active=ob;ob.select_set(True)
    bpy.ops.object.convert(target='MESH');ob.select_set(False)
    return ob


def mesh_obj(name,verts,faces,mat):
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
    ob=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(ob);set_mat(ob,mat)
    bpy.context.view_layer.objects.active=ob;ob.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=.02);bpy.ops.object.mode_set(mode='OBJECT');ob.select_set(False)
    return ob


def bolt(loc,r=.024):
    return cyl('Forged fastener',loc,r,.024,iron,8,edge=.003)


def export_asset(name,notes,join=True):
    objs=[o for o in bpy.context.scene.objects if o.type in ('MESH','ARMATURE')]
    if join:
        bpy.ops.object.select_all(action='DESELECT')
        meshes=[o for o in objs if o.type=='MESH']
        for o in meshes:o.select_set(True)
        bpy.context.view_layer.objects.active=meshes[0]
        bpy.ops.object.join();ob=bpy.context.object;ob.name=name
        # Clear unused duplicate material slots: joining preserves a single slot per material.
        bpy.context.scene.cursor.location=(0,0,0);bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
        objs=[ob]
    mins=[float('inf')]*3;maxs=[float('-inf')]*3;tris=0;mats=set();vertices=0
    for o in objs:
        if o.type!='MESH':continue
        o.data.calc_loop_triangles();tris+=len(o.data.loop_triangles);vertices+=len(o.data.vertices)
        for c in o.bound_box:
            p=o.matrix_world@Vector(c)
            for i in range(3):mins[i]=min(mins[i],p[i]);maxs[i]=max(maxs[i],p[i])
        for m in o.data.materials:
            if m:mats.add(m.name)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:o.select_set(True)
    kwargs={'filepath':str(MODELS/(name+'.glb')),'export_format':'GLB','use_selection':True,
            'export_yup':True,'export_animations':True,'export_apply':False,'export_cameras':False,'export_lights':False}
    bpy.ops.export_scene.gltf(**kwargs)
    path=MODELS/(name+'.glb')
    # Blender coordinates X,Y,Z to glTF X,Z,-Y.
    bmin=[mins[0],mins[2],-maxs[1]];bmax=[maxs[0],maxs[2],-mins[1]]
    manifest['assets'].append({'id':name,'path':str(path.relative_to(ROOT)),
        'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'bytes':path.stat().st_size,
        'triangles':tris,'vertices':vertices,'materials':sorted(mats),'material_count':len(mats),
        'bounds_min_m':[round(v,4) for v in bmin], 'bounds_max_m':[round(v,4) for v in bmax],
        'notes':notes,'quality_status':'benchmark-provisional'})
    print('ASSET_EXPORTED',name,tris,len(mats),flush=True)
    clean()


# ---------------------------------------------------------------------------
# Gauge house: a legible building assembled from weathered structural members.
# ---------------------------------------------------------------------------
for x in np.arange(-2.85,3.0,.62):
    for y in (-1.9,1.9):
        box('Salt-spalled plinth',(x,y,.22),(.59,.43,.44+rng.uniform(-.025,.025)),stone,.035,rot=(0,0,rng.uniform(-.01,.01)))
for y in np.arange(-1.5,1.7,.56):
    for x in (-2.95,2.95):box('Side plinth',(x,y,.22),(.38,.52,.44),stone,.035)
for x in np.arange(-2.85,2.9,.285):box('Floor board',(x,0,.47),(.27,4.02,.15),wood_light,.014)
for x in (-2.9,2.9):
    for y in (-1.9,1.9):box('Corner timber',(x,y,1.64),(.22,.22,2.38),wood,.026)
for z in (.6,2.65):
    for y in (-1.9,1.9):box('Long sill',(0,y,z),(6.0,.18,.17),wood,.02)
    for x in (-2.9,2.9):box('Gable sill',(x,0,z),(.18,4,.17),wood,.02)
# Back wall, board gaps are physical rather than painted lines.
for x in np.arange(-2.72,2.8,.265):
    box('Back vertical board',(x,-1.91,1.62),(.248,.095,2.0-rng.uniform(0,.05)),wood,.012)
# Side walls with asymmetric patched shutter opening.
for x in (-2.91,2.91):
    for y in np.arange(-1.7,1.8,.27):
        if x<0 and -.55<y<.65:
            box('Under side window',(x,y,.88),(.095,.25,.65),wood,.012)
            box('Above side window',(x,y,2.4),(.095,.25,.5),wood,.012)
        else:box('Side vertical board',(x,y,1.64),(.095,.25,2.03-rng.uniform(0,.06)),wood,.012)
# Front has door right of center and small barred window to left.
for x in np.arange(-2.72,2.8,.27):
    if .4<x<1.52:continue
    if -1.9<x<-.65:
        box('Below front window',(x,1.91,.9),(.25,.1,.68),wood,.012)
        box('Above front window',(x,1.91,2.42),(.25,.1,.48),wood,.012)
    else:box('Front board',(x,1.91,1.63),(.25,.1,2.04),wood,.012)
# Interior darkness visible through opening, old door swings slightly outward.
box('Dark entrance',(1,1.91,1.46),(1.1,.07,1.9),black,.0)
for x in (.39,1.57):box('Door jamb',(x,2.0,1.51),(.15,.2,2.07),wood_light,.02)
box('Door lintel',(.98,2,2.58),(1.37,.2,.19),wood_light,.02)
for x in np.arange(.5,1.5,.17):box('Door slat',(x,2.02,1.42),(.16,.055,1.8),wood,.01,rot=(0,0,-.02))
for z in (.7,2.05):box('Door iron strap',(.98,2.067,z),(.96,.03,.055),iron,.009)
cyl('Door latch',(1.36,2.105,1.4),.039,.03,iron,12,rot=(math.pi/2,0,0),edge=.006)
box('Window darkness',(-1.28,1.93,1.76),(1.3,.04,1),black,.01)
for x in (-1.98,-.58):box('Window stile',(x,2.0,1.76),(.12,.18,1.18),wood_light,.02)
for z in (1.2,2.3):box('Window crossbar',(-1.28,2,z),(1.5,.2,.11),wood_light,.02)
for x in (-1.65,-1.28,-.91):box('Window iron bar',(x,2.045,1.76),(.025,.035,1.02),iron,.006)
# Slanted shutters and diagonal repair timbers.
for x in (-2.28,-2.07):box('Hanging shutter slat',(x,2.05,1.7),(.18,.05,.94),wood,.01,rot=(0,.05,-.09))
beam('Front storm brace',(-2.78,2.04,.62),(-2.12,2.04,2.52),.12,wood_light)
beam('Side storm brace',(2.99,-1.72,.65),(2.99,1.73,2.48),.12,wood_light)
# Front porch and worn steps.
for y in (2.15,2.45,2.75):box('Porch deck',(1,y,.44),(2.1,.28,.12),wood_light,.018)
for x in (.15,1.85):box('Porch pier',(x,2.62,.2),(.22,.22,.4),stone,.04)
for i in range(3):box('Stone entrance step',(1,2.92+i*.25,.36-i*.10),(1.46,.32,.17),stone,.035)
# Full pitch, individual sheet joints and corrugated seams catch grazing light.
roof_angle=math.atan2(1.1,2.2)
for side in (-1,1):
    for x in np.arange(-3.13,3.2,.54):
        y=side*1.1
        box('Patched zinc roof',(x,y,3.23),(.52,2.54,.065),roofmat,.012,rot=(-side*roof_angle,0,0))
        for yy in (.25,.8,1.35,1.9):
            zz=3.78-yy*.5
            box('Standing roof seam',(x-.25,side*yy,zz),(.025,.48,.025),iron,.006,rot=(-side*roof_angle,0,0))
    beam('Eave fascia',(-3.32,side*2.3,2.62),(3.32,side*2.3,2.62),.15,wood)
beam('Ridge cap',(-3.3,0,3.82),(3.3,0,3.82),.11,iron)
for x in (-3.02,3.02):
    beam('Roof end rake',(x,-2.28,2.62),(x,0,3.8),.13,wood)
    beam('Roof end rake',(x,2.28,2.62),(x,0,3.8),.13,wood)
    mesh_obj('Boarded gable',[(x,-1.9,2.65),(x,1.9,2.65),(x,0,3.65)],[(0,1,2)],wood)
# Chimney, vent, downpipe, hanging number plate and datum gauge.
box('Chimney collar',(-1.8,-.65,3.51),(.5,.5,.25),iron,.025)
box('Chimney shaft',(-1.8,-.65,3.99),(.31,.32,1.0),iron,.02)
box('Chimney cap',(-1.8,-.65,4.51),(.48,.47,.07),iron,.025)
tube('Broken rainpipe',[(2.8,2.34,2.65),(2.8,2.34,.7),(2.96,2.6,.6)],.045,iron)
box('Datum staff backing',(-2.58,2.08,1.48),(.17,.05,1.66),chalk,.008)
for i in range(15):box('Datum graduation',(-2.58+(0.025 if i%5 else 0),2.115,.74+i*.105),(.12 if i%5==0 else .075,.008,.016),black,.001)
box('Station registry plate',(0,2.065,2.37),(.48,.025,.22),iron,.018)
# Cut-metal IX registry mark identifies Witness Nine without tiny text.
box('Station numeral I',(-.12,2.09,2.37),(.022,.009,.13),chalk,.003)
beam('Station numeral X',(0,2.09,2.305),(.12,2.09,2.435),.018,chalk,.009)
beam('Station numeral X',(.12,2.09,2.305),(0,2.09,2.435),.018,chalk,.009)
for z in (.68,2.46):
    for x in (-2.9,2.9):cyl('Exposed iron pin',(x,2.025,z),.035,.04,iron,8,rot=(math.pi/2,0,0),edge=.006)
# Leaning repair stock under eaves.
for i in range(4):box('Stored repair board',(3.13+i*.045,-1+i*.22,1.17),(.085,.15,1.9),wood_light,.01,rot=(0,-.13,0))
export_asset('gauge_house','Weathered 6×4m gauge house. Front faces -Z. Includes fixed closed door; decorative interior is not navigable. Roof height 3.9m, chimney 4.55m.')

# ---------------------------------------------------------------------------
# Sounding mast and mechanical pressure instrument.
# ---------------------------------------------------------------------------
for x in (-.72,.72):
    for y in (-.72,.72):
        box('Mast footing',(x,y,.12),(.48,.48,.24),stone,.045)
        beam('Tapered iron leg',(x,y,.24),(x*.32,y*.32,3.95),.095,iron)
for z,width in ((.6,.64),(1.5,.5),(2.4,.38),(3.3,.28)):
    for s in (-1,1):
        beam('Mast cross tie',(-width,s*width,z),(width,s*width,z),.065,iron)
        beam('Mast cross tie',(s*width,-width,z),(s*width,width,z),.065,iron)
for side in (-1,1):
    for z in (.65,1.55,2.45):
        w=.72-z*.12
        beam('Diagonal truss',(-w,side*w,z),(w-.1,side*(w-.1),z+.8),.037,iron)
        beam('Diagonal truss',(side*w,-w,z),(side*(w-.1),w-.1,z+.8),.037,iron)
box('Top headstock',(0,0,3.98),(.85,.4,.18),iron,.025)
cyl('Top sheave',(0,.04,3.93),.23,.1,iron,24,rot=(math.pi/2,0,0),edge=.01)
cyl('Sheave hub',(0,.12,3.93),.07,.11,black,12,rot=(math.pi/2,0,0))
tube('Sounding cable',[(0,.2,3.94),(0,.22,.32)],.014,black)
cyl('Winch drum',(0,.08,.95),.22,.62,iron,24,rot=(0,math.pi/2,0))
for x in (-.36,.36):cyl('Winch flange',(x,.08,.95),.28,.04,iron,20,rot=(0,math.pi/2,0))
for i in range(15):
    x=-.3+i*.041
    tube('Wound steel cable',[(x,.08+math.cos(a)*.224,.95+math.sin(a)*.224) for a in np.arange(0,math.tau+.1,.35)],.012,black)
beam('Crank shaft',(.4,.08,.95),(.6,.08,.95),.04,iron)
beam('Crank handle',(.6,.08,.95),(.6,.08,.68),.045,iron)
beam('Crank grip',(.6,.08,.68),(.78,.08,.68),.05,wood)
box('Instrument enclosure',(0,.66,1.75),(.7,.25,.87),iron,.05)
cyl('Instrument bezel',(0,.81,1.88),.24,.09,iron,32,rot=(math.pi/2,0,0),edge=.015)
cyl('Porcelain pressure dial',(0,.865,1.88),.207,.016,chalk,32,rot=(math.pi/2,0,0),edge=.005)
for i in range(13):
    a=-2.4+i*.4
    beam('Dial tick',(math.sin(a)*.16,.881,1.88+math.cos(a)*.16),(math.sin(a)*.19,.881,1.88+math.cos(a)*.19),.011,black)
beam('Pressure needle',(0,.89,1.88),(.095,.89,2.015),.015,rust)
box('Service hatch',(0,.811,1.48),(.49,.03,.2),black,.015)
for x in (-.22,.22):cyl('Enclosure screw',(x,.84,1.48),.018,.02,iron,8,rot=(math.pi/2,0,0),edge=.003)
# Subsurface standpipe and a valve with a real open wheel.
cyl('Brine standpipe',(-.65,.35,.52),.08,1.0,iron,16)
tube('Pressure feed',[(-.65,.35,1.02),(-.65,.65,1.2),(-.25,.65,1.25)],.04,iron)
tube('Valve wheel',[(-.65+math.cos(a)*.18,.35+math.sin(a)*.18,1.08) for a in np.arange(0,math.tau+.1,.25)],.021,rust)
for a in (0,math.pi*.66,math.pi*1.33):beam('Valve spoke',(-.65,.35,1.08),(-.65+math.cos(a)*.17,.35+math.sin(a)*.17,1.08),.025,rust)
export_asset('sounding_mast','4.1m mechanical sounding mast; four braced legs, pulley, cable, crank and ivory pressure dial. Front faces -Z.')

# ---------------------------------------------------------------------------
# Cargo on a grounded hauling sled: one cache, not a random crate field.
# ---------------------------------------------------------------------------
for x in (-.48,.48):
    beam('Sled runner',(x,-1.05,.1),(x,.86,.1),.1,wood)
    beam('Raised runner nose',(x,.86,.1),(x,1.13,.31),.1,wood)
for y in (-.75,-.15,.45):box('Sled crossmember',(0,y,.19),(1.2,.13,.13),wood_light,.02)
for x in np.arange(-.55,.57,.21):box('Sled deck',(x,0,.28),(.19,1.82,.11),wood,.02)
box('Main supply trunk',(-.13,-.25,.65),(.93,1.02,.62),coat,.06)
box('Trunk lid',(-.13,-.25,1.0),(.98,1.07,.13),coat,.05)
for y in (-.58,.08):
    box('Cargo leather cinch',(-.13,y,1.078),(1,.06,.025),leather,.006)
    for x in (-.625,.37):box('Vertical cinch',(x,y,.71),(.02,.065,.68),leather,.005)
    box('Belt buckle',(-.13,y,1.098),(.1,.09,.022),iron,.006)
box('Secondary wooden case',(.05,.52,.57),(1.0,.48,.47),wood_light,.03)
for x in (-.44,.54):box('Case iron corner',(x,.52,.57),(.04,.5,.48),iron,.008)
box('Registry tag',(-.13,.298,.74),(.24,.015,.13),chalk,.005)
tube('Tow rope',[(-.4,1.0,.24),(-.35,1.52,.06),(.12,1.82,.04),(.39,1.5,.04),(.4,1.0,.24)],.025,leather)
export_asset('cargo','Grounded 1.2×2.9m sled with supply trunk, straps, iron fittings and tow rope. Cache origin ground center.')

# ---------------------------------------------------------------------------
# Rock variants: broad fractured planes plus thin bedding and worn arrises.
# ---------------------------------------------------------------------------
for index,(sx,sy,sz) in enumerate(((1.5,1.15,1.35),(2.1,1.2,1.7),(1.0,.75,.6)),1):
    verts=[];rings=5;segs=9
    radii=[.82,1.0,.95,.78,.58]
    phase=rng.uniform(0,.5)
    for r in range(rings):
        z=(r/(rings-1))**.85*sz
        for j in range(segs):
            a=j/segs*math.tau+phase
            irregular=1+rng.uniform(-.13,.13)
            verts.append((math.cos(a)*sx*radii[r]*irregular+z*.15,math.sin(a)*sy*radii[r]*irregular-z*.08,z+rng.uniform(-.04,.04)))
    faces=[tuple(range(segs-1,-1,-1))]
    for r in range(rings-1):
        for j in range(segs):faces.append((r*segs+j,r*segs+(j+1)%segs,(r+1)*segs+(j+1)%segs,(r+1)*segs+j))
    faces.append(tuple((rings-1)*segs+j for j in range(segs)))
    ob=mesh_obj('Fractured bedrock',verts,faces,rockmat);bevel(ob,.06,2)
    export_asset('rock_%02d'%index,'Irregular faceted geological rock with broad lamination, chamfered fractures and textured mineral bedding. Approximate meter-scale bounds recorded below.')

# ---------------------------------------------------------------------------
# Reeds and wind-pruned dead ash, efficient small repeated silhouettes.
# ---------------------------------------------------------------------------
for i in range(23):
    a=rng.uniform(0,math.tau);rad=rng.random()*.38
    x,y=math.cos(a)*rad,math.sin(a)*rad;h=rng.uniform(.48,1.14)
    lean=rng.uniform(.08,.2)
    tube('Reed stem',[(x,y,0),(x+lean*.2,y,h*.45),(x+lean,y-.04,h)],.008,reedmat)
    if i%3==0:
        cyl('Seed head',(x+lean,y-.04,h-.05),.022,.18,wood_light,5,rot=(0,.12,0),edge=0)
    for j in (0,1):
        z=h*(.28+j*.23);end=(x+.22+j*.04,y+.12*(j*2-1),z+.22)
        mesh_obj('Reed blade',[(x,y,z),(x+.03,y,z+.22),end,(end[0],end[1],end[2]-.015)],[(0,1,2,3)],reedmat)
export_asset('reed_clump','0.8m wide winter reed cluster, 23 bent stems and seed heads. No alpha cards or texture overdraw.')

trunk=[(0,0,0),(.05,.02,.7),(-.08,.04,1.6),(.08,-.03,2.6),(.03,.02,3.8),(.22,.06,4.7)]
for i in range(len(trunk)-1):
    a,b=Vector(trunk[i]),Vector(trunk[i+1]);d=b-a
    bpy.ops.mesh.primitive_cone_add(vertices=9,radius1=.2-i*.03,radius2=.17-i*.03,depth=d.length,location=(a+b)*.5)
    ob=bpy.context.object;ob.name='Salt-killed ash trunk';ob.rotation_euler=d.to_track_quat('Z','Y').to_euler();set_mat(ob,wood)
for i,z in enumerate((1.8,2.6,3.1,3.8)):
    s=(-1)**i;a=(.02,0,z);b=(s*(.85-i*.1),.16*(i-1),z+.65);c=(s*(1.25-i*.15),.25*(i-1),z+1.05)
    beam('Skeletal ash branch',a,b,.09-i*.012,wood);beam('Broken branch tip',b,c,.05-i*.008,wood)
    beam('Fine branch fork',b,(b[0]+s*.2,b[1]-.32,b[2]+.5),.028,wood_light)
for a in np.arange(0,math.tau,1.3):beam('Exposed root',(0,0,.12),(math.cos(a)*.65,math.sin(a)*.65,.015),.12,wood)
export_asset('dead_ash','4.8m salt-killed wind-pruned ash; irregular tapered trunk, forked branches, exposed roots. Deliberately sparse silhouette.')

# ---------------------------------------------------------------------------
# Surveyor: deliberately anatomical, with a small rigid-weight armature.
# ---------------------------------------------------------------------------
parts=[]
def part(ob,bone):
    vg=ob.vertex_groups.new(name=bone);vg.add(list(range(len(ob.data.vertices))),1,'REPLACE');parts.append(ob);return ob

def garment_ring(name,rings,mat,bone='torso',segments=16):
    verts=[]
    for z,rx,ry,cy in rings:
        for j in range(segments):
            a=math.tau*j/segments
            verts.append((math.cos(a)*rx,math.sin(a)*ry+cy,z))
    faces=[tuple(range(segments-1,-1,-1))]
    for r in range(len(rings)-1):
        for j in range(segments):faces.append((r*segments+j,r*segments+(j+1)%segments,(r+1)*segments+(j+1)%segments,(r+1)*segments+j))
    faces.append(tuple((len(rings)-1)*segments+j for j in range(segments)))
    ob=mesh_obj(name,verts,faces,mat)
    for p in ob.data.polygons:p.use_smooth=True
    return part(ob,bone)

garment_ring('Waxed survey coat',[(.56,.25,.14,0),(.68,.245,.14,0),(.97,.19,.125,0),(1.14,.19,.13,0),(1.35,.23,.135,0),(1.43,.18,.11,0)],coat)
# Lapels, seam, buttons and heavy worn hem are modeled at human proportions.
for side in (-1,1):
    part(beam('Coat lapel',(side*.14,.139,1.39),(side*.035,.151,1.19),.055,coat,.018),'torso')
    part(box('Coat pocket',(side*.135,.135,.91),(.12,.018,.14),leather,.014),'torso')
for z in (1.16,1.04,.92,.80):part(cyl('Coat button',(.025,.151,z),.012,.008,iron,8,rot=(math.pi/2,0,0),edge=.002),'torso')
def weighted_sleeve(side, suffix):
    # A continuous cloth tube blends over the elbow; no disconnected toy segments.
    rings=[(1.405,.205,.067,.08),(1.34,.225,.074,.087),(1.23,.245,.069,.077),
           (1.12,.255,.06,.067),(1.055,.26,.058,.063),(.97,.267,.054,.06),(.86,.27,.046,.052)]
    verts=[];segs=14
    for z,cx,rx,ry in rings:
        for j in range(segs):
            a=math.tau*j/segs
            fold=1+.035*math.sin(j*2.7+z*60)
            verts.append((side*cx+math.cos(a)*rx*fold,math.sin(a)*ry+.015,z))
    faces=[tuple(range(segs-1,-1,-1))]
    for r in range(len(rings)-1):
        for j in range(segs):faces.append((r*segs+j,r*segs+(j+1)%segs,(r+1)*segs+(j+1)%segs,(r+1)*segs+j))
    faces.append(tuple((len(rings)-1)*segs+j for j in range(segs)))
    ob=mesh_obj('Continuous oilskin sleeve',verts,faces,coat)
    upper=ob.vertex_groups.new(name='upper_arm_'+suffix);fore=ob.vertex_groups.new(name='forearm_'+suffix)
    for i,(z,cx,rx,ry) in enumerate(rings):
        w=max(0,min(1,(1.16-z)/.18));indices=list(range(i*segs,(i+1)*segs))
        if w<1:upper.add(indices,1-w,'REPLACE')
        if w>0:fore.add(indices,w,'REPLACE')
    for poly in ob.data.polygons:poly.use_smooth=True
    parts.append(ob)

for side,suffix in ((-1,'L'),(1,'R')):
    x=side*.105
    part(ellipsoid('Trouser thigh',(x,-.008,.70),(.085,.09,.26),cloth_pants),'thigh_'+suffix)
    leg=garment_ring('Tapered wool lower leg',[(.14,.058,.066,0),(.23,.063,.072,.002),(.245,.069,.077,.002),(.27,.062,.073,.002),(.39,.072,.081,.002),(.54,.070,.076,0)],cloth_pants,'shin_'+suffix,14)
    leg.location.x=x
    part(ellipsoid('Boot toe',(x,.072,.082),(.077,.135,.052),leather,16,8),'shin_'+suffix)
    part(box('Flat boot sole',(x,.065,.02),(.166,.31,.04),black,.015),'shin_'+suffix)
    part(cyl('Leather ankle',(x,-.016,.155),.073,.19,leather,12,edge=.014),'shin_'+suffix)
    weighted_sleeve(side,suffix)
    part(ellipsoid('Gloved hand',(side*.274,.034,.80),(.035,.043,.067),leather,14,8),'forearm_'+suffix)
    part(ellipsoid('Glove thumb',(side*.244,.06,.811),(.016,.021,.037),leather,12,8),'forearm_'+suffix)
part(cyl('Neck',(0,0,1.464),.059,.12,skin,12,edge=.009),'head')
# Angular jaw and cheek planes rather than a spherical doll's face.
garment_ring('Human head',[(1.505,.053,.055,.006),(1.54,.069,.072,.009),
    (1.60,.083,.079,.004),(1.66,.085,.08,-.003),(1.71,.073,.07,-.009),
    (1.744,.035,.035,-.012)],skin,'head',20)
part(ellipsoid('Nose bridge',(0,.085,1.614),(.014,.021,.032),skin,12,8),'head')
for side in (-1,1):
    part(ellipsoid('Ear',(side*.082,-.003,1.61),(.011,.019,.028),skin,10,6),'head')
    part(ellipsoid('Eye recess',(side*.031,.081,1.641),(.018,.003,.004),black,10,6),'head')
# Protective oilskin hood: open at the front, substantial cloth at back and sides.
hood_rings=[(1.46,.112,.109,-.012),(1.54,.119,.121,-.018),(1.65,.116,.121,-.017),
            (1.735,.10,.107,-.02),(1.777,.025,.03,-.015)]
verts=[];segs=18
for z,rx,ry,cy in hood_rings:
    for j in range(segs+1):
        a=math.radians(132)+math.radians(276)*j/segs
        verts.append((math.cos(a)*rx,math.sin(a)*ry+cy,z))
faces=[]
for r in range(len(hood_rings)-1):
    for j in range(segs):faces.append((r*(segs+1)+j,r*(segs+1)+j+1,(r+1)*(segs+1)+j+1,(r+1)*(segs+1)+j))
hood=mesh_obj('Storm hood',verts,faces,coat)
for poly in hood.data.polygons:poly.use_smooth=True
solid=hood.modifiers.new('Hood cloth thickness','SOLIDIFY');solid.thickness=.008
bpy.context.view_layer.objects.active=hood;bpy.ops.object.modifier_apply(modifier=solid.name)
part(hood,'head')
for j in (0,segs):
    coords=[verts[r*(segs+1)+j] for r in range(len(hood_rings))]
    part(tube('Stitched hood rim',coords,.007,coat),'head')
garment_ring('Folded oxide scarf',[(1.43,.09,.076,.0),(1.465,.10,.081,.0),(1.49,.075,.068,.0)],rust,'torso',16)
part(box('Scarf tail',(-.073,.151,1.332),(.065,.008,.23),rust,.007,rot=(0,.09,-.11)),'torso')
# Side satchel strap crosses torso and back; equipment reflects this profession.
part(beam('Chest satchel strap',(-.18,.142,1.4),(.19,.145,.89),.038,leather,.014),'torso')
part(beam('Back satchel strap',(-.18,-.145,1.4),(.19,-.14,.89),.038,leather,.014),'torso')
part(box('Survey satchel',(.235,-.015,.87),(.14,.26,.28),leather,.035),'torso')
part(box('Satchel flap',(.245,.008,1.005),(.15,.27,.035),leather,.015),'torso')
part(cyl('Map tube',(-.22,-.12,.92),.038,.39,iron,12,rot=(0,-.12,0),edge=.006),'torso')
# Rig uses separate weighted limb sections; it is intentionally limited, not a production skin.
bpy.ops.object.armature_add(enter_editmode=True,location=(0,0,0));rig=bpy.context.object;rig.name='SurveyorRig'
eb=rig.data.edit_bones;root=eb[0];root.name='root';root.head=(0,0,0);root.tail=(0,0,.12)
def bone(name,head,tail,parent):
    b=eb.new(name);b.head=head;b.tail=tail;b.parent=eb[parent];return b
bone('torso',(0,0,.91),(0,0,1.43),'root');bone('head',(0,0,1.43),(0,0,1.76),'torso')
for side,suffix in ((-1,'L'),(1,'R')):
    bone('thigh_'+suffix,(side*.105,0,.91),(side*.105,0,.50),'root')
    bone('shin_'+suffix,(side*.105,0,.50),(side*.105,.04,.08),'thigh_'+suffix)
    bone('upper_arm_'+suffix,(side*.225,0,1.38),(side*.28,0,1.06),'torso')
    bone('forearm_'+suffix,(side*.28,0,1.06),(side*.28,.035,.79),'upper_arm_'+suffix)
bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.object.select_all(action='DESELECT')
for o in parts:o.select_set(True)
bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join();body=bpy.context.object;body.name='Surveyor'
body.parent=rig;mod=body.modifiers.new('Surveyor armature','ARMATURE');mod.object=rig
rig.animation_data_create()
for clip in ('idle','walk'):
    action=bpy.data.actions.new(clip);rig.animation_data.action=action
    for frame in (1,9,17,25,33):
        phase=(frame-1)/32*math.tau
        for pb in rig.pose.bones:
            pb.rotation_mode='XYZ';pb.rotation_euler=(0,0,0);pb.location=(0,0,0)
        if clip=='walk':
            for side,suffix in ((-1,'L'),(1,'R')):
                swing=math.sin(phase)*side
                rig.pose.bones['thigh_'+suffix].rotation_euler.x=swing*.37
                rig.pose.bones['shin_'+suffix].rotation_euler.x=max(0,-swing)*.34
                rig.pose.bones['upper_arm_'+suffix].rotation_euler.x=-swing*.23
                rig.pose.bones['forearm_'+suffix].rotation_euler.x=-.12
            rig.pose.bones['root'].location.z=abs(math.sin(phase))*.018
            rig.pose.bones['torso'].rotation_euler.z=math.sin(phase)*.035
        else:
            rig.pose.bones['torso'].rotation_euler.x=math.sin(phase)*.008
            rig.pose.bones['head'].rotation_euler.z=math.sin(phase)*.025
        for pb in rig.pose.bones:
            pb.keyframe_insert('rotation_euler',frame=frame,group=pb.name)
            pb.keyframe_insert('location',frame=frame,group=pb.name)
    track=rig.animation_data.nla_tracks.new();track.name=clip;strip=track.strips.new(clip,1,action)
    rig.animation_data.action=None
for pb in rig.pose.bones:pb.rotation_euler=(0,0,0);pb.location=(0,0,0)
bpy.context.scene.render.fps=32;bpy.context.scene.frame_end=33;bpy.context.scene.frame_set(1)
export_asset('surveyor','1.78m anatomical surveyor, charcoal waxed coat, oxide scarf, satchel and open storm hood. Original rigid-weight armature with idle and walk cycles; requires production skin/cloth replacement.',join=False)

# Shore grazer: a small, lean ungulate adapted to brine-marsh margins.
# The silhouette is a coherent animal (rib cage, pelvis, hocks, muzzle and ears),
# not an assembly of voxel cubes. This first model has no production locomotion rig.
bodymat=plain('grazer_damp_fur',(.135,.155,.133),.94)
hoofmat=plain('grazer_hoof',(.048,.052,.045),.8)
# Blender +Y forward becomes glTF/Godot -Z.
ellipsoid('Grazer rib cage',(0,-.02,.68),(.23,.43,.27),bodymat,20,12)
ellipsoid('Grazer pelvis',(0,-.31,.66),(.21,.24,.23),bodymat,16,10)
ellipsoid('Grazer shoulder',(0,.28,.73),(.19,.22,.25),bodymat,16,10)
ob=ellipsoid('Grazer neck',(0,.43,.87),(.125,.16,.26),bodymat,16,10);ob.rotation_euler.x=-.38
ob=ellipsoid('Grazer head',(0,.57,1.04),(.105,.19,.115),bodymat,16,10);ob.rotation_euler.x=.27
ellipsoid('Grazer muzzle',(0,.735,1.0),(.075,.10,.066),hoofmat,12,8)
for side in (-1,1):
    ob=ellipsoid('Grazer alert ear',(side*.115,.51,1.17),(.052,.04,.11),bodymat,12,8);ob.rotation_euler.y=side*-.4
    ellipsoid('Grazer eye',(side*.09,.655,1.078),(.014,.015,.011),black,10,6)
    # Foreleg down from the shoulder, knee lower than the human-like elbow.
    beam('Grazer fore upper',(side*.15,.28,.69),(side*.155,.31,.37),.075,bodymat)
    beam('Grazer fore shank',(side*.155,.31,.37),(side*.155,.32,.09),.043,bodymat)
    ellipsoid('Grazer fore knee',(side*.155,.31,.37),(.043,.045,.05),bodymat,12,8)
    box('Grazer front hoof',(side*.155,.345,.05),(.075,.115,.09),hoofmat,.024)
    # Backwards hock gives the rear limb its characteristic anatomical silhouette.
    beam('Grazer hind thigh',(side*.15,-.31,.66),(side*.155,-.19,.41),.105,bodymat)
    beam('Grazer hock',(side*.155,-.19,.41),(side*.155,-.39,.24),.058,bodymat)
    beam('Grazer hind shank',(side*.155,-.39,.24),(side*.155,-.37,.08),.04,bodymat)
    ellipsoid('Grazer rear hock',(side*.155,-.39,.24),(.034,.04,.039),bodymat,12,8)
    box('Grazer rear hoof',(side*.155,-.34,.05),(.075,.115,.09),hoofmat,.024)
tube('Grazer short tail',[(0,-.48,.75),(.02,-.64,.64),(.03,-.68,.51)],.025,bodymat)
export_asset('grazer','Lean shore ungulate, shoulder 0.98m including neck, body 1.15m nose-to-tail. Anatomical hocks and hooves; static provisional wildlife mesh, not a completed creature animation asset.')

manifest['textures']=[{'path':str(p.relative_to(ROOT)),'bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()} for p in sorted(TEXTURES.glob('*.png'))]
(ROOT/'assets'/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('ASSET_WORKSHOP_COMPLETE',flush=True)
