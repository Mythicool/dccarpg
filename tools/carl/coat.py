"""Campaign Carl's torso, in the actor's body-joint coordinates.

The reference sheet's neck chain and pleated mantle belong to the story
outfit too. The badge vest and satchel belong to the separate bonus outfit.
"""
from math import cos, exp, pi, sin, tau
from mathutils import Vector


def lerp(a, b, t):
    return a + (b - a) * t


def at(knots, y):
    """Sample the tailor's measurements along the height of the jacket."""
    for a, b in zip(knots, knots[1:]):
        if y <= b[0]:
            t = max(0, (y - a[0]) / (b[0] - a[0]))
            return tuple(lerp(x, z, t) for x, z in zip(a[1:], b[1:]))
    return knots[-1][1:]


def grid(g, name, rows, color, reverse=False, loop=False, metal=0):
    w = len(rows[0])
    faces = []
    for j in range(len(rows) - 1):
        for i in range(w if loop else w - 1):
            a, b = j*w + i, j*w + (i+1) % w
            q = (a, b, b+w, a+w)
            faces.append(q[::-1] if reverse else q)
    g.mesh(name, [p for row in rows for p in row], faces, color, metal)


def run(g, name, points, radius, color, n=5, metal=0):
    g.tube(name, points, radius, color, n, metal)


def stitch(g, path, count, color='b59069', radius=.00135, brass=False):
    """Raised, short thread segments, combined in one mesh per seam."""
    verts, faces = [], []
    for j in range(count):
        a, b = [Vector(path((j+u)/count)) for u in (.16, .80)]
        tangent = (b-a).normalized()
        up = tangent.cross(Vector((0, 0, 1))).normalized() * radius
        out = tangent.cross(up)
        i = len(verts)
        for p in (a, b):
            verts.extend(tuple(p+d) for d in [up, out, -up, -out])
        for k in range(4):
            v, w = i+k, i+(k+1)%4
            faces.append((v,w,w+4,v+4))
        faces.extend([(i+3,i+2,i+1,i),(i+4,i+5,i+6,i+7)])
    name = 'Zip | brass teeth' if brass else 'Saddle stitch | '+str(count)
    g.mesh(name, verts, faces, color, metal=.75 if brass else 0)


def henley(g):
    # Keep the tattoo tangent at .735, then curve the nape forward up into
    # the cranium. Its cap stays buried even with the head pitched forward.
    g.loft('Neck | throat', [
        (.414,.173,.159,.034),(.484,.20,.187,.043),(.535,.185,.181,.038),
        (.591,.155,.162,.029),(.627,.141,.146,.009),(.674,.117,.116,.001),
        (.716,.1085,.106,.002),(.746,.106,.103,.005),(.767,.102,.097,.011),
        (.789,.098,.089,.014),(.809,.093,.082,.018),(.835,.085,.077,.025),
        (.863,.073,.063,.037),(.886,.062,.048,.05)],
        'ce906a', 28)
    for s in (-1,1):
        run(g,'Neck | tendon',[(s*x,y,z) for x,y,z in [
            (.095,.707,.051),(.086,.668,.087),(.074,.64,.117),(.059,.609,.15),
            (.043,.578,.184),(.025,.557,.20)]],[.002,.007,.009,.009,.006,.001],'c88a67',7)
        run(g,'Neck | clavicle',[(s*x,y,z) for x,y,z in [
            (.007,.561,.205),(.032,.56,.206),(.066,.567,.188),(.103,.57,.154)]],
            [.001,.004,.003,.001],'ba8060',6)
    # The slightly crooked folds pool above the waistband. Continue the
    # neckline up under the collar rather than painting a V on the front.
    def tee(x, y):
        d, = at([(-.008,.203),(.04,.217),(.19,.213),(.32,.227),
                 (.443,.241),(.49,.235),(.546,.223),(.626,.16)],y)
        z = d - .54*x*x
        for h, skew, amt, width in [(.028,.15,.010,.013),(.069,-.20,.013,.014),
                (.112,.41,.009,.012),(.172,-.29,.006,.021),(.321,.28,.003,.017)]:
            z += amt * exp(-((y-h-x*skew)/width)**2)
        return x, y, z + .003*sin(x*31+y*9)
    def collar(x):
        return .488+.126*(abs(x)/.136)**1.14
    xs = [.017*j for j in range(-8,9)]
    rows = [[tee(x,lerp(.002,collar(x),j/49)) for x in xs] for j in range(50)]
    grid(g,'Trollskin shirt | ruched jersey',rows,'e8d5ae')
    for s in (-1,1):
        neckline = [tee(s*.0085*j,collar(.0085*j)) for j in range(17)]
        run(g,'Henley shirt | neck rib',neckline,.009,'c5a87e',8)
        run(g,'Henley shirt | bound edge',[(x,y-.002,z+.008) for x,y,z in neckline],.0025,'f2dfb8')
    def button_band(x,y,h):
        return x, y, tee(x,y)[2]+h
    grid(g,'Henley shirt | button placket',[[button_band(x,y,.004) for x in (-.016,.017)]
            for y in (.380,.432,.482,.492)],'d1ba90')
    for x in (-.016,.017):
        run(g,'Henley shirt | placket seam',[button_band(x,y,.004) for y in (.38,.433,.473,.489)],.002,'b39872')
    for y in (.408,.454):
        g.orb('Henley | horn button',button_band(0,y,.008),(.009,.009,.004),'9d7951',8)
        for x in (-.0025,.0025):
            g.orb('Button | eye',button_band(x,y,.012),(.00125,.0018,.001),'604937',6)


