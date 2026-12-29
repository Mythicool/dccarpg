"""Lenticular gold irises, radial fibres, wet rims and eyelid folds."""
from math import sin,cos,tau,pi,sqrt,exp
from random import Random
from peltface import mm,on,skin,g2,tuft,pigment
from groom import mix,rgb,tint

def depth(x,y,h=0):
    # Match the slant of the orbit and build a rounded lens in front of it.
    p=abs(x)
    r=((p-99)/56)**2+((y-34-.155*(p-99))/45)**2
    return 204-.349*(p-99)-.00075*(p-99)**2 + 25*(1-r)-.082*(y-34)+h

def rim(s,t,r=1,lift=0):
    f=cos(t)
    x=s*(99+56*f*r)
    y=34+45*r*sin(t)*(1-.16*f*f)+6.1*f*r
    return (x,y-32,depth(x,y,lift))

def socket(g,s):
    # Furred orbital folds stay on the head as the eyes retract. In profile
    # the dark seal slopes into the golden cheek instead of ending abruptly.
    rng=Random(489+s)
    if not g.density: return
    for _ in range(round(1535*g.density)):
        x=rng.uniform(38,164)
        y=rng.uniform(-15,86)
        if ((x-99)/60)**2+((y-34-.135*(x-99))/48)**2>1.01: continue
        height=33-7*sin(pi*(x-40)/121)+.146*(x-100)
        direction=1 if y>height else -1
        rise=rng.uniform(2.,7.8)*direction
        length=rng.uniform(6,15)
        path=[]
        for u in (0,.44,.77,1):
            h=y+rise*u+direction*1.4*sin(pi*u)
            path.append(mm(on(s*(x+length*u),h,3.5*u+1.2*sin(pi*u)-.76)))
        v=pigment(s*x,y,190,s*.36)
        g.hair(path,(tint(v,rng.uniform(.73,.96)),tint(v,1.12)),rng.uniform(.00028,.00053),'Blink · soft eyelids')

def draw(g,side):
    s=side
    rng=Random(12+s)
    g.part('head')
    socket(g,s)
    # When the eyes are retracted by the game blink the eyelids meet here.
    line=[on(s*(43+i*7.06),33-7*sin(i*pi/16)+1.03*(i-8),2.1) for i in range(17)]
    g.tube('Lid | resting seam',list(map(mm,line)),[.00018+.003*sin(i*pi/16)**.55 for i in range(17)],'241617',7)
    g.part('eyes')
    n=104
    vertex,paint,loops=[],[],[]
    # Multiple layers occupy one seamless convex surface, so grazing views
    # never reveal a floating pupil, and the texture remains portable.
    rings=[
        (0,.05,'110e15'),(0,.61,'0e0b11'),(0,.958,'100d12'),(0,.997,'1f1213'),
        (.028,1,'6a3919'),(.092,1,'b76c20'),(.174,1,'f5ab32'),
        (.34,1,'ffcf42'),(.48,1,'ffe059'),(.66,1,'ffcc32'),(.812,1,'f8a817'),
        (.925,1,'ad5d1c'),(.968,1,'7a411b'),(1,1,'4c2719'),(1.03,1,'2e1a14'),
        (1.095,1,'20151a'),(1.136,1,'42211c'),(1.19,1,'854929')]
    fibers=[rng.uniform(-.12,.083) for _ in range(n)]
    for j,(u,v,hex_code) in enumerate(rings):
        for i in range(n):
            a=tau*i/n
            t=sin(a)
            c=cos(a)
            ox,oy,_=rim(s,a)
            # Slightly offset pupil, largest opening along the vertical.
            ix=s*(96+21.5*c*v*(1-.083*t*t))
            iy=4+30.3*t*v
            x=ix*(1-u)+ox*u
            y=iy*(1-u)+oy*u
            lift=.11
            if u>1.02: lift=2.-(u-1.02)*27
            z=depth(x,y+32,lift)
            if u>1.13:
                z+=min(0,skin(x,y+32)-z-3)*(u-1.13)/.06
            pigment=rgb(hex_code)
            if j in (0,1,2,3):
                pigment=mix(pigment,rgb('403445'),max(0,t)*.39)
            elif j<14:
                # The upper lid casts a warm half-shadow. Each spoke has
                # correlated variation and a slight twist toward the limbus.
                shade=1.-max(0,t)*.38+max(0,-t)*.06
                stripe=fibers[(i+j//5)%n]+.045*sin(i*2.13+j*.31)
                pigment=tint(pigment,shade+stripe+rng.uniform(-.07,.044))
            vertex.append(mm((x,y,z)))
            paint.append(pigment)
            if j:
                b=(j-1)*n+i
                k=(j-1)*n+(i+1)%n
                face=(b,b+n,k+n,k)
                loops.append(face if s>0 else face[::-1])
    loops.append(tuple(range(n)) if s>0 else tuple(reversed(range(n))))
    g.mesh('Iris | amber sunburst',vertex,loops,paint,0,.065)
    for title,a0,length,r,h,radius,hue in [
        ('Lash | kohl',-.087,pi+.21,1.041,4,5.2,'28171b'),
        ('Lower lid | seal',pi,pi,1.033,3,2.9,'39201d'),
        ('Waterline | glint',pi+.18,pi-.47,1.025,4.9,.78,'e5b880')]:
        pts=[]; radii=[]
        for i in range(29):
            u=i/28
            pts.append(mm(rim(s,a0+length*u,r,h)))
            radii.append(.001*radius*(.08+.92*sin(pi*u)**.48))
        g.tube(title,pts,radii,hue,7)
    # Long tear-shaped duct and a line of warm wet pigment on each side.
    g.tube('Lash | tear duct',list(map(mm,[(s*46,-5,217),(s*40,-8,221),(s*35,-14,223)])),
           [.001,.0024,.0001],'462521',6)
    for dx,dy,w,d,shade,e in [(-12,17,8.6,5.6,'fff6e2',.81),(-19,9,2.,1.84,'ffd89a',.50),
                               (11,-17,2.3,1.6,'e3d7c0',.26)]:
        x=96*s+dx
        y=34+dy
        pt=mm((x,y-32,depth(x,y,1.37)))
        # Feathered boundary on the larger catchlight.
        verts=[pt]; fs=[]
        for i in range(16):
            a=tau*i/16
            q=x+w*cos(a)
            v=y+d*sin(a)+2.1*cos(a)
            verts.append(mm((q,v-32,depth(q,v,1.4))))
            fs.append((0,i+1,1+(i+1)%16))
        g.mesh('Eye | window reflections',verts,fs,shade,0,e)

def build(g):
    for s in (-1,1): draw(g,s)
