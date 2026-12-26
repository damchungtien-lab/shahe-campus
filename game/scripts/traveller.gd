extends CharacterBody3D
const Person=preload("res://scripts/person.gd")
const Vehicle=preload("res://scripts/vehicle.gd")
const Shapes=preload("res://scripts/objects.gd")
const Fixture=preload("res://scripts/street_fixture.gd")
const Clearance=preload("res://scripts/body_clearance.gd")
var space_check=Clearance.new()
const WALK:=0
const BIKE:=1
const CAR:=2
const PLANE:=3
const HOME=Vector3(2.65,.145,268.8)
var world
var school=preload("res://scripts/flight_school.gd").new()
var road=preload("res://scripts/road_motion.gd").new()
var parkour=preload("res://scripts/traversal.gd").new()
var steps=preload("res://scripts/stair_motion.gd").new()
var water=preload("res://scripts/swimmer.gd").new()
var cam:Camera3D
var figure=Person.new()
var cast_shadow:MeshInstance3D
var mount:Node3D
var vehicle
var street=preload("res://scripts/street.gd").new()
var summons={}
var park_time:=.0
var stopping:=false
var leave_from:Transform3D
var leave_fov:=.0
var collider:=CollisionShape3D.new()
var mode:=0
var ground_speed:=0.
var heading:=PI
var view_yaw:=PI
var view_pitch:=-.137
var flight_pitch:=0.
var bank:=0.
var steering:=0.
var zoom:=1.
var impulse:=0.
var jump_pending:=false
var recovery:=0.
var since_look:=0.
var previous_location:=HOME
var return_location:=HOME
var saved_heading:=PI
var distance_moved:=0.
var active:=true
var photo:=false
var filming:=false
var in_seat:=false
var gesture:=""
var gesture_time:=0.
var action_focus:=Vector3.ZERO
var free_mouse:=false
var fps_cam:=false
var photo_offset:=Vector3.ZERO
var photo_fov:=49.
var crouching:=false
var dancing:=false
var last_speed:=0.
var seat_return:=HOME
var initialised:=false
var collision_timer:=0.
var follow_length:=4.
var watch_time:=0.
var wheel_drag:=0.
var ground_mat_id:=0
var pose_height:=0.
var audience:=0.
var shot_view:=.0
var no_auto:=false
signal notice(message)
signal moved(mode,metres)
signal footfall(is_running)
signal landed(impact:float)
signal collided

func initialise(root,camera:Camera3D):
    world=root
    space_check.setup(self)
    school.setup(self)
    road.setup(root,self)
    parkour.setup(root,self)
    water.initialize(self,root)
    street.initialize(self,root)
    steps.prepare(world.metadata.get('step_ramps',[]))
    cam=camera
    name="Traveller"
    collision_mask=1|8
    add_child(collider)
    _shape()
    # Loose street furniture must never carry the vehicle as a moving platform.
    platform_floor_layers=0
    platform_on_leave=CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING
    floor_snap_length=.34
    floor_max_angle=deg_to_rad(49.)
    max_slides=6
    safe_margin=.012
    mount=Node3D.new()
    add_child(mount)
    mount.add_child(figure)
    figure.wear("lin",0)
    figure.backpack=Shapes.add(figure,"pack")
    figure.handheld=Shapes.add(figure,"latte")
    figure.handheld.hide()
    cast_shadow=Shapes.drop_shadow(mount,1.21,1.13,.59)
    cam.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
    cam.near=.093
    cam.current=true
    global_position=HOME
    initialised=true
    teleport(HOME,PI)

func _shape():
    space_check.wheels.disabled=mode!=BIKE
    space_check.wheels.rotation=Vector3.ZERO
    collider.rotation=Vector3.ZERO
    collision_mask=(5|Clearance.BOX_LAYER) if mode==WALK else 5|8
    if mode==CAR:
        # A bevel between the wheels and bumpers gives the vehicle a real
        # approach angle. The front of a flat box catches at the first seam.
        var size=vehicle.size3() if vehicle else Vector3(1.88,1.4,4.28)
        var hull=ConvexPolygonShape3D.new()
        var points=PackedVector3Array()
        var axle=1.66 if vehicle and vehicle.is_bus else 1.33
        for s in [-1.,1.]:
            for k in [-1.,1.]:
                points.append(Vector3(s*size.x*.476,.004,axle*k))
                points.append(Vector3(s*size.x*.5,.412,size.z*.5*k))
                points.append(Vector3(s*size.x*.5,size.y,size.z*.5*k))
        hull.points=points
        collider.shape=hull
        collider.position=Vector3.ZERO
    elif mode==PLANE:
        var sphere=SphereShape3D.new()
        sphere.radius=.65
        collider.shape=sphere
        collider.position=Vector3.ZERO
    else:
        var radius=Clearance.WALK_RADIUS if mode==WALK else Clearance.BIKE_RADIUS
        var height=Clearance.LOW_HEIGHT if crouching else Clearance.WALK_HEIGHT
        var cap=space_check.capsule(radius,height if mode==WALK else Clearance.BIKE_HEIGHT)
        collider.shape=cap
        collider.position=Vector3(0,cap.height*.5,0)

