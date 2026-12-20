extends RefCounted
## Read chunk batches from a little-endian mesh archive prepared by src/mesh.py.
## Keeping the source arrays separate means Godot can read each in one step.
static func read_mesh(file) -> ArrayMesh:
    var vertex_count: int = file.get_32()
    var index_count: int = file.get_32()
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = file.get_buffer(vertex_count * 12).to_vector3_array()
    arrays[Mesh.ARRAY_NORMAL] = file.get_buffer(vertex_count * 12).to_vector3_array()
    arrays[Mesh.ARRAY_TEX_UV] = file.get_buffer(vertex_count * 8).to_vector2_array()
    arrays[Mesh.ARRAY_TEX_UV2] = file.get_buffer(vertex_count * 8).to_vector2_array()
    arrays[Mesh.ARRAY_COLOR] = file.get_buffer(vertex_count * 16).to_color_array()
    arrays[Mesh.ARRAY_INDEX] = file.get_buffer(index_count * 4).to_int32_array()
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    return mesh

static func read_into(root: Node3D, path: String, materials: Array) -> Array:
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null or file.get_buffer(4).get_string_from_ascii() != "SH02":
        push_error("Bad campus archive: "+path)
        return []
    var count := file.get_32()
    var batches = []
    for i in count:
        var surface := file.get_32()
        var distance := file.get_32()
        var cx := file.get_32()
        var cz := file.get_32()
        var chunk := MeshInstance3D.new()
        chunk.mesh = read_mesh(file)
        chunk.material_override = materials[surface]
        chunk.layers = 1 if surface != 2 else 2
        if surface in [2,3,4]:
            chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if distance:
            chunk.visibility_range_end = distance
            chunk.visibility_range_end_margin = 7.0
        root.add_child(chunk)
        batches.append(chunk)
    return batches

static func position3(row: Array) -> Vector3:
    return Vector3(row[0],row[1],row[2])

# The source archive bounds the hoop by a single filled box. Give the
# free-roam rigid ball the same opening as the organised basketball game.
const HOOP_PARTS=16
const HOOP_RADIUS=.239

static func hoop(body:StaticBody3D,at:Vector3,wire:CapsuleShape3D):
    for i in HOOP_PARTS:
        var angle=TAU*(i+.5)/HOOP_PARTS
        var radial=Vector3(sin(angle),0,cos(angle))
        var basis=Basis(Vector3.UP,Vector3.UP.cross(radial),-radial)
        var center=at+radial*HOOP_RADIUS*cos(PI/HOOP_PARTS)
        var k=body.create_shape_owner(body)
        body.shape_owner_set_transform(k,Transform3D(basis,center))
        body.shape_owner_add_shape(k,wire)

static func colliders(root:Node3D, metadata:Dictionary, replaced:Dictionary={}):
    var solid := StaticBody3D.new()
    solid.name = "Solids"
    root.add_child(solid)
    # Water barriers only stop vehicles. Walkers use the basin geometry.
    var water := StaticBody3D.new()
    water.name="Shore"
    water.collision_layer=8
    root.add_child(water)
    var bounds=metadata.get("shore_range",[0,0])
    var skip={}
    for h in metadata.get("houses",[]):skip[int(h.collider)]=true
    var wire=CapsuleShape3D.new()
    wire.radius=.022
    wire.height=2.*HOOP_RADIUS*sin(PI/HOOP_PARTS)+2.*wire.radius
    var columns=metadata.hit+metadata.get("indoor_hits",[])
    for i in columns.size():
        if skip.has(i) or replaced.has(i):continue
        var row=columns[i]
        if row[3]==.48 and row[4]==.068 and row[5]==.477 and absf(row[1]-3.13)<.001:
            hoop(solid,position3(row)+Vector3.UP*.02,wire)
            continue
        var body=water if i>=bounds[0] and i<bounds[1] else solid
        var shape := BoxShape3D.new()
        shape.size = Vector3(row[3],row[4],row[5])
        var key := body.create_shape_owner(body)
        body.shape_owner_set_transform(key,Transform3D(Basis(Vector3.UP,row[6]), position3(row)))
        body.shape_owner_add_shape(key,shape)
    if metadata.has("slabs"):
        var surface=ConcavePolygonShape3D.new()
        var points=PackedVector3Array()
        for tri in metadata.slabs:
            points.append(Vector3(tri[1],tri[0],tri[2]))
            points.append(Vector3(tri[3],tri[0],tri[4]))
            points.append(Vector3(tri[5],tri[0],tri[6]))
        surface.backface_collision=true
        surface.set_faces(points)
        var group=solid.create_shape_owner(solid)
        solid.shape_owner_add_shape(group,surface)
    for ramp in metadata.ramps:
        var shape := BoxShape3D.new()
        var depth:float=ramp[7] if ramp.size()>7 else .24
        shape.size = Vector3(ramp[3],depth,Vector2(ramp[4],ramp[5]).length())
        var key := solid.create_shape_owner(solid)
        var xf := Basis(Vector3.UP,ramp[6]) * Basis(Vector3.RIGHT,atan2(ramp[5],ramp[4]))
        var offset=xf.y*depth*.5 if ramp.size()>7 else Vector3.UP*.12
        solid.shape_owner_set_transform(key,Transform3D(xf,position3(ramp)+Vector3.UP*(ramp[5]*.5)-offset))
        solid.shape_owner_add_shape(key,shape)
    # Preserve the curved top profile and solid sides of the festival decks.
    # The longitudinal knots come from the same measurements as the artwork.
    for ramp in metadata.get("jumps",[]):
        var knots=ramp[10]
        for i in range(1,knots.size()):
            var cloud=PackedVector3Array()
            for s in [-.5,.5]:
                for sample in [knots[i-1],knots[i]]:
                    cloud.append(Vector3(ramp[4]*s,sample[1],sample[0]))
                    cloud.append(Vector3(ramp[4]*s,-.28,sample[0]))
            var shape=ConvexPolygonShape3D.new()
            shape.points=cloud
            var key=solid.create_shape_owner(solid)
            solid.shape_owner_set_transform(key,Transform3D(Basis(Vector3.UP,ramp[3]),position3(ramp)))
            solid.shape_owner_add_shape(key,shape)
    return solid

static func signs(root:Node3D, metadata:Dictionary, font:Font):
    for row in metadata.signs:
        var l := Label3D.new()
        l.font=font
        l.text=row[3]
        l.position=position3(row)
        l.rotation.y=row[5]
        l.font_size=96
        l.pixel_size=row[4]/96.
        l.outline_size=0
        l.modulate=Color(row[6])
        l.shaded=not row[7]
        l.double_sided=false
        l.alpha_cut=Label3D.ALPHA_CUT_DISCARD
        l.alpha_scissor_threshold=.32
        l.visibility_range_end=clampf(190.*row[4],75.,300.)
        l.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
        root.add_child(l)

