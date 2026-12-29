"""Background Blender authoring and vertex-colour bake for the campaign rig."""
import sys, json, math, struct, re
from pathlib import Path
from collections import defaultdict
from mathutils import Vector, Matrix
import bpy
sys.dont_write_bytecode=True
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE))
from geometry import Geometry
ROOT=HERE.parents[1]
DATA=ROOT/'tools/temp/carl'
OUT=ROOT/'build/carl'
args=sys.argv[sys.argv.index('--')+1:]
tag,views,size,samples=args[:4]
compare='--compare' in args
original='--original' in args or compare
if original and ('--save' in args or '--bake' in args):
    raise ValueError('The comparison model is only for rendering.')
joints=json.loads((DATA/'joints.json').read_text())
g=Geometry(joints)
if not original:
    for module in ('face','hair','coat','legs','arms','iron','cape'):
        print('Modelling',module,flush=True)
        __import__(module).build(g)
authored=set(g.layers)
g.stock(DATA/'source.bin')

bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
def collection(name):
    c=bpy.data.collections.new(name)
    scene.collection.children.link(c)
    return c
rig=collection("01   •   Campaign pivots")
groups=[collection(n) for n in ('02   •   Portrait','03   •   Jacket & cloak','04   •   Arms & gauntlet',
                                '05   •   Legs & armour','06   •   Spare equipment')]
stage=collection("07   •   Portrait studio")
def new(name,data,c):
    ob=bpy.data.objects.new(name,data)
    c.objects.link(ob)
    return ob

def linear(x):
    return x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4
def xyz(p): return (p[0],-p[2],p[1])
def god(p): return (p[0],p[2],-p[1])
mats={}
def surface(metal,glow,kind):
    k=(round(metal,2),round(glow,2),kind)
    if k in mats: return mats[k]
    mat=bpy.data.materials.new(f'{kind}   /   {k[0]:.2f} metal   /   {k[1]:.2f} glow')
    mat.use_nodes=True
    t=mat.node_tree
    shader=t.nodes.get('Principled BSDF')
    shader.inputs['Metallic'].default_value=.87*metal
    shader.inputs['Roughness'].default_value={'Skin':.56,'Iris':.55,'Walnut':.635,'Leather':.64,'Fabric':.8}.get(kind,.70)-.37*metal
    shader.inputs['Specular IOR Level'].default_value={'Walnut':.24,'Iris':.09,'Skin':.33}.get(kind,.5)
    color=t.nodes.new('ShaderNodeVertexColor')
    color.layer_name='Pigment'
    color.location=(-540,410)
    t.links.new(color.outputs[0],shader.inputs['Base Color'])
    if glow:
        t.links.new(color.outputs[0],shader.inputs['Emission Color'])
        shader.inputs['Emission Strength'].default_value=glow
    if kind!='Iris':
        noise=t.nodes.new('ShaderNodeTexNoise')
        noise.location=(-760,-120)
        tex=t.nodes.new('ShaderNodeTexCoord')
        tex.location=(-1010,-110)
        t.links.new(tex.outputs['Object'],noise.inputs['Vector'])
        noise.inputs['Scale'].default_value={'Fabric':520,'Skin':680,'Walnut':190}.get(kind,340)
        noise.inputs['Detail'].default_value=2.6
        bump=t.nodes.new('ShaderNodeBump')
        bump.location=(-370,-110)
        bump.inputs['Distance'].default_value=.00042
        bump.inputs['Strength'].default_value=.24 if kind in ('Skin','Walnut') else .40
        t.links.new(noise.outputs['Fac'],bump.inputs['Height'])
        t.links.new(bump.outputs[0],shader.inputs['Normal'])
    if kind=='Fabric': shader.inputs['Sheen Weight'].default_value=.09
    if kind=='Skin':
        shader.inputs['Subsurface Weight'].default_value=.052
        shader.inputs['Subsurface Scale'].default_value=.007
    mats[k]=mat
    return mat

