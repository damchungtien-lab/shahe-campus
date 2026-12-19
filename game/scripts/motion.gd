extends RefCounted
## Distance-driven locomotion. The library contains joint-local rotations
## pre-fitted to each rig, sole-contact envelopes and hip translation (metres).
## Physical feet are constrained after mixing, in world space.
const IDLE=0
const WALK=1
const JOG=2
const RUN=3
const RISE=4
const AIR=5
const LAND=6
const LOW=7
const STILL=8
const TREAD=9
const SWIM=10
const DANCE=11
const TALK=12
const STRIDE=13
const RUNNING=14
const WAVE=15
const FALL_BACK=16
const RISE_BACK=17
const BRACE=18
const RISE_FRONT=19
const N=17
static var bank={}
var library:Array
var previous=[]
var source=[]
var state:="none"
var age:=0.
var crossfade:=0.
var contacts=[false,false]
var pins=[Vector3.ZERO,Vector3.ZERO]
var foot_hits:=0
var stroke:=0.
var submersion:=0.
var travel_rate:=0.
var launch_phase:=.0
var side_lean:=0.
var last_heading:=0.
var air_time:=0.
var impact_time:=1.
var impact:=0.
var direction_change:=0.
var stride:=1.48
var lean:=0.

static func load_bank():
    read_archive("res://cast/travel.dat",13,false)
    read_archive("res://cast/captured.dat",7,true)

static func read_archive(path:String,expected:int,extend:bool):
    var file=FileAccess.open(path,FileAccess.READ)
    if not file or file.get_buffer(4).get_string_from_ascii()!="WL03":
        push_error("Unrecognized motion archive")
        return
    var rigs=file.get_32()
    var states=file.get_32()
    if rigs!=6 or states!=expected:
        push_error("Unexpected rig or clip count")
        return
    for _r in rigs:
        var id=file.get_buffer(12).get_string_from_ascii()
        var clips=[]
        for _c in states:
            var count=file.get_32()
            var duration=file.get_float()
            if count<2 or count>3600 or duration<=.0 or file.get_position()+count*292>file.get_length():
                push_error("Truncated or invalid motion clip for "+id)
                bank.clear()
                return
            var raw=file.get_buffer(count*73*4).to_float32_array()
            var sequence=[]
            for j in count:
                var a=j*73
                var frame=[Vector3(raw[a],raw[a+1],raw[a+2]),Vector2(raw[a+3],raw[a+4])]
                for i in N:
                    var t=a+5+i*4
                    frame.append(Quaternion(raw[t],raw[t+1],raw[t+2],raw[t+3]).normalized())
                sequence.append(frame)
            clips.append([sequence,duration])
        if extend:
            if bank.has(id):bank[id].append_array(clips)
            else:push_error("No skeleton for "+id)
        else:bank[id]=clips
    file.close()

func prepare(id:String):
    if bank.is_empty():load_bank()
    library=bank.get(id,[])

func clear():
    state="none"
    contacts=[false,false]
    previous=[]
    source=[]
    age=0.
    air_time=0.
    impact_time=1.
    side_lean=0.
    lean=0.
    travel_rate=0.

func mix_pose(a:Array,b:Array,k:float)->Array:
    if k<=.0001:return a
    if k>=.9999:return b
    var pose=[a[0].lerp(b[0],k),a[1].lerp(b[1],k)]
    for i in range(2,N+2):pose.append(a[i].slerp(b[i],k))
    return pose

func sample_clip(index:int,t:float)->Array:
    var frames=library[index][0]
    var f=clampf(t,0.,1.)*(frames.size()-1)
    var lo=mini(int(f),frames.size()-2)
    return mix_pose(frames[lo],frames[lo+1],f-lo)

func between(a:int,b:int,ta:float,tb:float,k:float)->Array:
    if k<.0001:return sample_clip(a,ta)
    if k>.9999:return sample_clip(b,tb)
    return mix_pose(sample_clip(a,ta),sample_clip(b,tb),k)

func current(rig:Skeleton3D)->Array:
    var frame=[rig.get_bone_pose_position(0),Vector2.ZERO]
    for i in N:frame.append(rig.get_bone_pose_rotation(i))
    return frame

func enter(next:String,dt:float):
    if next==state:
        age+=dt
        return
    source=previous
    crossfade=.184
    if next=="jump":crossfade=.115
    if next=="swim":crossfade=.32
    if next=="crouch" or state=="crouch":crossfade=.273
    if state=="swim":crossfade=.28
    if state=="jump":crossfade=.081
    if next in ["pet","pickup","drink","sit","cycle","piano"]:crossfade=.095
    state=next
    age=.0
    contacts=[false,false]

