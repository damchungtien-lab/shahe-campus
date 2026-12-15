extends RefCounted
## One uninterrupted world-space interaction. During the hand-off the NPC
## keeps their original body and vehicle. Cancelling restores their controller.
var actor
var world
var active:=false
var driver
var rider
var rig
var other
var home:Transform3D
var old_view:Transform3D
var old_fov:=59.
var route:Array[Vector3]=[]
var phase:=""
var clock:=.0
var age:=.0
var side:=1.
var bus:=false
var transfers:=0
var was_moving:=false
var last_owner:=""
var last_plate:=""
var hold_pos:=Vector3.ZERO
var hold_rot:=.0
var approach_rate:=.0
var last_contact:=.0
var near_door:=false

func initialize(player,root):
    actor=player
    world=root

func visible_from(p:Vector3,q:Vector3,ignore=null)->bool:
    var exclude=[actor.get_rid()]
    if ignore:exclude.append(ignore.get_rid())
    var ray=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.22,q+Vector3.UP*1.06,1,exclude)
    return actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

var offers=[]
var chosen:=""
var marker
var alternate:=false

func options(force_bus:=false)->Array:
    var p=actor.global_position
    offers.clear()
    marker=null
    alternate=false
    if active or actor.mode!=0 or actor.water.active or actor.in_seat:return []
    var aim=actor.forward(actor.view_yaw)
    var shuttle=world.traffic.nearby_bus(p,10.)
    var hint=[]
    if shuttle and not force_bus:
        var at_stop=shuttle.current_stop>=0 and world.traffic.Blocks.position3(world.metadata.stops[shuttle.current_stop]).distance_to(p)<5.7
        offers.append(["bus",shuttle,"乘接驳车    SHIFT + F  驾驶",shuttle.rig,-.9 if at_stop else shuttle.origin.distance_to(p)-1.6])
    for car in world.rides:
        if car.global_position.distance_squared_to(p)>26.:continue
        var v=car.to_local(p)
        var ext=car.size3()*.5
        var to=car.global_position-p
        to.y=0.
        var gap=Vector2(maxf(0.,absf(v.x)-ext.x),maxf(0.,absf(v.z)-ext.z)).length()
        if gap>2.65 or absf(v.y)>1.5:continue
        var dist=gap+minf(.95,absf(aim.cross(to).y)*.8)+1.56*(1.-aim.dot(to.normalized()))
        if not visible_from(p,car.global_position,car.blocker):continue
        offers.append(["park",car,("骑上" if car.type==1 else "驾驶")+car.label(),car,dist])
    for a in world.people.live:
        if a.claimed or a.stunned>.0 or not a.bike:continue
        var to=a.bike.global_position-p
        if to.length_squared()>14.59 or absf(to.y)>1.47:continue
        if not visible_from(p,a.bike.global_position):continue
        to.y=0.
        offers.append(["rider",a,"接手"+a.bike.label(),a.bike,to.length()-.45+1.36*(1.-aim.dot(to.normalized()))])
    for d in world.traffic.cars:
        if d.claimed or d.origin.distance_squared_to(p)>57. or absf(d.origin.y-p.y)>1.43:continue
        var v=d.rig.to_local(p)
        var oncoming=v.z>1.1 and absf(v.x)<2.21
        var gap=v.length()-(1.48 if d.rig.is_bus else .92)
        if gap>(5.81 if oncoming else 3.96):continue
        if not visible_from(p,d.origin):continue
        var to=d.origin-p
        to.y=.0
        var ext=d.rig.size3()*.5
        var edge=Vector2(maxf(0.,absf(v.x)-ext.x),maxf(0.,absf(v.z)-ext.z)).length()
        var score=edge+2.56*(1.-aim.dot(to.normalized()))+minf(1.4,absf(aim.cross(to).y)*.49)
        if d.rig.is_bus and not force_bus:
            if d!=shuttle:hint=["hint",d,"接驳车    SHIFT + F  驾驶",d.rig,score]
        else:offers.append(["driver",d,"接手"+d.rig.label()+"   "+d.rig.registration,d.rig,score-(5.6 if d.rig.is_bus else .0)])
    if offers.is_empty() and not hint.is_empty():offers.append(hint)
    offers.sort_custom(func(a,b):return a[4]<b[4])
    if offers.is_empty():
        chosen=""
        return []
    var result=offers[0]
    if not chosen.is_empty():
        for item in offers:
            if item[3].source_id==chosen and not force_bus:
                result=item
                break
        if result[3].source_id!=chosen:chosen=""
    marker=result[3]
    alternate=offers.size()>1
    return result

func cycle():
    var current=options()
    if offers.size()<2:return
    var next=offers[(offers.find(current)+1)%offers.size()]
    chosen=next[3].source_id
    marker=next[3]
    world.sound.emit("click",.116)
    world.moments.detect()

