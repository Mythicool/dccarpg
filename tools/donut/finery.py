"""The campaign regalia, mounted on the existing cat pivots.

Small ornaments are drawn in millimetres on the curved surface of their
setting. Only the projections to joint space return coordinates in metres.
"""
from math import cos, sin, pi, tau
from geometry import rgb

GOLD = 'efb253'
HONEY = 'c27b32'
LIGHT = 'ffdc87'
PEARL = 'fff5df'
SILVER = 'dbe2fa'
STEEL = '8991b1'
OXIDE = '39314e'
PLUM = '663761'


def mix(a, b, f):
    a = rgb(a) if isinstance(a, str) else a
    b = rgb(b) if isinstance(b, str) else b
    return tuple(v+(w-v)*f for v,w in zip(a,b))


def smooth(a, b, x):
    v = min(1.,max(0.,(x-a)/(b-a)))
    return v*v*(3.-2.*v)


def curve(points, steps=6):
    """Sample a chain of cubic arcs with shared endpoints."""
    pts = [points[0]]
    for i in range(0,len(points)-1,3):
        for k in range(1,steps+1):
            u = k/steps
            t = 1.-u
            pts.append(tuple(a*t**3+3*b*t*t*u+3*c*t*u*u+d*u**3
                             for a,b,c,d in zip(*points[i:i+4])))
    return pts


def band(g, name, project, stations, profile, metal, glow=0., loop=False):
    """Sweep a closed section, tracing the visible face bottom to top."""
    verts, faces, colors = [], [], []
    n = len(profile)
    for k,x in enumerate(stations):
        for j,(y,z,c) in enumerate(profile):
            verts.append(project(x,y,z))
            colors.append(rgb(c))
            if k or loop:
                a = ((k-1)%len(stations))*n
                b = k*n
                h = (j+1)%n
                faces.append((a+j,b+j,b+h,a+h))
    if not loop:
        faces.append(tuple(range(n)))
        faces.append(tuple(reversed(range(len(verts)-n,len(verts)))))
    g.mesh(name,verts,faces,colors,metal,glow)


def bead(g, name, p, size, color, n=7, metal=.48, glow=.19):
    g.orb(name,p,(size*.001,)*3,color,n,metal,glow)


# The shallow crown and brilliant-cut table are independently coloured.
# This preserves the alternating flashes in the vertex-coloured game mesh.
AMETHYST = ('260534','4f0a67','931cb0','e56aff','ffdcff','680590')
SMOKE = ('26172f','402647','78567b','c59ecb','eddaff','614161')
ROSE = ('41154e','781285','c53ebf','ff96fa','ffddff','99189f')
DIAMOND = ('443f61','7976aa','c2ceff','f1faff','ffffff','e8ebff')
TOPAZ = ('79512d','aa5e23','eab340','ffec9e','fffde9','ffda6d')


def jewel(g, name, proj, w, h, depth, palette, marquise=False):
    ring = ([(0,-1),(.54,-.65),(.88,-.36),(1,0),(.88,.36),(.54,.65),
             (0,1),(-.54,.65),(-.88,.36),(-1,0),(-.88,-.36),(-.54,-.65)]
            if marquise else [(cos(i*pi/4),sin(i*pi/4)) for i in range(8)])
    outer = [proj(w*x,h*y,0) for x,y in ring]
    table = [proj(.31*w*(x+ring[i-1][0]),.31*h*(y+ring[i-1][1]),depth*.8)
             for i,(x,y) in enumerate(ring)]
    verts, faces, colors = [], [], []

    def facet(a,b,c,paint):
        j = len(verts)
        verts.extend((a,b,c))
        faces.append((j,j+1,j+2))
        colors.extend(rgb(palette[q]) for q in paint)

    for i,p in enumerate(outer):
        a,b = outer[i-1],table[i]
        sheen = (2,3,4,1,2,1,3,2,4,3,2,1)[i]
        facet(a,p,b,(1,sheen,0 if i%2 else 2))
        facet(a,b,table[i-1],(2,3 if i%3 else 1,sheen))
        facet(table[i-1],b,proj(0,0,depth),(2 if i%2 else 5,5,1 if i%3 else 2))
        facet(p,a,proj(0,0,-depth*.74),(0,1,2))
    g.mesh(name,verts,faces,colors,.46,.19 if palette==AMETHYST else .2,False)
    return outer


