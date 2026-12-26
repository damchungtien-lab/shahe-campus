extends RefCounted
## One upper-body action layered on top of the fitted walk/run clips.
## Local +Z faces the player, +X is the officer's left.
var signal_weight:=.0
var hold_weight:=.0
var palms=[]
var contact:=Vector3.ZERO
var clearance:=Vector3.ZERO
var sleeve:=5
var standoff:=.0
var starts:=0
var trailing: Array[Quaternion]=[]
const ARM_BONES=[5,6,7,11,12,13]
const GRIP_RIGHT=Vector3(-.041,-.017,-.073)
const GRIP_LEFT=Vector3(.047,-.031,-.031)

func fit(person):
    # The fitted wrists have different rest axes. Derive an upright open
    # palm from each mesh's knuckle line instead of bending the forearm.
    var p=person.joints
    standoff=p[11].distance_to(p[12])+p[12].distance_to(p[13])+.156
    for side in 2:
        var base=17+15*side
        var fingers=(p[base+6]-p[7+6*side]).normalized()
        var across=(p[base+3]-p[base+12]).slide(fingers).normalized()
        palms.append(Basis(across,fingers,across.cross(fingers)).get_rotation_quaternion().inverse())

func palm(left:bool,fingers:Vector3,normal:Vector3)->Quaternion:
    var y=fingers.normalized()
    var z=normal.slide(y).normalized()*(-1. if left else 1.)
    return (Basis(y.cross(z),y,z).get_rotation_quaternion()*palms[0 if left else 1]).normalized()

func arm(person,left:bool,wrist:Vector3,pole:Vector3,rotation:Quaternion,weight:float):
    var rig=person.rig
    var first=5 if left else 11
    var shoulder=rig.get_bone_global_pose(first).origin
    var upper=person.joints[first].distance_to(person.joints[first+1])
    var lower=person.joints[first+1].distance_to(person.joints[first+2])
    var before=[]
    for i in 3:before.append(rig.get_bone_pose_rotation(first+i))
    # Leave a small elbow bend even if the subject is retreating.
    var goal=shoulder+(wrist-shoulder).limit_length(upper+lower-.023)
    var chest=rig.get_bone_global_pose(2).basis.get_rotation_quaternion()
    person.solve(first,shoulder,goal,pole,chest,rotation)
    for i in 3:
        var k=smoothstep(.055*i,1.,weight)
        var pose=rig.get_bone_pose_rotation(first+i)
        rig.set_bone_pose_rotation(first+i,before[i].slerp(pose,k).normalized())

func draw(person,grip:Vector3,axis:Basis,lift:float):
    if palms.is_empty():fit(person)
    var rig=person.rig
    var local=rig.global_basis.inverse()*axis
    var right=rig.to_local(grip+axis*GRIP_RIGHT)
    var left=rig.to_local(grip+axis*GRIP_LEFT)
    var ready=rig.get_bone_global_pose(5).origin+Vector3(-.063,-.212,.264)
    # Pass the free hand through a chest-high rest. Its path should not
    # dip towards the hip when the underlying stride changes walk clips.
    var join=smoothstep(.28,.91,lift)
    var firing=palm(false,local*Vector3(.08,.05,1.),local*Vector3(1.,-.12,.0))
    var help=palm(true,local*Vector3(-.28,.10,1.),local*Vector3(-.94,.3,-.08))
    var wait=palm(true,Vector3(-.61,.34,1.),Vector3(-1.,.06,.0))
    arm(person,false,right,Vector3(-.63,-1.,-.46),firing,minf(1.,lift/.54))
    arm(person,true,ready.lerp(left,join),Vector3(.53,-1.,-.6),wait.slerp(help,join),minf(1.,lift/.51))
    person.manual_grip=Vector2(lerpf(.56,.85,join),lerpf(.57,.94,smoothstep(.0,.44,lift)))

# Only the final arm layer is filtered. The capture bank, planted feet and
# contact solver see the untouched base clip on the next simulation tick.
func settle(a,dt:float):
    if a.on_bike or a.down or a.stagger>.0:
        trailing.clear()
        return
    var rig=a.person.rig
    var tracking=smoothstep(.48,.96,maxf(a.lift,signal_weight))
    var follow=lerpf(1.-exp(-dt*21.),1.,tracking)
    # The walk-to-run blend can reverse the arm swing in a few frames.
    # Ease that acceleration while keeping the settled contact pose precise.
    var swing=1.-.21*smoothstep(2.,3.35,a.jogging)*(1.-tracking)
    for i in ARM_BONES.size():
        var bone=ARM_BONES[i]
        var desired=rig.get_bone_pose_rotation(bone)
        if i>=trailing.size():
            trailing.append(desired)
            continue
        var last=trailing[i]
        var rate=[5.65,7.35,9.4][i%3]*swing
        var step=minf(follow,rate*dt/maxf(.00001,last.angle_to(desired)))
        trailing[i]=last.slerp(desired,step).normalized()
        rig.set_bone_pose_rotation(bone,trailing[i])

# With a carried object the subject can raise one elbow across the chest.
# Fit the curled fingertips to the actual upper-arm capsules before the
# velocity limiter. Pushing the wrist as a whole keeps finger lengths intact.
func separate(person,subject,space:Transform3D,tangent:Vector3)->Vector3:
    var best=.088
    var normal=tangent
    var rig=person.rig
    for shoulder in [5,11]:
        var start=space*subject.get_bone_global_pose(shoulder).origin
        var end=space*subject.get_bone_global_pose(shoulder+1).origin
        for tip in [37,40,43,46]:
            var finger=rig.get_bone_global_pose(tip)
            var distal=person.joints[tip]-person.joints[tip-1]
            for p in [rig.get_bone_global_pose(tip-1).origin,finger.origin,finger*(distal*.72)]:
                var offset=p-Geometry3D.get_closest_point_to_segment(p,start,end)
                var gap=offset.length()
                if gap>=best:continue
                best=gap
                normal=offset.normalized() if offset.dot(tangent)>gap*.32 else tangent
    return normal*(.088-best)

