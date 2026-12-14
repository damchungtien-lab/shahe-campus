"""Offline locomotion retargeter, Quaternius CC0 standard motion library.
Convert the source FK chains into normalized world-space anatomical frames,
then solve local rotations for each of the six fitted MakeHuman rigs.
"""
from pathlib import Path
from scipy.spatial.transform import Rotation as R, Slerp
from scipy.signal import find_peaks
import numpy as np
import math,json,struct
from scipy.interpolate import CubicSpline
src=Path('.cache/ual')
root=Path('game/cast')
SN=['hips','spine.001','spine.003','neck','head']+[b+'.'+a for a in ['L','R'] for b in ('upper_arm','forearm','hand','thigh','shin','foot')]
CLIPS=['Idle_Loop','Walk_Loop','Jog_Fwd_Loop','Sprint_Loop','Jump_Start','Jump_Loop','Jump_Land','Crouch_Fwd_Loop','Crouch_Idle_Loop','Swim_Idle_Loop','Swim_Fwd_Loop','Dance_Loop','Idle_Talking_Loop']
class Library:
    def __init__(self):
        file=next(src.rglob('AnimationLibrary_Godot_Standard.glb'))
        buf=file.read_bytes()
        k=struct.unpack_from('<I',buf,12)[0]
        self.asset=json.loads(buf[20:k+20]); self.blob=buf[k+28:]
        self.nodes=self.asset['nodes']
        self.ids={n['name'].replace('DEF-',''):i for i,n in enumerate(self.nodes)}
        self.clips={a['name']:a for a in self.asset['animations']if a['name'] in CLIPS}
        self.parents={c:i for i,node in enumerate(self.nodes)for c in node.get('children',[])}
        self.order=[]
        remaining=set(range(len(self.nodes)))
        while remaining:
            k=next(i for i in remaining if self.parents.get(i)not in remaining)
            self.order.append(k);remaining.remove(k)
    def accessor(self,id):
        a=self.asset['accessors'][id]
        assert a['componentType']==5126
        b=self.asset['bufferViews'][a['bufferView']]
        n=dict(SCALAR=1,VEC3=3,VEC4=4)[a['type']]
        return np.frombuffer(self.blob,'<f4',a['count']*n,b.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,n)
    def fk(self,clip=None,rate=60):
        tracks={}
        duration=0.
        if clip:
            an=self.clips[clip]
            for link in an['channels']:
                target=link['target']
                sampler=an['samplers'][link['sampler']]
                ts=self.accessor(sampler['input'])[:,0]
                vals=self.accessor(sampler['output'])
                duration=max(duration,float(ts[-1]))
                tracks[target['node'],target['path']]=(ts,vals)
        n=max(1,round(duration*rate)+1)
        time=np.linspace(0,duration,n)
        local=np.broadcast_to(np.eye(4),(n,len(self.nodes),4,4)).copy()
        for i in self.order:
            node=self.nodes[i]
            values={}
            for field,base in [('translation',[0,0,0]),('rotation',[0,0,0,1]),('scale',[1]*3)]:
                default=node.get(field,base)
                if (i,field) in tracks:
                    t,frames=tracks[i,field]
                    if len(t)>1:
                        if field=='rotation':
                            values[field]=Slerp(t,R.from_quat(frames))(np.clip(time,t[0],t[-1])).as_quat()
                        else:values[field]=np.column_stack([np.interp(time,t,col)for col in frames.T])
                        continue
                    default=frames[0]
                values[field]=np.tile(default,(n,1))
            local[:,i,:3,3]=values['translation']
            local[:,i,:3,:3]=R.from_quat(values['rotation']).as_matrix()*values['scale'][:,None,:]
            if i in self.parents:local[:,i]=local[:,self.parents[i]]@local[:,i]
        return time,{key:local[:,i] for key,i in self.ids.items()}


def normalize(m):
    return m/np.maximum(np.linalg.norm(m,axis=-1,keepdims=True),1e-10)
def align(v,w):
    a,b=normalize(v),normalize(w)
    q=np.r_[np.cross(a,b),1+a@b]
    return R.from_quat(q).as_matrix()
def basis(major,minor):
    z=normalize(major)
    y=normalize(np.cross(z,minor))
    x=normalize(np.cross(y,z))
    return np.column_stack([x,y,z])
def polar(q):
    return R.from_matrix(q).as_matrix()
def position(n):
    return n[:,:3,3]
