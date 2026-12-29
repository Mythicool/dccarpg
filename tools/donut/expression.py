"""Donut's portrait poses. All animation data lives on native Blender channels.

The standard blink, speech and bite remain part of the game hierarchy. For
close-ups, fitted eyelids slide over the cornea and an articulated mouth
includes a curled tongue, both rows of teeth and a continuous vermilion rim.
The extra pieces are separate from the neutral geometry used by Godot.
"""
from collections import defaultdict
from math import sin, cos, asin, pi, sqrt, exp
from random import Random
from pathlib import Path

import bpy
from mathutils import Euler
from groom import Groom, mix, rgb, tint, ease, linear, xyz, god
from peltface import mm, skin, samples, pigment as mask
from muzzle import cord, bead
from materials import pigment
from gaze import rim, depth

PITCH = {
    # pitch, roll, yaw, ear splay, ear inclination, jaw pitch, jaw drop (mm)
    'neutral':    (0, 0, 0, 0, 0, 0, 0),
    'blink':      (-.395, -.021, .03, .086, -.044, 0, 0),
    'sass':       (.055, -.073, .188, -.035, .014, 0, 0),
    'surprise':   (-.035, .009, .031, -.097, .038, .31, 17),
    'angry':      (.111, .013, -.016, .75, -.42, .36, 18),
    'sunglasses': (-.061, .025, 0, -.028, .046, 0, 0),
    'smile':      (-.085, .067, -.064, .08, -.05, 0, 0),
}
LIDS = ('blink','sass','angry')
MOUTH = ('surprise','angry')


def orbit():
    outer, inner = rim(1,0), rim(1,pi)
    return (.5*(outer[0]+inner[0]), 32+.5*(outer[1]+inner[1]),
            .5*(outer[0]-inner[0]), .5*(rim(1,pi/2)[1]-rim(1,-pi/2)[1]))


def eyelids(g, pose):
    """Draw the lid in shell coordinates, using the same lens as gaze.py."""
    cx,cy,w,h=orbit()
    for s in (-1,1):
        rng=Random(923+s)
        def at(u,t,bump=0):
            x=s*(cx+w*u)
            # u runs from tear duct to temple. The angry crease falls toward
            # the nose; the left and right lids disagree in the sidelong look.
            if pose=='blink':
                edge=cy-4-10*u*u+4*u
            elif pose=='sass':
                edge=cy-2+8*u+4*u*u+2*s
            else:
                edge=cy-6+31*u+6*u*u
            ytop=cy+h*(2.03-.33*u*u)+10*u
            ybot=cy-h*(1.82-.34*u*u)+8*u
            y=edge+(ytop-edge)*t if t>=0 else edge+(edge-ybot)*t
            skin_z=skin(x,y)
            lens=depth(x,y)
            # A soft maximum joins the corneal shell and the orbital fur.
            z=.5*(skin_z+lens+sqrt((skin_z-lens)**2+44))
            r=sqrt(u*u+((y-cy-.16*(abs(x)-cx))/h)**2)
            if pose=='blink':
                z=skin_z+.19*(z-skin_z)
                seam=1-ease((r-.76)/.81)
                lift=2.9
            else:
                seam=1-ease((r-1.05)/.63)
                lift=4.3+2.1*sin(pi*abs(t))
            z=skin_z-3.8+seam*(1-ease((abs(t)-.68)/.32))*(z-skin_z+3.8+lift)
            return x,y,z+bump

        for direction in (1,-1):
            # The lower lid is only needed in the closed-eye pose.
            title='Fur | Upper orbit' if direction==1 else 'Fur | Lower orbit'
            cols,rows=80,23
            verts,faces,colors=[],[],[]
            for j in range(rows):
                t=j/(rows-1)
                for i in range(cols+1):
                    u=3.16*(i/cols-.5)
                    relief=.19*sin(i*.57-j*1.6)+.12*sin(i*.66+j*2.1)
                    x,y,z=at(u,direction*t,relief)
                    verts.append(mm((x,y,z)))
                    if direction>0:
                        c=mix(rgb('704326'),rgb('e3a15a'),ease((t+.01)/.18))
                        c=mix(c,rgb('724026'),ease((t-.13)/.26))
                        c=mix(c,rgb('c57b43'),ease((t-.39)/.26))
                    else:
                        c=mix(rgb('99562b'),rgb('563022'),ease((t-.02)/.27))
                        c=mix(c,rgb('a75d35'),ease((t-.3)/.33))
                    # Continue the actual Persian mask over the eyelid rather
                    # than ending a solid block of colour against the socket.
                    yc=cy+8.7*u+h*t*direction*1.92
                    a=asin(max(-1,min(1,x/samples(yc)[0])))
                    edge=mask(x,yc,skin(x,yc),a)
                    c=mix(c,edge,ease((sqrt(u*u+(1.9*t)**2)-.76)/.56))
                    colors.append(tint(c,1+.11*relief+.046*sin(i*1.1-2.81*j)))
                    if j and i:
                        k=len(verts)-1
                        f=(k-cols-2,k-cols-1,k,k-1)
                        faces.append(f if s*direction>0 else f[::-1])
            g.mesh(title,verts,faces,colors)
        # The dark margin curls outward into an almond-shaped corner.
        path=[at(-1.13+2.38*i/40,0,1.3) for i in range(41)]
        sizes=[.1+4.52*sin(i*pi/40)**.56 for i in range(41)]
        cord(g,'Lash | Inner edge',path,sizes,'20151a',8)
        # Swept, tapered guard hairs break up the ridge against the mask.
        for j in range(64):
            u0=rng.uniform(-1.07,.79)
            slope=rng.uniform(.17,.48)
            t0=rng.uniform(.066,.49)
            swing=rng.uniform(.04,.29)
            pts=[at(u0+t*slope,t0+t*swing,-.45+1.55*sin(pi*t)+.63*t)
                 for t in (0,.28,.57,.83,1)]
            shade=('d48747','9e572a','f7c37e') if t0<.22 else ('9e572a','824120','48251c')
            cord(g,'Fur | Lid feathering',pts,[.16,.72,.76,.43,.045],rng.choice(shade),4)
        if pose=='blink':
            for j in range(127):
                u0=rng.uniform(-1.04,.8)
                slope=rng.uniform(.29,.57)
                t0=rng.uniform(.051,.49)
                swing=rng.uniform(-.09,.086)
                pts=[at(u0+t*slope,-t0+t*swing,-.56+1.35*sin(pi*t)+.65*t)
                     for t in (0,.28,.57,.83,1)]
                shade=('c38a43','aa5a2a','ce8045') if t0<.18 else ('824529','784627','432724')
                cord(g,'Fur | Closed lashes',pts,[.12,.84,.78,.43,.05],rng.choice(shade),4)


