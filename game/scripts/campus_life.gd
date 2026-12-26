extends Node3D
## Impact response, injury and the fictional patrol. Heat and health are
## saved with the player. Small incidental contacts are resolved physically
## without adding a wanted level.
var world
var hero
var spacing=preload("res://scripts/personal_space.gd").new()
var patrol=preload("res://scripts/patrol.gd").new()
var heat=preload("res://scripts/wanted_level.gd").new()
var stars:int:
    get:return heat.level
    set(value):heat.reset(value)
var hp:=100.
var hold:=.0
var last_reason:=""
var last_cause:=""
var timer:=.0
var flash:=.0
var notice_time:=.0
var alert_beep:=.0
var stun:=.0
var immunity:=.0
var car_interval:=.0
var shake:=.0
var step:=0
var kick:=Vector3.ZERO
var grab_count:=0
var car_contacts:=0
var walker_contacts:=0
var crowd_contacts:=0
var traffic_contacts:=0
var recovery:=""
var returned:=false
var voluntary:=false
var convalescence:=.0
var clock:=.0
var clear_time:=.0
var last_speed:=.0
var use_brakes:=false
const Fall=preload("res://scripts/fall_response.gd")
var response=preload("res://scripts/campus_response.gd").new()
var down=null
var falls=0
var recovered_falls=0
var resident_falls=0
var resident_rises=0
var last_fall_id=-1

func _init():
    add_child(patrol)

func setup(root):
    world=root
    hero=world.player
    patrol.setup(root,self)
    spacing.setup(root)
    process_physics_priority=12

func begin():
    cancel_fall()
    response.reset(world.people.people)
    patrol.reset()
    patrol.pulse.begin()
    var s=world.journey.state
    hp=clampf(s.health,1.,100.)
    heat.restore(int(s.wanted),s.get("alert_history",{}))
    hold=clampf(s.alert_timer,.1,alert_duration()) if stars else .0
    if stars:patrol.search.restore(s,hero.global_position)
    voluntary=false
    immunity=1.1
    car_interval=.0
    timer=.0
    recovery=""
    returned=false
    stun=.0
    shake=.0
    clear_time=.0
    kick=Vector3.ZERO
    last_reason="回到校园" if stars else ""
    for p in world.people.people:
        p.alarm=.0
        p.detour=Vector3.ZERO
        p.offset_hit=Vector3.ZERO
        p.shove=Vector3.ZERO
        p.health=100.
        p.stunned=.0
        p.down=null
        if p.bike:
            p.bike.rotation.z=.0
            p.bike.position=Vector3.ZERO
        p.hurt=.0
        p.grace=.0

func sync():
    var s=world.journey.state
    s.health=hp
    s.wanted=stars
    s.alert_timer=hold
    s.dispatch_pending=stars>0 and patrol.search.en_route
    var report=patrol.search.clue
    s.last_report=[report.x,report.y,report.z] if stars and report.is_finite() else []

func alert_duration()->float:
    return 12.+2.*stars

func incident(points:int,why:String):
    if points==0 or timer>.0 or world.course.running or not world.journey.active:return
    var prev=stars
    var fresh=true
    if points<0:
        if stars<=0:return
        heat.reset(maxi(0,prev+points))
    else:fresh=heat.record(points)
    if fresh:
        last_reason=why
        notice_time=3.4
    hold=alert_duration() if stars>0 else .0
    if points>0:patrol.request(prev)
    elif stars>0:hold=minf(hold,4.25)
    if stars>prev:
        if prev==0 or alert_beep<=.0:world.sound.emit("alert",.142,.94+.035*stars)
        alert_beep=.38
        world.journey.state.peak_wanted=maxi(int(world.journey.state.peak_wanted),stars)
    if stars<=0:
        patrol.close_case()
        world.announce("通缉已解除")
    sync()
    world.journey.pending_save=.54

func takeover(car):
    grab_count+=1
    world.journey.state.takeovers+=1
    incident(2 if car.type==2 else 1,"抢占"+car.label())