func _can_fit(pos:Vector3,car:bool,angle:float,exclude=null)->bool:
    var probe=PhysicsShapeQueryParameters3D.new()
    var box=BoxShape3D.new()
    box.size=Vector3(1.92,1.47,4.39) if car else Vector3(.72,1.73,.72)
    if car and vehicle and vehicle.is_bus:box.size=Vector3(2.236,2.69,5.89)
    probe.collision_mask=5|8
    probe.shape=box
    probe.transform=Transform3D(Basis(Vector3.UP,angle),pos+Vector3.UP*(box.size.y*.5+.19))
    probe.exclude=[get_rid(),exclude.get_rid()] if exclude else [get_rid()]
    return get_world_3d().direct_space_state.intersect_shape(probe,1).is_empty()

func forward(a:float)->Vector3:return Vector3(sin(a),0,cos(a))
func right(a:float)->Vector3:return Vector3(-cos(a),0,sin(a))

func teleport(pos:Vector3,angle:float):
    world.hands.interrupt()
    if world.tour.active:world.tour.finish(false,false)
    if street.active:street.cancel()
    if world.life:
        world.life.cancel_fall()
        world.life.stun=.0
        world.life.kick=Vector3.ZERO
    park_time=.0
    water.reset()
    parkour.cancel()
    road.reset()
    steps.reset()
    world.wings.ensure(pos,true)
    water.refuge=pos
    water.heading=angle
    jump_pending=false
    if crouching:
        crouching=false
        _shape()
    dancing=false
    if mode!=WALK:_remove_vehicle()
    if in_seat:stand(true)
    gesture=""
    gesture_time=0.
    ground_speed=0.
    velocity=Vector3.ZERO
    heading=angle
    view_yaw=angle
    bank=0.
    view_pitch=-.145
    global_position=pos
    previous_location=pos
    figure.movement.clear()
    figure.speed=0.
    figure.phase=.0
    figure.animate(0.,0.)
    rotation=Vector3(0,angle,0)
    mount.rotation=Vector3.ZERO
    mount.position=Vector3.ZERO
    reset_physics_interpolation()
    update_camera(0.01,true)
    cam.reset_physics_interpolation()

func park_here():
    if not vehicle or mode==PLANE:return
    road.reset()
    vehicle.reparent(world.traffic,true)
    vehicle.rotation=Vector3(0.,heading,0.)
    if global_position.y<.18:vehicle.position.y=world.nav.floor_height(global_position)+.005
    vehicle.park()
    vehicle.travel(.1,0.,0.,0.,false)
    vehicle.reset_physics_interpolation()
    if not world.rides.has(vehicle):world.rides.append(vehicle)
    vehicle=null

func _remove_vehicle():
    if school.active:school.finish()
    stopping=false
    if vehicle:
        if mode==PLANE:
            vehicle.queue_free()
            vehicle=null
        else:park_here()
    figure.transform=Transform3D.IDENTITY
    figure.backpack.show()
    figure.fold=.0
    figure.seat_mix=1.
    figure.wheel_turn=.0
    figure.movement.clear()
    figure.animate(.01,.0)
    steering=0.
    bank=0.
    mode=WALK
    _shape()
    mount.rotation=Vector3.ZERO
    cast_shadow.visible=true
    figure.visible=true
    ground_speed=0.
    velocity=Vector3.ZERO

