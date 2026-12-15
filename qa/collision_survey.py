"""Check for unsupported wall shapes against ground-level rendered triangles.
Includes streamed ground-floor walls, structural meshes and scattered props.
This is a triage report. Moving bodies and collision layers still need play tests.
"""
from pathlib import Path
import numpy as np,cv2,json,struct,math
import zlib,io
from functools import lru_cache
import sys
root=Path('game/world')
SCALE=6
AREA=544
N=SCALE*AREA*2
LOW,HIGH=.21,1.92
@lru_cache(maxsize=None)
def read(path):
    triangles=[]
    with path.open('rb') as f:
        magic,batches=struct.unpack('<4sI',f.read(8))
        assert magic==b'SH02'
        for i in range(batches):
            kind,limit,bx,bz,n,k=struct.unpack('<IIiiII',f.read(24))
            p=np.fromfile(f,'<f4',n*3).reshape(n,3)
            f.seek(n*44,1)
            faces=np.fromfile(f,'<i4',k).reshape(-1,3)
            if kind==2:continue
            v=p[faces]
            if path.name=='campus.bin':v=v[(v[:,:,1].min(1)<=HIGH)&(v[:,:,1].max(1)>=LOW)]
            triangles.append(v)
    return np.concatenate(triangles) if triangles else np.empty((0,3,3))

def run():
    data=json.loads((root/'campus.json').read_text(encoding='utf8'))
    ink=np.full((N,N),255,np.uint8)
    def stamp(tri):
        tri=tri[(tri[:,:,1].min(1)<=HIGH)&(tri[:,:,1].max(1)>=LOW)]
        xy=np.rint((tri[:,:,[0,2]]+AREA)*SCALE).astype(np.int32)
        for t in xy:cv2.fillConvexPoly(ink,t,0)
    stamp(read(root/'campus.bin'))
    # A shared wall may be entirely behind the GLB-like room stream and
    # have no triangles in the exterior level. Include actual streamed
    # geometry, with the per-wing orientation used by the game.
    with (root/'wings.bin').open('rb') as f:
        assert f.read(4)==b'WW04'
        for house in data['houses']:
            x,y,z,a=house['pose']
            if y>HIGH:continue
            ofs,compressed,size=house['streams'][0]
            f.seek(ofs)
            raw=zlib.decompress(f.read(compressed))
            assert len(raw)==size
            stream=io.BytesIO(raw)
            u32=lambda:struct.unpack('<I',stream.read(4))[0]
            stream.seek(u32(),1)
            c,s=math.cos(a),math.sin(a)
            tr=np.array([[c,0,-s],[0,1,0],[s,0,c]])
            for i in range(u32()):
                kind,n,k=u32(),u32(),u32()
                points=np.frombuffer(stream.read(12*n),'<f4').reshape(-1,3)
                stream.seek(n*44,1)
                faces=np.frombuffer(stream.read(k*4),'<i4').reshape(-1,3)
                stamp((points@tr+[x,y,z])[faces])
    for model,x,y,z,a,s,*_ in data['props']+data['decor']:
        if y>HIGH or y<-2.:continue
        path=root/f'models/{model}.bin'
        if not path.exists():continue
        c,d=math.cos(a),math.sin(a)
        tr=np.array([[c,0,-d],[0,1,0],[d,0,c]])*s
        stamp(read(path)@tr+[x,y,z])
    dist=cv2.distanceTransform(ink,cv2.DIST_L2,5)/SCALE
    bad=[]
    skip={h['collider'] for h in data['houses']}|set(range(*data['shore_range']))
    for i,row in enumerate(data['hit']+data['indoor_hits']):
        x,y,z,w,h,d,yaw=row
        if i in skip or y-h/2>HIGH or y+h/2<LOW or max(w,d)>220. or max(w,d)<.5:continue
        c,s=math.cos(yaw),math.sin(yaw)
        for sign in [-1,1]:
            for axis in [0,1]:
                length=[w,d][axis]
                if length<.5:continue
                t=np.linspace(-length/2,length/2,max(2,math.ceil(length/.29)))
                a,b=(t,sign*d/2) if axis==0 else (sign*w/2,t)
                px,pz=x+c*a+s*b,z-s*a+c*b
                ix=np.rint((px+AREA)*SCALE).astype(int)
                iz=np.rint((pz+AREA)*SCALE).astype(int)
                keep=(ix>=0)&(iz>=0)&(ix<N)&(iz<N)
                if not np.any(keep):continue
                error=dist[iz[keep],ix[keep]]
                unsupported=np.mean(error>.58)*length
                if unsupported>1.1:
                    bad.append((round(float(unsupported),2),i,round(float(error.max()),2),[round(v,2) for v in row]))
    worst={}
    for b in sorted(bad,reverse=True):worst.setdefault(b[1],b)
    print('static boxes:',len(data['hit'])+len(data['indoor_hits']),'candidates:',len(worst))
    for b in list(worst.values())[:24]:print(b)
    out=Path(sys.argv[1] if len(sys.argv)>1 else '.cache/wall-survey.json')
    out.parent.mkdir(parents=True,exist_ok=True)
    out.write_text(json.dumps(list(worst.values()),indent=1))
if __name__=='__main__':run()

