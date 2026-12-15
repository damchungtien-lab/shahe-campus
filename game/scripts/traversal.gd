extends RefCounted
## The same capsule sweeps are used in the preview, in the player motion and
## in the all-building excursion tests. A blocked action stays on this side.
const UP=Vector3.UP
const CELL=11.
var hero
var world
var windows={}
var window_requested=false
var active=false
var climb=preload("res://scripts/ledge_motion.gd").new()
var through=false
var start=Vector3.ZERO
var finish=Vector3.ZERO
var footplant=Vector3.ZERO
var approach_time:=.0
var hand_contact=Vector3.ZERO
var ledge=Vector3.ZERO
var direction=Vector3.ZERO
var takeoff=Vector3.ZERO
var phase:=0.
var duration:=.62
var height:=.0
var release:=.0
var cooldown:=.0
var cleared:=0
var crossed:=0
var last_kind:=""
var shape=CapsuleShape3D.new()
var query=PhysicsShapeQueryParameters3D.new()
var blocked:=0
var air:=.0
var fall_mix:=.0
var absorb:=.0
var last_impact:=.0

func grid(p:Vector3)->Vector2i:return Vector2i(floori(p.x/CELL),floori(p.z/CELL))

func setup(root,traveller):
    world=root
    hero=traveller
    shape.radius=.327
    shape.height=1.28
    query.shape=shape
    query.collision_mask=5|8
    query.exclude=[hero.get_rid()]
    for row in world.metadata.get("window_bays",[]):
        var p=Vector3(row[0],row[1],row[2])
        var cell=grid(p)
        if not windows.has(cell):windows[cell]=[]
        windows[cell].append([p,hero.forward(row[3]),float(row[4]),float(row[5]),float(row[6]),int(row[7]),int(row[8])])

func cancel():
    if climb.stage!="":
        climb.clear()
        hero.figure.manual_grip=Vector2(-1.,-1.)
        hero.crouching=false
        hero._shape()
    active=false
    window_requested=false
    cooldown=.0
    phase=.0
    air=.0
    absorb=.0
    fall_mix=.0

func near_sash(p:Vector3,aim:Vector3=Vector3.ZERO)->Array:
    var at=grid(p)
    for i in range(-1,2):
        for j in range(-1,2):
            var key=at+Vector2i(i,j)
            if not windows.has(key):continue
            for item in windows[key]:
                var d=p-item[0]
                if absf(d.y)>.44 or d.length_squared()>5.34:continue
                var face=item[1]
                var along=d.dot(face)
                var cross=absf(d.dot(face.cross(UP)))
                if cross>.758 or absf(along)>2.04:continue
                var inward=face*(-1. if along>.0 else 1.)
                if aim!=Vector3.ZERO and aim.dot(inward)<.53:continue
                return [item[0],inward,item[2],item[3],item[5],item[6]]
    return []

func ray(a:Vector3,b:Vector3)->Dictionary:
    var q=PhysicsRayQueryParameters3D.create(a,b,5|8,[hero.get_rid()])
    return hero.get_world_3d().direct_space_state.intersect_ray(q)

func sample(t:float)->Vector3:
    # Compress before pushing off, clear the leading edge, then continue with
    # the carried horizontal velocity. Only the support phase is constrained.
    var q=clampf((t-.146)/.854,0.,1.)
    var slide=q*q*(1.87-.87*q)
    var p=footplant.lerp(finish,slide)
    var rise=smoothstep(.098,.449,t)
    p.y=lerpf(start.y,height+.08,rise)+.118*sin(PI*smoothstep(.31,1.,t))
    return p

func ready_at(p:Vector3)->bool:
    query.transform=Transform3D(Basis.IDENTITY,p+UP*(shape.height*.5+.024))
    return hero.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func corridor()->bool:
    for i in range(1,7):
        if not ready_at(start.lerp(footplant,i/6.)):return false
    for i in range(1,25):
        var pos=sample(i/24.)
        if not ready_at(pos):return false
    return true

func plan_sash(info:Array)->bool:
    start=hero.global_position
    through=true
    direction=info[1]
    height=info[2]
    finish=info[0]+direction*1.08
    finish.y=height+.08
    var indoor=world.wings.locate(start)>=0
    var gap=.904 if indoor else .602
    var offset=minf(gap,(info[0]-start).dot(direction))
    footplant=info[0]-direction*offset
    footplant.y=start.y
    ledge=info[0]-direction*(.652 if indoor else .325)
    ledge.y=height
    if info[3]-height<1.48 or height-start.y>1.23:return false
    return corridor()

