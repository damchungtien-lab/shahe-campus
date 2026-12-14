extends Node3D
## Daylight from above the pool, first-person underwater optics, wakes and
## the seven folded stars. Movement and transitions live in swimmer.gd.
const STARS=[
    Vector3(.0,-1.54,28.),Vector3(-9.6,-2.47,-9.),Vector3(6.5,-1.93,-52.),
    Vector3(2.,-2.17,127.),Vector3(31.7,-4.25,131.),Vector3(17.8,-3.72,88.),Vector3(48.,-2.94,107.)]
var world
var wet:=false
var display:=ColorRect.new()
var filter_mat:=ShaderMaterial.new()
var env:Environment
var layers=[]
var projection=[]
var sky
var water
var hero
var burst
var grit
var breath
var foam=[]
var markers=[]
var star_gleams=[]
var time:=0.
var hit_age:=10.
var point:=Vector3.ZERO
var intensity:=.0
var close_id:=-1
var last_zone:=0
var near=999.
var activity:=.0
var shoal
var helper_mode:=false
var ripple=Vector4(-3000.,-3000.,1.,0.)

func cloud(style:int,count:int):
    var multi=MultiMesh.new()
    multi.transform_format=MultiMesh.TRANSFORM_3D
    multi.mesh=QuadMesh.new()
    multi.instance_count=count
    multi.custom_aabb=AABB(Vector3(-88.,-16.,-91.),Vector3(202.,49.,268.))
    var model=MultiMeshInstance3D.new()
    model.multimesh=multi
    var m=ShaderMaterial.new()
    m.shader=preload("res://shaders/rivulets.gdshader")
    m.set_shader_parameter("kind",style)
    m.render_priority=4
    model.material_override=m
    model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    model.layers=2
    model.hide()
    add_child(model)
    layers.append(model)
    return model

static func paper()->ArrayMesh:
    var s=SurfaceTool.new()
    s.begin(Mesh.PRIMITIVE_TRIANGLES)
    for side in [-1.,1.]:
        var root=Vector3(.0,.047,.439)
        var fold=Vector3(side*.082,.061,-.273)
        var tail=Vector3(.0,-.103,-.359)
        var tip=Vector3(.357*side,.112,-.38)
        for tri in [[root,fold,tail],[root,tip,fold]]:
            for i in 3:
                s.set_color(Color(1.,1.,.69) if i==0 else Color(1.,.46 if tri[1]==fold else .86,.12))
                s.add_vertex(tri[i])
    s.generate_normals()
    return s.commit()

func initialize(root):
    world=root
    sky=world.atmosphere
    water=sky.materials[2]
    var layer=CanvasLayer.new()
    layer.layer=2
    add_child(layer)
    layer.add_child(display)
    filter_mat.shader=preload("res://shaders/submerged.gdshader")
    display.mouse_filter=Control.MOUSE_FILTER_IGNORE
    display.material=filter_mat
    display.hide()
    display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    burst=cloud(0,527)
    grit=cloud(1,1705)
    breath=cloud(2,43)
    for i in 2:foam.append(cloud(4,66))
    var m=StandardMaterial3D.new()
    m.cull_mode=BaseMaterial3D.CULL_DISABLED
    m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    m.vertex_color_use_as_albedo=true
    m.emission_enabled=true
    m.emission=Color(1.,.479,.081)
    m.emission_energy_multiplier=1.47
    var origami=paper()
    for p in STARS:
        var model=MeshInstance3D.new()
        model.mesh=origami
        model.material_override=m
        model.layers=2
        model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(model)
        model.position=p
        model.hide()
        markers.append(model)
        var gold=cloud(3,61)
        gold.material_override.set_shader_parameter("anchor",p)
        star_gleams.append(gold)
    shoal=preload("res://scripts/shoal.gd").new()
    add_child(shoal)
    shoal.initialize(root)
    process_priority=84

func splash(p:Vector3,power:float):
    point=p
    point.y=.084
    hit_age=.0
    intensity=power
    var m=burst.material_override
    m.set_shader_parameter("anchor",point)
    m.set_shader_parameter("power",power)
    if power>=.74:world.sound.emit("splash",minf(.524,.313*power),1.13-.17*power)
    else:world.sound.emit("wade",.183,1.22)

func stroke(_p:Vector3,depth:float,speed:float):
    world.sound.emit("wade",(.068+.019*speed)*(.37 if depth>.33 else 1.),(.63 if depth>.33 else .94)+sin(time*4.1)*.094)

func sample_swimmer(dt:float,p:Vector3,depth:float):
    near=999.
    close_id=-1
    if world.player.water.zone==3:return
    var data=world.journey.state
    var body=p+Vector3.UP*1.32
    for i in STARS.size():
        if data.stars.has(str(i)) or (i<3)!=(world.player.water.zone==1):continue
        var d=body.distance_to(STARS[i])
        if d<near:
            near=d
            close_id=i
        if d<1.58 and depth>.65 and absf(body.y-STARS[i].y)<1.14:
            data.stars[str(i)]=world.climate.day
            world.sound.emit("star",.36,1.+data.stars.size()*.035)
            world.announce("星光纸飞机    ·    %d / 7     %s"%[data.stars.size(),["天枢","天璇","天玑","天权","玉衡","开阳","摇光"][i]])
            if data.stars.size()==STARS.size():
                world.journey.badge("stars")
                world.caption("所有的星星都回来了。夜里下水时，游过的地方会亮。")
            world.journey.pending_save=1.2
            close_id=-1
            break

