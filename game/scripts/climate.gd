extends Node3D
const NAMES=["晴","多云","阵雨","雨后","小雪","薄雾"]
const STAGES=[
    [0.,0.,0.,0.,.76,.0],
    [.78,.03,0.,0.,1.27,.13],
    [.99,.97,1.,0.,2.24,.29],
    [.28,.96,0.,0.,.7,.12],
    [.92,.32,0.,.91,.8,.31],
    [.54,.21,0.,0.,.32,.98]]
const SHORTCUTS=[KEY_F6,KEY_F7,KEY_F8,KEY_F9,KEY_F10]
const SCENE_NAMES=["白天","夜晚","雪景","雨季","放晴"]
const MOMENTS=[6.75,9.4,12.3,15.4,17.34,18.28,21.6,1.4,5.75]
var live = preload("res://scripts/shahe_now.gd").new()
var world
var sky
var mode:=0
var cloud:=0.
var drizzle:=0.
var wet:=0.
var snow:=0.
var wind:=.76
var mist:=0.
var tick:=0.
var since_light:=0.
var until_weather:=690.
var day:=1
var time_scale:=1.
var auto_weather=true
var rain_mat:ShaderMaterial
var snow_mat:ShaderMaterial
var leaf_mat:ShaderMaterial
var jets:ShaderMaterial
var rain_obj
var snow_obj
var leaf_obj
var jet_obj
var lamp_pools=[]
var quality:=2
var extra_show:=0.
var rng=RandomNumberGenerator.new()
var roof:Image
var accum=0.

func initialise(root):
    world=root
    sky=world.atmosphere
    add_child(live)
    rng.seed=19521025
    rain_obj=build_particles("drizzle",13000,0)
    snow_obj=build_particles("drizzle",8300,1)
    leaf_obj=build_particles("drizzle",410,2)
    jet_obj=build_particles("fountain",40*85,3)
    rain_mat=rain_obj.material_override
    snow_mat=snow_obj.material_override
    leaf_mat=leaf_obj.material_override
    jets=jet_obj.material_override
    var depth=load("res://art/roof.png")
    roof=depth.get_image()
    if roof.is_compressed():roof.decompress()
    for m in [rain_mat,snow_mat,leaf_mat]:
        m.set_shader_parameter("roof",depth)
    for z in [9.,14.5,21.]:
        var light=OmniLight3D.new()
        light.light_color=Color("54bcea")
        light.position=Vector3(0.,1.46,z)
        light.omni_range=9.6
        light.omni_attenuation=1.78
        light.visible=false
        add_child(light)
        lamp_pools.append(light)
    set_quality(2)
    apply_light()
    process_priority=55

func build_particles(id:String,count:int,k:int):
    var node=MultiMeshInstance3D.new()
    var mm=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.mesh=QuadMesh.new()
    mm.instance_count=count
    # Identity matrices are used only to keep the renderer's transforms valid.
    var buf=PackedFloat32Array()
    buf.resize(count*12)
    for i in count:
        buf[i*12]=1.
        buf[i*12+5]=1.
        buf[i*12+10]=1.
    mm.buffer=buf
    node.multimesh=mm
    var mat=ShaderMaterial.new()
    mat.shader=load("res://shaders/"+id+".gdshader")
    node.material_override=mat
    if k<3:mat.set_shader_parameter("brush",k)
    node.layers=4 if k<3 else 1
    node.custom_aabb=AABB(Vector3(-640.,-9.,-640.),Vector3(1280,250,1280)) if k<3 else AABB(Vector3(-7.,-.5,5.),Vector3(14.,8.,21.))
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
    add_child(node)
    return node

func set_quality(v:int):
    quality=v
    rain_obj.multimesh.visible_instance_count=[2900,6100,9400,13000][v]
    snow_obj.multimesh.visible_instance_count=[1900,3700,6200,8300][v]
    leaf_obj.multimesh.visible_instance_count=[62,130,240,410][v]

func inside(p:Vector3)->bool:
    var x=roundi(p.x*2.)+1088
    var z=roundi(p.z*2.)+1088
    if x<0 or x>=2176 or z<0 or z>=2176:return false
    return roof.get_pixel(x,z).r*102.>p.y+.36

func set_weather(w:int,instant:=false):
    live.stop(false)
    mode=posmod(w,NAMES.size())
    until_weather=rng.randf_range(385.,771.)
    if instant:
        var spec=STAGES[mode]
        cloud=spec[0]
        wet=spec[1]
        drizzle=spec[2]
        snow=spec[3]
        wind=spec[4]
        mist=spec[5]
        apply_light()
        visuals()

func preset(key:int):
    # Keep time and precipitation independent so a snowy night takes two keys.
    if key not in SHORTCUTS:return
    live.stop(false)
    if key in [KEY_F6,KEY_F7]:
        sky.clock=12.25 if key==KEY_F6 else 21.25
        apply_light()
        visuals()
    else:
        set_weather({KEY_F8:4,KEY_F9:2,KEY_F10:0}[key],true)

