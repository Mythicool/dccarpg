"""Carl's swept crop. All control points use millimetres in head space."""
from math import cos, pi, sin
from mathutils import Vector
from geometry import rgb


# Forehead, temporal ridge, mastoid and occipital landmarks of the face mesh.
_SKULL = (
    (60, 141, 142, 33), (75, 149, 150, 30), (120, 166, 169, 20),
    (160, 167, 174, 12), (200, 165, 177, 7), (245, 164, 178, 2),
    (285, 161, 178, -3), (315, 155, 169, -6), (355, 127, 142, -9),
    (380, 83, 90, -9), (393, 1, 1, -9),
)
_EDGE = (
    (0., 295), (.28, 304), (.55, 314), (.74, 310), (.90, 281),
    (1.06, 204), (1.23, 126), (1.31, 119), (1.39, 185), (1.50, 201),
    (1.66, 193), (1.78, 174), (1.91, 119), (2.14, 98), (2.5, 78),
    (pi, 73),
)
_CHESTNUT = ('23191a', '2d1e1b', '35241e', '402a21', '4d3225',
             '593b2c', '684733', '785338', '926949')


def _sample(rows, x):
    for a, b in zip(rows, rows[1:]):
        if x <= b[0]:
            u = max(0., (x-a[0]) / (b[0]-a[0]))
            return tuple(p+(q-p)*u for p, q in zip(a[1:], b[1:]))
    return rows[-1][1:]


def _scalp(a, y, lift=0.):
    rx, rz, z = _sample(_SKULL, y)
    return Vector(((rx+lift)*sin(a), y, z+(rz+lift)*cos(a)))


def _root_mesh(g):
    # Fold the hairline underneath the skull. The root mass also fills the
    # gaps between the clumps when the camera looks straight down.
    n = 88
    verts, faces = [], []
    for row, t in enumerate((-.04, 0., .07, .18, .32, .47, .61, .73, .84, .92, .97)):
        for j in range(n):
            a = (j/n*2-1)*pi
            edge = _sample(_EDGE, abs(a))[0] + 3*sin(17*a) + 2*cos(9*a) + 4*sin(4*a)
            y = edge + (392-edge)*max(0., t)
            p = _scalp(a, y, -8 if t < 0 else 4 + 6*min(1., 7*t) + 1.4*cos(12*a+4*t))
            p.y += 8*t*t
            verts.append(tuple(p*.001))
            if row:
                u = (row-1)*n+j
                v = (row-1)*n+(j+1)%n
                faces.append((u, v, v+n, u+n))
    base, top = len(verts), len(verts)+1
    verts.extend(((0., .256, 0.), (0., .402, -.009)))
    for i in range(n):
        j = (i+1)%n
        faces.extend(((base, j, i), (base-n+i, base-n+j, top)))
    g.mesh('Hair | roots', verts, faces, _CHESTNUT[0])


def _path(curve, t):
    a, b, c, d = curve
    s = 1-t
    p = a*(s*s*s) + b*(3*s*s*t) + c*(3*s*t*t) + d*(t*t*t)
    tangent = ((b-a)*(s*s) + (c-b)*(2*s*t) + (d-c)*(t*t)).normalized()
    return p, tangent


def _shell(batch, shade, start, rings, end):
    verts, faces, colors = batch.setdefault(shade, ([], [], []))
    base = rgb(_CHESTNUT[shade])
    root = len(verts)
    verts.append(tuple(start*.001))
    colors.append(tuple(.66*c for c in base))
    n = len(rings[0])
    for k, ring in enumerate(rings):
        r = len(verts)
        verts.extend(tuple(v*.001) for v in ring)
        # Paint a warm band over the crest and a cooler root shadow. The
        # vertex pigment survives the game bake independently of studio lights.
        t = (k+1)/(len(rings)+1)
        light = sin(pi*t)**.72
        for j in range(n):
            side = sin(2*pi*j/n + .34)
            value = .73+.24*light+.12*side if n > 3 else .82+.22*light
            colors.append((base[0]*value, base[1]*value, base[2]*(.24+.76*value)))
            i, nxt = r+j, r+(j+1)%n
            faces.append((i-n, nxt-n, nxt, i) if k else (root, nxt, i))
    tip = len(verts)
    verts.append(tuple(end*.001))
    colors.append(tuple(.77*c for c in base))
    for j in range(n):
        faces.append((tip-n+j, tip-n+(j+1)%n, tip))


