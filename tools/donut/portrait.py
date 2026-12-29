"""Donut's show face and mobile ear shells, shared by both wardrobes."""
from math import sin,cos,tau,pi
from random import Random
from groom import mix,rgb,tint
import peltface, gaze, muzzle
from peltface import mm,tuft
from muzzle import cord

def ear(g,s):
    g.part('earL' if s<0 else 'earR')
    # A shallow asymmetric auricle with a turned outer rim and salmon bowl.
    def earpoint(t,r,zoff=0):
        y=sin(t)
        b=cos(t)
        x=90*b*(1-.66*y)+35+48*y
        h=112*y+52
        z=34-31*y
        return (s*(35+(x-35)*r),48+(h-48)*r,z*r+25*(1-r)+zoff)
    vs,fs,cs=[],[],[]
    rings=[(.01,-31,'302023'),(.5,-34,'312329'),(.88,-20,'4b3028'),(1,0,'322020'),
           (.97,8,'503125'),(.90,14,'996349'),(.85,14,'e2a769'),(.80,10,'7a4334'),
           (.74,8,'d58571'),(.61,5,'b56554'),(.41,-2,'954b40'),(.2,-6,'693733'),(.01,-8,'623234')]
    n=36
    for j,(r,z,c) in enumerate(rings):
        for i in range(n):
            t=tau*i/n
            pt=earpoint(t,r,z)
            vs.append(mm(pt))
            cs.append(tint(rgb(c),1+.13*sin(t)))
            if j:
                a=(j-1)*n+i
                b=(j-1)*n+(i+1)%n
                f=(a,b,b+n,a+n)
                fs.append(f if s>0 else f[::-1])
    fs.extend([tuple(reversed(range(n))),tuple(range(len(vs)-n,len(vs)))])
    if s<0: fs[-2],fs[-1]=fs[-2][::-1],fs[-1][::-1]
    g.mesh('Ear | fluted shell',vs,fs,cs)
    # Pale inner ear fans, shorter caramel fur rolling over the outer rim.
    rng=Random(196+s)
    for i in range(24):
        t=-1.15+i*.116
        x,y,z=earpoint(t,.864,13)
        target=earpoint(t+.54,1.07,7)
        a,b,c=target
        dx=rng.uniform(4,22)*s
        dy=rng.uniform(-7,5)
        tuft(g,'Ear · rim fringe',[(x,y,z-9),(x+dx,y+5,z-1),(.42*x+.58*a+dx,.43*y+.57*b+dy,.41*z+.59*c),(a+dx,b+6+dy,c-14)],
             [4,9,7,0],[4,6,5,0],(s*.51,.28,1),('342323','382624' if i%3 else '995f3c'),6,47)
    for i in range(12):
        y=i*7.35+6
        c=74-y*.288
        x=89+10*sin(i*.18)
        dst=14+24*sin(i*.12)+rng.uniform(-12,13)
        tuft(g,'Ear · soft feathers',[(s*x,y,c-13),(s*(x-15),y+3,c-5),(s*(x-31),y+14,c+2),(s*dst,y+21+12*cos(i*4),c+8)],
             [2,6,3,0],[2,3,1.8,0],(.07*s,.6,1),('83513b','ffdea7' if i%2 else 'd79d68'),5,42)
    # A silky inner fan sweeps over the rolled edge of the ear shell.
    # Leave a triangle of translucent pink visible towards the tip.
    for _ in range(round(467*g.density)):
        a=rng.uniform(-.36,1.09)
        x,y,z=earpoint(a,rng.uniform(.72,.96),9)
        reach=rng.uniform(27,78)*(1-max(0,a-.38)*1.1)
        rise=rng.uniform(-6,23)-6*a
        curl=rng.uniform(-4,13)
        pts=[]
        for t in (0,.3,.68,1):
            pts.append(mm((x-s*reach*t,y+t*rise+curl*sin(pi*t),z+14*t+8*sin(pi*t))))
        g.hair(pts,(rng.choice(('845232','b67146','d09063')),rng.choice(('ffebc2','f1b97d','da9568'))),
               rng.uniform(.00021,.00042),'Ear · inner silk')
    for i in range(17):
        p=earpoint(1.28+i*.039,.94,1)
        x,y,z=p
        dx=s*rng.uniform(3,21)
        g.hair([mm(p),mm((x+dx*.38,y+14,z-5)),mm((x+dx,y+26+rng.uniform(-8,12),z-17))],
               ('241b21','523429'),.00084,'Ear · lynx tips')

def build(g):
    g.part('head')
    peltface.undercoat(g)
    peltface.ruff(g)
    gaze.build(g)
    muzzle.build(g)
    for s in (-1,1): ear(g,s)
