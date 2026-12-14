"""Fit licensed CC0 MakeHuman assets, prune covered body faces and build skinning data.
Output is a small set of fully dressed adult character meshes plus material atlases.
"""
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree
import json,struct,sys,re,functools
from PIL import Image, ImageEnhance
sys.path.insert(0,'.tools/modules')
try:import meshoptimizer
except ImportError:meshoptimizer=None
SRC=Path('.cache/people')
ASSETS=SRC/'makehuman_system_assets'
OUT=Path("game/cast")
OUT.mkdir(exist_ok=True,parents=True)
def text(p):return p.read_text(encoding='utf8').splitlines()
def obj(f,part=None):
    points=[];uv=[];faces=[];section=None
    for l in text(f):
        if l.startswith('v '):points.append([float(q) for q in l.split()[1:4]])
        if l.startswith('vt '):uv.append([float(q) for q in l.split()[1:3]])
        if l.startswith('g '):section=l.split()[1]
        if l.startswith('f ') and (not part or part==section):
            face=[tuple(int(t)-1 for t in v.split('/')[:2]) for v in l.split()[1:]]
            for j in range(1,len(face)-1):faces.append((face[0],face[j],face[j+1]))
    return np.array(points), np.array(uv), np.array(faces)
def normals(v,i):
    t=v[i]
    a=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0])
    ns=np.zeros_like(v)
    for k in range(3):np.add.at(ns,i[:,k],a)
    ns=ns/(np.linalg.norm(ns,axis=-1)[:,None]+1e-10)
    return ns
def skin(vertices,rig):
    # Hips, spine, upper chest, neck and head. The arm and leg chains are independently
    # posed by a two-link IK solver at runtime; paired twist bones collapse here.
    names=['root','spine04','spine02','neck01','head']+[b+'.'+s for s in ['L','R'] for b in ('upperarm01','lowerarm01','wrist','upperleg01','lowerleg01','foot')]
    parent=[-1,0,1,2,3,2,5,6,0,8,9,2,11,12,0,14,15]
    # Retain the phalanges so running, waving and holding handlebars use
    # recognisably different hand shapes even with a close third-person lens.
    for suffix,base in [('L',7),('R',13)]:
        for digit in range(1,6):
            for section in range(1,4):
                parent.append(base if section==1 else len(names)-1)
                names.append(f"finger{digit}-{section}.{suffix}")
    joints=np.array([vertices[rig['joints'][rig['bones'][k]['head']]].mean(0) for k in names])
    joints[0]=(joints[8]+joints[14])*.5
    weights=np.zeros((len(vertices),len(names)))
    raw=json.loads((SRC/'rigs/default_weights.mhw').read_text(encoding='utf8'))['weights']
    for k,vs in raw.items():
        name=k
        while name not in names and name in rig['bones']:name=rig['bones'][name]['parent']
        if name not in names:continue
        for idx,w in vs:weights[idx,names.index(name)]+=w
    mask=weights.sum(1)<1e-4
    if np.any(mask):
        near=cKDTree(vertices[~mask]).query(vertices[mask])[1]
        weights[mask]=weights[~mask][near]
    return weights,joints,names,parent
def fit(p,weights,assets,name):
    folder=ASSETS/assets/name
    data=text(next(folder.glob('*.mhclo')))
    lines=[l.strip().split() for l in data if l.strip() and not l.startswith('#')]
    kv={i[0]:i[1:] for i in lines if i[0][0].isalpha()}
    ref,uv,faces=obj(folder/kv['obj_file'][0])
    scale=[]
    for k,ax in enumerate('xyz'):
        a,b,d=kv[ax+'_scale']
        scale.append(abs(p[int(a),k]-p[int(b),k])/float(d))
    start=next(i+1 for i,l in enumerate(lines) if l[0]=='verts')
    end=next((i for i,l in enumerate(lines) if l[0]=='delete_verts'),len(lines))
    removed=[]
    if end<len(lines):
        row=' '.join(' '.join(q) for q in lines[end+1:])
        for a,b in re.findall(r'(\d+)(?:\s*-\s*(\d+))?',row):
            removed.extend(range(int(a),int(b or a)+1))
    data=np.asarray([list(map(float,v)) if len(v)==9 else [int(v[0])]*3+[1,0,0,0,0,0] for v in lines[start:end] if v[0][0].isdigit()])
    ids=data[:,:3].astype(int)
    assert len(data)==len(ref),(name,len(data),len(ref))
    verts=(p[ids]*data[:,3:6,None]).sum(1)+data[:,6:]*scale
    w=np.clip((weights[ids]*data[:,3:6,None]).sum(axis=1),0,1)
    if assets in ['eyebrows','eyes','hair']:
        w.fill(0);w[:,4]=1
        if name in ['long01','ponytail01']:
            a=np.clip((5.71-verts[:,1])*.44,0,1)
            w[:,2]=a;w[:,4]=1-a
    tex=material((folder/kv['material'][0]).resolve())
    return (verts,uv,faces,w,tex),removed
def material(f):
    return next(f.parent/l.strip().split(None,1)[1] for l in text(f) if l.strip().startswith('diffuseTexture '))
