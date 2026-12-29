"""Editable stepped poses and a matched comparison from the saved model."""
import bpy
import math
from mathutils import Vector

# A flip book for posing, one second per study. Only the seven portrait
# expressions use studio shape keys. The action studies come from Godot.
STUDIES=[
    ('Royal',       'regal',    True, 'neutral'),
    ('Portrait',    'portrait', True, 'neutral'),
    ('Chin up',     'portrait', True, 'blink'),
    ('Unimpressed', 'portrait', True, 'sass'),
    ('Appalled',    'portrait', True, 'surprise'),
    ('Furious',     'portrait', True, 'angry'),
    ('Shades',      'portrait', True, 'sunglasses'),
    ('Smile',       'portrait', True, 'smile'),
    ('Spell',       'cast',     True, 'neutral'),
    ('Coat',        'unclad',   True, 'neutral'),
    ('Campaign',    'beauty',   False,'neutral'),
    ('No armour',   'bare',     False,'neutral'),
    ('Talk',        'talk',     False,'neutral'),
    ('Sit',         'sit',      False,'neutral'),
    ('Blink',       'blink',    False,'neutral'),
    ('Half blink',  'half',     False,'neutral'),
    ('Cast',        'cast',     False,'neutral'),
    ('Run',         'run',      False,'neutral'),
    ('Gather',      'crouch',   False,'neutral'),
    ('Leap',        'leap',     False,'neutral'),
    ('Land',        'land',     False,'neutral'),
    ('Bite',        'bite',     False,'neutral'),
    ('Injured',     'injured',  False,'neutral'),
    ('Idle',        'stand',    False,'neutral')]

def frames():
    for i,study in enumerate(STUDIES):
        yield (1+i*20,*study)

def guide(scene):
    note=bpy.data.texts.new('Donut · read me')
    note.write("""PRINCESS DONUT     /     PORTRAIT STUDIO

Scrub the timeline to the markers below. The poses are held for 20 frames.
They are still studies. Scrubbing between them does not simulate gameplay.
Return to frame 1 for the complete royal outfit or 201 for the campaign.

Frame    Study
""")
    for f,title,pose,royal,expression in frames():
        note.write(f'{f:3}      {title}\n')
    note.write("""
The active camera shows the whole figure. For expressions use the camera
named View · portrait. Select a camera in 08 and press Ctrl Numpad 0.
Use View · tooth for the elevated bite pose. All cameras are orthographic.

01 contains the same parent pivots as the game. Turn on overlays to see
their axes. Select head, jaw, earL or tail0 to pose a connected group.
The meshes are separate editable objects. The eye, whisker and lip shape
keys are on those meshes. Each mesh stores its own point colour, Pigment.
Choose solid vertex colours to model, then use Cycles for the fine coat.
07 contains the editable Hair Curves with Root and Tip colour attributes.
It is disabled in solid view to keep orbiting light. Enable the monitor
icon on 07 to comb the fibres. The render includes the fibres.

No add-on, external texture, driver or auto-run script is needed.
The .blend is the editable model. In the game, joint transforms and
equipment visibility come from the existing actor. See tools/donut in
the project for rebuilding the game surfaces from an edited file.
""")
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type=='TEXT_EDITOR':
                area.spaces.active.text=note

def save_asset(root,scene,pivots,assets,camera,set_pose):
    from expression import keyframe
    scene.name='Donut · The royal portrait'
    scene.render.fps=20
    scene.frame_start=1
    scene.frame_end=len(STUDIES)*20
    scene.timeline_markers.clear()
    bpy.context.preferences.edit.keyframe_new_interpolation_type='CONSTANT'
    for f,title,pose,royal,expression in frames():
        set_pose(pose,royal,expression)
        scene.timeline_markers.new(title,frame=f)
        for key,o in pivots.items():
            for prop in ('location','rotation_euler','scale'):
                o.keyframe_insert(data_path=prop,frame=f)
        for o in assets:
            if o['wardrobe']=='both' and o['joint'] not in (
                    'eyes','teeth','mouth','crupper','flapL','flapR','pelt','desperado','charm'):
                continue
            for prop in ('hide_render','hide_viewport'):
                o.keyframe_insert(data_path=prop,frame=f)
        keyframe(assets,f)
    scene.frame_set(1)
    guide(scene)
    for name in ('head','portrait','glamour','mane','front','side','coat','reverse','show',
            'cast','sit','action','tooth','tail','toe','game','turn','royal'):
        camera(name)
    scene.cycles.device='CPU'
    scene.cycles.samples=32
    scene.render.use_persistent_data=False
    scene.render.resolution_x=1562
    scene.render.resolution_y=1280
    scene.render.filepath='//Donut.png'
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active=pivots['hip']
    bpy.data.collections['07    Groom · studio fibres'].hide_viewport=True
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            sp=area.spaces.active
            sp.overlay.show_overlays=False
            sp.shading.color_type='VERTEX'
            sp.shading.light='STUDIO'
            sp.shading.show_cavity=True
            sp.shading.cavity_type='WORLD'
            sp.region_3d.view_location=(0.,-.034,.553)
            sp.region_3d.view_distance=2.08
            sp.region_3d.view_rotation=scene.camera.rotation_euler.to_quaternion()
            sp.region_3d.view_perspective='ORTHO'
    # Keep cameras available for selection in the outliner.
    for o in bpy.data.collections['08    Portrait studio'].objects:
        o.hide_select=o.type!='CAMERA'
    bpy.context.preferences.filepaths.save_version=0
    # Windows shell thumbnails use the machine profile independent of
    # HOME and APPDATA. No thumbnail is needed for this headless save.
    bpy.context.preferences.filepaths.file_preview_type='NONE'
    target=root/'models'
    target.mkdir(exist_ok=True)
    (target/'.gdignore').touch()
    bpy.ops.wm.save_as_mainfile(filepath=str(target/'Donut.blend'),compress=True)