# Height, half-width, front depth, front opening half-width.
MEASURES = [
    (.004,.289,.235,.089),(.058,.291,.237,.086),(.078,.288,.237,.084),
    (.113,.285,.239,.083),(.196,.282,.239,.079),(.262,.291,.244,.078),
    (.326,.309,.253,.078),(.402,.33,.265,.082),(.476,.349,.265,.091),
    (.533,.352,.251,.106),(.566,.335,.229,.115),(.61,.295,.175,.124),
    (.642,.231,.127,.132),(.65,.198,.110,.134)]


def panel(s, x, y, offset=0):
    """A rounded chest section with creases pulled towards the underarm."""
    w,d,gap = at(MEASURES,y)
    z = d * max(0,1-(x/w)**2.72)**.46
    fade = min(1,max(0,(x-gap)*10))
    t = (x-.16)*s
    # Folds are deliberately asymmetric, even at a distance.
    for h, skew, depth, width in [(.073,.124,.009,.017),(.11,-.155,.005,.017),
            (.247,-.41,.009,.015),(.279,-.17,.006,.018),(.505,.29,.006,.028)]:
        z += fade*depth * exp(-((y-h-(x-.155)*skew-.005*s)/width)**2)
    z += .003*fade*sin(36*x+8*y+t*6)
    return s*x, y, z + offset


def button(g,name,c,r,metal='ad8758'):
    x,y,z = c
    g.orb(name+' | seat', c, (r,r,.42*r), '362b26', 9)
    g.orb(name+' | cap', (x,y,z+.27*r), (.82*r,.82*r,.46*r), metal, 9, .78)


