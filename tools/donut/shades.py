"""Rose-gold spectacles, built on the head pivot in millimetres.

All pieces share the same rigid transform. The render and game default to
the brow position. Moving the assembly down over her eyes leaves the two
earpieces hooked around the same temples.
"""
from math import sin, cos, tau, exp, hypot
from geometry import rgb
from finery import band, curve, mix, smooth


# Centres on the sagittal plane (height, depth), in head space.
BROW = 154., 208.
NOSE = 34., 258.
TILT = .432
C, S = cos(TILT), sin(TILT)
LABEL = 'Shades | '


def raised(x, y, z):
    y -= NOSE[0]
    z -= NOSE[1]
    return .001*x, .001*(BROW[0]+C*y+S*z), .001*(BROW[1]+C*z-S*y)


def pose(assets, lowered=False):
    # Inverse of raised() in Blender axes. Apply to each mesh to keep the
    # file directly editable and keyframeable without a run-time driver.
    angle = TILT if lowered else 0.
    dy = NOSE[0]-C*BROW[0]+S*BROW[1]
    dz = NOSE[1]-C*BROW[1]-S*BROW[0]
    location = (0., -.001*dz, .001*dy) if lowered else (0., 0., 0.)
    for o in assets:
        if o.name.startswith('head · '+LABEL):
            o.location = location
            o.rotation_euler = (angle, 0., 0.)


# Matched cubic contours, going anticlockwise from the nasal corner.
# More metal at the top of the wing for the larger set crystals.
INNER = [(34,48), (34,18),(63,-14),(109,-14),
         (154,-14),(173,3),(180,35),
         (183,48),(185,64),(177,71),
         (171,78),(152,82),(130,83),
         (87,85),(34,76),(34,48)]
OUTER = [(17,47), (20,17),(56,-28),(108,-28),
         (164,-28),(188,-6),(202,38),
         (207,55),(216,79),(208,85),
         (198,93),(164,97),(135,97),
         (85,98),(13,79),(17,47)]


def wrap(x, y):
    return 263-.00099*x*x-.044*(y-34)


def glass(x, y):
    return wrap(x,y)+8.7-.00098*(x-107)**2-.00168*(y-34)**2


def gradient(s, x, y):
    """Smoke, aubergine and honey with a curved reflected light source."""
    h = y+.00186*(x-95)**2
    c = mix('f9b845','924c23',smooth(-10,20,h))
    c = mix(c,'37182a',smooth(0,35,h))
    c = mix(c,'230d20',smooth(23,59,h))
    c = mix(c,'69324e',smooth(48,88,h))
    # The two lenses reflect the same window from the upper left.
    u = s*(x-108)+40
    v = y-57
    along = (.84*u+.54*v)
    across = (.84*v-.54*u)
    bloom = exp(-((along/30)**2+(across/16)**2))
    c = mix(c,'fba6d8',.61*bloom)
    core = (along/19)**2+(across/8.5)**2
    return mix(c,'fff7fb',1.-smooth(.15,1.42,core))


def lens(g, s, inside):
    # Convex front, bevel and concave back. The baked gradients also work
    # at gameplay scale, even when the studio reflections aren't present.
    vs, fs, cs = [], [], []
    n = len(inside)
    rings = [(.03+i*.98/17,0) for i in range(18)]
    rings.extend([(1.032,-1.5),(1.032,-5.6),(.99,-7),(.66,-7),(.3,-7)])
    for j,(f,d) in enumerate(rings):
        for i,(u,v) in enumerate(inside):
            x, y = 108+(u-108)*f, 34+(v-34)*f
            vs.append(raised(s*x,y,glass(x,y)+d))
            cs.append(gradient(s,x,y) if d==0 else rgb('2d1624'))
            if j:
                a = (j-1)*n+i
                b = (j-1)*n+(i+1)%n
                fs.append((a,a+n,b+n,b))
    fs.append(tuple(range(n)))
    fs.append(tuple(reversed(range(len(vs)-n,len(vs)))))
    g.mesh(LABEL+'sunset lens',vs,fs if s>0 else [f[::-1] for f in fs],cs,.055,.14)

    # Fine streaks in the gradient, tangent to each curved lens. Taper
    # toward both ends and tint the tips into the tint of the glass.
    for a,b,x1,y1,w in [(95,-6,139,65,.65),(104,-8,161,42,.43),(86,-6,56,58,.4)]:
        vs, fs, cs = [], [], []
        for i in range(13):
            t = i/12
            x = a+(x1-a)*t-12*t*(1-t)
            y = b+(y1-b)*t
            r = (.02+4*t*(1-t))*w
            for xx in (x-r,x+r):
                vs.append(raised(s*xx,y,glass(xx,y)+.41))
                cs.append(mix(gradient(s,xx,y),'ffe6c1',.53*4*t*(1-t)))
            if i:
                k = 2*i
                fs.append((k-2,k-1,k+1,k))
        g.mesh(LABEL+'lens glints',vs,fs if s>0 else [f[::-1] for f in fs],cs,.055,.14)


