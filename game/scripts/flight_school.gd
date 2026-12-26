extends RefCounted
## An optional flying-club lesson. The student stays at the club when the
## session ends or the saved journey is resumed. No runway outside a lesson.
const Motion=preload("res://scripts/trainer_motion.gd")
const TrainerPlane=preload("res://scripts/trainer_plane.gd")
const Airfield=preload("res://scripts/training_strip.gd")
const CLUB=Vector3(371.,.1,91.)
const GATES=[
    [Vector3(36,16,550),14.,"离地"],
    [Vector3(223,47,462),34.,"向左转弯"],
    [Vector3(255,68,190),38.,"东区上空"],
    [Vector3(134,113,-72),45.,"主楼远望"],
    [Vector3(-165,96,-135),48.,"北侧转弯"],
    [Vector3(-348,62,119),41.,"西侧下滑"],
    [Vector3(-384,38,422),34.,"准备进近"],
    [Vector3(-264,19,550),18.,"对准跑道"]]
# +Z is the nose and +X is the left wing. Split the wings at half-span
# to account for taper and dihedral. The tyres touch the deck by design.
const PROFILES=[
    ["螺旋桨",Vector3(0,.067,2.24),Vector3(1.88,1.88,.095)],
    ["机头",Vector3(0,.024,1.42),Vector3(.866,.768,1.53)],
    ["机舱",Vector3(0,.194,.03),Vector3(1.076,1.234,1.73)],
    ["机身",Vector3(0,.071,-1.63),Vector3(.515,.566,1.685)],
    ["尾翼",Vector3(0,.242,-3.073),Vector3(3.33,.143,.855)],
    ["垂尾",Vector3(0,.814,-3.23),Vector3(.126,1.14,.72)],
    ["前轮",Vector3(0,-.917,1.46),.153],
    ["左轮",Vector3(.858,-.872,-.46),.198],
    ["右轮",Vector3(-.858,-.872,-.46),.198]]
var hero
var field
var m=Motion.new()
var active:=false
var cockpit:=false
var markers:=true
var approach:=false
var gate:=0
var probes=[]
var airborne_logged:=false
var logged:=false
var course_time:=.0

func setup(owner):
    hero=owner
    for piece in PROFILES:add_piece(piece[0],piece[1],piece[2])
    for s in [-1.,1.]:
        var label="左翼" if s>.0 else "右翼"
        add_piece(label,Vector3(s*1.42,-.128,.047),Vector3(1.98,.237,1.55),s*.064)
        add_piece(label,Vector3(s*3.55,.009,-.052),Vector3(2.34,.195,1.25),s*.064)

func add_piece(label:String,center:Vector3,size,tilt:=.0):
    var q=PhysicsShapeQueryParameters3D.new()
    if size is Vector3:
        q.shape=BoxShape3D.new()
        q.shape.size=size
    else:
        # A cuboid tyre falsely digs its back corner into the runway on rotation.
        q.shape=SphereShape3D.new()
        q.shape.radius=size
    q.collision_mask=1|4|8|32
    q.exclude=[hero.get_rid()]
    probes.append([label,Transform3D(Basis(Vector3.BACK,tilt),center),q])

func start():
    var world=hero.world
    if active:return
    if world.life.stars or world.life.down or world.life.stun>.0:
        world.announce("处理完当前状况再参加飞行社训练")
        return
    if hero.mode or hero.in_seat or hero.parkour.active or hero.water.active or hero.street.active or world.tour.active or world.course.running or world.athletics.active:
        world.announce("结束活动，步行到室外再开始训练")
        return
    if world.hands.busy():
        world.announce("先放下手里的物品")
        return
    if not hero.is_on_floor() or hero.under_roof():
        world.announce("请在室外平地上开始飞行训练")
        return
    if hero.crouching and not hero.change_height(false):return
    world.armory.holster()
    hero.dancing=false
    hero.gesture_time=.0
    hero.jump_pending=false
    hero.return_location=hero.global_position
    hero.saved_heading=hero.heading
    hero.mode=hero.PLANE
    hero.vehicle=TrainerPlane.new()
    hero.mount.add_child(hero.vehicle)
    hero.vehicle.assemble_trainer()
    hero._shape()
    hero.seat_pose()
    hero.figure.backpack.hide()
    hero.figure.position=Vector3(0,-.55,.32)
    hero.mount.position=Vector3.ZERO
    field=Airfield.new()
    world.add_child(field)
    field.prepare()
    active=true
    cockpit=false
    reset(false)
    world.announce("飞行社  ·  南侧模拟跑道 09      按住 E 加油门")