def mouth(g, pose):
    """A narrow gasp and a broad snarl, sharing a single set of mouth parts."""
    snarl=pose=='angry'
    # At each height, vary the width and depth of the rim independently.
    # A recessed, dark palate turns over the top of the tongue at the back.
    shape=[
        (0, .6, 253), (.08, 28 if snarl else 10, 251),
        (.21, 48 if snarl else 18, 249),
        (.38, 54 if snarl else 26, 245),
        (.60, 42 if snarl else 37, 237),
        (.81, 34 if snarl else 44, 230),
        (.916, 26 if snarl else 38, 227), (.978, 17 if snarl else 19, 225),
        (1, .6, 225)]
    def cavity(t,u):
        half,z=samples(t,shape)
        x=u*half
        y=-65-t*(90 if snarl else 81)
        if not snarl: y-=u*u*7*ease((t-.51)/.4)
        z-=.0045*x*x+17*sin(pi*t)**1.55*(1-u*u)
        return x,y,z
    verts,faces,colors=[],[],[]
    steps=32
    for i in range(steps+1):
        t=i/steps
        for j in range(25):
            u=j/12-1
            x,y,z=cavity(t,u)
            verts.append(mm((x,y,z)))
            c=mix(rgb('67212d'),rgb('1e0c13'),(1-abs(u)**1.7)*sin(pi*t)**.48)
            colors.append(c)
            if i and j:
                p=len(verts)-1
                faces.append((p-26,p-1,p,p-25))
    g.mesh('Lip | Palate',verts,faces,colors)
    # Join the opening continuously to the cheeks, including under the chin.
    # The panels fold back toward the mandible; from the side this forms the
    # volume behind the mouth and conceals the collar through an open jaw.
    def cheek(t,s,r):
        x,y,z=cavity(t,s)
        x+=s*67*r*sin(pi*t)**.55
        y+=29*r*cos(pi*t)
        z-=1.76+10*r+(64-12*t)*r*r
        return x,y,z
    around=[(j/steps,1) for j in range(steps+1)]
    around.extend((j/steps,-1) for j in range(steps,-1,-1))
    verts,faces,colors=[],[],[]
    n=len(around)
    for i in range(13):
        r=i/12
        for j,(t,s) in enumerate(around):
            verts.append(mm(cheek(t,s,r)))
            c=mix(rgb('7c4531'),rgb('f4d5a5'),ease(r/.24))
            c=mix(c,rgb('c99a61'),.68*ease((r-.51)/.46))
            colors.append(tint(c,1+.038*sin(j*2.02-i*.37)))
            if i:
                a=(i-1)*n+j
                b=(i-1)*n+(j+1)%n
                faces.append((a,b,b+n,a+n))
    g.mesh('Fur | Open jaw',verts,faces,colors)
    g.tube('Lip | Fold',[mm(cavity(t,s)) for t,s in around],
           [.003+.0015*sin(t*pi) for t,s in around],'39171b',8,closed=True)
    for s in (-1,1):
        rng=Random(1242+s)
        for i in range(106):
            t=rng.uniform(.23,.996)
            r=rng.uniform(.037,.39)
            sweep=rng.uniform(.08,.24)*(1-t)**.53
            spread=rng.uniform(.24,.59)
            pts=[]
            for f in (0,.26,.57,.84,1):
                x,y,z=cheek(min(.998,t+f*sweep),s,r+f*spread)
                pts.append((x,y,z-.75+f*.82+1.95*sin(pi*f)))
            hue=rng.choice(('edc890','ffedcb','fae2b2','e4b37c'))
            cord(g,'Fur | Lip tufts',pts,[.22,.81,.91,.48,.04],hue,4)
        seam=[cavity(j/steps,s) for j in range(steps+1)]
        cord(g,'Lip | Warm edge',[(x-s*2.6,y,z+1.5) for x,y,z in seam],
             [.1+1.37*sin(pi*j/steps)**.6 for j in range(steps+1)],'a05445',6)
    # The tongue rolls out of the lining of the mouth. Keep a shallow groove
    # along the midline, a divided tip and a narrow wet catchlight.
    verts,faces,colors=[],[],[]
    for j in range(15):
        v=j/14
        t=.969-.358*v
        w,_=samples(t,shape)
        half=(18+9*sin(pi*v)**.46)*(1-.72*v**8)
        for i in range(25):
            u=i/12-1
            x,y,z=cavity(t,u*half/w)
            mid=exp(-(u/.15)**2)
            crest=(sin(pi*v)*(1-u*u))**.43
            y-=1.5*mid*v*v
            z+=-1.15+12*crest-1.2*mid*v
            c=mix(rgb('862a32'),rgb('e3746b'),ease(v/.6))
            c=mix(c,rgb('ffc9aa'),.55*exp(-((abs(u)-.39)/.27)**2-((v-.7)/.064)**2))
            colors.append(tint(c,1-.135*v*mid))
            verts.append(mm((x,y,z)))
            if i and j:
                p=len(verts)-1
                faces.append((p-26,p-25,p,p-1))
    g.mesh('Tongue | Curled tip',verts,faces,colors)
    for s in (-1,1):
        x=21 if snarl else 28
        y1=-149 if snarl else -141
        ivory=[rgb(c) for c in ('b97659','f2cb9e','ffedc8','fff6d7','fff5d3') for _ in range(10)]
        cord(g,'Ivory | Lower canines',[(s*x,y1,224),(s*(x+.8),y1+4,228),
             (s*(x+1),y1+9,230),(s*(x-.5),y1+15,232),(s*(x-3),y1+21,233)],
             [5.6,5.65,4.87,2.84,.14],ivory,10)
        if snarl:
            cord(g,'Ivory | Fangs',[(s*29,-74,247),(s*30,-80,249),
                 (s*30,-88,250),(s*28,-99,247),(s*24,-106,243)],
                 [6.1,6.9,5.8,3.2,.15],'ffefcc',12)
            for i in range(3):
                bead(g,'Ivory | Incisors',((i*6.55+3.25)*s,-72-i*1.05,250.5-i),
                     (3.55,5.81-i*.69,3.21),'ffeccb',10)