pivots={}
pieces=defaultdict(list)
joint_normals={}
active={}
for key,desc in joints.items():
    ob=pivots[key]=new(key,None,rig)
    par=desc['parent']
    ob.parent=pivots.get(par)
    ob.empty_display_type='PLAIN_AXES'
    ob.empty_display_size=.029
    ob.location=xyz(desc['pivot'])
    ob['campaign_part']=key
    active[key]=desc['enabled'] and active.get(par,True)
    ob.hide_render=ob.hide_viewport=not active[key]
    if key=='head':
        ob.scale=(.844,)*3
        ob.rotation_euler[0]=-.018
    if key[-1:] in ('L','R'):
        side=1 if key[-1]=='R' else -1
        if key.startswith('arm'):
            ob.rotation_euler=(.075,-.203*side,.11*side)
        if key.startswith('elbow'):
            ob.rotation_euler=(-.31,.05*side,-.24*side)
        if key.startswith('leg'):
            ob.rotation_euler=(-.07,-.108*side,.12*side)
        if key.startswith('shin'): ob.rotation_euler[0]=.116
        if key.startswith('foot'): ob.rotation_euler=(-.046,side*.108,.035*side)
    idx=0 if key in ('head','eyes','lip','mouth','desperado') else (
        1 if key.startswith(('body','cape','hem')) else (
        3 if key.startswith(('leg','foot','pad','strap','shin','hip')) else 2))
    coll=groups[idx if active[key] else 4]
    batches=defaultdict(list)
    for name,vs,fs,cs,m,e,s in g.layers[key]:
        label=re.sub(r'[. _-]*[0-9]+$','',name)
        kind='Alloy' if m>.4 else 'Leather'
        if m<=.4:
            if key=='eyes': kind='Iris'
            elif key=='head' and re.search('hair|strand|lock|curl|crest|crown|walnut|wisp|nape|quiff|fringe|sweep|sideburn',name,re.I): kind='Walnut'
            elif idx==0 or name.startswith(('Neck','Quadriceps','Skin')) or key.startswith(('shin','foot','bare','loose')) or key in ('armL','elbowL'): kind='Skin'
            elif key.startswith(('cape','hem','hip','leg')) or re.search('shirt|hood|cloth|mantle',name,re.I): kind='Fabric'
        batches[label,m,e,s,kind].append((vs,fs,cs))
    for (label,m,e,s,kind),items in batches.items():
        verts,faces,colors=[],[],[]
        for vs,fs,cs in items:
            offset=len(verts)
            verts.extend(map(xyz,vs))
            faces.extend(tuple(i+offset for i in face) for face in fs)
            colors.extend(cs)
        name=key+'  ·  '+label
        me=bpy.data.meshes.new(name)
        me.from_pydata(verts,[],faces,shade_flat=not s)
        me.update()
        if me.validate(verbose=False): print('Sanitised',name)
        if len(me.vertices)!=len(colors): raise ValueError(name)
        attr=me.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='POINT')
        attr.data.foreach_set('color',[f for c in colors for f in (linear(c[0]),linear(c[1]),linear(c[2]),1.)])
        me.materials.append(surface(m,e,kind))
        if label in ('Skin · deltoid and triceps','Skin · flexor'):
            # The elbow is two rigid pieces. Radial shading in the overlap
            # gives both sides the same normal even as the forearm rotates.
            pivot=Vector((0,0,-.327 if key=='armL' else 0))
            normals=[]
            for v in me.vertices:
                radial=v.co-pivot
                t=min(1.,max(0.,(abs(radial.z)-.025)/.065))
                n=radial.normalized().lerp(v.normal,t*t*(3-2*t)).normalized()
                normals.append(tuple(n))
            me.normals_split_custom_set_from_vertices(normals)
            joint_normals[me.name]=normals
        item=new(name,me,coll)
        item.parent=ob
        item.hide_render=item.hide_viewport=not active[key]
        item['metal']=m
        item['glow']=e
        pieces[key].append((item,colors,s))