def diadem(g,royal):
    g.part('head')

    def circlet(x,h,z):
        a = x/175
        # Tuck the open tips into the mane behind each ear.
        inset = smooth(237,384,abs(x))
        r = z+h*.13-23*inset
        return ((.176+r*.001)*sin(a),
                .211-.014*sin(a)**2+h*.001-.009*inset,
                (.166+r*.001)*cos(a)-.008)

    # Open at the nape. A darker recess between the two rolled rails
    # separates the pearl strand from pale hairs crossing the bottom edge.
    band(g,'Tiara · open circlet',circlet,range(-420,421,14),
         [(-14,-6,'683122'),(-14,6,HONEY),(-11,10,LIGHT),
          (-8,8,'a56028'),(7,8,'965127'),(10,11,LIGHT),(13,6,GOLD),
          (13,-5,HONEY)],.8,.13)
    for i in range(-12,13):
        bead(g,'Tiara · pearl strand',circlet(i*18.6,0,10),
             8.4-.12*abs(i),PEARL,n=9)
        if i<12:
            bead(g,'Tiara · granulation',circlet((i+.5)*18.6,0,11),
                 2.84,LIGHT,n=5,metal=.78)

    for sign in (-1,1):
        def wire(path,r1,r2,color=GOLD,z=4,steps=7):
            xy = curve(path,steps)
            g.tube('Tiara · chased scrolls',
                   [circlet(sign*x,y,z) for x,y in xy],
                   [.001*(r1+(r2-r1)*i/(len(xy)-1)) for i in range(len(xy))],
                   color,7,.79,.18)

        # Each half of the central heart ends in a free inward curl.
        wire([(2,8),(26,29),(65,82),(37,111),
              (17,133),(-8,106),(10,94),(20,87),(25,100),(15,101)],5.7,3.4)
        if sign>0:
            wire([(0,104),(0,119),(0,131),(0,135)],5,3,HONEY,2,4)
        wire([(0,122),(18,135),(24,123),(16,118)],3.4,2.4,LIGHT,5,6)
        # Lancets either side of the heart, raked toward the ears.
        wire([(37,69),(86,122),(123,102),(117,65),
              (113,42),(94,29),(58,10)],5,4.2)
        wire([(37,12),(72,33),(94,63),(103,83),
              (107,93),(96,91),(95,84)],3.3,2.4,LIGHT,1)
        wire([(109,45),(150,100),(203,78),(189,41),
              (185,22),(170,11),(151,9)],4.3,3.7)
        wire([(119,10),(145,31),(166,64),(175,64),
              (183,63),(181,55),(176,55)],3.2,2.2,LIGHT,1)
        wire([(11,10),(22,40),(57,52),(64,29),
              (69,12),(42,11),(45,24),(47,29),(52,29),(53,25)],4.4,2.7,LIGHT,9,5)
        wire([(80,10),(97,35),(132,42),(133,21),
              (134,12),(119,12),(121,20)],3.9,2.9,GOLD,8,6)
        wire([(183,12),(199,55),(235,30),(212,11)],4,3.4,HONEY)
        for x,y,r in [(0,122,5.6),(104,104,10.7),(178,76,8.7)]:
            if not x and sign<0:
                continue
            bead(g,'Tiara · pearl cup',circlet(x*sign,y-6,5),r*.88,HONEY,8,.8)
            bead(g,'Tiara · finial pearls',circlet(x*sign,y,6),r,SILVER,10)

    def setting(x,y,w,h,theta,palette):
        def local(u,v,d):
            return circlet(x+cos(theta)*u+sin(theta)*v,
                           y+cos(theta)*v-sin(theta)*u,d+10)
        ring = jewel(g,'Tiara · marquise',local,w,h,w*.65,palette,True)
        g.tube('Tiara · closed bezels',ring,.0043 if x else .005,
               GOLD,7,.83,.16,closed=True)
        for s in (-1,1):
            p = local(0,h*s,0)
            bead(g,'Tiara · prongs',p,4.5,LIGHT,6,.84)
        if not x:
            for side in (-1,1):
                pts = curve([(0,-42),(40,-8),(40,12),(0,42)],11)
                for u,v in pts[1:-1]:
                    bead(g,'Tiara · pavé halo',local(u*side,v,-1),4,PEARL,6)
                g.tube('Tiara · halo mount',[local(u*side,v,-4) for u,v in pts],
                       .0036,HONEY,5,.77,.11)
            bead(g,'Tiara · table flash',local(-7,10,12.2),2.8,'fff1ff',7,.42,.72)

    setting(0,54,19.4,34.7,0,AMETHYST)
    for s in (-1,1):
        setting(s*83,55,12.4,23,.50*s,ROSE if royal else SMOKE)
        setting(s*156,39,10.1,18,.54*s,ROSE if royal else SMOKE)
    jewel(g,'Tiara · briolette',lambda x,y,z:circlet(x,143+y,5+z),
          12.6,20,9.2,DIAMOND,True)
    jewel(g,'Tiara · amethyst clasp',lambda x,y,z:circlet(x,5+y,16+z),
          10.3,10.9,6.7,AMETHYST)


