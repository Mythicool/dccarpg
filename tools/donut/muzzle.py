"""Muzzle, chin, mouth and whiskers in the existing game pivot spaces."""
from math import sin,cos,pi,tau,sqrt,exp
from random import Random
from peltface import mm,samples,tuft,skin
from groom import mix,tint,rgb,ease

def cord(g,name,path,r,c,n=6,m=0,e=0):
    g.tube(name,list(map(mm,path)),mm(r) if isinstance(r,list) else .001*r,c,n,m,e)

def bead(g,name,p,r,c,n=12):
    g.orb(name,mm(p),mm(r),c,n)

def muzzle(g,s):
    # Convex, short whisker pads that fall away neatly under the nose.
    # Each pad is joined on the inside at the philtrum and fans sideways.
    profile=[(-118,20,12,151,90),(-110,52,23,181,82),(-96,78,35,195,81),
             (-77,92,47,203,79),(-54,92,51,208,74),(-32,71,45,206,67),
             (-14,48,32,207,53),(5,28,14,202,44),(18,8,6,199,40)]
    def point(y,a,d=0):
        w,depth,z,x=samples(y,profile)
        f=cos(a)
        return (s*(x+(w+d)*sin(a)),y-11*sin(a),(depth+d)*f+z-18*sin(a))
    vs,fs,cs=[],[],[]
    n=36
    ys=[-116,-112,-107,-99,-90,-80,-70,-60,-52,-44,-34,-24,-15,-7,1,9,16]
    for j,y in enumerate(ys):
        for i in range(n):
            a=tau*i/n
            x,h,z=point(y,a)
            vs.append(mm((x,h,z)))
            c=mix(rgb('f9d497'),rgb('ffedcf'),ease((-y-29)/43))
            c=mix(c,rgb('ad6738'),.65*ease((y+43)/35))
            c=mix(c,rgb('a46532'),.41*ease((abs(x)-100)/59))
            cs.append(c)
            if j:
                p=(j-1)*n+i
                q=(j-1)*n+(i+1)%n
                f=(p,q,q+n,p+n)
                fs.append(f if s>0 else f[::-1])
    fs.extend((tuple(reversed(range(n))),tuple(range(len(vs)-n,len(vs)))))
    if s<0: fs[-2],fs[-1]=fs[-2][::-1],fs[-1][::-1]
    g.mesh('Fur | Whisker pads',vs,fs,cs)
    rng=Random(8112+s)
    if g.density:
        for _ in range(round(3530*g.density)):
            y=rng.uniform(-111,-5)
            a=rng.uniform(-1.25,1.46)
            x0,h0,z0=point(y,a)
            if abs(x0)<4 or (abs(x0)<33 and h0>-37): continue
            length=rng.uniform(.15,.59)
            slope=rng.uniform(4,17)
            path=[]
            for t in (0,.39,.73,1):
                x,h,z=point(y-slope*t,a+length*t,-.8+6*t)
                path.append(mm((x,h,z+2.65*sin(pi*t)+rng.uniform(.1,.68))))
            c=mix(rgb('fff0ce'),rgb('d99450'),.76*ease((y+50)/44))
            g.hair(path,(tint(c,rng.uniform(.81,1.02)),tint(c,1.08)),rng.uniform(.00031,.00058),'Velvet · muzzle')
    # Small dark follicles precede the larger vibrissae. The tips arc down
    # under their own weight and fan into depth as well as screen space.
    for row in range(3):
        for i in range(5):
            a=-.42+.181*i+.082*row
            y=-39-row*13.1-2.6*i
            p=point(y,a,2.18)
            bead(g,'Whisker wells',p,(3.95,2.38,4.56),'905632' if row<2 else 'af8054',8)
    for j in range(9):
        a=-.13+.125*(j%4)
        y=-43-j*4.99
        x0,h0,z0=point(y,a,1.)
        ex=(371-10.4*j+rng.uniform(-35,22))*s
        ey=-28-25*j+rng.uniform(-19,15)
        dz=rng.uniform(29,88)
        pts=[]
        for k in range(13):
            t=k/12
            pts.append((x0+(ex-x0)*t,h0+(ey-h0)*t+(1.8*j+9-24*cos(j*1.41))*sin(pi*t),
                        z0+dz*t+26*sin(pi*t)))
        cord(g,'Vibrissae | silk arc',pts,[.055+1.23*(1-(k/12)**1.41) for k in range(13)],
             'ffedcb' if j%3 else 'f9cf8e',5,0,.17)
    # Delicate superciliary whiskers above the temple.
    for j in range(3):
        x=166+11*j
        y=104-4*j
        z=skin(x,y)
        pts=[]
        for i in range(9):
            t=i/8
            pts.append((s*(x+(124+j*14)*t),y+(84-23*j)*t+20*sin(pi*t),z+10*sin(pi*t)-29*t))
        cord(g,'Vibrissae | brow',pts,[.07+.97*(1-(i/8)**1.11) for i in range(9)],'fed79b',4,0,.07)