func use()->bool:
    var item=options(Input.is_action_pressed("sprint"))
    if item.is_empty():return false
    match item[0]:
        "bus":world.moments.board(item[1])
        "park":actor.mount_nearby(item[1])
        "hint":world.announce("靠近接驳车按 Shift + F 驾驶，或在站点按 E 乘车")
        "driver","rider":start(item[0],item[1])
    return true

func start(kind:String,npc):
    if actor.crouching and not actor.change_height(false):return
    if actor.global_position.y>1.2 or actor.velocity.y< -3.:return
    home=actor.global_transform
    old_view=actor.cam.global_transform
    old_fov=actor.cam.fov
    phase="brake"
    driver=npc if kind=="driver" else null
    rider=npc if kind=="rider" else null
    npc.claimed=true
    rig=driver.rig if driver else rider.bike
    bus=rig.is_bus
    other=world.traffic.seat(driver) if driver else rider.figure
    other.set_detail(0)
    if rider:
        hold_pos=rider.actor.position
        hold_rot=rider.actor.rotation.y
    was_moving=(driver.speed if driver else rider.velocity)>.18
    rig.solid(0)
    rig.signal_brake(true)
    side=1. if driver or rig.to_local(actor.global_position).x>=0. else -1.
    actor.velocity=Vector3.ZERO
    actor.ground_speed=0.
    actor.gesture_time=0.
    actor.jump_pending=false
    actor.dancing=false
    actor.figure.carrying=""
    actor.figure.visible=true
    actor.mount.position=Vector3.ZERO
    actor.fps_cam=false
    actor.steps.reset()
    actor.figure.head_yaw=.0
    last_contact=.0
    near_door=false
    age=.0
    clock=.0
    approach_rate=.0
    active=true
    world.moments.waiting=-1
    if was_moving:world.sound.emit("skid",.097 if driver else .046,1.26)

func path_point(q:Vector3)->Vector3:
    var w=rig.to_global(q)
    w.y=world.nav.floor_height(w)+.006
    return w

func plan():
    route.clear()
    var here=rig.to_local(actor.global_position)
    if driver:
        var x=1.67 if bus else 1.48
        var z=1.44 if bus else -.336
        # Approach the driver's side from the closer of the front and rear
        # corners. Keep the hips and shoulders outside the bodywork.
        var edge=3.49 if bus else 2.72
        if here.x<x-.25:
            var goal=edge if here.z+z*.71>=0. else -edge
            if absf(here.z)<edge-.23 and here.x<-.48:route.append(path_point(Vector3(-x,0.,goal)))
            route.append(path_point(Vector3(x,0.,goal)))
        route.append(path_point(Vector3(x,.0,z)))
    else:
        route.append(path_point(Vector3(side*.733,0.,-.20)))
    phase="approach"
    clock=.0

func reset_actor():
    actor.figure.transform=Transform3D.IDENTITY
    actor.figure.seat_mix=1.
    actor.figure.fold=.0
    actor.figure.head_yaw=.0
    actor.figure.backpack.visible=true
    actor.figure.speed=0.
    actor.figure.movement.clear()
    actor.mount.position=Vector3.ZERO
    actor.cast_shadow.show()
    actor.ground_speed=.0
    actor.velocity=Vector3.ZERO
    actor.jump_pending=false
    phase=""
    route.clear()
    active=false

func cancel():
    if not active:return
    if driver:
        driver.claimed=false
        driver.speed=.0
        world.traffic.seat(driver)
        rig.control(0.)
        rig.solid(4)
    else:
        rider.claimed=false
        rider.actor.position=hold_pos
        rider.actor.rotation.y=hold_rot
        rider.velocity=.0
        other.transform=Transform3D.IDENTITY
        other.movement.clear()
        other.animate(.02,.0,rig.pose(),rig.pedal)
        rider.actor.reset_physics_interpolation()
    rig.signal_brake(false)
    reset_actor()
    actor.global_transform=home
    actor.heading=actor.rotation.y
    actor.reset_physics_interpolation()
    actor.figure.animate(.016,0.)
    actor.update_camera(.01,true)
    driver=null
    rider=null
    rig=null
    other=null