def crystal(g, project, size):
    """A tiny rose-cut white stone in a copper cup."""
    n = 7
    vs, fs, cs = [], [], []
    for j,(r,d,col) in enumerate(((1,-.28,'994335'),(1,.10,'db7852'),
                                  (.82,.16,'ffdd92'),(.80,.29,'fff1de'),
                                  (.54,.62,'ffd4d8'))):
        for i in range(n):
            a = tau*(i+.5*(j==4))/n
            vs.append(project(r*size*cos(a),r*size*sin(a),d*size))
            cs.append(rgb('fffefa' if j==4 and i%2 else col))
            if j:
                k = (j-1)*n+i
                q = (j-1)*n+(i+1)%n
                fs.append((k,q,q+n,k+n))
    fs.extend([tuple(reversed(range(n))),tuple(range(4*n,5*n))])
    g.mesh(LABEL+'pavé crystals',vs,fs,cs,.51,.24,False)


def frame(g, s, inside, outside):
    # Rolled edges, recessed rose-gold bed and dark inner rim. The same
    # cross-section continues along the corners rather than joining tubes.
    profile = [(0,1,'310e14'),(0,7,'521522'),(.072,10,'c67956'),
               (.15,11,'ffbd88'),(.23,10,'b4554a'),(.75,10,'f48a6b'),
               (.87,11,'ffb081'),(.99,8,'b14c41'),(1,4,'762c2b'),
               (.99,-6,'6c292c'),(.86,-9,'d67b5f'),(.13,-9,'af5348'),(0,-6,'632730')]

    def location(i,f=.5):
        return mix(inside[i],outside[i],f)

    def point(i,f,d):
        x,y = location(i,f)
        return raised(s*x,y,wrap(x,y)+d)

    # band() sweeps the section along its first coordinate. Reverse the
    # contour for the right lens to preserve outward-facing normals.
    indices = range(len(inside))
    band(g,LABEL+'rose gold frame',point,indices[::-1] if s>0 else indices,
         profile,.74,.155,True)
    # Set the stones by arc length so spacing stays even on the tight bend.
    line = [location(i) for i in indices]
    line.append(line[0])
    distance = 0.
    step = 4.
    for a,b in zip(line,line[1:]):
        length = hypot(b[0]-a[0],b[1]-a[1])
        while step<distance+length:
            x,y = mix(a,b,(step-distance)/length)
            r = 2.45+1.28*smooth(1,74,y)+2.56*smooth(155,194,x)*smooth(21,68,y)
            if x>30 or y<38:
                def point(dx,dy,z):
                    return raised(s*x+dx,y+dy,wrap(s*x+dx,y+dy)+10+z)
                crystal(g,point,r)
            step += 2.73*r+2.5
        distance += length


def bridge(g):
    # A shallow saddle with a scalloped lower edge, tapering into each rim.
    def position(x,f,d):
        u = (x/28)**2
        y = 56-4.4*u + f*(11+6.2*u)
        return raised(x,y,wrap(x,y)+d+3.4*(1-u))
    band(g,LABEL+'saddle bridge',position,range(-28,29,4),
         [(-1,-6,'692b2c'),(-1,6,'af493b'),(-.81,10,'ffdfac'),
          (-.57,9,'b4554a'),(.61,9,'e3745d'),(.81,10,'ffbc85'),
          (1,7,'ed9376'),(1,-6,'84352e'),(.8,-10,'be6450'),(-.8,-10,'a55143')],
         .74,.155)
    for x in (-18,-9,0,9,18):
        crystal(g,lambda dx,dy,z:position(x+dx,dy/11,9.4+z),3.7 if x else 4.9)
    # Small pads beneath the inner rim seat the shades against the brow.
    for s in (-1,1):
        path = [(23,43,258),(21,35,252),(25,19,250),(29,15,241)]
        g.tube(LABEL+'nose pads',[raised(s*x,y,z) for x,y,z in path],
               [.004,.004,.006,.005],'bc6f56',7,.71,.13)
        g.orb(LABEL+'nose pads',raised(s*29,15,240),(.009,.012,.009),
              'b56b4b',8,.62,.10)


def temple(g, s):
    # Earpiece swept back from a gold hinge. The underside curls into the
    # longer fur at the temple, above the white superciliary hairs.
    def pos(t,h,d):
        x = 199+61*t+9*sin(t*3.5)
        y = 70-23*t-15*t*t-31*smooth(.77,1,t)
        z = 225-172*t
        return raised(s*(x+d*(1-.29*t)),y+h*(1-.44*t),z)
    t = [k/22 for k in range(23)]
    # The tangent is toward -Z, upward is +Y, normal is +X.
    band(g,LABEL+'temples',pos,t if s>0 else t[::-1],
         [(-11,-3,'672b28'),(-11,3,'b14c41'),(-8,6,'ffb081'),
          (-6,6,'b4554a'),(7,6,'d16d5a'),(9,6,'ffbc85'),(11,4,'b14c41'),
          (11,-3,'a34e3b'),(8,-6,'873633'),(-7,-6,'673231')],.74,.155)
    for i in range(1,13):
        u = .015+.057*i
        def stone(dx,dy,d):
            return pos(u+s*dx/172,dy,6+d)
        crystal(g,stone,3.5*(1-.45*u))
    g.tube(LABEL+'hinges',[raised(s*201,y,217) for y in (55,58,81,84)],
           [.007,.009,.009,.007],'ffcb94',10,.76,.14)


def build(g):
    g.part('head')
    inner = curve(INNER,10)[:-1]
    outer = curve(OUTER,10)[:-1]
    bridge(g)
    for s in (-1,1):
        lens(g,s,inner)
        frame(g,s,inner,outer)
        temple(g,s)
