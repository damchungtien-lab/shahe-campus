extends Node3D
## A temporary 09/27 practice strip on the southern grass apron.
const Art=preload("res://scripts/club_art.gd")
const Motion=preload("res://scripts/trainer_motion.gd")
const PAINT="e8e2cd"
var art=Art.new()
var asphalt=ShaderMaterial.new()
var windsock=Node3D.new()
var lights=Node3D.new()
var solids=StaticBody3D.new()
var beacon=Node3D.new()
var ring:MeshInstance3D
var last_gate=-2
var light_source

func prepare():
    position=Vector3(0,Motion.FLOOR,Motion.CENTER)
    add_child(solids)
    var road=PlaneMesh.new()
    road.size=Vector2(Motion.HALF*2.,Motion.WIDTH*2.)
    asphalt.shader=preload("res://shaders/strip.gdshader")
    art.mesh(self,road,Vector3.ZERO,asphalt)
    collision(Vector3(0,-.06,0),Vector3(382.,.12,22.))
    add_child(lights)
    for s in [-1.,1.]:
        var numbers=art.letters(self,"0 9" if s<0 else "2 7",Vector3(s*166.,.015,.0),6.05,PAINT)
        numbers.rotation=Vector3(-PI*.5,(s*PI*.5),.0)
        numbers.visibility_range_end=570.
        for i in 27:
            var at=Vector3((i-13)*14.38,.088,s*11.22)
            art.oval(lights,at,Vector3(.097,.065,.097),"e5ecff" if i>1 and i<25 else "ffb75e",4.)
        for i in 9:
            if i==4:continue
            var at=Vector3(190.76*s,.052,(i-4)*2.46)
            art.oval(lights,at,Vector3(.114,.058,.114),"39dc92",3.95)
        var post=Vector3(s*142.,.41,13.74)
        art.box(self,post,Vector3(.116,.75,2.26),"292f36")
        collision(post,Vector3(.116,.75,2.26))
        var text=art.letters(self,"09    |    A" if s<.0 else "27    |    B",post+Vector3(.069*s,0.,0.),.354,"ffd371",s*PI*.5)
        text.shaded=false
    var site=Vector3(-97.,0.,16.81)
    art.pipe(self,site,site+Vector3.UP*5.78,.075,"d3dce1")
    collision(site+Vector3.UP*2.92,Vector3(.184,5.84,.184))
    art.oval(self,site+Vector3.UP*5.85,Vector3(.106,.106,.106),"f15534",3.4)
    add_child(windsock)
    windsock.position=site+Vector3.UP*5.44
    for i in 5:
        art.pipe(windsock,Vector3(i*.494,.0,.0),Vector3((i+1)*.494,.0,.0),.348-i*.046,"ef6a33" if i%2==0 else "ecebd7",16,.302-i*.046)
    add_child(beacon)
    var geo=TorusMesh.new()
    geo.rings=96
    geo.ring_segments=8
    geo.inner_radius=.982
    geo.outer_radius=1.
    ring=art.mesh(beacon,geo,Vector3.ZERO,art.paint("f6c680af",.34,1.12))
    beacon.hide()
    # Low intensity landing light reveals surface markings at night.
    light_source=SpotLight3D.new()
    light_source.light_color=Color("fff1d1")
    light_source.spot_angle=27.
    light_source.spot_range=59.
    light_source.light_energy=7.6
    light_source.shadow_enabled=false
    add_child(light_source)

func collision(at:Vector3,size:Vector3):
    var c=CollisionShape3D.new()
    c.shape=BoxShape3D.new()
    c.shape.size=size
    c.position=at
    solids.add_child(c)

func update(lesson,_dt:float):
    var world=lesson.hero.world
    var m=lesson.m
    asphalt.set_shader_parameter("wet",world.climate.wet)
    asphalt.set_shader_parameter("snow",world.climate.snow)
    windsock.rotation.z=-.387+.114*world.climate.wind+.058*sin(4.8*m.seconds)
    windsock.rotation.y=PI+.073*sin(1.83*m.seconds)
    lights.visible=world.atmosphere.darkness>.15 or world.climate.drizzle>.33
    light_source.visible=lights.visible and m.altitude()<24. and m.failed==""
    if light_source.visible:
        var from=m.pos+m.frame()*Vector3(.18,-.15,2.6)
        var to=m.pos+m.frame()*Vector3(.18,-2.7,23.)
        light_source.global_position=from
        light_source.look_at(to,Vector3.UP)
    var gate=lesson.gate
    beacon.visible=lesson.markers and gate<lesson.GATES.size() and m.failed==""
    if not beacon.visible or last_gate==gate:return
    last_gate=gate
    var row=lesson.GATES[gate]
    var center=row[0]
    var prev=Motion.SPAWN if not gate else lesson.GATES[gate-1][0]
    var axis=(center-prev).slide(Vector3.UP).normalized()
    beacon.global_transform=Transform3D(Basis(Quaternion(Vector3.UP,axis)),center)
    ring.scale=Vector3.ONE*row[1]
    beacon.reset_physics_interpolation()