def prep_part(part,region,kind,atlas,offset):
    p,uv,faces,weights,tex=part
    ns=normals(p,faces[:,:,0])
    tuples,i=np.unique(faces.reshape(-1,2),axis=0,return_inverse=True)
    idx=tuples[:,0]
    tx=uv[tuples[:,1]].copy()
    tx[:,1]=1.-tx[:,1]
    x,y,d=region
    tx=(np.clip(tx,0,1)*(d-5)+np.array([x+2.5,y+2.5]))/2048.
    image=Image.open(tex).convert('RGBA').resize((d,d),Image.Resampling.LANCZOS)
    if kind in [0,1,2]:image.putalpha(255)
    if kind==3:
        color=ImageEnhance.Color(image).enhance(.64)
        image=ImageEnhance.Brightness(color).enhance(.63)
    if kind==1:
        ao_file=next(tex.parent.glob('*_ao.png'),None)
        if ao_file:
            ao=np.asarray(Image.open(ao_file).convert('L').resize((d,d)),float)/255.
            q=np.array(image)
            q[:,:,:3]=(q[:,:,:3]*(.47+.53*ao[:,:,None])).astype('uint8')
            image=Image.fromarray(q)
    atlas.paste(image,(x,y))
    w=weights[idx]
    bones=np.argsort(-w,axis=1)[:,:4]
    w=np.take_along_axis(w,bones,axis=1)
    w/=np.maximum(1e-9,w.sum(1,keepdims=True))
    assert np.min(w.sum(1))>.99
    # a single surface per character. Clothing and hair use an atlas while
    # secondary UV selects per-instance palette tints for the crowd.
    param=np.stack([np.full(len(idx),kind),p[idx,1]],axis=1)
    return (p[idx],ns[idx],tx,param,bones,w),i.reshape(-1,3)[:,[0,2,1]]+offset
def bake(name,sex,clothes,hair,shoes,eyebrow,height,factor=1.):
    p,uv,face=obj(SRC/'3dobjs/base.obj','body')
    for group,k in [('asian',factor),('caucasian',1-factor)]:
        if k==0:continue
        raw=np.loadtxt(SRC/('targets/macrodetails/'+group+'-'+sex+'-young.target'))
        p[raw[:,0].astype(int)]+=raw[:,1:]*k
    w,joints,names,parents=skin(p,json.loads((SRC/'rigs/default.mhskel').read_text(encoding='utf8')))
    tex=material(next((ASSETS/'skins'/('young_asian_'+sex)).glob('*.mhmat')))
    parts=[];hide=set()
    for cat,asset in [('clothes',clothes),('clothes',shoes),('hair',hair),('eyes','low-poly'),('eyebrows',eyebrow)]:
        one,removed=fit(p,w,cat,asset)
        parts.append(one)
        if cat=='clothes':hide.update(removed)
    hide=np.isin(face[:,:,0],list(hide)).all(1)
    face=face[~hide]
    parts.insert(0,(p,uv,face,w,tex))
    regions=[(0,0,1024),(1024,0,1024),(0,1024,768),(1024,1024,1024),(0,1792,256),(256,1792,256)]
    atlas=Image.new('RGBA',(2048,2048))
    arrays=[];idxs=[];offset=0
    for i,part in enumerate(parts):
        a,ix=prep_part(part,regions[i],i,atlas,offset)
        offset+=len(a[0]);arrays.append(a);idxs.append(ix)
    arrays=[np.concatenate(f) for f in zip(*arrays)]
    idxs=np.ascontiguousarray(np.concatenate(idxs).flatten(),dtype=np.uint32)
    pos=arrays[0]
    floor=pos[:,1].min()
    unit=height/(pos[:,1].max()-floor)
    center=np.array([0,floor,(joints[10][2]+joints[16][2])*.5])
    pos[:]=(pos-center)*unit
    axes=(joints-center)*unit
    atlas.save(OUT/(name+'.png'),compress_level=4)
    info={'joints':axes.round(6).tolist(),'names':names,'parents':parents,'height':height}
    (OUT/(name+'.json')).write_text(json.dumps(info))
    print(name,'height',height,'pos',pos.min(0).round(3),pos.max(0).round(3),'joints',axes[[0,5,6,7,8,9,10]].round(3).tolist(),flush=True)
    levels=[]
    for ratio in [1.,.24,.069]:
        idx=idxs.copy()
        if ratio<1:
            if meshoptimizer is None:break
            dst=np.zeros_like(idx)
            n=meshoptimizer.simplify(dst,idx,np.ascontiguousarray(pos,dtype=np.float32),
                       target_index_count=int(len(idx)*ratio),target_error=.06)
            idx=dst[:n].copy()
        vi,iv=np.unique(idx,return_inverse=True)
        levels.append((vi,iv.reshape(-1)))
    with (OUT/(name+'.bin')).open('wb') as out:
        out.write(struct.pack('<I',len(levels)))
        for vi,iv in levels:
            print('lod',len(vi),len(iv)//3)
            out.write(struct.pack('<II',len(vi),len(iv)))
            for k,a in enumerate(arrays):out.write(np.asarray(a[vi],dtype='<i4' if k==4 else '<f4').tobytes())
            out.write(np.asarray(iv,dtype='<i4').tobytes())
CAST=[
('lin','male','male_casualsuit05','short04','shoes05','eyebrow004',1.80,.93),
('lu','female','female_casualsuit01','ponytail01','shoes05','eyebrow002',1.68,.95),
('cheng','male','male_casualsuit01','short01','shoes06','eyebrow003',1.75,.98),
('an','female','female_elegantsuit01','bob01','shoes04','eyebrow002',1.66,.74),
('shu','male','male_casualsuit06','short02','shoes05','eyebrow001',1.78,.81),
('you','male','male_casualsuit03','short01','shoes01','eyebrow004',1.73,.88)]
if __name__=='__main__':
    for row in CAST:
        if len(sys.argv)==1 or row[0] in sys.argv:bake(*row)