func damage(amount:float,cause:String):
    if amount<.5 or timer>.0 or immunity>0. or hero.street.active or world.course.running:return
    hp=maxf(0.,hp-roundf(amount))
    clear_time=9.6
    immunity=.61
    last_cause=cause
    shake=clampf(.018+amount*.003,.027,.13)
    flash=clampf(.27+amount*.012,.29,.85)
    world.journey.state.injuries+=1
    sync()
    if hp<=0.:recover("injured")
    elif hp<24.:world.announce("生命值偏低   ·   到门诊部休息或去食堂吃饭")

func heal(points:float):
    hp=minf(100.,hp+points)
    clear_time=.0
    sync()
    world.journey.pending_save=.74

func recover(reason:String):
    if timer>.0:return
    world.armory.end_action()
    patrol.pulse.reset()
    recovery=reason
    timer=3.35
    returned=false
    voluntary=reason=="caught" and patrol.search.cooperating and patrol.search.hands_up>.9
    if voluntary:world.journey.state.cooperated+=1
    if reason=="caught":world.journey.state.caught+=1
    else:world.journey.state.fainted+=1
    stars=0
    hold=.0
    world.sound.emit("bump",.24,.66)
    world.sound.emit("ding",.14,.52)
    hero.velocity=Vector3.ZERO
    hero.ground_speed=.0
    hero.jump_pending=false
    hero.dancing=false
    hero.gesture_time=.0
    hero.active=false
    if hero.vehicle:hero.vehicle.signal_brake(true)
    sync()

func release(dt:float):
    hero.active=false
    timer=maxf(.0,timer-dt)
    if timer<1.38 and not returned:
        returned=true
        patrol.reset()
        if hero.street.active:hero.street.cancel()
        if world.traffic.player_aboard:world.moments.leave_bus()
        hero.active=false
        if hero.in_seat:hero.stand(true)
        var caught=recovery=="caught"
        if caught:
            world.journey.go(Vector3(2.65,.145,268.8),PI,"世纪之钟")
            hp=maxf(hp,65.)
        else:
            world.journey.go(Vector3(438.02,.177,-34.),PI*.5,"沙河门诊部")
            hp=100.
        world.atmosphere.clock+=(.25 if voluntary else .66) if caught else 1.
        if world.atmosphere.clock>=24.:
            world.atmosphere.clock-=24.
            world.climate.day+=1
        world.atmosphere.update_lighting()
        world.fading=.815
        flash=.0
        kick=Vector3.ZERO
        stun=.0
        shake=.0
        world.journey.pending_save=.66
        world.journey.last_position=hero.global_position
        sync()
    if timer<=.0:
        hero.active=world.screen=="play"
        recovery=""
        immunity=3.2
        world.announce("回到校园   ·   可以继续探索")

func clear_line(a:Vector3,b:Vector3,mask:=1)->bool:
    var q=PhysicsRayQueryParameters3D.create(a,b,mask,[hero.get_rid()])
    return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func fall(speed:float):
    if speed<10.5 or hero.mode==3 or hero.water.active:return
    if hero.mode==2 and hero.vehicle:
        # Damper travel and the car body take the first part of a hard landing.
        hero.vehicle.integrity=maxf(0.,hero.vehicle.integrity-(speed-10.5)*1.38)
        speed*=.78
        if speed<10.5:return
    damage(minf(110.,(speed-9.35)*5.8),"高处落地")
    if hero.mode==0:
        stun=minf(1.63,(speed-9.)*.152)
        if speed>12.3:knock_down(hero.velocity.slide(Vector3.UP),speed*.68)

func impact_vehicle(speed:float,factor:=1.,retained:=.18):
    if car_interval>.0 or timer>.0 or not hero.vehicle or hero.mode==3:return
    car_interval=.44
    var s=absf(speed)
    car_contacts+=1
    last_speed=s
    use_brakes=s>5.1
    hero.ground_speed*=retained
    hero.velocity.x*=.19
    hero.velocity.z*=.19
    var car=hero.vehicle
    if not world.course.running:
        car.integrity=maxf(.0,car.integrity-maxf(.0,(s-2.91)*2.32*factor))
        if car.integrity<=.01:world.announce("车辆受损   ·   停稳后按 Y 检修")
        car.signal_brake(true)
    if s>3.49:
        world.sound.emit("bump",clampf(s*.021,.07,.393),1.21-minf(.51,s*.02))
        var bike=hero.mode==1
        damage(maxf(.0,(s-(3.8 if bike else 5.3))*(2.31 if bike else 1.48)*factor),"碰撞")
        shake=maxf(shake,minf(s*.007,.14))

