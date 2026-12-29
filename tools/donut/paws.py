"""Articulated Persian breeches, striped forelegs and four soft, padded paws.

Profiles below are in local millimetres. The game rotates a paw independently
at 258 mm below its shoulder or hip, with its contact plane 70 mm lower.
"""
from math import cos, sin, tau
from random import Random

from groom import mix, rgb, tint


# Height, half-width, depth and rear-leg bend. Reverse the bend on the foreleg.
_LEG = (
    (-269, 31, 33, -2), (-254, 52, 54, -3), (-236, 57, 61, -13),
    (-219, 59, 63, -22), (-202, 62, 65, -29), (-188, 64, 68, -33),
    (-172, 66, 72, -32), (-156, 69, 79, -26), (-138, 72, 84, -16),
    (-118, 76, 91, -5), (-100, 81, 99, 5), (-83, 86, 104, 13),
    (-59, 91, 114, 21), (-34, 96, 124, 24), (1, 103, 132, 27),
    (49, 101, 116, 19), (92, 82, 87, 5), (128, 33, 42, 0),
)
_FOOT = (
    (-64, 51, 54, 15), (-60, 66, 65, 16), (-51, 74, 74, 15),
    (-35, 79, 78, 15), (-16, 78, 79, 12), (2, 70, 70, 10),
    (17, 61, 59, 5), (31, 52, 51, 1), (42, 32, 37, 0),
)
_TOE = (
    (-65, 10, 14, 4), (-62, 17, 26, 4), (-54, 23, 37, 2),
    (-38, 26, 42, 0), (-23, 25, 39, -2), (-10, 21, 32, -6),
    (0, 14, 21, -13), (6, 5, 10, -19),
)
_PIGMENT = tuple(map(rgb, ('24191f', '3e2e2c', '6d4737', 'bf7038',
                           'e6a45f', 'f5ce99', 'ffedcd')))
_TOE_FUR = tuple(map(rgb, ('20191d', '332926', '523932', '8a5f43',
                           'c69766', 'efd2a6', 'ffedcd')))
_STRIPES = (
    (-280, .17), (-206, .164), (-176, .66), (-149, .096), (-115, .68),
    (-84, .152), (-46, .698), (-9, .17), (32, .486), (92, .153),
)


def _sample(rows, v):
    for a, b in zip(rows, rows[1:]):
        if v <= b[0]:
            break
    t = min(1., max(0., (v-a[0])/(b[0]-a[0])))
    return mix(a[1:], b[1:], t)


def _fur(value, palette=_PIGMENT):
    x = min(5.999, max(0, 6*value))
    i = int(x)
    return mix(palette[i], palette[i+1], x-i)


def _sock(fore, side):
    if fore:
        return .17 if side == 1 else .215
    return .789 if side == 1 else .328


def _stripe(fore, side, y, a):
    # Wrap the bands obliquely across the limb and break them into tortie patches.
    d = y+14*cos(a)+5*sin(3*a+.031*y)+side*6*sin(a)
    if not fore:
        d += 14+11*sin(a+.63)
    stripe, = _sample(_STRIPES, d)
    shade = .065*sin(4*a+.021*y)+.049*cos(2*a-.036*y)
    if not fore and side == 1:
        stripe += .096
    sock = min(1., max(0., (-d-166)/58))
    return stripe*(1-sock)+_sock(fore, side)*sock+shade