def hand_axes():
    from actors import obj,SRC
    v=obj(SRC/'3dobjs'/'base.obj','body')[0]
    r=json.loads((SRC/'rigs/default.mhskel').read_text(encoding='utf8'))
    joint=lambda k:v[r['joints'][r['bones'][k]['head']]].mean(0)
    hands=[]
    for suffix in ['.L','.R']:
        a,b,c=[joint('finger%d-1'%i+suffix) for i in [2,3,5]]
        hands.append(basis(b-joint('wrist'+suffix),a-c))
    return hands
def soles(stem,j):
    # Several points under the actual shoes, including the rolled toes and heel.
    with stem.with_suffix('.bin').open('rb') as f:
        _,n,_=struct.unpack('<III',f.read(12))
        v=np.fromfile(f,'<f4',n*3).reshape(n,3)
    template=[]
    for limb,sign in [(10,1),(16,-1)]:
        foot=v[(v[:,1]<.05)&(v[:,0]*sign>.01)]-j[limb]
        raw=[]
        for x in [-.12,0]:
            for a in np.arange(-.13,.25,.032):
                vs=foot[(foot[:,0]>=x)&(foot[:,0]<x+.12)&(foot[:,2]>=a)&(foot[:,2]<a+.032)]
                if len(vs):raw.append(vs[np.argmin(vs[:,1])])
        template.append(np.asarray(raw))
    return template
def smoothstep(a,b,x):
    v=np.clip((x-a)/(b-a),0,1)
    return v*v*(3-2*v)
def phase_window(phase,start,end,edge):
    return smoothstep(start,start+edge,phase)*smoothstep(end,end-edge,phase)
def rxyz(x,y,z):
    return R.from_euler('xyz', np.stack(np.broadcast_arrays(x,y,z),axis=1)).as_matrix()
def align_batch(v,w):
    a,b=normalize(v),normalize(w)
    return R.from_quat(np.column_stack([np.cross(a,b),1+(a*b).sum(axis=-1)])).as_matrix()
def blend(old,new,f):
    delta=R.from_matrix(new@old.transpose(0,2,1)).as_rotvec()
    return R.from_rotvec(delta*f).as_matrix()@old
def frame_batch(major,minor):
    z=normalize(major)
    y=normalize(np.cross(z,minor))
    return np.stack([np.cross(y,z),y,z],axis=2)
def relaxed(name,phase,j,hip,angles,hands):
    # Move the weight of the pack back over the hips. The source uses a
    # different thoracic pivot and a very exaggerated action-game sprint.
    u=phase*math.tau
    jog=name=='Jog_Fwd_Loop'
    run=name=='Sprint_Loop'
    walk=name=='Walk_Loop'
    rest=name in ('Idle_Loop','Idle_Talking_Loop')
    athletic=run or jog
    if not (rest or athletic or walk):return
    swing=np.cos(u-(.14 if athletic else .085))
    yaw=(.20 if run else .16 if jog else .118 if walk else .028)*swing
    pitch=(.271 if run else .163 if jog else .048 if walk else .018)
    pitch=pitch+(.017 if athletic else .009)*np.sin(2*u)
    roll=(.064 if athletic else .029 if walk else .01)*np.sin(u+.08)
    angles[:,1]=blend(angles[:,1],rxyz(pitch*.72,yaw*.33,roll*.41),.66)
    angles[:,2]=blend(angles[:,2],rxyz(pitch,yaw,roll),.89 if athletic else .82)
    angles[:,3]=blend(angles[:,3],rxyz(pitch*.71,yaw*.27,roll*.36),.59)
    angles[:,4]=blend(angles[:,4],rxyz(.048 if athletic else .027+pitch*.04,yaw*.10,roll*.12),.67)
    if rest:return
    for side,b,hand in [(1,5,hands[0]),(-1,11,hands[1])]:
        # Upper arm angle from vertical, flexion at the elbow. The wrist
        # follows the forearm and the palm faces the body, not the pavement.
        v=u-(.115 if athletic else .21)+(0 if side==1 else np.pi)
        back=np.cos(v)
        upper=((-14.-42.*back) if run else (-12.-28.*back) if jog else -6.-18.5*back)
        elbow=90.-18.*np.cos(v-.45) if athletic else 18.-7.*np.cos(v-.58)
        lat=side*((.255+.101*back) if athletic else (.128+.037*back))
        upper=np.radians(upper)
        lower=upper+np.radians(elbow)
        med=side*((-.21+.38*back) if athletic else (-.005+.086*back))
        a=normalize(np.stack([lat,-np.cos(upper),np.sin(upper)],1))
        c=normalize(np.stack([med,-np.cos(lower),np.sin(lower)],1))
        for i,m in [(b,a),(b+1,c)]:
            rot=angles[:,i]
            aligned=align_batch(rot@(j[i+1]-j[i]),m)@rot
            angles[:,i]=blend(rot,aligned,.91 if athletic else .76)
        forward=normalize(angles[:,b+1]@(j[b+2]-j[b+1]))
        lead=normalize(np.stack([side*.12*np.ones(len(phase)),np.sin(lower),np.cos(lower)],1))
        angles[:,b+2]=frame_batch(forward,lead)@hand.T

