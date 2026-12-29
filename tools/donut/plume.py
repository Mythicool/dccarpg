"""Donut's plumed tail. The four sections live on the existing swishing pivots."""
from math import cos, exp, sin, tau
from random import Random

from mathutils import Vector


# Station 1 is the first joint, 3 is the start of the hook. Lengths are metres.
_PROFILE = (
    (-.4, .061), (0, .081), (.45, .108), (1, .129), (1.6, .147),
    (2, .151), (2.48, .165), (3, .149), (3.33, .137), (3.59, .115),
    (3.79, .078), (3.95, .032), (4.1, .008),
)
_INK = ('21191d', '34272a', '513938', '80503b', 'b67848', 'e1a463', 'f6c98b')
_SMOKE = ('19151b', '2b2226', '3e3233', '594a47', '786560', 'a88d72', 'dfb580')


def _sample(stops, x):
    a, b = stops[0], stops[-1]
    for a, b in zip(stops, stops[1:]):
        if x < b[0]:
            break
    t = max(0., min(1., (x-a[0])/(b[0]-a[0])))
    return a[1]*(1-t) + b[1]*t


def _paint(station, angle, light=0):
    # Broken bands recede at the sides. The last sweep goes from warm brown
    # to a smoky black with a few ash-blond streaks along the outside.
    q = (station + .17*cos(angle+.73*station) + .12*sin(2*angle+station)
         + .055*sin(4*angle-.6*station))
    amber = (.63*exp(-((q-.94)/.33)**2) + .79*exp(-((q-2.11)/.277)**2)
             + .46*exp(-((q-2.94)/.24)**2))
    v = .168 + amber*(.85+.15*sin(2.7*station-2*angle))
    v += .062*cos(4*angle+station) + .046*sin(7*angle-2*station)
    cool = min(1, max(0, (station-2.92)*2.2))
    v += cool*(.11-.09*cos(angle))
    idx = min(5.999, max(0., (v+light)*6))
    i, t = int(idx), idx-int(idx)

    def swatch(palette):
        a, b = bytes.fromhex(palette[i]), bytes.fromhex(palette[i+1])
        return [x*(1-t)+y*t for x, y in zip(a, b)]

    return bytes(round(x*(1-cool)+y*cool) for x, y in
                 zip(swatch(_INK), swatch(_SMOKE))).hex()


def _curve(section):
    # The end tangents bisect the angles between links in the ordinary
    # standing pose. An overlapping undercoat hides the hinges as she moves.
    root = Vector((0, 0, 0))
    tip = Vector((0, .208, 0))
    up = Vector((0, 1, 0))
    pitch = (0., .33, .532, .816)
    roll = (0., .049, .242, .473)
    x, z = pitch[section], roll[section]
    entry = (up + Vector((sin(z)*cos(x), cos(z)*cos(x), -sin(x)))).normalized()
    if section == 3:
        return root, entry*.109, Vector((-.002, .222, .017)), Vector((-.017, .26, .158))
    x, z = pitch[section+1], roll[section+1]
    exit_dir = (up + Vector((-sin(z), cos(z)*cos(x), cos(z)*sin(x)))).normalized()
    return root, entry*.071, tip-exit_dir*.071, tip


def _frame(curve, t):
    a, b, c, d = curve
    u = min(1., max(0., t))
    s = 1-u
    center = a*(s**3) + b*(3*s*s*u) + c*(3*s*u*u) + d*(u**3)
    y = (b-a)*(3*s*s) + (c-b)*(6*s*u) + (d-c)*(3*u*u)
    center += y*(t-u)
    x = y.cross(Vector((0, 0, 1))).normalized()
    return center, x, x.cross(y.normalized())