func repair():
    if not hero.vehicle or hero.mode==3:return
    if absf(hero.ground_speed)>1.4:
        world.announce("请先停车")
        return
    if hero.vehicle.integrity>=99.9:
        world.announce("车辆状态良好")
        return
    hero.vehicle.integrity=100.
    world.armory.fx.remove_marks(hero.vehicle.blocker)
    hero.vehicle.restore_panels()
    world.sound.emit("shut",.16)
    world.announce("车辆已修好")

func contact(body,velocity:Vector3,normal:Vector3,point:Vector3):
    if not is_instance_valid(body) or timer>.0 or hero.street.active:return
    if world.furniture.contact(body,velocity,normal,point):return
    var car=body.get_parent()
    var other=Vector3.ZERO
    var is_vehicle=car is Vehicle
    var mobile=null
    if is_vehicle and car.fleet:
        for d in world.traffic.cars:
            if d.rig==car:
                other=d.head*d.speed
                mobile=d
                break
    var speed=maxf(0.,-(velocity-other).dot(normal))
    if world.testing and world.tour.active and speed>1.2:print("IMPACT ",hero.global_position," speed ",speed," against ",body.get_path()," normal ",normal)
    if speed<2.01:return
    if mobile:
        mobile.stop_impact=maxf(mobile.stop_impact,1.51)
        mobile.speed=.0
        mobile.rig.signal_brake(true)
    if hero.mode in [1,2]:
        if car_interval>.0:return
        impact_vehicle(speed)
        if not world.course.running:hero.vehicle.dent(point,normal,speed)
        if is_vehicle and speed>4.86:
            car.integrity=maxf(0.,car.integrity-(speed-2.)*1.74)
            car.dent(point,-normal,speed)
            if velocity.dot(normal)<-3.:incident(1,"车辆相撞")
    elif hero.mode==0 and is_vehicle and other.length()>2.15:
        hit_on_foot(other,normal,speed)

const Vehicle=preload("res://scripts/vehicle.gd")

func hit_on_foot(source:Vector3,normal:Vector3,speed:float):
    if immunity>.0 or timer>.0 or hero.in_seat or down:return
    walker_contacts+=1
    kick=(source.normalized()+.54*normal).normalized()*clampf(speed*.64,1.2,6.9)
    kick.y=.0
    stun=clampf(speed*.112,.36,1.49)
    damage(speed*3.2,"被车辆撞倒")
    if speed>=2.76:knock_down(kick,speed)
    world.sound.emit("bump",.19,.913)

func affect(p,impulse:Vector3,loss:float,seconds:float,driving:=false,armed:=false):
    p.armed_injury=armed
    p.shove=impulse.limit_length(6.82)
    p.grace=.93
    p.stunned=maxf(seconds,p.stunned)
    p.hurt=4.66
    p.health=maxf(0.,p.health-loss)
    if p.health<=.0:p.stunned=maxf(p.stunned,3.4)
    p.distraction=18.
    if not p.down and p.actor and p.type!="sit" and loss>8.5 and seconds>=.42:
        p.velocity=.0
        p.greeting=.0
        p.down=Fall.new()
        p.down.begin(world,p.figure,impulse,maxf(2.69,impulse.length()*1.61))
        if driving and hero.mode==2:
            p.down.settle+=1.854
            p.down.rising+=.337
        response.impact(world,p.actor.position,p,driving,armed)
        p.stunned=p.down.duration()
        resident_falls+=1
        last_fall_id=p.index