func reset(final:bool):
    m=Motion.new()
    if final:m.final_approach()
    gate=0
    logged=false
    airborne_logged=false
    course_time=.0
    approach=final
    markers=not approach
    hero.view_yaw=m.heading
    hero.view_pitch=-.142
    hero.since_look=4.
    hero.vehicle.rpm=.45 if final else .0
    place(.016)
    hero.reset_physics_interpolation()
    hero.update_camera(.016,true)
    if final:hero.world.announce("着陆练习   ·   已配平，接近跑道时按住 Q 收油")

func finish():
    active=false
    if field:
        field.queue_free()
        field=null
    hero.flight_pitch=.0
    hero.since_look=1.
    hero.mount.position=Vector3.ZERO

func input(k:int)->bool:
    match k:
        KEY_F:hero.dismount()
        KEY_X:reset(false)
        KEY_B:reset(true)
        KEY_V:
            cockpit=not cockpit
            hero.view_yaw=m.heading
            hero.view_pitch=-.14
            hero.since_look=3.
            hero.update_camera(.016,true)
        KEY_C:
            if m.failed=="":m.flaps=not m.flaps
        KEY_G:
            if not approach:markers=not markers
            else:hero.world.announce("按 X 返回跑道开始穿环")
        KEY_1,KEY_2,KEY_3,KEY_4,KEY_SPACE,KEY_E,KEY_Q,KEY_H,KEY_O,KEY_Y,KEY_F2,KEY_F3:pass
        _:return false
    return true

func collision(before:Transform3D,after:Transform3D)->String:
    var space=hero.get_world_3d().direct_space_state
    for row in probes:
        var previous=before*row[1]
        var next=after*row[1]
        var check:PhysicsShapeQueryParameters3D=row[2]
        check.transform=previous
        check.motion=next.origin-previous.origin
        if check.motion.length_squared()>.000001:
            var fraction=space.cast_motion(check)
            if fraction.size() and fraction[0]<.99999:return row[0]
        # A sweep ignores existing overlaps and cannot rotate, so test the
        # final orientation too, even when parked with the engine idling.
        check.transform=next
        check.motion=Vector3.ZERO
        if not space.intersect_shape(check,1).is_empty():return row[0]
    return ""

func log_book()->Dictionary:
    var state=hero.world.journey.state
    if not state.get("pilot_log") is Dictionary:state.pilot_log={}
    return state.pilot_log

func tally(key:String):
    var book=log_book()
    book[key]=int(book.get(key,0))+1
    hero.world.journey.pending_save=1.2

func score(previous:Vector3):
    if not airborne_logged and not approach and not m.grounded and m.altitude()>=3.:
        airborne_logged=true
        tally("takeoffs")
    if gate<GATES.size() and not approach and not m.grounded:
        var center=GATES[gate][0]
        var last=Motion.SPAWN if not gate else GATES[gate-1][0]
        var normal=(center-last).slide(Vector3.UP).normalized()
        var from=normal.dot(previous-center)
        var to=normal.dot(m.pos-center)
        if from<.0 and to>=.0:
            var at=previous.lerp(m.pos,-from/(to-from))
            if at.distance_to(center)<GATES[gate][1]:
                gate+=1
                hero.world.sound.emit("ding",.16,1.+gate*.061)
                if gate==GATES.size():
                    course_time=m.seconds
                    hero.world.announce("绕校通过   ·   对准 09 号跑道，落地刹停后记录")
    if m.stop_done and not logged:
        logged=true
        m.speed=.0
        m.power=.0
        tally("landings")
        var book=log_book()
        if approach:tally("practice")
        if gate==GATES.size():
            tally("circuits")
            book.best=minf(float(book.get("best",INF)),m.seconds)
        book.sink=m.contact_speed
        hero.world.sound.emit("mail",.2)
        hero.world.announce(("环校一圈  %.1f 秒"%m.seconds if course_time else "平稳着陆")+"   ·   已写入飞行记录")

