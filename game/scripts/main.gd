extends Node3D
const Person=preload("res://scripts/person.gd")
var examples=[]
const Blocks=preload("res://scripts/blocks.gd")
const Atmosphere=preload("res://scripts/atmosphere.gd")
var campus:=Node3D.new()
var atmosphere=Atmosphere.new()
var metadata:Dictionary
var camera:=Camera3D.new()
var font:=SystemFont.new()
var services=preload("res://scripts/campus_services.gd").new()
var climate=preload("res://scripts/climate.gd").new()
var wings=preload('res://scripts/wings.gd').new()
var interiors=preload("res://scripts/interiors.gd").new()
var furniture=preload("res://scripts/furniture.gd").new()
var mirror=preload("res://scripts/lake.gd").new()
var grove=preload("res://scripts/grove.gd").new()
var preview=false
var batches=[]
var frame_no=0
const Traveller=preload("res://scripts/traveller.gd")
const Shapes=preload("res://scripts/objects.gd")
const Vehicle=preload("res://scripts/vehicle.gd")
var player
var sensitivity:=1.
var ray=preload("res://scripts/trace_effect.gd").new()
var rayview:=0
var ray_on:=false

func enable_rt(value:bool)->bool:
    if not value or not ray.supported() or ray.failed:
        camera.compositor=null
        ray.enabled=false
        ray_on=false
        return false
    ray.trees=metadata.trees
    ray.initialize()
    ray.update(atmosphere,camera,rayview)
    if not camera.compositor:camera.compositor=Compositor.new()
    camera.compositor.compositor_effects=[ray]
    ray.enabled=true
    ray_on=true
    return true

func _exit_tree():
    if is_instance_valid(camera):camera.compositor=null
    if ray:ray.shutdown()
    for optional in [sound,course,life,tour,athletics,armory,hands,daily]:
        if is_instance_valid(optional) and not optional.get_parent():optional.free()

var rides=[]
var nav=preload("res://scripts/network.gd").new()
var traffic=preload("res://scripts/traffic.gd").new()
var people=preload("res://scripts/people.gd").new()
var testing:=false
var frozen:=false
var archive=preload("res://scripts/archive.gd").new()
var journey=preload("res://scripts/journey.gd").new()
var prefs=preload("res://scripts/preferences.gd").new()
var course=preload("res://scripts/course.gd").new()
var sound=preload("res://scripts/sound.gd").new()
var life=preload("res://scripts/campus_life.gd").new()
var daily=preload("res://scripts/daily_life.gd").new()
var armory=preload("res://scripts/armory.gd").new()
var hands=preload("res://scripts/hands.gd").new()
var tour=preload("res://scripts/tour.gd").new()
var athletics=preload("res://scripts/athletics.gd").new()
var moments=preload("res://scripts/moments.gd").new()
var ui
var fauna=preload("res://scripts/fauna.gd").new()
var tide=preload("res://scripts/tide.gd").new()
var projection
var screen:="loading"
var clean:=false
var pages:=[]
var title_time:=.0
var quit_pending:=false
var started:=false
var first_screen=""
var last_view="play"
var photo_from:=false
var last_setting:=""
var fading:=.0
var title_pan:=.0
var after_load:=false
var intro_clock:=0.
var mouse_handled:=false
var boot_args:PackedStringArray
var recovering:=false

func bind_inputs():
    for pair in [["forward",KEY_W],["back",KEY_S],["left",KEY_A],["right",KEY_D],["sprint",KEY_SHIFT],["jump",KEY_SPACE],["ascend",KEY_E],["descend",KEY_Q],["stroll",KEY_CTRL],["guard",KEY_Y],["cooperate",KEY_F4]]:
        if not InputMap.has_action(pair[0]):InputMap.add_action(pair[0])
        var key=InputEventKey.new()
        key.physical_keycode=pair[1]
        InputMap.action_add_event(pair[0],key)

func announce(message:String):
    print("INFO ",message)
    if ui:ui.message(message)

func caption(message:String):
    if ui:
        ui.caption_text=message
        ui.caption_left=2.87