def nose(g):
    rows=[(-56,46,22,224),(-36,52,32,223),(-18,49,33,224),(-3,44,33,218),
          (12,37,29,212),(26,27,22,204),(44,21,17,201),(55,17,14,198),(74,8,7,194)]
    # Match the adjacent blaze instead of letting a single flat coloured
    # end cap show between her eyes when the studio groom is simplified.
    colors=[]
    for y,w,d,z in rows:
        for i in range(32):
            a=tau*i/32
            c=mix(rgb('93552d'),rgb('de9256'),ease((36-y)/43))
            colors.append(tint(c,.84+.18*cos(a)))
    g.loft('Fur | Auburn nose bridge',[mm(p) for p in rows],colors,32)
    rng=Random(2138)
    for _ in range(round(2130*g.density)):
        a=rng.uniform(-1.54,1.54)
        y=rng.uniform(-24,46)
        path=[]
        rise=rng.uniform(5,17)
        drift=rng.uniform(.1,.36)*(1 if a>0 else -1)
        for u in (0,.33,.66,1):
            w,d,z=samples(y+rise*u,rows)
            t=a+drift*u
            path.append(mm(((w+3*u)*sin(t),y+rise*u+1.2*sin(u*pi),z+(d+3*u)*cos(t)-.6+2*sin(u*pi))))
        c=mix(rgb('bd6936'),rgb('f4b36b'),.71*exp(-((y-3)/11)**2)+.24*sin(3*a)**2)
        g.hair(path,(tint(c,rng.uniform(.71,.98)),tint(c,1.09)),rng.uniform(.00028,.0005),'Velvet · nose break')
    # Comb across the transition from the steep bridge to the flatter
    # forehead. Follow whichever surface is foremost at each root. This
    # avoids a bare stripe where the two short nap fields change direction.
    rng=Random(6177)
    for _ in range(round(1970*g.density)):
        x0=rng.uniform(-41,41)
        y0=rng.uniform(-4,39)
        side=1 if x0>0 else -1
        rise=rng.uniform(9,24)
        splay=rng.uniform(1,9)*side
        curl=rng.uniform(-2,2)
        path=[]
        for u in (0,.32,.66,1):
            x=x0+splay*u+curl*sin(u*pi)
            y=y0+u*rise
            w,d,z=samples(y,rows)
            base=max(skin(x,y),z+d*sqrt(max(0,1-(x/w)**2)))
            path.append(mm((x,y,base-.81+5.36*u+2.2*sin(pi*u))))
        hue=mix(rgb('b86d3b'),rgb('e69b55'),.66*exp(-((abs(x0)-21)/14)**2))
        hue=mix(hue,rgb('6d4029'),.51*exp(-(x0/6)**2)*ease(y0/28))
        g.hair(path,(tint(hue,rng.uniform(.8,1.09)),tint(hue,rng.uniform(.94,1.25))),
               rng.uniform(.00029,.00049),'Bridge · velvet overlap')
    # Slightly depressed central crease in the pink leather, two nostrils
    # hooked up and out. Keep the profile compact for a Persian show face.
    ys=[(-44,4,5,258),(-41,12,8,259),(-35,19,11,260),(-26,32,13,259),
        (-20,37,14,258),(-14,35,12,258),(-9,27,8,256),(-7,13,7,254)]
    vertices,faces,cols=[],[],[]
    n=32
    for j,(y,w,d,z) in enumerate(ys):
        for k in range(n):
            a=tau*k/n
            x=w*sin(a)
            front=cos(a)
            vertices.append(mm((x,y-3.5*abs(sin(a)),z+front*d-2.2*max(0,1-abs(x)/5))))
            c=mix(rgb('843735'),rgb('df8274'),ease((y+42)/25))
            c=mix(c,rgb('ffb094'),max(front,0)*.31)
            cols.append(c)
            if j:
                p=(j-1)*n+k
                q=(j-1)*n+(k+1)%n
                faces.append((p,q,q+n,p+n))
    faces.extend((tuple(reversed(range(n))),tuple(range(len(vertices)-n,len(vertices)))))
    g.mesh('Nose | rose leather',vertices,faces,cols)
    for s in (-1,1):
        pts=[(s*x,y,z) for x,y,z in [(10,-38,267),(14,-31,270),(18,-26,270),(25,-25,268),(32,-25,264),(38,-21,257),(41,-16,253)]]
        cord(g,'Nostril | alar curl',pts,[.23,2.95,3.9,4.3,3.2,1.8,.12],'411f21',8)
        cord(g,'Nostril | bridge line',[(s*x,y,z) for x,y,z in [(0,-7,262),(12,-7,261),(25,-10,260),(35,-15,259),(43,-22,255)]],
             [1.3,2.1,2.5,2.45,.18],'673122',6)
    cord(g,'Lip | philtrum',[(0,-40,266),(0,-48,260),(0,-57,256),(0,-64,253),(0,-71,249)],
         [2.4,2.45,2.6,2.1,1.1],'4f2a23',7)
    for s in [-1,1]:
        pts=[(s*x,y,z) for x,y,z in [(0,-64,253),(7,-71,249),(19,-79,246),(35,-88,240),(55,-97,231),(84,-106,213),(107,-110,196)]]
        cord(g,'Lip | Cupid curve',pts,[2.5,3.6,3.3,3.,2.4,1.,.18],'4e2724',8)