def jacket(g,s):
    ys = [.010,.025,.051,.063,.077,.088,.108,.126,.151,.184,.205,.224,.243,
          .258,.274,.287,.311,.351,.393,.426,.461,.49,.511,.533,.552,.566,.592,.61,.635,.65]
    rows = []
    for y in ys:
        w,d,gap = at(MEASURES,y)
        edge = w*.965
        row = [panel(s,lerp(gap,edge,j/14),y) for j in range(15)]
        row += [(s*w*.989,y,.175*d),(s*w,y,0)]
        for j in range(1,11):
            a = j*pi/20
            row.append((s*w*cos(a) if j<10 else 0,y,-.92*d*sin(a)))
        rows.append(row)
    grid(g,'Jacket | waxed hide',rows,'513832',reverse=s<0)
    # The turned-back facing also closes the open edge against the shirt.
    def tape(y,u):
        gap = at(MEASURES,y)[2]
        return panel(s,gap+u,y,.006)
    rows = []
    for y in ys:
        x,_,z = tape(y,0)
        rows.append([(x,y,z-.069),(x,y,z-.009),(x+s*.004,y,z),(x+s*.012,y,z+.002),
                     tape(y,.029),tape(y,.035)])
    grid(g,'Jacket | zipper tape',rows,'372626',reverse=s<0)
    run(g,'Jacket | leather binding',[tape(y,.032) for y in ys],.0036,'755341')
    run(g,'Jacket | brass track',[tape(y,.006) for y in ys],.003,'7b5938',6,.60)
    def facing(u):
        x,y,z = tape(lerp(.025,.489,u),.024)
        return x,y,z+.0017
    stitch(g,facing,36,'a27a54')
    def teeth(u):
        y = lerp(.016,.575,u)
        x,_,z = tape(y,.004)
        return x,y,z+.003
    stitch(g,teeth,44,'c49962',.00335,brass=True)
    if s>0:
        # Partly unzipped slider and swinging pull, clear of the waistband.
        x,y,z = tape(.04,.005)
        g.orb('Zip | slider',(x,y,z+.005),(.011,.017,.008),'97784c',10,.79)
        pull = [(x+dx,y+dy,z+dz) for dx,dy,dz in
                [(0,.002,.009),(-.009,-.012,.016),(-.007,-.047,.024),(.01,-.046,.024),
                 (.008,-.012,.016),(.001,.002,.009)]]
        run(g,'Zip | pull tab',pull,.0038,'be9662',6,.84)
    # Individual ribbed knit panels follow the waist, including the back.
    ribs = []
    for y,bulge in [(.002,-.004),(.01,.002),(.039,.004),(.05,.003),(.057,-.003)]:
        row = []
        for j in range(121):
            u = j/120
            x = lerp(.11,.285,u*2)
            if j<=60:
                p = panel(s,x,y,bulge+.002*cos(tau*j/3))
            else:
                a = (j-60)*1.78/60
                p = (s*(.291+bulge+.002*cos(tau*j/3))*cos(a-.209),y,
                     -(.221+bulge)*sin(a-.209))
            row.append(p)
        ribs.append(row)
    grid(g,'Jacket | ribbed waistband',ribs,'3c2926',reverse=s<0)
    for row in (ribs[1],ribs[-1]):
        run(g,'Jacket | waist welt',row[::3],.004,'744e3c')
    # Flapped chest pocket with box pleat, curved to the actual chest.
    def pocket(t,v,h):
        x = lerp(.134,.281,t)+.008*v
        y = lerp(.310+.013*abs(t-.46)*2,.467,v) - .008*t
        return panel(s,x,y,h)
    rows = [[pocket(t,v,h+(.008 if .39<t<.61 else 0)) for t in
             (0,.05,.25,.37,.43,.57,.63,.75,.95,1)] for v,h in
            [(0,.003),(.045,.011),(.23,.016),(.7,.013),(.96,.009),(1,.003)]]
    grid(g,'Pocket | box pleat',rows,'5b3f34',reverse=s<0)
    run(g,'Pocket | piping',[pocket(j/10,0,.005) for j in range(11)],.0035,'33221e')
    for t in (0,1):
        run(g,'Pocket | side',[pocket(t,j/6,.006) for j in range(7)],.003,'392521')
    def flap(t,v,h):
        x = lerp(.134,.291,t)
        y = lerp(.394+.029*abs(t-.5)*2,.474,v)-.009*t
        return panel(s,x,y,h)
    rows = [[flap(j/10,v,h) for j in range(11)] for v,h in
            [(0,.019),(.07,.027),(.19,.029),(.68,.023),(.94,.013),(1,.004)]]
    grid(g,'Pocket | pointed flap',rows,'704c39',reverse=s<0)
    run(g,'Pocket | flap lining',rows[0],.004,'30201e')
    run(g,'Pocket | rolled edge',rows[1],.003,'996f4c')
    stitch(g,lambda t:flap(t,.19,.030),13,'b18a63')
    button(g,'Pocket | press stud',flap(.5,.36,.027),.012)
    # Lower diagonal welt pocket. Raised lips cast a real shadow on the cut.
    def welt(t,h,rad):
        return panel(s,.123+.139*t,.112+.094*t+h,rad)
    for h,r,c in [(.002,.012,'291e1e'),(.013,.007,'684632'),(-.012,.007,'825943')]:
        run(g,'Pocket | slash welt',[welt(j/10,h,.006) for j in range(11)],
            [r*.48]+[r]*9+[r*.48],c,7)
    for t in (.045,.96):
        button(g,'Pocket | rivet',welt(t,.0,.014),.007,'b88b5c')
    # Rolled lapel crosses the top of the zip, with a separate cut edge.
    fold = [[(s*x,y,z) for x,y,z in trio] for trio in [
        [(.083,.348,.257),(.091,.349,.26),(.096,.35,.254)],
        [(.085,.412,.268),(.108,.425,.279),(.133,.433,.268)],
        [(.099,.505,.262),(.136,.508,.275),(.175,.517,.249)],
        [(.102,.557,.235),(.148,.566,.24),(.21,.573,.198)],
        [(.106,.613,.17),(.141,.622,.184),(.202,.627,.146)],
        [(.108,.652,.11),(.136,.665,.128),(.17,.669,.077)],
        [(.109,.68,.009),(.126,.691,.012),(.151,.69,.004)],
        [(.104,.683,-.079),(.117,.698,-.08),(.143,.691,-.098)]]]
    grid(g,'Jacket | turned collar',fold,'714c39',reverse=s<0)
    run(g,'Lapel | burnished edge',[r[-1] for r in fold],.005,'a07454',7)
    run(g,'Lapel | lining',[r[0] for r in fold],.005,'362523',6)
    button(g,'Lapel | snap',(s*.132,.483,.279),.009,'a67d51')