func draw_signal(ui):
    if world.player.water.zone==3:
        var swimmer=world.player.water
        var text="H    50 m 往返计时"
        if swimmer.lap>0:
            text="%.2f s   ·   %s    H 取消"%[swimmer.seconds,"折返" if swimmer.lap==2 else "出发"]
            if swimmer.sprint_armed:text="按住 W 出发   ·   Shift 加速"
        elif world.journey.state.pool_best>0.:
            text+="    最快  %.2f s"%world.journey.state.pool_best
        ui.pen(ui.w-56.,ui.h-216.,text,20,ui.TEXT,ui.zh,2,-1,true)
        return
    if world.player.water.zone==2:
        ui.pen(ui.w-56.,ui.h-234.,"H    轻拍水面" if shoal.left<=.0 else "放慢动作   ·   等鱼群靠近",18,ui.TEXT,ui.zh,2,-1,true)
    if close_id<0 or world.player.water.depth<.25:return
    if world.journey.pin.is_finite():return
    ui.aim_world(STARS[close_id],near)
    var target_depth=-STARS[close_id].y+.14
    var delta=world.player.water.depth-target_depth
    var dir="上浮" if delta>.54 else "下潜"
    var word="保持深度" if absf(delta)<=.54 else dir+" %.1f m"%absf(delta)
    ui.pen(ui.w-56.,ui.h-191.,"纸飞机   ·   "+word,19,ui.GOLD,ui.zh,2,-1,true)

func submerge(yes:bool):
    if wet==yes:return
    wet=yes
    display.visible=yes
    sky.materials[0].set_shader_parameter("diving",wet)
    if yes:
        env=sky.env.duplicate(false)
        env.ssr_enabled=false
        env.fog_density=.069
        env.fog_light_energy=.76
        env.fog_sun_scatter=.34
        env.fog_sky_affect=.97
        env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
        env.ambient_light_color=Color("7caca9")
        env.ambient_light_energy=.84
        env.ambient_light_sky_contribution=.2
        env.adjustment_contrast=1.046
        env.adjustment_saturation=1.08
        world.camera.environment=env
    else:
        world.camera.environment=null
        env=null

func _process(dt:float):
    var cam=world.camera
    var pos:Vector3=cam.global_position
    hero=world.player
    var swimming=hero!=null and hero.water.active
    var beneath=pos.y<.096 and world.interiors.in_stacks(pos)
    var under=pos.y<(.066 if pos.z>72. else .085) and not beneath
    submerge(under)
    sky.materials[0].set_shader_parameter("diving",wet or beneath)
    if not world.frozen:
        time+=dt
        hit_age+=dt
    var dark=sky.darkness
    if wet:
        var pool=pos.x>250. && pos.z>350.
        var lake=pos.z>72. and not pool
        filter_mat.set_shader_parameter("tick",time)
        filter_mat.set_shader_parameter("depth",-pos.y)
        filter_mat.set_shader_parameter("lake",1. if lake else 0.)
        filter_mat.set_shader_parameter("night",dark)
        filter_mat.set_shader_parameter("motion",1. if world.preview or world.archive.preference.motion else .0)
        env.fog_density=.029 if pool else (.076 if lake else .044)
        env.fog_light_color=Color("33666a" if lake else "376179").lerp(Color("122b4c"),dark)
        env.fog_light_energy=lerpf(.74,.56,dark)
        env.tonemap_exposure=lerpf(.96,1.19,dark)
        env.ambient_light_energy=lerpf(.79,.29,dark)
    burst.visible=hit_age<1.18
    if burst.visible:burst.material_override.set_shader_parameter("t",hit_age)
    if hit_age<4.:
        water.set_shader_parameter("splash",Vector4(point.x,point.z,hit_age,intensity))
    grit.visible=wet
    breath.visible=swimming and wet
    if swimming:
        var p=hero.global_position
        var f=hero.forward(hero.heading)
        var v=hero.velocity
        var surface=hero.water.depth
        var t=hero.figure.movement.stroke
        var surge=hero.ground_speed
        ripple=Vector4(p.x+.28*f.x,p.z+.28*f.z,v.x,v.z)
        water.set_shader_parameter("swimmer",ripple)
        activity=1.-smoothstep(.11,.97,surface)
        breath.material_override.set_shader_parameter("anchor",p+Vector3.UP*1.424+f*.65)
        water.set_shader_parameter("starlight",world.journey.state.badges.has("stars"))
        for i in 2:
            var a=foam[i]
            a.visible=surface<.21 and surge>.52 and hero.water.exit_time<.03
            if a.visible:
                var offset=hero.right(hero.heading)*(.24+.38*sin(t*PI))*(1. if i==0 else -1.)
                var origin=p+f*(.44+.32*sin(t*TAU-.65))+offset
                origin.y=.079
                a.material_override.set_shader_parameter("anchor",origin)
                a.material_override.set_shader_parameter("power",(.25+.58*sin(t*PI))*minf(1.,surge*.51))
    else:
        activity=move_toward(activity,.0,dt)
        for a in foam:a.hide()
    water.set_shader_parameter("agitation",activity)
    for i in markers.size():
        var visible_now=wet and STARS[i].distance_squared_to(pos)<838.
        if visible_now and not world.preview:visible_now=not world.journey.state.stars.has(str(i))
        markers[i].visible=visible_now
        star_gleams[i].visible=visible_now
        if visible_now:
            markers[i].rotation=Vector3(.16*sin(time+i),time*.71+i*.8,.3*sin(time*1.45+i))
            markers[i].position.y=STARS[i].y+.196*sin(time*2.06+i)
    for set_ in layers:
        if set_.visible:
            if set_!=burst:set_.material_override.set_shader_parameter("t",time)
            set_.material_override.set_shader_parameter("dark",dark)

