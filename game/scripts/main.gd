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
var climate=preload("res://scripts/climate.gd").new()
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

var rides=[]
var nav=preload("res://scripts/network.gd").new()
var traffic=preload("res://scripts/traffic.gd").new()
var people=preload("res://scripts/people.gd").new()
var testing:=false
var frozen:=false

func bind_inputs():
    for pair in [["forward",KEY_W],["back",KEY_S],["left",KEY_A],["right",KEY_D],["sprint",KEY_SHIFT],["jump",KEY_SPACE],["ascend",KEY_E],["descend",KEY_Q],["stroll",KEY_CTRL]]:
        if not InputMap.has_action(pair[0]):InputMap.add_action(pair[0])
        var key=InputEventKey.new()
        key.physical_keycode=pair[1]
        InputMap.action_add_event(pair[0],key)

func announce(message:String):
    print("INFO ",message)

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
    Blocks.colliders(campus,metadata)
    Blocks.signs(campus,metadata,font)
    camera.near=.1
    camera.far=3750
    camera.fov=61
    add_child(camera)
    camera.current=true
    add_child(furniture)
    furniture.populate(self)
    nav.prepare(metadata)
    add_child(traffic)
    traffic.populate(self)
    add_child(people)
    people.populate(self)
    add_child(mirror)
    mirror.initialise(camera,atmosphere)
    add_child(grove)
    grove.initialise(camera,atmosphere,metadata)
    add_child(climate)
    climate.initialise(self)
    camera.position=Vector3(-5,2.15,43)
    camera.look_at(Vector3(0,13,-145))
    var args=OS.get_cmdline_user_args()
    if "--rt" in args:enable_rt(true)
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
        player=Traveller.new()
        add_child(player)
        player.notice.connect(announce)
        player.initialise(self,camera)
        if testing:
            var sim=preload("res://scripts/pilot.gd").new()
            add_child(sim)
            sim.call_deferred("run",self,args[args.find("--playtest")+1])
        else:
            Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    print("World ready at ",Time.get_ticks_msec()," ms. Draw groups: ",batches.size())

func inspect(path:String):
    var task=JSON.parse_string(FileAccess.get_file_as_string(path))
    for shot in task:
        camera.global_position=Blocks.position3(shot.eye)
        camera.look_at(Blocks.position3(shot.target))
        camera.fov=shot.get("fov",60.)
        camera.reset_physics_interpolation()
        climate.inspect(shot)
        rayview=int(shot.get("rtdebug",0))
        if shot.has("rt"):enable_rt(shot.rt)
        for i in shot.get("frames",28):await RenderingServer.frame_post_draw
        var im=get_viewport().get_texture().get_image()
        var status=im.save_png(shot.path)
        print("FRAME ",shot.path," save=",error_string(status)," time=",Time.get_ticks_msec()," fps=",Engine.get_frames_per_second()," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tris=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
    get_tree().quit()

func _input(e):
    if preview or not player or not player.initialised:return
    if e is InputEventMouseMotion:
        player.mouse_motion(e.relative)
    if e is InputEventMouseButton and e.pressed:
        if e.button_index==MOUSE_BUTTON_WHEEL_UP:player.scroll(-1.)
        if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:player.scroll(1.)
    if e is InputEventKey and e.pressed and not e.echo:
        var k=e.physical_keycode if e.physical_keycode else e.keycode
        match k:
            KEY_ESCAPE:get_tree().quit()
            KEY_SPACE:player.jump_pending=true
            KEY_HOME:player.teleport(Traveller.HOME,PI)
            KEY_1:player.ride(Traveller.BIKE)
            KEY_2:player.ride(Traveller.CAR)
            KEY_3:player.ride(Traveller.PLANE)
            KEY_F:
                if player.mode:player.dismount()
                else:
                    for v in player.parked+rides:
                        if v.global_position.distance_to(player.global_position)<3.6:
                            player.mount_nearby(v)
                            break
            KEY_V:player.fps_cam=not player.fps_cam
            KEY_P:
                player.photo=not player.photo
                player.photo_offset=Vector3.ZERO
            KEY_T:climate.next_hour()
            KEY_R:climate.set_weather(climate.mode+1)

func _process(dt):
    if ray_on:ray.update(atmosphere,camera,rayview)
    for i in examples.size():
        examples[i].animate(dt,1.72 if i%2 else 0.)
    if preview:return