func ride(kind:int,model:String="",quiet:=false)->bool:
    if not initialised or in_seat or street.active:return false
    if water.active:
        notice.emit("先游上岸，或按 F 回到入水处")
        return false
    if crouching and not change_height(false):return false
    dancing=false
    if mode in [CAR,BIKE] and (absf(ground_speed)>.24 or road.air):
        notice.emit("先停稳再换车   ·   F 自动刹停并下车")
        return false
    if mode==kind and mode!=WALK:
        if mode!=BIKE or vehicle.electric==model.begins_with("scooter"):return dismount()
    if mode!=WALK:
        if not dismount():return false
    if kind==WALK:return true
    if not model:model=["","bike","ev","glider"][kind]
    if kind==PLANE:
        if under_roof():
            notice.emit("先走到室外，再放飞滑翔机")
            return false
        return_location=global_position
        saved_heading=heading
        var height=maxf(global_position.y+37.,78.0)
        global_position=Vector3(global_position.x,height,global_position.z)
        velocity=Vector3.ZERO
        heading=view_yaw
        flight_pitch=.06
        view_pitch=-.165
        ground_speed=18.
        bank=0.
        since_look=6.
        reset_physics_interpolation()
    elif under_roof():
        notice.emit("请在室外使用车辆")
        return false
    else:
        var ignore=summons[model].blocker if summons.has(model) else null
        var fits=space_check.bike(global_position,heading,ignore) if kind==BIKE else _can_fit(global_position,true,heading,ignore)
        if not fits:
            notice.emit("这里太窄了，往开阔处走几步")
            return false
    mode=kind
    if not model:model=["","bike","ev","glider"][mode]
    if summons.has(model):
        vehicle=summons[model]
        world.rides.erase(vehicle)
        vehicle.unpark()
        vehicle.reparent(mount,false)
        vehicle.transform=Transform3D.IDENTITY
    else:
        vehicle=Vehicle.new()
        mount.add_child(vehicle)
        vehicle.assemble(mode,model)
        vehicle.source_id="personal-"+model
        if mode!=PLANE:summons[model]=vehicle
    _shape()
    seat_pose()
    if not quiet:notice.emit(["",vehicle.label()+"  ·  H 响铃，空格制动","电动轿车  ·  按空格制动","滑翔机  ·  俯仰和转弯由你掌握"][mode])
    update_camera(.01,true)
    return true

func dismount()->bool:
    if mode==WALK:return true
    if road.air:
        notice.emit("落地后再下车")
        return false
    if mode in [CAR,BIKE] and absf(ground_speed)>.24:
        stopping=not stopping
        notice.emit("正在刹停，停稳后下车   ·   F 取消" if stopping else "继续驾驶")
        return false
    stopping=false
    var prior=mode
    var flying_lesson=school.active
    var out=global_position
    park_time=.0
    if prior==PLANE:
        out=return_location
        if flying_lesson:
            world.wings.ensure(out,true)
            out=space_check.landing(out,out,.65)
            if not out.is_finite():out=world.journey.landing(return_location)
        heading=saved_heading
        view_yaw=heading
        view_pitch=-.15
    else:
        var dir=right(heading)
        var f=forward(heading)
        var d=(1.74 if vehicle.is_bus else 1.52) if prior==CAR else .86
        var corner=(3.63 if vehicle.is_bus else 2.85) if prior==CAR else 1.52
        ground_speed=0.
        velocity=Vector3.ZERO
        var found=false
        var options=[-dir*d,dir*d,-f*corner,f*corner]
        for j in [-1,1]:
            for k in [-1,1]:options.append(f*j*corner+dir*k*d)
        for offset in options:
            var dest=space_check.landing(out+offset,out,.68)
            if not dest.is_finite():continue
            out=dest
            found=true
            break
        if not found:
            notice.emit("旁边没有落脚点，往前挪一挪")
            return false
        if prior==CAR:world.sound.emit("shut",.172)
    _remove_vehicle()
    global_position=out
    previous_location=out
    rotation=Vector3(0,heading,0)
    reset_physics_interpolation()
    update_camera(.01,true)
    if flying_lesson:notice.emit("飞行训练已结束  ·  回到出发处")
    elif prior==PLANE:notice.emit("滑翔机已回收  ·  回到放飞处")
    return true

func seat_pose():
    road.reset()
    cast_shadow.visible=false
    figure.visible=mode!=PLANE
    figure.backpack.visible=mode!=CAR
    figure.position=vehicle.driver_anchor() if mode==CAR else Vector3.ZERO
    figure.carrying=""
    figure.fold=0.
    figure.seat_mix=1.
    figure.movement.clear()
    if mode!=PLANE:figure.animate(.01,.0,vehicle.pose(),vehicle.pedal)
    vehicle.reset_physics_interpolation()
    figure.reset_physics_interpolation()

func occupy(node):
    var old_angle=node.global_rotation.y
    var here=node.global_position
    world.rides.erase(node)
    node.unpark()
    vehicle=node
    mode=node.type
    crouching=false
    dancing=false
    gesture_time=.0
    jump_pending=false
    steering=.0
    ground_speed=.0
    velocity=Vector3.ZERO
    heading=old_angle
    view_yaw=heading
    view_pitch=-.145
    since_look=.0
    rotation=Vector3(0.,heading,0.)
    mount.transform=Transform3D.IDENTITY
    global_position=here+Vector3.UP*.038
    node.reparent(mount,false)
    node.transform=Transform3D.IDENTITY
    _shape()
    seat_pose()
    reset_physics_interpolation()
    leave_from=cam.global_transform
    leave_fov=cam.fov
    park_time=.0
    update_camera(.01,true)
    park_time=.58

