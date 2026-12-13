extends RefCounted
## Immutable shared assets. Static parked and moving examples all use the same geometry.
const Blocks=preload("res://scripts/blocks.gd")
static var models:Dictionary={}
static var finishes:Array=[]

static func get_model(id:String)->ArrayMesh:
    if not models.has(id):
        var path="res://world/models/"+id+".bin"
        var file=FileAccess.open(path,FileAccess.READ)
        if not file:
            push_error("Missing asset "+id)
            return null
        file.seek(4)
        var combined:=ArrayMesh.new()
        for i in file.get_32():
            var surface=file.get_32()
            file.seek(file.get_position()+12)
            var src=Blocks.read_mesh(file)
            combined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,src.surface_get_arrays(0))
            combined.surface_set_material(i,finishes[surface])
        models[id]=combined
    return models[id]

static func add(parent:Node3D,id:String,p:=Vector3.ZERO) -> MeshInstance3D:
    var object:=MeshInstance3D.new()
    object.mesh=get_model(id)
    object.position=p
    object.name=id
    parent.add_child(object)
    return object

static func drop_shadow(parent:Node3D,width:float,depth:float,alpha:=.5):
    var plane:=PlaneMesh.new()
    plane.size=Vector2(width,depth)
    var shadow:=MeshInstance3D.new()
    shadow.mesh=plane
    var mat=ShaderMaterial.new()
    mat.shader=load("res://shaders/contact.gdshader")
    mat.set_shader_parameter("density",alpha)
    shadow.material_override=mat
    shadow.position.y=.021
    shadow.layers=4
    shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(shadow)
    return shadow

