extends RefCounted
## Add a wave over the current gait. The arm solves in skeleton space, after
## retargeting, so the shoulder follows the chest while the palm stays upright.
var time:=0.
var lift:=0.
var tail:=.0
var start:=.0
var pace:=1.
var size:=1.
var rest:=Quaternion.IDENTITY
var known:=""
var waving=false
var swing:=.0
var weight:=.0
var count:=0

func update(person,dt:float,requested:bool):
    if requested and not waving:
        time=.0
        count+=1
        var style=absf(sin(person.variant*1.983+person.elapsed*.227+count*.79))
        size=.87+style*.18
        pace=.91+.14*absf(cos(style*2.71+person.stature))
        start=lift
    if not requested and waving:
        start=lift
        tail=.0
    waving=requested
    if not requested and lift<.0001:
        lift=0.
        weight=0.
        return
    time+=dt*pace
    if requested:
        lift=lerpf(start,1.,smoothstep(.012,.461,time))
    else:
        tail+=dt
        lift=start*(1.-smoothstep(.0,.47,tail))
    weight=smoothstep(.0,.48,lift)
    if person.model_name!=known:
        # Local palm basis, from the finger roots of this particular avatar.
        # A thumb-side vector and the knuckle direction make the gesture
        # independent of the relaxed pose used by the source body mesh.
        known=person.model_name
        var points=person.joints
        var up=(points[38]-points[13]).normalized()
        var across=(points[35]-points[44]).slide(up).normalized()
        rest=Basis(across,up,across.cross(up)).get_rotation_quaternion().inverse()

func captured_wave(person):
    var rig=person.rig
    var motion=person.movement
    var phase=clampf((time-.042)/1.97,.0,1.)
    var target=motion.sample_clip(motion.WAVE,phase)
    # Blend through the clavicle instead of solving a stationary shoulder.
    # Only the waving side interrupts the gait. Keep the fingers articulated.
    var mix=smoothstep(.0,.36,lift)
    for i in [1,2,3,4,11,12,13]:
        var base=rig.get_bone_pose_rotation(i)
        var factor=mix
        if i<5:factor*=.48 if i<3 else .33
        rig.set_bone_pose_rotation(i,base.slerp(target[2+i],factor).normalized())
    var tip=rig.get_bone_global_pose(13)
    var q=tip.basis.get_rotation_quaternion()
    var up=q*(person.joints[38]-person.joints[13]).normalized()
    swing=clampf(up.x*2.5,-1.,1.)
    # Palm axes vary between the source capture and the fitted fingers.
    # Turn the palm towards the observer during the greeting, keeping roll.
    var k=smoothstep(1.26,1.56,tip.origin.y*1.8/person.stature)*mix
    if k>.0:
        var arm=rig.get_bone_global_pose(12).basis.get_rotation_quaternion()
        var roll=clampf(-atan2(up.x,up.y),-.75,.75)
        var corrected=Quaternion(Vector3.BACK,roll)*Quaternion(Vector3.RIGHT,.052)*Quaternion(Vector3.UP,.087+swing*.17)*rest
        rig.set_bone_pose_rotation(13,(arm.inverse()*q.slerp(corrected,k*.82)).normalized())
    person.torso_pose=rig.get_bone_global_pose(2)

func apply(person):
    if lift<.0001:return
    if person.movement.library.size()>person.movement.WAVE:
        captured_wave(person)
        return
    var rig:Skeleton3D=person.rig
    var phase=(time-.416)*10.67
    var motion=smoothstep(.25,.51,time)*(1.-smoothstep(1.54,2.14,time))*smoothstep(.45,.99,lift)
    # The second pass is slightly smaller with a slower reversal.
    var amp=(1.-.27*smoothstep(.86,1.65,time))*size*motion
    var arm=sin(phase-.17*sin(phase))*amp
    swing=sin(phase-.76-.16*sin(phase-.56))*amp
    var dip=smoothstep(.13,.42,time)*(1.-smoothstep(.48,.82,time))
    var roll=(-.082+.025*arm)*lift
    var twist=(.145+.046*arm)*lift
    var q=Quaternion(Vector3.BACK,roll)*Quaternion(Vector3.UP,twist)
    rig.set_bone_pose_rotation(2,(rig.get_bone_pose_rotation(2)*q).normalized())
    rig.set_bone_pose_rotation(4,(Quaternion(Vector3.RIGHT,dip*lift*.113)*Quaternion(Vector3.BACK,-roll*1.28)*Quaternion(Vector3.UP,-twist*.86)*rig.get_bone_pose_rotation(4)).normalized())
    var shoulder=rig.get_bone_global_pose(11).origin
    var chest=rig.get_bone_global_pose(2).basis.get_rotation_quaternion()
    var scale=(person.joints[12].distance_to(person.joints[11])+person.joints[13].distance_to(person.joints[12]))/.529
    var along=sin(PI*lift)
    var height=.165+.019*cos(phase*2.-.26)*amp
    var offset=Vector3(-.091-.17*lift-.112*along+.093*arm,
        lerpf(-.439,height,lift),.104+.146*lift+.161*along+.033*swing)
    var elbow=Vector3(-.86-.101*arm,-.92,.073-.29*along)
    var turn=Quaternion(Vector3.BACK,-.064-.48*swing)*Quaternion(Vector3.RIGHT,.079+.143*arm)*Quaternion(Vector3.UP,.13+.229*swing)
    var before=[]
    for i in 3:before.append(rig.get_bone_pose_rotation(11+i))
    person.solve(11,shoulder,shoulder+scale*offset,elbow,chest,(turn*rest).normalized())
    # Blend the shoulder first, then the wrist. The release crosses back to
    # the CURRENT animation, including when the player starts to walk away.
    for i in 3:
        var k=smoothstep(.023*i,.77+.093*i,lift)
        rig.set_bone_pose_rotation(11+i,before[i].slerp(rig.get_bone_pose_rotation(11+i),k))
    person.torso_pose=rig.get_bone_global_pose(2)

