extends RefCounted
## Modelling tools shared by the training strip and the aircraft. Local +Z
## points toward the nose. Dimensions are metres.
var materials={}

func paint(color:String,shine:=.45,light:=.0)->StandardMaterial3D:
    var key=[color,shine,light]
    if materials.has(key):return materials[key]
    var m=StandardMaterial3D.new()
    m.albedo_color=Color(color)
    m.roughness=shine
    m.metallic=.19 if shine<.55 else .025
    if color.length()==8:
        m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
        m.cull_mode=BaseMaterial3D.CULL_DISABLED
    if light>.0:
        m.emission_enabled=true
        m.emission=Color(color)
        m.emission_energy_multiplier=light
    materials[key]=m
    return m

func mesh(parent,geo:Mesh,at:Vector3,mat)->MeshInstance3D:
    var obj=MeshInstance3D.new()
    obj.mesh=geo
    obj.position=at
    if mat:
        obj.material_override=mat
        if mat is StandardMaterial3D and mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:
            obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(obj)
    return obj

func box(parent,at:Vector3,size:Vector3,color:String,shine:=.45,light:=.0):
    var shape=BoxMesh.new()
    shape.size=size
    return mesh(parent,shape,at,paint(color,shine,light))

func oval(parent,at:Vector3,radii:Vector3,color:String,light:=.0):
    var geo=SphereMesh.new()
    geo.height=2.
    geo.radius=1.
    geo.radial_segments=20
    geo.rings=11
    var item=mesh(parent,geo,at,paint(color,.32,light))
    item.scale=radii
    return item

func pipe(parent,a:Vector3,b:Vector3,radius:float,color:String,segments:=12,top:=-1.):
    var geo=CylinderMesh.new()
    geo.bottom_radius=radius
    geo.top_radius=top if top>=.0 else radius
    geo.height=b.distance_to(a)
    geo.radial_segments=segments
    var item=mesh(parent,geo,(a+b)*.5,paint(color,.38))
    item.quaternion=Quaternion(Vector3.UP,a.direction_to(b))
    return item

func letters(parent,text:String,at:Vector3,height:float,color:String,angle:=.0):
    var label=Label3D.new()
    label.text=text
    label.font_size=96
    label.pixel_size=height/96.
    label.shaded=true
    label.double_sided=false
    label.alpha_cut=Label3D.ALPHA_CUT_DISCARD
    label.outline_size=0
    label.modulate=Color(color)
    label.position=at
    label.rotation.y=angle
    label.visibility_range_end=90.
    label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(label)
    return label

# Join successive cross sections with one material per part. Per-face colour
# breaks stay sharp, but the shading follows the longitudinal curvature.
func skin(parent,rings:Array,colors:Array,glass:=false):
    var tool=SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var count=rings[0].size()
    var normals=[]
    for i in rings.size():
        var row=PackedVector3Array()
        var middle=Vector3.ZERO
        for p in rings[i]:middle+=p
        middle/=count
        for j in count:
            var ds=rings[mini(i+1,rings.size()-1)][j]-rings[maxi(0,i-1)][j]
            var dt=rings[i][(j+1)%count]-rings[i][(j+count-1)%count]
            var n=dt.cross(ds).normalized()
            if n.dot(rings[i][j]-middle)<.0:n=-n
            if n.is_zero_approx():n=Vector3.UP
            row.append(n)
        normals.append(row)
    for i in rings.size()-1:
        for j in count:
            var k=(j+1)%count
            var paint_key=colors[i][j] if colors[i] is Array else colors[i]
            var color=Color(paint_key).srgb_to_linear()
            var a=rings[i][j]
            var b=rings[i][k]
            var c=rings[i+1][k]
            var order=[0,3,2,0,2,1] if (b-a).cross(c-a).dot(normals[i][j])>.0 else [0,1,2,0,2,3]
            for index in order:
                var r=i+(1 if index>=2 else 0)
                var col=k if index in [1,2] else j
                tool.set_normal(normals[r][col])
                tool.set_color(color)
                tool.add_vertex(rings[r][col])
    tool.index()
    var mat=paint("ffffff38" if glass else "ffffff",.14 if glass else .36).duplicate()
    mat.vertex_color_use_as_albedo=true
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    return mesh(parent,tool.commit(),Vector3.ZERO,mat)