func plan_obstacle(aim:Vector3)->bool:
    start=hero.global_position
    through=false
    var reach=1.07+clampf(hero.ground_speed*.076,.0,.43)
    var hit:Dictionary
    for level in [.505,.814,1.065,.316]:
        var from=start+UP*level
        hit=ray(from,from+aim*reach)
        if not hit.is_empty() and absf(hit.normal.y)<.48:break
        hit={}
    if hit.is_empty():return false
    direction=aim
    var edge=(hit.position-start).dot(aim)
    var approach=start+aim*(edge+.046)
    var top=ray(approach+UP*1.551,approach+UP*.15)
    if top.is_empty() or top.normal.y<.73:return false
    height=top.position.y
    if height-start.y<.32 or height-start.y>1.482:return false
    ledge=top.position
    footplant=start+aim*maxf(.0,edge-.566)
    # Detect the rear of a low obstacle. Long broad obstacles become
    # climbable landings instead of dragging the player across their length.
    var far=.0
    for at in range(1,11):
        var pos=approach+aim*(at*.16)
        var sample_top=ray(pos+UP*1.76,pos+UP*.145)
        if sample_top.is_empty() or sample_top.position.y<height-.245:
            far=at*.16
            break
        height=maxf(height,sample_top.position.y)
        if height-start.y>1.482:return false
    var depth=far+.47 if far>.0 and far<1.26 else .72
    finish=approach+aim*depth
    finish.y=height+.08
    return corridor()

func attempt(aim:Vector3,manual:bool)->bool:
    window_requested=false
    if cooldown>0. or not hero.is_on_floor() or world.life.stun>0. or world.course.running:return false
    var info=near_sash(hero.global_position,Vector3.ZERO if manual else aim)
    if manual and info.is_empty():return false
    if info.is_empty() and climb.try_grab(self,aim):return true
    if not (plan_sash(info) if not info.is_empty() else plan_obstacle(aim)):
        if not info.is_empty():
            blocked+=1
            if manual:world.announce("窗台另一侧空间不足")
        return false
    world.hands.interrupt()
    takeoff=hero.velocity
    var speed=Vector2(takeoff.x,takeoff.z).length()
    var dist=Vector2(finish.x-start.x,finish.z-start.z).length()
    release=clampf(speed*.845,1.57 if through else 1.05,6.61)
    approach_time=start.distance_to(footplant)/clampf(speed+3.91,3.91,7.1)
    duration=clampf(.415+.071*dist+.063*(height-start.y)-.018*speed,.406,.73)
    hero.change_height(true)
    hero.collider.shape.height=shape.height
    hero.collider.position.y=shape.height*.5
    hero.gesture_time=.0
    hero.dancing=false
    hero.jump_pending=false
    hero.velocity=Vector3.ZERO
    hero.steps.reset()
    hero.mount.position.y=.0
    hero.figure.carrying=""
    phase=.0
    active=true
    air=.0
    absorb=.0
    fall_mix=.0
    return true

func end_vault(passed:bool):
    active=false
    cooldown=.215
    hero.crouching=not hero._can_fit(hero.global_position,false,hero.heading)
    hero._shape()
    hero.figure.movement.clear()
    if passed:
        cleared+=1
        if through:crossed+=1
        last_kind="window" if through else "vault"
    hero.velocity=direction*(release if passed else -.53)-UP*.94
    hero.ground_speed=release if passed else .53
    # Clear the CharacterBody floor flag for the ensuing ballistic leg.
    hero.move_and_slide()

func advance(dt:float):
    if climb.stage!="":
        climb.step(self,dt)
        return
    if approach_time>.0:
        var from=hero.global_position
        var step=from.lerp(footplant,minf(1.,dt/approach_time))
        var dist=from.distance_to(step)
        var stop=hero.move_and_collide(step-from,false,.001)
        if stop and hero.global_position.distance_to(step)>.056:
            blocked+=1
            end_vault(false)
            return
        hero.heading=rotate_toward(hero.heading,atan2(direction.x,direction.z),dt*17.)
        hero.rotation.y=hero.heading
        hero.figure.animate(dt,dist/maxf(dt,.0001),"walk")
        approach_time=maxf(0.,approach_time-dt)
        return
    phase=minf(1.,phase+dt/duration)
    hero.heading=lerp_angle(hero.heading,atan2(direction.x,direction.z),1.-exp(-dt*24.))
    hero.rotation.y=hero.heading
    var next=sample(phase)
    var delta=next-hero.global_position
    if delta.length_squared()>.0000001:
        var stop=hero.move_and_collide(delta,false,.004)
        if stop and hero.global_position.distance_squared_to(next)>.005:
            blocked+=1
            end_vault(false)
            return
    pose(dt)
    if phase>=1.:end_vault(true)