func mount_nearby(node):
    if mode!=WALK or in_seat or water.active:return
    occupy(node)
    world.sound.emit("shut" if mode==CAR else "click",.147)
    notice.emit(vehicle.label()+"    ·    "+(vehicle.registration if mode==CAR else "按 H 响铃"))

func under_roof()->bool:
    var p=global_position+Vector3.UP*1.2
    var q=PhysicsRayQueryParameters3D.create(p,p+Vector3.UP*68.,1,[get_rid()])
    return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func sit(where:Vector3,angle:float):
    if crouching and not change_height(false):return
    dancing=false
    figure.backpack.visible=false
    seat_return=global_position
    in_seat=true
    velocity=Vector3.ZERO
    global_position=where
    heading=angle
    rotation.y=angle
    cast_shadow.visible=false
    reset_physics_interpolation()
    view_yaw=angle-1.96
    view_pitch=-.24
    update_camera(.01,true)

func stand(travelling:=false)->bool:
    if not in_seat:return true
    var dest=seat_return if travelling else space_check.leave_seat()
    if not dest.is_finite():
        notice.emit("座位周围没有落脚处，请稍等")
        return false
    in_seat=false
    figure.backpack.visible=true
    global_position=dest
    cast_shadow.visible=true
    reset_physics_interpolation()
    view_yaw=heading
    return true

func perform(key:String,duration:float,target:Vector3):
    dancing=false
    gesture=key
    gesture_time=duration
    action_focus=target

func mouse_motion(rel:Vector2):
    since_look=0.
    var k=.00245*world.sensitivity
    if photo:k*=.53
    else:k*=1.-world.armory.focus*.52
    view_yaw-=rel.x*k
    if world.archive.preference.invert:rel.y*=-1.
    view_pitch=clampf(view_pitch-rel.y*k,-1.40,1.32)

func scroll(amount:float):
    if photo:photo_fov=clampf(photo_fov+amount*3.,16.,84.)
    else:zoom=clampf(zoom+amount*.11,.54,1.82)

func change_height(low:bool)->bool:
    if mode!=WALK or in_seat or water.active:return false
    if low==crouching:return true
    if not low and not space_check.stand_here():
        notice.emit("头顶空间不足")
        return false
    crouching=low
    dancing=false
    _shape()
    return true

func push_crate(wish:Vector3,dt:float):
    # Floor and crate may share the same slide. Apply a single horizontal
    # impulse at the first side contact, including when the floor hit is first.
    for i in get_slide_collision_count():
        var hit=get_slide_collision(i)
        for j in hit.get_collision_count():
            var body=hit.get_collider(j)
            if not body is RigidBody3D or not body.collision_layer&Clearance.BOX_LAYER:continue
            var normal=hit.get_normal(j)
            if absf(normal.y)>.55:continue
            var dir=-normal.slide(Vector3.UP).normalized()
            var gain=clampf((wish.limit_length(2.4)-body.linear_velocity).dot(dir),.0,dt*20.)
            if gain>.0:body.apply_central_impulse(dir*gain*body.mass)
            return

