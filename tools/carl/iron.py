"""Grull's bracer and the separately deployed right fist."""
from math import sin, cos, tau, pi
from mathutils import Vector
from legs import shell

IRON = '313745'
COLD = '505966'
EDGE = '89939b'
BRASS = 'bb8956'
LINER = '211d24'
GROOVE = '171924'


def pin(g, center, radius=.006):
    g.orb('Grull | brass pin',center,(radius,)*3,BRASS,n=8,metal=.83)


def bracer(g):
    g.part('bracer')
    g.loft('Grull | harness',[(-.311,.079,.084),(-.297,.084,.09),
           (-.255,.085,.09),(-.172,.106,.11),(-.133,.113,.116),
           (-.122,.104,.108)],'3b2725',n=20)
    g.loft('Grull | oil-black lining',[(-.29,.085,.092),(-.257,.088,.092),
           (-.173,.109,.114),(-.14,.115,.119)],GROOVE,n=24,metal=.52)
    # Eight individually bevelled staves. The shallow central arris catches
    # light even when the wrist is turned sideways for a sling draw.
    def polar(a,y,b):
        r = .089+.238*(y+.257)+b
        return (sin(a)*r,y,cos(a)*(r+.005))
    for i in range(8):
        a = tau*i/8
        panels, faces = [], []
        for y, depth in ((-.282,-.002),(-.27,.003),(-.225,.004),
                         (-.18,.004),(-.152,-.001)):
            for d,b in ((-.38,-.006),(-.367,.000),(-.326,.002),
                        (-.056,.003),(0,.005),(.056,.003),
                        (.326,.002),(.367,.000),(.38,-.006)):
                panels.append(polar(a+d,y,b+depth))
        for j in range(4):
            for k in range(8):
                off=j*9+k
                faces.append((off,off+1,off+10,off+9))
        g.mesh('Grull | fluted steel',panels,faces,IRON if i%2 else '414958',
               metal=.89,smooth=False)
        if i in (0,5,6,7):
            for j in range(2):
                y = -.216+j*.018-.01*(i%3)
                g.tube('Grull | tool mark',
                       [polar(a+d,y+dy,.0067) for d,dy in ((.25,-.011),(.16,0),(.08,.007))],
                       [.0002,.0012,.0002],EDGE,n=4,metal=.86)
    for y,r in ((-.288,.093),(-.15,.121)):
        def ring(label, profile, color, metal):
            g.loft('Grull | '+label,[(y+h,r+w,r+w+.005) for h,w in profile],
                   color,n=24,metal=metal)
        ring('cuff',[(-.021,-.006),(-.018,.001),(-.013,.003),
             (.014,.003),(.018,0),(.021,-.006)],COLD,.84)
        for h in (-.015,.014):
            ring('polished lip',[(h-.003,.002),(h,.004),(h+.002,.003)],EDGE,.95)
        ring('cuff recess',[(-.009,.003),(-.006,.004),(.006,.004),(.009,.003)],
             IRON,.84)
        for j in range(8):
            a = tau*j/8
            pin(g,((r+.004)*sin(a),y,(r+.009)*cos(a)),.0065)


