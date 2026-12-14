extends Node3D
## A live graduation show. Display only photos from the current journey.
## The show has no rails or private camera. It can be seen from the banks,
## nearby roofs, the photography tool and the reflection camera.
const SKY=Vector3(.0,62.,-52.)
const FRONT=Vector3(.0,12.94,-1.43)
const SECONDS=90.
const FIRST=2.
const INTERVAL=10.
const CUES=[.0,2.48,12.,22.,32.,42.,52.,62.,72.,82.]
const SHAPES=["wave","shahe","rings","year","cloud","wing","buaa","wind","shahe","ending"]
const PALETTE=[
    ["72afff","7ffffa"],["fff3ac","ffa46c"],["81fff1","7894ff"],
    ["fc8e58","fff3c1"],["508eff","f198ff"],["9cffff","fff2ac"],
    ["8fd2ff","b1fff2"],["ffc18b","ebbaff"],["ffd188","fff0d3"],["81fff4","fff5c2"]]
var world
var active:=false
var elapsed:=.0
var sheet:MeshInstance3D
var mist:ShaderMaterial
var points:MultiMeshInstance3D
var leds:ShaderMaterial
var legend:Label3D
var show_audio:AudioStreamPlayer
var frames:Dictionary={}
var current:=-1
var slide:=-1
var seen:=0
var shown:=""
var gain:=0.
var input_locked:=.0

func initialize(root):
    world=root
    hide()
    process_priority=27

func construct():
    var file=FileAccess.get_file_as_string("res://world/skyletters.json")
    var blocks=JSON.parse_string(file)
    if not blocks is Dictionary:return
    for name_ in blocks:
        var data=PackedVector3Array()
        for p in blocks[name_]:data.append(Vector3(p[0],p[1],p[2]))
        frames[name_]=data
    var bank=MultiMesh.new()
    bank.transform_format=MultiMesh.TRANSFORM_3D
    bank.use_custom_data=true
    bank.mesh=QuadMesh.new()
    bank.instance_count=frames.wave.size()
    bank.custom_aabb=AABB(Vector3(-52,36,-79),Vector3(104,49,57))
    points=MultiMeshInstance3D.new()
    points.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
    points.multimesh=bank
    leds=ShaderMaterial.new()
    leds.shader=preload("res://shaders/drone_show.gdshader")
    points.material_override=leds
    points.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(points)
    sheet=MeshInstance3D.new()
    var cloth=QuadMesh.new()
    cloth.size=Vector2(38.4,21.6)
    cloth.subdivide_width=73
    sheet.mesh=cloth
    sheet.position=FRONT
    sheet.extra_cull_margin=2.
    mist=ShaderMaterial.new()
    mist.shader=preload("res://shaders/mist_screen.gdshader")
    sheet.material_override=mist
    sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(sheet)
    legend=Label3D.new()
    legend.pixel_size=.019
    legend.font_size=81
    legend.font=preload("res://art/fonts/LXGWWenKai-Medium.ttf")
    legend.outline_size=17
    legend.outline_modulate=Color("091a2fdf")
    legend.modulate=Color("fff1cb")
    legend.position=Vector3(0.,6.62,.31)
    legend.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    legend.render_priority=7
    legend.outline_render_priority=6
    add_child(legend)
    show_audio=AudioStreamPlayer.new()
    show_audio.stream=world.sound.clip("lakeside")
    show_audio.volume_db=-80.
    add_child(show_audio)

func begin():
    if not points:construct()
    if not points:return
    seen=0
    elapsed=.0
    current=-1
    slide=-1
    shown=""
    active=true
    input_locked=.45
    gain=.0
    sheet.hide()
    legend.hide()
    show_audio.volume_db=-80.
    show_audio.stream_paused=false
    show_audio.play()
    show()
    perform()

func formation(i:int):
    current=i
    var last=frames[SHAPES[maxi(0,i-1)]]
    var next=frames[SHAPES[i]]
    var mesh=points.multimesh
    for j in mesh.instance_count:
        mesh.set_instance_transform(j,Transform3D(Basis.IDENTITY,SKY+last[j]))
        var end=next[j]
        mesh.set_instance_custom_data(j,Color(end.x,end.y,end.z,1.))