def collar(g,royal):
    g.part('body')

    def neck(a,y,z):
        # Slight dip at the front where the pendant weights the chain.
        height = .039+.019*(1.-cos(a))+.024*sin(a)**2
        return ((.212+.001*z)*sin(a),height+y*.001,
                .215+(.225+.001*z)*cos(a))

    field = GOLD if royal else '753557'
    well = HONEY if royal else '925977'
    band(g,'Collar · mulberry velvet',neck,[i*tau/48 for i in range(48)],
         [(-22,-12,'36202c'),(-22,4,'392034'),(-18,9,well),(0,10,field),
          (18,9,well),(22,4,'392034'),(22,-12,'3f243b')],.61 if royal else .22,loop=True)
    for s in (-1,1):
        g.tube('Collar · gilt piping',[neck(i*tau/40,18*s,9) for i in range(40)],
               .003,GOLD,6,.73,.13,closed=True)
        for i in range(10):
            a = (.104+.18*i)*s
            def mount(x,y,z):
                return neck(a+x/218,y,z+14)
            ring = jewel(g,'Collar · brilliant diamonds',mount,12.6,12.6,7,DIAMOND)
            g.tube('Collar · collets',ring,.0034,GOLD,5,.78,.18,closed=True)
            bead(g,'Collar · table flashes',mount(-3.6,4.6,6.1),1.94,'fff8fa',6,.38,.84)
            for side in (-1,1):
                bead(g,'Collar · gold beads',neck(a+.09*s,side*8.5,11),3.5,
                     LIGHT,5,.74,.17)


