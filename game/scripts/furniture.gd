extends Node3D
## Every recurring object shares a single mesh. Light pools have no per-source
## shadow maps. The nearest visible lamps use a recycled set of omni lights.
const Shapes=preload("res://scripts/objects.gd")
const Blocks=preload("res://scripts/blocks.gd")
var root
var positions=[]
var pool=[]
var remembered:=Vector3.INF
var power:=-1.0
var quality:=2
var last_quality=-1

func populate(world):
    root=world
    var sets={}
    for r in root.metadata.props:
        var id=r[0]
        var key=id+"_"+str(floori(r[1]/135.0))+"_"+str(floori(r[3]/135.0))
        if not sets.has(key):sets[key]=[id,[]]
        var xf=Transform3D(Basis(Vector3.UP,r[4]).scaled(Vector3.ONE*r[5]),Vector3(r[1],r[2],r[3]))
        sets[key][1].append(xf)
    for val in sets.values():
        var n=MultiMeshInstance3D.new()
        var b=MultiMesh.new()
        b.transform_format=MultiMesh.TRANSFORM_3D
        b.mesh=Shapes.get_model(val[0])
        b.instance_count=val[1].size()
        for i in b.instance_count:b.set_instance_transform(i,val[1][i])
        n.multimesh=b
        n.name=val[0]
        n.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
        var dim=val[0] in ["round_cover","grate","tirestop"]
        if dim:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        n.visibility_range_end=141 if dim else (620 if val[0] in ["avenue","bouquet"] else 229)
        n.visibility_range_end_margin=12
        add_child(n)
    for r in root.metadata.road_lamps:
        positions.append([Blocks.position3(r),int(r[3])])
    for i in 112:
        var light=OmniLight3D.new()
        light.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
        light.visible=false
        light.omni_attenuation=1.37
        add_child(light)
        pool.append(light)
    process_priority=52

func _process(_dt):
    var eye=root.camera.global_position
    var d=root.atmosphere.darkness
    if d<=.014:
        if power>.014:
            for lamp in pool:lamp.visible=false
        power=d
        return
    if last_quality!=quality or power<=.014 or eye.distance_squared_to(remembered)>20.:
        remembered=eye
        last_quality=quality
        var r2:float=pow([68.,104.,141.,188.][quality]+maxf(0.,eye.y)*1.2,2.)
        var ranked=[]
        for pair in positions:
            var dist=eye.distance_squared_to(pair[0])
            if dist<r2:ranked.append([dist,pair[0],pair[1]])
        ranked.sort_custom(func(a,b):return a[0]<b[0])
        var max_count=[18,44,78,112][quality]
        for i in pool.size():
            var lamp=pool[i]
            lamp.visible=i<ranked.size() and i<max_count
            if not lamp.visible:continue
            var style=ranked[i][2]
            lamp.position=ranked[i][1]
            lamp.light_color=Color(["ffd797","ffdea8","ffedcb","ffc979"][style])
            lamp.omni_range=[9.5,21.6,20.2,3.45][style]
            lamp.set_meta("level",[1.3,3.6,3.39,.8][style])
        power=-1.
    if absf(power-d)>.005:
        power=d
        for lamp in pool:
            if lamp.visible:lamp.light_energy=d*lamp.get_meta("level",1.)

