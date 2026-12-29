"""Headless Donut workshop. See run.ps1 for the F-local entry point."""
import sys, json, math, time, re
from pathlib import Path
from collections import defaultdict
import bpy
from mathutils import Matrix, Vector, Euler, Quaternion

sys.dont_write_bytecode=True
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE))
from groom import Groom, xyz, god, linear
from materials import pigment, fibres, plain

ROOT=HERE.parents[1]
DATA=ROOT/'tools/temp/donut'
OUT=ROOT/'build/donut'
args=sys.argv[sys.argv.index('--')+1:]
tag,views,size,samples,density,pose_name,step=args[:7]
size,samples,density=int(size),int(samples),float(density)
preview='--preview' in args
compare='--compare' in args
original='--original' in args or compare
saving='--save' in args
baking='--bake' in args
if original and (saving or baking):
    raise ValueError('An original or comparison is for inspection only.')
axes=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
loaded=step in ('render','validate','export')
if loaded and (original or saving):
    raise ValueError('Never rebuild or compare in the open model.')
if not loaded:
    bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
def captured(label):
    # A reopened model can be rendered or exported on its own. The stock
    # mesh and new capture paths are only needed to rebuild the studio.
    doc=bpy.data.texts.get('Game · '+label+'.json') if loaded else None
    return json.loads(doc.as_string() if doc else (DATA/(label+'.json')).read_text())
source=captured('joints')
poses=captured('poses')
group_cache={}
pivots={}
pieces=defaultdict(list)
assets=[]
stage=None

def collection(label,parent=None):
    if label not in group_cache:
        c=group_cache[label]=bpy.data.collections.new(label)
        (parent or scene.collection).children.link(c)
    return group_cache[label]

def obj(name,data,group):
    o=bpy.data.objects.new(name,data)
    group.objects.link(o)
    return o

def family(key):
    if key in ('head','eyes','earL','earR','jaw','mouth','teeth'): return '02    Portrait'
    if key in ('crupper','desperado','flapR','flapL','charm'): return '05    Jewelry and scales'
    if key.startswith('tail'): return '04    Plume'
    if key in ('body','pelt','hip'): return '03    Ruff and coat'
    return '06    Legs and paws'

def attach(o,key,variant):
    o.parent=pivots[key]
    o['joint']=key
    o['wardrobe']=variant
    assets.append(o)

def build_meshes(g,variant,keys=None):
    for key,desc in source.items():
        if key not in g.layers or (keys is not None and key not in keys): continue
        batches=defaultdict(list)
        for label,vs,fs,cs,m,e,s in g.layers[key]:
            title=re.sub(r'([._ -][0-9]+)+$','',label)
            batches[title,round(m,4),round(e,4),s].append((vs,fs,cs))
        for (label,m,e,s),items in batches.items():
            verts,faces,colors=[],[],[]
            for vs,fs,cs in items:
                offset=len(verts)
                verts.extend(map(xyz,vs))
                faces.extend(tuple(i+offset for i in face) for face in fs)
                colors.extend(cs)
            name=f'{key} · {label}'
            me=bpy.data.meshes.new(name)
            me.from_pydata(verts,[],faces,shade_flat=not s)
            me.update()
            if me.validate(verbose=False): print('Sanitised',name)
            if len(me.vertices)!=len(colors): raise ValueError(name)
            attr=me.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='POINT')
            attr.data.foreach_set('color',[x for c in colors for x in (linear(c[0]),linear(c[1]),linear(c[2]),1.)])
            me.color_attributes.active_color=attr
            me.materials.append(pigment(label,m,e,key))
            group=family(key)
            o=obj(name,me,collection(group))
            attach(o,key,variant)
            o['metal']=m
            o['glow']=e
            o['smooth']=int(s)
            pieces[key].append(o)

