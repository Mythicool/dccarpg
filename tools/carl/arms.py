"""Fitted campaign sleeves, exposed arm and hand states. Millimetres in joint space."""
from math import cos,sin,tau,pi

def m(p): return tuple(x*.001 for x in p)
def loft(g,n,rows,c,k=20,metal=0):
    g.loft(n,[m(v) for v in rows],c,k,metal)
def orb(g,n,p,r,c,k=10,metal=0):
    g.orb(n,m(p),m(r),c,k,metal)
def cord(g,n,path,r,c,k=6,metal=0,closed=False):
    g.tube(n,list(map(m,path)),[x*.001 for x in r] if isinstance(r,list) else r*.001,c,k,metal,0,True,closed)

def arm(g,s):
    suffix='R' if s>0 else 'L'
    g.part('arm'+suffix)
    if s<0:
        loft(g,'Skin · deltoid and triceps',[
            (-390,24,25,-4),(-367,70,69,-6),(-343,81,82,-5),(-319,85,84,-3),
            (-287,86,84,-2,1),(-259,86,92,2,1),(-225,95,104,9),(-190,104,111,12,-1),
            (-153,112,115,11,-4),(-109,112,116,9,-6),
            (-68,115,121,6,-5),(-20,112,117,3,-3),(22,97,101),(61,72,70),(74,39,42)],'d29672')
        cord(g,'Skin · brachialis',[(-102,-151,65),(-92,-191,62),(-77,-214,67),(-71,-238,55),(-75,-274,38)],
             [1.1,4.1,3.8,3.,.12],'c48a6b')
        for u in (0,1):
            cord(g,'Old gash',[(-87+u,-172-u*12,88),(-80+u,-183-u*11,89),(-69,-197-u*10,95)],
                 [.15,1.48,.1],'a6654e',5)
        g.part('fray')
        # Overlapping torn leather and the paler shirt inside it.
        for inside in [True,False]:
            n=56
            vs,fs=[],[]
            for j in range(4):
                for i in range(n):
                    a=tau*i/n
                    t=-101+13*sin(a*5+.8)+6*sin(a*9)+9*cos(i*1.93)
                    if i%13==2: t-=19
                    if inside: t-=21+8*sin(i*1.6)
                    y=[t,t+4,-60,-12][j]
                    r=[131,132,125,111][j]-(7 if inside else 0)+2*sin(a*7)+1.3*cos(9*a)
                    vs.append(m((sin(a)*r-3,y,(r+6)*cos(a)+7)))
                    if j:
                        p=(j-1)*n+i
                        q=(j-1)*n+(i+1)%n
                        fs.append((p,q,q+n,p+n))
            g.mesh('Torn shirt' if inside else 'Torn leather',vs,fs,'d6b992' if inside else '573a2d')
            edge=[tuple(x*1000 for x in v) for v in vs[:n]]
            cord(g,'Frayed selvage',edge,1.95,'aa8665' if inside else '8e6145',5,closed=True)
            for i in (3,14,22,31,45,49,54):
                x,y,z=edge[i]
                cord(g,'Unravelled fibres',[(x,y+2,z),(x+3,y-7,z),(x+2,y-15-i%11,z+1)],
                     [1.7,1,.14],'bb976c' if inside else '785140',4)
        g.part('sleeve')
    loft(g,'Canvas upper sleeve',[(-332,93,101),(-310,112,112),(-281,117,123),
        (-257,112,116,4),(-213,121,130,7),(-178,120,135,8),
        (-111,125,133,7),(-54,120,127,1),(-31,115,120),(9,101,108),(62,77,81),(84,21,24)],'57392f')
    for j in range(3):
        path=[]
        for i in range(13):
            a=(i/12-.37)*pi
            path.append((s*114*sin(a),-271+j*34+sin(a+j)*17*cos(2*j),5+121*cos(a)))
        cord(g,'Gathered canvas',path,[1,5,8,10,12,14,14,13,11,9,6,3,.1],'624336' if j!=1 else '492e27',8)
    loft(g,'Rolled leather edge',[(-331,114,114),(-326,119,120),(-290,120,124),(-283,117,119)],'714937')
    for y in (-323,-293):
        cord(g,'Braided piping',[(s*119*sin(i*tau/24),y,122*cos(i*tau/24)) for i in range(24)],2.65,'986847',5,closed=True)
    g.part('elbow'+suffix)
    if s<0:
        loft(g,'Skin · flexor',[(-317,56,58),(-283,62,66),(-208,69,76),
            (-151,84,90),(-108,95,98,1),(-77,98,96),(-49,95,92,-2),(-22,88,87,-4),
            (3,83,82,-5),(23,79,78,-6),(52,66,63,-6),(74,27,29,-5)],'d29672')
        g.part('glove')
    loft(g,'Forearm grain',[(-290,70,74),(-259,82,86),(-205,94,95),(-158,108,110),
        (-113,115,118),(-66,117,120),(-24,111,116),(7,104,109),(38,96,95),(65,61,63)],'50362e')
    cord(g,'Sleeve seam',[(s*x,y,z) for x,y,z in [(79,-240,21),(96,-185,23),(111,-127,31),(114,-79,32),(107,-26,35),(103,0,32)]],
         [2.8,3.3,4,4,3.5,2.5],'82583f')
    loft(g,'Glove cuff',[(-331,70,74),(-309,77,79),(-269,78,81),(-242,86,91)],'302326')
    loft(g,'Cuff strap',[(-281,78,85),(-273,87,90),(-243,93,97),(-239,88,93)],'281c1c')
    for y,r in [(-272,87),(-244,93)]:
        cord(g,'Edge welt',[(r*sin(i*tau/20),y,(r+4)*cos(i*tau/20)) for i in range(20)],1.9,'926142',5,closed=True)
    orb(g,'Cuff snap',(s*77,-258,47),(11,13,11),'ba854a',10,.86)
    if s>0:
        # Ink lies on the inside of the anatomical left sleeve.
        def ink(a,y,lift=0):
            t=-.98+a/112
            r=111+(y+140)*.19+lift
            return (r*sin(t),y,(r+2)*cos(t))
        def glyph(name,path,c,h):
            vertices=[m(ink(x,y,h)) for x,y in path]
            vertices.append(m(ink(sum(x for x,y in path)/len(path),sum(y for x,y in path)/len(path),h+1)))
            g.mesh(name,vertices,[(len(path),i,(i+1)%len(path)) for i in range(len(path))],c,0,.085)
        parchment='ddbd83'
        glyph('Goblin Pass',[(-32,-159),(-43,-128),(-36,-113),(-16,-101),(16,-101),(36,-113),(43,-128),(32,-159),(16,-172),(-16,-172)][::-1],parchment,10)
        for sign in [-1,1]:
            cord(g,'Pass ears',[ink(sign*33,-127,9),ink(sign*56,-120,9),ink(sign*75,-104,9)],[17,11,.3],parchment)
            orb(g,'Pass sockets',ink(sign*19,-134,13),(13,13,13),'281b1e',9)
            for x in (8,23):
                cord(g,'Pass teeth',[ink(sign*x,-152,9),ink(sign*x,-187,9)],[7.2,4.4],parchment)
        g.part('support_hand')
    hand(g,s,True,False)