func update(dt:float):
    age+=dt
    clock+=dt
    if phase=="brake":
        if driver:
            driver.speed=move_toward(driver.speed,0.,dt*12.2)
            driver.at=fposmod(driver.at+dt*driver.speed,driver.route.total)
            world.traffic.read_transform(driver)
            rig.travel(dt,driver.speed,.0,world.atmosphere.darkness)
            other.animate(dt,.0,"drive")
        else:
            rider.velocity=move_toward(rider.velocity,.0,dt*13.9)
            rider.along=clampf(rider.along+dt*rider.velocity*rider.sign,0.,rider.route.total)
            var step=rider.travel*rider.velocity*dt
            rider.actor.position+=step
            rider.where=rider.actor.position
            hold_pos=rider.where
            rig.travel(dt,rider.velocity,.0,world.atmosphere.darkness,false)
            other.animate(dt,rider.velocity,rig.pose(),rig.pedal)
        actor.figure.animate(dt,.0)
        if (driver.speed if driver else rider.velocity)<.046:plan()
    elif phase=="approach":
        var delta=route.front()-actor.global_position
        delta.y=.0
        var n=delta.length()
        var speed=minf(4.92,1.24+2.78*n) if route.size()==1 else 4.56
        approach_rate=move_toward(approach_rate,speed,29.*dt)
        actor.heading=rotate_toward(actor.heading,atan2(delta.x,delta.z),dt*14.)
        actor.rotation.y=actor.heading
        actor.global_position=actor.global_position.move_toward(route.front(),dt*approach_rate)
        actor.figure.animate(dt,approach_rate)
        if actor.figure.movement.foot_hits:actor.footfall.emit(false)
        if n<=.077:route.pop_front()
        if route.is_empty():
            phase="open" if driver else "relieve"
            clock=.0
            if driver:world.sound.emit("latch",.20)
            else:world.sound.emit("cycle",.142,.86)
        elif age>5.1:cancel()
    elif driver:motor_handoff(dt)
    else:two_wheel_handoff(dt)

func turn_local(y:float,delta:float):
    actor.heading=rotate_toward(actor.heading,rig.global_rotation.y+y,delta)
    actor.rotation.y=actor.heading


func motor_handoff(dt:float):
    var t=clock
    var seat=rig.driver_anchor()
    var z=seat.z
    var dx=.19 if bus else .0
    var palm=smoothstep(.03,.24,t)*(1.-smoothstep(.59,.784,t))
    var swing=smoothstep(.23,.71,t)*(1.-smoothstep(2.28,2.72,t))
    rig.control(swing)
    # Driver pivots at the hip, clears the sill, then takes two steps out.
    var rise=smoothstep(.81,1.55,t)
    var swivel=smoothstep(.64,1.23,t)
    var leave=smoothstep(1.32,2.14,t)
    var lean=sin(PI*clampf((t-.68)/.87,.0,1.))
    var exit=Vector3(1.49+dx,.0,z+.145)
    var away=Vector3(2.59+dx,.0,z-.29)
    var at=seat.lerp(exit,smoothstep(.696,1.56,t)).lerp(away,leave)
    at.y+=sin(rise*PI)*.053
    other.position=at
    other.rotation.y=1.427*swivel+2.69*smoothstep(1.75,2.45,t)
    other.head_yaw=.56*(1.-rise)
    other.seat_mix=1.-rise
    other.fold=lean
    if t<1.484:
        other.animate(dt,.0,"drive")
        if t>.82:other.reach_world(rig.to_global(Vector3(1.014+dx,.812+seat.y,z+.38)),sin(PI*clampf((t-.82)/.61,.0,1.)),false)
    else:
        other.animate(dt,2.12*sin(leave*PI),"walk" if t<2.11 else "protest")
    var enter=smoothstep(1.64,2.365,t)
    var arm=smoothstep(.64,.90,t)*(1.-smoothstep(1.34,1.585,t))
    var start=Vector3(1.48+dx,.0,z-.349)
    var take=start.lerp(Vector3(1.18+dx,.0,z-.097),smoothstep(.52,.91,t))
    take=take.lerp(Vector3(1.91+dx,.0,z-.622),smoothstep(.89,1.52,t))
    var approach=Vector3(1.29+dx,.0,z+.235)
    var walk_up=smoothstep(1.49,1.96,t)
    take=take.lerp(approach,walk_up)
    var slip=smoothstep(1.846,2.381,t)
    take=take.lerp(seat,slip)
    take.y+=.051*sin(enter*PI)
    actor.global_position=rig.to_global(take)
    var body=actor.figure
    actor.cast_shadow.visible=t<1.81
    body.backpack.visible=t<1.795
    body.head_yaw=arm*.2
    var y=lerp_angle(-1.18,-.15,smoothstep(.17,.59,t))
    y=lerp_angle(y,-.79,smoothstep(.56,.84,t))
    y=lerp_angle(y,-.22,smoothstep(.94,1.46,t))
    y=lerp_angle(y,-.92,walk_up)
    y=lerp_angle(y,0.,slip)
    turn_local(y,dt*13.)
    if t<1.736:
        body.animate(dt,sin(PI*walk_up)*1.88)
        body.reach_world(rig.handle(),palm,false)
        if arm>.001:
            var shoulder=other.shoulder(true)
            body.reach_world(shoulder,arm,false)
            body.reach_world(other.shoulder(false),arm*.91,true)
            var gap=body.rig.to_global(body.rig.get_bone_global_pose(13).origin).distance_to(shoulder)
            if gap<.248:last_contact+=dt
    else:
        body.seat_mix=enter
        body.fold=sin(PI*enter)
        body.animate(dt,.0,"drive")
        body.reach_world(rig.handle(),smoothstep(1.91,2.09,t)*(1.-smoothstep(2.49,2.713,t)),true)
    if t>=.69 and t<1.63:phase="pull"
    elif t>=1.63 and t<2.35:phase="enter"
    elif t>=2.35:phase="close"
    if t>=2.651 and not near_door:
        near_door=true
        world.sound.emit("shut",.292,.823 if bus else 1.)
    if t>=2.81:finish_handoff(path_point(away))

