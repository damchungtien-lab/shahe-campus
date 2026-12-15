"""Offline mesh kitchen. Right-handed Y-up metres. Author faces CCW, store Godot CW.
Surface arrays are SoA to load straight into Packed*Array without per-vertex loops.
"""
from collections import defaultdict
from pathlib import Path
from math import *
from functools import lru_cache
import struct, zlib, json, time
import numpy as np
import shapely as shp
import random
from shapely.geometry import Polygon, LineString, Point, box
from shapely.geometry.polygon import orient
from surfaces import LAYERS

STONE=5; WALL=6; BRICK=7; ROAD=2; LAWN=1; PAVE=3; SQUARE=4; BARK=10
SOLID=-1; METAL=-2; PAINT=-3; LIGHT=-4; NIGHT=-5; DARKMETAL=-6
GLASS=1; WATER=2; LABEL=3; FLORA=4
def add(a,b):return (a[0]+b[0],a[1]+b[1],a[2]+b[2])
def sub(a,b):return (a[0]-b[0],a[1]-b[1],a[2]-b[2])
def mul(a,t):return (a[0]*t,a[1]*t,a[2]*t)
def dot(a,b):return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
def cross(a,b):return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def length(a):return sqrt(dot(a,a))
def unit(a):return mul(a,1/max(1e-9,length(a)))
Y=(0.,1.,0.);X=(1.,0.,0.);Z=(0.,0.,1.)
def vec(x,z,y=0):return (x,y,z)
def xz(v):return (v[0],v[2])
def yrot(a,p):
    c,s=cos(a),sin(a)
    return (c*p[0]+s*p[2],p[1],-s*p[0]+c*p[2])
@lru_cache(None)
def tint(color):
    if isinstance(color,str):return tuple(int(color[i:i+2],16)/255. for i in (0,2,4))+(1.,)
    if isinstance(color,(float,int)):return (float(color),)*3+(1.,)
    return tuple(color) if len(color)==4 else tuple(color)+(1.,)
def shade(c,k):
    r,g,b,a=tint(c);return min(1,r*k),min(1,g*k),min(1,b*k),a
def lin(a,b,t):return a+(b-a)*t
def seq(a,b,step):
    n=max(1,round(abs(b-a)/step))
    return [lin(a,b,i/n) for i in range(n+1)]
def pair(q):return zip(q,q[1:])
def rect(x,z,w,d):return box(x-w/2,z-d/2,x+w/2,z+d/2)
def poly_iter(p):
    if p.is_empty:return
    if p.geom_type=='Polygon':yield p
    elif hasattr(p,'geoms'):
        for g in p.geoms:yield from poly_iter(g)

class Batch:
    __slots__=('p','n','uv','params','col','idx')
    def __init__(self):
        self.p=[];self.n=[];self.uv=[];self.params=[];self.col=[];self.idx=[]
    def face(self,points,n,uv,par,c,ns=None,colors=None):
        start=len(self.p);count=len(points)
        self.p.extend(points)
        self.n.extend(ns if ns is not None else [n]*count)
        self.params.extend([par]*count)
        self.uv.extend(uv)
        self.col.extend(colors if colors is not None else [c]*count)
        for i in range(1,count-1):self.idx.extend((start,start+i+1,start+i))
    def dump(self,f):
        f.write(struct.pack('<II',len(self.p),len(self.idx)))
        for a in (self.p,self.n,self.uv,self.params,self.col):f.write(np.array(a,dtype='<f4').tobytes())
        f.write(np.array(self.idx,dtype='<i4').tobytes())

def publish(temporary, dest):
    # A running Windows build may keep the streaming archive open.
    # Identical content needs no file replacement or resource reimport.
    if dest.exists() and temporary.stat().st_size==dest.stat().st_size:
        import filecmp
        if filecmp.cmp(temporary,dest,shallow=False):
            temporary.unlink()
            return
    # On Windows a concurrent resource scan can hold a short-lived read lock.
    for delay in (.12,.24,.48,.96,1.5,2.9,4.):
        try:
            temporary.replace(dest)
            return
        except OSError:
            time.sleep(delay)
    temporary.replace(dest)