func advance(dt:float,roll:float,stick:float,brake:bool):
    var sky=hero.world.climate
    if m.failed=="" and not logged:
        var old=Transform3D(m.frame(),m.pos)
        var grip=clampf(1.-sky.wet*.37-sky.snow*.5,.42,1.)
        m.step(dt,stick,roll,Input.get_axis("descend","ascend"),brake,grip)
        if m.failed=="":
            var part=collision(old,Transform3D(m.frame(),m.pos))
            if part!="":
                m.pos=old.origin
                m.end(part+"碰撞")
        if m.failed!="":hero.world.sound.emit("click",.16,.74)
        else:score(old.origin)
    place(dt)

func place(dt:float):
    hero.global_position=m.pos
    hero.heading=m.heading
    hero.bank=m.bank
    hero.flight_pitch=m.pitch
    hero.ground_speed=m.speed
    hero.velocity=m.velocity()
    hero.rotation.y=m.heading
    hero.mount.rotation=Vector3(-m.pitch,.0,m.bank)
    if hero.since_look>.67:
        hero.view_yaw=lerp_angle(hero.view_yaw,m.heading,1.-exp(-dt*5.))
        hero.view_pitch=lerpf(hero.view_pitch,m.pitch*.45-.148,1.-exp(-dt*3.6))
    hero.vehicle.pose_plane(m,hero,dt,cockpit)
    field.update(self,dt)

func camera(cam:Camera3D,dt:float,snap:bool):
    var t:Transform3D=hero.mount.global_transform if snap else hero.mount.get_global_transform_interpolated()
    hero.vehicle.show()
    hero.figure.visible=not cockpit
    if cockpit:
        var eye=t*Vector3(.0,.667,.328)
        cam.global_position=eye
        cam.look_at(eye+t.basis.z-t.basis.y*.133,t.basis.y)
        cam.fov=77.
        return
    var dir=hero.forward(hero.view_yaw)*cos(hero.view_pitch)+Vector3.UP*sin(hero.view_pitch)
    var pivot=t.origin+Vector3.UP*.956
    var boom=12.7*hero.zoom
    var ray=PhysicsRayQueryParameters3D.create(pivot,pivot-dir*boom,1,[hero.get_rid()])
    var hit=hero.get_world_3d().direct_space_state.intersect_ray(ray)
    var length=boom if hit.is_empty() else maxf(.22,pivot.distance_to(hit.position)-.21)
    if snap or length<hero.follow_length:hero.follow_length=length
    else:hero.follow_length=lerpf(hero.follow_length,length,1.-exp(-dt*7.))
    cam.global_position=pivot-dir*hero.follow_length
    if cam.global_position.y<.39:cam.global_position.y=.39
    cam.look_at(pivot+dir*2.9,Vector3.UP)
    if hero.world.archive.preference.motion:cam.rotate_object_local(Vector3.BACK,-m.bank*.19)
    cam.fov=58.+4.*smoothstep(17.,47.,m.speed)

func inspect()->Dictionary:
    var book=log_book()
    return {"trainer":active,"air_wheels":m.grounded,"landing_practice":approach,"air_landed":m.landed,"air_stopped":m.stop_done,
        "on_strip":m.on_strip(),"altitude":m.altitude(),"throttle_pct":roundi(100.*m.power),"air_gate":gate,"air_error":m.failed,
        "air_flaps":m.flaps,"air_stall":m.stall,"cockpit":cockpit,"air_bank":rad_to_deg(m.bank),"air_pitch":rad_to_deg(m.pitch),
        "air_climb":m.climb,"air_impact":m.contact_speed,"land_count":book.get("landings",0),"takeoff_count":book.get("takeoffs",0),
        "circuits":book.get("circuits",0)}