def butterfly(g,royal):
    g.part('charm')
    shine = 'ffd477' if royal else SILVER
    frame = HONEY if royal else STEEL
    edge = '864422' if royal else '616280'
    metal = (('5b321a','71351c','bc6828','edb257','bc6622') if royal else
             ('38314a','453953','8c97ba','c6daed','7a78ab'))
    # The bail slips over the real collar. The game swings the whole
    # ornament about this attachment as she runs.
    g.tube('Talisman · bail',[(0,.026*cos(a)-.008,.020*sin(a)-.015)
                             for a in (i*tau/16 for i in range(16))],
           .007,GOLD,8,.74,.18,closed=True)
    g.tube('Talisman · jump ring',[(.0105*cos(a),-.040+.013*sin(a),-.006)
                                  for a in (i*tau/14 for i in range(14))],
           .0038,shine,6,.74,.19,closed=True)
    bead(g,'Talisman · clasp',(0,-.053,-.002),5.8,shine,8,.72,.18)

    def wing(x,y,z=0):
        return (x*.001,(y-92)*.001,(z+.16*abs(x))*.001)

    for s in (-1,1):
        def line(path,r,c=shine,h=6,closed=False):
            g.tube('Butterfly · raised veins',[wing(x*s,y,h) for x,y in path],
                   r*.001,c,5,.68,.22,closed=closed)

        for outline,center in [
            ([(3,0),(22,-6),(35,-5),(48,-1),(54,5),(56,15),(65,33),
              (70,43),(68,49),(63,52),(52,51),(34,44),(24,37),(14,26),(6,12)],(34,20)),
            ([(4,0),(6,-16),(11,-30),(20,-41),(29,-43),(36,-48),
              (42,-42),(50,-27),(50,-18),(45,-10),(36,-6),(25,-4)],(25,-21))
        ]:
            # Recessed enamel under the raised cloisons.
            cx,cy = center
            vs,cs,fs = [],[],[]
            n = len(outline)
            for ring,(f,d) in enumerate(((1,-3),(1,2),(.86,4),(.57,4))):
                for i,(x,y) in enumerate(outline):
                    vs.append(wing((cx+(x-cx)*f)*s,cy+(y-cy)*f,d))
                    cs.append(rgb(metal[ring]))
                    if ring:
                        a = (ring-1)*n+i
                        b = (ring-1)*n+(i+1)%n
                        fs.append((a,b,b+n,a+n))
            fs.append(tuple(reversed(range(n))))
            vs.append(wing(cx*s,cy,5))
            cs.append(rgb(metal[4]))
            for i in range(n):
                fs.append((3*n+i,3*n+(i+1)%n,4*n))
            if s<0:
                fs = [tuple(reversed(f)) for f in fs]
            g.mesh('Butterfly · enamel',vs,fs,cs,.52,.14)
            line(outline,3.25,edge,1,True)
            line(outline,2.15,shine,4,True)

        line(curve([(4,2),(20,7),(33,32),(64,48)],8),2.25)
        line(curve([(12,6),(34,1),(52,5),(56,34)],6),1.8)
        line(curve([(23,16),(41,10),(51,18),(50,37)],6),1.6)
        line(curve([(5,-5),(14,-8),(29,-31),(38,-44)],7),2)
        line(curve([(13,-9),(35,-5),(44,-9),(45,-29)],6),1.75)
        line(curve([(38,-43),(44,-52),(43,-57),(48,-59)],5),3.2,frame,1)
        bead(g,'Butterfly · tail pearls',wing(48*s,-59,1),4.2,shine)
        line(curve([(3,20),(8,28),(16,31),(15,35)],5),1.6,frame,5)
        for x,y,r in [(15,35,3),(37,29,4.2),(33,-18,4)]:
            bead(g,'Butterfly · pinpoints',wing(x*s,y,6),r,PEARL,6)
    g.loft('Butterfly · chased body',[
        (-.127,.002,.003,.006),(-.117,.006,.006,.006),(-.091,.008,.009,.006),
        (-.081,.006,.006,.006),(-.074,.009,.008,.006),(-.063,.004,.004,.006),
        (-.050,.002,.003,.001)],shine,10,.74,.23)
    jewel(g,'Butterfly · heart gem',lambda x,y,z:wing(x,y+5,z+13),
          6.1,11,4.7,TOPAZ if royal else SMOKE,True)


