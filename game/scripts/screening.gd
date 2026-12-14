extends Node3D
## An outdoor screening. Only read the current local slot's postcard thumbnails.
const WEN = preload("res://art/fonts/LXGWWenKai-Medium.ttf")
var world
var panel := MeshInstance3D.new()
var projector := ShaderMaterial.new()
var caption := Label3D.new()
var sparks := MultiMeshInstance3D.new()
var elapsed := 0.
var slide := -1
var previous_fps := false

func _ready():
    world=get_parent()
    hide()
    position=Vector3(0,12.4,5.)
    var quad=QuadMesh.new()
    quad.size=Vector2(24.,13.5)
    panel.mesh=quad
    projector.shader=preload("res://shaders/screening.gdshader")
    panel.material_override=projector
    panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(panel)
    caption.position=Vector3(0.,-5.58,.08)
    caption.font=WEN
    caption.font_size=72
    caption.pixel_size=.0124
    caption.modulate=Color("ffe3b1")
    caption.outline_size=10
    add_child(caption)
    var mote=SphereMesh.new()
    mote.radius=.035
    mote.height=.07
    mote.radial_segments=6
    mote.rings=3
    var mat=StandardMaterial3D.new()
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.emission_enabled=true
    mat.emission=Color("ffb75e")
    mat.emission_energy_multiplier=4.
    sparks.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
    sparks.multimesh=MultiMesh.new()
    sparks.multimesh.transform_format=MultiMesh.TRANSFORM_3D
    sparks.multimesh.mesh=mote
    sparks.multimesh.instance_count=156
    sparks.material_override=mat
    sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(sparks)
    stop()

func begin():
    if not visible:previous_fps=world.player.fps_cam
    world.player.fps_cam=true
    world.player.update_camera(.01,true)
    elapsed=0.
    slide=-1
    show()
    set_process(true)
    _process(0.)

func stop():
    if visible and world.player.fps_cam:world.player.fps_cam=previous_fps
    hide()
    set_process(false)
    projector.set_shader_parameter("postcard",null)
    caption.text=""

func display(index:int):
    var diary=world.journey
    var info=diary.state.letters.get(str(index),{})
    var texture=diary.contact_sheet(info.file) if info.has("file") else null
    var letter=diary.LETTERS[index]
    var stamp=info.get("beijing","第 %d 天"%int(info.get("day",1)))
    caption.text="%02d   /   %s      ·      %s    %s" % [index+1,letter.place,stamp,info.get("time","")]
    if not texture:caption.text=letter.title+"     ·     "+letter.place
    projector.set_shader_parameter("postcard",texture)
    projector.set_shader_parameter("available",texture!=null)
    projector.set_shader_parameter("aspect",texture.get_size().aspect() if texture else 1.78)

func _process(dt):
    if world.frozen:return
    elapsed+=dt
    if elapsed>=85. or not world.journey.active:
        stop()
        return
    var next=mini(7,int(elapsed/10.))
    if next!=slide:
        slide=next
        display(slide)
    var phase=elapsed-slide*10.
    var opacity=smoothstep(0.,1.1,phase)*(1.-smoothstep(8.8,10.,phase))
    if elapsed>=80.:
        caption.text="风  的  来  信     /     写给在沙河相遇的我们"
        opacity=smoothstep(80.,81.,elapsed)*(1.-smoothstep(83.5,85.,elapsed))
    caption.modulate.a=opacity
    projector.set_shader_parameter("fade",opacity if elapsed<80. else 0.)
    projector.set_shader_parameter("phase",phase)
    var envelope=smoothstep(0.,1.4,elapsed)*(1.-smoothstep(83.,85.,elapsed))
    for i in sparks.multimesh.instance_count:
        var u=fposmod(i*.618034+elapsed*(.031+.014*sin(i*6.14)),1.)
        var a=i*2.39996+elapsed*.15
        var p=Vector3((13.1+2.5*sin(i))*cos(a),-9.+22.*u,6.*sin(a)+1.)
        var radius=envelope*sqrt(sin(PI*u))*(1.+.53*sin(3.*elapsed+i))
        sparks.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*maxf(.001,radius)),p))
