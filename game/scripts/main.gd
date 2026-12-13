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
var mirror=preload("res://scripts/lake.gd").new()
var grove=preload("res://scripts/grove.gd").new()
var preview=false
var batches=[]
var frame_no=0

func _ready():
    print("Wind Letters | ",RenderingServer.get_video_adapter_name())
    font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"])
    font.font_weight=500
    metadata=JSON.parse_string(FileAccess.get_file_as_string("res://world/campus.json"))
    add_child(atmosphere)
    atmosphere.setup(metadata)
    add_child(campus)
    batches=Blocks.read_into(campus,"res://world/campus.bin",atmosphere.materials)
    Blocks.colliders(campus,metadata)
    Blocks.signs(campus,metadata,font)
    camera.near=.1
    camera.far=2450
    camera.fov=61
    add_child(camera)
    camera.current=true
    add_child(mirror)
    mirror.initialise(camera,atmosphere)
    add_child(grove)
    grove.initialise(camera,atmosphere,metadata)
    camera.position=Vector3(-5,2.15,43)
    camera.look_at(Vector3(0,13,-145))
    var args=OS.get_cmdline_user_args()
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
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    print("World ready at ",Time.get_ticks_msec()," ms. Draw groups: ",batches.size())

func inspect(path:String):
    var task=JSON.parse_string(FileAccess.get_file_as_string(path))
    for shot in task:
        camera.global_position=Blocks.position3(shot.eye)
        camera.look_at(Blocks.position3(shot.target))
        camera.fov=shot.get("fov",60.)
        camera.reset_physics_interpolation()
        atmosphere.clock=shot.get("time",14.)
        atmosphere.cloud=shot.get("cloud",0.)
        atmosphere.wet=shot.get("wet",0.)
        atmosphere.update_lighting()
        for i in shot.get("frames",28):await RenderingServer.frame_post_draw
        var im=get_viewport().get_texture().get_image()
        var status=im.save_png(shot.path)
        print("FRAME ",shot.path," save=",error_string(status)," time=",Time.get_ticks_msec()," fps=",Engine.get_frames_per_second()," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tris=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
    get_tree().quit()

func _input(e):
    if preview:return
    if e is InputEventMouseMotion:
        camera.rotation.y-=e.relative.x*.002
        camera.rotation.x=clampf(camera.rotation.x-e.relative.y*.002,-1.51,1.51)
    if e.is_action_pressed("ui_cancel"):
        get_tree().quit()

func _process(dt):
    for i in examples.size():
        examples[i].animate(dt,1.72 if i%2 else 0.)
    if preview:return
    var move=Vector3(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),0,float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
    camera.position+=camera.basis*move*dt*(23 if Input.is_key_pressed(KEY_SHIFT) else 5)