func pose(dt:float):
    var person=hero.figure
    var rig=person.rig
    var t=phase
    person.animate(dt,.0,"jump")
    var bend=smoothstep(.0,.126,t)*(1.-smoothstep(.83,1.08,t))
    var lift=smoothstep(.114,.342,t)*(1.-smoothstep(.64,1.04,t))
    var turn=.23*sin(PI*t)
    var hip=person.joints[0]+Vector3(.052*lift,-.184*bend-.205*lift,-.052*bend)
    var root=Quaternion(UP,turn)*Quaternion(Vector3.RIGHT,.405*bend)*Quaternion(Vector3.BACK,-.108*lift)
    rig.set_bone_pose_position(0,hip)
    rig.set_bone_pose_rotation(0,root)
    rig.set_bone_pose_rotation(1,Quaternion(Vector3.RIGHT,.239*bend))
    rig.set_bone_pose_rotation(2,Quaternion(Vector3.RIGHT,.293*bend)*Quaternion(UP,-turn))
    rig.set_bone_pose_rotation(3,Quaternion(Vector3.RIGHT,-.275*bend))
    rig.set_bone_pose_rotation(4,Quaternion(Vector3.RIGHT,-.234*bend))
    for i in 2:
        var side=1. if i==0 else -1.
        var knee=8+6*i
        var stance=hip+root*(person.joints[knee]-person.joints[0])
        var curl=smoothstep(.095+.107*i,.391+.141*i,t)*(1.-smoothstep(.654+.056*i,1.08,t))
        var foot=Vector3(.138*side,.091+.117*curl,side*.121+(.092 if i==0 else -.289)*curl+.15*(t-.4))
        person.solve(knee,stance,foot,Vector3(.342*side,.17,1.),root,Quaternion(Vector3.RIGHT,lerpf(.098,.613,curl)))
        var lock=smoothstep(.0,.124,t)*(1.-smoothstep(.362+.045*i,.563+.071*i,t))
        var hand=ledge+UP*.053+direction*(.118*i)+hero.right(hero.heading)*(-side*.298)
        person.reach_world(hand,lock,i==0)
        if i==1:hand_contact=rig.to_global(rig.get_bone_global_pose(13).origin)-hand
    attach_pack(person)

func attach_pack(person):
    if not person.backpack:return
    var torso=person.rig.get_bone_global_pose(2)
    person.backpack.transform=torso

func landed(speed:float):
    last_impact=speed
    if speed>3.7:absorb=clampf(.027*speed,.16,.42)
    air=.0

func air_pose(dt:float):
    var person=hero.figure
    var rig=person.rig
    if hero.is_on_floor():
        air=.0
        fall_mix=move_toward(fall_mix,.0,dt*6.)
    else:
        air+=dt
        fall_mix=lerpf(fall_mix,smoothstep(4.,10.,-hero.velocity.y),1.-exp(-dt*7.))
    if fall_mix>.001:
        for i in 2:
            var side=1. if i==0 else -1.
            var p=Vector3(side*.69,1.343+side*.08*cos(air*8.),.209)
            person.reach_world(rig.to_global(p),fall_mix*.87,i==0)
    if absorb>.0:
        absorb=maxf(.0,absorb-dt)
        if not hero.is_on_floor():return
        var gain=smoothstep(.0,.32,absorb)
        var original=rig.get_bone_pose_position(0)
        var feet=[rig.get_bone_global_pose(10),rig.get_bone_global_pose(16)]
        rig.set_bone_pose_position(0,original-UP*(gain*.161))
        rig.set_bone_pose_rotation(1,Quaternion(Vector3.RIGHT,.164*gain)*rig.get_bone_pose_rotation(1))
        for i in 2:
            var a=8+6*i
            var origin=rig.get_bone_global_pose(a).origin
            person.solve(a,origin,feet[i].origin,Vector3(.07 if not i else -.07,.0,1.),
                rig.get_bone_pose_rotation(0),feet[i].basis.get_rotation_quaternion())
        attach_pack(person)