def build_fur(g,variant,keys=None):
    for (key,label),s in g.hairs.items():
        if not s.sizes or (keys is not None and key not in keys): continue
        name=f'{key} · {label}'
        hair=bpy.data.hair_curves.new(name)
        hair.add_curves(s.sizes)
        hair.attributes['position'].data.foreach_set('vector',s.co)
        hair.attributes.new(name='radius',type='FLOAT',domain='POINT').data.foreach_set('value',s.radius)
        hair.attributes.new(name='Root',type='FLOAT_COLOR',domain='CURVE').data.foreach_set('color',s.roots)
        hair.attributes.new(name='Tip',type='FLOAT_COLOR',domain='CURVE').data.foreach_set('color',s.tips)
        hair.materials.append(fibres())
        o=obj(name,hair,collection('07    Groom · studio fibres'))
        attach(o,key,variant)

def generate():
    for key,j in source.items():
        o=pivots[key]=obj(key,None,collection('01    Pose controls'))
        o.empty_display_type='PLAIN_AXES'
        o.empty_display_size=.024
        o.parent=pivots.get(j['parent'])
        o.location=xyz(j['pivot'])
        o['campaign_part']=key
    base=Groom(source,density)
    if original:
        base.stock(DATA/'source.bin')
        build_meshes(base,'both')
    else:
        from model import assemble
        for g,variant,keys in assemble(base,source,density,DATA,preview):
            build_meshes(g,variant,keys)
            build_fur(g,variant,keys)
    print('Parts',len(pivots),'mesh layers',sum(map(len,pieces.values())),
        'fibres',sum(len(o.data.curves) for o in assets if o.type=='CURVES'),flush=True)

def set_pose(name,royal=True,expression='neutral'):
    # Start from a captured Godot pose so contact and equipment stay aligned.
    regular=name in ('beauty','shelf','unclad','portrait','regal')
    data=poses['stand' if regular else name]
    for key,j in data.items():
        pivot=pivots[key]
        pivot.matrix_basis=axes @ Matrix(j['matrix']) @ axes.transposed()
    if regular:
        for key in ('body','head','earL','earR','charm'):
            pivots[key].rotation_euler=(0,0,0)
            pivots[key].location=xyz(source[key]['pivot'])
        pivots['hip'].location.z=.376
        for j,(pitch,roll) in enumerate([(-1.11,.135),(.57,.18),(.72,.30),(.98,.52)]):
            pivots['tail'+str(j)].rotation_euler=(pitch,-roll,0.)
        if name=='portrait':
            for j,(pitch,roll) in enumerate([(-1.83,.04),(-.24,.06),(.27,.08),(.21,-.18)]):
                pivots['tail'+str(j)].rotation_euler=(pitch,-roll,0.)
        if name=='regal':
            pivots['head'].rotation_euler=(-.094,.036,-.256)
            pivots['earL'].rotation_euler=(-.11,-.07,.056)
            pivots['earR'].rotation_euler=(.045,-.086,.074)
            pivots['charm'].rotation_euler=(-.17,0,.032)
        if name in ('portrait','regal') and expression=='neutral' and not original:
            # A softer resting aperture. Keep the full eye for the six
            # expression studies and preserve all sampled game transforms.
            pivots['eyes'].scale.z=.899
            pivots['eyes'].location.z-=.003
    for o in assets:
        key=o['joint']
        visible=data[key]['show'] and (o['wardrobe']=='both' or (o['wardrobe']=='royal')==royal)
        if name=='unclad':
            if key in ('crupper','flapR','flapL','desperado'): visible=False
            if key=='pelt': visible=o['wardrobe']=='both' or (o['wardrobe']=='royal')==royal
        o.hide_render=o.hide_viewport=not visible
    if not original and (HERE/'expression.py').exists():
        from expression import expression_pose
        expression_pose(expression,pivots,assets,royal)
    bpy.context.view_layer.update()

def light(label,at,aim,energy,radius,shade):
    data=bpy.data.lights.new(label,'AREA')
    data.energy=energy
    data.shape='DISK'
    data.size=radius
    data.color=shade
    o=obj(label,data,stage)
    o.location=at
    point(o,aim)
    return o

def point(o,aim):
    o.rotation_euler=(Vector(aim)-o.location).to_track_quat('-Z','Y').to_euler()

