"""Sculpt and groom of the Persian mask. Distances within this module are mm.
The undercoat defines both the moving game silhouette and the hair roots.
"""
from math import sin, cos, atan2, sqrt, pi, tau, exp
from random import Random
from mathutils import Vector
from groom import rgb, tint, mix, ease, color

SKULL=[
    # y, breadth, sagittal radius, forward shift
    (-182,35,37,18),(-173,121,101,7),(-152,177,148,3),(-120,218,171,-4),
    (-83,245,187,-4),(-46,261,203,-6),(0,268,215,-6),(34,266,218,-7),
    (78,258,211,-8),(126,241,198,-8),(171,218,181,-8),(200,182,156,-8),
    (225,125,108,-8),(241,76,65,-9),(251,39,34,-11),(255,8,7,-11)
]

def mm(p): return tuple(.001*v for v in p)
def clamp(t): return min(1,max(0,t))
def g2(x,y,w,d): return exp(-((x/w)**2+(y/d)**2))
def samples(t,rows=SKULL):
    for i,(a,b) in enumerate(zip(rows,rows[1:])):
        if t<=b[0]:
            p=rows[max(0,i-1)]
            q=rows[min(len(rows)-1,i+2)]
            u=max(0,(t-a[0])/(b[0]-a[0]))
            v=1-u
            return tuple(a[k]*(1+2*u)*v*v+b[k]*(3-2*u)*u*u+
              (b[0]-a[0])*u*v*(v*(b[k]-p[k])/(b[0]-p[0])-u*(q[k]-a[k])/(q[0]-a[0]))
              for k in range(1,len(a)))
    return rows[-1][1:]

def mask_depth(x,y):
    p=abs(x)
    # Cup the eyes under the brows. The brow rounds into the nose break.
    return (-11*g2(p-99,y-34,60,48)+13*g2(p-111,y-95,75,22)
            +10*g2(p-169,y-48,38,50)+7*g2(p-158,y-6,35,45)
            +24*g2(p-143,y+41,63,44)+17*g2(p,y-12,42,64)
            +10*g2(p-36,y-65,35,56)+26*g2(p-73,y+59,77,37)
            -14*g2(p,y+115,70,30))

def skin(x,y):
    w,d,z=samples(y)
    f=sqrt(max(0.,1-(x/w)**2))
    return z+d*f+mask_depth(x,y)*min(1.,f*2.4)
def on(x,y,bump=0): return (x,y,skin(x,y)+bump)
def shell(a,y):
    w,d,z=samples(y)
    x=w*sin(a)
    return (x,y,z+d*cos(a)+mask_depth(x,y)*clamp(cos(a)*2.4))