func _ready():
    print("Wind Letters | ",RenderingServer.get_video_adapter_name())
    font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"])
    font.font_weight=500
    metadata=JSON.parse_string(FileAccess.get_file_as_string("res://world/campus.json"))
    add_child(atmosphere)
    atmosphere.setup(metadata)
    Shapes.finishes=atmosphere.materials
    bind_inputs()
    add_child(campus)
    batches=Blocks.read_into(campus,"res://world/campus.bin",atmosphere.materials)
    Blocks.colliders(campus,metadata,furniture.match_colliders(metadata))
    Blocks.signs(campus,metadata,font)
    camera.near=.1
    camera.far=3750
    camera.fov=61
    add_child(camera)
    camera.current=true
    add_child(furniture)
    furniture.populate(self)
    add_child(interiors)
    interiors.prepare(self)
    add_child(wings)
    wings.setup(self)
    nav.prepare(metadata)
    add_child(traffic)
    traffic.populate(self)
    add_child(people)
    people.populate(self)
    add_child(mirror)
    mirror.initialise(camera,atmosphere)
    add_child(grove)
    grove.initialise(camera,atmosphere,metadata)
    add_child(services)
    add_child(climate)
    climate.initialise(self)
    add_child(fauna)
    fauna.initialise(self)
    add_child(tide)
    tide.initialize(self)
    camera.position=Vector3(-5,2.15,43)
    camera.look_at(Vector3(0,13,-145))
    var args=OS.get_cmdline_user_args()
    if "--rt" in args and "--qa" in args:enable_rt(true)
    if "--cast" in args:
        for i in Person.STYLES.size():
            var fig=Person.new()
            add_child(fig)
            fig.wear(Person.STYLES[i],0)
            fig.position=Vector3(-3.2+1.27*i,.12,43.)
            examples.append(fig)
    if "--qa" in args:
        preview=true
        call_deferred("inspect",args[args.find("--qa")+1])
    elif "--quit-on-start" in args:
        get_tree().quit()
    else:
        testing="--playtest" in args
        boot_args=args
        archive.initialise(self,args)
        clean="--clean" in args
        player=Traveller.new()
        add_child(player)
        player.notice.connect(announce)
        player.initialise(self,camera)
        player.active=false
        add_child(sound)
        sound.init(self)
        prefs.initialise(self,args)
        add_child(course)
        course.initialize(self)
        journey.initialize(self)
        moments.initialize(self)
        add_child(life)
        life.setup(self)
        add_child(tour)
        tour.init(self)
        add_child(athletics)
        athletics.setup(self)
        add_child(hands)
        hands.setup(self)
        add_child(daily)
        daily.setup(self)
        add_child(armory)
        armory.setup(self)
        projection=preload("res://scripts/projection.gd").new()
        add_child(projection)
        projection.initialize(self)
        var layer=CanvasLayer.new()
        layer.layer=10
        add_child(layer)
        ui=preload("res://scripts/hud.gd").new()
        layer.add_child(ui)
        ui.init(self)
        if not testing:get_tree().set_auto_accept_quit(false)
        if (testing and not "--menu" in args) or "--direct" in args:
            call_deferred("enter","--resume" in args or not testing)
        else:to_title()
        if testing:
            var sim=preload("res://scripts/pilot.gd").new()
            add_child(sim)
            sim.call_deferred("run",self,args[args.find("--playtest")+1])
    print("World ready at ",Time.get_ticks_msec()," ms. Draw groups: ",batches.size())