def mark(g,royal):
    g.part('desperado')
    side = 1 if royal else -1
    # The shoulder plane is inclined and the blade rakes slightly forward.
    def p(x,y,z=0):
        if royal:
            x *= 1.19
            y *= 1.38
            z += 1.75
        h = (.258*x+.966*y)*.001
        return (side*(.208-.570*h+.000822*z),.148+.822*h+.00057*z,
                .100+.001*(.966*x-.258*y))
    def stroke(path,radii,c,depth=0):
        g.tube('Desperado · burnished mark',[p(x,y,depth) for x,y in path],
               [(.00122 if royal else .001)*r for r in radii],c,5,.36,.91)
    if royal:
        # The crescent, scrolling guard and curled blade on the turnaround.
        def curl(path,r,paint='ffd668'):
            points = curve(path)
            stroke(points,[.42+1.17*r*sin(pi*i/(len(points)-1))**.47
                           for i in range(len(points))],paint,1.5)
        curl([(-15,43),(-34,31),(-15,11),(-4,30),(-17,22),(-20,37),(-15,43)],1.8)
        curl([(-11,22),(-13,13),(5,21),(3,10)],1.2)
        curl([(-23,15),(-19,3),(-7,10),(5,12),(19,14),(26,4),(17,5)],1.9,'fff3a3')
        curl([(-19,19),(-14,17),(-9,4),(-13,3),(-16,2),(-18,7),(-15,8)],1.4)
        curl([(12,18),(10,12),(13,5),(16,3)],1.6)
        curl([(8,9),(-9,-24),(26,-17),(11,-44)],2.1,'fff6b0')
        curl([(-9,10),(-26,-19),(13,-14),(11,-44)],2.0)
        curl([(9,3),(14,-9),(32,-7),(17,-24)],1.6)
        curl([(-18,-10),(-4,-1),(5,-1),(1,-17)],1.2)
        for x,y,r in [(-1,12,3),(-8,2,1.8),(-12,-7,1.5),(20,14,1.7),(19,-11,1.8)]:
            bead(g,'Desperado · filigree',p(x,y,1),r,'fffbbd',6,.36,.96)
        return
    stroke([(0,8),(0,31),(0,36)],[4.4,3.2,4.6],'ffaf35')
    for s in (-1,1):
        line = curve([(0,10),(10*s,11),(21*s,4),(26*s,17)],7)
        stroke(line,[3.4-.32*i for i in range(8)],'ffcf57')
        stroke([(3*s,9),(11*s,6),(8*s,-5),(0,-27)],
               [2,2.4,1.8,.6],'ffac32')
        stroke([(0,37),(5*s,33),(0,30)],[1,1.5,1.1],'fffbb1',2)
    stroke([(0,9),(0,1),(0,-23)],[6.2,5,.5],'ffe786',1)
    stroke([(0,8),(0,4),(0,-21)],[1.7,2.3,.2],'fffee4',5)
    stroke([(0,-28),(0,-37),(0,-40)],[.4,3.8,.6],'ffac32')
    bead(g,'Desperado · guard',p(0,9,5),4.6,'fffcbe',7,.36,.91)


def skirt(a,v,z):
    """Hindquarter section. The raised middle clears all four tail poses."""
    side = smooth(1.05,1.9,abs(a))
    cut = 1.-smooth(.17,.92,abs(a))
    b = a*(.959+.039*v-.061*side*sin(pi*v))
    w = .253+.019*v+.014*sin(pi*v)-.054*smooth(.72,1.1,v)+.001*z
    h = .265-.029*v+.001*z
    drop = .028*v*v+side*(.022+.024*sin(pi*v))
    return w*sin(b),h*cos(b)-drop,.016-(.421-.164*cut)*v


def cutaway(v):
    return .88*smooth(.37,.86,v)


def saddle(u,v,z):
    # Over the hips the hem rises to expose the articulated second tier.
    x = 2*u-1
    a = x*(1.91-abs(x)**.55*cutaway(v))
    return skirt(a,v,z)