WALNUT=rgb('342325')
UMBER=rgb('5c3b31')
COPPER=rgb('b96836')
MAPLE=rgb('d78942')
MALT=rgb('f1b36e')
CREAM=rgb('f9dda7')
IVORY=rgb('ffedcb')
DARK=rgb('22191c')
def pigment(x,y,z,angle):
    """Broken tortoiseshell. Stripes arc up around the eyes, then sweep
    outwards into the cheek tufts. The central ginger blaze splits in two.
    """
    p=abs(x)
    offset=sin(angle*5+.027*y)*.35+cos(.065*y+angle*9)*.16
    field=(sin(angle*6-.019*y+1)+.33*sin(angle*13+.047*y)+.29*cos(angle*20+y*.02)+offset)
    rear=mix(WALNUT,UMBER,ease((field+1.4)*.6))
    rear=mix(rear,COPPER,ease((field-.04)*2.8))
    rear=mix(rear,MALT,ease((field-.77)*1.2))
    if z<0: return rear
    tilt=.021*x+.9*sin(.027*p)
    u=y+(.14*p if y<0 else -.08*p)
    grit=sin(x*.06+y*.042)*.42+.4*sin(.092*y+tilt)+.22*cos(.103*x-.034*y)
    side=cos(.067*u+1.8*sin(p*.013)+.6*grit)+.44*sin(.046*u+.022*p)+.26*grit
    c=mix(WALNUT,UMBER,ease((side+.85)*.71))
    c=mix(c,MAPLE,ease((side-.43)*1.36))
    # A gold upper sweep, dark tear valleys, a kinked tabby M on the brow.
    c=mix(c,MALT,.97*g2(p-128,y-77-.067*p-3*grit,102,19))
    c=mix(c,DARK,.97*g2(p-134,y+18-.21*(p-137),93,23))
    c=mix(c,MALT,.81*g2(p-171,y-48-.23*(p-128),52,18))
    c=mix(c,UMBER,.64*g2(p-155,y+37+.09*p,55,22))
    forehead=(.92*cos(.099*(p-.27*y)-.46*grit)+.42*sin(.08*x+.016*y)+.34*cos(x*.052))
    blaze=mix(WALNUT,MAPLE,ease((forehead+.47)*.97))
    blaze=mix(blaze,MALT,ease((forehead-.48)*1.22))
    c=mix(c,blaze,ease((y-41)/73)*ease((212-p)/105))
    c=mix(c,MAPLE,g2(p-23,y-51,25,70)*.95+g2(p-26,y+9,60,30)*.48)
    c=mix(c,DARK,g2(p,y-123,8+grit*2,71)*.69)
    radius=sqrt(((p-99)/57)**2+((y-34-.155*(p-99))/46)**2)
    c=mix(c,MALT,.64*g2(radius-1.3,0,.275,1))
    # When a live blink draws the eyes into the head these colours form
    # the eyelids. A slim dark waterline separates the golden folds.
    h=y-33+7*sin(pi*clamp((p-40)/121))-.146*(p-100)
    shade=mix(UMBER,MAPLE,.41+.58*g2(h-13-2*grit,0,22,1))
    shade=mix(shade,MALT,.52*g2(h-11,0,14,1))
    shade=mix(shade,WALNUT,.79*g2(h,0,6,1))
    shade=mix(shade,WALNUT,.6*g2(radius-1,0,.18,1))
    c=mix(c,shade,ease((1.26-radius)/.28))
    # Chin and cheek fan warm into pale ivory, distinct from the bib.
    c=mix(c,CREAM,ease((-y-54+.14*(72-p)+grit*8)/47))
    c=mix(c,IVORY,.84*g2(p-17,y+118,114,67))
    return mix(rear,c,ease(z/109))

