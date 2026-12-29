"""Head sculpt, stubble and expression layers in the campaign joint space.
Surface coordinates are in millimetres here. Positive Z comes out of the face.
"""
from math import sin, cos, pi, tau, exp, sqrt, atan2
from random import Random
from geometry import rgb

SKULL = [
    (-28,35,46,102),(-24,63,75,83),(-13,93,110,67),(0,115,128,62),
    (18,133,144,49),(34,142,149,40),(58,146,150,36),(75,149,150,30),
    (101,157,161,24),(120,166,169,20),(160,167,174,12),
    (200,165,177,7),(245,164,178,2),(285,161,178,-3),
    (315,155,169,-6),(355,127,142,-9),(380,83,90,-9),(391,41,46,-9),(394,2,3,-9)
]

def shape(y):
    for i,(a,b) in enumerate(zip(SKULL,SKULL[1:])):
        if y <= b[0]:
            r=SKULL[max(0,i-1)]
            s=SKULL[min(i+2,len(SKULL)-1)]
            t=max(0,(y-a[0])/(b[0]-a[0]))
            v=1-t
            return tuple(a[k]*(1+2*t)*v*v+b[k]*(3-2*t)*t*t+
                (b[0]-a[0])*t*v*(v*(b[k]-r[k])/(b[0]-r[0])-t*(s[k]-a[k])/(s[0]-a[0])) for k in (1,2,3))
    return SKULL[-1][1:]

def gauss(x,y,dx,dy):
    return exp(-((x/dx)**2+(y/dy)**2))
def blend(c,d,t):
    t=max(0,min(1,t))
    return tuple(a+(b-a)*t for a,b in zip(c,d))
def unit(v): return tuple(x*.001 for x in v)
def surface(x,y):
    w,d,z=shape(y)
    p=abs(x)
    side=max(0,1-(x/w)**2)
    # Wider jaw, shallow temple hollow, curved malar ridge and recessed orbit.
    tilt=y-.16*p
    z+=d*sqrt(side)
    z+=side**.35*(
        14*gauss(p-108,y-40,48,64)+11*gauss(p-95,y-125,41,23)
        -13*gauss(p-70,tilt-157,45,19)+12*gauss(p-54,tilt-190,56,15)
        -4*gauss(p-124,y-190,27,28)+9*gauss(p,y-62,65,26)
        +6*gauss(p,y-13,58,18)-3*gauss(p,y-32,43,7)
        +8*gauss(p,y-191,20,32)-3*gauss(p-6,y-86,4,11)
        -3.7*gauss(p-47-.6*(94-y),y-71,6,21)
        +7*gauss(p-31,y-107,12,11))
    # Continuous nose from radix to alar lobes. Sharper shadow at the base.
    z+= (33*gauss(p,y-133,20,48)+20*gauss(p,y-116,24,19)+
         20*gauss(p-26,y-109,14,12)+12*gauss(p,y-103,12,13)) / (1+exp(min(100,(92-y)*.43)))
    return z

def beard(x,y):
    p=abs(x)
    cheek=40+.44*p+15*cos(.04*p)
    jaw=1/(1+exp(min(100,(y-cheek)/5)))*min(1,.48+p/95)
    tash=gauss(p-25,y-79+.003*p*p,42,10)
    return min(1,jaw+.85*tash+.55*gauss(p,y-31,25,7))*(1-.93*gauss(p,y-53,56,17))

def paint(x,y):
    p=abs(x)
    c=rgb('d59874')
    c=blend(c,rgb('e4b487'),.55*gauss(p,y-229,100,57))
    c=blend(c,rgb('b56454'),.54*gauss(p-105,y-128,44,28)+.57*gauss(p,y-115,38,18))
    c=blend(c,rgb('784838'),.74*gauss(p-71,y-158-.15*p,57,21)+.29*gauss(p-9,y-195,12,13))
    c=blend(c,rgb('7c4c3d'),.45*gauss(p-51-.62*(90-y),y-71,9,22)+.5*gauss(p,y-95,43,8))
    return blend(c,rgb('483532'),.71*beard(p,y))

def on(x,y,off=0): return (x,y,surface(x,y)+off)
def line(g,name,pts,radii,c,n=6):
    g.tube(name,list(map(unit,pts)),[r*.001 for r in radii],c,n)
def trace(g,name,points,rads,color,offset=0,n=6):
    line(g,name,[on(x,y,offset) for x,y in points],rads,color,n)
def oval(g,name,p,r,c,n=12,glow=0):
    g.orb(name,unit(p),unit(r),c,n,0,glow)

