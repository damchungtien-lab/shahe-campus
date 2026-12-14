"""Bake surface IDs directly from horizontal triangles. Four texels/metre.
The CPU-only atlas is a raw Godot DEFLATE stream. No texture sampling,
colour conversion or height guesses are needed when a shoe hits the ground.
"""
from pathlib import Path
import struct,zlib
import cv2,numpy as np

# Matches the names in scripts/shoes.gd. Ignore paint and shadow decals.
TO_ID={1:1,13:1,14:2,18:2,2:3,12:4,3:5,4:5,5:5,6:5,8:5,9:5,15:5,17:5,-18:5,
       11:6,-25:6,-7:4,-21:7}
SIZE=4352
def build():
    triangles=[]
    kinds=[]
    with Path('game/world/campus.bin').open('rb') as f:
        magic,count=struct.unpack('<4sI',f.read(8))
        assert magic==b'SH02'
        for _ in range(count):
            kind,limit,bx,bz,n,num=struct.unpack('<IIiiII',f.read(24))
            def field(k):return np.fromfile(f,'<f4',n*k).reshape(n,k)
            pos=field(3)
            normal=field(3)
            field(2)
            tex=field(2)
            field(4)
            idx=np.fromfile(f,'<i4',num).reshape(-1,3)
            if kind!=0:continue
            base=idx[:,0]
            keep=(normal[base,1]>.98)&(pos[base,1]>=-.012)&(pos[base,1]<.327)
            keep&=np.isin(tex[base,0],list(TO_ID))
            triangles.append(pos[idx[keep]])
            kinds.append(tex[base[keep],0].astype(int))
    tri=np.concatenate(triangles)
    materials=np.concatenate(kinds)
    ids=np.full((SIZE,SIZE),1,np.uint8)
    grid=np.rint(tri[:,:,[0,2]]*4+SIZE*.5).astype(np.int32)
    for i in np.argsort(tri[:,0,1],kind='stable'):
        cv2.fillConvexPoly(ids,grid[i],TO_ID[materials[i]])
    # The athletics infield uses green cutting strips over artificial turf.
    from sports import track_point
    ends=[tuple(round(v*4+SIZE*.5) for v in track_point(0,z)) for z in [-42.195,42.195]]
    cv2.line(ids,*ends,1,round(73*4))
    data=zlib.compress(ids.tobytes(),9)
    Path('game/world/shoes.bin').write_bytes(data)
    print('Contact map',len(tri),'triangles,',len(data),'bytes',np.bincount(ids.ravel()))
if __name__=='__main__':build()

