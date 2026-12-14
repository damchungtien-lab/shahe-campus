extends Node3D

var sky_material: ShaderMaterial
var sun: DirectionalLight3D
var env := Environment.new()
var scene := WorldEnvironment.new()
var clock := 15.1
var wet := 0.0
var cloud := 0.0
var snowfall := 0.0
var rain := 0.0
var mist := 0.0
var darkness := 0.0
var winter := 0.
var live_sun := Vector3.ZERO
var sun_dir := Vector3.UP
var materials := []
var lamps := []
var quality := 2

func setup(metadata: Dictionary):
    for path in ["stone","glass","water","context","pane"]:
        var mat := ShaderMaterial.new()
        mat.shader=load("res://shaders/"+path+".gdshader")
        materials.append(mat)
    materials[0].set_shader_parameter("albedo_maps",load("res://art/albedo.res"))
    materials[0].set_shader_parameter("surface_maps",load("res://art/surface.res"))
    materials[0].set_shader_parameter("library_ao",load("res://art/library_ao.png"))
    materials[0].set_shader_parameter("ground_ao",load("res://art/occlusion.png"))
    scene.environment=env
    add_child(scene)
    sky_material=ShaderMaterial.new()
    sky_material.shader=load("res://shaders/sky.gdshader")
    var skies={"daylight":"day","evening":"evening","bluehour":"blue","overcast":"cloud","night":"night"}
    for key in skies:
        sky_material.set_shader_parameter(key,load("res://art/"+skies[key]+".hdr"))
    env.background_mode=Environment.BG_SKY
    env.sky=Sky.new()
    env.sky.radiance_size=Sky.RADIANCE_SIZE_256
    env.sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
    env.sky.sky_material=sky_material
    env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
    env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
    env.ambient_light_sky_contribution=.79
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure=1.
    env.tonemap_white=5.5
    env.ssao_enabled=true
    env.ssao_radius=1.9
    env.ssao_intensity=2.
    env.ssao_power=1.65
    env.ssao_detail=.9
    env.ssil_enabled=false
    env.ssr_enabled=true
    env.ssr_max_steps=96
    env.ssr_fade_in=.08
    env.ssr_fade_out=1.5
    env.glow_enabled=true
    env.glow_normalized=true
    env.glow_intensity=.34
    env.glow_strength=.83
    env.glow_bloom=.025
    env.glow_hdr_threshold=1.24
    env.fog_enabled=true
    env.fog_sky_affect=.045
    env.fog_sun_scatter=.15
    env.adjustment_enabled=true
    env.adjustment_contrast=1.079
    env.adjustment_saturation=1.095
    sun=DirectionalLight3D.new()
    add_child(sun)
    sun.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
    sun.shadow_enabled=true
    sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
    sun.directional_shadow_max_distance=210
    sun.directional_shadow_split_1=.085
    sun.directional_shadow_split_2=.22
    sun.directional_shadow_split_3=.51
    sun.directional_shadow_blend_splits=true
    sun.shadow_bias=.042
    sun.shadow_normal_bias=1.05
    sun.light_angular_distance=.52
    for row in metadata.lights:
        var light:=OmniLight3D.new()
        light.position=Vector3(row[0],row[1],row[2])
        light.omni_range=row[3]
        light.omni_attenuation=1.12
        light.light_color=Color(row[5])
        light.distance_fade_enabled=true
        light.distance_fade_begin=93
        light.distance_fade_length=30
        add_child(light)
        lamps.append([light,row[4],row[6]])
    update_lighting()

func update_lighting():
    var a := sin((clock-6.)/12.*PI)
    var az:=deg_to_rad((12.-clock)*14.55-16.)
    var alt:=deg_to_rad(a*52.)
    sun_dir=Vector3(sin(az)*cos(alt),sin(alt),cos(az)*cos(alt)).normalized()
    var sky_hour := clock
    if live_sun != Vector3.ZERO:
        sun_dir = live_sun
        a = clampf(asin(sun_dir.y)/deg_to_rad(52.),-1.,1.)
        sky_hour = 6.+asin(a)*12./PI
    var day:=smoothstep(.03,.48,a)
    var dusk:=smoothstep(-.24,.16,a)
    darkness=1.-smoothstep(-.23,.18,a)
    sky_material.set_shader_parameter("sun_dir",sun_dir)
    sky_material.set_shader_parameter("hour",sky_hour)
    sky_material.set_shader_parameter("cloud",cloud)
    var direct:Vector3 = sun_dir if a>0. else -sun_dir
    direct.y=maxf(.04,direct.y)
    sun.look_at(-direct.normalized(),Vector3.UP)
    var sun_color:=Color("ffae6e").lerp(Color("fff4df"),day)
    sun.light_color=Color("86a6ee").lerp(sun_color,dusk)
    sun.light_energy=lerpf(.16,lerpf(1.4,2.65,day),smoothstep(-.028,.12,a))*(1.-.94*cloud)
    env.ambient_light_color=Color("b5c6de").lerp(Color("b0bad9"),1.-day)
    env.ambient_light_energy=lerpf(.14,.64,dusk)*lerpf(1.0,1.25,cloud)
    env.tonemap_exposure=lerpf(1.15,.87,day)
    env.fog_light_color=Color("182945").lerp(Color("e1b49c").lerp(Color("bdcde2"),day),dusk).lerp(Color("99acb9"),cloud*dusk)
    env.fog_light_energy=lerpf(.24,.82,dusk)
    env.fog_density=.00054+.00163*cloud+.0015*rain+.0098*mist
    for mat in materials:
        mat.set_shader_parameter("wetness",wet)
        mat.set_shader_parameter("darkness",darkness)
    materials[0].set_shader_parameter("snowfall",snowfall)
    materials[0].set_shader_parameter("winter",winter)
    for pair in lamps:
        var f=darkness if pair[2]!="inside" else .83+.17*darkness
        pair[0].visible=f>.01
        pair[0].light_energy=pair[1]*f
