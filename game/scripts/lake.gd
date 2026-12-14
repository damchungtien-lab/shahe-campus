extends Node
## Single horizontal mirror for the two almost coplanar pools. Reuse the world
## and cull the water layer. Never sample from the target while drawing it.
var view := SubViewport.new()
var eye := Camera3D.new()
var player:Camera3D
var shader:ShaderMaterial
var active := false
var preset:=2
var stage
var old_size := Vector2i.ZERO

func initialise(camera:Camera3D, sky):
    player=camera
    stage=sky
    shader=sky.materials[2]
    view.size=Vector2i(900,506)
    view.world_3d=camera.get_world_3d()
    view.render_target_update_mode=SubViewport.UPDATE_DISABLED
    view.disable_3d=false
    view.use_taa=false
    view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
    view.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
    add_child(view)
    eye.cull_mask=1
    eye.far=860.
    eye.near=.12
    eye.current=true
    view.add_child(eye)
    shader.set_shader_parameter("reflection_tex",view.get_texture())
    process_priority=80

func _process(_delta):
    var p:=player.global_position
    var near_enough:=maxf(0.,abs(p.x)-26.)+maxf(0.,abs(p.z-18.)-106.) < 155.
    if absf(p.x-280.5)<44. and absf(p.z-375.75)<21. and p.y<7.:near_enough=true
    var diving:=p.y<.088
    var should_draw:=preset>0 and near_enough and p.y<82.
    if should_draw!=active:
        active=should_draw
        view.render_target_update_mode=SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
        shader.set_shader_parameter("use_reflection",active)
    if not active:return
    var size:=Vector2i(get_viewport().get_visible_rect().size)
    var scale:=minf([.35,.40,.59,.80][preset],1536./size.x)
    var desired:=Vector2i(Vector2(size)*scale)
    if diving:
        var edge=mini(1300,roundi(size.x*scale))
        desired=Vector2i(edge,edge)
    if old_size!=desired:
        old_size=desired
        view.size=desired
    var t:=player.global_transform
    if diving:
        # Reuse the mirror for the round refracted sky visible from below.
        eye.global_transform=Transform3D(Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN),Vector3(p.x,.241,p.z))
        eye.fov=151.
        return
    var m:=Basis(Vector3.RIGHT,Vector3.DOWN,Vector3.BACK)
    eye.global_transform=Transform3D(m*t.basis*m,Vector3(p.x,.152-p.y,p.z))
    eye.fov=player.fov

