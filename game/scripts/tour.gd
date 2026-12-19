extends Node
## Scheduled service uses Traffic. This charter is a physical player vehicle:
## the optional cruise controller only supplies steering, throttle and brake.
const Car=preload("res://scripts/vehicle.gd")
const Party=preload("res://scripts/bus_party.gd")
const Route=preload("res://scripts/tour_route.gd")
const UP=Vector3.UP
const GREETING="四位来访的朋友约好，在生活过的校园里再坐一趟车。"
var world
var hero
var bus
var guests
var route=Route.new()
var lens=preload("res://scripts/tour_lens.gd").new()
var stills=0
var active:=false
var cruise:=false
var view:=0
var state:=""
var timer:=.0
var age:=.0
var passed:=0
var beats:=0
var stop_time:=.0
var text:=""
var title:=""
var caption_left:=.0
var pace:=.0
var ease:=100.
var bumps:=0
var last_speed:=.0
var brake:=.0
var off_lane:=.0
var off_max:=.0
var slow_time:=.0
var last_guide:=-2.
var ask_leave:=false
var has_passengers:=false
var voice:=""
var spoken:=false
var obstruction=""
var rider_pause:=false
var approach_warn:=false
var original_zoom:=1.
var visited=[]
var lane_loss:=.0
var finish_count:=0
var spoken_lines:=0
var easy_start:=.0

func init(root):
    world=root
    hero=world.player
    process_physics_priority=8
    set_physics_process(false)
    hero.collided.connect(on_bump)

func on_bump():
    if not active:return
    bumps+=1
    ease=maxf(.0,ease-4.5)
    if age-last_guide>3.4 and caption_left<.2:
        subtitle("后排的同学","车里有人在拍照。慢一点，给快门留些时间。",3.75)

func choose_voice():
    if DisplayServer.get_name()=="headless":return
    var list=DisplayServer.tts_get_voices_for_language("zh")
    if not list.is_empty():voice=list[0]

func speak():
    if not spoken or voice.is_empty() or text.is_empty():return
    var amount=world.archive.preference.volume
    if amount<.01:return
    DisplayServer.tts_speak(text,voice,clampi(roundi(amount*89.),1,89),1.,1.08,0,true)
    spoken_lines+=1

func subtitle(who:String,what:String,d:=8.6):
    title=who
    text=what
    caption_left=d
    last_guide=age
    speak()

func toggle_voice():
    if voice.is_empty():choose_voice()
    if voice.is_empty():
        world.announce("未找到本机中文语音    ·    保留中文导览字幕")
        return
    spoken=not spoken
    if spoken:
        if caption_left>.1:speak()
        world.announce("已开启本机中文导览")
    else:
        DisplayServer.tts_stop()
        world.announce("已关闭语音，保留导览字幕")

func vacancy(arc:float)->bool:
    var p=route.lane.at(arc)
    var axis=route.lane.direction(arc)
    if world.traffic.close_to_road(p,8.5):return false
    var box=BoxShape3D.new()
    # The second metre on the curb side is reserved for the boarding line.
    box.size=Vector3(3.997,2.611,6.326)
    var probe=PhysicsShapeQueryParameters3D.new()
    probe.shape=box
    probe.transform=Transform3D(Basis(UP,atan2(axis.x,axis.z)),p+UP*1.39+axis.cross(UP)*.731)
    probe.collision_mask=5|8
    probe.exclude=[hero.get_rid()]
    if is_instance_valid(bus) and bus.blocker:probe.exclude=[hero.get_rid(),bus.blocker.get_rid()]
    return hero.get_world_3d().direct_space_state.intersect_shape(probe,1).is_empty()