func update_resident(p,dt:float):
    p.hurt=maxf(.0,p.hurt-dt)
    p.grace=maxf(.0,p.grace-dt)
    p.stunned=maxf(.0,p.stunned-dt)
    if p.hurt<=0.:p.health=move_toward(p.health,100.,dt*13.)
    if not p.actor:return
    if p.shove.length_squared()>.005:
        var dx=p.shove*dt
        var center=p.actor.position+p.offset_hit
        if p.down:dx=p.down.coast(spacing.space,center,dx)
        var a=center+Vector3.UP*.653
        if clear_line(a,a+dx+p.shove.normalized()*.275,5) and spacing.can_move(center+dx):
            p.offset_hit+=dx
        else:p.shove=Vector3.ZERO
        p.shove=p.shove.move_toward(Vector3.ZERO,dt*10.52)
    p.avoid_time=maxf(0.,p.avoid_time-dt)
    if not p.down and p.stunned<=.0 and p.avoid_time<=.0 and p.tending<=.0:
        var corrected=p.offset_hit.move_toward(Vector3.ZERO,dt*(1.56 if p.hurt>0. else .604))
        if spacing.can_move(p.actor.position+corrected):p.offset_hit=corrected
    p.actor.position+=p.offset_hit
    if p.down:
        if p.down.wait_for_space>.0:
            var delta=p.down.make_room(dt,p.figure,world)
            p.offset_hit+=delta
            p.actor.position+=delta
        p.actor.position.y=world.people.nav.floor_height(p.actor.position)+.006
        if not p.down.update(dt,world,p.figure,p.bike):
            p.down=null
            p.stunned=.0
            p.grace=.53
            p.figure.movement.clear()
            resident_rises+=1
        else:p.stunned=maxf(p.stunned,.09)
    elif p.stunned>.0:
        var u=clampf(p.stunned/.76,.0,1.)
        p.figure.recoil(u,p.stunned>1.32 or p.health<42.,p.index%2==0)
    elif p.figure.bent:
        p.figure.end_recoil()

func person_and_player(p,dt:float):
    if down or p.claimed or not p.actor or p.type=="sit" or p.grace>.0 or p.stunned>.0:return
    var here=p.actor.position
    var pos=hero.global_position
    if absf(pos.y-here.y)>1.46 or here.distance_squared_to(pos)>19.62:return
    var speed=absf(hero.ground_speed)
    var moving=p.travel*p.velocity if p.route else Vector3.ZERO
    var f=hero.forward(hero.heading)
    var side=hero.right(hero.heading)
    var d=here-pos
    d.y=0.
    var b=hero.mode
    var length=.0
    var half=.33
    if b==2:
        length=2.93 if hero.vehicle.is_bus else 2.17
        half=1.12 if hero.vehicle.is_bus else .934
    elif b==1:
        length=.88
        half=.316
    var u=d.dot(f)
    var x=d.dot(side)
    var radius=half+(.43 if p.bike else .325)
    if b!=0:
        if absf(u)>length+.36 or absf(x)>radius:return
    elif d.length_squared()>radius*radius:return
    if not clear_line(here+Vector3.UP,hero.global_position+Vector3.UP):return
    var n=(side*signf(x) if absf(x)>.1 else side)
    if b==0:
        n=d.normalized() if d.length()>.002 else side
        if moving.length()>2.67 and p.bike and moving.dot(n)<-.9:
            hit_on_foot(moving,-n,moving.length())
            affect(p,n*2.,11.,.61)
        elif speed>4.3 and hero.velocity.dot(n)>2.45:
            affect(p,(n+.45*side)*2.62,6.,.37)
            hero.velocity*=.58
            crowd_contacts+=1
            world.sound.emit("bump",.086,1.3)
        return
    if speed<1.19:
        p.shove=n*1.1
        p.grace=.11
        return
    var v=hero.velocity-moving
    var impact=maxf(speed*.5,v.length())
    if world.testing and world.tour.active:print("CROSS ",hero.global_position," speed ",speed," walker ",p.index," at ",here," speed ",moving," type ",p.type)
    var push=(n*.85+v.normalized()*.81).normalized()
    affect(p,push*minf(6.6,impact*.69),impact*(3.8 if b==2 else 2.55),clampf(impact*.139,.38,2.23),true)
    walker_contacts+=1
    world.sound.emit("bump",minf(.36,impact*.021),.853)
    if speed>3.3:incident(1 if impact<10. or b==1 else 2,"碰撞行人")
    impact_vehicle(impact,.45 if b==2 else .73)
    hero.ground_speed*=.61

