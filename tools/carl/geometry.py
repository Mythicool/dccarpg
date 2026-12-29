"""Build joint-local surfaces in Godot space. Only the studio changes basis."""
from collections import defaultdict
from math import sin, cos, tau, pi
from mathutils import Vector
from functools import lru_cache
import struct

@lru_cache(maxsize=None)
def rgb(code):
    return tuple(x / 255 for x in bytes.fromhex(code.lstrip('#')))

class Geometry:
    def __init__(self, joints):
        self.joints = joints
        self.layers = defaultdict(list)
        self.active = None

    def part(self, key):
        assert key in self.joints, key
        self.active = key

    def mesh(self, name, verts, faces, color, metal=0, glow=0, smooth=True):
        if not verts or not faces:
            raise ValueError(name)
        colors = [rgb(color)] * len(verts) if isinstance(color, str) else color
        assert len(colors) == len(verts), name
        self.layers[self.active].append((name, verts, faces, colors, metal, glow, smooth))

    def loft(self, name, rows, color, n=24, metal=0, glow=0, smooth=True):
        verts, faces = [], []
        for j,row in enumerate(rows):
            y,w,d,z,x = (list(row)+[0,0])[:5]
            for i in range(n):
                a = i*tau/n
                verts.append((x+w*sin(a),y,z+d*cos(a)))
                if j:
                    p = (j-1)*n+i
                    q = (j-1)*n+(i+1)%n
                    faces.append((p,q,q+n,p+n))
        faces.append(tuple(reversed(range(n))))
        faces.append(tuple(range(len(verts)-n, len(verts))))
        self.mesh(name,verts,faces,color,metal,glow,smooth)

    def orb(self, name, center, radii, color, n=12, metal=0, glow=0, smooth=True):
        cx,cy,cz = center
        x,y,z = radii
        rings = max(4,n//2)
        verts,faces = [(cx,cy-y,cz)], []
        for j in range(1,rings):
            b = pi*(j/rings-.5)
            for i in range(n):
                a=i*tau/n
                verts.append((cx+x*cos(b)*sin(a),cy+y*sin(b),cz+z*cos(b)*cos(a)))
                p=1+(j-1)*n+i
                q=1+(j-1)*n+(i+1)%n
                if j>1:
                    faces.append((p-n,q-n,q,p))
                else:
                    faces.append((0,q,p))
                if j==rings-1:
                    faces.append((p,q,1+n*(rings-1)))
        verts.append((cx,cy+y,cz))
        self.mesh(name,verts,faces,color,metal,glow,smooth)

    def tube(self, name, points, radii, color, n=8, metal=0, glow=0, smooth=True, closed=False):
        path=[Vector(x) for x in points]
        if isinstance(radii,(int,float)): radii=[radii]*len(path)
        if closed and (path[0]-path[-1]).length<1e-7:
            path.pop()
        verts,faces=[],[]
        last = len(path)-1
        for j,pt in enumerate(path):
            start = path[j-1] if j or closed else pt
            end = path[(j+1)%len(path)] if j<last or closed else pt
            v = ((pt-start).normalized()+(end-pt).normalized()).normalized()
            if v.length<.01: v=(pt-start).normalized()
            if not j: u=v.orthogonal().normalized()
            w=v.cross(u).normalized()
            u=w.cross(v)
            for i in range(n):
                a=i*tau/n
                verts.append(tuple(pt+max(.000012,radii[j])*(cos(a)*u+sin(a)*w)))
                if j or closed:
                    p=((j-1)%len(path))*n+i
                    q=((j-1)%len(path))*n+(i+1)%n
                    faces.append((p,q,j*n+(i+1)%n,j*n+i))
        if not closed:
            faces.append(tuple(reversed(range(n))))
            faces.append(tuple(range(len(verts)-n, len(verts))))
        self.mesh(name,verts,faces,color,metal,glow,smooth)

    def stock(self, binary):
        # Stock meshes carry a deliberately different shade per triangle.
        with open(binary,'rb') as f:
            for key,j in self.joints.items():
                n=j['points']
                if key in self.layers or not n:
                    f.seek(n*36,1)
                    continue
                self.part(key)
                v = list(struct.iter_unpack('<3f',f.read(n*12)))
                c = [x[:3] for x in struct.iter_unpack('<4f',f.read(n*16))]
                props = list(struct.iter_unpack('<2f',f.read(n*8)))
                buckets = defaultdict(list)
                for i in range(0,n,3):
                    buckets[tuple(round(x,2) for x in props[i])].append((i,i+2,i+1))
                for (metal,glow),fs in buckets.items():
                    idx = [i for face in fs for i in face]
                    self.mesh(key,[v[i] for i in idx],[(i,i+1,i+2) for i in range(0,len(idx),3)],
                              [c[i] for i in idx],metal,glow,False)