func enter(index:int,assisted:bool):
    if active or hero.mode!=0 or hero.water.active or hero.in_seat or hero.street.active:return
    route.prepare(world,index)
    lens.seen=0
    stills=0
    lens.leave()
    var chosen=INF
    for gap in [.0,8.84,-9.24,17.4,-17.4,25.4,-25.6]:
        if vacancy(route.origin+gap):
            chosen=route.origin+gap
            break
    if not is_finite(chosen):
        world.announce("站台前有人或车辆在等候，稍后再试")
        return
    world.moments.waiting=-1
    if not is_instance_valid(bus):
        bus=Car.new()
        bus.registration="沙  S·1952"
        world.traffic.add_child(bus)
        bus.assemble(2,"shuttle")
        bus.source_id="charter"
    var axis=route.lane.direction(chosen)
    bus.unpark()
    bus.destination("观光    "+route.label)
    bus.visible=true
    bus.global_position=route.lane.at(chosen)
    bus.rotation.y=atan2(axis.x,axis.z)
    bus.integrity=100.
    bus.restore_panels()
    bus.reset_physics_interpolation()
    active=true
    original_zoom=hero.zoom
    hero.zoom=1.128
    hero.occupy(bus)
    hero.view_yaw=hero.heading+1.151
    hero.view_pitch=-.19
    hero.since_look=-4.6
    guests=Party.new()
    guests.setup(bus)
    guests.reset_physics_interpolation()
    passed=0
    beats=0
    view=0
    brake=.0
    last_speed=.0
    age=.0
    cruise=assisted
    ask_leave=false
    approach_warn=false
    route.track(hero.global_position)
    ease=100.
    slow_time=.0
    off_max=.0
    bumps=0
    lane_loss=.0
    easy_start=.0
    spoken_lines=0
    visited=[]
    has_passengers=false
    rider_pause=false
    world.sound.emit("shut",.13,.72)
    set_state("boarding")
    subtitle(route.label+"    /    "+route.current.title,GREETING,5.32)
    set_physics_process(true)

func set_state(target:String):
    state=target
    timer=.0
    stop_time=.0

func finish(complete:bool,dismount:=true):
    if not active:return
    active=false
    lens.leave()
    set_physics_process(false)
    if spoken:DisplayServer.tts_stop()
    if guests:
        guests.queue_free()
        guests=null
    if is_instance_valid(bus):
        bus.slide_gates(1.,false)
        bus.destination("观光    回场")
        bus.visible=true
    hero.figure.visible=true
    hero.figure.rig.set_bone_pose_scale(3,Vector3.ONE)
    hero.zoom=original_zoom
    hero.view_pitch=-.16
    hero.view_yaw=hero.heading
    hero.since_look=.0
    hero.ground_speed=.0
    hero.velocity=Vector3.ZERO
    view=0
    cruise=false
    caption_left=.0
    has_passengers=false
    state=""
    if dismount and hero.vehicle==bus:
        hero.dismount()
    if complete:
        finish_count+=1
        var stats=world.journey.state
        stats.tours+=1
        stats.visitors+=4
        stats.tour_best=maxi(int(stats.tour_best),roundi(ease))
        stats.tour_lines[route.label]=true
        world.journey.badge("guide")
        if stats.tour_lines.size()>1:world.journey.badge("tour_pair")
        world.journey.pending_save=.67
        world.announce("%s    ·    送达 4 位游客     舒适度 %d / 100"%[route.label,roundi(ease)])
    elif dismount:world.announce("已结束本次观光")
    hero.update_camera(.02,true)

func start_road():
    lens.leave()
    if route.segment==route.chapters.size()-1:
        set_state("leaving")
        has_passengers=false
        view=0
        hero.view_yaw=hero.heading+1.18
        hero.view_pitch=-.183
        hero.since_look=-5.12
        hero.figure.rig.set_bone_pose_scale(3,Vector3.ONE)
        guests.begin_exit()
        hero.update_camera(.03,true)
        subtitle("终点    /    "+route.current.title,"又回到上车的地方了。四个人在车窗上留下的倒影，和当年一样。",6.03)
        return
    route.next()
    route.track(hero.global_position)
    set_state("road")
    slow_time=.0
    approach_warn=false
    easy_start=.75
    world.sound.emit("ding",.091,1.13)

func arrive():
    if state!="road":return
    passed+=1
    visited.append(route.current.title)
    beats+=1
    world.sound.emit("ding",.14,1.34)
    set_state("pause")
    lens.prepare(route.current.title)
    subtitle(route.current.title,route.current.text,9.5)

