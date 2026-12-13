extends Node3D
## Distance-bucketed trees and ground cover. Small spatial bins keep grass out of
## the update loop until the camera is close. GPU instancing shares each mesh.
const Blocks=preload("res://scripts/blocks.gd")
var leaves=ShaderMaterial.new()
var camera:Camera3D
var wood:Material
var models=[]
var bins:Dictionary={}
var last=Vector3.INF
var radius=490.
var density:=2

func initialise(c:Camera3D, stage, metadata):
    camera=c
    leaves.shader=load("res://shaders/leaves.gdshader")
    leaves.set_shader_parameter("leaves",load("res://art/botany.png"))
    wood=stage.materials[0]
    for key in 12:
        for level in 3:
            add_model("t%d_%d_%d"%[key/2,key%2,level],level<2)
    for k in 3:
        add_model("p%d"%k,k==0)
    for row in metadata.trees:
        add_item(row,int(row[2])*3,row[5])
    for row in metadata.undergrowth:
        add_item(row,int(row[2])+36,.11)
    process_priority=60

func add_model(id:String,shadows:bool):
    var file=FileAccess.open("res://world/flora/"+id+".bin",FileAccess.READ)
    file.seek(4)
    var mesh=ArrayMesh.new()
    for i in file.get_32():
        var kind=file.get_32()
        file.seek(file.get_position()+12)
        var piece=Blocks.read_mesh(file)
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,piece.surface_get_arrays(0))
        mesh.surface_set_material(i,leaves if kind==4 else wood)
    var inst:=MultiMeshInstance3D.new()
    inst.multimesh=MultiMesh.new()
    inst.multimesh.transform_format=MultiMesh.TRANSFORM_3D
    inst.multimesh.use_custom_data=true
    inst.multimesh.mesh=mesh
    inst.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
    if not shadows:inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    inst.layers=1 if not id.begins_with("p") else 4
    inst.name=id
    add_child(inst)
    models.append(inst.multimesh)

func add_item(row,key,pigment):
    var pos:=Vector3(row[0],0,row[1])
    var t:=Transform3D(Basis(Vector3.UP,row[4]).scaled(Vector3.ONE*row[3]),pos)
    var bin:=Vector3i(floori(pos.x/25.),1 if key>=36 else 0,floori(pos.z/25.))
    if not bins.has(bin):bins[bin]=[]
    bins[bin].append([key,t,Color(pigment,0,0,1)])

func _process(_dt):
    if last.distance_squared_to(camera.global_position)<42.:return
    refresh()

func refresh():
    last=camera.global_position
    var lists=[]
    for i in models.size():lists.append([])
    var close:float=[24.,44.,59.,79.][density]
    var medium:float=[62.,100.,139.,183.][density]
    radius=[250.,369.,505.,663.][density]+minf(385.,maxf(last.y-18.,0.)*2.2)
    var anchor=Vector3(last.x,minf(last.y,18.),last.z)
    for k in bins:
        var dist:=anchor.distance_to(Vector3(k.x*25.+12.5,4.,k.z*25.+12.5))
        if dist>radius+22. or (k.y==1 and dist>medium+24.):continue
        for item in bins[k]:
            var transform:Transform3D=item[1]
            var d:=last.distance_to(transform.origin)
            var key:int=item[0]
            if key<36:
                if anchor.distance_to(transform.origin)>radius:continue
                key+=(0 if d<close else (1 if d<medium else 2))
            else:
                if d>(medium*.74 if key==36 else close*.64):continue
            lists[key].append(item)
    for i in lists.size():
        var b:MultiMesh=models[i]
        var row=lists[i]
        if row.size()>b.instance_count:
            b.instance_count=ceili(row.size()*1.5)+8
        b.visible_instance_count=row.size()
        for j in row.size():
            b.set_instance_transform(j,row[j][1])
            b.set_instance_custom_data(j,row[j][2])