func inspect(path:String):
    var task=JSON.parse_string(FileAccess.get_file_as_string(path))
    for shot in task:
        camera.global_position=Blocks.position3(shot.eye)
        wings.ensure(camera.global_position,true)
        camera.look_at(Blocks.position3(shot.target))
        camera.fov=shot.get("fov",60.)
        camera.reset_physics_interpolation()
        climate.inspect(shot)
        atmosphere.materials[2].set_shader_parameter("debug_water",int(shot.get("water",0)))
        rayview=int(shot.get("rtdebug",0))
        if shot.has("rt"):enable_rt(shot.rt)
        for i in shot.get("frames",28):await RenderingServer.frame_post_draw
        var im=get_viewport().get_texture().get_image()
        var status=im.save_png(shot.path)
        print("FRAME ",shot.path," save=",error_string(status)," time=",Time.get_ticks_msec()," fps=",Engine.get_frames_per_second()," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tris=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
    get_tree().quit()


func change(id:String):
    var prior=screen
    if athletics.active and id!="play":
        athletics.pressed=0
        athletics.charge=.0
    if id!="play":
        armory.cease()
        if hands and hands.basketball.pressed:hands.end_action()
    if id in ["bus","photo","talk","piano"]:armory.holster()
    screen=id
    frozen=not id in ["play","bus","title"]
    furniture.pause_motion(frozen or id=="title")
    player.active=(id=="play" or id=="photo") and not (course.running and course.remaining>0.)
    player.photo=id=="photo"
    player.jump_pending=false
    if not testing:
        var mode=Input.MOUSE_MODE_CAPTURED if id in ["play","photo","bus"] else Input.MOUSE_MODE_VISIBLE
        if Input.mouse_mode!=mode:Input.mouse_mode=mode
    if ui:ui.enter(id,prior)

func open_page(id:String):
    pages.append([screen,ui.selection,ui.tab])
    change(id)

func back():
    if pages.is_empty():
        change("play" if journey.active else "title")
        return
    var item=pages.pop_back()
    if screen=="settings":archive.store_preferences()
    change(item[0])
    ui.selection=item[1]
    ui.tab=item[2]
    sound.emit("click",.114,.91)

func to_title():
    if tour.active:tour.finish(false,false)
    if athletics.active:athletics.stop(true)
    if player.street.active:player.street.cancel()
    if journey.active:
        journey.save_now()
        journey.active=false
    armory.clear_scene()
    life.patrol.reset()
    climate.live.stop()
    if services.enabled:services.toggle()
    if course.running:course.cancel(false)
    if traffic.player_aboard:
        traffic.player_aboard=null
        player.collision_layer=1
    if projection:projection.stop()
    if player.school.active:player._remove_vehicle()
    player.hide()
    if player.in_seat:player.stand(true)
    moments.finale=.0
    moments.had_coffee=.0
    moments.meal_time=.0
    moments.waiting=-1
    moments.talker=null
    people.talking=null
    player.fps_cam=false
    title_time=.0
    pages.clear()
    change("title")
    ui.reset_messages()
    climate.inspect({"time":16.62,"weather":3,"wet":.76,"cloud":.12})
    update_title(.0)

func enter(restore:=true):
    furniture.reset()
    ui.reset_messages()
    pages.clear()
    player.show()
    player.figure.backpack.visible=true
    player.zoom=1.
    player.fps_cam=false
    change("play")
    if projection:projection.stop()
    journey.begin(restore)
    life.begin()
    hands.reset()
    daily.reset()
    armory.reset()
    if fauna:fauna.restart()
    intro_clock=1.9
    fading=.54
    sound.emit("start",.221)

func resume_play():
    pages.clear()
    if traffic.player_aboard:change("bus")
    else:change("play")

func update_title(dt:float):
    title_time+=dt
    var orbit=title_time*.125
    var eye=Vector3(5.35+sin(orbit)*1.88,1.66+cos(orbit*.85)*.125,272.44+sin(orbit*.74)*.96)
    camera.position=eye
    camera.look_at(Vector3(-2.24+sin(orbit)*.91,3.49,244.))
    camera.fov=52.9

func travel(pos:Vector3,yaw:float,label:String):
    if tour.active:tour.finish(false,false)
    if athletics.active:athletics.stop(true)
    if traffic.player_aboard:moments.leave_bus()
    if course.running:course.cancel(false)
    resume_play()
    if player.in_seat:player.stand(true)
    armory.holster()
    journey.go(pos,yaw,label)
    fading=.46

func start_trial(index:int):
    if tour.active:tour.finish(false,false)
    if athletics.active:athletics.stop(true)
    if traffic.player_aboard:moments.leave_bus()
    if player.in_seat:player.stand(true)
    resume_play()
    course.start(index)
    fading=.41

func photo_toggle():
    if screen=="photo":
        change("play")
        player.update_camera(.01,true)
    elif screen=="play":
        if course.running:
            announce("计时中   ·   按 X 退出计时后可拍照")
            return
        change("photo")
        player.photo_offset=Vector3.ZERO
        player.photo_fov=58.
        if player.global_position.distance_to(Traveller.HOME)<5.7 and absf(player.view_pitch+.145)<.045:player.view_pitch=.099
        player.update_camera(.016,true)
        journey.last_check=0.
        sound.emit("click",.141,.81)

func _notification(what):
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not testing and screen=="piano":moments.instrument.release_all()
    if what==NOTIFICATION_WM_CLOSE_REQUEST and not preview and not testing and player:
        leave()
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not testing and not preview and screen in ["play","bus"]:
        open_page("pause")

func leave():
    if quit_pending:return
    quit_pending=true
    if journey.active:journey.save_now()
    archive.store_preferences()
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    finish(0)

func finish(code:int):
    frozen=true
    if player:player.active=false
    quit_pending=true
    if projection:projection.stop()
    if tour.active:tour.finish(false,false)
    if moments.instrument:
        if screen=="piano":moments.instrument.leave()
        moments.instrument.shutdown()
    # A fixed-frame test clock can run much faster than the mixer. Allow a
    # real buffer interval to resume silent loops, then drain all stop events.
    sound.resume_for_shutdown()
    var until=Time.get_ticks_msec()+117
    while Time.get_ticks_msec()<until:await get_tree().process_frame
    sound.shutdown()
    until=Time.get_ticks_msec()+213
    while Time.get_ticks_msec()<until:await get_tree().process_frame
    get_tree().quit(code)

func _input(e):
    if preview or not player or not player.initialised or not ui or screen=="loading" or quit_pending:return
    # The system cursor can enter a replay window as it opens and cancel
    # postcard views. Only the recorded pointer belongs to a playtest.
    if testing and e is InputEventMouse and not e.has_meta("replay"):return
    if journey.recording or life.timer>.0:return
    if life.down and screen=="play":
        if e is InputEventMouseMotion:player.mouse_motion(e.relative)
        if not (e is InputEventKey) or (e.physical_keycode if e.physical_keycode else e.keycode) not in [KEY_HOME,KEY_ESCAPE,KEY_F1,KEY_F5,KEY_M,KEY_TAB,KEY_J]:return
    if player.street.active and screen=="play":
        if e is InputEventKey and e.pressed and not e.echo:
            var key=e.physical_keycode if e.physical_keycode else e.keycode
            if key in [KEY_ESCAPE,KEY_F,KEY_X]:player.street.cancel()
        return
    if screen=="play" and tour.active and tour.input(e):return
    if screen=="play" and athletics.active and athletics.input(e):return
    if screen=="play" and armory.input(e):return
    if screen=="play" and hands.input(e):return
    if e is InputEventMouseMotion:
        if screen in ["play","photo"]:player.mouse_motion(e.relative)
        elif screen=="bus":
            moments.bus_orbit-=e.relative.x*.00334*sensitivity
            moments.bus_pitch=clampf(moments.bus_pitch-e.relative.y*.00252,-1.23,.43)
        else:ui.pointer(e)
    if e is InputEventMouseButton:
        if screen in ["play","photo","bus"]:
            if not e.pressed:return
            if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
                var step=-1. if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.
                if screen=="bus":moments.bus_range=clampf(moments.bus_range+step*.82,5.,19.)
                else:player.scroll(step)
            elif screen=="photo" and e.button_index==MOUSE_BUTTON_LEFT:journey.photograph()
            elif e.button_index==MOUSE_BUTTON_RIGHT and screen!="bus":photo_toggle()
        else:ui.pointer(e)
    if not e is InputEventKey:return
    var k=e.physical_keycode if e.physical_keycode else e.keycode
    if screen=="piano" and k!=KEY_F11:
        if not e.echo:moments.instrument.input(k,e.pressed)
        return
    if not e.pressed:return
    if e.echo and not (screen in ["map","journal","settings"] and k in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]):return
    if screen in ["play","bus","photo","now","services","pause"] and k in climate.SHORTCUTS:
        select_scene(k)
        return
    if k==KEY_F11:
        prefs.flip("fullscreen")
        return
    if screen=="photo":
        match k:
            KEY_P,KEY_ESCAPE:photo_toggle()
            KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:journey.photograph()
            KEY_TAB:ui.clean_photo=not ui.clean_photo
            KEY_G:prefs.flip("photo_grid")
            KEY_T:climate.next_hour()
            KEY_R:climate.set_weather(climate.mode+1,true)
            KEY_BACKSPACE:
                player.photo_offset=Vector3.ZERO
                player.photo_fov=58.
        return
    if screen=="talk":
        if k==KEY_ESCAPE:moments.end_talk()
        else:ui.key_pressed(k)
        return
    if not screen in ["play","bus"]:
        ui.key_pressed(k)
        return
    if player.parkour.active and k!=KEY_ESCAPE:
        if player.parkour.climb.stage=="hang":
            if k==KEY_SPACE:player.parkour.climb.command="up"
            if k==KEY_X:player.parkour.climb.command="drop"
        return
    if screen=="play" and player.school.active and player.school.input(k):return
    match k:
        KEY_ESCAPE:open_page("pause")
        KEY_F1:open_page("guide")
        KEY_F5:journey.save_now(true)
        KEY_F2:daily.toggle_umbrella()
        KEY_TAB:prefs.flip("hud")
        KEY_I:open_page("services")
        KEY_L:open_page("now")
        KEY_M:open_page("map")
        KEY_O:
            if screen=="play" and not athletics.active:open_page("bag")
        KEY_G:open_page("trials")
        KEY_J:open_page("journal")
        KEY_N:sound.next_station()
        KEY_HOME:travel(Traveller.HOME,PI,"世纪之钟")
        KEY_X:
            if course.running:course.cancel()
            elif journey.pin.is_finite():
                journey.clear_mark()
                announce("已清除地图标记")
        KEY_T:
            climate.next_hour()
            announce("时钟   ·   "+climate.time_label())
        KEY_R:
            climate.set_weather(climate.mode+1)
            announce("天气   ·   "+climate.weather_label())
        KEY_F:
            if screen=="bus":moments.leave_bus()
            else:
                if course.running:course.cancel(false)
                moments.use_ride()
    if screen!="play":return
    match k:
        KEY_F3:player.school.start()
        KEY_SPACE:player.jump_pending=true
        KEY_C:
            if not course.running:player.change_height(not player.crouching)
        KEY_Z:
            if player.mode==0 and not player.water.active and not player.in_seat and not course.running and player.is_on_floor():moments.greet()
        KEY_B:
            if not course.running and player.mode==0 and not player.in_seat and not player.water.active and player.is_on_floor():
                if not player.crouching or player.change_height(false):player.dancing=not player.dancing
        KEY_1,KEY_2,KEY_3,KEY_4:
            if course.running:course.cancel(false)
            if player.in_seat and not player.stand():return
            if k==KEY_4:player.ride(1,"scooter")
            else:player.ride(k-KEY_0)
        KEY_Y:
            if player.mode!=0:life.repair()
        KEY_Q:
            if player.mode==0 and not player.water.active and not course.running:player.street.cycle()
        KEY_H:
            if player.water.zone==3:player.water.toggle_lap()
            elif player.water.zone==2:tide.shoal.call_fish()
            else:sound.ring()
        KEY_V:player.fps_cam=not player.fps_cam
        KEY_E:
            if player.mode==0 and not player.water.active:moments.interact()
        KEY_P:photo_toggle()

func select_scene(key:int):
    if screen in ["now","services","pause"]:resume_play()
    climate.preset(key)
    announce("自由漫游   ·   "+climate.time_label()+"   "+climate.weather_label())

func _process(dt):
    if ray_on:
        if ray.failed:
            enable_rt(false)
            archive.preference.raytrace=false
            announce("光追不可用   ·   已切换到常规反射")
        else:ray.update(atmosphere,camera,rayview)
    for i in examples.size():
        examples[i].animate(dt,1.72 if i%2 else 0.)
    if preview or not player or not ui or quit_pending:return
    if screen=="title":update_title(dt)
    fading=maxf(.0,fading-dt)
    intro_clock=maxf(.0,intro_clock-dt)
    journey.update(dt)
    moments.update(dt)