def periodic(t,ys,p):
    return CubicSpline(t,ys,bc_type='periodic')(p%1.)
def running_gait(name,phase,j,hip,angles,supports):
    # C2-continuous heel recovery arcs, parametrised in metres per gait cycle.
    # Correct foot speeds during stance before generating live turn constraints.
    if name not in ('Jog_Fwd_Loop','Sprint_Loop'):return
    run=name=='Sprint_Loop'
    size=(j[0,1]-j[10,1])/.86
    hip[:,1]=j[0,1]+size*((-.079 if run else -.074)-(.065 if run else .045)*np.cos((phase-.114)*math.tau*2))
    for side,b,foot in [(1,8,supports[0]),(-1,14,supports[1])]:
        # Ankle, metatarsal and rear-chain coordinates for the player's shoes.
        p=(phase+(.0 if side==1 else .5))%1.
        root=hip+angles[:,0]@(j[b]-j[0])
        ti=[0.,.055,.125,.204,.27,.354,.454,.553,.658,.765,.867,.945,1.]
        z=periodic(ti,[.323,.170,-.075,-.323,-.525,-.679,-.61,-.428,-.166,.126,.372,.415,.323] if run
                     else [.289,.167,.002,-.184,-.346,-.512,-.552,-.472,-.24,.063,.285,.343,.289],p)
        angle=periodic(ti,[-.195,.02,.138,.49,.87,1.29,1.4,1.16,.71,.36,.016,-.242,-.195] if run
                       else [-.183,-.02,.035,.175,.443,.958,1.23,1.08,.68,.33,.022,-.185,-.183],p)
        height=periodic(ti,[.011,.001,.0,.00,.024,.19,.416,.462,.323,.208,.114,.049,.011] if run
                        else [.013,.002,0.,0.,.004,.041,.208,.279,.197,.141,.110,.052,.013],p)
        height=np.maximum(height,0.)
        x=side*(.068+.047*np.sin(p*math.pi)**2)
        shoe=blend(angles[:,b+2],rxyz(angle,side*.048,np.zeros(len(phase))),.942)
        sole_min=(shoe[:,1]@foot.T).min(axis=1)
        target=np.column_stack([x*size,.005+height*size-sole_min,z*size])
        a=j[b+1]-j[b];c=j[b+2]-j[b+1]
        la,lc=np.linalg.norm(a),np.linalg.norm(c)
        aim=target-root
        length=np.clip(np.linalg.norm(aim,axis=1),.16,la+lc-.002)
        d=normalize(aim)
        pole=np.tile([side*.045,0.,1.],(len(phase),1))
        bend=normalize(pole-d*(pole*d).sum(1,keepdims=True))
        along=(la*la-lc*lc+length**2)/2./length
        knee=d*along[:,None]+bend*np.sqrt(np.maximum(la*la-along**2,0))[:,None]
        for idx,src,goal in [(b,a,knee),(b+1,c,d*length[:,None]-knee)]:
            rot=angles[:,idx]
            angles[:,idx]=align_batch(rot@src,goal)@rot
        angles[:,b+2]=shoe