def jaw(g):
    g.part('jaw')
    bead(g,'Fur | chin',(0,-15,79),(119,45,58),'e4bb86',26)
    bead(g,'Fur | chin pad',(0,4,99),(80,31,46),'ffdfb5',24)
    # The jaw rotates about a point behind the pads. The mane below it
    # belongs to this joint too, to follow speech without a floating chin.
    rng=Random(94)
    for i in range(-10,11):
        s=i/10
        q=abs(s)
        x=s*94
        z=131-21*q-14*q*q
        y0=13-21*q+rng.uniform(-7,5)
        y1=-54+rng.uniform(-8,8)+16*q
        sway=rng.uniform(-10,10)
        tuft(g,'Chin · ivory',[(x*.68,y0+7,z-13),(x*.76,y0-15,z+5),
             (x*.96+sway*.42,y1*.52,z+2),(x*1.16+sway,y1+9,z-8),
             (x*1.41+sway,y1,z-26)], [7,16,16,8,0],[5,7,8,5,0],
             (s*.35,-.31,1),('f1cb9b','fff1d6') if q<.55 else ('ce9f73','ffe5bd'),7,79)
    # The ruff folds back towards the jaw hinge on either side. Stagger
    # the two layers so only the tips break the edge of the collar.
    for s in (-1,1):
        for i in range(12):
            t=i/11
            x=17+59*t
            h=5-23*t+rng.uniform(-10,6)
            z=124-32*t
            a=rng.uniform(-5,10)
            tuft(g,'Chin · cheek blend',[(s*x*.68,h+12,z-19),(s*x,h,z),
              (s*(x+20),h-17,z+4),(s*(x+32+a),h-34,z-9),
              (s*(x+44+a*2),h-43+a,z-27)], [8,18,18,11,0],[7,10,10,7,0],
              (s*.43,-.44,1),('e6c190','ffebca') if i%4 else ('d1a878','ffe9ca'),7,81)
    # Sweep the down beneath the jaw hinge so tilting the head back exposes
    # a continuous soft throat. End the second layer behind the collar.
    for j in (0,1):
        for i in range(-9,10):
            v=(i+.5*j)/9
            x=86*v
            w=rng.uniform(-13,13)
            h=14*abs(v)
            z=119-24*j-17*v*v
            tuft(g,'Chin · throat',[(x*.81,-19,z-15),(x,-34+h,z+2),
              (x+w*.65,-46+h-12*j,z+1),(x*1.18+w,-55+h-14*j,z-21),
              (x*1.25+w*.66,-60+h-21*j+rng.uniform(-7,5),z-49)],
              [6,15,17,10,0],[6,14,11,8,0],(v*.26,-.83,.66),
              ('d3a979','ffedcc') if i%3 else ('b98d59','f9daa5'),6,72)
    # Short dense coat on the rounded chin. The fibre field follows the
    # surface from the centre of the lip toward the arch on either side.
    for _ in range(round(2830*g.density)):
        a=rng.uniform(-1.48,1.48)
        b=rng.uniform(-1.05,1.12)
        drift=.22*sin(a*2.7)+rng.uniform(-.1,.1)
        fall=rng.uniform(.38,1.04)
        path=[]
        for u in (0,.31,.73,1):
            phi=a+u*drift
            theta=b-fall*u
            r=cos(theta)
            path.append(mm((r*(80+8*u)*sin(phi),4+(31+13*u)*sin(theta),
                    99+r*(45+10*u)*cos(phi)+2*sin(u*pi))))
        g.hair(path,(tint(rgb('f2d2ab'),rng.uniform(.81,1.04)),'fff1d6'),rng.uniform(.00036,.00062),'Chin · down')
    # A soft, rounded second layer under the forward-facing locks. Lean
    # the fibres towards the centre at the sides and let the tips splay
    # underneath, so neither a beard nor a straight cut forms at the lip.
    rng=Random(773)
    for _ in range(round(3850*g.density)):
        x=rng.uniform(-107,107)
        q=abs(x)/107
        start=rng.uniform(-22,1)
        end=rng.uniform(-69,-53)+12*q*q
        if rng.random()<.3: end+=12
        flow=rng.uniform(-14,12)
        lift=rng.uniform(-3,8)
        path=[]
        for t in (0,.23,.55,.81,1):
            a=x*(.76+.33*t)+flow*sin(pi*t)+.054*x*sin(tau*t)
            y=start+(end-start)*t
            z=118-32*q*q+18*sin(pi*t)-12*t*t+lift*t
            path.append(mm((a,y,z)))
        shade=rng.uniform(.8,1.13)
        g.hair(path,(tint(rgb('d7b381'),shade),tint(rgb('ffedcf'),shade)),
               rng.uniform(.00033,.00062),'Chin · soft fan')
    g.part('mouth')
    g.loft('Lip | speaking cavity',[mm(p) for p in [(-91,8,9,-39),(-81,34,13,-27),
          (-61,48,15,-16),(-30,47,13,-9),(-11,26,7,-4),(0,4,4,-4)]],'491c25',18)
    bead(g,'Tongue | speech',(0,-61,-1),(36,16,8),'ce7569',14)
    g.part('teeth')
    bead(g,'Lip | bite interior',(0,-127,194),(91,65,48),'4d1c24',16)
    for s in (-1,1):
        cord(g,'Canine | curved',[(s*56,-107,231),(s*55,-126,237),(s*53,-151,239),(s*49,-167,238)],
             [12,11,6,.38],'ffedca',10)
        for i in range(3):
            bead(g,'Teeth | incisors',((i*11+6)*s,-111,241-i),(6.5,8,5),'f6dfbd',8)
    bead(g,'Tongue | bite',(0,-162,232),(44,19,12),'d56c72',14)

def build(g):
    g.part('head')
    for s in (-1,1): muzzle(g,s)
    nose(g)
    jaw(g)