def sculpt(g):
    # Dense loops through the central face. Leave broad clean planes at the back.
    angles=[(j/38)*1.29 for j in range(-38,39)]+[1.29+(pi-1.29)*j/11 for j in range(1,22)]
    n=len(angles)
    rows=[-28,-26,-23,-19,-16,-12,-8,-4]+list(range(0,221,4))+list(range(226,380,9))+[380,386,391,394]
    verts,cols,faces=[],[],[]
    for row,y in enumerate(rows):
        w,d,cz=shape(y)
        for j,a in enumerate(angles):
            x=w*sin(a)
            z=surface(x,y) if cos(a)>0 else cz+d*cos(a)
            c=blend(rgb('c78969'),paint(x,y),min(1,cos(a)*3))
            verts.append(unit((x,y,z)))
            cols.append(c)
            if row:
                p=(row-1)*n+j
                q=(row-1)*n+(j+1)%n
                faces.append((p,q,q+n,p+n))
    faces.extend([tuple(reversed(range(n))),tuple(range(len(verts)-n,len(verts)))])
    g.mesh('Sculpt · planes of the face',verts,faces,cols)
    for s in (-1,1):
        oval(g,'Pinna',(s*168,134,0),(35,61,30),'c38264',16)
        oval(g,'Concha',(s*178,135,21),(18,37,10),'89503c',12)
        line(g,'Helix',[(s*x,y,z) for x,y,z in [(153,158,18),(165,180,24),(182,185,20),(196,169,14),(197,146,11),(188,113,16),(176,92,18),(166,100,20)]],[4,7,7,6,5,5,7,2],'d7926b',8)
        line(g,'Antihelix',[(s*x,y,z) for x,y,z in [(169,115,32),(182,132,33),(185,151,30),(178,164,30),(170,158,31)]],[2,5,4,4,.2],'e0a07a')
        oval(g,'Tragus',(s*161,129,32),(7,12,6),'ce8563',10)
        line(g,'Nostril', [on(s*x,y,1) for x,y in [(10,101),(17,103),(24,104),(30,102),(34,101)]],[.2,3.1,3.7,2,.1],'532d27',7)
        trace(g,'Alar fold',[(s*x,y) for x,y in [(36,99),(42,105),(41,114),(36,120)]],[.2,1.4,1,.1],'925342',.3)
        trace(g,'Frown',[(s*8,190),(s*13,206),(s*21,220),(s*22,230)],[.2,1.3,1.2,.1],'945c47')
        trace(g,'Cheek fold',[(s*42,104),(s*51,88),(s*60,78),(s*71,56)],[.15,1.1,.92,.1],'965e4a',.25)
        for k in range(2):
            trace(g,'Crows feet',[(s*111,157+7*k),(s*121,153+10*k),(s*132,152+14*k)],[.1,.92,.1],'a46751')
    for j in range(2):
        trace(g,'Brow crease',[(x,231+j*12+(x/30)**2) for x in range(-78,79,13)],[.12]+[.78]*11+[.12],'b77a5d',-.08)
    # Broken healed diagonal over the outer brow.
    for x0,y0,dx,dy in [(79,216,25,40),(110,108,25,28),(-130,122,19,-25)]:
        pts=[(x0+dx*t,y0+dy*t) for t in (0,.21,.53,.74,1)]
        trace(g,'Healed cuts',pts,[.14,1.7,2.15,1.4,.05],'975342',.42)
        trace(g,'Raised scar edge',[(x+1.35,y) for x,y in pts],[.08,1.,1.4,.85,.05],'efb691',.92)
    # Directional broken beard strokes rest directly on the sculpt.
    rng=Random(4122)
    v,f=[],[]
    for i in range(2720):
        x=rng.uniform(-155,155)
        y=rng.uniform(-20,147)
        if abs(x)>shape(y)[0]-3 or rng.random()>beard(x,y)*.91 or (abs(x)<61 and 39<y<67): continue
        a=(1 if x>0 else -1)*rng.uniform(.35,2.8)
        b=rng.uniform(2.3,5.1)
        if y>67 and abs(x)<54: a*=-1
        j=len(v)
        v.extend([unit(on(x-.61,y,.82)),unit(on(x+.61,y,.82)),unit(on(x+a,y+b,1.08))])
        f.append((j,j+1,j+2))
    g.mesh('Short beard',v,f,'593b32',smooth=False)