def transfer(lib):
    work={}
    _,ref=lib.fk()
    rest=np.stack([ref[k][0,:3,3]for k in SN])
    rest_hip=(rest[8]+rest[14])*.5
    for name in CLIPS:
        t,cur=lib.fk(name)
        phase=t/max(.001,t[-1])
        pose=np.stack([polar(cur[k][:,:3,:3])@polar(ref[k][0,:3,:3]).T for k in SN],1)
        mid=(position(cur['thigh.L'])+position(cur['thigh.R']))*.5
        work[name]=(t,mid,pose)
    palm=hand_axes()
    out=bytearray(b'WL03')
    styles=['lin','lu','cheng','an','shu','you']
    out+=struct.pack('<II',len(styles),len(CLIPS))
    for style in styles:
        stem=root/style
        avatar=json.loads(stem.with_suffix('.json').read_text('utf8'))
        j=np.array(avatar['joints'][:len(SN)])
        parent=avatar['parents'][:len(SN)]
        supports=soles(stem,j)
        base=np.repeat(np.eye(3)[None],len(j),axis=0)
        for i in [5,6,8,9,11,12,14,15]:
            base[i]=align(j[i+1]-j[i],rest[i+1]-rest[i])
        for side,limb in enumerate((7,13)):
            sid='LR'[side]
            a,b,c=[position(ref['f_'+n+'.01.'+sid])[0] for n in ['index','middle','pinky']]
            base[limb]=basis(b-rest[limb],a-c)@palm[side].T
        s=(j[0,1]-j[10,1])/(rest_hip[1]-rest[10,1])
        out+=struct.pack('<12s',style.encode())
        for clipidx,name in enumerate(CLIPS):
            t,mid,pose=work[name]
            angles=pose@base
            # Retain the shoulder sway but bring the wide sprint elbows closer.
            hip=j[0]+(mid-rest_hip)*s
            if name in ('Walk_Loop','Jog_Fwd_Loop','Sprint_Loop','Crouch_Fwd_Loop'):
                hip[:,0]*=.76
            if name=='Jog_Fwd_Loop':hip[:,1]=j[0,1]+(hip[:,1]-j[0,1])*.82
            phase=t/t[-1]
            relaxed(name,phase,j,hip,angles,palm)
            running_gait(name,phase,j,hip,angles,supports)
            joints=np.zeros((len(t),len(parent),3))
            for i in range(1,len(j)):
                b=parent[i]
                joints[:,i]=joints[:,b]+angles[:,b]@(j[i]-j[b])
            clearance=np.column_stack([joints[:,limb,1]+np.min(angles[:,limb,1]@sole.T,axis=1)+hip[:,1] for limb,sole in zip((10,16),supports)])
            phase=t/t[-1]
            low=clearance.min(1)
            if name.startswith('Swim'):
                # The runtime buoyancy integrator tracks water height. Put the
                # eyes a little above the waterline in each swim style.
                depth=.025 if 'Fwd' in name else .115
                offset=(hip[:,1]+joints[:,4,1]).mean()-(1.32+depth)
                hip[:,1]-=offset
            elif name.startswith('Jump_'):
                if name.endswith('Land'):hip[:,1]-=low
                if name.endswith('Start'):hip[:,1]-=low*smoothstep(.145,.0,phase)
            elif name in ('Jog_Fwd_Loop','Sprint_Loop','Dance_Loop'):
                hit=np.maximum(0.,low-.024)
                hip[:,1]+=(.006-low+hit) if name=='Dance_Loop' else np.maximum(.006-low,0.)
            else:hip[:,1]+=.004-low
            # Contact envelopes are aligned at strike, independent of clip rate.
            windows={1:(.01,.505,.06),2:(.008,.314,.043),3:(.008,.251,.045),7:(.17,.61,.081)}
            locks=np.zeros((len(t),2))
            if clipidx in windows:
                for i in range(2):
                    locks[:,i]=phase_window((phase+.5*i)%1,*windows[clipidx])
            corr=np.zeros_like(angles)
            corr[:,0]=angles[:,0]
            for b in range(1,len(j)):
                corr[:,b]=angles[:,parent[b]].transpose(0,2,1)@angles[:,b]
            q=R.from_matrix(corr.reshape(-1,3,3)).as_quat().reshape(len(t),-1)
            stream=np.column_stack([hip,locks,q]).astype('<f4')
            if name.endswith('_Loop'):stream[-1]=stream[0]
            assert np.isfinite(stream).all()
            out+=struct.pack('<If',len(t),float(t[-1]))+stream.tobytes()
            if style=='lin':
                print(name,round(t[-1],2),'hip',hip[:,1].min().round(3),hip[:,1].max().round(3),
                    'head',np.round((hip+joints[:,4]).mean(0),3),'contacts',locks.sum(0).round(1))
    (root/'travel.dat').write_bytes(out)
    print(len(out)//1024,'KiB',len(styles),'characters')
if __name__=='__main__':transfer(Library())