def undercoat(g):
    n=92
    ys=[-182,-178,-173,-165,-157]+list(range(-151,224,8))+[224,233,240,246,251,254]
    vertices,colors,faces=[],[],[]
    for j,y in enumerate(ys):
        for i in range(n):
            angle=tau*i/n
            p=shell(angle,y)
            vertices.append(mm(p))
            colors.append(pigment(*p,angle))
            if j:
                a=(j-1)*n+i
                b=(j-1)*n+(i+1)%n
                faces.append((a,b,b+n,a+n))
    faces.extend([tuple(reversed(range(n))),tuple(range(len(vertices)-n,len(vertices)))])
    g.mesh('Fur | Persian undercoat',vertices,faces,colors)
    if not g.density: return
    rng=Random(4123)
    # Strand direction follows curved field lines. Pull the mask away from
    # openings so no fur crosses the cornea or the dark tear duct.
    for _ in range(round(34700*g.density)):
        x0=rng.uniform(-1.53,1.53)
        y0=rng.uniform(-159,234)
        x,y,z=shell(x0,y0)
        p=abs(x)
        s=1 if x>0 else -1
        r=sqrt(((p-99)/58)**2+((y-34-.155*(p-99))/47)**2)
        if r<1.018 or (y<-48 and p<67): continue
        near=clamp((r-1.04)*1.2)
        pitch=math_flow(p,y)
        length=(9+14*near+12*ease((p-150)/76))*rng.uniform(.64,1.46)
        if rng.random()<.052: length*=1.66
        fluff=length*rng.uniform(.15,.35)
        twist=rng.uniform(-.16,.16)
        path=[]
        low=min(y0,215)
        for t in (0.,.34,.72,1.):
            a=x0+s*(cos(pitch+twist*t)*length*t/max(115,samples(y0)[0]))
            h=y0+length*t*sin(pitch+twist*t)
            d=fluff*(1.77*t-t*t*.77)-.9
            pos=shell(a,min(253,h))
            path.append(mm((pos[0]+d*sin(a),pos[1]+d*.004*y0,pos[2]+d*cos(a))))
        v=pigment(x,y,z,x0)
        shade=rng.uniform(.74,1.22)
        g.hair(path,(tint(v,.84*shade),tint(v,1.16*shade)),rng.uniform(.00036,.00068),'Mask · field lines')
    # The top of the skull is visible between the crown and the ear roots.
    # Scatter roots in azimuth and comb backward over the occipital ridge.
    for _ in range(round(4900*g.density)):
        a=rng.uniform(1.23,tau-1.23)
        y=rng.uniform(150,254)
        length=rng.uniform(14,47)
        drift=(1 if a<pi else -1)*rng.uniform(-.12,.24)
        fluff=rng.uniform(6,16)
        path=[]
        for t in (0,.31,.63,1):
            b=a+drift*t
            x,h,z=shell(b,y-t*length)
            r=t*fluff+5*sin(pi*t)-1
            path.append(mm((x+r*sin(b),h+r*.7,z+r*cos(b))))
        v=pigment(*shell(a,y),a)
        g.hair(path,(tint(v,.84),tint(v,rng.uniform(.95,1.27))),rng.uniform(.00033,.00068),'Cap · silk parting')
    # A fine layer flows continuously over the transition between the soft
    # orbital fur and the thick side locks. The ends part into narrow waves.
    for s in (-1,1):
        for _ in range(round(3670*g.density)):
            a=rng.uniform(.31,1.04)
            y=rng.uniform(-81,128)
            p,_,z=shell(s*a,y)
            x=abs(p)
            if x<96 or ((x-99)/60)**2+((y-34-.13*(x-99))/48)**2<1.08: continue
            length=rng.uniform(.21,.53)
            if rng.random()<.14: length*=1.25
            wave=rng.uniform(-9,9)+6*sin(y*.083+s)
            fall=length*(68+38*sin(y*.061)+.22*(x-157))
            loft=rng.uniform(19,49)+7*cos(y*.058)
            path=[]
            for u in (0,.29,.56,.8,1):
                b=a+length*u
                h=y-fall*u+wave*sin(pi*u)
                xx,_,zz=shell(b,h)
                d=loft*(1.72*u-.72*u*u)-1
                path.append(mm((s*(xx+d*sin(b)),h,zz+d*(cos(b)+.74))))
            v=pigment(p,y,z,a*s)
            h=y-.078*(x-110)+6*sin(.059*x+s)
            v=mix(v,WALNUT,.86*g2(h+13,0,19,1))
            v=mix(v,UMBER,.83*g2(h-49,0,10,1))
            v=mix(v,MAPLE,.71*g2(h-19,0,11,1))
            shade=rng.uniform(.8,1.15)
            g.hair(path,(tint(v,.85*shade),tint(v,1.16*shade)),rng.uniform(.00033,.00063),'Cheek · wisps')

def math_flow(p,y):
    # Between the eyes the grain turns toward the crown. From temple to
    # muzzle it bends horizontally, then opens into long downward fans.
    if y>33 and p<61: return 1.33-.5*ease(p/61)
    if p<56: return -.78
    return -.97+.92*ease((y+131)/116)+.76*ease((y-18)/127)-.76*ease((p-192)/56)

def tuft(g,title,path,w,d,normal,colors,n=7,hairs=51,solid=True):
    g.lock(title,list(map(mm,path)),mm(w),mm(d),normal,colors,n=n,hairs=hairs,solid=solid)

