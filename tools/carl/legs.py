"""Campaign lower body, in the live rig's local (X, up, forward) metres."""
from math import cos, sin, pi, tau, exp, floor
from mathutils import Vector
from geometry import rgb

SKIN = 'd29672'
LINEN = 'f9eddf'
THREAD = 'c9ab96'
OXBLOOD = '492e2a'
SADDLE = '714638'
GUNMETAL = '48505c'
STEEL = '7f8991'
SILVER = 'bfced0'
RUBBER = '272331'


def shell(g, name, rings, color, metal=0, smooth=True, cap=True):
    """Join circles wound counterclockwise as seen from the last station."""
    n = len(rings[0])
    vertices = [p for ring in rings for p in ring]
    faces = []
    for j in range(len(rings) - 1):
        for i in range(n):
            a = j*n + i
            b = j*n + (i+1) % n
            faces.append((a, b, b+n, a+n))
    if cap:
        # Independent cap normals leave the rolled edges crisp.
        for j, ring in enumerate((rings[0], rings[-1])):
            off = len(vertices)
            vertices.extend(ring)
            vertices.append(sum(map(Vector, ring), Vector()) / n)
            for i in range(n):
                tri = (off+n, off+i, off+(i+1) % n)
                faces.append(tri if j else tri[::-1])
    g.mesh(name, vertices, faces, color, metal=metal, smooth=smooth)


def ellipses(g, name, profile, color, n=20, metal=0, flat=False):
    shell(g, name, [[(rx*cos(i*tau/n), ry*sin(i*tau/n), z) for i in range(n)]
                    for z, rx, ry in profile], color, metal, not flat)


def ell(a, b, t):
    return tuple(x+(y-x)*t for x, y in zip(a, b))


def sample(profile, y):
    for a, b in zip(profile, profile[1:]):
        if y <= b[0]:
            return ell(a, b, max(0., (y-a[0])/(b[0]-a[0])))
    return profile[-1]


def ribbon(g, name, path, width, color, metal=0):
    """A tapered strip on a front-facing curved surface, e.g. a healed nick."""
    verts, faces = [], []
    for i, (p, w) in enumerate(zip(path, width)):
        d = Vector(path[min(i+1, len(path)-1)]) - Vector(path[max(i-1, 0)])
        v = Vector((-d.y, d.x, 0)).normalized() * w
        verts.extend((Vector(p)-v, Vector(p)+v))
        if i:
            k = i*2
            faces.append((k-2, k, k+1, k-1))
    g.mesh(name, verts, faces, color, metal=metal)


def hip(g):
    g.part('hip')
    g.loft('Boxers | seat', [
        (-.154,.080,.072), (-.127,.148,.122), (-.091,.232,.15),
        (-.057,.265,.166), (-.014,.268,.178), (.053,.264,.179)], LINEN, n=32)
    g.loft('Waist | elastic', [
        (-.025,.27,.188), (-.019,.273,.193), (.016,.274,.195),
        (.027,.258,.18), (.055,.222,.151)], 'e4d0bd', n=36)
    g.loft('Waist | binding', [
        (-.021,.273,.192), (-.017,.275,.194), (-.014,.274,.194)], THREAD, n=36)
    for i in range(-8, 9):
        a = i*.103
        g.tube('Waist | gathers',
               [(.274*sin(a+.008), -.013, .194*cos(a+.008)),
                (.274*sin(a), .003, .194*cos(a)),
                (.275*sin(a-.006), .019, .195*cos(a-.006))],
               [.0004, .0019, .0007], 'ceaf96', n=4)
    for s in (-1, 1):
        g.tube('Fly | placket',
               [(s*.023,-.023,.189), (s*.024,-.055,.168),
                (s*.021,-.097,.146), (s*.011,-.123,.126)],
               [.002,.0024,.002,.0005], 'b99880', n=5)
        g.orb('Waist | eyelet', (s*.025,-.005,.195), (.009,.009,.003),
              '937862', n=8, metal=.38)
        g.tube('Tie | knot', [(s*.025,-.005,.197), (s*.010,-.014,.204),
               (0,-.021,.204), (-s*.021,-.031,.201), (-s*.038,-.045,.197),
               (-s*.042,-.051,.195), (-s*.031,-.052,.194),
               (-s*.011,-.037,.201), (0,-.022,.208)], .0035, 'f3dfbb', n=6)
        end = (s*.024,-.094+s*.01,.174)
        g.tube('Tie | cord', [(0,-.021,.207), (s*.012,-.046,.197),
               (s*.014,-.071,.184), end], .0031, 'e4c798', n=6)
        g.tube('Tie | aglet', [end, (s*.027,end[1]-.013,.169)],
               .0038, '9b7046', n=6, metal=.68)