def mantle(g,s):
    # Each pair runs from the inside to the outside of the shoulder.
    # The closer quarters at the clasp pinch the cloth into a tight fan.
    knots = [
        ((.165,.573,.193),(.209,.535,.206)),
        ((.154,.611,.17),(.277,.509,.193)),
        ((.147,.651,.128),(.364,.491,.163)),
        ((.145,.678,.065),(.438,.464,.133)),
        ((.146,.689,.0),(.485,.435,.064)),
        ((.149,.702,-.07),(.484,.424,-.063)),
        ((.178,.684,-.137),(.469,.449,-.131)),
        ((.169,.65,-.211),(.436,.469,-.197)),
        ((.093,.614,-.243),(.391,.45,-.254))]
    def crease(j,v):
        # Steep valleys, broad rounded ridges, and an asymmetric pull from
        # the fastener. Carry a little occlusion into the in-game pigment.
        phase = (v*3.16+.052*sin(j*.83+s)+.025*j)*tau
        return (.5-.5*cos(phase))**.51
    def point(j, v):
        (x0,y0,z0),(x1,y1,z1) = knots[j]
        # Drape above the arm cap and taper towards the outer tips.
        hump = sin(pi*v)
        cross = sin(pi*j/8)
        pleat = crease(j,v)
        heft = (.023+.088*cross)*hump
        rise = (.004+.031*cross)*pleat
        # Wrap the sleeve on the outside of the deltoid. Leave clearance
        # behind the brooch and over the torn shirt on both edges.
        wrap = .043*cross*v*v*min(1,j/3)
        x = lerp(x0,x1,v)+(.026*cross + .026)*hump + rise*.35+wrap
        y = lerp(y0,y1,v)+heft+rise+.016*cross*v*v
        # The first pleat is compressed flat behind each steel anchor.
        fullness = min(1,j*.5)
        z = lerp(z0,z1,v)+(.042*hump+rise+wrap)*cos(pi*j/8)*fullness
        return x*s,y,z
    rows = [[point(j,k/32) for j in range(len(knots))] for k in range(33)]
    color = [tuple((channel+20*crease(j,k/32))/255 for channel in (28,26,36))
             for k in range(33) for j in range(len(knots))]
    grid(g,'Nightgaunt | gathered mantle',rows,color,reverse=s>0)
    run(g,'Mantle | collar roll',rows[0],.013,'45404b',8)
    run(g,'Mantle | outer facing',rows[-1],[.006,.008,.01,.012,.014,.014,.012,.012,.01],
        '191820',8)
    run(g,'Mantle | folded hem',rows[-2],.005,'514751',6)
    # A shadowed lining is visible beneath the shoulder when the arm raises.
    lining = [[(x*.992,y-.012,z*.97) for x,y,z in row] for row in rows]
    grid(g,'Mantle | hide lining',lining,'1f1c26',reverse=s<0)
    grid(g,'Mantle | selvage',[rows[-1],lining[-1]],'24222b',reverse=s>0)
    grid(g,'Mantle | collar edge',[lining[0],rows[0]],'292631',reverse=s>0)
    for j in (0,-1):
        grid(g,'Mantle | turned edge',[[row[j] for row in rows],[row[j] for row in lining]],
             '24222b',reverse=(s>0)==(j==0))