func _physics_process(dt):
    if not active or not initialised or photo:return
    if street.active:
        street.update(dt)
        return
    var start=global_position
    parkour.cooldown=maxf(.0,parkour.cooldown-dt)
    if parkour.active:
        parkour.advance(dt)
        var moved_now=global_position.distance_to(start)
        if moved_now>.0001:
            distance_moved+=moved_now
            moved.emit(WALK,moved_now)
        return
    var turn=Input.get_axis("left","right")
    var throttle=Input.get_axis("back","forward")
    var boost=Input.is_action_pressed("sprint")
    var handbrake=Input.is_action_pressed("jump")
    var walk_goal=Vector3.ZERO
    if world.tour.active:
        var input=world.tour.controls(throttle,turn,handbrake)
        throttle=input[0]
        turn=input[1]
        handbrake=input[2]
    if stopping:
        throttle=.0
        handbrake=true
        if not road.air and (is_on_floor() or road.supported) and absf(ground_speed)<=.24:
            dismount()
            return
    if not world.course.running and not world.athletics.active and world.daily.winded and (mode==WALK or (mode==BIKE and vehicle and not vehicle.electric)):boost=false
    var direction=Vector2(turn,throttle).limit_length()
    if world.life.stun>0.:
        direction=Vector2.ZERO
        jump_pending=false
    collision_timer=maxf(0.,collision_timer-dt)
    since_look+=dt
    if in_seat:
        figure.animate(dt,0.,"sit")
        if direction.length()>.12 or jump_pending:stand()
        jump_pending=false
        return
    if direction.length()>.12 or jump_pending:dancing=false
    if gesture_time>0:
        gesture_time-=dt
        if direction.length()>.12:gesture_time=0.
    if water.active:
        water.update(dt,direction,boost)
        var ds=Vector2(global_position.x-start.x,global_position.z-start.z).length()
        world.journey.state.swim+=ds
        if ds>.0001:distance_moved+=ds
        return
    if mode==PLANE:
        if school.active:school.advance(dt,turn,-throttle,handbrake)
        else:_fly(dt,turn,throttle,boost,handbrake)
    else:
        if mode==WALK:
            var intent=right(view_yaw)*direction.x+forward(view_yaw)*direction.y
            if jump_pending or parkour.window_requested:
                if not world.athletics.active and parkour.attempt(intent.normalized() if intent.length()>.1 else forward(view_yaw),parkour.window_requested):
                    parkour.advance(dt)
                    return
            var desired=intent*(6.7 if boost else 2.09)
            if maxf(world.moments.had_coffee,world.moments.meal_time)>0. and boost and not world.course.running:desired*=1.16
            if Input.is_action_pressed("stroll"):desired=intent*1.26
            if crouching:desired=intent*1.21
            if not world.course.running and not world.athletics.active:
                if boost:desired*=world.daily.pace()
                if world.daily.open:desired=desired.limit_length(3.75)
            if world.armory.active>=0:
                var kit=world.armory
                var ready=kit.firing or kit.recovery>.0 or kit.reload_left>.0 or kit.inspect_left>.0
                desired=desired.limit_length(lerpf(5.95 if boost and not ready else 4.05,1.74,kit.focus))
            if world.hands.guarding:desired=desired.limit_length(1.36)
            if world.hands.held:desired=desired.limit_length(2.35 if world.hands.held.kind=="box" else 4.24)
            if world.life.kick.length_squared()>.0001:
                desired+=world.life.kick
                world.life.kick=world.life.kick.move_toward(Vector3.ZERO,dt*10.)
            if is_on_floor():
                steps.sample(global_position)
                if not crouching:desired*=steps.limit_speed(intent,boost)
            else:steps.reset()
            walk_goal=desired
            var hvel=Vector3(velocity.x,0,velocity.z)
            if is_on_floor():
                var accel=24.
                if not world.course.running and not world.athletics.active:
                    accel=world.daily.walk_accel(hvel,desired)
                hvel=hvel.move_toward(desired,dt*accel)
            elif intent.length_squared()>.01:hvel=hvel.move_toward(desired,dt*3.65)
            else:hvel*=exp(-.143*dt)
            velocity.x=hvel.x
            velocity.z=hvel.z
            ground_speed=hvel.length()
            if world.armory.active>=0 or world.hands.action in ["aim_ball","release_ball"]:
                heading=rotate_toward(heading,view_yaw,dt*18.)
            elif intent.length_squared()>.015:
                var target_angle=atan2(intent.x,intent.z)
                if hvel.length()>1.02 and hvel.dot(intent)>.012:target_angle=lerp_angle(atan2(hvel.x,hvel.z),target_angle,.35)
                heading=rotate_toward(heading,target_angle,dt*(8.86 if crouching else 12.8))
            elif gesture_time>0:
                var d=action_focus-global_position
                heading=lerp_angle(heading,atan2(d.x,d.z),1.-exp(-dt*13.))
        else:
            var bicycle=mode==BIKE
            var top=(12.35 if boost else 8.05) if bicycle else (24. if boost else 14.8)
            var accel=4.45 if bicycle else 7.0
            if vehicle.electric:
                top=15.01 if boost else 10.74
                accel=6.67
            if vehicle.is_bus:
                top=16.5 if boost else 11.79
                accel=4.39
            if not world.course.running:
                var efficiency=lerpf(.18,1.,smoothstep(0.,57.,vehicle.integrity))
                top*=efficiency
                accel*=efficiency
            vehicle.signal_brake(handbrake or (throttle<-.1 and ground_speed>.32))
            var braking=world.daily.braking(bicycle)
            # Brake forces belong to the contact step, after sampling wheel heights.
            if not road.air and not handbrake and absf(throttle)>.02:
                var target=throttle*(top if throttle>0. else (2.5 if bicycle else 4.2))
                ground_speed=move_toward(ground_speed,target,dt*(minf(accel,braking) if throttle*ground_speed>=0 else minf(10.8,braking)))
            elif not road.air and not handbrake:ground_speed=move_toward(ground_speed,0.,dt*(1.22 if bicycle else 1.83))
            var max_angle=(.62 if bicycle else .5)/(1.+.053*absf(ground_speed))
            steering=lerpf(steering,-turn*max_angle,1.-exp(-dt*(9. if bicycle else 6.)))
            var delta_angle=ground_speed*tan(steering)/(1.18 if bicycle else (3.34 if vehicle.is_bus else 2.77))*dt
            var new_heading=heading+clampf(delta_angle,-dt*2.46,dt*2.46)
            if not road.air and new_heading!=heading:
                if bicycle:
                    if space_check.fits(space_check.wheels.shape,global_position,new_heading):heading=new_heading
                elif road.run_up or _can_fit(global_position,true,new_heading):heading=new_heading
            if since_look>.88 and not no_auto and not (world.tour.active and world.tour.view==2):
                view_yaw=lerp_angle(view_yaw,heading,1.-exp(-dt*3.9))
                view_pitch=lerpf(view_pitch,-.157,1.-exp(-dt*.89))
            road.velocity_step(dt,throttle,turn,handbrake)
            if bicycle:
                bank=lerpf(bank,clampf(steering*ground_speed*.139,-.39,.39),1.-exp(-dt*6.))
                mount.rotation.z=-bank
            vehicle.travel(dt,ground_speed,steering,world.atmosphere.darkness,throttle>0.)
        rotation.y=heading
        var jump=jump_pending and is_on_floor() and mode==WALK
        if jump and crouching:jump=change_height(false)
        if mode!=WALK:pass
        elif jump:velocity.y=4.91 if boost else 4.32
        elif not is_on_floor():velocity.y=maxf(-49.,velocity.y-dt*9.81)
        else:velocity.y=-.19
        jump_pending=false
        var was_floor=is_on_floor()
        var impact=-velocity.y
        if mode==WALK and world.hands.held:velocity=world.hands.limit_walk(velocity,dt)
        var before_hit=velocity
        move_and_slide()
        var deflected=false
        var solid_wall=false
        if mode==WALK and water.maybe_enter(impact):return
        if was_floor and mode==WALK and not jump and walk_goal.length_squared()>.01:
            push_crate(walk_goal,dt)
        if is_on_wall():
            for i in get_slide_collision_count():
                var hit=get_slide_collision(i)
                if absf(hit.get_normal().y)<.55:
                    var surface=hit.get_collider()
                    if mode==WALK and surface is RigidBody3D and surface.collision_layer&Clearance.BOX_LAYER:continue
                    world.life.contact(surface,before_hit,hit.get_normal(),hit.get_position())
                    if surface is Fixture and surface.damaged:
                        deflected=true
                    else:solid_wall=true
        if mode==WALK and is_on_floor():water.dry_at(global_position)
        if is_on_floor() and global_position.y<.17 and global_position.y>.05:
            var lift=world.nav.floor_height(global_position)-global_position.y+.006
            mount.position.y=lerpf(mount.position.y,lift,1.-exp(-dt*28.))
        else:mount.position.y=lerpf(mount.position.y,.0,1.-exp(-dt*18.))
        if mode!=WALK:road.after(dt,impact)
        if not was_floor and is_on_floor():
            if mode==WALK:parkour.landed(impact)
            landed.emit(impact)
            world.life.fall(impact)
        if is_on_wall() and mode!=WALK:
            if absf(ground_speed)>4. and collision_timer<=0.:
                collided.emit()
                collision_timer=.52
            if solid_wall or not deflected:
                ground_speed=signf(ground_speed)*minf(absf(ground_speed),Vector2(velocity.x,velocity.z).length())
        if mode==WALK:
            var travel_xz=global_position-start
            var speed=Vector2(travel_xz.x,travel_xz.z).length()/maxf(dt,.0001)
            ground_speed=speed
            var anim="walk" if is_on_floor() else "jump"
            if dancing and is_on_floor():anim="dance"
            if crouching and is_on_floor():anim="crouch"
            if gesture_time>0 and is_on_floor() and not crouching:anim=gesture
            figure.carrying="latte" if world.armory.active<0 and not world.daily.open and not world.hands.busy() and not world.athletics.active and world.moments.had_coffee>74. and speed<3. else ""
            figure.animate(dt,speed,anim)
            parkour.air_pose(dt)
            if is_on_floor() and anim=="walk" and not steps.ramp.is_empty():
                steps.sample(global_position)
                steps.adjust(figure,dt,speed,boost)
            if is_on_floor() and not world.life.down and anim in ["walk","crouch","wave"]:
                var on_stairs=not steps.ramp.is_empty() and steps.blend>.3 and anim=="walk" and absf(steps.axis.dot(forward(heading)))>.52
                if (steps.footfalls if on_stairs else figure.movement.foot_hits)>0:footfall.emit(speed>3.2)
        else:
            figure.wheel_turn=steering
            figure.animate(dt,absf(ground_speed),vehicle.pose(),vehicle.pedal)
            if vehicle.is_bus:vehicle.hold_wheel(figure)
    var travel:=global_position.distance_to(start)
    if travel<5. and travel>.0001:
        distance_moved+=travel
        moved.emit(mode,travel)
    if global_position.y< -12.:teleport(HOME,PI)
    elif maxf(absf(global_position.x),absf(global_position.z))>1830.:
        var near=HOME
        var dist=INF
        for row in world.metadata.gates:
            var at=Vector3(row[0],.19,row[1])+forward(row[2])*9.
            if global_position.distance_squared_to(at)<dist:
                near=at
                dist=global_position.distance_squared_to(at)
        teleport(near,atan2(-near.x,-near.z))
        notice.emit("远景路段尽头   ·   已回到最近的校门")

