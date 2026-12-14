"""Build a compact secondary-ray scene from the actual campus triangles.
Vertices are expanded so gl_PrimitiveID indexes an aligned normal / albedo table.
Foliage uses a second, coarse structure only visible to long reflection rays.
"""
from pathlib import Path
import json,struct
import numpy as np
from surfaces import LAYERS
from math import sin,cos,tau
WORLD=Path('game/world')
def extract(path):
    with path.open('rb') as f:
        assert f.read(4)==b'SH02'
        count=struct.unpack('<I',f.read(4))[0]
        for i in range(count):
            kind,lim,_,_,v,it=struct.unpack('<IIiiII',f.read(24))
            if kind not in (0,1,4) or (kind==4 and path.name=='campus.bin'):
                f.seek(56*v+4*it,1);continue
            pos=np.fromfile(f,'<f4',v*3).reshape(v,3)
            normal=np.fromfile(f,'<f4',v*3).reshape(v,3)
            f.seek(v*8,1)
            flags=np.fromfile(f,'<f4',v*2).reshape(v,2)
            col=np.fromfile(f,'<f4',v*4).reshape(v,4)
            faces=np.fromfile(f,'<i4',it).reshape(-1,3)
            tri=pos[faces]
            n=normal[faces[:,0]]
            a=col[faces[:,0],:3].copy()
            ids=np.int32(flags[faces[:,0],0])
            typ=np.zeros(len(ids),dtype=np.uint8)
            if kind==0:
                for j,(_,s,avg) in enumerate(LAYERS):a[ids==j]*=np.array(avg)/255.
                for k in [-4,-5]:typ[ids==k]=2
                typ[ids==-2]=4
            elif kind==4:
                typ[:]=64+2*ids+np.arange(len(ids))%2
                a*=np.array([.49,.55,.45])
            else:
                a*=np.array([.63,.75,.82])
                typ[:]=1
            area=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1)
            use=(area>.009)&(np.max(tri[:,:,1],axis=1)>=-.01)&(ids!=-8)&(ids!=-14)
            yield tri[use],n[use],a[use],typ[use]
def pack(tri,n,a,typ):
    q1=np.zeros((len(n),4),np.uint8);q2=q1.copy()
    q1[:,:3]=np.uint8(np.clip(np.rint(a*255),0,255))
    q1[:,3]=typ
    q2[:,:3]=np.uint8(np.clip(np.rint(n*127.5+127.5),0,255))
    return tri.astype('<f4').tobytes(),np.hstack((q1,q2)).tobytes()
def build():
    data=json.loads((WORLD/'campus.json').read_text(encoding='utf8'))
    vert=[];attributes=[]
    for row in extract(WORLD/'campus.bin'):
        v,c=pack(*row);vert.append(v);attributes.append(c)
    models={}
    for name,x,y,z,r,s in data['props']:
        if not name in ['bouquet','avenue','park_lamp','bench','notice','bins']:continue
        if not name in models:models[name]=list(extract(WORLD/'models'/(name+'.bin')))
        mat=np.asarray([[cos(r),0,-sin(r)],[0,1,0],[sin(r),0,cos(r)]])
        for tri,n,a,typ in models[name]:
            v,c=pack((tri*s)@mat+(x,y,z),n@mat,a,typ)
            vert.append(v);attributes.append(c)
    geometry=[(b''.join(vert),b''.join(attributes))]
    for k in range(12):
        raw=[pack(*row) for row in extract(WORLD/'flora'/f't{k//2}_{k%2}_1.bin')]
        geometry.append(tuple(b''.join(item[key] for item in raw) for key in [0,1]))
    sections=len(geometry)
    with (WORLD/'tracing.bin').open('wb') as f:
        f.write(struct.pack('<4sI',b'RTX2',sections))
        for v,a in geometry:
            assert len(v)//36==len(a)//8
            f.write(struct.pack('<I',len(v)//36))
        for v,a in geometry:f.write(v)
        for v,a in geometry:f.write(a)
    print('Vulkan ray scene',len(geometry[0][0])//36,'campus triangles +',sections-1,'actual mid-level tree meshes')
    print('Effective triangles',len(geometry[0][0])//36+sum(len(geometry[int(row[2])+1][0])//36 for row in data['trees']))
if __name__=='__main__':build()