def layers(fn,pose):
    g=Groom({'head':{}},0)
    g.part('head')
    fn(g,pose)
    result=defaultdict(lambda:([],[],[]))
    for name,vs,fs,cs,m,e,s in g.layers['head']:
        verts,faces,colors=result[name]
        offset=len(verts)
        verts.extend(map(xyz,vs))
        faces.extend(tuple(i+offset for i in face) for face in fs)
        colors.extend(cs)
    return result


def morph(o,pose,positions):
    if o.data.shape_keys is None:
        o.shape_key_add(name='Basis',from_mix=False)
    k=o.shape_key_add(name=pose.title(),from_mix=False)
    k.data.foreach_set('co',[a for p in positions for a in p])
    o['portrait_keys']=True


def accessories(head,fn,names):
    versions={n:layers(fn,n) for n in names}
    labels=dict.fromkeys(label for version in versions.values() for label in version)
    for label in labels:
        states=[p for p,v in versions.items() if label in v]
        if label=='Fur | Lower orbit': states=['blink']
        vs,fs,cs=versions[states[0]][label]
        name='Portrait · '+label
        data=bpy.data.meshes.new(name)
        data.from_pydata(vs,[],fs,shade_flat=False)
        data.update()
        pigment_attr=data.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='POINT')
        pigment_attr.data.foreach_set('color',[x for c in cs for x in (linear(c[0]),linear(c[1]),linear(c[2]),1.)])
        data.color_attributes.active_color=pigment_attr
        data.materials.append(pigment(label,0,0,'head'))
        o=bpy.data.objects.new(name,data)
        bpy.data.collections['02    Portrait'].objects.link(o)
        o.parent=head
        o['studio_only']=True
        o['expressions']=' '.join(states)
        for state in states[1:]:
            v2,f2,_=versions[state][label]
            if len(vs)!=len(v2) or fs!=f2:
                raise ValueError('Mismatched expression topology in '+label)
            morph(o,state,v2)