def gaze(g,s):
    g.part('head')
    # The animation retracts the open eye at full closure. This tapered seam
    # is hidden underneath the sclera for the rest of the blink cycle.
    trace(g,'Closed eyelid',[(s*x,162+.10*(x-68)+.0019*(x-68)**2) for x in range(32,110,7)],
          [.18,.92,1.36,1.58,1.8,1.88,1.86,1.70,1.52,1.18,.72,.1],'502c26',.46,6)
    trace(g,'Brow mass',[(s*x,y) for x,y in [(17,186),(28,187),(54,195),(78,203),(98,204),(118,198),(136,186)]],
          [2,9,10,10,8,5,.2],'35211d',2.7,10)
    for j in range(11):
        x=20+j*9.25
        y=180+17*sin((x-22)/107*pi*.82)
        trace(g,'Brow sweep',[(s*x,y),(s*(x+6),y+6),(s*(x+16),y+10-5*j/10)],
              [.12,2.2,.06],'4d3024' if j%3 else '221718',9.)
    trace(g,'Lower orbital crease',[(s*x,y) for x,y in [(32,152),(51,142),(73,139),(98,143),(112,151)]],
          [.1,1.25,1.14,.69,.1],'8c523f',.35)
    trace(g,'Upper lid crease',[(s*x,y) for x,y in [(27,173),(49,182),(77,188),(104,186),(121,177)]],
          [.1,1.3,1.6,1.1,.1],'653b31',1.5)
    def base(x): return 166+.123*(x-68)
    def arc(x): return max(0,1-((x-70)/42)**2)**.68
    def eye(x,y,extra=0):
        h=y-base(x)
        z=surface(x,y)+1.4+8.9*max(0,1-((x-70)/42)**2-(h/18)**2)
        return (s*x,y-166,z+extra)
    g.part('eyes')
    def patch(name,rows,col):
        f,v=[],[]
        w=len(rows[0])
        for i,row in enumerate(rows):
            for j,p in enumerate(row):
                if i and j:
                    q=len(v)
                    face=(q-w-1,q-w,q,q-1)
                    f.append(face if s>0 else face[::-1])
                v.append(unit(p))
        g.mesh(name,v,f,col)
    xs=[28+84*j/24 for j in range(25)]
    def eyelid(x,t): return base(x)+arc(x)*t
    patch('Sclera',[[eye(x,eyelid(x,y)) for x in xs] for y in [-11,-9,-6,-3,0,3,6,9,11]],'e0c6ad')
    for side,shade in [(1,'ad7050'),(-1,'c28666')]:
        fold=[]
        for f1 in (0,.3,.7,1):
            row=[]
            for x in xs:
                a,b,c=eye(x,eyelid(x,11*side),.6)
                b+=f1*side*8*arc(x)
                row.append((a,b,(1-f1)*c+f1*(surface(a,b+166)-.55)+sin(pi*f1)*1.3))
            fold.append(row)
        patch('Folded lids',fold if side>0 else fold[::-1],shade)
    for name,cx,cy,r,off,c in [('Iris rim',66,166,13,.86,'231a1a'),('Amber iris',66,166,11,1.42,'794429'),('Pupil',66,167,7.8,2.,'170f12')]:
        coords=[cx+r*j/10 for j in range(-10,11)]
        def clipped(x,t):
            y=cy+t*sqrt(max(0,r*r-(x-cx)**2))
            return eye(x,max(eyelid(x,-10.8),min(eyelid(x,10.8),y)),off)
        patch(name,[[clipped(x,t/6) for x in coords] for t in range(-6,7)],c)
    for name,h,c,r,off in [('Upper lashes',11,'321c1b',3.6,2.2),('Lower eyelid',-11,'aa6551',2.9,1.1),
                           ('Waterline',-10,'683b30',.91,2.6)]:
        line(g,name,[eye(x,eyelid(x,h),off) for x in xs],[r*(.11+arc(x)) for x in xs],c,7)
    oval(g,'Catchlight',eye(66-4*s,170,2.95),(2.6,2.4,1.35),'fff6dc',10,.5)
    oval(g,'Iris glint',eye(66+4*s,161,2.7),(1.1,.8,.85),'f5bd6e',8,.16)

def lips(g):
    g.part('head')
    xs=list(range(-66,67,6))
    def line_y(x): return 55-8*(x/66)**2+1.8*sin(x/24)
    def fall(x): return (1-(x/66)**2)
    trace(g,'Upper lip',[(x,line_y(x)+3*fall(x)) for x in xs],[.22+fall(x)*(4.4+1.2*sin(abs(x)/9)) for x in xs],'9e5947',.9,8)
    trace(g,'Expression',[(x,line_y(x)-1) for x in xs],[.15+2.08*fall(x)**.5 for x in xs],'49231f',4.1)
    g.part('lip')
    coords=[on(x,line_y(x)-6*fall(x),1.6) for x in xs]
    line(g,'Lower lip',[(x,y-46,z-198) for x,y,z in coords],[.1+fall(x)*5.7 for x in xs],'c67b65',9)
    g.part('mouth')
    g.loft('Speaking · interior',[(-.027,.018,.005),(-.021,.038,.007),(-.008,.047,.007),(0,.032,.005)],'421d1a',16)
    oval(g,'Speaking · teeth',(0,-7,5),(36,4.7,4),'dfc6b5')

def build(g):
    g.part('head')
    sculpt(g)
    for s in (-1,1): gaze(g,s)
    lips(g)
