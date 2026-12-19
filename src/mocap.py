"""Adapt CMU Vicon performances to Wind Letters' six characters.

The 17 control joints follow measured anatomical frames. Wrist axes come
from the character's knuckles. Support is measured on the bound mesh, so a
change of body proportions, coat or shoes doesn't leave a floating figure.
Run after baking the cast. Raw Vicon files stay outside the distributed game.
"""
from pathlib import Path
import math,struct,json
import numpy as np
from scipy.spatial.transform import Rotation as R, Slerp
from scipy.ndimage import gaussian_filter1d
from capture_source import ROOT,read_take
from motion import align,normalize,frame_batch,basis,smoothstep,phase_window
TARGET=ROOT/'game'/'cast'
CAST=['lin','lu','cheng','an','shu','you']
# Source, first and last frame inclusive, yaw into model space, playback seconds.
# The acrobat's aerial turn in 90_16 is deliberately omitted. The impact
# solver supplies the preceding lean, stretch and translational momentum.
TAKES={
 'walk':('07_01',50,181,0.,1.092),
 'run':('09_01',29,117,0.,.733),
 'wave':('141_16',8,255,136.,1.84),
 'back':('90_18',48,199,0.,1.05),
 'supine':('140_09',44,607,-90.,2.41),
 'catch':('90_16',424,527,180.,.53),
 'prone':('140_01',102,578,-90.,2.19),
}

def poses(clip):
    name,start,end,yaw,duration=TAKES[clip]
    points,bases,rate=read_take(name)
    rot=R.from_euler('y',yaw,degrees=True).as_matrix()
    span=np.arange(start,end+1)
    # Keep original sample times through the ground contact. Resample only
    # once, using spherical interpolation after all alignment and fitting.
    bones={k:rot@v[span] for k,v in bases.items()}
    pos={k:v[span]@rot.T for k,v in points.items()}
    ref={k:(bases[k][0].T@(points[k][0]-points[base][0])) for k,base in
        [('lhumerus','lclavicle'),('lradius','lhumerus'),('lfemur','lhipjoint'),('ltibia','lfemur'),
         ('rhumerus','rclavicle'),('rradius','rhumerus'),('rfemur','rhipjoint'),('rtibia','rfemur')]}
    # Median projection of the two hips is more stable than the single root
    # marker, in particular when the actor hits the mat.
    pelvis=(pos['lhipjoint']+pos['rhipjoint'])*.5
    scale=sum(np.linalg.norm(ref[k]) for k in ('lfemur','ltibia'))
    phase=np.linspace(0.,1.,len(span))
    stride=pelvis[-1]-pelvis[0]
    return pos,bones,ref,pelvis,scale,phase,stride,duration

def skin_envelope(stem,joints):
    # A directional support hull per primary joint. All dense support points
    # are used below after a cheap search of the directions of the captures.
    with stem.with_suffix('.bin').open('rb') as stream:
        _,n,_=struct.unpack('<III',stream.read(12))
        v=np.fromfile(stream,'<f4',n*3).reshape(n,3)
        stream.seek(n*28,1)
        indices=np.fromfile(stream,'<i4',n*4).reshape(n,4)
        weights=np.fromfile(stream,'<f4',n*4).reshape(n,4)
    primary=indices[np.arange(n),np.argmax(weights,axis=1)]
    primary[(primary>=17)&(primary<32)]=7
    primary[primary>=32]=13
    from scipy.spatial import ConvexHull
    hulls=[]
    for i,joint in enumerate(joints):
        vertex=v[primary==i]-joint
        if len(vertex)>12:vertex=vertex[ConvexHull(vertex,qhull_options='QJ').vertices]
        hulls.append(vertex)
    return hulls