def lighting():
    global stage
    stage=collection('08    Portrait studio')
    scene.world=bpy.data.worlds.new('Lilac dusk')
    scene.world.color=(.135,.152,.216)
    light('Key · silk',(-1.68,-2.5,2.65),(0,0,.49),151,1.83,(1,.855,.708))
    light('Fill · ice',(2.15,-1.85,1.51),(0,0,.5),95,2.45,(.68,.80,1))
    light('Edge · amber',(1.18,1.37,2.07),(0,0,.6),174,1.26,(1,.71,.48))
    light('Rim · violet',(-1.56,1.2,1.46),(0,0,.5),110,1.4,(.58,.64,1))
    # A continuous cove keeps the near-horizontal portraits off the horizon.
    # All cameras sit inside its radius so the same setup works from behind.
    from materials import backdrop
    sweep=[(2.,-.001),(4.,-.001),(5.5,-.001)]
    for i in range(1,23):
        a=i*math.pi/44
        sweep.append((5.5+1.45*math.sin(a),1.449-1.45*math.cos(a)))
    sweep.append((6.95,5.))
    floor=bpy.data.meshes.new('Ink · cyclorama')
    ring=96
    vs=[(r*math.cos(j*math.tau/ring),r*math.sin(j*math.tau/ring),z)
        for r,z in sweep for j in range(ring)]
    fs=[tuple(range(ring))]
    for i in range(len(sweep)-1):
        for j in range(ring):
            a=i*ring+j
            b=i*ring+(j+1)%ring
            fs.append((a,a+ring,b+ring,b))
    floor.from_pydata(vs,[],fs,shade_flat=False)
    floor.materials.append(backdrop())
    obj('Velvet · ink',floor,stage)

def configure():
    scene.render.engine='CYCLES'
    scene.cycles.device='CPU'
    if '--cuda' in args:
        prefs=bpy.context.preferences.addons['cycles'].preferences
        prefs.compute_device_type='CUDA'
        prefs.refresh_devices()
        for dev in prefs.devices:
            dev.use=dev.type=='CUDA' and '1080' in dev.name
            if dev.use:
                scene.cycles.device='GPU'
                print('Device',dev.name,flush=True)
        if scene.cycles.device!='GPU':
            print('GTX 1080 unavailable, using CPU',flush=True)
    scene.cycles.samples=samples
    scene.cycles.max_bounces=4
    scene.cycles.diffuse_bounces=2
    scene.cycles.glossy_bounces=2
    scene.cycles.use_denoising=True
    scene.render.image_settings.file_format='PNG'
    scene.render.use_persistent_data=',' in views
    scene.render.resolution_percentage=100
    scene.view_settings.view_transform='AgX'
    scene.view_settings.look='AgX - Medium High Contrast'