def _limb(g, rng, fore, side, band):
    bend = -1 if fore else 1
    rows, colors = [], []
    n = 18
    for y, w, d, z in _LEG:
        rows.append((y*.001, w*.001, d*.001, bend*z*.001))
        for i in range(n):
            colors.append(_fur(_stripe(fore, side, y, tau*i/n)-.078))
    g.loft('Fur | Foreleg' if fore else 'Fur | Hock', rows, colors, n=n)

    # The long breeches fold back from the thigh towards the heel. Leave
    # shorter, close-lying hairs on the wrist to clear the fitted bracelet.
    for fine in (False, True):
        count = 7 if fine else 8
        for k, top in enumerate((49, -17, -76, -135)):
            if fine and k == 0:
                continue
            for i in range(count):
                a = tau*(i+.44*k+.42*fine)/count+rng.uniform(-.091, .091)
                start = top+11*side*sin(a)+6*cos(3*a+.3*k)+rng.uniform(-5, 5)
                end = start-rng.uniform(81, 104)
                end = max(-253 if not band else -202, end)
                tuck = rng.uniform(2, 8)
                if band and k == 3:
                    end += tuck
                wave = rng.uniform(-.066, .066)
                # The long locks broaden over the knee and narrow at the cuff.
                drift = .336*sin(a)+.167*side+rng.uniform(-.12, .12)
                width = rng.uniform(.119, .216) if fine else rng.uniform(.34, .461)
                depth = rng.uniform(.067, .122) if fine else rng.uniform(.185, .239)
                lift = rng.uniform(-.041, .056)
                if fine:
                    samples = ((0, .79, .57), (.31, 1.056, 1),
                               (.69, 1.097, .68), (1, 1.223, 0))
                else:
                    samples = ((0, .694, .69), (.24, .883, .97), (.53, .935, 1),
                               (.824, 1.014, .514), (1, 1.126, 0))
                points, widths, depths = [], [], []
                for t, offset, size in samples:
                    y = start+(end-start)*t
                    b = a+drift*t+wave*sin(t*tau)
                    w, d, z = _sample(_LEG, y)
                    r = offset+lift*t
                    x = w*sin(b)*r
                    points.append((x*.001, y*.001, (bend*z+d*cos(b)*r)*.001))
                    widths.append(w*width*size*.001)
                    depths.append(w*depth*size*.001)
                value = (.22, .614, .078, .582)[k] if fore else (.31, .461, .167, .609)[k]
                value = .78*value+.22*_stripe(fore, side, start*.40+end*.60, a)
                value += rng.uniform(-.091, .071)+.056*fine+.064*cos(3*a+.6*k)
                g.lock('Breeches' if not fore else 'Striped forearm',
                       points, widths, depths, (sin(a), 0, cos(a)),
                       (_fur(value-.103), _fur(value+(.118 if fore and k==3 else .056))),
                       n=5 if fine else 6, hairs=31 if fine else 55)


def _cuff(g, rng, base):
    rows, colors = [], []
    for y, w, d, z in _FOOT:
        rows.append((y*.001, w*.001, d*.001, z*.001))
        for i in range(20):
            a = tau*i/20
            colors.append(_fur(base-.051+.046*sin(3*a-.03*y)+min(0, y+35)*.003))
    g.loft('Fur | Paw', rows, colors, n=20)

    for i in range(11):
        a = tau*i/11+rng.uniform(-.06, .06)
        end = -39+12*cos(a)+rng.uniform(-4, 4)
        drift = .13*sin(a)+rng.uniform(-.12, .12)
        points = []
        for t, offset in ((0, .73), (.25, .904), (.565, .996), (.83, 1.023), (1, 1.061)):
            y = 30*(1-t)+t*end
            w, d, z = _sample(_FOOT, y)
            b = a+drift*t
            points.append((w*offset*sin(b)*.001, y*.001, (z+d*cos(b)*offset)*.001))
        value = base+rng.uniform(-.068, .072)
        g.lock('Silky cuff', points, (.015, .023, .022, .013, 0),
               (.006, .011, .009, .005, 0), (sin(a), 0, cos(a)),
               (_fur(value-.098), _fur(value+.077)), n=5, hairs=42)