def veil(g,s,rng):
    """Split the mask into curved flowing strokes across the cheek.
    Each row describes the two corners of a lock and its arc. The first
    and last knots are tucked under the coat, except for the free wisps.
    """
    #     x   y     reach  drop   depth  curl  width  pigment
    marks=[
        (124,111,   237,  114,   57,   -2, 16,'4d3025','9b6035'),
        (119, 94,   265,   78,   57,   11, 18,'98542c','ecb067'),
        (143, 84,   282,   71,   60,    5, 15,'623821','aa703d'),
        (145, 73,   287,   50,   72,    6, 13,'261d1d','452b23'),
        (164, 61,   295,   25,   62,   15, 18,'935530','efad5d'),
        (156, 53,   281,   31,   74,   -1, 12,'5b3322','b47338'),
        (153, 39,   284,    6,   81,   12, 19,'3a2424','775033'),
        (136, 12,   301,  -16,   87,   25, 16,'855532','d49856'),
        (116,  0,   292,  -51,   98,    7, 20,'322224','58382b'),
        (106,-16,   307,  -72,   82,    4, 16,'37242a','644439'),
        (118,-19,   290,  -90,   91,    7, 13,'61402b','a36539'),
        (101,-39,   284, -102,   97,   11, 15,'46312b','a16236'),
        ( 98,-56,   277, -109,   95,  -17, 17,'b47640','ebad68'),
        (102,-74,   256, -156,  108,   16, 13,'85482d','d79455'),
        ( 68,-71,   267, -146,   93,   -8, 15,'a16b41','edbc82'),
        ( 73,-95,   247, -177,   65,    4, 19,'bc8f61','e5b784')]
    for i,(x,y,ex,ey,z,arch,w,root,tip) in enumerate(marks):
        for child in range(3):
            a=x+child*rng.uniform(-5,13)
            b=y+rng.uniform(-6,5)
            r=ex-rng.uniform(-13,14)-child*rng.uniform(-4,9)
            h=ey+rng.uniform(-18,10)
            end=z+rng.uniform(-11,11)
            d=skin(a,b)
            bow=arch+rng.uniform(-7,7)
            wave=rng.uniform(-9,9)
            # Draw the roots out through the face and curl them back
            # across the outer cheek. Keep the dark stripe unbroken
            # below the lower lid, even when the cheek is foreshortened.
            path=[]
            for t in (0,.2,.43,.66,.84,1):
                xx=a+(r-a)*t
                yy=b+(h-b)*t+bow*sin(pi*t)+wave*sin(tau*t)
                zz=d+(end-d)*t+30*sin(pi*t)-(18+13*(1-child*.5))*(1-t)**3
                zz+=child*1.85+1.27*wave*t
                path.append((s*xx,yy,zz))
            scale=(1,.51,.28)[child]
            rad=w*scale
            depth=(8,5,3)[child]
            shade=rng.uniform(.85,1.12)
            field=pigment(s*a,b,d,s*.61)
            colors=(mix(tint(rgb(root),shade),field,.5),tint(rgb(tip),shade))
            tuft(g,'Cheek · tortoiseshell',path,
                 [3,rad*.7,rad,rad*.87,rad*.5,0],
                 [2,depth*.81,depth,depth*.84,depth*.45,0],
                 (s*.58,.1,1),colors,6 if not child else 5,76 if not child else 34)