def eye_morph(o,pose):
    """Move pupil pigment across the existing globe and keep the glints wet."""
    cx,cy,w,h=orbit()
    reflection='window reflections' in o.name
    iris='Iris |' in o.name
    for p in o.data.vertices:
        x,y,z=(a*1000 for a in god(p.co))
        y+=32
        side=1 if x>0 else -1
        a,b=x,y
        if pose=='surprise':
            x=side*cx+(x-side*cx)*1.062
            y=cy+(y-cy)*1.15-.083*(abs(x)-cx)
            z+=3.
        elif iris or reflection:
            px=side*(cx-3)
            py=cy+2
            if reflection:
                # Keep a small catchlight below the lip of a lowered brow.
                scale=.6 if pose=='sass' else .55
                x=px+(x-px)*scale+(11 if pose=='sass' else -3*side)
                y=py+(y-py)*scale-(23 if pose=='sass' else 28)
            else:
                r=sqrt(((x-px)/(.39*w))**2+((y-py)/(.68*h))**2)
                # Preserve the limbal ring with a continuous angular falloff.
                end=r/max(.00001,sqrt(((x-px)/w)**2+((y-py)/h)**2))
                blend=1-ease((r-1)/max(.1,end-1))
                if pose=='sass':
                    x+=blend*(12-.12*(x-px))
                    y-=blend*5
                else:
                    x-=blend*(.34*(x-px)+4*side)
                    y-=blend*(10+.19*(y-py))
            z+=depth(x,y)-depth(a,b)
        yield xyz(mm((x,y-32,z)))


def whisker_morph(o,pose):
    """Sweep the whiskers from the follicles without shifting their roots."""
    bow,spread={'angry':(-.225,.17),'surprise':(.236,-.034),'blink':(-.31,.088),
                'smile':(.16,.097),'sass':(-.12,-.025)}[pose]
    for p in o.data.vertices:
        x,y,z=god(p.co)
        t=max(0,abs(x)-.13)
        s=1 if x>0 else -1
        yield xyz((x+s*spread*t, y+bow*t, z-.67*spread*t))


def cupid_morph(o):
    for p in o.data.vertices:
        x,y,z=god(p.co)
        t=ease((abs(x)-.009)/.083)
        yield xyz((x,y+.042*t,z+.025*t))


def prepare(head,assets):
    if head.get('portrait_controls'): return
    accessories(head,eyelids,LIDS)
    accessories(head,mouth,MOUTH)
    for o in assets:
        if o.type!='MESH': continue
        if o['joint']=='eyes':
            morph(o,'surprise',eye_morph(o,'surprise'))
            if 'window reflections' in o.name or 'Iris |' in o.name:
                for pose in ('sass','angry'):
                    morph(o,pose,eye_morph(o,pose))
        if o['joint']=='head' and 'Vibrissae | silk arc' in o.name:
            for pose in ('angry','surprise','blink','smile','sass'):
                morph(o,pose,whisker_morph(o,pose))
        if o['joint']=='head' and 'Lip | Cupid curve' in o.name:
            morph(o,'smile',cupid_morph(o))
    head['portrait_controls']=True