class Mesh:
    def __init__(self,cell=88):
        self.groups=defaultdict(Batch);self.cell=cell;self.limit=0;self.surf=0
        self.colliders=[];self.ramps=[];self.lights=[];self.signs=[];self.extras={}
        self.scale=1.;self.offset=(0,0,0);self.rot=0
    def clear_xf(self):
        self.offset=(0,0,0);self.rot=0;self.scale=1.
    def transform(self,pos,rot=0,scale=1.):
        self.offset=pos;self.rot=rot;self.scale=scale
    def world(self,p):
        if self.rot==0 and self.offset==(0,0,0) and self.scale==1.:return p
        return add(self.offset,mul(yrot(self.rot,p),self.scale))
    def bucket(self,pt,kind):
        if self.cell==0:return self.groups[(kind,self.limit,0,0)]
        return self.groups[(kind,self.limit,int(floor(pt[0]/self.cell)),int(floor(pt[2]/self.cell)))]
    def face(self,pts,tex=SOLID,col=1,uv=None,param=0,kind=None,ns=None,colors=None):
        if self.offset!=(0,0,0) or self.rot or self.scale!=1.:
            pts=[self.world(p) for p in pts]
            if ns is not None:ns=[yrot(self.rot,n) for n in ns]
        if kind is None:kind=self.surf
        pa=pts[0];u=sub(pts[1],pa);v=sub(pts[-1],pa)
        norm=unit(cross(u,v))
        if norm==(0.,0.,0.):return
        if uv is None:
            scale=1.0/LAYERS[tex][1] if tex>=0 and kind==0 else 1.
            if abs(norm[1])>.999 and kind==0:
                uv=[(q[0]*scale,q[2]*scale) for q in pts]
            else:
                right=unit(cross(Y,norm)) if abs(norm[1])<.01 else unit(u);down=unit(cross(right,norm))
                uv=[(dot(q,right)*scale,dot(q,down)*scale) for q in pts]
        self.bucket(pa,kind).face(pts,norm,uv,(tex,param),tint(col),ns,colors)
    def quad(self,org,u,v,*a,**kw):
        e=add(org,u);self.face([org,e,add(e,v),add(org,v)],*a,**kw)
    def sheet(self,x,z,w,d,y,tex=PAVE,col=1,**kw):
        self.quad((x-w*.5,y,z+d*.5),(w,0,0),(0,0,-d),tex,col,**kw)
    def flat(self,poly,y,tex=PAVE,col=1,reverse=False,**kw):
        if poly.is_empty:return
        for part in poly_iter(poly if poly.is_valid else shp.make_valid(poly)):
            if part.area<.00001:continue
            for tri in shp.constrained_delaunay_triangles(part).geoms:
                pts=list(tri.exterior.coords)[:3]
                if tri.exterior.is_ccw!=reverse:pts.reverse()
                self.face([(x,y,z) for x,z in pts],tex,col,**kw)
    def sides(self,p,low,high,tex,col=1):
        for q in poly_iter(p):
            q=orient(q,sign=1.)
            for line in [q.exterior,*q.interiors]:
                for (x,z),(xx,zz) in pair(list(line.coords)):
                    self.quad((xx,low,zz),(x-xx,0,z-zz),(0,high-low,0),tex,col)
    def oriented(self,center,x,y,z,tex=SOLID,col=1,bottom=True,**kw):
        for a,b,c in [(x,y,z),(z,y,mul(x,-1)),(z,x,y)]:
            base=sub(center,mul(add(a,b),.5))
            self.quad(add(base,mul(c,.5)),a,b,tex,col,**kw)
            if bottom or c is not y:self.quad(sub(base,mul(c,.5)),b,a,tex,col,**kw)
    def box(self,x,y,z,w,h,d,tex=SOLID,col=1,yaw=0,hit=False,bottom=True,**kw):
        ax=(w*cos(yaw),0,-w*sin(yaw)); az=(d*sin(yaw),0,d*cos(yaw))
        self.oriented((x,y,z),ax,(0,h,0),az,tex,col,bottom,**kw)
        if hit:self.hit(x,y,z,w,h,d,yaw)
    def hit(self,x,y,z,w,h,d,yaw=0):
        self.colliders.append([*self.world((x,y,z)),w*self.scale,h*self.scale,d*self.scale,yaw+self.rot])
    def bar(self,a,b,w,h,tex=SOLID,col=1,**kw):
        u=sub(b,a);z=unit(cross(u,Y)) if abs(unit(u)[1])<.995 else Z
        self.oriented(mul(add(a,b),.5),u,mul(unit(cross(z,u)),h),mul(z,w),tex,col,**kw)
    def path(self,x1,z1,x2,z2,width,y,tex=PAVE,col=1,**kw):
        U=(x2-x1,0,z2-z1); V=mul(unit(cross(Y,U)),width)
        self.quad(sub((x1,y,z1),mul(V,.5)),U,V,tex,col,**kw)
    def pipe(self,a,b,r,tex=SOLID,col=1,n=10,rb=None,cap=True,**kw):
        if rb is None:rb=r
        axis=sub(b,a);l=length(axis)
        if l<.00001:return
        u=unit(axis);v=unit(cross(u,Y if abs(u[1])<.95 else Z));w=cross(u,v)
        vs=[add(mul(v,cos(t*tau/n)),mul(w,sin(t*tau/n))) for t in range(n)]
        r0=[add(a,mul(q,r)) for q in vs];r1=[add(b,mul(q,rb)) for q in vs]
        norms=[unit(add(q,mul(u,(r-rb)/l))) for q in vs]
        s=1./LAYERS[tex][1] if tex>=0 and self.surf==0 else 1
        for i in range(n):
            j=(i+1)%n;x0=r*tau*i/n*s;x1=r*tau*(i+1)/n*s
            self.face([r0[i],r0[j],r1[j],r1[i]],tex,col,[(x0,l*s),(x1,l*s),(x1,0),(x0,0)],ns=[norms[i],norms[j],norms[j],norms[i]],**kw)
        if cap:
            self.face(list(reversed(r0)),tex,col,**kw)
            self.face(r1,tex,col,**kw)
    def ball(self,c,d,tex=SOLID,col=1,n=10,m=7,**kw):
        prev=None
        for j in range(m+1):
            b=pi*((max(.001,min(m-.001,j))/m)-.5)
            norms=[(sin(tau*i/n)*cos(b),sin(b),cos(tau*i/n)*cos(b)) for i in range(n)]
            pts=[add(c,(q[0]*d[0],q[1]*d[1],q[2]*d[2])) for q in norms]
            if prev:
                pp,pn=prev
                for i in range(n):
                    ii=(i+1)%n
                    self.face([pp[i],pp[ii],pts[ii],pts[i]],tex,col,ns=[pn[i],pn[ii],norms[ii],norms[i]],**kw)
            prev=pts,norms
    def ring(self,c,normal,r,thick,tex=METAL,col=1,n=32,m=6):
        nrm=unit(normal);u=unit(cross(nrm,Y if abs(nrm[1])<.9 else Z));v=cross(nrm,u)
        prev=None
        for i in range(n+1):
            a=tau*i/n;ax=add(mul(u,cos(a)),mul(v,sin(a)));center=add(c,mul(ax,r))
            norms=[add(mul(ax,cos(tau*j/m)),mul(nrm,sin(tau*j/m))) for j in range(m)]
            pts=[add(center,mul(p,thick)) for p in norms]
            if prev:
                pp,pn=prev
                for j in range(m):
                    jj=(j+1)%m
                    self.face([pp[j],pts[j],pts[jj],pp[jj]],tex,col,ns=[pn[j],norms[j],norms[jj],pn[jj]])
            prev=pts,norms
    def label(self,pos,text,size=.38,yaw=0,color='f5f0df',lit=False):
        self.signs.append([*self.world(pos),text,size*self.scale,yaw+self.rot,color,lit])
    def dump(self,path):
        path=Path(path);path.parent.mkdir(parents=True,exist_ok=True)
        tri_count=sum(len(b.idx)//3 for b in self.groups.values())
        print(path,len(self.groups),'batches',tri_count,'triangles',len(self.colliders),'colliders')
        pending=path.with_suffix(path.suffix+'.tmp')
        with pending.open('wb') as f:
            f.write(struct.pack('<4sI',b'SH02',len(self.groups)))
            for (kind,limit,cx,cz),group in self.groups.items():
                f.write(struct.pack('<IIii',kind,limit,cx,cz))
                group.dump(f)
        publish(pending,path)
        print(round(path.stat().st_size/2**20,1),'MiB')
    def meta(self,path):
        path=Path(path)
        pending=path.with_suffix(path.suffix+'.tmp')
        pending.write_text(json.dumps(dict(hit=self.colliders,ramps=self.ramps,lights=self.lights,signs=self.signs,**self.extras),ensure_ascii=False,separators=(',',':'),default=float),encoding='utf8')
        publish(pending,path)