def _pad(g, label, cx, cz, outline, tilt=0, lift=0):
    # Round the rim into the sole and soften the darker folds at the edge.
    rows = ((-70, .436, 'f49691'), (-69, .716, 'e7807d'), (-67, .941, 'cf6767'),
            (-64, 1, 'b8555d'), (-60, .958, '8e414c'), (-54, .564, '683441'))
    verts, faces, colors = [], [], []
    n = len(outline)
    for k, (y, scale, col) in enumerate(rows):
        for i, (x, z) in enumerate(outline):
            verts.append(((cx+(x+z*tilt)*scale)*.001, (y+lift)*.001, (cz+z*scale)*.001))
            colors.append(tint(rgb(col), 1-.0024*x+.001*z))
            if k:
                p, q = (k-1)*n+i, (k-1)*n+(i+1)%n
                faces.append((p, q, q+n, p+n))
    faces += [tuple(reversed(range(n))), tuple(range(len(verts)-n, len(verts)))]
    g.mesh(label, verts, faces, colors)


def _toe(g, rng, i, shade, capped):
    # The outer digits splay and recede. Warm tips give way to deep brown
    # in the furrows between them.
    x, z, tilt = i*36, 94-16*abs(i), i*.099
    rows, colors = [], []
    for y, w, d, dz in _TOE:
        rows.append((y*.001, w*.001, d*.001, (z+dz)*.001, (x+dz*tilt)*.001))
        for j in range(13):
            a = tau*j/13
            colors.append(_fur(shade+.211*cos(a)-.03*sin(3*a)-.002*abs(y+29), _TOE_FUR))
    g.loft('Fur | Toe', rows, colors, n=13)
    for side in (-1, 1):
        points = []
        for dx, y, dz in ((7, 1, 0), (10, -8, 20), (13, -21, 33), (16, -39, 36)):
            points.append(((x+dz*tilt*.34+side*dx)*.001, y*.001, (z+dz)*.001))
        g.lock('Toe fringes', points, (.006, .008, .007, 0), (.004, .004, .003, 0),
               (.3*side, .4, 1), (_fur(shade-.199, _TOE_FUR), _fur(shade+.077, _TOE_FUR)),
               n=4, hairs=24)
    for _ in range(71):
        a = rng.uniform(-1.97, 1.97)
        drift = rng.uniform(-.116, .116)
        start, end = rng.uniform(-11, 3), rng.uniform(-53, -28)
        points = []
        for t in (0, .292, .655, 1):
            y = start+t*(end-start)
            w, d, dz = _sample(_TOE, y)
            b = a+t*drift
            lift = t*4.7-.82
            points.append(((x+dz*tilt+(w+lift)*sin(b))*.001, y*.001,
                           (z+dz+(d+lift)*cos(b))*.001))
        value = shade+.188*cos(a)+rng.uniform(-.063, .069)
        g.hair(points, (_fur(value-.107, _TOE_FUR), _fur(value+.022, _TOE_FUR)),
               radius=rng.uniform(.00029, .00055))
    outline = [(15*sin(tau*j/10), 20*cos(tau*j/10)) for j in range(10)]
    # Leave 1 mm for the toes to roll over the palm as the wrist turns.
    _pad(g, 'Pad | Digital', x+tilt*7, z+7, outline, tilt, lift=1)
    if capped:
        _claw(g, x, z, tilt)


def _paw(g, rng, fore, side, royal):
    _cuff(g, rng, _sock(fore, side))
    shade = (.401 if fore else (.858 if side == 1 else .412))
    for digit in (-1.5, -.5, .5, 1.5):
        _toe(g, rng, digit, shade+rng.uniform(-.04, .031), royal and fore)
    # Two upper lobes and three softer scallops towards the heel.
    half = [(0, 27), (10, 31), (19, 29), (25, 24), (29, 15), (39, 4),
            (42, -6), (39, -16), (32, -21), (23, -21), (14, -18),
            (9, -24), (0, -26)]
    _pad(g, 'Pad | Palm', 0, 21, half+[(-x, z) for x, z in reversed(half[1:-1])])