func update(a,hero,dt:float,signal_stop:bool,pressure:float):
    var person=a.person
    person.gather_fingers=.0
    if a.down or a.on_bike or a.stagger>.0:
        signal_weight=.0
        hold_weight=.0
        return
    if a.lift>.0:return
    if signal_stop and signal_weight==.0:starts+=1
    signal_weight=move_toward(signal_weight,1. if signal_stop else .0,dt/(.48 if signal_stop else .39))
    if signal_weight<=.0:
        hold_weight=.0
        return
    if palms.is_empty():fit(person)
    var rig=person.rig
    var reach=hero.mode==0 and signal_stop and pressure>.0 and a.planted
    var follow=smoothstep(.18,.73,pressure) if reach else .0
    hold_weight=move_toward(hold_weight,follow,dt*2.41)
    var k=smoothstep(.0,1.,signal_weight)
    var grip=hold_weight
    # Move the weight forward first, then the shoulder, elbow and fingers.
    # Do not feed the previous IK result back into the capture clips.
    var yaw=(.13+.052*grip)*k
    var pitch=(.038+.123*grip)*k
    var turn=Quaternion(Vector3.UP,yaw)*Quaternion(Vector3.RIGHT,pitch)
    rig.set_bone_pose_rotation(2,(turn*rig.get_bone_pose_rotation(2)).normalized())
    var look=Quaternion(Vector3.UP,-yaw*.82)*Quaternion(Vector3.RIGHT,-pitch*.62)
    rig.set_bone_pose_rotation(3,(look*rig.get_bone_pose_rotation(3)).normalized())
    person.torso_pose=rig.get_bone_global_pose(2)
    var right=rig.get_bone_global_pose(11).origin
    var left=rig.get_bone_global_pose(5).origin
    var scale_=person.stature/1.75
    # The lead arm makes a single stop sign. At arm's length settle
    # towards the nearest upper arm, never tracking a moving hand or gun.
    var stop=right+Vector3(.058,-.036,.372)*scale_
    var subject=hero.figure.rig
    var shoulders=rig.global_transform.affine_inverse()*subject.global_transform
    var aim=shoulders*subject.get_bone_global_pose(sleeve).origin
    var other=shoulders*subject.get_bone_global_pose(16-sleeve).origin
    # Keep the same sleeve around a side-on turn until the other one is
    # clearly closer. Avoid alternating between arms every stride.
    var bias=.074 if grip>.01 else .015
    if other.distance_to(stop)+bias<aim.distance_to(stop):
        sleeve=16-sleeve
        aim=other
    var elbow=shoulders*subject.get_bone_global_pose(sleeve+1).origin
    aim=aim.lerp(elbow,.31)
    var open=palm(false,Vector3(-.091,1.,.32),Vector3(.16,-.28,1.))
    var secure=palm(false,Vector3(.035,-.02,1.),Vector3(.96,-.21,.18))
    # Approach the outside tangent of the upper arm with the pads of the
    # curled fingers. A fixed lateral clamp misses a side-on subject.
    var extended=smoothstep(.65,.75,aim.z)
    var tangent=Vector3(lerpf(-.83,-.44,extended),.0,lerpf(-.56,-.90,extended))
    tangent=tangent.slide((elbow-aim).normalized()).normalized()
    var pad=secure*(person.joints[40]-person.joints[13])+Vector3(.04,-.008,-.006)*scale_
    aim+=tangent*.088-pad
    aim.x=clampf(aim.x,-.397,.035)
    aim.y=clampf(aim.y,right.y-.28,right.y+.026)
    aim.z=clampf(aim.z,.23,.59)
    if grip<=.001:contact=aim
    else:contact=contact.move_toward(contact.lerp(aim,1.-exp(-dt*11.)),dt*.84)
    var front=stop.lerp(contact,grip)
    front.y+=.025*sin(grip*PI)
    var wrist=open.slerp(secure,grip)
    arm(person,false,front,Vector3(-.54,-1.,-.45),wrist,signal_weight)
    if grip<=.26:clearance=Vector3.ZERO
    else:
        var limit=smoothstep(.26,.88,grip)
        var shift=Vector3.ZERO
        for pass_id in 3:
            var correction=separate(person,subject,shoulders,tangent)
            if correction.length_squared()<.000004:break
            shift=(shift+correction*limit).limit_length(.096)
            arm(person,false,front+shift,Vector3(-.54,-1.,-.45),wrist,signal_weight)
        var rate=lerpf(.56,.126,smoothstep(.76,.95,grip))
        clearance=clearance.move_toward(shift,dt*rate)
        arm(person,false,front+clearance,Vector3(-.54,-1.,-.45),wrist,signal_weight)
    # Keep the other elbow close to the ribs. It comes forward slightly
    # after the signal without mirroring the active hand.
    var support=smoothstep(.13,.96,grip)
    var guard=left+Vector3(-.069,-.295,.204).lerp(Vector3(-.073,-.246,.263),support)*scale_
    var ready=palm(true,Vector3(-.68,.36,1.),Vector3(-1.,-.07,-.18))
    var brace=palm(true,Vector3(-.52,.41,1.),Vector3(-1.,.21,.06))
    arm(person,true,guard,Vector3(.52,-1.,-.78),ready.slerp(brace,support),signal_weight)
    person.gather_fingers=k*lerpf(.62,.94,grip)
    person.manual_grip=Vector2(lerpf(.61,.53,support),lerpf(.035,.24,grip))