func next_hour():
    live.stop(false)
    var best=INF
    var to=0.
    for moment in MOMENTS:
        var gap=fposmod(moment-sky.clock,24.)
        if gap<.24:continue
        if gap<best:
            to=moment
            best=gap
    if to<sky.clock:day+=1
    sky.clock=to
    apply_light()

func time_label()->String:
    var tm=floori(sky.clock*60.)%1440
    return "%02d:%02d"%[tm/60,tm%60]

func weather_label()->String:
    if live.active and not live.weather.is_empty():return live.weather.label
    return NAMES[mode]

func apply_light():
    if not live.active:sky.winter=smoothstep(.12,.8,snow)
    sky.cloud=cloud
    sky.wet=wet
    sky.rain=drizzle
    sky.snowfall=snow
    sky.mist=mist
    sky.update_lighting()
    var leaves=world.grove.leaves
    leaves.set_shader_parameter("wetness",wet)
    leaves.set_shader_parameter("snow",snow)
    leaves.set_shader_parameter("gust",wind)
    leaves.set_shader_parameter("fall",live.fall if live.active else .85+snow*.15)
    leaves.set_shader_parameter("winter",sky.winter)
    sky.materials[2].set_shader_parameter("breeze",wind)
    sky.materials[0].set_shader_parameter("rainfall",drizzle)
    sky.materials[2].set_shader_parameter("rainfall",drizzle)
    for m in [rain_mat,snow_mat,leaf_mat]:
        m.set_shader_parameter("darkness",sky.darkness)
        m.set_shader_parameter("rain",drizzle)
        m.set_shader_parameter("snow",snow)
        m.set_shader_parameter("wind",Vector3(wind,0.,wind*.38))

func visuals():
    rain_obj.visible=drizzle>.01
    snow_obj.visible=snow>.01
    leaf_obj.visible=(not live.active or (live.fall>.4 and sky.winter<.76)) and world.camera.position.y<21. and snow<.5 and drizzle<.62
    for obj in [rain_obj,snow_obj,leaf_obj]:
        if obj.visible:obj.material_override.set_shader_parameter("tick",tick)
    var active=(sky.winter<.75 and sky.clock>7.6 and sky.clock<21.4) or extra_show>0.
    var k=1. if active and drizzle<.66 and snow<.51 else 0.
    if extra_show>0.:k=1.
    jet_obj.visible=k>.0
    if jet_obj.visible:
        jets.set_shader_parameter("tick",tick)
        jets.set_shader_parameter("darkness",sky.darkness)
        jets.set_shader_parameter("power",k)
    for i in lamp_pools.size():
        var light=lamp_pools[i]
        light.visible=k>.01 and sky.darkness>.16
        if light.visible:
            light.light_energy=k*(.8+.4*sin(tick*2.+i))*sky.darkness*2.76
            light.light_color=Color("55bdff").lerp(Color("c971ce"),.5+.47*sin(tick*.59+i*.87))

func inspect(shot):
    sky.clock=shot.get("time",14.)
    set_weather(int(shot.get("weather",0)),true)
    cloud=shot.get("cloud",cloud)
    wet=shot.get("wet",wet)
    drizzle=shot.get("rain",drizzle)
    snow=shot.get("snow",snow)
    mist=shot.get("mist",mist)
    apply_light()
    visuals()

func _process(dt):
    if not world:return
    if world.screen=="now":
        live.refresh()
    if world.screen=="photo" and live.active:
        live.refresh()
        since_light+=dt
        if since_light>=1.:
            since_light=0.
            apply_light()
    if world.frozen:return
    if live.active:live.refresh()
    tick+=dt
    if extra_show>0.:extra_show-=dt
    if not world.preview and not world.testing and not live.active:
        sky.clock+=dt*time_scale/209.
        if sky.clock>=24.:
            sky.clock-=24.
            day+=1
        if auto_weather:
            until_weather-=dt
            if until_weather<=0.:
                var nexts=[[0,1,5],[0,2,2],[3,3,1],[0,0,1],[1,0],[0,1]][mode]
                set_weather(nexts[rng.randi_range(0,nexts.size()-1)])
    if not world.preview:
        var spec=STAGES[mode]
        if live.active and not live.weather.is_empty():spec=live.weather.spec
        cloud=move_toward(cloud,spec[0],dt*.31)
        drizzle=move_toward(drizzle,spec[2],dt*.58)
        wet=move_toward(wet,spec[1],dt*.27)
        snow=move_toward(snow,spec[3],dt*.26)
        wind=move_toward(wind,spec[4],dt*.76)
        mist=move_toward(mist,spec[5],dt*.27)
        since_light+=dt
        if since_light>=.18:
            since_light=0.
            apply_light()
    visuals()