def scale_mail(g,proj,columns,rows,flap=0):
    """Staggered scales with a rolled edge over continuous plum leather.

    A scale stands higher towards its point, overlapping the flatter head of
    the scale behind it. Half-width tiles finish the ends of alternating rows.
    """
    reverse = flap<0
    verts,faces,colors = [],[],[]
    nx,ny = columns*2+1,rows*2+1
    n = nx*ny
    for h,tone in ((0,'352139'),(-7,'542742')):
        for j in range(ny):
            for i in range(nx):
                k = len(verts)
                verts.append(proj(i/(nx-1),j/(ny-1),h))
                colors.append(rgb(tone))
                if i and j:
                    f = (k-nx-1,k-nx,k,k-1)
                    faces.append(f if h==0 else f[::-1])
    rim = (list(range(nx-1))+list(range(nx-1,n-1,nx))
           +list(range(n-1,n-nx,-1))+list(range(n-nx,0,-nx)))
    for i,k in enumerate(rim):
        l = rim[i-1]
        faces.append((k,l,l+n,k+n))
    if reverse:
        faces = [f[::-1] for f in faces]
    g.mesh('Crupper · leather lining',verts,faces,colors,.21)

    verts,faces,colors = [],[],[]
    for row in range(rows):
        for column in range(columns+row%2):
            u0 = max(.006,(column-.5*(row%2))/columns)
            u1 = min(.994,(column+1-.5*(row%2))/columns)
            # An oxidised shoulder and bright, hammered lower lip.
            t = .034 if row==0 else -.25
            edge = [(-1,t),(1,t),(1,.66),(.9,.85),(.57,1.01),(0,1.18),
                    (-.57,1.01),(-.9,.85),(-1,.66)]
            n = len(edge)
            off = len(verts)
            middle = .5*(u0+u1)
            shade = (.52+.26*middle if flap else .68*abs(middle*2-1)**.85)
            shade = max(0.,shade+.065*sin(27*column+7*row)+.11*row/rows)
            face = mix('aeb3cf','6c4d82',shade)
            bright = mix('ebefff','bd9ad3',shade)
            top = mix(face,'503764',.53)

            def plate(x,y,z):
                u = middle+.5*(u1-u0)*x
                v = (row+y)/(rows+.19)
                return proj(u,v,z*(.84 if flap else 1.))

            for j,(f,h) in enumerate(((1,-2),(1,.9),(.924,2.1),(.84,3.9),(.74,5.1))):
                for i,(x,y) in enumerate(edge):
                    k = len(verts)
                    verts.append(plate(x*f,.47+(y-.47)*f,h+9*y))
                    steel = bright if y>.7 else mix(face,bright,.29)
                    colors.append((rgb('2e233c'),rgb('302444'),rgb('382949'),
                                   steel,face if y>.6 else top)[j])
                    if j:
                        q = off+j*n+(i+1)%n
                        faces.append((k-n,q-n,q,k))
            faces.append(tuple(reversed(range(off,off+n))))
            k = len(verts)
            verts.append(plate(0,.58,14.6))
            colors.append(mix(face,bright,.36))
            for i in range(n):
                faces.append((k-n+i,k-n+(i+1)%n,k))
    if reverse:
        faces = [f[::-1] for f in faces]
    g.mesh('Crupper · chased fae scales',verts,faces,colors,.66,.049)

    def trim(h,r,col,metal,glow):
        path = [proj(k/(nx-1),0,h) for k in range(nx-1)]
        path.extend(proj(1,k/(ny-1),h) for k in range(ny-1))
        path.extend(proj(1-k/(nx-1),1,h) for k in range(nx-1))
        path.extend(proj(0,1-k/(ny-1),h) for k in range(ny-1))
        g.tube('Crupper · bound edge',path,r*.001,col,7,metal,glow,closed=True)
    trim(5,12.6 if flap else 13.4,'3b2541',.41,.02)
    trim(10,10.2 if flap else 11.5,'824579' if flap else '663962',.34,.03)
    trim(19,2.6 if flap else 4.8,'daa9d5' if flap else 'c9cbe2',.82,.13)
    if flap:
        for i in range(1,9):
            bead(g,'Crupper · hem rivets',proj(1,i/9,21),4.8,SILVER,6,.79)
    else:
        for u in (.028,.972):
            for v in (.064,.32,.94):
                bead(g,'Crupper · studs',proj(u,v,14),11.5,'493349',8,.64,.05)
                bead(g,'Crupper · silver buttons',proj(u,v,20),7.8,SILVER,8,.75,.12)