def boxers(g, s):
    # Pressed pleats relax towards the leg opening. The raised print follows
    # the exact triangulated cloth, including the slight wave of each hem.
    n = 48
    heights = [-.243, -.239, -.228, -.221, -.204, -.18, -.153, -.127,
               -.106, -.082, -.063, -.042, -.018, .003, .019, .031]

    def point(a, y):
        u = (.031-y)/.274
        fold = (.0043*sin(8*a+u*3.2+s) + .0024*cos(13*a-u*3.5)
                + .0017*sin(17*a+u*2))*((u-.53)**2*3+.24)
        fold -= .007*exp(-((u-.56+.12*s*sin(a))/.05)**2) * max(0,cos(a))
        fold += .004*exp(-((u-.62+.12*s*sin(a))/.047)**2) * max(0,cos(a))
        hem = (.004*sin(a*4+s) - .009*s*sin(a))*u*u
        dx = (.139+.015*u+fold)*sin(a)
        dz = (.17+.011*sin(u*pi)+fold)*cos(a)
        # Turn the fabric back underneath the jacket as it approaches the
        # hip pivot, so raised thighs tuck into the fixed waistband.
        tuck = max(0., (y+.048)/.079)
        return (dx*(1-.30*tuck*tuck), y+hem-.021*tuck, dz*(1-.36*tuck*tuck))

    cloth = [[point(i*tau/n,y) for i in range(n)] for y in heights]
    # Split all quads on a known diagonal so decal vertices can be placed by
    # barycentric interpolation even on the steepest folds.
    faces = []
    for j in range(len(cloth)-1):
        for i in range(n):
            a, b = j*n+i, j*n+(i+1)%n
            faces.extend(((a,b,b+n), (a,b+n,a+n)))
    # Dust accumulated against the turned hem, cooler in the fold valleys.
    # Vertex pigment lets this survive the same bake as the jacket and skin.
    pigments = []
    for y in heights:
        for i in range(n):
            a = i*tau/n
            u = (.031-y)/.274
            pleat = exp(-((u-.56+.12*s*sin(a))/.056)**2) * max(0,cos(a))
            dust = u**4*(.24+.10*sin(a*7+s)+.12*sin(a*11-u*8))
            shade = min(.65,dust+.18*pleat+.13*exp(-((u-.15)/.13)**2))
            pigments.append(ell(rgb(LINEN),rgb('bda793'),shade))
    g.mesh('Boxers | folded cotton', [p for row in cloth for p in row], faces, pigments)

    def surf(angle, y, lift=.001):
        i = floor(angle*n/tau)
        t = angle*n/tau - i
        j = max(0,next((k-1 for k, v in enumerate(heights) if v>y),len(heights)-2))
        v = min(1., max(0., (y-heights[j])/(heights[j+1]-heights[j])))
        a,b = i%n,(i+1)%n
        if t>v:
            p = (Vector(cloth[j][a])*(1-t) + Vector(cloth[j][b])*(t-v)
                 + Vector(cloth[j+1][b])*v)
        else:
            p = (Vector(cloth[j][a])*(1-v) + Vector(cloth[j+1][a])*(v-t)
                 + Vector(cloth[j+1][b])*t)
        return p + Vector((sin(angle)*lift,0,cos(angle)*lift))

    ring = lambda y,lift: [surf(i*tau/n,y,lift) for i in range(n)]
    shell(g, 'Boxers | rolled edge', [
        ring(-.243,-.008), ring(-.243,.0005), ring(-.240,.0018),
        ring(-.228,.0021), ring(-.225,.001)], 'e9d6c2', cap=False)
    shell(g, 'Boxers | hemline', [ring(-.23,.0024), ring(-.228,.0026)],
          'b89981', cap=False)
    stitches, seams = [], []
    for i in range(n):
        a = i*tau/n
        k = len(stitches)
        stitches.extend([surf(a+d, y, .0027) for d,y in (
            (.021,-.238),(.106,-.238),(.106,-.2364),(.021,-.2364))])
        seams.append((k,k+1,k+2,k+3))
    g.mesh('Boxers | lockstitch', stitches, seams, 'be9d82')
    shell(g, 'Boxers | underside', [
        ring(-.242,-.023), ring(-.243,-.007)], 'b79780')
    shell(g, 'Boxers | yoke', [ring(.017,-.003),ring(.031,0)], 'e9d6c2')
    a = s*pi/2
    g.tube('Boxers | flat-fell seam', [surf(a,y,.0002) for y in heights],
           .0026, THREAD, n=6)
    g.tube('Boxers | outer seam', [surf(a+.035*s,y,.0006) for y in heights],
           .0016, 'eed8c0', n=5)

    verts, faces = [], []
    count = 28
    for row in range(2):
        for j in range(9):
            a = s*(j+.49*row-.10)*tau/9
            if sin(a)*s < -.79:
                continue
            center = -.181+.098*row+.004*sin(3*a)
            tilt = .13*sin(3.3*a+row)
            def ink(x, y):
                return surf(a+(x*cos(tilt)-y*sin(tilt))/.156,
                            center+x*sin(tilt)+y*cos(tilt), .0018)
            k = len(verts)
            verts.append(ink(0,.002))
            for r in (.55,1.):
                for m in range(count):
                    t = -m*tau/count
                    x = .035*r*sin(t)**3
                    y = .002 + r*.00225*(13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t)+1)
                    verts.append(ink(x,y))
            for m in range(count):
                i0, i1 = k+1+m, k+1+(m+1)%count
                faces.append((k,i0,i1))
                faces.append((i0,i0+count,i1+count,i1))
    g.mesh('BigBoi | heart print', verts, faces, 'ce2943')