def _lock(batch, curve, width, depth, shade, steps=9, sides=8, accents=0):
    """Sweep a flattened tuft along a cubic with a transported radial frame."""
    curve = tuple(Vector(p) for p in curve)
    rings = []
    last = None
    for i in range(1, steps):
        t = i/steps
        p, tangent = _path(curve, t)
        radial = p - Vector((0., 221., -7.))
        across = radial.cross(tangent).normalized()
        if last is not None:
            previous = (last - tangent*tangent.dot(last)).normalized()
            if across.dot(previous) < 0:
                across.negate()
            across = previous.lerp(across, .48).normalized()
        up = tangent.cross(across)
        last = across
        taper = sin(pi*t)**.82 * (1.46-1.13*t)
        # The slanted crest gives the two flanks different planes of light.
        ring = []
        for j in range(sides):
            phi = j*2*pi/sides
            h = sin(phi) * (1. + .21*cos(phi))
            ring.append(p + (across*(width*cos(phi))+up*(depth*h))*taper)
        rings.append(ring)
    _shell(batch, shade, curve[0], rings, curve[-1])

    # Short, tapering ridges trace one facet of the swept surface. Their
    # highlights break up the broad locks without a particle system or maps.
    for k in range(accents):
        edge = (sides//4 + (0 if k else -1)) % sides
        strip = []
        offset = (int(abs(curve[-1].x)) + shade) % 3
        first, last = 1+k, len(rings)-1-offset
        for i in range(first, last+1):
            a, b = rings[i][edge:edge+2]
            p, tangent = _path(curve, (i+1)/steps)
            along = (b-a).normalized()
            normal = along.cross(tangent).normalized()
            u = (i-first)/(last-first)
            pos = a.lerp(b, .42+.14*sin(u*pi+k+offset))
            if i == first:
                start = pos-normal*.18
            elif i == last:
                end = pos-normal*.16
            else:
                half = min(1.15 if not k else .64, (b-a).length*.28)*sin(pi*u)**.55
                strip.append((pos+along*half-normal*.56, pos-along*half-normal*.56, pos+normal*.72))
        if strip:
            _shell(batch, min(8, shade+2+k), start, strip, end)


def _flush(g, zone, batch):
    for shade, (verts, faces, colors) in sorted(batch.items()):
        g.mesh(f'Hair | {zone} {shade:02}', verts, faces, colors)
    batch.clear()


def build(g):
    g.part('head')
    _root_mesh(g)
    batch = {}

    # Short overlapping locks angled down from the whorl to the neck.
    for i in range(-12, 13):
        a = pi + i*.1005
        edge = _sample(_EDGE, pi-abs(i)*.1005)[0]
        length = edge - 11 + 10*cos(4.39*i)
        turn = .12 + .09*sin(i*1.8)
        curve = (_scalp(a-turn, 320+10*sin(i), 1),
                 _scalp(a-.15, 254, 31+5*cos(i)),
                 _scalp(a+.045, edge+57, 24+6*sin(i)),
                 _scalp(a+turn*.22, length, 5+7*cos(i*2.37)))
        _lock(batch, curve, 18+3*cos(1.77*i), 8, (1, 2, 1, 3, 2)[i%5], 8, 7, i%2)
    for i in range(-7, 8):
        a = pi+i*.159
        curve = ((33, 375, -80), _scalp(a+.34, 342, 28),
                 _scalp(a-.05, 297, 52+4*sin(i*2.7)),
                 _scalp(a-.19, 196+24*sin(2.47*i), 17+11*cos(i)))
        _lock(batch, curve, 23+3*sin(i), 11, (2, 3, 4, 2)[i%4], 8, 8, 1)
    for i in range(-3, 4):
        a = pi+i*.285
        edge = 100 + 38*sin(i*1.95) + 11*abs(i)
        curve = (_scalp(a+.41, 282, 7), _scalp(a+.21, 244, 47),
                 _scalp(a-.09, edge+62, 31), _scalp(a-.12, edge, 12))
        _lock(batch, curve, 17+3*sin(i), 7, (1, 2, 3)[i%3], 8, 7)
    _flush(g, 'nape', batch)

    # The short sides sweep back just over the ear. A separate tapered group
    # in front of the ear fades into the facial stubble.
    for s in (-1, 1):
        for i in range(4):
            a = 1.16+i*.06
            curve = (_scalp(s*(a-.23), 272, -4), _scalp(s*(a-.16), 220, 11),
                     _scalp(s*a, 160+i*5, 13), _scalp(s*(a-.03), 125+12*cos(i*2.53), 2))
            _lock(batch, curve, 11, 4, (2, 3, 1, 2)[i], 8, 7, i%2)
        for i in range(2):
            a = 1.16 + .12*i
            curve = (_scalp(s*(a-.05), 186, 6), _scalp(s*a, 156, 17),
                     _scalp(s*(a+.04), 133, 10), _scalp(s*(a+.01), 105+9*i+4*s, 3))
            _lock(batch, curve, 4.6, 2.4, 2+i, 7, 6)
        for i in range(10):
            a = .88+.096*i
            end = a+.43
            y = (181, 199, 202, 207, 203, 198, 176, 148, 134, 114)[i]
            curve = (_scalp(s*(a-.23), 313+3*i, -8),
                     _scalp(s*(a-.14), 294+16*cos(4*i+s), 30),
                     _scalp(s*(a+.26), y+57, 33+5*sin(i*s)),
                     _scalp(s*end, y, 15+6*sin(i*7)))
            _lock(batch, curve, 23, 8, (3, 2, 4, 2, 3)[(i+s)%5], 8, 8, 1)
        _flush(g, 'temple ' + ('R' if s < 0 else 'L'), batch)

    # Broad overlapping planes radiate backwards and left from an offset part.
    # The crown needs as much directional detail as the face for the game view.
    crown = (
        ((57, 366, 0), (-20, 430, 53), (-118, 390, 9), (-185, 316, 15)),
        ((56, 376, -8), (-30, 438, 15), (-121, 383, -9), (-172, 324, -56)),
        ((22, 377, 19), (-38, 433, 29), (-155, 359, 11), (-179, 280, -37)),
        ((62, 357, 26), (135, 420, 55), (166, 346, 34), (190, 290, 3)),
        ((74, 359, 51), (162, 373, 65), (169, 305, 12), (185, 268, -13)),
        ((59, 370, -30), (112, 381, -113), (90, 368, -154), (124, 306, -158)),
        ((27, 368, -61), (91, 402, -143), (65, 367, -164), (51, 309, -206)),
        ((24, 379, -71), (41, 409, -139), (6, 373, -208), (-35, 297, -213)),
        ((18, 366, -81), (-7, 414, -162), (-62, 373, -187), (-88, 307, -186)),
        ((30, 369, -51), (-32, 412, -134), (-130, 335, -151), (-152, 298, -138)),
        ((30, 365, -59), (77, 412, -81), (12, 424, -155), (-68, 354, -177)),
        ((41, 359, -45), (43, 432, -122), (-77, 391, -153), (-115, 349, -157)),
        ((36, 367, -34), (10, 428, -122), (-99, 376, -111), (-132, 406, -124)),
        ((62, 350, -21), (26, 444, -90), (-95, 409, -105), (-178, 314, -100)),
        ((65, 365, -31), (1, 451, -63), (-94, 373, -112), (-188, 359, -57)),
        ((55, 373, -27), (18, 410, -36), (-127, 403, -72), (-194, 266, -64)),
        ((56, 365, -6), (-12, 432, -51), (-139, 386, -24), (-164, 305, -88)),
        ((64, 370, 20), (1, 443, -31), (-124, 352, -31), (-179, 369, -27)),
        ((46, 366, -47), (118, 415, -22), (108, 370, -144), (91, 363, -152)),
        ((35, 366, -21), (148, 426, -72), (128, 358, -111), (181, 310, -123)),
        ((71, 359, -34), (159, 389, -29), (147, 304, -114), (189, 277, -105)),
        ((54, 368, -13), (133, 419, -38), (181, 334, -34), (180, 281, -60)),
        ((42, 375, 11), (95, 411, 6), (112, 372, -36), (169, 375, -33)),
        ((62, 372, 18), (132, 417, 19), (175, 327, -10), (199, 305, -33)),
    )
    for i, curve in enumerate(crown):
        _lock(batch, curve, 29+5*cos(i*2.4), 15+3*sin(i), (3, 4, 2, 4, 3)[i%5],
              9 if i < 10 else 11, 8 if i < 10 else 9, i%2 if i < 10 else 1+i%2)
    _flush(g, 'whorl', batch)

    # Fringe, from the temples inward, then the raised locks over the part.
    # Vary the tip depth and length independently for the profile and front.
    fringe = (
        (3, 25, 12, (19, 363, 46), (-112, 400, 69), (-171, 327, 103), (-186, 251, 75)),
        (2, 24, 11, (44, 356, 59), (-58, 397, 105), (-138, 352, 139), (-149, 251, 123)),
        (3, 26, 16, (30, 369, 60), (-25, 421, 87), (-176, 332, 83), (-198, 330, 39)),
        (4, 28, 14, (63, 361, 85), (-25, 402, 145), (-117, 350, 165), (-115, 260, 164)),
        (3, 28, 13, (63, 343, 109), (14, 374, 162), (-93, 340, 183), (-83, 277, 189)),
        (2, 30, 16, (86, 320, 106), (45, 364, 173), (-46, 322, 181), (-38, 251, 201)),
        (4, 21, 10, (87, 326, 100), (89, 348, 160), (37, 316, 179), (18, 279, 194)),
        (3, 19, 10, (82, 326, 107), (125, 332, 136), (133, 310, 129), (140, 260, 130)),
        (4, 26, 11, (53, 343, 73), (142, 376, 129), (129, 298, 111), (167, 257, 103)),
        (3, 23, 11, (57, 365, 83), (108, 377, 116), (179, 352, 59), (188, 276, 60)),
        (4, 30, 16, (4, 371, 22), (19, 421, 133), (-114, 350, 87), (-186, 376, 31)),
        (3, 28, 15, (68, 356, 83), (-16, 434, 156), (-99, 349, 82), (-158, 388, 46)),
        (5, 25, 14, (78, 347, 102), (6, 422, 172), (-78, 360, 116), (-169, 306, 103)),
        (4, 24, 13, (72, 341, 126), (14, 399, 170), (-102, 343, 170), (-115, 316, 159)),
        (5, 27, 13, (77, 339, 111), (71, 413, 95), (-48, 429, 38), (-112, 413, 49)),
        (4, 24, 14, (86, 343, 111), (106, 411, 62), (6, 409, 10), (-13, 449, -19)),
        (3, 22, 12, (95, 340, 89), (78, 386, 92), (113, 408, 40), (69, 437, 5)),
        (5, 19, 11, (103, 340, 81), (111, 381, 90), (149, 376, 45), (175, 368, 32)),
    )
    for i, (shade, w, h, *curve) in enumerate(fringe):
        _lock(batch, curve, w, h, shade, 12, 10, 1+(i%3 != 1))
    _flush(g, 'sweep', batch)

    # Finer splits at the silhouette, all rooted within the larger masses.
    splits = (
        ((-66, 363, 102), (-121, 371, 115), (-160, 339, 95), (-197, 347, 60)),
        ((-121, 328, 84), (-156, 329, 87), (-171, 288, 70), (-199, 277, 58)),
        ((-71, 360, 130), (-104, 361, 164), (-125, 327, 160), (-129, 283, 157)),
        ((-26, 360, 158), (-81, 343, 183), (-75, 315, 190), (-102, 301, 192)),
        ((31, 344, 152), (-13, 337, 191), (-32, 321, 205), (-54, 269, 208)),
        ((66, 343, 132), (39, 354, 180), (26, 313, 190), (-8, 299, 197)),
        ((92, 338, 123), (129, 339, 155), (123, 301, 144), (136, 282, 148)),
        ((102, 354, 98), (150, 381, 87), (172, 333, 59), (196, 324, 56)),
        ((90, 352, 78), (126, 383, 75), (112, 423, 40), (96, 441, 30)),
        ((74, 380, 54), (61, 434, 20), (21, 417, 45), (0, 448, 28)),
        ((19, 405, 44), (-25, 429, 27), (-62, 410, 51), (-107, 436, 44)),
        ((4, 389, -56), (-57, 411, -108), (-128, 365, -72), (-171, 381, -84)),
    )
    for i, curve in enumerate(splits):
        _lock(batch, curve, 7+2*cos(i), 4, (3, 2, 4, 3)[i%4], 9, 6)
    _flush(g, 'split ends', batch)
