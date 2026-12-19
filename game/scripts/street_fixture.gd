extends RigidBody3D
## Origin on the mounting plate. Geometry, collider and power state move together.
const Shapes=preload("res://scripts/objects.gd")
# Estimated mass (kg), shaft height, shaft radius, anchor yield energy (J).
const TYPES={
    "bins":[43.,1.12,.31,0.],
    "bollard":[12.,.89,.096,2700.],
    "park_lamp":[58.,4.1,.095,12200.],
    "avenue":[121.,7.97,.116,29700.],
    "bouquet":[163.,8.27,.122,37700.]
}
var kind:String
var home:Transform3D
var shell:MeshInstance3D
var height:float
var damaged:=false
var reported:=false
var countdown:=.0
var cooldown:=.0
var paused:=false
var motion:Vector3
var spin:Vector3
var sounded:=false
var signal_light:Node3D
var bulb:OmniLight3D
var age:=.0
var half_width:=.0

func box(size:Vector3,at:Vector3):
    var shape=BoxShape3D.new()
    shape.size=size
    var col=CollisionShape3D.new()
    col.shape=shape
    col.position=at
    add_child(col)

func cylinder(radius:float,h:float,y:float):
    var shape=CylinderShape3D.new()
    shape.radius=radius
    shape.height=h
    var col=CollisionShape3D.new()
    col.shape=shape
    col.position=Vector3.UP*y
    add_child(col)

func setup(id:String,xf:Transform3D):
    kind=id
    home=xf
    var spec=TYPES[kind]
    mass=spec[0]
    height=spec[1]
    half_width=spec[2]
    var mat=PhysicsMaterial.new()
    mat.friction=.68 if kind=="bins" else .81
    mat.bounce=.095 if kind=="bins" else .041
    physics_material_override=mat
    freeze=true
    continuous_cd=true
    angular_damp=.68
    linear_damp=.22
    collision_layer=1
    collision_mask=1|4|8|16
    transform=xf
    shell=Shapes.add(self,id)
    if kind=="bins":
        box(Vector3(1.13,1.035,.525),Vector3.UP*.531)
        box(Vector3(1.22,.083,.62),Vector3.UP*1.079)
    else:
        cylinder(half_width,height,height*.5)
        match kind:
            "bouquet":
                cylinder(.264,.34,.17)
                cylinder(.182,.71,.69)
                # Individual globes let the crown come to rest at an angle.
                for i in 9:
                    var orb=CollisionShape3D.new()
                    orb.shape=SphereShape3D.new()
                    orb.shape.radius=.163
                    var r=.729 if i%2==0 else 1.12
                    orb.position=Vector3(sin(i*PI/4.)*r,7.696 if i%2==0 else 7.316,cos(i*PI/4.)*r)
                    if i==8:orb.position=Vector3.UP*8.246
                    add_child(orb)
            "avenue":
                cylinder(.17,.52,.26)
                box(Vector3(.51,.18,1.24),Vector3(0.,8.03,1.94))
                box(Vector3(.106,.23,1.42),Vector3(0.,7.76,.71))
            "park_lamp":
                cylinder(.14,.35,.175)
                cylinder(.394,.221,4.052)
    center_of_mass_mode=RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
    center_of_mass=Vector3.UP*height*(.469 if kind=="bins" else .443)
    if kind=="avenue":center_of_mass.z=.19

func strike(speed:float,other_mass:float,direction:Vector3,point:Vector3)->bool:
    if cooldown>.0 or speed<.86:return false
    var first=not damaged
    var anchor=TYPES[kind][3] if first else .0
    var energy=.5*other_mass*speed*speed
    if energy<=anchor:return false
    damaged=true
    freeze=false
    sleeping=false
    cooldown=.37
    var normal=direction.slide(Vector3.UP).normalized()
    var residual=sqrt(2.*(energy-anchor)/other_mass)
    var speed_gain=minf(8.1,residual*other_mass/(other_mass+mass)*1.04)
    if kind=="bins" or not first:
        var offset=point-global_position
        if first:
            var local=to_local(point)
            local.y=clampf(local.y,.57,.84)
            offset=global_basis*local
        apply_impulse(normal*mass*speed_gain*.84,offset)
    else:
        # A released base initially pivots about the footing. The distance to
        # the centre of mass determines its initial tangential velocity.
        var turn=Vector3.UP.cross(normal)*clampf(speed_gain*.83/height,.31,3.42)
        angular_velocity=turn
        linear_velocity=turn.cross(global_basis*center_of_mass)+normal*speed_gain*.34
        shell.set_instance_shader_parameter("line_power",.0)
    return true

func pause_motion(value:bool):
    if paused==value:return
    paused=value
    if paused:
        motion=linear_velocity
        spin=angular_velocity
        freeze=true
    else:
        freeze=false
        linear_velocity=motion
        angular_velocity=spin

func closest(point:Vector3)->Vector3:
    var local=to_local(point)
    local.y=clampf(local.y,.0,height)
    if kind=="bins":
        local.x=clampf(local.x,-.56,.56)
        local.z=clampf(local.z,-.26,.26)
    else:
        local.x=.0
        local.z=.0
    return global_transform*local

func request_service():
    reported=true
    countdown=12.
    signal_light=Node3D.new()
    get_parent().add_child(signal_light)
    signal_light.position=home.origin+Vector3.UP*.16
    var cover=MeshInstance3D.new()
    var dome=CylinderMesh.new()
    dome.height=.15
    dome.top_radius=.068
    dome.bottom_radius=.094
    var amber=StandardMaterial3D.new()
    amber.albedo_color=Color("ffa626")
    amber.emission_enabled=true
    amber.emission=Color("ff800a")
    amber.emission_energy_multiplier=2.6
    cover.mesh=dome
    cover.material_override=amber
    signal_light.add_child(cover)
    bulb=OmniLight3D.new()
    bulb.light_color=Color("ff9212")
    bulb.omni_range=3.5
    signal_light.add_child(bulb)

func clear_site()->bool:
    var check=PhysicsShapeQueryParameters3D.new()
    check.exclude=[get_rid()]
    check.collision_mask=1|4|16
    var zone=BoxShape3D.new()
    zone.size=Vector3(1.22,1.02,.62) if kind=="bins" else Vector3(.49,height-.22,.49)
    check.shape=zone
    check.transform=home*Transform3D(Basis.IDENTITY,Vector3.UP*(zone.size.y*.5+.18))
    return get_world_3d().direct_space_state.intersect_shape(check,1).is_empty()

func restore():
    if signal_light:
        signal_light.queue_free()
        signal_light=null
        bulb=null
    damaged=false
    paused=false
    reported=false
    sounded=false
    cooldown=.0
    age=.0
    freeze=true
    linear_velocity=Vector3.ZERO
    angular_velocity=Vector3.ZERO
    transform=home
    if kind!="bins":shell.set_instance_shader_parameter("line_power",1.)
    reset_physics_interpolation()