def flesh(g, s, suffix):
    g.part('leg'+suffix)
    g.loft('Quadriceps', [
        (-.416,.068,.075,.021), (-.389,.087,.092,.022),
        (-.356,.096,.103,.02), (-.311,.105,.112,.019,-.003*s),
        (-.266,.118,.128,.015,-.003*s), (-.218,.127,.14,.009),
        (-.13,.132,.15,.004), (.011,.127,.145)], SKIN, n=24)
    boxers(g,s)
    g.part('shin'+suffix)
    profile = [
        (-.445,.047,.052,-.006,0.), (-.423,.058,.062,-.008,0.),
        (-.414,.058,.062,-.009,0.), (-.406,.057,.062,-.011,0.),
        (-.394,.055,.063,-.012,0.), (-.386,.054,.064,-.013,0.),
        (-.355,.053,.067,-.014,.001), (-.303,.061,.079,-.018,.004),
        (-.257,.073,.093,-.025,.006), (-.207,.087,.104,-.03,.008),
        (-.168,.094,.107,-.03,.009), (-.131,.095,.101,-.024,.007),
        (-.094,.091,.094,-.017,.004), (-.06,.084,.089,-.007,0.),
        (-.028,.085,.091,.003,0.), (.004,.092,.097,.005,0.),
        (.033,.089,.094,.004,0.), (.054,.07,.073,.003,0.)]

    def leg(a, y, lift=0.):
        _, rx, rz, z, x = sample(profile, y)
        w = .0048*exp(-((y+.234)/.103)**2)
        # Tibial crest flanked by the tibialis anterior and the gastrocnemius.
        b = max(cos(a+.12*s),0.)**36*w
        b += max(cos(a-.66*s),0.)**10*w
        b -= max(cos(a-.27*s),0.)**21*w
        b += .011*exp(-((y+.407)/.021)**2)*abs(sin(a))**16
        b += .008*exp(-((y+.008)/.045)**2)*max(0,cos(a))**8
        # Continue the shin over the extensor tendons onto the instep.
        b += .029*exp(-((y+.427)/.019)**2)*max(0,cos(a))**3
        return (x*s + sin(a)*(rx+b+lift),y,z + cos(a)*(rz+b+lift))

    shell(g,'Shin | calf and ankle', [[leg(i*tau/28,row[0]) for i in range(28)]
                                     for row in profile], SKIN)
    for a, y, width in ((.44,-.211,.0027),(.52,-.219,.0014),(.33,-.316,.0013)):
        if s<0:
            a, y = .91-a, y-.032
        path = [leg(s*(a+(i-2)*.062), y+(i-2)*.006, .0012) for i in range(5)]
        ribbon(g,'Shin | nick',path,[.0001,.53*width,width,.84*width,.0001], 'ad6e56')
    foot(g,s,suffix)