def fit(key,raw,rig,hulls):
    p,bones,ref,hip,size,t,stride,duration=raw
    j=np.array(rig['joints'][:17],float)
    allj=np.array(rig['joints'],float)
    parent=rig['parents'][:17]
    n=len(t)
    world=np.empty((n,17,3,3))
    for i,frame in enumerate(('root','lowerback','thorax','upperneck','head')):
        world[:,i]=bones[frame]
    # Rest pose of the target is neither a T pose nor an A pose. Use the
    # measured rest vectors, preserving the source twist after reorientation.
    for s,idx,index in [('l',5,17),('r',11,32)]:
        for k,limb in enumerate(('humerus','radius','femur','tibia')):
            i=idx+(k if k<2 else k+1)
            name=s+limb
            world[:,i]=bones[name]@align(j[i+1]-j[i],ref[name])
        palm=idx+2
        hand=basis(allj[index+6]-j[palm],allj[index+3]-allj[index+12])
        direction=normalize(p[s+'hand']-p[s+'wrist'])
        width=p[s+'thumb']-p[s+'wrist']
        if key in ('walk','run'):
            # For a relaxed stride the thumb leads and the wrist follows
            # the elbow rather than holding a fixed angle towards the floor.
            forearm=normalize(p[s+'radius']-p[s+'humerus'])
            direction=normalize(.26*direction+.74*forearm+np.array([0.,-.09,.032]))
            width=np.cross(np.array([1.,0.,0.]),direction)*-1.
            width+=np.array([-.14 if s=='l' else .14,0.,0.])
        world[:,palm]=frame_batch(direction,width)@hand.T
        # The toe marker has a different resting pitch from the shin.
        world[:,idx+5]=bones[s+'foot']
    proportion=(np.linalg.norm(j[9]-j[8])+np.linalg.norm(j[10]-j[9]))/size
    origin=(hip-hip[0])*proportion
    walking=key in ['walk','run']
    if walking:
        origin-=t[:,None]*stride*proportion
        origin[:,0]-=origin[:,0].mean()
        origin[:,2]-=origin[:,2].mean()
        origin[:,1]=hip[:,1]*proportion
        # Remove the small yaw of the subject's path in the capture volume.
        offset=math.atan2(stride[0],stride[2])
        world=R.from_euler('y',-offset).as_matrix()@world
        # Keep the gaze near the horizon across different skull rest poses.
        for i in (3,4):
            tilt=R.from_matrix(world[:,i]).as_rotvec()
            world[:,i]=R.from_rotvec(tilt*np.array([.66,.74,.39])).as_matrix()
    elif key=='wave':
        origin*=.42
    else:
        # Physical impulses and feet positions belong to the runtime. Only
        # retain the small lateral weight shift while getting back up.
        origin[:,[0,2]]*=.14
        origin[:,0]=np.clip(origin[:,0],-.119,.119)
        origin[:,2]=np.clip(origin[:,2],-.145,.145)
    origin[:,2]+=j[0,2]
    # Correct yaw and translation drift across the loop over both sides of
    # the seam. Derivatives at the seam are averaged by a periodic filter.
    if walking:
        edge=smoothstep(.77,1.,t)-(1.-smoothstep(.0,.21,t))
        for i in range(17):
            offset=R.from_matrix(world[0,i]@world[-1,i].T).as_rotvec()
            world[:,i]=R.from_rotvec(edge[:,None]*offset*.5).as_matrix()@world[:,i]
            mats=gaussian_filter1d(world[:-1,i],1.42,axis=0,mode='wrap')
            world[:-1,i]=R.from_matrix(mats).as_matrix()
            world[-1,i]=world[0,i]
        origin+=edge[:,None]*(origin[0]-origin[-1])*.5
    pos=np.zeros((n,17,3))
    for i in range(1,17):
        k=parent[i]
        pos[:,i]=pos[:,k]+world[:,k]@(j[i]-j[k])
    lower=np.column_stack([pos[:,i,1]+(world[:,i,1]@v.T).min(axis=1) if len(v) else pos[:,i,1] for i,v in enumerate(hulls)])
    floor=lower.min(1)
    origin[:,1]=.003-floor
    if key=='run':
        # The feet actually leave the ground during running. Keep the
        # measured air phase instead of pinning a shoe in every frame.
        height=hip[:,1]*proportion
        free=height+floor
        origin[:,1]+=np.clip(free-np.percentile(free,21),0.,.129)
    elif key in ('back','catch'):
        body_y=hip[:,1]*proportion
        lo=body_y[-16:].mean()
        peak=body_y[0]
        target=origin[-16:,1].mean()+np.maximum(0.,(body_y-lo)/max(.01,peak-lo))*(origin[0,1]-origin[-16:,1].mean())
        origin[:,1]=np.maximum(origin[:,1],target)
    # Round contact transitions without sinking through the floor.
    origin[:,1]=np.maximum(.002-floor,gaussian_filter1d(origin[:,1],1.5,mode='wrap' if walking else 'nearest'))
    local=world.copy()
    for i in range(1,17):
        local[:,i]=world[:,parent[i]].transpose(0,2,1)@world[:,i]
    sample=np.linspace(0,1,round(duration*60)+1)
    quats=[Slerp(t,R.from_matrix(local[:,i]))(sample).as_quat() for i in range(17)]
    root=np.column_stack([np.interp(sample,t,x) for x in origin.T])
    support=np.zeros((len(sample),2))
    if walking:
        for i in range(2):
            phase=(sample+i*.5+(.5 if key=='run' else 0.))%1.
            # The measured sole stays low well past mid-stride in 07_01.
            # Release at toe-off, as the trailing heel is already rising.
            if key=='walk':
                support[:,i]=smoothstep(.044,.082,phase)*smoothstep(.807,.704,phase)
            else:
                support[:,i]=phase_window(phase,.02,.332,.049)
    result=np.column_stack([root,support,*quats]).astype('<f4')
    if walking:
        result[-1]=result[0]
        if key=='run':result[:-1]=np.roll(result[:-1],len(result[:-1])//2,axis=0);result[-1]=result[0]
    assert np.isfinite(result).all() and result.shape[1]==73
    return result

def build():
    raw={clip:poses(clip) for clip in TAKES}
    data=bytearray(b'WL03'+struct.pack('<II',len(CAST),len(TAKES)))
    for name in CAST:
        stem=TARGET/name
        rig=json.loads(stem.with_suffix('.json').read_text('utf8'))
        hulls=skin_envelope(stem,np.array(rig['joints'][:17],float))
        data+=struct.pack('<12s',name.encode())
        for clip,source in raw.items():
            output=fit(clip,source,rig,hulls)
            data+=struct.pack('<If',len(output),source[-1])+output.tobytes()
            if name=='lin':print(clip,len(output),'height',np.round(output[::12,1],2))
    (TARGET/'captured.dat').write_bytes(data)
    print('adapted',len(CAST),'rigs,',len(TAKES),'clips,',len(data),'bytes')

if __name__=='__main__':build()