func input(e)->bool:
    if not active:return false
    if e is InputEventMouseMotion and e.relative.length()>2. and lens.running:
        lens.leave()
        hero.update_camera(.016,true)
        return true
    if not (e is InputEventKey) or not e.pressed or e.echo:return false
    var k=e.physical_keycode if e.physical_keycode else e.keycode
    match k:
        KEY_1,KEY_2,KEY_3,KEY_4:
            world.announce("按 X 结束观光后可换车")
        KEY_C:
            if state=="pause":
                if lens.running:lens.leave()
                else:lens.watch(timer)
                hero.update_camera(.016,true)
        KEY_P:
            if not lens.running:return false
            world.journey.photograph()
        KEY_X,KEY_F:
            if state=="leaving":
                finish(true)
                return true
            if absf(hero.ground_speed)>.42 or hero.road.air:
                cruise=false
                ask_leave=true
                world.announce("正在停车    ·    按 W 继续行驶")
            else:finish(false)
        KEY_Q:
            if state=="leaving":return true
            cruise=not cruise
            ask_leave=false
            rider_pause=false
            if cruise and route.lateral*route.lateral>49.:
                cruise=false
                world.announce("先开回地图标出的观光线路")
            else:world.announce("巡航开启    ·    按 WASD 接手" if cruise else "手动驾驶    ·    在标记处停稳")
        KEY_E:
            if state=="pause" and timer>.63:start_road()
            elif state=="road" and cruise:
                rider_pause=not rider_pause
                world.announce("已暂停巡航    ·    E 继续" if rider_pause else "继续观光")
        KEY_V:
            lens.leave()
            view=(view+1)%3
            guests.set_view(1 if view==2 else -1)
            hero.figure.rig.set_bone_pose_scale(3,Vector3.ONE*(.001 if view==1 else 1.))
            hero.view_pitch=-.15 if view==1 else (-.047 if view==2 else -.185)
            hero.view_yaw=hero.heading-(.97 if view==2 else .0)
            hero.since_look=-1.48
            hero.park_time=.0
            hero.update_camera(.01,true)
        KEY_Z:toggle_voice()
        KEY_W,KEY_A,KEY_D,KEY_S,KEY_SPACE:
            if state=="road":
                cruise=false
                rider_pause=false
                if k==KEY_W:ask_leave=false
            elif state=="pause" and timer>.65:
                cruise=false
                start_road()
            return false
        _:return false
    return true


func reserve_turn(car,limit:float)->float:
    if not active or not cruise or state!="road" or rider_pause or route.remaining<8.:
        car.tour_wait=false
        return limit
    var lane=route.lane
    var delta=hero.global_position-car.origin
    if delta.length_squared()>1100.:
        car.tour_wait=false
        return limit
    # A coach needs to complete its sweep before the next vehicle reaches
    # the crossing. Place the yield line outside that swept area. A car
    # already in the crossing keeps priority and clears it first.
    var line=INF
    var start=route.along
    for i in range(0,19,3):
        var front=lane.direction(start+i,1.27)
        if absf(front.dot(car.head))>.84:continue
        var q=lane.at(start+i)-car.origin
        var d=q.dot(car.head)
        if d<=.0 or d>26. or absf(q.cross(car.head).y)>3.79:continue
        var buffer=9.68 if car.rig.is_bus else 8.53
        if d<buffer-1.22 and not car.tour_wait:continue
        if not car.tour_wait and i>9. and (d+3.)/maxf(car.speed,.44)<i/maxf(hero.ground_speed,1.62):continue
        line=minf(line,d-buffer)
    car.tour_wait=line<INF
    if not car.tour_wait:return limit
    line=maxf(.0,line)
    return minf(limit,minf(line,sqrt(9.5*line)))