def foot(g,s,suffix):
    g.part('foot'+suffix)
    # Transverse sections (forward, width, sole, dorsum, lateral offset).
    # The inner arch lifts off the ground between heel and metatarsal pad.
    sections = [
        (-.074,.018,-.048,.008,0),(-.067,.041,-.058,.025,0),
        (-.052,.054,-.064,.044,0),(-.03,.062,-.068,.054,0),
        (-.004,.064,-.068,.054,0),(.027,.065,-.066,.043,.003),
        (.054,.067,-.063,.028,.004),(.08,.074,-.064,.012,.003),
        (.109,.086,-.068,.003,0),(.137,.093,-.068,-.004,-.001),
        (.155,.092,-.068,-.008,-.005),(.174,.081,-.065,-.013,-.011),
        (.19,.062,-.061,-.022,-.023),(.197,.036,-.055,-.031,-.039)]

    def section(z, r, lo, hi, x):
        line = []
        for i in range(20):
            a = i*tau/20
            arch = max(0.,-s*cos(a))**1.6 * .022*exp(-((z-.054)/.044)**2)
            t = sin(a)
            y = (lo+hi)/2+(hi-lo)/2*(t if t>0 else -((-t)**.54))
            line.append((s*x+r*cos(a),y+arch,z))
        return line
    shell(g,'Foot | instep', [section(*row) for row in sections],SKIN)
    for j in range(5):
        x = s*[-.065,-.020,.017,.051,.080][j]
        z = [.252,.242,.227,.207,.186][j]
        rx = [.025,.019,.017,.016,.014][j]
        ry = [.026,.022,.021,.019,.017][j]
        # The ring's raised setting must clear the support plane throughout
        # the roll and running stance. Lift the second toe inside the band.
        has_ring = j==1 and s<0
        cy = -.068 + ry + (.0045 if has_ring else 0.)
        toes = []
        for dz, w, h, rise in [(-.066,.83,.75,0),(-.045,1.,1.,.001),
                (-.032,.91,.91,0),(-.023,1.,1.,0),(-.012,.98,.91,.0007),
                (-.004,.73,.63,.0015),(0,.32,.31,.002)]:
            toes.append([(x + rx*w*cos(i*tau/12), cy+rise+ry*h*sin(i*tau/12),
                          z+dz*(1-.055*j)) for i in range(12)])
        shell(g,'Toe | phalanx', toes, SKIN)
        nail = []
        for dz, w, h in [(-.025,.48,1.),(-.022,.61,1.),(-.013,.63,.95),
                         (-.008,.53,.83),(-.007,.39,.8)]:
            nail.append([(x+rx*w*cos(i*tau/8),cy+ry*h-.0007+.0024*sin(i*tau/8),
                          z+dz*(1-.064*j)) for i in range(8)])
        shell(g,'Toe | nail', nail, 'e7b593')
        if has_ring:
            # A single silver band on his anatomical right second toe.
            def band(profile, color):
                shell(g,'Toe | silver band',
                      [[(x+r*cos(i*tau/16),cy+(r+.002)*sin(i*tau/16),z+dz)
                        for i in range(16)] for dz,r in profile],color,.94)
            band([(-.047,.021),(-.045,.023),(-.031,.023),(-.029,.021)],STEEL)
            for dz in (-.044,-.032):
                band([(dz-.0017,.0234),(dz,.0243),(dz+.0017,.0234)],SILVER)
            g.orb('Toe | bezel', (x,cy+.025,z-.038), (.006,.002,.005),
                  'e9dcc0', n=8,metal=.88)
    for j in (-1,0,1):
        g.tube('Foot | tendon', [(s*j*.013,.048,.016),
               (s*(j*.021+.003),.027-.001*abs(j),.054),
               (s*(j*.028+.003),.011-.002*abs(j),.08),
               (s*(j*.035+.001),.001-.002*abs(j),.11),
               (s*(j*.041-.001),-.006-.002*abs(j),.14)],
               [.0006,.003,.0035,.0024,.0006], 'd59774',n=6)


def strap(g, s, upper):
    # Each strap belongs to the limb it wraps. Binding both to the shin
    # detaches the upper strap during a crouch.
    y, z, rx, rz = ((.061,.018,.116,.125) if upper else (-.08,-.015,.1,.11))
    def belt(profile, color):
        rings = []
        for h, w in profile:
            ring = []
            for i in range(24):
                a = i*tau/24
                taper = h*(.083 if upper else -.089)
                ring.append(((rx+w+taper)*sin(a),
                             y+h+.004*s*sin(a)+.002*cos(a),
                             z+(rz+w+taper)*cos(a)))
            rings.append(ring)
        shell(g,'Pad | hide strap',rings,color)
    belt([(-.03,-.006),(-.027,.001),(.026,.002),(.029,-.004)],OXBLOOD)
    belt([(-.018,.001),(-.016,.003),(.015,.004),(.017,.001)],SADDLE)
    for h in (-.021,.021):
        belt([(h-.001,.002),(h+.001,.0025)],'a67955')
    # Low brass buckle with a recessed keeper and central tongue.
    def pos(dy,dz,dr=.006):
        return (s*(rx+dr),y+.004+dy,z+dz)
    loop = [pos(-.026,-.021),pos(-.026,.021),pos(-.02,.027),pos(.02,.027),
            pos(.026,.021),pos(.026,-.021),pos(.02,-.027),pos(-.02,-.027)]
    g.tube('Pad | buckle frame',loop,.005,'ac8458',n=7,metal=.8,closed=True)
    g.tube('Pad | tongue',[pos(0,-.027,.008),pos(.002,0,.011),pos(0,.013,.007)],
           .0034,'c4975e',n=6,metal=.78)
    for dz in (-.063, -.046):
        g.orb('Pad | punched hole',pos(0,dz,.005-dz*dz/(2*rz)),(.002,.005,.005),
              RUBBER,n=6)