def undercinch(g,strap):
    """Compress the belly curls into the underside of the harness.

    These short locks follow the fitted girth. Keep them on its pivot so
    the long, uncompressed coat replaces them when the armour comes off.
    """
    from body import mottling, FAWN
    for i in range(31):
        a = 1.69+(tau-3.38)*i/30
        angle = min(a,tau-a)
        drift = .021*sin(9*i+.5)
        path = [strap(a+drift*k,b,d) for k,b,d in [
            (-1.6,-85,-58),(-1,-49,-24),(-.5,-24,-19),
            (.3,24,-19),(1,51,-21),(1.8,94,-55)]]
        root,tip = mottling(-15,a if a<pi else a-tau)
        cream = .68*smooth(2.27,2.86,angle)
        tone = mix(root,FAWN[0],cream),mix(tip,FAWN[1],cream)
        g.lock('Waist · tucked curls',path,
               [.013,.020,.024,.024,.020,0],
               [.009,.018,.018,.018,.016,0],
               (sin(a),cos(a),0),tone,n=6,hairs=21)


def cinch(g):
    # Continuous strap from one shoulder of the skirt around the belly.
    # The strap length runs downwards on +X, so its cross-section starts
    # at the front (+Z) and runs toward the tail.
    def strap(a,y,z):
        return ((.241+.001*z)*sin(a),(.211+.001*z)*cos(a)-.015,
                -.019-.001*y-.018*cos(a))
    undercinch(g,strap)
    band(g,'Harness · grosgrain cinch',strap,
         [1.68+(tau-3.36)*i/36 for i in range(37)],
         [(-24,-6,'311c34'),(-24,3,'49253f'),(-21,6,'b7769e'),(-17,6,PLUM),
          (0,7,'884477'),(17,6,PLUM),(21,6,'b7769e'),(24,3,'49253f'),
          (24,-6,'311c34')],.24)
    for s in (-1,1):
        def buckle(x,y,z):
            return strap(s*(2.19-y*.00415),x,z)
        # Scalloped frame, two shoulders at the tongue and a row of holes.
        rim = [(-30,-22),(-29,-28),(-23,-32),(23,-32),(29,-28),(30,-22),
               (30,22),(29,28),(23,32),(-23,32),(-29,28),(-30,22)]
        for h,r,col in ((9,8,OXIDE),(13,6,SILVER)):
            g.tube('Harness · frame buckle',[buckle(x,y,h) for x,y in rim],
                   .001*r,col,7,.81,.12,closed=True)
        g.tube('Harness · hinged tongue',
               [buckle(0,y,z) for y,z in ((35,14),(30,20),(8,15),(-4,7))],
               [.005,.005,.004,.0025],SILVER,7,.8,.15)
        for x in (-29,29):
            bead(g,'Harness · pivot rivets',buckle(x,21,19),4.2,STEEL,7,.78,.12)
            bead(g,'Harness · pivot pins',buckle(x,21,22),2.1,SILVER,6,.78,.17)
        # Turned leather keeper beneath the hinged silver buckle.
        for y,r,h,c in ((-44,7.2,4,'3e2442'),(-44,5.8,7,'8d507d'),(-41,1.4,12,'d195c7')):
            path = [buckle(x,y,h+7*sin(i*pi/8)) for i,x in enumerate(range(-28,29,7))]
            g.tube('Harness · keeper',path,r*.001,c,6,.33,.04)
        for y in (61,-3,-56,-91,-126):
            bead(g,'Harness · punch marks',buckle(0,y,6),4.8,'301a32',6,.24,0)


def crupper(g):
    g.part('crupper')
    scale_mail(g,saddle,17,6)
    cinch(g)
    for s in (-1,1):
        g.part('flapL' if s<0 else 'flapR')
        def panel(u,v,z):
            a = .67+u*(1.29+.154*sin(v*pi))
            d = .31+.70*v+.22*u*u*(1.-v)+.065*u**3
            # The forward welt tucks under the saddle. Stand the skirt
            # away from her flank only after the edge clears the overhang.
            clearance = a-(1.91-cutaway(d))
            depth = z-38+37*smooth(-.055,.24,clearance)
            x,y,b = skirt(s*a,d,depth)
            return x-s*.236,y+.113,b+.255
        scale_mail(g,panel,6,5,s)


def build(g, royal=False):
    diadem(g,royal)
    collar(g,royal)
    butterfly(g,royal)
    mark(g,royal)
    crupper(g)
