extends Node3D
## Place only on the walkable surface immediately under the supporting foot.
const LIMIT=44
var world
var hero
var marks:Array[MeshInstance3D]=[]
var cursor:=0
var count:=0
var wet_steps:=0
var foot:=1.
var last:=Vector3.INF

func setup(root):
    world=root
    hero=root.player
    var plane=PlaneMesh.new()
    plane.size=Vector2(.46,.46)
    var mat=ShaderMaterial.new()
    mat.shader=preload("res://shaders/footmark.gdshader")
    plane.material=mat
    for i in LIMIT:
        var mark=MeshInstance3D.new()
        mark.mesh=plane
        mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        mark.hide()
        add_child(mark)
        marks.append(mark)
    hero.footfall.connect(step)
    hero.landed.connect(land)

func reset():
    for m in marks:m.hide()
    cursor=0
    count=0
    wet_steps=0
    last=Vector3.INF

func _physics_process(dt):
    if not world or world.frozen or count==0:return
    for m in marks:
        if not m.visible:continue
        var t=float(m.get_instance_shader_parameter("age"))+dt
        var snow=m.get_instance_shader_parameter("snow_print")>.5
        if t>=(26. if snow else 4.) or (snow and world.climate.snow<.1):
            m.hide()
            count-=1
        else:m.set_instance_shader_parameter("age",t)

func land(impact:float):
    if impact<3. or hero.mode!=0:return
    stamp(-1.,.03)
    stamp(1.,-.06)

func step(_run:bool):
    if hero.position.distance_squared_to(last)<.053:return
    foot=-foot
    stamp(foot,.135)

func stamp(side:float,lead:float):
    if hero.mode!=0 or hero.water.active or not world.journey.active:return
    var c=world.climate
    if hero.position.distance_squared_to(last)>12.:wet_steps=0
    last=hero.position
    if c.wet<.21 and c.snow<.31 and wet_steps<=0:return
    var exposed=not world.daily.covered
    var snow=exposed and c.snow>=.31
    if exposed:wet_steps=5 if c.wet>=.21 or snow else wet_steps
    if not snow and wet_steps<=0:return
    wet_steps-=1
    var at=hero.position+hero.right(hero.heading)*side*.105+hero.forward(hero.heading)*lead
    var query=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.16,at-Vector3.UP*.19,1,[hero.get_rid()])
    var result=get_world_3d().direct_space_state.intersect_ray(query)
    if result.is_empty() or result.normal.y<.78:return
    var n:Vector3=result.normal
    var f=hero.forward(hero.heading).slide(n).normalized()
    var m=marks[cursor]
    cursor=(cursor+1)%LIMIT
    if not m.visible:count+=1
    m.transform=Transform3D(Basis(n.cross(f),n,f).rotated(n,-side*.096),result.position+n*.019)
    m.set_instance_shader_parameter("snow_print",1. if snow else .0)
    m.set_instance_shader_parameter("age",.0)
    m.show()