func _fly(dt:float,turn:float,thrust:float,boost:bool,brake:bool):
    # W pitches down, S raises the nose. E/Q are direct lift assists.
    var pitch_input:float=clampf(-thrust+Input.get_axis("descend","ascend"),-1.,1.)
    bank=lerpf(bank,turn*1.03,1.-exp(-dt*3.7))
    flight_pitch=lerpf(flight_pitch,pitch_input*.74,1.-exp(-dt*2.98))
    var aim=32. if boost else (8.6 if brake else 19.2)
    ground_speed=move_toward(ground_speed,aim-3.8*flight_pitch,dt*8.)
    heading-=sin(bank)*dt*1.49
    var f=forward(heading)*cos(flight_pitch)+Vector3.UP*sin(flight_pitch)
    velocity=f*ground_speed
    if global_position.y>178.:velocity.y=minf(velocity.y,0.)
    if global_position.y<3.2:velocity.y=maxf(velocity.y,1.4)
    rotation.y=heading
    mount.rotation=Vector3(-flight_pitch,0.,bank)
    var hit=move_and_collide(velocity*dt)
    if hit:
        ground_speed=10.
        global_position+=hit.get_normal()*.92
        flight_pitch=.57
        if hit.get_normal().y<.48:
            heading+=PI
            view_yaw=heading
            notice.emit("气流改向  ·  已避开建筑")
    if absf(global_position.x)>520 or absf(global_position.z)>485:
        heading=atan2(-global_position.x,-global_position.z)
        view_yaw=heading
        notice.emit("飞行范围边缘  ·  自动转向校园")
    if since_look>.67:
        view_yaw=lerp_angle(view_yaw,heading,1.-exp(-dt*5.5))
        view_pitch=lerpf(view_pitch,flight_pitch*.47-.175,1.-exp(-dt*3.8))