func traffic_and_player(d):
    if hero.mode==3 or d.claimed or d==world.traffic.player_aboard or d.speed<.27:return
    var gap=hero.global_position-d.origin
    if gap.length_squared()>32. or absf(gap.y)>1.86:return
    var ahead=d.head.dot(gap)
    var length=2.91 if d.rig.is_bus else 2.13
    var side=absf(d.head.cross(gap).y)
    var hero_length=2. if hero.mode==2 else (.69 if hero.mode==1 else .311)
    if absf(ahead)>length+hero_length or side>(1.1 if d.rig.is_bus else .91)+(.9 if hero.mode==2 else .32):return
    if ahead<.0 and d.head.dot(hero.velocity)>0.:return
    if hero.mode==0 and d.speed>2.23:hit_on_foot(d.head*d.speed,gap.normalized(),d.speed)
    elif hero.mode!=0 and d.speed>2.1:impact_vehicle(maxf(d.speed,absf(hero.ground_speed)),.76)
    d.stop_impact=1.54
    d.speed=.0
    d.rig.signal_brake(true)

func _physics_process(dt):
    if not world or world.quit_pending or world.frozen or not world.journey.active:return
    if timer>.0:
        release(dt)
        return
    step+=1
    clock+=dt
    alert_beep=maxf(.0,alert_beep-dt)
    heat.tick(dt)
    immunity=maxf(.0,immunity-dt)
    clear_time=maxf(.0,clear_time-dt)
    car_interval=maxf(.0,car_interval-dt)
    stun=maxf(.0,stun-dt)
    shake=move_toward(shake,.0,dt*.318)
    flash=move_toward(flash,.0,dt*1.338)
    notice_time=maxf(.0,notice_time-dt)
    if clear_time<=.0 and hp<45. and stars==0:hp=move_toward(hp,45.,dt*1.59)
    var free=hero.visible and world.screen=="play" and not hero.street.active and not hero.in_seat and not hero.water.active and hero.mode!=3 and not world.course.running
    if free:
        for d in world.traffic.cars:traffic_and_player(d)
    spacing.space=get_world_3d().direct_space_state
    if step%3==0:local_contacts()
    for p in world.people.live:
        if p.claimed:continue
        if p.hurt>0. or p.stunned>0. or p.offset_hit.length_squared()>.0000001 or p.shove.length_squared()>.0001 or p.health<100. or p.grace>.0:update_resident(p,dt)
        if free:person_and_player(p,dt)
    if timer>.0:return
    spacing.update(dt)
    if down:update_down(dt)
    elif free and hero.mode==0 and stun>.0:hero.figure.recoil(clampf(stun/.82,0.,1.),stun>.89,false)
    elif hero.figure.bent:hero.figure.end_recoil()
    response.step(world,dt)
    patrol.update(dt)