def fist(g):
    g.part('gauntlet')
    g.loft('Grull | glove liner',[(-.442,.067,.09),(-.423,.085,.11),
           (-.391,.098,.118),(-.342,.093,.113),(-.277,.08,.084)],LINER,n=16)
    for i in range(3):
        y = -.384+.051*i
        r = .114-i*.006
        # Overlapping cupped plates arch towards the knuckles on the
        # dorsal (-X) side. The palm side is shorter for a folded fist.
        def band(label,rows,color,metal):
            rings = []
            for h,dr in rows:
                ring=[]
                for k in range(20):
                    a = tau*k/20
                    ridge = max(0,-sin(a))**6
                    ring.append(((.917*r+dr+.008*ridge)*sin(a),
                                 y+h-.011*ridge, (r+.009+dr)*cos(a)))
                rings.append(ring)
            shell(g,'Grull | '+label,rings,color,metal)
        band('metacarpal plate',[(-.03,-.008),(-.023,.002),(-.017,.003),
             (.012,.002),(.021,-.003),(.03,-.012)],IRON,.9)
        band('step bevel',[(-.026,.0005),(-.022,.0036),(-.017,.0034)],
             EDGE,.92)
        band('inset',[(-.014,.0032),(-.01,.0034)],GROOVE,.71)
        # Forged reinforcing ridge whose chamfered ends tuck into the plate.
        x = -r*.917-.008
        rings = []
        for zscale, offset in ((-.82,.025),(-.55,.011),(0.,0.),
                               (.55,.011),(.82,.025)):
            z = r*zscale
            rings.append([(x+offset+dx,y+dy+.012*abs(zscale),z)
                          for dx,dy in ((.012,-.017),(.013,.015),(-.002,.015),
                                        (-.009,.007),(-.009,-.008),(-.002,-.017))])
        shell(g,'Grull | back ribs',rings,COLD,.92,False)
        for s in (-1,1):
            pin(g,(x+.006,y+.004,s*r*.55),.0064)
            pin(g,(-.037,y+.001,s*(r+.005)),.006)
    for i in range(4):
        x,y,z = -.031,-.416+.004*i,.081-.054*i
        def joint(label, dx, profile, color):
            # Chamfered lozenges leave dark, flexible seams between fingers.
            ring=[(-.69,1),(.69,1),(.96,.68),(1,0),(.93,-.68),(.65,-1),
                  (-.65,-1),(-.93,-.68),(-1,0),(-.96,.68)]
            rings=[[(x+dx+rx*u,y+h,z+rz*v) for u,v in ring] for h,rx,rz in profile]
            shell(g,'Grull | '+label,rings,color,.88)
        joint('knuckle',0,[(-.042,.052,.02),(-.036,.062,.025),
              (-.015,.07,.026),(.006,.068,.025),(.02,.055,.022)],COLD)
        joint('folded finger',.084,[(-.033,.031,.018),(-.026,.042,.025),
              (.012,.041,.025),(.023,.029,.022)],IRON)
        joint('digit edge',.084,[(-.028,.041,.024),(-.023,.043,.0255)],EDGE)
        pin(g,(x-.069,y-.011,z),.006)
        # Keep the rig's original tip envelope throughout the timed snap.
        base = Vector((x-.009,y-.038,z))
        reach = Vector((-.034,-.107+.008*i,(1.5-i)*.018))
        axis = reach.normalized()
        u = Vector((1,0,0)).cross(axis).normalized()
        v = axis.cross(u)
        def spike(label, rings, color, n, smooth):
            shell(g,'Grull | '+label,
                  [[base+axis*h+r*(u*cos(tau*j/n)+v*sin(tau*j/n)) for j in range(n)]
                   for h,r in rings],color,.96,smooth)
        spike('collet',[(-.013,.025),(.002,.027),(.011,.023)],GROOVE,10,True)
        spike('shoulder',[(.003,.027),(.008,.026),(.012,.023)],'9a805e',10,False)
        spike('puncture blade',[(.009,.022),(.018,.022),(.029,.019),
              (reach.length-.001,.00055)],'bfced9',6,False)
    g.tube('Grull | thumb',[(.049,-.334,.075),(.085,-.367,.075),
           (.092,-.383,.057),(.093,-.397,.022),(.091,-.404,-.012)],
           [.043,.039,.038,.034,.029],COLD,n=12,metal=.87)
    g.tube('Grull | thumb joint',[(.09,-.382,.053),(.093,-.394,.031)],
           [.041,.039],IRON,n=12,metal=.86)
    pin(g,(.128,-.386,.043),.007)


def build(g):
    bracer(g)
    fist(g)