def validate(scene,pivots,assets,source):
    """Validate the reopened file without regenerating or forcing any poses."""
    import expression
    assert set(pivots)==set(source)
    assert scene.camera and scene.camera.name in ('View · turn','View · royal')
    assert not bpy.data.libraries and not bpy.utils.blend_paths(absolute=True)
    assert not any(o.animation_data and o.animation_data.drivers for o in bpy.data.objects)
    for key,node in pivots.items():
        assert node.parent==pivots.get(source[key]['parent']),key
    for o in assets:
        assert o.parent==pivots[o['joint']],o.name
        if o.type=='MESH':
            assert o.data.color_attributes.get('Pigment') and o.data.polygons,o.name
        else:
            assert o.type=='CURVES' and o.data.attributes.get('Root') and o.data.attributes.get('Tip'),o.name
    assert len(scene.timeline_markers)==len(STUDIES)
    fibres=sum(len(o.data.curves) for o in assets if o.type=='CURVES')
    print('Saved layers',len(assets),'pivots',len(pivots),'fibres',fibres,flush=True)
    for f,title,pose,royal,expr in frames():
        scene.frame_set(f)
        assert scene.timeline_markers[title].frame==f
        expression.validate(assets,expr,royal)
        meshes=[o for o in assets if not o.hide_render and o.type=='MESH']
        assert all(o['wardrobe'] in ('both','royal' if royal else 'story') for o in meshes),title
        visible={o['joint'] for o in meshes}
        assert {'body','head','pawlegL','pawarmR','tail3','earL','jaw'} <= visible,title
        assert ('pelt' in visible)==(pose in ('unclad','bare')),title
        assert ('crupper' in visible)==(pose not in ('unclad','bare')),title
        assert ('eyes' in visible)==(expr!='blink'),title
        for o in pivots.values():
            assert all(math.isfinite(v) for row in o.matrix_world for v in row),o.name
        print('Verified frame',f,title,len(meshes),flush=True)
    scene.frame_set(1)

def unlock():
    # In-memory only. Explicit named renders must be independent of the
    # stored timeline, whose keys Cycles would evaluate again on render.
    for o in list(bpy.data.objects)+list(bpy.data.shape_keys):
        if o.animation_data: o.animation_data_clear()

def compare_models(scene,pivots,root):
    # Append the saved character into the untouched source rig's studio.
    # Both figures retain identical joint transforms, lens and orientation.
    with bpy.data.libraries.load(str(root/'models/Donut.blend'),link=False) as (src,dst):
        dst.collections=[c for c in src.collections if c[:2] in {'01','02','03','04','05','06','07'}]
    for c in dst.collections: scene.collection.children.link(c)
    others=[o for c in dst.collections for o in c.objects]
    rig={o['campaign_part']:o for o in others if 'campaign_part' in o}
    assert set(rig)==set(pivots)
    unlock()
    for key,node in rig.items():
        node.matrix_basis=pivots[key].matrix_basis.copy()
    for o in others:
        if o.get('studio_only'):
            o.hide_render=True
        elif 'wardrobe' in o:
            o.hide_render=o['wardrobe']=='royal' or o['joint'] in ('pelt','teeth','mouth')
    angle=math.radians(-32)
    axis=Vector((math.cos(angle),math.sin(angle),0))
    rig['hip'].location+=axis*.736
    pivots['hip'].location-=axis*.736
    bpy.context.view_layer.update()