func stride_pose(actor,dt:float,rate:float,low:bool)->Array:
    var move=actor.speed
    var walk=smoothstep(.016,1.18,move)
    var trot=smoothstep(1.82,3.56,move)
    var sprint=smoothstep(3.8,6.37,move)
    stride=lerpf(lerpf(1.518,2.632,trot),3.73,sprint)*(actor.stature/1.80)
    if low:stride=1.63*(actor.stature/1.80)
    var start=actor.phase/TAU
    var advance=rate*dt/stride
    var turn=0.
    if actor.is_inside_tree():
        var a=actor.global_rotation.y
        if not previous.is_empty() and dt>0.:
            turn=angle_difference(last_heading,a)
        last_heading=a
    # Step through sharp pivots rather than turning on two locked feet.
    if absf(turn)>.025 and rate<.6:
        advance+=absf(turn)/TAU*.97
    var ph=fposmod(start+advance,1.)
    actor.phase=TAU*ph
    lean=lerpf(lean,clampf((rate-travel_rate)*.12,-.075,.09),1.-exp(-10.*dt))
    travel_rate=lerpf(travel_rate,rate,1.-exp(-dt*8.))
    side_lean=lerpf(side_lean,clampf(-turn/maxf(dt,.001)*move*.014,-.22,.22),1.-exp(-dt*9.))
    direction_change=absf(turn)
    foot_hits=int(floor((start+advance-.068)*2.)-floor((start-.068)*2.)) if rate>.29 else 0
    if low:return between(STILL,LOW,fposmod(actor.elapsed/library[STILL][1],1.),ph,smoothstep(0.,.86,move))
    var gait=STRIDE if library.size()>RISE_FRONT else WALK
    var jog=RUNNING if library.size()>RISE_FRONT else JOG
    if trot==.0:
        return between(IDLE,gait,fposmod(actor.elapsed/library[IDLE][1],1.),ph,walk)
    if sprint<.0001:return between(gait,jog,ph,ph,trot)
    var sprint_pose=between(jog,RUN,ph,ph,sprint)
    if jog==RUNNING:
        # Preserve the captured counter-swing at top speed. The longer
        # sprint still uses the extended leg recovery and toe trajectory.
        var runner=sample_clip(jog,ph)
        sprint_pose=sprint_pose.duplicate()
        for i in [1,2,3,4,5,6,7,11,12,13]:
            sprint_pose[i+2]=sprint_pose[i+2].slerp(runner[i+2],sprint*.55)
    return sprint_pose

func air_pose(actor,speed:float,dt:float)->Array:
    air_time+=dt
    var t=air_time
    if age==.0:
        launch_phase=.0 if fposmod(actor.phase/TAU+.12,1.)<.50 else .5
    var step=clampf(.077+t*1.04,0.,.67)
    var takeoff=sample_clip(RISE,step)
    var fallen=sample_clip(AIR,fposmod(t/library[AIR][1],1.))
    var pose=mix_pose(takeoff,fallen,smoothstep(.34,.67,t))
    # Keep the lead foot and reciprocal arm instead of forcing a symmetrical
    # tuck in a long running jump.
    var running_t=fposmod(launch_phase+.225+.34*clampf(t/.605,0.,1.),1.)
    var running=sample_clip(RUN,running_t)
    var drive=smoothstep(.64,5.5,speed)
    var prepare=smoothstep(.39,.61,t)*(1.-smoothstep(.67,.89,t))
    pose=mix_pose(pose,running,drive*(.65+prepare*.27))
    pose=mix_pose(pose,sample_clip(LAND,.019),prepare*(1.-drive)*.95).duplicate()
    var lead=5 if launch_phase==.0 else 11
    var punch=sin(PI*minf(1.,t/.57))
    pose[2+lead]=(pose[2+lead]*Quaternion(Vector3.RIGHT,-.27*drive*punch)).normalized()
    if drive>.42:actor.phase=running_t*TAU
    return pose

