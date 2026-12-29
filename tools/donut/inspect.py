"""Small compatibility probe for Blender's native hair data block."""
import bpy
from pathlib import Path
print('Blender',bpy.app.version_string,'temp',bpy.app.tempdir)
print('Hair', [name for name in dir(bpy.data) if 'curve' in name])
h=bpy.data.hair_curves.new('Test')
print([i for i in dir(h) if not i.startswith('_')])
h.add_curves([3,3,3])
print('Hair',[(x.name,x.domain,x.data_type) for x in h.attributes])
print('Curve point',dir(h.points[0]))
print('Curve',dir(h.curves[0]))
print('Options', [(k,str(getattr(bpy.context.scene.cycles,k))) for k in dir(bpy.context.scene.cycles) if 'curve' in k or 'hair' in k])
print('Cycles', [p for p in dir(bpy.context.scene) if 'hair' in p or 'curve' in p])
print('Adapters',bpy.context.preferences.addons['cycles'].preferences.get_device_types(bpy.context))
print('Render',bpy.context.scene.render.engine)
print('Scene',bpy.context.scene.view_settings.view_transform)