func display(i:int):
    slide=i
    var journal=world.journey
    var data=journal.state.letters.get(str(i),{})
    var story=journal.LETTERS[i]
    var paper=null
    var moment=""
    if data is Dictionary and data.has("file"):
        paper=journal.contact_sheet(data.file,true)
        moment=data.get("time","")
    shown=story.place
    if paper:
        seen+=1
        mist.set_shader_parameter("memories",paper)
        mist.set_shader_parameter("ratio",paper.get_width()/float(paper.get_height()))
        legend.text="%02d    /    %s    ·    %s"%[i+1,story.place,moment]
        legend.position.y=5.82
    else:
        # The photo may have been moved out of the profile between sessions.
        mist.set_shader_parameter("memories",null)
        legend.text=story.title+"    ·    "+story.from
        legend.position.y=13.
    sheet.visible=paper!=null
    legend.show()

func perform():
    var index=CUES.size()-1
    while index>0 and elapsed<CUES[index]:index-=1
    if current!=index:formation(index)
    var tick=elapsed-CUES[index]
    var a=clampf(tick/3.79,.0,1.)
    var t=smoothstep(.0,1.,a)
    var prev=PALETTE[maxi(index-1,0)]
    var colors=PALETTE[index]
    leds.set_shader_parameter("primary",Color(prev[0]).lerp(Color(colors[0]),t))
    leds.set_shader_parameter("secondary",Color(prev[1]).lerp(Color(colors[1]),t))
    leds.set_shader_parameter("intensity",smoothstep(.0,1.93,elapsed)*(1.-smoothstep(87.1,90.,elapsed)))
    leds.set_shader_parameter("tick",elapsed)
    leds.set_shader_parameter("glide",a)
    if elapsed>=FIRST and elapsed<FIRST+8.*INTERVAL:
        var age=elapsed-FIRST
        var i=clampi(floori(age/INTERVAL),0,7)
        if i!=slide:display(i)
        var u=fposmod(age,INTERVAL)
        var alpha=smoothstep(.0,1.08,u)*(1.-smoothstep(8.81,10.,u))
        mist.set_shader_parameter("tick",elapsed)
        mist.set_shader_parameter("opacity",alpha)
        mist.set_shader_parameter("slide",u/INTERVAL)
        legend.modulate=Color(Color("fff1cb"),alpha)
        legend.outline_modulate=Color(Color("071227"),.83*alpha)
    elif elapsed>=82.:
        if slide!=8:
            slide=8
            sheet.hide()
            mist.set_shader_parameter("memories",null)
            legend.position.y=12.
            legend.text="下次见，沙河。"
            legend.show()
            shown="尾声"
        var alpha=smoothstep(82.,83.52,elapsed)*(1.-smoothstep(87.6,89.48,elapsed))
        legend.modulate=Color(Color("fff1cb"),alpha)
        legend.outline_modulate=Color(Color("071227"),.79*alpha)

func stop():
    if not active:return
    active=false
    hide()
    show_audio.stream_paused=false
    show_audio.stop()
    show_audio.volume_db=-80.
    gain=.0
    world.moments.finale=.0
    world.climate.extra_show=.0
    mist.set_shader_parameter("memories",null)
    shown=""
    slide=-1
    current=-1

func _process(dt):
    if not active or world.quit_pending:return
    if not world.journey.active:
        stop()
        return
    show_audio.stream_paused=world.frozen
    if world.frozen:return
    elapsed+=dt
    input_locked=maxf(.0,input_locked-dt)
    var spot=world.player.global_position
    var away=spot.distance_to(Vector3(0.,.0,11.))
    if elapsed>=SECONDS or away>279. or world.course.running or world.life.timer>.0:
        stop()
        return
    var audio=world.sound
    gain=1.-smoothstep(61.,171.,away)
    show_audio.volume_db=linear_to_db(maxf(.00001,audio.score*gain*.52*(.17 if world.tide.wet else 1.) if audio.music_on else .0))
    perform()