def camera(label):
    az,el,z,depth,height,ratio={
        'turn':(-35,8,.553,-.034,1.266,1.255),'side':(-82,6,.544,.136,1.245,1.54),
        'front':(0,4,.543,-.19,1.252,1.0),'reverse':(153,13,.532,.15,1.22,1.17),
        'show':(0,3,.496,-.24,1.123,.87),'silver':(-42,11,.541,-.01,1.272,1.31),
        'coat':(64,17,.55,.08,1.399,1.36),'rear':(192,27,.565,.21,1.15,1.23),
        'face':(-12,3,.66,-.393,.802,1.19),'head':(0,1,.66,-.396,.8,1.18),
        'muzzle':(-24,3,.595,-.504,.355,1.45),'eyes':(0,0,.649,-.51,.276,1.8),
        'profile':(76,3,.656,-.288,.818,1.12),'tiara':(-21,10,.82,-.364,.47,1.44),
        'high':(-45,51,.467,.035,1.62,1.24),'toe':(33,10,.183,-.116,.546,1.71),
        'tail':(-113,7,.69,.49,.922,1.17),'body':(61,8,.448,.052,.906,1.54),
        'cast':(-18,5,.574,-.16,1.335,1.08),'sit':(-26,7,.5,-.09,1.28,1.22),
        'speak':(-4,5,.619,-.26,.96,1.15),'tooth':(-21,16,1.32,-.27,.9,1.31),
        'action':(-72,10,.515,.24,1.23,1.75),'hurt':(-19,21,.336,-.0,1.06,1.52),
        'compare':(-32,8,.553,-.02,1.275,2.35),
        'glamour':(-12,2,.633,-.399,.885,1.12),'studies':(0,2,.641,-.386,.888,1.042),
        'portrait':(0,2,.624,-.383,.868,1.045),'bust':(-25,3,.581,-.38,1.026,1.15),
        'glance':(26,1,.633,-.373,.852,1.22),'mane':(-47,6,.602,-.37,.77,1.25),
        'game':(-25,48,.471,.024,1.73,1.17),
        'royal':(-36,8,.553,-.07,1.285,1.22),
        'twist':(38,8,.564,.075,1.284,1.29),
        'weave':(-57,9,.566,-.248,.633,1.5),
        'whiskers':(-19,0,.602,-.45,.475,1.57),
        # Matching panels for a studio sheet in the order of the reference.
        'lineFront':(0,4,.527,-.21,1.244,.807),
        'lineCast':(27,6,.566,.01,1.325,1.163),
        'lineSide':(88,4,.55,.149,1.286,1.429),
        'lineBack':(173,9,.504,.06,1.254,.838),
        'mask':(-12,1,.632,-.45,.431,1.42),
        'plume':(-113,7,.688,.51,.916,1.15),
        'fur':(-44,3,.647,-.339,.746,1.28),
    }[label]
    a,b=map(math.radians,(az,el))
    target=Vector((0,depth,z))
    cam=bpy.data.objects.get('View · '+label)
    if cam is None: cam=obj('View · '+label,bpy.data.cameras.new(label),stage)
    cam.data.type='ORTHO'
    cam.data.ortho_scale=height*max(ratio,1)
    cam.location=target+5.8*Vector((math.sin(a)*math.cos(b),-math.cos(a)*math.cos(b),math.sin(b)))
    point(cam,target)
    scene.camera=cam
    scene.render.resolution_y=size
    scene.render.resolution_x=round(size*ratio)
    scene.render.filepath=str(OUT/f'{tag}-{label}.png')
    return cam

if not loaded:
    generate()
    lighting()
else:
    stage=bpy.data.collections['08    Portrait studio']
    for o in bpy.data.objects:
        if 'campaign_part' in o: pivots[o['campaign_part']]=o
        if 'joint' in o:
            assets.append(o)
            if o.type=='MESH': pieces[o['joint']].append(o)
    if step=='validate':
        from display import validate
        validate(scene,pivots,assets,source)
        views='none'
    elif step=='export':
        # Preserve edits in the asset. Export the saved neutral frame with
        # each mesh's own local transform, even for parts hidden on frame 1.
        scene.frame_set(1)
        if not (DATA/'joints.json').exists():
            (DATA/'joints.json').write_text(json.dumps(source))
        views='none'
        baking=True
    elif not all('+' in v and v.split('+')[1].isdigit() for v in views.split(',')):
        if any('+' in v and v.split('+')[1].isdigit() for v in views.split(',')):
            raise ValueError('Render keyed frames and procedural poses in separate runs.')
        from display import unlock
        unlock()
        bpy.data.collections['07    Groom · studio fibres'].hide_viewport=False
    else:
        bpy.data.collections['07    Groom · studio fibres'].hide_viewport=False
configure()
if not loaded: set_pose('beauty',not original)
if baking:
    from bake import bake
    bake(pieces,DATA)
if compare:
    from display import compare_models
    compare_models(scene,pivots,ROOT)
for name in views.split(','):
    if name=='none': continue
    label,*spec=name.split('+')
    pose=spec[0] if spec else pose_name
    royal=not original and 'story' not in spec
    expression=spec[1] if len(spec)>1 and spec[1]!='story' else 'neutral'
    if pose.isdigit():
        if not loaded or step!='render': raise ValueError('Use -Step render for keyed frames.')
        scene.frame_set(int(pose))
    elif not compare: set_pose(pose,royal,expression)
    camera(label)
    scene.render.filepath=str(OUT/f'{tag}-{name}.png')
    print('RENDER',name,flush=True)
    bpy.ops.render.render(write_still=True)
if saving:
    from display import save_asset
    for label,content in (('joints',source),('poses',poses)):
        bpy.data.texts.new('Game · '+label+'.json').write(json.dumps(content,ensure_ascii=False))
    save_asset(ROOT,scene,pivots,assets,camera,set_pose)
