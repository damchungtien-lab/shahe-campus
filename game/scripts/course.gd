extends Node3D
## Three open time trials. Gates are sampled from the same surveyed curves as
## the stadium and the roads. A second lap has the best run's moving pacer.
const EVENTS=[
    ["run","追上昨天","在红跑道上跑完一圈。按住 Shift 冲刺，沿着弯道切入直道。",0,68.,83.],
    ["bike","沙河环游","从体育馆边出发，经过实验区和镜池，沿沙航中路骑回起点。",1,139.,178.],
    ["flight","从鸟的眼睛看","操纵遥控滑翔机穿过空中圆环。A / D 转向，E 拉升，Q 下降。",3,90.,132.]]
const AIR=[
    Vector3(328,78,95),Vector3(236,81,91),Vector3(110,86,82),
    Vector3(-8,94,40),Vector3(-79,99,-47),Vector3(-133,91,-169),
    Vector3(-260,82,-232),Vector3(-344,77,-147),Vector3(-371,69,-3),
    Vector3(-310,65,173),Vector3(-191,78,268),Vector3(-14,91,291),
    Vector3(153,82,271),Vector3(286,70,212),Vector3(351,75,94)]
var world
var hero
var running:=false
var event:=-1
var remaining:=0.
var elapsed:=0.
var length:=0.
var pads:=[]
var segment:=1
var wait:=0.
var ring_set=[]
var echo
var previous:=Vector3.ZERO
var line:=PackedVector3Array()
var clock_time:=0.
var record=[]
var ghost=[]
var pacing:=false
var ghost_delta:=0.
var race_status:=""
var banner_time:=0.
var ranking:=""
var old_record:=0.
var finish_text:=""
var goal:=Vector3.ZERO
var progress:=0.
var gates=[]
var gate_size:=0.
var led:=false
var warm:=false

func initialize(root):
    world=root
    hero=world.player
    for i in 3:
        var gate=Node3D.new()
        add_child(gate)
        ring_set.append(gate)
    echo=Node3D.new()
    add_child(echo)
    echo.hide()
    process_physics_priority=70

func ink(col:Color,shine:float):
    var m=StandardMaterial3D.new()
    m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    m.albedo_color=col
    m.emission_enabled=true
    m.emission=col
    m.emission_energy_multiplier=shine
    m.cull_mode=BaseMaterial3D.CULL_DISABLED
    m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    return m
func mesh_for(parent,mesh,mat):
    var s=MeshInstance3D.new()
    s.mesh=mesh
    s.material_override=mat
    s.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    s.layers=4
    parent.add_child(s)
    return s
func clean(parent):
    for node in parent.get_children():
        node.hide()
        node.queue_free()
func bands(container,rad:float,at:int):
    clean(container)
    var material=ink(Color("ffbf61",.86) if at==0 else Color("79f2e4",.41 if at==1 else .22),1.35 if at==0 else .68)
    var white=ink(Color(.97,.94,.83,.85 if at==0 else .34),1.)
    var a= -PI if event==2 else 0.
    var n=86 if event==2 else 42
    var edge=rad*.037
    var strip=ImmediateMesh.new()
    strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
    for j in range(n+1):
        var f=lerpf(a,PI,float(j)/n)
        var q=Vector3(cos(f),sin(f),.0)
        strip.surface_add_vertex(q*(rad-edge))
        strip.surface_add_vertex(q*(rad+edge))
    strip.surface_end()
    mesh_for(container,strip,material)
    var bars=ImmediateMesh.new()
    bars.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
    for j in (16 if event==2 else 8):
        var f=a+(j+.5)*TAU/16.
        var axis=Vector3(cos(f),sin(f),0.)
        var across=Vector3(-axis.y,axis.x,0.)
        var s=axis*rad*1.12
        var points=[s+across*edge*1.6,axis*rad*.96,s-across*edge*1.6]
        for p in points:bars.surface_add_vertex(p)
    bars.surface_end()
    mesh_for(container,bars,white)
    if event!=2:
        for side in [-1.,1.]:
            var pillar=CylinderMesh.new()
            pillar.top_radius=.031
            pillar.bottom_radius=.125
            pillar.height=1.6
            mesh_for(container,pillar,material).position=Vector3(side*rad,.8,0.)
        var ribbon=BoxMesh.new()
        ribbon.size=Vector3(rad*2.,.022,.27)
        mesh_for(container,ribbon,white).position.y=.07
func prepare(index:int):
    event=index
    if not gates.is_empty() and gates.size()>index:return
    var track=world.nav.track
    var road=world.nav.drives[0]
    for j in 3:
        var points=[]
        if j==2:points.assign(AIR)
        else:
            var route=track if j==0 else road
            var start=.45 if j==0 else route.nearest(Vector3(133,0,318))
            var count=20 if j==0 else 31
            for i in range(count+1):
                points.append(route.at(start+route.total*float(i)/count))
        gates.append(points)
