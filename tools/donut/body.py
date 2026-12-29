"""Princess Donut's coat in body space. Measurements below are millimetres.

The unbroken undercoat, bib, ruff and ventral feathering remain on the body
joint. The fluffed-up blanket from the withers back lives on 'pelt', which
the game exchanges for the fitted scale skirt when she equips her armour.
"""
from math import cos, sin, tau, pi, hypot, sqrt
from random import Random


WALNUT = ('2b1d21', '463333')
UMBER = ('40282a', '67453b')
CHESTNUT = ('633625', 'a36036')
COPPER = ('914925', 'ce813f')
CARAMEL = ('b96930', 'e7a865')
HONEY = ('ce8241', 'f6c88b')
FAWN = ('b37d54', 'eed2a9')
CREAM = ('d6aa78', 'f9e2b7')
IVORY = ('e5c18d', 'ffedcd')
SILK = ('f6d6a6', 'fff7e7')
DOWN = ('ffe8c6', 'fffdf0')


def smooth(x):
    v = min(max(x, 0), 1)
    return v*v*(3 - 2*v)


def metres(p):
    return tuple(v * .001 for v in p)

def chest(x,y,z):
    # Place a shallow hollow beneath the gold or silver butterfly. The
    # lower wings swing into this hollow on launch, away from the collar.
    centre=smooth((125-abs(x))/48)
    fall=smooth((y+169)/67)*smooth((23-y)/52)
    tip=smooth((y+168)/60)*smooth((-y-32)/42)
    return z-(32*fall+14*tip)*centre*smooth((z-331)/72)


# Cranial (+Z) and caudal sections of one continuous barrel. A low waist
# leaves a little light between the walking legs and the hanging coat.
#     z, half breadth, spine, belly depth
SECTIONS = [
    (-417,  12,  18,  14), (-409,  56,  59,  57), (-389, 104,  97,  99),
    (-359, 152, 132, 140), (-323, 183, 164, 167), (-279, 205, 189, 187),
    (-239, 215, 200, 194), (-196, 215, 205, 193), (-151, 208, 209, 185),
    (-107, 201, 212, 178), ( -62, 201, 216, 176), ( -19, 204, 220, 180),
    (  23, 210, 222, 188), (  63, 216, 224, 198), ( 106, 219, 225, 207),
    ( 150, 217, 225, 214), ( 188, 211, 220, 219), ( 232, 205, 210, 221),
    ( 272, 200, 199, 213), ( 308, 188, 180, 193), ( 341, 163, 153, 168),
    ( 369, 133, 129, 135), ( 393,  93, 103,  93), ( 409,  55,  72,  55),
    ( 417,  14,  24,  20),
]


def surface(z, a):
    """An angle starts on the spine and increases towards animal left."""
    for left, right in zip(SECTIONS, SECTIONS[1:]):
        if z <= right[0]:
            break
    t = min(1, max(0, (z-left[0])/(right[0]-left[0])))
    w, h, d = (u+(v-u)*t for u, v in zip(left[1:], right[1:]))
    x, y = w*sin(a), cos(a)*(h if cos(a) > 0 else d)
    # Slight compression along the arc of the necklace.
    radius = hypot(x/196, (z-215)/211)
    if radius > 1 and z > 96:
        weight = smooth((z-96)/54) * smooth((116-abs(y-56))/65)
        scale = 1-weight*(1-1/radius)
        x *= scale
        z = 215+(z-215)*scale
    return x, y, z


def mottling(z, a, variation=0):
    """Connected islands of warm pigment stretch over several hair groups.

    Offset the colour field *along* the spine on either side of the part.
    The dark saddle widens at the tail, where the plume starts in walnut.
    """
    t = z * .018
    field = (.93*sin(4*a + .83*sin(t-1.3) + .55*t)
             + .69*cos(8*a + 1.2*sin(t) - .59*t)
             + .52*sin(2*a - t*1.74 + .83)
             + .22*sin(14*a + 1.8*t + 1.7*sin(3*a + t)))
    field += variation - smooth((-z-228)/122)*smooth((1.54-abs(a))/.9)
    if field > 1.12:
        return HONEY if field > 1.61 else CARAMEL
    if field > .57:
        return COPPER
    if field > .24:
        return CHESTNUT
    return UMBER if field > -.34 else WALNUT