def ruff(g):
    rng=Random(811)
    # The mobile jaw clears this short fringe as her chin rises. These
    # curved locks belong to the skull and turn under the front of the neck.
    for i in range(-12,13):
        x=11*i
        a=abs(i)/12
        h=18*a
        w=rng.uniform(-20,20)
        d=56*a*a
        tuft(g,'Ruff · underjaw',[(x*.81,-111+h,137-d),(x,-141+h,139-d),
             (x-.28*w,-160+h,115-d),(x*1.14+w*.57,-178+h,87-d),
             (x*1.24+w,-193+h+rng.uniform(-9,4),59-d)],
             [9,21,24,13,0],[7,17,14,10,0],(.48*i/12,-.72,.66),
             ('dfb17e','f7d6a2') if i%3 else ('bc8755','ffe6bf'),7,83)
    # The invisible side of the head is groomed too. Feather rows overlap
    # down the occiput into the ruff, following the slope of the skull.
    for j in range(6):
        count=21+3*j
        for k in range(count):
            a=1.27+(tau-2.54)*(k+.42+rng.uniform(-.31,.31))/count
            y=225-j*53+rng.uniform(-12,10)
            root=shell(a,y)
            depth=rng.uniform(11,18)
            width=rng.uniform(21,36)
            length=rng.uniform(91,124)
            side=1 if sin(a)>0 else -1
            drift=rng.uniform(-.13,.08)-side*.08
            path=[]
            for t in (0,.28,.55,.78,1.):
                angle=a+drift*t+.08*sin(t*pi)
                x,v,z=shell(angle,y-length*t)
                d=depth*(-1+2.66*sin(t*1.84)) + (5 if j>2 else 0)
                path.append((x+d*sin(angle),v,z+d*cos(angle)))
            c=pigment(*root,a)
            tuft(g,'Nape · cascades',path,[width*.42,width,width*.79,width*.51,0],
                 [depth*.6,depth,depth*.82,depth*.46,0],(sin(a),.1,cos(a)),(tint(c,.81),tint(c,1.16)),6,58)
    # The cheek outline is a broad, soft oval broken by differently sized
    # flicks, never a single evenly spaced ring.
    bands=[
        (135,239, 86,  8,'583b2e','b6733b'),
        (111,272, 67, 16,'342527','5d3927'),
        ( 82,298, 51,  1,'73422b','e29a4b'),
        ( 54,302, 22, 16,'302324','76503a'),
        ( 24,319, -2, 22,'5a372b','b17444'),
        ( -9,313,-37, 14,'332323','5d402c'),
        (-38,327,-70,  1,'6b412e','d09454'),
        (-63,310,-100,-16,'3c2826','78503a'),
        (-83,294,-135,-18,'6e432b','d79a62'),
        (-101,276,-163,-24,'986441','f2c790'),
        (-124,237,-198,-23,'6c4331','b5855f'),
        (-140,203,-220,-17,'794d32','dea669')]
    for s in (-1,1):
        for j,(y,end,low,swing,c1,c2) in enumerate(bands):
            for k in range(3):
                a=1.04+.187*k+rng.uniform(-.1,.08)
                h=y+rng.uniform(-14,14)
                root=shell(s*a,h)
                z=70-k*44+rng.uniform(-16,16)
                ex=end+rng.uniform(-17,14)-abs(k-1)*9
                ey=low+rng.uniform(-25,22)-9
                xx=abs(root[0])
                path=[(root[0]*.91,h,root[2]-7),
                      (s*(xx*.72+ex*.28-10),h-12,.74*root[2]+.26*z+11),
                      (s*(xx*.43+ex*.57+1),h*.52+ey*.48-10,z+23),
                      (s*(.16*xx+.84*ex),ey*.75+h*.25-12,z+11),(s*ex,ey+swing*.46,z)]
                color0,color1=c1,c2
                if k==2 and j%2==1: color0,color1='492d26','8d5634'
                tuft(g,'Cheek · outer plumes',path,[10,27,29,14,0],[9,18,19,9,0],
                      (s*.7,.1,.79-k*.31),(color0,color1),7,81)
        veil(g,s,rng)
        for k in range(9):
            # Cream streamers sweep under the eyes, curl up at the outer tips.
            y=-50-k*8.8
            x=68+13*k
            dx=202+8*k-1.52*k*k
            for j in range(3):
                w=22-rng.uniform(0,8)
                x0=x+j*9
                y0=y-j*9
                a,b=s*min(x0,175),y0
                z0=skin(a,b)
                end=(s*(dx+29*j+rng.uniform(-13,14)),-116-10*k-7*j+rng.uniform(-14,11),117-22*j-1.1*k)
                x1,y1,z1=end
                path=[(a,b,z0-8),(.72*a+.28*x1,b-24,z0+5),(.42*a+.58*x1,.5*b+.5*y1-12,.48*z0+.52*z1+18),
                     (.2*a+.8*x1,y1+1,z1+12),end]
                tone=('c69357','ffda9d') if k<2 and j else ('ce9f69','f9dcad') if j==2 else ('dbb585','ffebc4')
                tuft(g,'Cheek · cream streamers',path,[6,w,w*.86,w*.5,0],[7,12,11,6,0],(s*.5,-.33,1),tone,7,77)
    # Short swept flame markings break up the brow and bridge. Their roots
    # are close to the skull, leaving room under the tiara and spectacles.
    for s in (-1,1):
        for j in range(13):
            x=j*12+3
            y=64+23*ease(x/70)+rng.uniform(-4,7)
            p=[]
            for t in (0,.3,.59,.82,1):
                xx=min(191,x+(18+15*sin(j))*t+12*t*t)
                yy=y+t*(103-44*(j/12))
                p.append(on(s*xx,yy,-9+6*sin(pi*t)+4*t))
            c=[('482c24','73422c'),('96572f','da8844'),('bd7137','f2b460'),
               ('663b28','965530'),('302324','603c2e')][(j+(1 if s<0 else 0))%5]
            # The solid forehead already carries the markings in Pigment.
            # Lay fine fibres over it without raising rows of blunt spikes.
            tuft(g,'Brow · flame markings',p,[4,13,13,8,0],[2,3,4,2,0],(s*.45,.5,1),c,6,72,solid=False)