print('Built',sum(map(len,pieces.values())),'editable layers.',flush=True)
# Bake only replaced layers. The source props and alternate grips remain native.
if '--bake' in args and not original:
    total=0
    with open(DATA/'surfaces.bin','wb') as out:
        for key,items in pieces.items():
            if key not in authored: continue
            verts,indices=[],[]
            for item,colors,smooth in items:
                me=item.data
                me.calc_loop_triangles()
                custom=joint_normals.get(me.name)
                seen={}
                for tri in me.loop_triangles:
                    if tri.area<1e-12: continue
                    for j in reversed(tri.vertices):
                        v=me.vertices[j]
                        n=v.normal if smooth and v.normal.length>.01 else tri.normal
                        if custom: n=custom[j]
                        ident=j if smooth else (j,tri.polygon_index)
                        if ident not in seen:
                            seen[ident]=len(verts)
                            verts.append((*god(v.co),*god(n),*colors[j][:3],1.,item['metal'],item['glow']))
                        indices.append(seen[ident])
            out.write(struct.pack('<32sII',key.encode(),len(verts),len(indices)))
            for cols,offset in ((3,0),(3,3),(4,6),(2,10)):
                values=[c for v in verts for c in v[offset:offset+cols]]
                out.write(struct.pack(f'<{len(values)}f',*values))
            out.write(struct.pack(f'<{len(indices)}I',*indices))
            total+=len(indices)//3
            print(key,len(verts),len(indices)//3)
    print('Baked',total,'triangles')

scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.cycles.samples=int(samples)
scene.cycles.max_bounces=4
scene.cycles.diffuse_bounces=2
scene.cycles.use_denoising=True
scene.render.image_settings.file_format='PNG'
scene.render.resolution_percentage=100
scene.world=bpy.data.worlds.new('Cold slate')
scene.world.color=(.14,.18,.26)
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
def point(ob,target):
    ob.rotation_euler=(Vector(target)-ob.location).to_track_quat('-Z','Y').to_euler()
def soft(name,at,target,energy,radius,color):
    la=bpy.data.lights.new(name,'AREA')
    la.energy=energy
    la.shape='DISK'
    la.size=radius
    la.color=color
    o=new(name,la,stage)
    o.location=at
    point(o,target)
soft('Key / silk',(-2.4,-3.1,4.1),(0,0,1.24),340,2.6,(1,.81,.66))
soft('Fill / sky',(2.7,-2.2,2.15),(0,0,1.2),166,2.35,(.58,.75,1))
soft('Edge / amber',(1.1,1.5,3.35),(0,0,1.41),415,1.55,(1,.71,.43))
soft('Hair / skylight',(-1.9,1.5,2.75),(0,0,1.55),255,1.8,(.53,.76,1))
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,.001))
floor=bpy.context.object
floor.name='Slate floor'
for c in list(floor.users_collection): c.objects.unlink(floor)
stage.objects.link(floor)
fm=bpy.data.materials.new('Slate')
fm.use_nodes=True
floor_bsdf=fm.node_tree.nodes.get('Principled BSDF')
floor_bsdf.inputs['Base Color'].default_value=(.042,.059,.082,1)
floor_bsdf.inputs['Roughness'].default_value=.96
floor.data.materials.append(fm)
if compare:
    # Append the saved asset to a fresh build of the untouched campaign mesh.
    # Both figures share one camera, lighting rig and floor.
    with bpy.data.libraries.load(str(ROOT/'models/Carl.blend'),link=False) as (src,dst):
        dst.collections=[c for c in src.collections if not c.startswith('07 ')]
    for c in dst.collections: scene.collection.children.link(c)
    updated=next(o for c in dst.collections for o in c.objects if o.get('campaign_part')=='hip')
    axis=Vector((math.cos(math.radians(-24)),math.sin(math.radians(-24)),0.))
    updated.location+=axis*.71
    pivots['hip'].location-=axis*.71