def armor(g,s,suffix):
    g.part('strap'+suffix)
    strap(g,s,True)
    g.part('pad'+suffix)
    strap(g,s,False)
    # Slightly squared flanges, relieved around the back of the knee.
    def cup(name, profile, color, metal=0):
        rings = []
        for z,w,h,p in profile:
            ring = []
            for i in range(28):
                a = i*tau/28
                vx = cos(a)*(1+.081*sin(2*a)**2)
                vy = sin(a)*(1+.081*sin(2*a)**2)
                ring.append((w*vx*(1+.057*vy),h*vy,z-p*vx*vx))
            rings.append(ring)
        shell(g,'Riot | '+name,rings,color,metal)
    cup('rolled liner',[(.069,.107,.114,.039),(.079,.120,.136,.044),
                       (.093,.123,.139,.046),(.126,.122,.138,.036),
                       (.135,.113,.134,.032)],RUBBER)
    cup('leather welt',[(.102,.124,.14,.042),(.106,.126,.142,.042),
                         (.117,.126,.141,.04),(.122,.123,.138,.039)],'594039')
    cup('tempered flange',[(.118,.12,.138,.037),(.129,.123,.14,.037),
                           (.144,.12,.137,.032),(.151,.112,.128,.029)],
        GUNMETAL,.84)
    cup('edge bevel',[(.137,.123,.141,.036),(.142,.123,.14,.034),
                      (.148,.117,.134,.03)],STEEL,.92)
    cup('recess',[(.145,.113,.13,.03),(.152,.11,.127,.027),
                  (.154,.102,.12,.025)],'2c3139',.76)
    cup('knee bowl',[(.149,.108,.124,.03),(.158,.103,.117,.024),
                     (.17,.090,.102,.018),(.179,.061,.075,.009),
                     (.184,.039,.048,.004),(.186,.013,.018,0)],'606a77',.83)
    for j in range(5):
        a = j*tau/5
        x,y = sin(a),cos(a)
        p = Vector((x*.066,y*.076,.177-.009*x*x))
        u = Vector((x*.39,y*.34,1)).normalized()
        v = Vector((1,0,-.39*x)).normalized()
        w = u.cross(v)
        def rivet(name, profile, color, n, smooth):
            shell(g,'Riot | '+name,
                  [[p+u*h+r*(v*cos(i*tau/n)+w*sin(i*tau/n)) for i in range(n)]
                   for h,r in profile],color,.91,smooth)
        rivet('seat',[(-.013,.034),(.003,.033),(.007,.031)],'262935',12,True)
        rivet('socket',[(.004,.029),(.009,.029),(.013,.026)],'9d805c',10,False)
        rivet('spike',[(.009,.025),(.017,.024),(.024,.021),(.081,.001)],
              SILVER,8,False)
        b = a+pi/5
        sx, sy = .104*sin(b), .12*cos(b)
        g.orb('Riot | edge stud',(sx,sy,.156-.028*sin(b)**2),
              (.009,.009,.009),'be9b72',n=8,metal=.78)
    ellipses(g,'Riot | center washer',[(.182,.024,.024),(.189,.022,.022)],
             '353946',n=12,metal=.85)
    ellipses(g,'Riot | hex bolt',[(.188,.015,.015),(.196,.015,.015),
             (.199,.011,.011)],STEEL,n=6,metal=.9,flat=True)
    ribbon(g,'Riot | gouge',[(.02*s,-.052,.182),(.037*s,-.03,.182),
           (.051*s,-.017,.177)], [.0002,.002,.0003],'383744',.77)
    ribbon(g,'Riot | scratch',[(.024*s,-.05,.182),(.04*s,-.03,.182),
           (.054*s,-.017,.177)], [.0002,.0011,.0001],'a9afac',.92)


def build(g):
    hip(g)
    for s, suffix in ((-1,'L'),(1,'R')):
        flesh(g,s,suffix)
        armor(g,s,suffix)
