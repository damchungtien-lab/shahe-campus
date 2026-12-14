extends RefCounted
## Foot targets follow the same riser/run counts as the model in reading.py.
## The capsule glides over a plane, but shoes plant on individual horizontal
## treads. Solve only the legs after mixing the action & locomotion tracks.
var rows=[]
var ramp=[]
var axis=Vector3.FORWARD
var run:=.36
var rise:=.16
var cursor:=.0
var landing:=.0
var blend:=.0
var effort:=.0
var moving:=.0
var previous:=0
var count:=0
var forward:=1.
var up:=.0
var double_step=false
var footfalls:=0
var pattern:=0

func prepare(spec:Array):
    rows=spec

func reset():
    ramp=[]
    blend=0.
    effort=0.
    moving=0.
    footfalls=0
    count=0

func sample(pos:Vector3):
    ramp=[]
    for r in rows:
        if absf(pos.x-r[0])>r[3]*.5+r[4]*.5+1. or pos.y<r[1]-.42 or pos.y>r[1]+r[5]+.43:continue
        var delta=Vector3(pos.x-r[0],0.,pos.z-r[2])
        var along=Vector3(-sin(r[6]),0.,-cos(r[6]))
        var t=delta.dot(along)+r[4]*.5
        if t<-.45 or t>r[4]+.45 or absf(delta.dot(Vector3(along.z,0.,-along.x)))>r[3]*.5:continue
        if absf(pos.y-r[1]-t*r[5]/r[4])>.34:continue
        axis=along
        count=int(r[7]) if r.size()>7 else roundi(r[5]/.161)
        pattern=int(r[8]) if r.size()>8 else 0
        run=r[4]/count
        rise=r[5]/count
        cursor=t/run-.5
        landing=minf(t,r[4]-t)
        ramp=r
        return

func limit_speed(intent:Vector3,fast:bool)->float:
    if ramp.is_empty():return 1.
    var grade=intent.dot(axis)
    var change=smoothstep(-.39,.23,landing)
    var scale_factor=(.575 if fast else .683) if grade>0. else (.479 if fast else .566)
    if pattern==2:scale_factor=.376 if fast else .514
    return lerpf(1.,scale_factor,change*absf(grade))

func adjust(person,dt:float,rate:float,fast:bool):
    footfalls=0
    if ramp.is_empty():
        blend=0.
        return
    var xf:Transform3D=person.global_transform
    var align=axis.dot(xf.basis.z)
    forward=1. if align>=0. else -1.
    up=1. if align>=0. else 0.
    var amount=smoothstep(-.41,.189,landing)
    blend=lerpf(blend,amount,1.-exp(-dt*21.))
    if blend<.004:return
    # Close the stance smoothly on stopping. Running can take two risers.
    var running=fast and rate>1.9 and pattern!=2
    var weight=smoothstep(.04,.7,rate)
    moving=lerpf(moving,weight,1.-exp(-dt*17.))
    effort=move_toward(effort,1. if running else 0.,dt*4.66)
    var center_tread=roundi(cursor)
    var beat=roundi(cursor/(2. if running else 1.))
    if beat!=previous and rate>.54:footfalls=1
    previous=beat
    var rig:Skeleton3D=person.rig
    var pose=rig.get_bone_pose_position(0)
    var h=person.joints[0].y
    var swing=sin(cursor*PI)
    var base=h-.071-.022*moving-.042*effort-.016*swing*swing*moving
    if pattern==2:
        # Offset the pelvis along the large half-metre riser. On the
        # centreline of a terrace the player can sit with both feet planted.
        var q=fposmod((cursor+.5)*.5,1.)
        base+=rise*2.*(smoothstep(.23,.74,q)-q)+.013
    pose.y=lerpf(pose.y,base,blend)
    rig.set_bone_pose_position(0,pose)
    var torso=rig.get_bone_pose_rotation(1)
    rig.set_bone_pose_rotation(1,(torso*Quaternion(Vector3.RIGHT,(.013+.121*up+.05*effort)*blend*moving)).normalized())
    var hip=rig.get_bone_pose_rotation(0)
    for i in 2:
        var b=8+i*6
        var side=1. if i==0 else -1.
        var point=xf*Vector3(.11*side,0.,-.041)
        var slope=axis.dot(point-xf.origin)
        var near_tread=roundi(cursor+slope/run)
        var rest=height(near_tread)
        var offset=(near_tread-cursor)*run-slope
        var goal=Vector3(.114*side,rest-xf.origin.y+person.joints[b+2].y,-.041)+xf.basis.inverse()*axis*offset
        var k=moving*smoothstep(.31,.89,absf(align))
        var march=target(i,1,xf,b,person)
        if effort>.0001:march=march.lerp(target(i,2,xf,b,person),effort)
        goal=goal.lerp(march,k)
        var old=[]
        if blend<.999:
            for j in 3:old.append(rig.get_bone_pose_rotation(b+j))
        var root=rig.get_bone_global_pose(b).origin
        var foot=Quaternion(Vector3.UP,.069*side)
        person.solve(b,root,goal,Vector3(side*.069,0.,1.),hip,foot)
        if blend<.999:
            for j in 3:rig.set_bone_pose_rotation(b+j,old[j].slerp(rig.get_bone_pose_rotation(b+j),blend))
    person.torso_pose=rig.get_bone_global_pose(2)
    if person.backpack:person.backpack.transform=person.torso_pose

func height(step:int)->float:
    if step<0:return ramp[1]-.007
    if step>=count:return ramp[1]+ramp[5]-.007
    if pattern==2:return ramp[1]-.007+rise*2.*floorf((step+1.)*.5)
    if pattern==1:return ramp[1]-.007+rise*(step+1.)
    return ramp[1]-.007+rise*(step+.67)

func target(i:int,stride:int,xf:Transform3D,b:int,person)->Vector3:
    var beat=cursor/stride
    var first=floori((beat-i)*.5)*2+i
    var phase=beat-first
    var hold=.45 if stride==1 else .29
    var t=clampf((phase-hold)/(2.-hold*2.),0.,1.)
    var mix_t=t*t*(3.-2.*t)
    var a=first*stride
    var target_idx=(first+2)*stride
    var aim=lerpf(a,target_idx,mix_t)
    # A small anticipatory lift gets the toes past each vertical riser.
    var lift=sin(PI*t)
    var elev=lerpf(height(a),height(target_idx),mix_t)+lift*(.131 if stride==1 else .234)
    if pattern==2:
        elev+=lift*(.109+.062*up)
    var travel=(aim-cursor)*run*forward
    return Vector3(.112 if i==0 else -.112,elev-xf.origin.y+person.joints[b+2].y+.004,travel-.045)