def pose(label):
    data=json.loads((DATA/'poses.json').read_text())[label]
    rot=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
    for key,tr in data.items():
        ob=pivots[key]
        ob.matrix_basis=rot @ Matrix(tr['matrix']) @ rot.transposed()
        active[key]=tr['show']
        ob.hide_render=not active[key]
        for item,colors,s in pieces[key]:
            item.hide_render=not active[key]

def camera(label):
    az,el,z,depth,height,ratio={
        'compare':(-24,6,1.,0.,2.26,1.37),
        'guard':(-23,7,1.,0.,2.24,.87),'strike':(-54,9,1.,-.07,2.31,1.35),
        'blink':(-14,5,1.77,-.13,.54,1.04),
        'elbow':(-30,6,1.126,.81,.615,1.17),
        'draw':(-37,8,1.21,-.22,1.87,1.13),'talk':(-15,5,1.01,-.49,.72,1.18),
        'front':(0,5,1.,0.,2.23,.76),'turn':(-27,7,1.,0.,2.23,.79),
        'back':(147,8,1.,0.,2.26,.8),'side':(85,3,1.,0.,2.24,.78),
        'face':(-19,4,1.792,-.13,.548,1.04),'profile':(-74,3,1.792,-.08,.548,1.04),
        'bust':(-20,5,1.538,-.065,.987,1.06),'head':(0,0,1.792,-.12,.533,1.04),
        'coat':(21,7,1.255,-.12,.86,1.33),'gear':(-33,7,.928,-.087,.82,1.38),
        'boots':(23,16,.408,-.088,1.,1.),'play':(-34,51,1.,0,2.42,1.),
    }[label]
    a,b=map(math.radians,(az,el))
    target=Vector((-.407,-.04,z) if label=='elbow' else (0,depth,z))
    cam=bpy.data.objects.get('View / '+label)
    if cam is None: cam=new('View / '+label,bpy.data.cameras.new(label),stage)
    cam.data.type='ORTHO'
    cam.data.ortho_scale=height*max(ratio,1)
    cam.location=target+6*Vector((math.sin(a)*math.cos(b),-math.cos(a)*math.cos(b),math.sin(b)))
    point(cam,target)
    scene.camera=cam
    scene.render.resolution_y=int(size)
    scene.render.resolution_x=round(int(size)*ratio)
    scene.render.filepath=str(OUT/f'{tag}-{label}.png')
for view in views.split(','):
    if view=='none': continue
    if view in ('guard','strike','draw','talk','blink'):
        if '--save' in args or compare: raise ValueError('Use a separate pose preview run.')
        pose(view)
    camera(view)
    bpy.ops.render.render(write_still=True)
if '--save' in args:
    for view in ('head','face','bust','front','back','turn'): camera(view)
    scene.cycles.samples=40
    scene.render.resolution_y=1800
    scene.render.resolution_x=1422
    scene.render.filepath='//Carl-turn.png'
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active=pivots['hip']
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            sp=area.spaces.active
            sp.overlay.show_overlays=False
            sp.shading.color_type='VERTEX'
            sp.shading.light='STUDIO'
            sp.shading.show_cavity=True
            sp.shading.cavity_type='WORLD'
            sp.region_3d.view_location=(0.,0.,1.)
            sp.region_3d.view_distance=3.24
            sp.region_3d.view_rotation=scene.camera.rotation_euler.to_quaternion()
            sp.region_3d.view_perspective='ORTHO'
    bpy.context.preferences.filepaths.save_version=0
    target=ROOT/'models'
    target.mkdir(exist_ok=True)
    (target/'.gdignore').touch()
    bpy.ops.wm.save_as_mainfile(filepath=str(target/'Carl.blend'),compress=True)