def expression_pose(expression,pivots,assets,royal):
    """Layer a study over the captured pose. studio.set_pose resets the joints."""
    head=pivots['head']
    prepare(head,assets)
    pose=expression.lower()
    pitch,roll,yaw,splay,incline,jaw,drop=PITCH[pose]
    if pose!='neutral':
        head.rotation_euler.rotate(Euler((pitch,roll,yaw)))
        for key,s in (('earL',-1),('earR',1)):
            ear=pivots[key]
            ear.rotation_euler.rotate(Euler((incline,s*splay,-s*.15*splay)))
            if pose=='angry': ear.location.z-=.031
            if pose=='sass' and s<0: ear.rotation_euler.y-=.22
    if pose in MOUTH:
        pivots['jaw'].rotation_euler.x+=jaw
        pivots['jaw'].location.z-=.001*drop
        pivots['jaw'].location.y+=.021
        pivots['jaw'].scale.x*=.89
    for o in assets:
        if o['joint']=='eyes' and (pose=='blink' or (pose in LIDS and 'Lash | kohl' in o.name)):
            o.hide_viewport=o.hide_render=True
        if pose in MOUTH and o['joint'] in ('mouth','teeth'):
            o.hide_viewport=o.hide_render=True
    for o in bpy.data.objects:
        if 'expressions' in o:
            o.hide_render=o.hide_viewport=pose not in o['expressions'].split()
        if o.get('portrait_keys'):
            for k in list(o.data.shape_keys.key_blocks)[1:]:
                k.value=float(k.name==pose.title())
    if (Path(__file__).parent/'shades.py').exists():
        import shades
        if hasattr(shades,'pose'):
            shades.pose(assets,lowered=royal and pose=='sunglasses')


def keyframe(assets,frame):
    """Called alongside the campaign pivots and wardrobe visibility channels."""
    for o in bpy.data.objects:
        if 'expressions' in o:
            for path in ('hide_viewport','hide_render'):
                o.keyframe_insert(data_path=path,frame=frame)
        if o.get('portrait_keys'):
            for k in list(o.data.shape_keys.key_blocks)[1:]:
                k.keyframe_insert(data_path='value',frame=frame)
    for o in assets:
        if o.name.startswith('head · Shades |'):
            for path in ('location','rotation_euler'):
                o.keyframe_insert(data_path=path,frame=frame)


def validate(assets,pose,royal=True):
    """Check an already-evaluated timeline frame without rebuilding its pose."""
    if pose not in PITCH:
        raise ValueError('Unknown expression '+str(pose))
    visible=set()
    controls=shades=0
    for o in bpy.data.objects:
        if 'expressions' in o:
            expected=pose in o['expressions'].split()
            if not o.get('studio_only') or 'joint' in o:
                raise ValueError('An expression layer was included in the game mesh: '+o.name)
            if o.hide_render==expected or o.hide_viewport==expected:
                raise ValueError('Expression visibility mismatch for '+pose+' on '+o.name)
            if expected: visible.add(o.name)
        if o.get('portrait_keys'):
            controls+=1
            blocks=o.data.shape_keys.key_blocks
            if len(blocks)<2: raise ValueError('Missing shape keys on '+o.name)
            # Blender may leave shape values unevaluated on hidden geometry.
            if o.hide_render: continue
            for k in list(blocks)[1:]:
                if abs(k.value-float(k.name==pose.title()))>.0001:
                    raise ValueError('Incorrect '+pose+' weight on '+o.name+' / '+k.name)
    if controls==0: raise ValueError('No portrait controls in the current scene')
    for expected,label in ((pose in LIDS,'Lash | Inner edge'), (pose in MOUTH,'Lip | Palate'),
                           (pose=='angry','Ivory | Fangs')):
        if ('Portrait · '+label in visible)!=expected:
            raise ValueError('Missing or unexpected '+label+' for '+pose)
    for o in assets:
        if pose=='blink' and o['joint']=='eyes' and not (o.hide_render and o.hide_viewport):
            raise ValueError('Exposed eye while blinking: '+o.name)
        if not o.name.startswith('head · Shades |'): continue
        shades+=1
        lowered=royal and pose=='sunglasses'
        if o.hide_render==royal or o.hide_viewport==royal:
            raise ValueError('Wrong wardrobe for '+o.name)
        if (abs(o.rotation_euler.x)>.1)!=lowered or (o.location.length>.001)!=lowered:
            raise ValueError('Spectacles in incorrect position for '+pose+' on '+o.name)
    if shades==0: raise ValueError('Missing rose-gold spectacles')