func careful_speed(f:Vector3,limit:float)->float:
    obstruction=""
    var here=hero.global_position
    var right=f.cross(UP)
    var own_speed=maxf(.0,hero.ground_speed)
    # Bound our speed before a person reaches the lane. Use the actual body
    # including avoidance offsets, not a cached point on the footpath.
    for ped in world.people.live:
        if not ped.actor or ped.claimed or ped.type=="sit":continue
        var delta=ped.actor.global_position-here
        if delta.length_squared()>432. or absf(delta.y)>2.4:continue
        var along=delta.dot(f)
        var lateral=delta.dot(right)
        if along<.0:continue
        var span=2.19 if ped.bike else 1.897
        var motion=ped.travel*ped.velocity if ped.route else Vector3.ZERO
        if ped.side_step.length_squared()>.01:motion=ped.side_step
        var crossing=motion.dot(right)
        var longitudinal=motion.dot(f)
        var enter=.0
        if absf(lateral)>span:
            if absf(crossing)<.14 or crossing*lateral>=.0:continue
            enter=(absf(lateral)-span)/absf(crossing)
            if enter>2.01:continue
            # Already passing at walking pace, or the person will arrive
            # after the rear bumper has cleared the crossing.
            if along+enter*(longitudinal-own_speed)<-4.52:continue
        var width=4.94 if ped.bike else 4.47
        var room=along-width+minf(.0,longitudinal)*maxf(enter,.39)
        var wanted=minf(sqrt(maxf(.0,room*7.7)),maxf(.0,room*1.13))
        if absf(crossing)<.75 and longitudinal>.34:
            wanted=maxf(.0,minf(wanted+longitudinal,maxf(.0,along-width+.43)*1.31))
        if wanted<limit:
            limit=wanted
            obstruction="行人"
    for d in world.traffic.cars:
        var delta=d.origin-here
        var front=delta.dot(f)
        if d.claimed or front<.0 or front>23. or absf(delta.y)>2.36:continue
        var align=d.head.dot(f)
        var lateral=delta.dot(right)
        var transverse=d.head.dot(right)
        var chassis=3.04 if d.rig.is_bus else 2.239
        var width=1.154 if d.rig.is_bus else .975
        var side=absf(transverse)*chassis+absf(align)*width
        var fore=absf(align)*chassis+absf(transverse)*width
        var span=1.33+side
        if absf(lateral)>span:
            if d.speed<.2 or absf(transverse)<.225 or lateral*transverse>=.0:continue
            var arrival=(absf(lateral)-span)/maxf(.25,absf(transverse)*d.speed)
            if arrival>1.64 or front+arrival*(align*d.speed-own_speed)<-3.96:continue
        if align<.37 and d.speed<.38 and front>6.58 and absf(lateral)>side+.927:continue
        var room=maxf(.0,front-3.71-fore)
        var wanted=minf(sqrt(room*7.46),room*1.18)
        if align>.73 and d.speed>.5:wanted=minf(wanted+d.speed*.67,room*2.69)
        if wanted<limit:
            limit=wanted
            obstruction="车辆"
    return limit

func controls(throttle:float,turn:float,braking:bool)->Array:
    if ask_leave or state!="road" or rider_pause:return [.0,.0,true]
    if not cruise:return [throttle,turn,braking]
    var speed=maxf(.0,hero.ground_speed)
    var p=hero.global_position
    var t=route.along
    var lane=route.lane
    # Pure pursuit in the vehicle's own coordinate frame. The yaw and the
    # tyres are still integrated by the standard wheel / chassis controller.
    var ahead=clampf(4.69+.386*speed,4.11,8.6)
    var a=lane.direction(t+1.71)
    var b=lane.direction(t+7.62)
    var c=lane.direction(t+15.7)
    var bend=maxf(1.-a.dot(b),.66*(1.-a.dot(c)))
    var aim=lane.at(t+ahead)
    var front=hero.forward(hero.heading)
    var delta=aim-p
    delta.y=.0
    var look=maxf(1.14,delta.length())
    var yaw=atan2(front.cross(delta).y,front.dot(delta))
    var angle=atan2(2.*3.34*sin(yaw),look)
    var capacity=.5/(1.+.053*speed)
    var steer=clampf(-angle/capacity,-1.,1.)
    var target_speed=lerpf(9.84,3.85,smoothstep(.028,.32,bend))
    target_speed=minf(target_speed,lerpf(10.,2.96,smoothstep(.14,.76,absf(yaw))))
    if absf(route.lateral)>1.35:target_speed=minf(target_speed,4.46)
    var left=maxf(.0,route.remaining-1.38)
    if left<23.4:
        target_speed=minf(target_speed,sqrt(2.*2.07*left))
        if left<1.67:target_speed=minf(target_speed,left*.924)
    if route.distance<2.51:target_speed=.0
    if route.distance>6. and route.remaining<1.:target_speed=2.
    target_speed=careful_speed(front,target_speed)
    if easy_start>.01:target_speed=minf(target_speed,2.97)
    pace=target_speed
    # The braking envelope is quadratic in speed, the final approach linear.
    if target_speed<.21:return [.0,steer,true]
    return [clampf(target_speed/11.79,.025,1.),steer,false]

