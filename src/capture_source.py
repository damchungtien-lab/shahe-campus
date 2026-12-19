"""Read a small, explicitly selected set of CMU motion capture sessions.

Sources are motion numbers from the CMU Graphics Lab. Cache files are data
only. Verify them before parsing, including on an offline rebuild.
"""
from pathlib import Path
import hashlib
import re
import numpy as np
from scipy.spatial.transform import Rotation

ROOT=Path(__file__).resolve().parents[1]
CACHE=ROOT/'.cache'/'mocap'
DIGESTS={
    "07.asf": "c29414591d76a34885bff0b04a2666bf9659f869751a2549591c55277cf95b04",
    "07_01.amc": "3ca8e8b834481c97c32e9dd555f8c9023e33b6c52d93c9d556c83570204bf3f2",
    "09.asf": "be10dbce393fd60a2d322410032d618757afcc5bb2f7a508d887c5b0213f1897",
    "09_01.amc": "02c94e8c2d4d2ff05f9a784f06403700c2c9d7caedd9bd92b50284d1a05f2bee",
    "140.asf": "13d3c7488671d3902c0ea7faa672e1c79465c034c050de88668ace164e519a37",
    "140_01.amc": "35f699e9f25acc67fc0aac2779f2031c53107345d776dfbd514b0e7f65e55cc6",
    "140_09.amc": "61bda1bd7d85ccd3e2c93685268ec1891a4a147138c89bb69c83f82054b7eb9f",
    "141.asf": "e32993b8079c0914ed4d865ad53f7b9646398808855233e6f650d4f4417df2bb",
    "141_16.amc": "755f065106adb3b40ba6bd118d6aa6f66858e2553851fa40b530705b12dee1ca",
    "90.asf": "2b8d402ef539db75263ab7c7697bc387777fa037ac55ee85a7b734960c965384",
    "90_16.amc": "6cf3344e887d483ab0ff917fea3b8a92f383277263a344ae6141f377bfa7b3c1",
    "90_18.amc": "bf64f9f278fdc6a61a703bed5227498c45de021ab7f67a16d81e5f45df134f48"
}
def source(name):
    expected=DIGESTS[name]
    path=CACHE/name
    if not path.exists():
        import requests
        subject=name.split('.')[0].split('_')[0]
        path.parent.mkdir(parents=True,exist_ok=True)
        url=f'://mocap.cs.cmu.edu/subjects/{subject}/{name}'
        for scheme in ('https','http'):
            try:
                r=requests.get(scheme+url,timeout=30)
                r.raise_for_status()
                if hashlib.sha256(r.content).hexdigest()!=expected:
                    raise ValueError(name+' does not match the captured source')
                path.write_bytes(r.content)
                break
            except requests.RequestException:
                if scheme=='http':raise
    data=path.read_bytes()
    if hashlib.sha256(data).hexdigest()!=expected:
        raise ValueError('Unexpected capture file '+name)
    return data.decode('ascii').replace('\r','')

def euler(angles):
    return Rotation.from_euler('xyz',angles,degrees=True).as_matrix()

def read_take(clip):
    """Acclaim ASF and AMC in the CMU recording convention. Returns the
    endpoint of each bone, its world basis and the sample rate in Hz."""
    subject=clip.split('_')[0]
    body=source(subject+'.asf')
    assert 'order TX TY TZ RX RY RZ' in body and 'axis XYZ' in body
    scale=.0254/float(re.search(r'length\s+([0-9.]+)',body)[1])
    bones={}
    a,h=body.split(':bonedata')[1].split(':hierarchy')
    for part in re.findall(r'\bbegin\b(.*?)\bend\b',a,re.S):
        d={line.split()[0]:line.split()[1:] for line in part.splitlines() if line.strip()}
        axis=d['axis']
        assert axis[-1]=='XYZ'
        r=euler([float(x) for x in axis[:3]])
        vec=np.array(d['direction'],float)*float(d['length'][0])*scale
        dof=['xyz'.index(x[-1]) for x in d.get('dof',[])]
        bones[d['name'][0]]=vec,r,dof
    parent={}
    for line in h.splitlines():
        fields=line.split()
        for name in fields[1:]:
            parent[name]=fields[0]
    keyframes={}
    frame=0
    for line in source(clip+'.amc').splitlines():
        a=line.split()
        if not a or a[0][0] in '#:':continue
        if len(a)==1:
            frame+=1
            if int(a[0])!=frame:raise ValueError('AMC packet order')
        else:keyframes.setdefault(a[0],[]).append([float(x) for x in a[1:]])
    base=np.array(keyframes['root'])
    assert base.shape==(frame,6)
    orientation={'root':euler(base[:,3:])}
    points={'root':base[:,:3]*scale}
    def bone(name):
        if name in orientation:return
        prev=parent[name]
        bone(prev)
        vec,c,dof=bones[name]
        if dof:
            motion=np.zeros((frame,3))
            motion[:,dof]=keyframes[name]
            orientation[name]=orientation[prev]@c@euler(motion)@c.T
        else:orientation[name]=orientation[prev]
        points[name]=points[prev]+orientation[name]@vec
    for name in bones:bone(name)
    return points,orientation,120

if __name__=='__main__':
    for name in DIGESTS:
        if name.endswith('.amc'):
            p,r,hz=read_take(name[:-4])
            duration=(len(p['root'])-1)/hz
            print(name,duration,'s',np.round(p['root'][[0,-1]],2).tolist())