def _undercoat(g, section, curve):
    rows = [(-.32, .13), (-.24, .57), (-.135, .87), (.01, .99),
            (.18, 1), (.38, 1), (.55, 1), (.72, 1)]
    if section < 3:
        rows += [(.93, 1), (1.09, .9), (1.226, .58), (1.32, .13)]
    else:
        rows += [(.81, .97), (.889, .85), (.953, .71), (1.003, .18)]
    verts, faces, colors = [], [], []
    n = 20
    for k, (t, scale) in enumerate(rows):
        center, x, z = _frame(curve, t)
        q = section+t
        radius = .768*_sample(_PROFILE, q)*scale
        for i in range(n):
            a = tau*i/n
            verts.append(tuple(center + (x*sin(a)+z*cos(a))*radius))
            colors.append(tuple(c/255 for c in bytes.fromhex(_paint(q, a, -.134))))
            if k:
                p = (k-1)*n+i
                r = (k-1)*n+(i+1)%n
                faces.append((p, r, r+n, p+n))
    faces += [tuple(reversed(range(n))), tuple(range(len(verts)-n, len(verts)))]
    g.mesh('Fur | Plume undercoat', verts, faces, colors)


def _feather(g, section, curve, rng, t, angle, fine):
    # Stagger the roots. Both broad locks and their finer outriders weave
    # around the spine, lift at the crest and turn back towards the tip.
    hook = section == 3
    length = rng.uniform(.69, .97) if not hook else rng.uniform(.49, .68)
    stop = min(t+length, (1.092 if hook else 1.47) - rng.uniform(0, .10))
    spin = (.31 + .24*cos(angle*2+section*1.8) + rng.uniform(-.16, .16))
    wave = rng.uniform(-.082, .082)
    lift = rng.uniform(-.063, .074)
    shade = rng.uniform(-.132, .122)
    if fine:
        shade += .106
        width = rng.uniform(.073, .141)
        depth = rng.uniform(.047, .093)
        rows = [(0, .69, .55), (.26, .964, .96), (.56, 1.012, 1),
                (.831, 1.046, .48), (1, 1.109, 0)]
    else:
        width = rng.uniform(.278, .359)
        depth = rng.uniform(.178, .23)
        rows = [(0, .566, .61), (.208, .763, .92), (.454, .853, 1),
                (.703, .88, .81), (.888, .941, .39), (1, 1.043, 0)]
    points, widths, depths = [], [], []
    for u, offset, scale in rows:
        s = t + (stop-t)*u
        a = angle + spin*u + wave*sin(tau*(u-.07))
        center, x, z = _frame(curve, s)
        normal = x*sin(a)+z*cos(a)
        radius = _sample(_PROFILE, section+s)
        # The inside of the last two bends has a shorter travel distance.
        # Compress that layer so its widest tufts can follow the tight turn.
        if section == 2:
            inside = max(0., .84*cos(a)-.53*sin(a))
            radius *= 1-.238*inside**2*min(1., max(0., 1.52*s))
        if hook:
            radius *= 1-.135*max(0, cos(a))
        distance = radius * (offset + lift*u)
        if hook:
            distance += max(0., s-.69)*(.079+.042*sin(4*angle))
        if u == 1:
            distance += rng.uniform(-.008, .016)
        points.append(tuple(center + normal*distance))
        widths.append(radius*width*scale)
        depths.append(radius*depth*scale)
        if u == 0:
            root_normal = normal
    q = section + t + (stop-t)*.46
    colors = (_paint(q-.118, angle, shade-.164), _paint(q+.176, angle+spin, shade+.058))
    g.lock('Plume guard hair' if fine else 'Plume curl', points, widths, depths,
           tuple((root_normal + normal).normalized()), colors,
           n=5 if fine else 7, hairs=38 if fine else 62)