func animate(actor,dt:float,rate:float,action:String):
    if library.is_empty():return
    var rig:Skeleton3D=actor.rig
    var next=action
    if action in ["walk","wave","camera","talk"]:next="ground"
    if actor.bend_amount>.001:next="pet"
    enter(next,dt)
    var pose
    var learned=true
    var grounded=next in ["ground","crouch"]
    foot_hits=0
    if grounded:
        if air_time>.14:
            impact_time=0.
            impact=clampf(air_time*.74,.14,.79)*lerpf(1.,.38,smoothstep(1.,6.,rate))
        impact_time+=dt
        pose=stride_pose(actor,dt,rate,next=="crouch").duplicate()
        if impact_time<.451:
            var land=sample_clip(LAND,clampf(impact_time/.502,0.,1.))
            pose=mix_pose(pose,land,impact*(1.-smoothstep(.10,.411,impact_time)))
        if action=="talk":
            pose=mix_pose(pose,sample_clip(TALK,fposmod(actor.elapsed/library[TALK][1],1.)),.82)
        pose[3]=(Quaternion(Vector3.BACK,side_lean)*Quaternion(Vector3.RIGHT,lean)*pose[3]).normalized()
        pose[6]=(pose[6]*Quaternion(Vector3.UP,actor.head_yaw)*Quaternion(Vector3.RIGHT,-lean*.68)).normalized()
        if actor.gesture_weight>.001 or action=="camera":
            var k=1. if action=="camera" else actor.gesture_weight
            for i in range(5,8):pose[2+i]=pose[2+i].slerp(rig.get_bone_pose_rotation(i),k)
        if action=="camera" or (not actor.carrying.is_empty() and actor.handheld):
            for i in range(11,14):pose[2+i]=rig.get_bone_pose_rotation(i)
    elif next=="jump":
        pose=air_pose(actor,rate,dt)
    elif next=="swim":
        stroke=fposmod(stroke+dt*(.45+actor.speed*.295),1.)
        var k=maxf(.89*submersion,smoothstep(.08,1.49,actor.speed))
        pose=between(TREAD,SWIM,fposmod(actor.elapsed/library[TREAD][1],1.),stroke,k)
    elif next=="dance":
        pose=sample_clip(DANCE,fposmod(age/library[DANCE][1],1.))
    else:
        pose=current(rig)
        learned=false
    if next!="jump":air_time=0.
    var ease=1. if source.is_empty() else smoothstep(0.,crossfade,age)
    if ease<.999:pose=mix_pose(source,pose,ease)
    previous=pose
    if learned or ease<.999:
        rig.set_bone_pose_position(0,pose[0])
        for i in N:rig.set_bone_pose_rotation(i,pose[2+i])
    if grounded and actor.lod==0 and actor.is_inside_tree() and dt>0. and dt<.073 and direction_change<.20 and rate>.32:
        var xf=actor.global_transform
        for i in 2:
            foot_plant(rig,xf,i,pose[1][i]*ease,actor.joints)
    else:contacts=[false,false]
    actor.torso_pose=rig.get_bone_global_pose(2)
    if grounded and actor.hello.lift>.0:actor.hello.apply(actor)

func foot_plant(rig:Skeleton3D,xf:Transform3D,which:int,k:float,joints:Array):
    if k<.025:
        contacts[which]=false
        return
    var b=8+6*which
    var foot=rig.get_bone_global_pose(b+2)
    var point=foot*Vector3(0.,-joints[b+2].y+.012,.115)
    var ws=xf*point
    if not contacts[which] or ws.distance_squared_to(pins[which])>.203:
        pins[which]=ws
        contacts[which]=true
        return
    var offset=pins[which]-ws
    offset.y=0.
    if offset.length_squared()<.000002:return
    var goal=foot.origin+xf.basis.inverse()*(offset.limit_length(.223)*k)
    var thigh=rig.get_bone_global_pose(b)
    var shin=rig.get_bone_global_pose(b+1)
    var a=shin.origin-thigh.origin
    var c=foot.origin-shin.origin
    var aim=goal-thigh.origin
    var dist=clampf(aim.length(),absf(a.length()-c.length())+.002,a.length()+c.length()-.0004)
    var dir=aim.normalized()
    var along=.5*(a.length_squared()-c.length_squared()+dist*dist)/dist
    var pole=a.slide((a+c).normalized())
    if pole.length_squared()<.0004:pole=Vector3.BACK
    var bend=pole.slide(dir).normalized()
    var knee=dir*along+bend*sqrt(maxf(.0,a.length_squared()-along*along))
    var qa=Quaternion(a.normalized(),knee.normalized())*thigh.basis.get_rotation_quaternion()
    var qb=Quaternion(c.normalized(),(dir*dist-knee).normalized())*shin.basis.get_rotation_quaternion()
    var base=rig.get_bone_pose_rotation(0)
    rig.set_bone_pose_rotation(b,(base.inverse()*qa).normalized())
    rig.set_bone_pose_rotation(b+1,(qa.inverse()*qb).normalized())
    rig.set_bone_pose_rotation(b+2,(qb.inverse()*foot.basis.get_rotation_quaternion()).normalized())