def hood(g):
    # Cross sections roll over the opening and back down into the hood.
    # A hanging point in the center rear keeps the shape soft and triangular.
    def ring(y,w,d,z,drop,wave):
        row = []
        for j in range(40):
            a = tau*j/40
            back = max(0,-cos(a))
            pleat = wave * sin(5*a+13*y)
            row.append((w*sin(a)+.003*sin(3*a),y+pleat-.84*drop*back**4,
                        z+d*cos(a)+.8*pleat))
        return row
    rows = [ring(*row) for row in [
        (.365,.012,.02,-.305,.022,.001),(.40,.105,.067,-.283,.043,.003),
        (.461,.174,.096,-.265,.071,.007),(.521,.219,.119,-.246,.078,.011),
        (.542,.225,.136,-.241,.084,.012),(.565,.219,.133,-.235,.081,.012),
        (.602,.237,.155,-.232,.075,.015),(.633,.246,.158,-.223,.071,.016),
        (.653,.235,.154,-.22,.066,.015),(.664,.23,.15,-.21,.068,.015),
        (.692,.223,.16,-.20,.065,.012),(.710,.217,.153,-.195,.063,.009),
        (.721,.205,.142,-.191,.06,.007),(.719,.195,.136,-.19,.057,.007),
        (.708,.192,.132,-.189,.054,.009),(.686,.184,.124,-.19,.04,.009),
        (.657,.167,.118,-.187,.042,.007),(.608,.131,.091,-.191,.034,.005),
        (.548,.082,.057,-.202,.0,.0),(.54,.005,.005,-.2,.0,.0)]]
    grid(g,'Nightgaunt | fallen hood',rows[:13],'302b37',loop=True)
    grid(g,'Hood | worn lip',rows[12:15],'50444a',loop=True)
    grid(g,'Hood | suede lining',rows[14:],'211d26',loop=True)
    for r in [7,12]:
        g.tube('Hood | piping',rows[r],.004,'514954' if r==12 else '393340',6,closed=True)
    for s in (-1,1):
        def rear(i):
            x,y,z = rows[i][20]
            return x+s*.009,y,z-.0015
        run(g,'Hood | flat fell seam',[rear(i) for i in range(1,13)],.0025,'211e28')


def chain(g):
    # Pendulum shape with short oval links alternating around the tangent.
    def sag(u):
        return Vector((.188*u,.508+.064*u*u,.294-.057*u**4))
    for i in range(-7,8):
        u = i/7.55
        center = sag(u)
        tangent = (sag(u+.01)-sag(u-.01)).normalized()
        lateral = tangent.cross(Vector((0,0,1))).normalized()
        axis = lateral*cos(.39+i*pi*.5) + tangent.cross(lateral)*sin(.39+i*pi*.5)
        loop = [tuple(center+tangent*(.0189*cos(tau*j/14))+axis*(.0105*sin(tau*j/14)))
                for j in range(14)]
        g.tube('Clasp | forged link',loop,.0042,'a8a8a3' if i%2 else 'c8c4b7',
               7,.91,closed=True)
    for s in (-1,1):
        # A low, concentric rosette with a dark oxidized recess.
        c = Vector((s*.192,.572,.216))
        g.orb('Clasp | leather mounting',tuple(c),(.043,.042,.015),'362a29',12)
        g.orb('Clasp | steel boss',tuple(c+Vector((0,0,.011))),(.036,.036,.016),'686974',14,.8)
        def torus(r,d,thick,color):
            loop = [tuple(c+Vector((r*cos(tau*j/20),r*sin(tau*j/20),d))) for j in range(20)]
            g.tube('Clasp | rolled edge',loop,thick,color,7,.9,closed=True)
        torus(.032,.019,.004,'c0bcaf')
        torus(.018,.025,.003,'403d41')
        g.orb('Clasp | rounded stud',tuple(c+Vector((0,0,.027))),(.013,.013,.008),
              'cfb68e',10,.93)
        for j in (0,1,2,3):
            a = tau*j/4+.46
            pos = tuple(c+Vector((.024*cos(a),.024*sin(a),.023)))
            g.orb('Clasp | small rivet',pos,(.0032,.0032,.003),'d3c5a8',6,.89)
        run(g,'Clasp | hook',[(s*.181,.56,.234),(s*.181,.56,.25),
            (s*.188,.57,.263),(s*.193,.577,.25),(s*.193,.577,.24)],.0045,'928d86',7,.88)


def build(g):
    g.part('body')
    henley(g)
    for side in (-1,1):
        jacket(g,side)
        mantle(g,side)
    hood(g)
    chain(g)