def _claw(g, x, z, tilt):
    # Hollow-looking amethyst shells, curved over each digit. The points stop
    # just above the floor and the highlight runs all the way around the bend.
    rows = ((24, -30, 7, 1, 0), (33, -27, 10, 1, .03), (41, -29, 11, .89, .43),
            (48, -35, 10, .61, .79), (53, -45, 7.4, .32, .95),
            (55, -55, 4, .09, 1), (54, -67, .36, -.17, .99))
    cols = tuple(map(rgb, ('3c0e60', '7013c1', 'c780f5', '7926d0',
                           '561596', '3f1366', '260d4a', '351054')))
    verts, faces, colors = [], [], []
    n = len(cols)
    for k, (dz, y, radius, ny, nz) in enumerate(rows):
        for j in range(n):
            a = j*tau/n
            v = radius*sin(a)
            verts.append(((x+tilt*dz+radius*cos(a))*.001, (y+v*ny)*.001, (z+dz+v*nz)*.001))
            colors.append(tint(cols[j], .79 if k == 0 else 1))
            if k:
                p, q = (k-1)*n+j, (k-1)*n+(j+1)%n
                faces.append((p, q, q+n, p+n))
    faces += [tuple(reversed(range(n))), tuple(range(len(verts)-n, len(verts)))]
    g.mesh('Royal | Amethyst claw cap', verts, faces, colors, metal=.54, glow=.045)


def _jewelry(g, fore):
    if not fore:
        # The elastic follows the bend of the hock under the polished wood.
        points = []
        wood = ('6e3a25', '854429', 'a05931', '804429', 'a76133')
        for i in range(14):
            a = tau*i/14
            p = (.069*sin(a), -.214-.007*cos(a), -.023+.073*cos(a))
            points.append(p)
            base = rgb(wood[i % len(wood)])
            colors = [tint(base, .57)]
            for k in range(3):
                for j in range(8):
                    colors.append(tint(base, .864+.165*k+.052*cos(tau*j/8+3*i)))
            colors.append(tint(base, 1.47))
            g.orb('Royal | Boxwood bead', p, (.016, .016, .016), colors, n=8)
        g.tube('Royal | Anklet cord', points, .004, '48241d', n=5, closed=True)
        return
    # Two rolled rims sit proud of the alternating diamonds and gold studs.
    rows, colors = [], []
    for y, w, col in ((-240, 62, '86451a'), (-239, 70, 'c88429'),
                      (-236, 74, 'ffdc7e'), (-233, 74, 'f7ac3c'),
                      (-232, 71, 'b56a23'), (-213, 73, 'e19b33'),
                      (-212, 76, 'ffe698'), (-209, 76, 'ffcf63'),
                      (-206, 71, 'c07a23'), (-206, 62, '83421c')):
        rows.append((y*.001, w*.001, (w+4)*.001, .021+(y+223)*.00036))
        colors.extend([rgb(col)]*24)
    g.loft('Royal | Repoussé gold', rows, colors, n=24, metal=.84)
    for i in range(24):
        a = tau*i/24
        p = (.072*sin(a), -.222, .021+.076*cos(a))
        if i % 2 == 0:
            g.orb('Royal | Diamond', p, (.009, .009, .009), 'f3e9ff', n=8,
                  metal=.52, glow=.31, smooth=False)
        else:
            g.orb('Royal | Gold granule', p, (.004, .004, .004), 'ffdc83', n=6, metal=.81)


def build(g, royal=False):
    rng = Random(28801)
    for side, suffix in ((-1, 'L'), (1, 'R')):
        for fore in (False, True):
            name = ('arm' if fore else 'leg')+suffix
            band = royal and (not fore or side == 1)
            g.part(name)
            _limb(g, rng, fore, side, band)
            if band:
                _jewelry(g, fore)
            g.part('paw'+name)
            _paw(g, rng, fore, side, royal)
