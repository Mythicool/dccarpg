"""Low-cost, directional coat details sampled from the editable hair curves.

Each chosen guide contributes a short tapered, outward-facing ribbon. Paint,
normal and joint binding all use the existing opaque game material. No alpha
discard, extra nodes or extra draw calls.
"""
from mathutils import Vector
from mathutils.kdtree import KDTree
from groom import god


def outwards(joint, position):
    """Local coat normal on the broader volume underneath a group of locks."""
    x, y, z = position
    if joint == 'head':
        return Vector((x*.76, y-.016, z-.012)).normalized()
    if joint == 'jaw':
        return Vector((x*.68, y+.012, z-.083)).normalized()
    if joint in ('pelt', 'body'):
        return Vector((x, y, z*.43)).normalized()
    if joint.startswith('ear'):
        return Vector((x-(.05 if joint == 'earR' else -.05), (y-.074)*.65, (z-.018)*1.85)).normalized()
    if joint.startswith('tail'):
        return Vector((x, (y-.09)*.33, z)).normalized()
    return Vector((x, y*.1, z)).normalized()


def soft_coat(o):
    if 'Fur |' not in o.name: return False
    return not any(x in o.name for x in ('undercoat','Whisker pads','chin','bridge','Ribcage','Toe','Paw','Hock','Foreleg'))


def soft_normal(joint, p, normal):
    # Keep the sculpted ridges while softening a dark crease between tufts.
    n = Vector(normal)
    target = outwards(joint, p)
    return n.lerp(target, .44).normalized()


def mask_field(items, srgb):
    """A sparse preview strand should pick up the paint under its root."""
    for o in items:
        if o.type != 'MESH' or 'Persian undercoat' not in o.name: continue
        local = o.matrix_parent_inverse @ o.matrix_basis
        mesh = o.data
        pigment = mesh.color_attributes['Pigment'].data
        field = KDTree(len(mesh.vertices))
        paint = []
        for i, v in enumerate(mesh.vertices):
            field.insert(god(local @ v.co), i)
            paint.append(Vector(tuple(srgb(c) for c in pigment[i].color[:3])))
        field.balance()
        return field, paint


def limit(o):
    if 'Guard hairs' in o.name:
        joint = o['joint']
        if joint.startswith('tail'): return 350 if joint == 'tail3' else 225
        if joint.startswith('ear'): return 90
        return {'head':1460, 'body':710, 'pelt':260, 'jaw':240}.get(joint, 0)
    if 'Mask · field lines' in o.name: return 735
    if 'Cap · silk parting' in o.name: return 225
    if 'Velvet · muzzle' in o.name: return 145
    if 'Velvet · nose break' in o.name: return 95
    if 'Blink · soft eyelids' in o.name: return 155
    if 'Cheek · wisps' in o.name: return 325
    if 'Chin · down' in o.name: return 135
    return 0


def append(o, positions, normals, colors, props, indices, srgb, field):
    hair = o.data
    joint = o['joint']
    count = len(hair.curves)
    budget = min(count, limit(o))
    if not budget: return
    local = o.matrix_parent_inverse @ o.matrix_basis
    offsets = hair.curve_offset_data
    points = hair.attributes['position'].data
    radius = hair.attributes['radius'].data
    roots = hair.attributes['Root'].data
    tips = hair.attributes['Tip'].data
    fine = 'Guard hairs' not in o.name
    for i in range(budget):
        # Stratified sampling distributes guides over every visible clump.
        j = (2*i+1)*count//(2*budget)
        start, stop = offsets[j].value, offsets[j+1].value
        if stop-start < 3: continue
        steps = 2 if fine or stop-start == 3 else 3
        path = [Vector(god(local @ points[start + round(t*(stop-start-1)/steps)].vector))
                for t in range(steps+1)]
        if joint == 'body':
            # Sample only guides that remain above the compressed cushion
            # and the ground at maximum landing pitch.
            if min(.95*p.y+.317*p.z-.008*abs(p.x) for p in path) < -.307: continue
            if min(.997*p.y-.076*p.z for p in path) < -.311: continue
        a, b = roots[j].color, tips[j].color
        root = Vector(tuple(srgb(c) for c in a[:3]))
        tip = Vector(tuple(srgb(c) for c in b[:3]))
        brow = joint == 'head' and abs(path[0].x) < .19 and path[0].y > .05 and path[0].z > .105
        width = radius[start].value * (1.77 if fine or brow else 2.48)
        for k, p in enumerate(path):
            t = k/steps
            tangent = (path[min(k+1,steps)] - path[max(0,k-1)]).normalized()
            outward = outwards(joint,p)
            side = tangent.cross(outward).normalized()
            normal = outward.lerp(side.cross(tangent), .37).normalized()
            half_width = width * (.62 if k == 0 else 1.-t*t)
            color = root.lerp(tip,t)
            if field and (fine or brow):
                _, index, distance = field[0].find(p)
                amount = (.74 if brow else .48) * max(0.,1.-distance/.032)
                color = color.lerp(field[1][index], amount)
            base = len(positions)//3
            for sign in ((0,) if k == steps else (-1, 1)):
                positions.extend(p + side*(sign*half_width))
                normals.extend(normal)
                colors.extend((*color,1.))
                props.extend((0.,0.))
            if k:
                indices.extend((base-2,base,base-1))
                if k != steps: indices.extend((base-1,base,base+1))
