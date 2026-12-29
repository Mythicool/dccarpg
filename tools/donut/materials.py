"""Studio lighting response over the same vertex pigments used in the game."""
from functools import lru_cache
import re
import bpy

def standard(label):
    mat=bpy.data.materials.new(label)
    if mat.node_tree is None: mat.use_nodes=True
    t=mat.node_tree
    shader=t.nodes.get('Principled BSDF')
    return mat,t,shader

def plain(label,c,r):
    mat,t,shader=standard(label)
    shader.inputs['Base Color'].default_value=(*c,1)
    shader.inputs['Roughness'].default_value=r
    return mat

def backdrop():
    """Ground contact and a subtly illuminated roll of plum paper."""
    mat,t,s=standard('Set · plum paper')
    s.inputs['Roughness'].default_value=.92
    s.inputs['Specular IOR Level'].default_value=.17
    s.inputs['Base Color'].default_value=(.031,.029,.055,1)
    pos=t.nodes.new('ShaderNodeNewGeometry')
    pos.location=(-1180,100)
    xyz=t.nodes.new('ShaderNodeSeparateXYZ')
    xyz.location=(-940,100)
    ramp=t.nodes.new('ShaderNodeValToRGB')
    ramp.location=(-615,120)
    ramp.color_ramp.interpolation='EASE'
    a,b=ramp.color_ramp.elements
    a.color=(.004,.003,.009,1)
    b.color=(.008,.007,.022,1)
    ramp.color_ramp.elements.new(.27).color=(.039,.026,.066,1)
    t.links.new(pos.outputs['Position'],xyz.inputs[0])
    t.links.new(xyz.outputs['Z'],ramp.inputs[0])
    t.links.new(ramp.outputs['Color'],s.inputs['Emission Color'])
    s.inputs['Emission Strength'].default_value=1.
    return mat

def pigment(label,metal,glow,joint):
    l=label.lower()
    family='Velvet'
    if l.startswith('fur |') or joint.startswith(('leg','arm','paw','tail','ear')): family='Fur'
    if metal>=.36: family='Metal'
    elif joint=='eyes': family='Eye'
    if re.search('gem|crystal|amethyst|stone|marquise|briolette|diamond|sapphire|jewel|lens',l): family='Jewel'
    if re.search('pearl|enamel|opal',l): family='Pearl'
    if re.search('pad |inner ear|nasal|nose|tongue|lip |nostril',l): family='Skin'
    if re.search('iris|retina|pupil',l): family='Iris'
    if l.startswith('nose |'): family='Nose'
    if re.search('whisker wells|vibriss',l): family='Silk'
    if re.search('lash|eyelid|kohl|crease',l): family='Lid'
    if l.startswith('shades | ') and 'lens' in l: family='Lens'
    return _pigment(family,metal,glow)

@lru_cache(None)
def _pigment(family,metal,glow):
    mat,t,s=standard(f'{family}  /  {metal:.2f}  /  {glow:.2f}')
    s.inputs['Metallic'].default_value=.85*metal
    s.inputs['Roughness'].default_value={'Eye':.32,'Lid':.53,'Iris':.42,'Silk':.54,
        'Jewel':.19,'Metal':.285,'Pearl':.24,'Skin':.49,'Nose':.38,'Velvet':.73,'Fur':.72,'Lens':.245}[family]
    s.inputs['Specular IOR Level'].default_value={'Eye':.15,'Iris':.095,'Fur':.21,'Lid':.17,'Lens':.105}.get(family,.39)
    p=t.nodes.new('ShaderNodeVertexColor')
    p.layer_name='Pigment'
    p.location=(-680,400)
    t.links.new(p.outputs[0],s.inputs['Base Color'])
    if glow:
        t.links.new(p.outputs[0],s.inputs['Emission Color'])
        s.inputs['Emission Strength'].default_value=glow
    if family=='Fur':
        s.inputs['Sheen Weight'].default_value=.135
        s.inputs['Sheen Roughness'].default_value=.63
    if family=='Pearl':
        s.inputs['Coat Weight'].default_value=.34
        s.inputs['Coat Roughness'].default_value=.16
    if family in ('Skin','Nose'):
        s.inputs['Subsurface Weight'].default_value=.067
        s.inputs['Subsurface Scale'].default_value=.005
    if family=='Nose':
        s.inputs['Coat Weight'].default_value=.19
        s.inputs['Coat Roughness'].default_value=.21
    if family in ('Velvet','Fur','Skin','Nose'):
        coords=t.nodes.new('ShaderNodeTexCoord')
        coords.location=(-1140,-24)
        noise=t.nodes.new('ShaderNodeTexNoise')
        noise.inputs['Scale'].default_value=670. if family=='Fur' else 455.
        noise.inputs['Detail'].default_value=2.75
        noise.location=(-850,-24)
        t.links.new(coords.outputs['Object'],noise.inputs['Vector'])
        bump=t.nodes.new('ShaderNodeBump')
        bump.location=(-394,-11)
        bump.inputs['Distance'].default_value=.00058
        bump.inputs['Strength'].default_value=.385
        t.links.new(noise.outputs['Fac'],bump.inputs['Height'])
        t.links.new(bump.outputs['Normal'],s.inputs['Normal'])
    return mat

@lru_cache(None)
def fibres():
    mat,t,s=standard('Cashmere · root to tip')
    root=t.nodes.new('ShaderNodeAttribute')
    root.attribute_name='Root'
    root.location=(-900,140)
    tip=t.nodes.new('ShaderNodeAttribute')
    tip.attribute_name='Tip'
    tip.location=(-900,-110)
    action=t.nodes.new('ShaderNodeHairInfo')
    action.location=(-900,460)
    blend=t.nodes.new('ShaderNodeMixRGB')
    blend.location=(-420,220)
    t.links.new(action.outputs['Intercept'],blend.inputs[0])
    t.links.new(root.outputs['Color'],blend.inputs[1])
    t.links.new(tip.outputs['Color'],blend.inputs[2])
    s.inputs['Roughness'].default_value=.64
    s.inputs['Specular IOR Level'].default_value=.21
    s.inputs['Sheen Weight'].default_value=.1
    t.links.new(blend.outputs[0],s.inputs['Base Color'])
    return mat