func local_contacts():
    # Resolve nearby NPC contacts in world space. The branch is kept separate
    # from player incidents so an autonomous accident never gives the player
    # a wanted level or takes away health.
    var eye=world.camera.global_position
    var near=[]
    for p in world.people.live:
        if p.claimed or p.down or p.type=="sit" or p.grace>.0 or not p.actor:continue
        if p.actor.position.distance_squared_to(eye)>2304.:continue
        var point=p.actor.position
        for other in near:
            var dif=point-other.actor.position
            var r=.686 if p.bike or other.bike else .495
            if dif.length_squared()>r*r or dif.length_squared()<.00001:continue
            var n=dif.normalized()
            var closing=(other.travel*other.velocity-p.travel*p.velocity).dot(n)
            if closing>3.46 and (p.bike or other.bike):
                affect(p,n*1.69,4.,.4)
                affect(other,-n*1.69,4.,.4)
                p.velocity=.0
                other.velocity=.0
                traffic_contacts+=1
        near.append(p)
    for d in world.traffic.cars:
        if d.claimed or d.speed<1.05 or d.origin.distance_squared_to(eye)>2941.:continue
        var car=d.rig
        var ext=car.size3()*.5
        for p in near:
            if p.grace>0.:continue
            var gap=p.actor.position-d.origin
            if gap.length_squared()>15.7 or absf(gap.y)>1.5:continue
            var ahead=gap.dot(d.head)
            var lateral=gap.dot(car.basis.x)
            if ahead<-.16 or ahead>ext.z+.275 or absf(lateral)>ext.x+.245:continue
            var push=(car.basis.x*(1. if lateral>=0. else -1.)+d.head*.51).normalized()
            affect(p,push*minf(3.8,d.speed*.72),d.speed*2.6,.679)
            traffic_contacts+=1
            d.speed=0.
            d.stop_impact=1.61
            car.signal_brake(true)
            world.sound.at("bump",d.origin,.102,.897,35.)
            break
        for b in world.traffic.cars:
            if d==b or b.claimed or d.origin.distance_squared_to(b.origin)>35.:continue
            if not intersects(d,b):continue
            var gap=b.origin-d.origin
            var approach=(d.head*d.speed-b.head*b.speed).dot(gap.normalized())
            if approach<=.94:continue
            d.speed=.0
            d.stop_impact=1.38
            b.speed=.0
            b.stop_impact=.77
            car.signal_brake(true)
            b.rig.signal_brake(true)
            traffic_contacts+=1
            world.sound.at("bump",d.origin,.12,.81,38.)
            break

func intersects(d,b)->bool:
    var gap=b.origin-d.origin
    var a=d.rig.global_basis
    var c=b.rig.global_basis
    var sa=d.rig.size3()*.5
    var sb=b.rig.size3()*.5
    for n in [a.x,a.z,c.x,c.z]:
        var half=absf(a.x.dot(n))*sa.x+absf(a.z.dot(n))*sa.z+absf(c.x.dot(n))*sb.x+absf(c.z.dot(n))*sb.z
        if absf(gap.dot(n))>=half:return false
    return true


func cancel_fall():
    if not down:return
    down=null
    kick=Vector3.ZERO
    stun=.0
    hero._shape()
    hero.figure.movement.clear()

func knock_down(direction:Vector3,energy:float):
    if down or not hero or hero.mode!=0 or hero.in_seat or hero.water.active or hero.street.active or timer>.0 or world.course.running:return
    if hero.parkour.active:hero.parkour.cancel()
    if world.athletics.active:world.athletics.stop(true)
    world.hands.interrupt()
    hero.dancing=false
    hero.gesture_time=.0
    hero.jump_pending=false
    hero.crouching=false
    hero._shape()
    down=Fall.new()
    down.begin(world,hero.figure,direction,energy)
    response.impact(world,hero.global_position)
    falls+=1
    stun=down.duration()
    immunity=maxf(immunity,.97)

func update_down(dt:float):
    if not hero.visible or hero.mode!=0 or hero.water.active or hero.in_seat:
        cancel_fall()
        return
    if down.wait_for_space>.0:
        var slide=down.make_room(dt,hero.figure,world)
        if slide.length_squared()>.000001:hero.move_and_collide(slide,false,.0006)
    if not down.update(dt,world,hero.figure):
        cancel_fall()
        recovered_falls+=1
        immunity=maxf(immunity,.62)
        return
    stun=maxf(stun,.09)
    # Follow the character from a standing capsule into a horizontal one.
    # Keep the lower support tangent to the ground. Never grow the shape
    # through a wall or a vehicle as the actor rolls back to standing.
    var cap=hero.collider.shape
    var tilt=down.flat*PI*.5
    var orient=Basis(Vector3.UP,down.yaw)*Basis(Vector3.RIGHT,tilt)
    var height=cap.radius+(cap.height*.5-cap.radius)*cos(tilt)
    var local=Transform3D(orient,Vector3.UP*(height+.001))
    var test=PhysicsShapeQueryParameters3D.new()
    test.shape=cap
    test.transform=hero.global_transform*local
    test.transform.origin.y+=.043
    test.collision_mask=hero.collision_mask
    test.exclude=[hero.get_rid()]
    if get_world_3d().direct_space_state.intersect_shape(test,1).is_empty():hero.collider.transform=local

