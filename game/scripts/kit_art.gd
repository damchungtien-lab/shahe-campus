extends RefCounted
## Independent accessory meshes in the common local +Z forward convention.
const TINT=[Color("eebc79"),Color("a3ddff"),Color("ffa27c"),Color("f4d693"),Color("72debb"),Color("c7c2ff"),Color("78f7ff")]
static var meshes={}
static var uniforms={}

# Keep the officer's jacket on the original skinned mesh. Store coordinates
# in the rest pose so the sewn pattern deforms with the chest, never sliding
# over it as the officer leans or reaches. Do not tint civilian mesh assets.
static func uniform(person):
    var model=person.model_name
    if not uniforms.has(model):
        var original=person.geometry[0]
        var arrays=original.surface_get_arrays(0)
        var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
        var bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
        var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
        var coords=PackedColorArray()
        coords.resize(points.size())
        var width={"cheng":.352,"you":.339,"lu":.281,"lin":.407}[model]
        var height=person.joints[5].y-person.joints[2].y
        for i in points.size():
            var pos=points[i]-person.joints[2]
            var torso=.0
            for j in 4:
                if bones[i*4+j] in [0,1,2,3]:torso+=weights[i*4+j]
            coords[i]=Color(clampf(.5+pos.x/width,.0,1.),clampf(.4+pos.y/(height*2.3),.0,1.),clampf(.5+pos.z*2.,.0,1.),torso)
        arrays[Mesh.ARRAY_COLOR]=coords
        var jacket=ArrayMesh.new()
        jacket.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
        jacket.surface_set_material(0,person.clothing)
        jacket.custom_aabb=original.custom_aabb
        uniforms[model]=jacket
    person.figure.mesh=uniforms[model]
    person.figure.set_instance_shader_parameter("duty",1.)
static func load_library():
    if not meshes.is_empty():return
    var file=FileAccess.open("res://art/kit.dat",FileAccess.READ)
    if not file or file.get_buffer(4).get_string_from_ascii()!="KIT1":
        push_error("Invalid kit artwork")
        return
    var mat=ShaderMaterial.new()
    mat.shader=preload("res://shaders/kit.gdshader")
    for i in file.get_32():
        var id=file.get_buffer(16).get_string_from_ascii()
        var count=file.get_32()
        var a=[]
        a.resize(Mesh.ARRAY_MAX)
        a[Mesh.ARRAY_VERTEX]=file.get_buffer(12*count).to_vector3_array()
        a[Mesh.ARRAY_NORMAL]=file.get_buffer(12*count).to_vector3_array()
        a[Mesh.ARRAY_COLOR]=file.get_buffer(16*count).to_color_array()
        a[Mesh.ARRAY_TEX_UV]=file.get_buffer(8*count).to_vector2_array()
        var mesh=ArrayMesh.new()
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
        mesh.surface_set_material(0,mat)
        meshes[id]=mesh

static func attach(where:Node3D,id:String,offset:=Vector3.ZERO)->MeshInstance3D:
    load_library()
    var item=MeshInstance3D.new()
    item.name=id
    item.mesh=meshes[id]
    item.position=offset
    where.add_child(item)
    return item

static func weapon(where:Node3D,id:String)->Node3D:
    var body=attach(where,id)
    if id not in ["ember","mist","lumen"]:
        attach(body,id+"_slide")
        attach(body,id+"_mag")
    if id=="gale":body.get_node("gale_mag").hide()
    if id in ["kite","nova"]:
        var pane=MeshInstance3D.new()
        var glass=QuadMesh.new()
        glass.size=Vector2(.036,.035) if id=="kite" else Vector2(.045,.045)
        glass.material=ShaderMaterial.new()
        glass.material.shader=preload("res://shaders/optic.gdshader")
        pane.mesh=glass
        pane.position=Vector3(0.,.165,.058 if id=="kite" else .05)
        pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        pane.set_instance_shader_parameter("round_lens",1. if id=="nova" else .0)
        body.add_child(pane)
    if id in ["swift","gale","sable","kite","nova"]:
        var mark=Label3D.new()
        var info={"kite":[.0285,.080,.082,"SH  /  K-24"],"swift":[.0245,.056,.048,"SH • 03"],
            "sable":[.019,.050,.066,"SH • 09"],"gale":[.028,.083,.078,"SH  /  06"],
            "nova":[.035,.067,.036,"ORBIT    /    N-12"]}
        var data=info[id]
        mark.text=data[3]
        mark.font_size=64
        mark.pixel_size=.000109 if id=="sable" else .000131
        mark.outline_size=0
        mark.modulate=Color("c4bd9e")
        mark.rotation.y=PI*.5
        mark.position=Vector3(data[0]+.0004,data[1],data[2])
        body.add_child(mark)
    return body

static func locker(where:Node3D,at:Vector3,number:int,slot:int,title:String):
    var box=StaticBody3D.new()
    box.name="Case"+str(number)
    box.position=at
    where.add_child(box)
    var col=CollisionShape3D.new()
    col.shape=BoxShape3D.new()
    col.shape.size=Vector3(.98,.315,.435)
    col.position.y=.159
    box.add_child(col)
    var base=attach(box,"box")
    var lid=attach(box,"lid",Vector3(0,.243,-.195))
    for node in [base,lid]:
        node.set_instance_shader_parameter("accent",TINT[slot].srgb_to_linear())
    var plate=Label3D.new()
    plate.font_size=64
    plate.pixel_size=.00067
    plate.text="SH   /   %02d     %s"%[number+1,title]
    plate.outline_size=0
    plate.modulate=TINT[slot]
    plate.rotation.x=-PI*.5
    box.get_node("lid").add_child(plate)
    plate.position=Vector3(.0,.083,.294)
    return box
