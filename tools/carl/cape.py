"""Articulated Nightgaunt hide, with the campaign's two shoulder and two hem pivots."""
from math import cos, pi, sin, tau


# The panel coordinates below are millimetres measured from the body's pivot.
# Both panels share the row at t = 0 and overlap behind the fold while bending.
_UPPER = (-1., -.95, -.88, -.79, -.67, -.54, -.41, -.28, -.16, -.058, 0., .055, .059)
_LOWER = (-.086, 0., .11, .24, .38, .51, .63, .74, .83, .91, .966, .986, 1.)
_TEETH = {-1: (0, 9, 19, 27, 38), 1: (0, 8, 18, 29, 38)}
_SCOOPS = {-1: (119, 85, 154, 105), 1: (96, 152, 98, 143)}


def _pattern(s, i):
    """Compute the four scallops with differently spaced points on either side."""
    knots = _TEETH[s]
    k = next(k for k in range(4) if i <= knots[k+1])
    f = (i-knots[k]) / (knots[k+1]-knots[k])
    u = i/38.
    cove = sin(pi*f)**.62
    depth = _SCOOPS[s][k]*(1-.39*f*f if k == 3 else 1.)
    drop = 581-181*u-46*sin(3*pi*u)-depth*cove
    drop += cove*(7*sin(19*i+s)+5*cos(11*i))
    # Longer cuts split the bat-wing scallops into worn, uneven tails.
    cuts = {3: 27, 14: 59, 25: 34, 34: 48} if s < 0 else {6: 41, 16: 26, 22: 54, 32: 31}
    drop -= cuts.get(i, 0)
    return u, k+f, drop


def _point(s, i, t, lower):
    u, phase, drop = _pattern(s, i)
    width = sin(pi*u)
    if t < 0:
        a = -t
        x = -39+539*u - a*(115*u-5)
        y = -15+a*(637-113*u*u)
        z = -355+25*u + a*(50-42*u)+a*a*(89-6*u)
        z -= 28*width*a
        z += 24*(a*u)**7
    else:
        a = t
        x = -39+539*u + (123*u-4)*a
        y = -15 - a*drop - a*(1-a)*.71*(550-135*u-drop)
        z = -355+25*u - a*(196-82*u)
    # A controlled sideways billow and a smaller reverse curl near the points.
    # Keep the overlap down the centre wider than the sideways flutter.
    x += (15*sin(5*t+u*2+s) + 6*sin(11*t+7*u))*width
    x += 12*u*sin(6*t+2*u+s) + 13*u*t*t
    x += max(t, 0.)**4*(19*s*width + 8*sin(phase*pi))
    z += 12*s*(1-u)**4 + 8*sin(3*t+2*u+s)*width
    # Gather tight pleats beneath the mantle. The folds travel down the cloth
    # and flatten into the valleys between the lower points.
    pleat = phase + .094*sin(2.7*t+6*u+s) + .057*cos(6*t+8*u)
    ridge = (.5+.5*cos(tau*pleat))**.69
    ripple = sin(4*pi*phase+2*t+s)
    fullness = 1-.84*max(-t, 0.)**3
    z += fullness*((.55-ridge)*(37+12*sin(2*t+7*u+s))+5*ripple)
    z += 6*sin(12*u-7*t)*width
    if lower:
        z += 1.85*max(0., 1-3*abs(t))
    # Grade the leather from a cool recess to a warmer, abraded ridge.
    light = (ridge-.5)*20 + 2*ripple + 2*cos(21*u+s+t)
    if lower and t < 0:
        light -= 3
    wear = max(0., (t-.91)/.09)**2 * (15+8*sin(31*i))
    return (s*x, y, z), (32+light+wear, 30+light+.69*wear, 41+light+.55*wear)


def _panel(g, s, lower):
    rows = _LOWER if lower else _UPPER
    pivot = (223*s, -15, -359) if lower else (135*s, 581, -218)
    # Each slit spans one column. Move the bordering vertices inward so it
    # ends in a point while preserving a closed shell around the hole.
    tears = []
    if lower:
        tears = [(10, 5, 7), (24, 7, 9), (35, 3, 5)] if s < 0 else [(6, 6, 9), (26, 4, 6)]
    elif s > 0:
        tears = [(32, 6, 8)]
    n = 39
    count = len(rows)*n
    coords, paints, faces = [], [], []
    for t in rows:
        for i in range(n):
            p, color = _point(s, i, t, lower)
            coords.append(tuple((v-o)*.001 for v, o in zip(p, pivot)))
            paints.append(tuple(c/255 for c in color))
    exclude = set()
    for j, first, last in tears:
        for k in range(first, last+1):
            a = k*n+j
            u = (k-first)/(last-first)
            centre = .2+.61*u
            half = .04+.36*sin(pi*u)
            left, right = coords[a], coords[a+1]
            for l, v in enumerate((centre-half, centre+half)):
                coords[a+l] = tuple(p+(q-p)*v for p,q in zip(left, right))
                paints[a+l] = (.245, .200, .220)
            if k < last:
                exclude.add(a)
    # Rear and lining have independent vertices and opposite winding. Walk the
    # boundary once to turn the leather around the outer rim and every tear.
    boundary = set()
    for k in range(len(rows)-1):
        for j in range(n-1):
            a = k*n+j
            if a in exclude:
                continue
            q = (a, a+1, a+n+1, a+n)
            if s < 0:
                q = q[::-1]
            faces.append(q)
            faces.append(tuple(i+count for i in reversed(q)))
            for x,y in zip(q,q[1:]+q[:1]):
                if (y,x) in boundary:
                    boundary.remove((y,x))
                else:
                    boundary.add((x,y))
    for a,b in sorted(boundary):
        faces.append((b,a,a+count,b+count))
    coords += [(x,y,z+.0034) for x,y,z in coords]
    paints += [(.80*r,.79*g0,.77*b) for r,g0,b in paints]
    g.mesh('Nightgaunt | torn train' if lower else 'Nightgaunt | pleats', coords, faces, paints)
    edge = [coords[k*n+n-1] for k in range(len(rows))]
    r = [.0055-.004*max(0., t)**2 for t in rows]
    g.tube('Hide | rolled selvage', edge, r, '3e3540', n=7)
    if lower:
        # Frayed binding traces the scallops. Taper it at each claw-like tip.
        tips = _TEETH[s]
        edge = coords[count-n:count]
        r = [.001 if j in tips else .0023+.0006*sin(j) for j in range(n)]
        g.tube('Hide | distressed hem', edge, r, '493d43', n=6)


def build(g):
    for s, suffix in ((-1,'L'), (1,'R')):
        g.part('cape'+suffix)
        _panel(g, s, False)
        g.part('hem'+suffix)
        _panel(g, s, True)