def _fringe(g, curve, rng):
    # A short outer veil falls over the silky tips. Leave daylight between
    # the crescent-shaped ends instead of pinching the whole fan to one point.
    for outer in (True, False):
        for i in range(16):
            a = tau*(i+.43*outer)/16+rng.uniform(-.057, .057)
            start = (.06 if outer else .352)+rng.uniform(-.058, .069)
            end = (.823 if outer else 1.026)+.066*sin(3*a)+rng.uniform(-.062, .062)
            wave = rng.uniform(-.103, .096)
            drift = .127+.206*sin(2*a-.74)+rng.uniform(-.137, .136)
            reach = rng.uniform(.046, .074)
            width = rng.uniform(.017, .028)
            shade = .089*sin(4*a-.3)+rng.uniform(-.017, .131)
            points, widths, depths = [], [], []
            for t, lift, taper in ((0, .754, .69), (.24, .973, 1),
                                   (.493, 1.062, .926), (.707, 1.136, .706),
                                   (.888, 1.15, .361), (1, 1.122, 0)):
                q = start+(end-start)*t
                center, x, z = _frame(curve, q)
                b = a+drift*t+wave*sin(t*tau)
                normal = x*sin(b)+z*cos(b)
                if t == 0:
                    root_normal = normal
                radius = _sample(_PROFILE, 3+q)
                tail = max(0., (q-.565)/.476)
                # Curl the ends of the top tier up. The second tier trails
                # farther down under gravity, with a few longer side wisps.
                radius += (tail**1.33)*reach
                radius *= 1-.115*max(0., cos(b))
                if outer:
                    radius += .02*t*t
                else:
                    radius -= .012*t**3
                points.append(tuple(center+normal*(lift*radius)))
                widths.append(width*taper)
                depths.append(width*taper*.413)
            colors = (_paint(3+start, a, -.132+shade), _paint(3+end, b, .028+shade))
            g.lock('Plume silk', points, widths, depths,
                   tuple((root_normal+normal).normalized()), colors, n=6, hairs=46)

def _wisp(g, section, curve, rng):
    # Longer, finer guard hairs bridge the ridges at the bends. The last
    # arc continues under gravity a little beyond the thick curl.
    for i in range(24 if section==3 else 16):
        angle=tau*(i+rng.uniform(-.37,.37))/(24 if section==3 else 16)
        start=rng.uniform(-.17,.26)
        stop=rng.uniform(.85,1.22) if section==3 else rng.uniform(.89,1.32)
        flick=rng.uniform(-.16,.34)
        shift=rng.uniform(-.166,.166)
        if section==3:
            stop=min(stop,1.086)
        size=rng.uniform(.029,.053)
        paths=[]
        for t in (0,.24,.51,.74,.9,1.):
            u=start+(stop-start)*t
            b=angle+flick*t+shift*sin(5*t)
            center,x,z=_frame(curve,u)
            normal=x*sin(b)+z*cos(b)
            r=_sample(_PROFILE,section+u)
            extra=t**2*size*(.65 if section<3 else 1.45)
            if section==2: r*=1-.243*max(0.,.84*cos(b)-.53*sin(b))**2
            if section==3:
                r*=1-.115*max(0.,cos(b))
                extra+=.024*t**3
            offset=r*(.73+.366*sin(2.2*t)) + extra
            paths.append(tuple(center+normal*offset))
            if t==0: root_normal=normal
        light=rng.uniform(-.11,.136)
        colors=(_paint(section+start,angle,light-.04),_paint(section+stop,angle+flick,light+.081))
        g.lock('Plume flyaways',paths,(.005,.013,.013,.008,.004,0),
               (.003,.007,.007,.005,.002,0),tuple(root_normal),
               colors,n=5,hairs=49,solid=False)


def build(g):
    rng = Random(3743)
    for section in range(4):
        g.part('tail'+str(section))
        curve = _curve(section)
        _undercoat(g, section, curve)
        for band in range(3):
            for fine in (False, True):
                count = 9 if fine else 11
                for i in range(count):
                    a = tau*(i+.28*band+.27*section+.4*fine)/count
                    t = -.106 + band*.342 + .073*sin(a*3+band) + rng.uniform(-.074, .074)
                    _feather(g, section, curve, rng, t, a+rng.uniform(-.085, .085), fine)
        if section == 3:
            _fringe(g, curve, rng)
        _wisp(g, section, curve, Random(194+section))