def barrel(g):
    n = 44
    vertices, faces, colors = [], [], []
    for j, (z, *_) in enumerate(SECTIONS):
        for i in range(n):
            a = (i/n-.5)*tau
            x, y, d = surface(z, a)
            vertices.append(metres((x, y, chest(x,y,d))))
            tone = mottling(z, a)
            if d > 300 and abs(x) < .77*(d-238):
                tone = CREAM
            elif d > 294 or (abs(a) > 2.61 and z > -165):
                tone = FAWN
            elif 40 < z < 205 and y > -32:
                tone = UMBER
            colors.append(tuple(c/255 for c in bytes.fromhex(tone[0])))
            if j:
                p, q = (j-1)*n+i, (j-1)*n+(i+1)%n
                faces.append((p, p+n, q+n, q))
    faces.extend((tuple(range(n)), tuple(reversed(range(len(vertices)-n, len(vertices))))))
    g.mesh('Fur | Ribcage and haunches', vertices, faces, colors)


class Coat:
    """Shared cutting patterns. Thin split ends turn independently at the tip."""
    def __init__(self, g):
        self.g = g
        self.rng = Random(69903)

    @staticmethod
    def hem(point):
        # The seated body tilts backward. Roll the longest rear strands
        # under the haunch along the plane of the interview cushion.
        x,y,z=point
        excess=max(0.,-271-.95*y-.317*z+.008*abs(x))
        # Front tips also need to clear the lowest breathing phase
        # immediately after landing from a leap.
        front=max(0.,-302-.997*y+.076*z)
        # Let the side curls turn up over each foreleg. Keep the longer
        # central tuft between the planted paws and clear of the talisman.
        hem=smooth((z-177)/94)*smooth((-y-118)/122)*(26+35*smooth((abs(x)-10)/116))
        return metres((x,y+excess*excess/(30+excess)+front*front/(15+front)+hem,chest(x,y,z)))

    def lock(self, name, path, out, w, d, tone, hairs=70, split=False, n=7):
        if len(path) == 5:
            ws, ds = (.65, 1, .82, .44, 0), (.68, 1, .83, .48, 0)
        else:
            ws, ds = (.66, 1, .57, 0), (.66, 1, .63, 0)
        self.g.lock(name, [self.hem(p) for p in path], metres(k*w for k in ws),
                    metres(k*d for k in ds), out, tone, n=n, hairs=hairs)
        if not split:
            return
        # The small lock originates under the broad one. Break away in a
        # different plane, so that the split reads from a side view too.
        u = self.rng.uniform
        a, b, c = (q-p for p, q in zip(path[0], path[-1]))
        x, y, z = out
        edge = (b*z-c*y, c*x-a*z, a*y-b*x)
        side = self.rng.choice((-1, 1))*w/max(.001, hypot(*edge))
        curl = u(-.36, .6)
        fork = [tuple(p + e*side*across + v*d*lift
                      for p, e, v in zip(pt, edge, out))
                for pt, across, lift in zip(path[-4:], (.21, .5, .44, curl), (.32, .84, .71, .94))]
        fork[-1] = tuple(t + (t-s)*u(-.18, .49) for s, t in zip(fork[-2], fork[-1]))
        self.lock(name+' split', fork, out, w*u(.18, .33), d*.31, tone, 17, n=5)

    def bib(self):
        """Pale waterfall under the butterfly. The longest S bends gather
        in the middle. Ochre curls on either side frame the creamy blaze.
        """
        u = self.rng.uniform
        for side in (-1, 1):
            # x, y, z down each centreline, from the skin outwards.
            lines = [
                (FAWN, 46, 29, [(45,-43,337),(65,-124,369),(73,-190,343),(58,-218,313),(48,-244,273)]),
                (IVORY, 47, 26, [(9,-57,368),(20,-134,384),(18,-205,341),(24,-237,315),(3,-263,285)]),
                (CARAMEL, 50, 26, [(127,-12,299),(160,-74,320),(156,-120,299),(127,-152,280),(119,-200,256)]),
                (HONEY, 42, 29, [(116,-14,327),(127,-72,360),(123,-118,353),(93,-173,318),(97,-218,304)]),
                (FAWN, 37, 20, [(58,-29,363),(90,-93,385),(77,-151,362),(78,-199,338),(60,-234,320)]),
                (SILK, 40, 22, [(27,-10,385),(47,-97,406),(39,-161,381),(21,-196,358),(22,-230,328)]),
                (IVORY, 38, 22, [(78,-18,365),(86,-75,402),(79,-125,396),(55,-161,374),(53,-210,359)]),
                (HONEY, 33, 18, [(129,-30,330),(151,-61,351),(136,-104,364),(115,-133,357),(92,-179,341)]),
                (SILK, 34, 22, [(33,15,384),(49,-50,417),(35,-101,417),(17,-142,397),(25,-177,385)]),
            ]
            for i, (tone, w, d, path) in enumerate(lines):
                skew = u(-12, 11)
                pts = [(s*side+u(-3, 3), y+skew*k/4, z+u(-3, 3)) for k, (s,y,z) in enumerate(path)]
                self.lock('Chest cascades', pts, (side*path[1][0]/215, -.19, 1), w, d, tone,
                          hairs=113, split=i != 0)

            # The two rows overlap like a stole around the front shoulders.
            # Fan out from the chain, then turn back beneath the armpit.
            tiers = ((SILK, DOWN, IVORY, CREAM, FAWN, HONEY, CARAMEL, CHESTNUT, UMBER),
                     (DOWN, SILK, IVORY, CREAM, HONEY, CARAMEL, CARAMEL, COPPER, UMBER, WALNUT))
            for row, palette in enumerate(tiers):
                for i, tone in enumerate(palette):
                    f = (i+.46+u(-.14, .14))/len(palette)
                    angle = side*(f*1.76-.035)
                    fall = (166-row*53)*(1-.38*f)*u(.82, 1.19)
                    fall += (23-15*f)*cos(2.2*i+.8*side)
                    start = 9+16*row+17*f
                    sweep = side*u(.07, .23)*(f+.24)
                    path = []
                    for t, r in zip((0, .32, .6, .82, 1), (167, 202, 211, 211, 219)):
                        phi = angle + sweep*t + side*.076*sin(4.8*t)
                        # Bed the butterfly into a shallow hollow at centre.
                        pad = 1-smooth((f-.13)/.2)
                        radius = r+row*(7+7*sin(pi*t)-15*pad) + 25*f*t - 38*(1-row)*t*t
                        y = start - fall*t + 8*f*row*t*t
                        path.append((radius*sin(phi), y, 215+radius*cos(phi) - 15*f*t))
                    self.lock('Collar curls', path, (sin(angle), 0, cos(angle)), u(22, 33),
                              u(12, 21), tone, hairs=92, split=(i+row)%3 != 1)

        # The central blaze crosses the parting in loose S curves. Keep it
        # luminous all the way down where the chin casts its deepest shadow.
        for w, d, tone, path in [
            (40, 24, SILK, [(0,-48,361),(-12,-113,402),(7,-180,377),(13,-220,351),(-5,-266,307)]),
            (38, 17, DOWN, [(6,14,382),(-12,-54,419),(-9,-112,418),(8,-149,401),(6,-188,388)]),
            (19, 13, SILK, [(31,-34,398),(7,-103,421),(16,-151,407),(31,-171,382),(20,-212,369)]),
            (18, 11, DOWN, [(-8,-71,375),(-22,-122,422),(-9,-162,403),(4,-201,383),(-2,-236,347)]),
        ]:
            self.lock('Ivory blaze', path, (0, -.22, 1), w, d, tone, 90, split=True)

    def shoulders(self):
        u = self.rng.uniform
        for side in (-1, 1):
            # Mantle sweeping from behind the ears towards the shoulder
            # blades. A darker patch between the gold streaks bears the mark.
            for j, (z, length) in enumerate(((150, 111), (202, 120), (252, 104))):
                for i in range(13):
                    a = i*.134+u(-.036, .036)+j*.035
                    if i > 3 and j < 2:
                        continue
                    if a < .45 and side < 0 and i == 0:
                        continue
                    tone = ((UMBER, WALNUT, UMBER, COPPER, CHESTNUT, WALNUT, WALNUT, UMBER, UMBER,
                             WALNUT, UMBER, WALNUT, COPPER),
                            (COPPER, CARAMEL, HONEY, CARAMEL, CARAMEL, HONEY, COPPER, CHESTNUT,
                             UMBER, COPPER, CARAMEL, UMBER, WALNUT),
                            (WALNUT, UMBER, COPPER, CHESTNUT, WALNUT, UMBER, WALNUT, COPPER,
                             HONEY, CARAMEL, HONEY, CHESTNUT, UMBER))[j][i]
                    drift = u(.13, .31)*sin(a)
                    reach = u(.90, 1.09)*length
                    path = []
                    for t, r in zip((0,.28,.6,.82,1), (185, 223, 238, 241, 252)):
                        b = a+drift*t-.044*sin(6*t)
                        radius = r - 24*smooth((b-.94)/.45)
                        if j == 2:
                            radius -= 17*smooth((b-.4)/.3)
                        path.append((side*sin(b)*radius, cos(b)*radius+3, z-reach*t))
                    self.lock('Shoulder mantle', path, (side*sin(a), cos(a), 0), u(27, 37),
                              u(14, 23), tone, split=(i+2*j)%3 == 0)

        # Flatten the fibres against the tangent plane of the shoulder
        # emblem. This dark fan also blends into the unmarked coat.
        for side in (-1, 1):
            for i in range(11):
                z = 42+i*13+u(-3, 3)
                path = []
                hook = u(-9, 11)
                for h, plane, shift in ((111,189,23),(68,231,16),(12,236,0),(-36,242,-5),
                                        (u(-69, -55),228,hook-9)):
                    path.append((side*(.822*plane-.57*h), .57*plane+.822*h, z+shift))
                tone = (WALNUT, CHESTNUT, UMBER, WALNUT, UMBER, WALNUT, WALNUT,
                        UMBER, CHESTNUT, COPPER, CARAMEL)[i]
                self.lock('Tattoo ground', path, (side*.822, .57, 0), u(13, 18), 15, tone, hairs=57, n=6)

    def breast(self):
        """Fine, continuous inner bib beneath the swinging butterfly.
        The hollow is cut into the locks above. This lining follows its
        curvature, keeping the base of the coat out of sight in the front.
        """
        rng=Random(867)
        for i in range(-9,10):
            x=10.6*i
            f=abs(i)/9
            sway=rng.uniform(-9,9)
            k=rng.uniform(-6,7)
            path=[(.88*x,17,361),
                  (.93*x+sway*.35,-29+k,392-4*f),
                  (x+sway,-71+k,378-5*f),
                  (x*.89+sway*.5,-119+k,376-7*f),
                  (x*.81-sway*.3,-154+k+17*f,381-13*f),
                  (x*.62+sway*.2,-192+k+25*f,363-11*f)]
            tone=(IVORY if abs(i)%3 else SILK) if f<.71 else (CREAM if i%2 else FAWN)
            self.g.lock('Folded breast',list(map(metres,path)),
                        metres((6,14,16,16,10,0)),metres((5,8,6,7,5,0)),
                        (i*.037,.03,1),tone,n=6,hairs=66)

    def scapula(self):
        """Long open waves below the mark, between the bib and cinch."""
        u = self.rng.uniform
        for side in (-1, 1):
            for row, palette in enumerate((
                (UMBER, CHESTNUT, COPPER, CARAMEL, CHESTNUT, UMBER, WALNUT, UMBER, CHESTNUT),
                (WALNUT, WALNUT, UMBER, WALNUT, UMBER, CHESTNUT, COPPER, HONEY),
            )):
                for i, tone in enumerate(palette):
                    z0 = 72+i*18+u(-6, 6)
                    length = u(163, 203) - 17*row
                    start = 23 + 70*row
                    curl = u(-18, 22)
                    path = []
                    radii = (184, 218, 231, 223, 229) if row else (187, 225, 226, 209, 189)
                    for t, x in zip((0, .28, .55, .79, 1), radii):
                        z = z0-23*t+curl*sin(4.6*t)
                        y = start-length*t
                        x -= 24*smooth((z-144)/45)*smooth((y+3)/50)
                        path.append((side*x, y, z))
                    self.lock('Shoulder waves', path, (side, 0, 0), u(21, 32), u(14, 21), tone,
                              hairs=63, split=(i+row)%3 != 2)

    def breeches(self):
        """Wrap the rear opening of the skirt. The upper two ranks part
        around the plume, the lower ranks curl beneath the seated thighs.
        """
        u = self.rng.uniform
        for j, colours in enumerate((
            (CHESTNUT, UMBER, WALNUT, WALNUT, UMBER, WALNUT, COPPER),
            (UMBER, WALNUT, CHESTNUT, COPPER, UMBER, WALNUT, UMBER, WALNUT, UMBER),
            (WALNUT, UMBER, WALNUT, UMBER, CHESTNUT, COPPER, CARAMEL, CHESTNUT, UMBER, WALNUT),
            (COPPER, CARAMEL, CHESTNUT, UMBER, WALNUT, UMBER, WALNUT, CHESTNUT, UMBER),
        )):
            for i, tone in enumerate(colours):
                f = 2*(i+u(.34, .66))/len(colours)-1
                start = 1.06-.47*j+u(-.03, .03)
                span = u(.81, 1.01)
                curl = u(8, 26)*(1 if f > 0 else -1)
                path = []
                for t, lift in zip((0, .32, .60, .84, 1), (-32, 2, 18, 21, 24)):
                    a = start - t*span
                    x = f*179+curl*sin(t*4.5)
                    r = sqrt(1-(x/228)**2)
                    y = (r*197+lift)*sin(a)-t*t*18
                    z = -222-(r*192+lift)*cos(a)-t*7
                    path.append((x, y, z))
                self.lock('Breeches', path, (f*.78, sin(start), -cos(start)), u(29, 38),
                          u(17, 23), tone, hairs=57, split=(i+j)%3 == 0)

    def sweep(self, a, z, belly):
        """Follow the curvature of the ribcage, turning downhill over
        the flanks and around the root of the moving plume.
        """
        u = self.rng.uniform
        s = 1 if a > 0 else -1
        rump = smooth((-z-214)/148)
        arc = sin(a)*u(.31, .56) + u(-.072, .072)
        reach = (100 + 36*cos(a))*u(.85, 1.17) * (1-.46*rump)
        curl = u(-.094, .074)
        height = u(.85, 1.16)
        path = []
        for t, r in zip((0,.28,.59,.82,1), (-23, 5, 21, 25, 36)):
            b = a + arc*t + s*curl*sin(t*5.8)
            x, y, d = surface(z-reach*t, b)
            lift = r*height*(.81 if belly else 1)
            sag = (26+43*rump)*t*t
            path.append((x+sin(b)*lift, y+cos(b)*lift-sag, d-rump*lift))
        tone = mottling(z-reach*.45, a+arc*.48, u(-.24,.24))
        if belly and abs(a) > 2.46 and z > -165:
            tone = self.rng.choice((FAWN, HONEY, CREAM, FAWN))
        name = 'Apron fringe' if belly else 'Saddle'
        self.lock(name, path, (sin(a), cos(a), -rump), u(30, 47), u(17, 26),
                  tone, hairs=40 if belly else 55, split=u(0,1)<.46, n=6 if belly else 7)

    def flanks(self):
        u = self.rng.uniform
        for side in (-1, 1):
            for j, z in enumerate((186, 119, 48, -24, -96, -161, -222, -275, -321)):
                for i in range(4):
                    a = 1.99 + .307*i + u(-.08,.08) + (j%2)*.082
                    self.sweep(side*a, z+u(-13, 13), True)

    def saddle(self):
        u = self.rng.uniform
        for j, z in enumerate((108, 42, -24, -91, -158, -218, -274, -322)):
            count = 16 if j < 6 else 14
            for i in range(count):
                a = (i+.37+(j%2)*.27+u(-.19,.19))/count*3.94-1.97
                self.sweep(a, z+u(-13, 13), False)


def build(g):
    coat = Coat(g)
    g.part('body')
    barrel(g)
    coat.flanks()
    coat.shoulders()
    coat.bib()
    coat.scapula()
    coat.breeches()
    coat.breast()
    g.part('pelt')
    coat.saddle()
