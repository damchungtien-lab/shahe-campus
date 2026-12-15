extends RefCounted
## Static wall contacts only. Keep the climbing state local to the existing
## traversal controller so water, input, falls and teleports have one owner.
const UP=Vector3.UP
var stage:=""
var command:=""
var grip:=.0
var grabs:=0
var hang:Vector3
var top:Vector3
var over:=false
var age:=.0
var flight:=.0
var rise:=.0
var wall:RID

func clear():
    stage=""
    command=""
    age=.0
    grip=.0

func supports(v,edge:Vector3)->bool:
    var side=v.direction.cross(UP)
    for s in [-1.,0.,1.]:
        var hand=edge+side*.259*s
        var face=hand-UP*.19
        var hit=v.ray(face-v.direction*.24,face+v.direction*.11)
        if hit.is_empty() or hit.rid!=wall or hit.normal.dot(v.direction)>-.91:return false
        var p=hand+v.direction*.051
        var cap=v.ray(p+UP*.18,p-UP*.09)
        if cap.is_empty() or cap.normal.y<.88 or absf(cap.position.y-edge.y)>.055:return false
    return true

func try_grab(v,aim:Vector3)->bool:
    var h=v.hero
    if h.crouching or h.world.hands.held or aim.length_squared()<.9:return false
    var from=h.position+UP*1.37
    var hit=v.ray(from,from+aim*1.08)
    if hit.is_empty() or not hit.collider is StaticBody3D or hit.normal.dot(aim)>-.77 or absf(hit.normal.y)>.12:return false
    var inward=-(hit.normal*Vector3(1,0,1)).normalized()
    var test=hit.position+inward*.058
    var lip=v.ray(test+UP*1.55,test+UP*.064)
    if lip.is_empty() or lip.normal.y<.88 or lip.rid!=hit.rid:return false
    var height=lip.position.y-h.position.y
    if height<1.49 or height>2.76:return false
    v.direction=inward
    wall=hit.rid
    var edge=lip.position-inward*.058
    if not supports(v,edge):return false
    var target=edge-inward*.415-UP*minf(1.865,height-.045)
    if not v.ready_at(target):return false
    clear()
    hang=target
    v.ledge=edge
    v.height=edge.y
    v.start=h.position
    v.through=false
    v.approach_time=.0
    v.phase=.0
    v.active=true
    stage="reach"
    rise=hang.y-h.position.y
    flight=maxf(.21,sqrt(2.*rise/9.81))
    h.world.hands.interrupt()
    h.change_height(true)
    h.collider.shape.height=v.shape.height
    h.collider.position.y=v.shape.height*.5
    h.steps.reset()
    h.jump_pending=false
    h.gesture_time=.0
    h.figure.carrying=""
    h.velocity=Vector3.ZERO
    h.ground_speed=.0
    h.mount.position.y=.0
    return true

func pull_path(v,t:float)->Vector3:
    var u=smoothstep(.0,.704,t)
    var p=hang.lerp(top,smoothstep(.654,1.,t))
    p.y=lerpf(hang.y,top.y,u)+.082*sin(PI*t)
    return p

func plan_pull(v)->bool:
    var probe=v.ledge+v.direction*.54
    var back=v.ray(probe+UP*.42,probe-UP*.25)
    over=back.is_empty()
    top=v.ledge+v.direction*(1.03 if over else .55)+UP*.055
    if not over:
        if back.normal.y<.84 or absf(back.position.y-v.height)>.095:return false
        top.y=back.position.y+.055
    for i in range(1,31):
        if not v.ready_at(pull_path(v,i/30.)):return false
    return true

func detach(v,success:bool):
    var h=v.hero
    clear()
    h.figure.manual_grip=Vector2(-1.,-1.)
    v.release=1.38 if over else .38
    v.end_vault(success)
    if success:v.last_kind="wall" if over else "climb"
    v.cooldown=.32

func step(v,dt:float):
    var h=v.hero
    age+=dt
    var pos=h.position
    var target=pos
    var yaw=atan2(v.direction.x,v.direction.z)
    h.heading=rotate_toward(h.heading,yaw,dt*16.)
    h.rotation.y=h.heading
    if h.world.life.stun>.0:
        detach(v,false)
        return
    if stage=="reach":
        var t=clampf(age/flight,.0,1.)
        target=v.start.lerp(hang,t)
        target.y=v.start.y+rise*t+.5*9.81*flight*flight*t*(1.-t)
    elif stage=="hang":
        var move=Input.get_axis("left","right")
        grip-=dt*(1.+.48*absf(move))
        if command=="drop" or grip<=.0 or not supports(v,v.ledge):
            detach(v,false)
            return
        if command=="up":
            command=""
            if plan_pull(v):
                stage="pull"
                age=.0
            else:h.world.announce("墙顶空间不足，可横移或按 X 松手")
        elif absf(move)>.01:
            var delta=h.right(yaw)*move*dt*.94
            if supports(v,v.ledge+delta) and v.ready_at(hang+delta):
                v.ledge+=delta
                hang+=delta
                target=hang
    elif stage=="pull":
        v.phase=clampf(age/1.08,.0,1.)
        target=pull_path(v,v.phase)
    if target.distance_squared_to(pos)>.0000001:
        # The first upward slide clears the body's floor state. Later
        # steps stop on obstruction instead of sliding past a wall corner.
        var blocked=false
        if stage=="reach" and age<=dt:
            h.velocity=(target-pos)/dt
            blocked=h.move_and_slide()
            h.velocity=Vector3.ZERO
        else:
            blocked=h.move_and_collide(target-pos,false,.001)!=null
        if blocked and h.position.distance_to(target)>.016:
            v.blocked+=1
            detach(v,false)
            return
    if stage=="reach" and age>=flight:
        stage="hang"
        grip=10.
        grabs+=1
        age=.0
    pose(v,dt)
    if stage=="pull" and v.phase>=1.:detach(v,true)

func pose(v,dt:float):
    var hero=v.hero
    var person=hero.figure
    person.animate(dt,.0,"jump")
    var rig=person.rig
    var t=v.phase
    var tuck=smoothstep(.18,.57,t)*(1.-smoothstep(.77,1.,t))
    var tilt=Quaternion(Vector3.RIGHT,.04+.68*tuck)
    var hip=person.joints[0]+Vector3(0,-.36*tuck,.0)
    rig.set_bone_pose_position(0,hip)
    rig.set_bone_pose_rotation(0,tilt)
    for bone in [1,2,3,4]:rig.set_bone_pose_rotation(bone,Quaternion.IDENTITY)
    var lock=smoothstep(.0,.68,age/flight) if stage=="reach" else 1.-smoothstep(.38,.7,t)
    person.manual_grip=Vector2.ONE*.79*lock
    for i in 2:
        var side=1. if i==0 else -1.
        var leg=8+i*6
        var stance=hip+tilt*(person.joints[leg]-person.joints[0])
        var curl=.09+.13*i+.25*tuck+.024*sin(age*3.+PI*i)
        var foot=Vector3(.15*side,.09+curl,.12-.12*i-.22*tuck)
        person.solve(leg,stance,foot,Vector3(side*.48,.37,.72),tilt,Quaternion(Vector3.RIGHT,.35+.48*tuck))
        var hand=v.ledge+UP*.042+v.direction*.05-hero.right(hero.heading)*side*.259
        person.reach_world(hand,lock,i==0)
        if i==1:v.hand_contact=rig.to_global(rig.get_bone_global_pose(13).origin)-hand if lock>.85 else Vector3.ZERO
    v.attach_pack(person)