def hand(g,s,gloved,opened):
    leather='36272a'
    skin='d29672'
    color=leather if gloved else skin
    loft(g,'Metacarpals',[(-405,28,53),(-390,51,74),(-372,62,84),(-340,64,80),(-304,62,70),(-278,55,58)],color,16)
    for i in range(4):
        z=60-40*i
        y=-379+4*i
        r=22-i
        if opened:
            points=[(s*26,y+31,z),(s*29,y-4,z),(s*23,y-44,z),(s*12,y-62,z),(-s*13,y-78,z-2),(-s*35,y-79,z-3)]
        else:
            points=[(s*32,y+24,z),(s*43,y-6,z),(s*33,y-25,z),(s*3,y-35,z),(-s*28,y-31,z),(-s*44,y-14,z),(-s*43,y+11,z)]
        if gloved:
            cord(g,'Glove flutes',points[:4],[r+4,r+4,r+3,r+1],leather,9)
            cord(g,'Fingerless bindings',points[2:4],[r+3.2,r+2],'5b3f32',8)
            orb(g,'Padded knuckles',(s*49,y-7,z),(24,26,r*.87),'49322b',10)
        cord(g,'Skin · phalanges',points,[r*1.04,r*1.04,r,r*.95,r*.88,r*.79,r*.74][:len(points)],skin,10)
        orb(g,'Skin · tips',points[-1],(r*.76,r*.74,r*.72),skin,8)
        if not gloved:
            orb(g,'Skin · knuckles',points[1],(r+2,r+2,r),'ca8968',10)
    path=[(-s*20,-321,44),(-s*51,-341,65),(-s*72,-366,54),(-s*76,-378,25),(-s*71,-381,0)]
    if opened: path=[(-s*15,-321,32),(-s*54,-355,61),(-s*69,-377,62),(-s*74,-396,53),(-s*72,-412,38)]
    if gloved: cord(g,'Thumb web',path[:3],[38,35,29],color,10)
    cord(g,'Skin · thumb',path,[34,31,26,22,18],skin,10)
    orb(g,'Skin · thumb tip',path[-1],(18,18,18),skin)
    x,y,z=path[-1]
    orb(g,'Skin · thumbnail',(x-s*15,y-1,z+4),(4,12,11),'e7b492',10)

def build(g):
    for s in [-1,1]: arm(g,s)
    for key in ('bare_hand','loose_hand'):
        g.part(key)
        hand(g,-1,False,key=='loose_hand')
