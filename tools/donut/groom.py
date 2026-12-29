"""Directional Persian fur. Every lock is an editable solid in the game mesh.
The overlapping guard coat and down are real tapered Curves in the studio.
"""
import sys, math
from math import sqrt, sin, cos, pi, tau
from mathutils import Vector
from pathlib import Path
from random import Random
from array import array
from collections import defaultdict
from functools import lru_cache

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'carl'))
from geometry import Geometry, rgb

def mix(a,b,t):
    return tuple(x+(y-x)*t for x,y in zip(a,b))

def tint(a,t):
    return tuple(min(1.,max(0.,x*t)) for x in a)

def color(v):
    return rgb(v) if isinstance(v,str) else tuple(v)

def pair(v):
    if isinstance(v,str) or len(v)==3:
        c=color(v)
        return tint(c,.86),tint(c,1.055)
    return color(v[0]),color(v[1])

def linear(x):
    return x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4

def xyz(p): return (p[0],-p[2],p[1])
def god(p): return (p[0],p[2],-p[1])

def ease(t):
    t=max(0.,min(1.,t))
    return t*t*(3.-2.*t)

def frames(path,out):
    """Parallel-transported local frame, with side x normal along the tuft."""
    frames=[]
    norm=Vector(out).normalized()
    for i,p in enumerate(path):
        a=(path[i]-path[i-1]).normalized() if i>0 else Vector()
        b=(path[i+1]-path[i]).normalized() if i+1<len(path) else Vector()
        t=(a+b).normalized()
        if t.length<1.e-4: t=(a if a.length>0 else b)
        if t.length<1.e-4: raise ValueError('Repeated key in fur guide')
        if frames:
            norm=frames[-1][2].rotation_difference(t) @ frames[-1][1]
        side=norm.cross(t).normalized()
        if side.length<1.e-6: side=t.orthogonal().normalized()
        norm=t.cross(side).normalized()
        frames.append((side,norm,t))
    return frames

class Strands:
    def __init__(self):
        self.sizes=array('i')
        self.co=array('f')
        self.roots=array('f')
        self.tips=array('f')
        self.radius=array('f')

    def add(self,path,base,tip,radius):
        if len(path)<2 or radius<=0: return
        self.sizes.append(len(path))
        self.roots.extend([linear(x) for x in base]+[1.])
        self.tips.extend([linear(x) for x in tip]+[1.])
        for i,p in enumerate(path):
            self.co.extend(xyz(p))
            t=i/(len(path)-1)
            self.radius.append(radius*(.065+.935*(1-t**1.86)))

class Groom(Geometry):
    def __init__(self,joints,density):
        super().__init__(joints)
        self.hairs=defaultdict(Strands)
        self.density=density
        self._locks=defaultdict(int)
        self._seeds={key: 104729+idx*9421 for idx,key in enumerate(joints)}

    def hair(self,points,color,radius=.00065,label='Wisps'):
        if self.density<=0: return
        root,tip=pair(color)
        self.hairs[self.active,label].add(points,root,tip,radius)

    def lock(self,name,points,widths,depths,out,color,n=7,hairs=36,solid=True):
        path=list(map(Vector,points))
        normals=frames(path,out)
        if isinstance(widths,(int,float)): widths=[widths]*len(points)
        if isinstance(depths,(int,float)): depths=[depths]*len(points)
        assert len(widths)==len(depths)==len(path),name
        verts,faces,cols=[],[],[]
        base,tip=pair(color)
        count=len(path)
        for j,(p,(u,v,t)) in enumerate(zip(path,normals)):
            w,d=max(.00007,widths[j]),max(.000055,depths[j])
            along=j/(count-1)
            pigment=mix(base,tip,along**.84)
            for i in range(n):
                angle=tau*i/n
                x=sin(angle)
                z=cos(angle)
                # The ridge catches the light, the tucked side stays in shade.
                verts.append(tuple(p+u*(x*w)+v*(z*d*(1-.08*abs(x)))))
                cols.append(tint(pigment,.926+.097*z+.028*cos(angle*3+.54*j)))
                if j>0:
                    a=(j-1)*n+i
                    b=(j-1)*n+(i+1)%n
                    faces.append((a,a+n,b+n,b))
        faces.extend([tuple(range(n)),tuple(reversed(range(len(verts)-n,len(verts))))])
        if solid:
            self.mesh('Fur | '+name,verts,faces,cols)
        k=self._locks[self.active]
        self._locks[self.active]+=1
        if self.density<=0 or hairs<=0: return
        rng=Random(self._seeds[self.active]+k*7907)
        width=max(widths)
        end=normals[-1][2]
        strands=self.hairs[self.active,'Guard hairs']
        for f in range(round(hairs*self.density)):
            a=rng.uniform(-1.63,1.63)
            swing=rng.uniform(-.42,.42)
            dist=rng.uniform(.94,1.15)
            amp=rng.uniform(.6,1.6)
            ext=width*rng.uniform(.04,.59)
            splay=rng.uniform(-.30,.30)
            loose=rng.random()<.102
            if loose:
                ext*=1.93
                splay*=1.95
            bend_phase=rng.uniform(-2.1,2.1)
            wispy=rng.uniform(.28,1.33) if loose else rng.uniform(.04,.46)
            points=[]
            for j,(p,(u,v,t)) in enumerate(zip(path,normals)):
                h=j/(count-1)
                y=a+swing*(h-.5)
                w=widths[j]
                d=depths[j]
                drift=rng.uniform(-.021,.021)*width
                bend=.0027*amp*sin(pi*h)
                # Hair within a lock shares its direction. Only the long
                # loose fibres arc well clear of the clumped undercoat.
                wave=wispy*width*(.3*sin(pi*h)+.13*sin(tau*h+bend_phase)*h)
                x=dist*w*sin(y)+width*splay*h*h+drift+wave*sin(bend_phase)
                z=dist*d*cos(y)+bend+.0043*amp*h*h+wave
                points.append(p+u*x+v*z+end*(ext*h**3))
            shade=rng.uniform(.84,1.13)
            if rng.random()<.09: shade*=1.15
            r=rng.uniform(.00032,.00067)*(.73 if loose else 1)
            strands.add(points,tint(base,shade*.88),tint(tip,shade*1.08),r)
