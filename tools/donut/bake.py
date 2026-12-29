"""Bake the neutral Blender meshes into indexed Godot joint-local surfaces.

The game shader reads sRGB paint from COLOR and metal/glow from UV. The full
groom stays in the .blend. A sparse sample follows the same guides in game.
"""
from array import array
from os import environ
import re
from struct import pack
import bpy
from groom import god
import game_fur


def srgb(c):
    return 12.92*c if c <= .0031308 else 1.055*c**(1/2.4)-.055


def surface(items, groom):
    positions, normals, colors, props = (array('f') for _ in range(4))
    indices = array('I')
    field = game_fur.mask_field(items, srgb) if groom else None
    for item in items:
        if item.type == 'CURVES':
            game_fur.append(item, positions, normals, colors, props, indices, srgb, field)
            continue
        mesh = item.data
        pigment = mesh.color_attributes['Pigment']
        if pigment.domain != 'POINT':
            raise ValueError('Expected vertex pigment on ' + item.name)
        # Hidden outfits can still have an old dependency-graph world matrix.
        # Use the authored local transform, independent of the displayed pose.
        local = item.matrix_parent_inverse @ item.matrix_basis
        normal_matrix = local.to_3x3().inverted().transposed()
        reverse = normal_matrix.determinant() > 0
        uv = item['metal'], item['glow']
        smooth = item['smooth']
        soften = groom and game_fur.soft_coat(item)
        mesh.calc_loop_triangles()
        seen = {}
        for tri in mesh.loop_triangles:
            if tri.area < 1e-12:
                continue
            for j in (reversed(tri.vertices) if reverse else tri.vertices):
                ident = j if smooth else (j, tri.polygon_index)
                if ident not in seen:
                    v = mesh.vertices[j]
                    n = v.normal if smooth and v.normal.length > .01 else tri.normal
                    seen[ident] = len(positions)//3
                    p = god(local @ v.co)
                    direction = god((normal_matrix @ n).normalized())
                    positions.extend(p)
                    normals.extend(game_fur.soft_normal(item['joint'], p, direction) if soften else direction)
                    r, g, b, _ = pigment.data[j].color
                    colors.extend((srgb(r), srgb(g), srgb(b), 1.))
                    props.extend(uv)
                indices.append(seen[ident])
    return b''.join(a.tobytes() for a in (positions, normals, colors, props, indices)), len(positions)//3, len(indices)


def bake(pieces, data):
    """Set DONUT_GAME_FUR=0 to inspect the solid locks without the fine coat."""
    mode = environ.get('DONUT_GAME_FUR','1')
    if mode == 'compare':
        _write(pieces, data/'control.bin', False)
    _write(pieces, data/'surfaces.bin', mode != '0')


def _write(pieces, target, groom):
    """Store identical joint buffers once, including identical outfit layers."""
    scratch = target.with_suffix('.tmp')
    guides = {}
    if groom:
        for o in bpy.data.objects:
            if o.type == 'CURVES' and 'joint' in o and game_fur.limit(o):
                guides.setdefault(o['joint'], []).append(o)
    totals = [0, 0]
    with scratch.open('wb') as f:
        f.write(b'DNT1')
        for key, objects in pieces.items():
            meshes = [o for o in objects if not o.get('studio_only')]
            if not meshes:
                continue
            meshes.extend(guides.get(key, ()))
            # Reopening the .blend alphabetises IDs. Blender's .001 suffix
            # otherwise puts Toe fringes before Toe on only one costume and
            # stores two bytewise-different copies of the same hind paw.
            meshes.sort(key=lambda item: re.sub(r'\.\d{3,}$','',item.name))
            story = [o for o in meshes if o['wardrobe'] in ('both', 'story')]
            royal = [o for o in meshes if o['wardrobe'] in ('both', 'royal')]
            first = surface(story, groom)
            second = first if story == royal else surface(royal, groom)
            totals[0] += first[2]//3
            totals[1] += second[2]//3
            blocks = ((3, first),) if first == second else ((1, first), (2, second))
            for mask, (payload, count, size) in blocks:
                if not count or len(key.encode()) >= 24:
                    raise ValueError('Invalid joint ' + key)
                f.write(pack('<24sIII', key.encode(), mask, count, size))
                f.write(payload)
                print('Bake', key, {1:'story', 2:'royal', 3:'both'}[mask], count, size//3)
    scratch.replace(target)
    print('Game triangles, including hidden gear: story', totals[0], 'royal', totals[1], flush=True)