func _physics_process(dt:float):
    if not active:return
    if hero.vehicle!=bus or hero.mode!=2 or world.life.timer>.0:
        finish(false,false)
        return
    if world.frozen or world.screen!="play" or world.quit_pending:return
    age+=dt
    timer+=dt
    caption_left=maxf(.0,caption_left-dt)
    easy_start=maxf(.0,easy_start-dt)
    var speed=hero.ground_speed
    brake=lerpf(brake,(last_speed-speed)/dt,1.-exp(-dt*6.5))
    last_speed=speed
    if ask_leave and absf(speed)<.28 and not hero.road.air:
        finish(false)
        return
    if timer>.8 and (absf(brake)>6.75 or absf(speed)>12.8):
        ease=maxf(.0,ease-dt*(2.75 if absf(brake)>6.75 else 1.74))
    var watch=.0
    if state=="pause":
        var gaze=bus.to_local(route.current.look)
        watch=clampf(atan2(gaze.x,gaze.z),-.84,.84)
    guests.tick(dt,hero.steering,brake,watch)
    bus.slide_gates(dt,state=="leaving" or (state=="boarding" and timer<Party.TIME))
    if state=="boarding":
        if timer>Party.TIME+.77:
            has_passengers=true
            visited=[route.current.title]
            subtitle(route.current.title,route.current.text,9.27)
            beats+=1
            start_road()
        return
    if state=="leaving":
        if timer>Party.TIME+.95:finish(true)
        return
    if state=="pause":
        if timer>.416 and timer<5.64 and not lens.running and not lens.declined and cruise and view==0:lens.watch(timer)
        if timer>6.01 and lens.running:lens.leave()
        if timer>6.46:start_road()
        return
    route.track(hero.global_position)
    off_lane=absf(route.lateral)
    off_max=maxf(off_max,off_lane)
    if cruise and off_lane>5.34:
        lane_loss+=dt
        if lane_loss>1.54:
            cruise=false
            world.announce("请手动开回线路    ·    Q 再次启用巡航")
    else:lane_loss=.0
    if route.distance<6.8 and absf(speed)<.63 and not hero.road.air:
        stop_time+=dt
        if stop_time>.47:arrive()
    else:stop_time=.0
    if not approach_warn and route.remaining<43.:
        approach_warn=true
        world.sound.emit("click",.065,1.22)
    if cruise and not rider_pause and absf(speed)<.39 and route.distance>6.81:
        slow_time+=dt
        if slow_time>14.67:
            cruise=false
            slow_time=.0
            world.announce("道路暂时不通    ·    手动绕行后按 Q 恢复巡航")
    else:slow_time=.0

func camera(cam,dt:float,snap:bool)->bool:
    if not active or hero.vehicle!=bus or hero.photo or not bus.is_inside_tree():return false
    if lens.running:
        lens.update(cam,timer,world.archive.preference.motion)
        return true
    if not view:return false
    if hero.since_look>.72 and state=="pause" and view==2:
        var target=route.current.look-hero.global_position
        hero.view_yaw=lerp_angle(hero.view_yaw,atan2(target.x,target.z),1.-exp(-dt*2.3))
    elif hero.since_look>.73 and view==2:
        hero.view_yaw=lerp_angle(hero.view_yaw,hero.heading-1.22,1.-exp(-dt*6.1))
    var basis=bus.get_global_transform_interpolated()
    var seat=Vector3(.597,1.727,1.873) if view==1 else Vector3(-.617,1.657,.986)
    var point=basis*seat
    var facing=hero.forward(hero.view_yaw)*cos(hero.view_pitch)+UP*sin(hero.view_pitch)
    cam.global_position=point
    cam.look_at(point+facing,UP)
    cam.fov=76. if view==1 else 68.
    if snap:cam.reset_physics_interpolation()
    bus.visible=true
    hero.figure.visible=true
    return true