func _process(dt):
    if filming or not initialised or not active:return
    if street.active:
        street.camera(dt)
        return
    var directional=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
    if directional.length_squared()>.01:mouse_motion(directional*dt*700.)
    if photo:
        var delta=forward(view_yaw)*Input.get_axis("back","forward")+right(view_yaw)*Input.get_axis("left","right")
        delta.y=Input.get_axis("descend","ascend")
        photo_offset=(photo_offset+delta*dt*(8. if Input.is_action_pressed("sprint") else 2.45)).limit_length(24.)
    update_camera(dt)

func update_camera(dt:float,snap:=false):
    if not is_inside_tree():return
    if school.active and not photo:
        school.camera(cam,dt,snap)
        return
    if world.tour.active and world.tour.camera(cam,dt,snap):return
    var tilt:=view_pitch
    var dir=forward(view_yaw)*cos(tilt)+Vector3.UP*sin(tilt)
    var pivot_y:float=[1.39,1.56,1.59,.63][mode]
    if mode==CAR and vehicle.is_bus:pivot_y=2.36
    if in_seat:pivot_y=1.02
    if water.active:pivot_y=lerpf(1.70,1.32,water.submerged)
    pose_height=lerpf(pose_height,(.508 if parkour.approach_time<=.0 else .0) if parkour.active else (.77 if crouching else .0),1.-exp(-dt*11.))
    pivot_y-=pose_height
    if world.life.down and mode==WALK:pivot_y-=world.life.down.flat*.684
    var basepos=global_position if snap else get_global_transform_interpolated().origin
    var pivot=basepos+Vector3.UP*pivot_y
    var boom:float=[3.94,4.85,6.58,7.76][mode]*zoom
    if mode==CAR and vehicle.is_bus:boom*=1.33
    var side:float=[.37,.22,.0,.0][mode]
    var focus=world.armory.focus if mode==WALK and not photo else .0
    if not fps_cam:
        boom=lerpf(boom,1.46,focus)
        side=lerpf(side,.516,focus)
        pivot.y+=.149*focus
    var sight=mode==WALK and not fps_cam and not photo and world.hands.action in ["aim_ball","release_ball"]
    shot_view=move_toward(shot_view,1. if sight else .0,dt*(4.4 if sight else 2.1))
    if shot_view>.0 and mode==WALK and not fps_cam and not photo:
        var weight=smoothstep(.0,1.,shot_view)
        side+=.62*weight
        pivot.y+=.35*weight
        boom+=.34*weight
    if world.athletics.active and mode==WALK:
        var action=world.athletics
        boom=zoom*(5.47 if action.is_net() else 4.64)
        pivot.y+=.67 if action.is_net() else .197
        side=.392 if action.kind=="basket" else (.84 if action.kind=="soccer" else .245)
    if water.active:
        boom=3.79*zoom
        side=.17
    # Lift the follow camera just above the shoulder in the audience area.
    # Mouse look, movement, photography and first person remain available.
    var observing=world.projection and world.projection.active and mode==WALK and not water.active and not in_seat
    var room=.0
    if observing and not fps_cam and not photo:
        room=(1.-smoothstep(4.2,11.4,global_position.distance_to(Vector3(0.,.0,42.))))*(1.-smoothstep(.11,1.15,absf(angle_difference(view_yaw,PI))))
        room*=1.-smoothstep(.6,2.4,absf(ground_speed))
    audience=room if snap or not world.archive.preference.motion else lerpf(audience,room,1.-exp(-dt*4.2))
    if audience>.001 and not photo and not fps_cam:
        pivot.y+=1.57*audience
        side+=2.87*audience
        boom+=1.13*audience
    if fps_cam and mode==WALK:
        pivot.y+=.24
        boom=.05
        side=0.
    if photo:
        boom=.015
        side=0.
        pivot+=photo_offset
    var ray=-dir*boom+right(view_yaw)*side
    var length=ray.length()
    var hit:Dictionary={}
    if not photo and not water.active:
        var q=PhysicsRayQueryParameters3D.create(pivot,pivot+ray,1,[get_rid()])
        hit=get_world_3d().direct_space_state.intersect_ray(q)
    var safe=length if hit.is_empty() else maxf(.052,pivot.distance_to(hit.position)-.25)
    if snap or safe<follow_length:follow_length=safe
    else:follow_length=lerpf(follow_length,safe,1.-exp(-dt*6.2))
    var eye=pivot+ray.normalized()*minf(length,follow_length)
    if water.active:eye=water.camera_point(eye,pivot,fps_cam,photo)
    elif world.interiors.in_stacks(basepos):eye.y=maxf(eye.y,-8.82)
    else:eye.y=maxf(eye.y,.29)
    if world.life.shake>.0 and world.archive.preference.motion and not photo:
        var j=world.life.clock
        eye+=Vector3(.72*sin(j*58.),sin(j*74.),.38*cos(j*97.))*world.life.shake
    cam.global_position=eye
    cam.look_at(eye+dir,Vector3.UP)
    if mode==PLANE and world.archive.preference.motion:cam.rotate_object_local(Vector3.BACK,-bank*.115)
    var goal_fov=photo_fov if photo else (59.+3.8*smoothstep(2.,7.,absf(ground_speed))+6.*smoothstep(8.,29.,absf(ground_speed)))
    goal_fov=lerpf(goal_fov,44. if fps_cam else 41.,focus)
    cam.fov=goal_fov if snap else lerpf(cam.fov,goal_fov,1.-exp(-dt*5.))
    var close=follow_length<.69 or (water.active and eye.distance_to(pivot)<.69)
    figure.visible=mode!=PLANE and not close
    if vehicle:vehicle.visible=not close
    if park_time>0. and not snap and not photo:
        park_time=maxf(.0,park_time-dt)
        var t=smoothstep(0.,.58,park_time)
        # Orbit around the new seat. Linear eye interpolation cuts through
        # the vehicle and can produce a single frame looking straight down.
        var from=leave_from.origin-pivot
        var to=eye-pivot
        var bearing=lerp_angle(atan2(to.x,to.z),atan2(from.x,from.z),t)
        var radius=lerpf(Vector2(to.x,to.z).length(),Vector2(from.x,from.z).length(),t)
        var offset=forward(bearing)*maxf(.45,radius)+Vector3.UP*lerpf(to.y,from.y,t)
        var q=PhysicsRayQueryParameters3D.create(pivot,pivot+offset,1,[get_rid()])
        var result=get_world_3d().direct_space_state.intersect_ray(q)
        if not result.is_empty():offset=offset.limit_length(maxf(.4,pivot.distance_to(result.position)-.25))
        var look=pivot.lerp(leave_from.origin-leave_from.basis.z*from.length(),t)
        cam.global_position=pivot+offset
        if look.distance_squared_to(cam.global_position)>.08:cam.look_at(look,Vector3.UP)
        cam.fov=lerpf(cam.fov,leave_fov,t)