func two_wheel_handoff(dt:float):
    var t=clock
    var out=smoothstep(.12,.91,t)
    var reach=smoothstep(.02,.244,t)*(1.-smoothstep(.438,.693,t))
    var arrive=smoothstep(.65,1.297,t)
    var away=Vector3(-side*1.47,.0,-.22)
    other.position=away*out
    other.position.y=.087*sin(out*PI)
    other.rotation.y=side*1.49*out
    if t<.277:other.animate(dt,.0,rig.pose(),rig.pedal)
    else:other.animate(dt,2.34*sin(out*PI),"walk" if t<.86 else "protest")
    var here=Vector3(side*.733,0.,-.20)
    var move=here.lerp(Vector3(side*.541,0.,-.038),reach).lerp(Vector3.ZERO,arrive)
    move.y=.164*sin(arrive*PI)
    actor.global_position=rig.to_global(move)
    turn_local(lerp_angle(-1.24*side,.0,arrive),dt*11.)
    actor.cast_shadow.visible=t<.88
    if t<.921:
        actor.figure.animate(dt,.3+.86*sin(PI*arrive))
        actor.figure.reach_world(other.shoulder(side>0.),reach,side<0.)
    else:actor.figure.animate(dt,.0,rig.pose(),rig.pedal)
    if t>.7:phase="mount"
    if t>1.415:finish_handoff(path_point(away))

func finish_handoff(point:Vector3):
    if driver:
        world.traffic.let_go(driver)
    else:
        rig.reparent(world,true)
        rider.bike=null
    var person=world.people.return_on_foot(rider,other,point,rig.registration)
    rig.owned_by=person.full_name
    last_owner=person.full_name
    last_plate=rig.registration
    transfers+=1
    reset_actor()
    actor.occupy(rig)
    world.life.takeover(rig)
    world.announce("接手"+rig.label()+"   ·   "+("喂，我的车！" if driver else "等等，我还要赶课呢！"))
    rig=null
    driver=null
    rider=null
    other=null

func camera(dt:float):
    var seat=rig.driver_anchor() if driver else Vector3.ZERO
    var focus=rig.to_global(Vector3(side*(1.014 if driver else .12),1.024+seat.y*.57,seat.z-.06))
    var shift=smoothstep(.19,2.53,clock) if phase in ["open","pull","enter","close"] else .0
    var boom=Vector3(side*((4.25+.42*shift) if driver else 3.71),1.674+seat.y+.21*shift,seat.z-((1.52+1.23*shift) if driver else 1.78))
    var dest=rig.to_global(boom)
    var ring=dest-focus
    var w=smoothstep(.0,.67,age)
    var origin=old_view.origin-focus
    var yaw=lerp_angle(atan2(origin.x,origin.z),atan2(ring.x,ring.z),w)
    var sweep=actor.forward(yaw)*lerpf(origin.length(),ring.length(),w)
    sweep.y=lerpf(origin.y,ring.y,w)
    var eye=focus+sweep
    var probe=PhysicsRayQueryParameters3D.create(focus,eye,1,[actor.get_rid()])
    var hit=actor.get_world_3d().direct_space_state.intersect_ray(probe)
    if not hit.is_empty():eye=hit.position.move_toward(focus,.22)
    if eye.distance_squared_to(focus)<.75:eye=dest
    var look=focus.lerp(actor.global_position+Vector3.UP*1.02,clampf((actor.global_position.distance_to(focus)-1.65)*.23,.0,.73))
    var target=Transform3D(Basis.IDENTITY,eye).looking_at(look,Vector3.UP)
    actor.cam.global_transform=Transform3D(old_view.basis.slerp(target.basis,smoothstep(.0,.42,age)),eye)
    actor.cam.fov=lerpf(old_fov,46.5 if driver else 48.,w)