func start(kind:int):
    if running:cancel(false)
    prepare(kind)
    pads=gates[kind]
    segment=1
    elapsed=0.
    remaining=3.29
    clock_time=0.
    banner_time=0.
    finish_text=""
    var mode=EVENTS[kind][3]
    var start_point=pads[0]
    var yaw=world.journey.face(start_point,pads[1])
    var loc=Vector3(start_point.x,.19,start_point.z)
    var launch=world.journey.landing(loc)
    world.journey.clear_mark()
    hero.fps_cam=false
    hero.teleport(launch,yaw)
    if mode!=0 and not hero.ride(mode,"",true):
        world.announce("起点暂时被占用，稍后再试")
        return false
    hero.zoom=1.
    hero.view_pitch= -.181 if kind==2 else -.122
    hero.view_yaw=yaw
    hero.update_camera(.02,true)
    previous=hero.global_position
    running=true
    hero.active=false
    gate_size=[3.,5.6,21.][kind]
    for i in 3:bands(ring_set[i],gate_size,i)
    var best=world.journey.state.best.get(EVENTS[event][0],{})
    old_record=best.get("time",0.)
    record=[]
    ghost=best.get("echo",[])
    pacing=ghost.size()>1
    clean(echo)
    if pacing:
        var crystal=PrismMesh.new()
        crystal.size=Vector3(.5,.51,.5)*(3.4 if event==2 else 1.)
        mesh_for(echo,crystal,ink(Color("85e5ed",.66),.76)).rotation.z=PI
    echo.visible=pacing
    arrange()
    world.sound.emit("start",.27)
    return true
func arrange():
    goal=pads[segment]
    for i in 3:
        var gate=ring_set[i]
        var k=segment+i
        gate.visible=k<pads.size()
        if not gate.visible:continue
        gate.position=pads[k]
        if event==2:gate.look_at(pads[k]+(pads[k]-pads[k-1]).normalized())
        else:gate.rotation.y=world.journey.face(pads[k-1],pads[k])
        gate.reset_physics_interpolation()
func cancel(announce:=true):
    running=false
    remaining=0.
    echo.hide()
    for ring in ring_set:ring.hide()
    if world.screen=="play":hero.active=true
    if announce:world.announce("计时已结束   ·   G 可再次挑战")
func fmt(seconds:float)->String:
    var value=roundi(seconds*100.)
    return "%02d:%02d.%02d"%[value/6000,(value/100)%60,value%100]
func complete():
    var spec=EVENTS[event]
    var records=world.journey.state.best
    var id=spec[0]
    var pb=not records.has(id) or records[id].time>elapsed
    if pb:records[id]={"time":elapsed,"echo":record}
    ranking="金翼" if elapsed<=spec[4] else ("银翼" if elapsed<=spec[5] else "铜翼")
    finish_text=spec[1]+"   "+fmt(elapsed)+"    ·    "+ranking+("    个人最佳" if pb else "")
    banner_time=6.
    world.journey.badge(id)
    world.journey.pending_save=.4
    world.sound.emit("photo_success",.19,.81)
    cancel(false)
func _process(dt):
    if not world or world.frozen:return
    banner_time=maxf(.0,banner_time-dt)
    if not running:return
    ring_set[0].scale=Vector3.ONE*(1.+.027*sin(elapsed*5.6))
    if pacing and echo.visible:
        var s=minf(maxf(0.,elapsed*5.),ghost.size()-1.001)
        var row=ghost_position(ghost[int(s)]).lerp(ghost_position(ghost[int(s)+1]),s-int(s))
        echo.position=row+Vector3.UP*(4.8 if event==2 else 1.97)
        echo.rotation.y=elapsed*3.12
        echo.visible=elapsed<old_record
func ghost_position(v)->Vector3:return Vector3(v[0],v[1],v[2])
func _physics_process(dt):
    if not running or world.frozen:return
    if hero.mode!=EVENTS[event][3]:
        cancel()
        return
    if remaining>.0:
        var last=remaining
        remaining-=dt
        if int(last)!=int(maxf(0.,remaining)):world.sound.emit("click",.22,1.02)
        if remaining<=0.:
            world.sound.emit("ding",.22,1.19)
            hero.active=true
        return
    elapsed+=dt
    var here=hero.global_position
    if elapsed>=clock_time and record.size()<2400:
        record.append([snappedf(here.x,.01),snappedf(here.y,.01),snappedf(here.z,.01)])
        clock_time+=.2
    var way=(goal-pads[segment-1]).normalized()
    var gap=goal-here
    var offset=gap.dot(way)
    var crossed=(goal-previous).dot(way)*offset<=0. or absf(offset)<.81
    if crossed and (gap-way*offset).length()<gate_size*1.065:
        segment+=1
        if segment>=pads.size():
            complete()
            return
        world.sound.emit("ring",.161,.88+segment*.023)
        arrange()
    previous=here

