extends RigidBody3D
## Authored in metres. The rigid body owns the same shape used for hand sweeps.
const Shapes=preload("res://scripts/objects.gd")
const MASK=1|4|8|16
var kind:String
var label:String
var home:Vector3
var shape:Shape3D
var portions:=3
var previous:Vector3
var paused:=false
var saved_velocity:Vector3
var saved_spin:Vector3
var thrown:=false

func part(mesh:Mesh,offset:Vector3,color:String,rough:=.72):
    var obj=MeshInstance3D.new()
    obj.mesh=mesh
    var paint=StandardMaterial3D.new()
    paint.albedo_color=Color(color)
    paint.roughness=rough
    obj.material_override=paint
    obj.position=offset
    add_child(obj)

func panel(size:Vector3,offset:Vector3,color:String):
    var mesh=BoxMesh.new()
    mesh.size=size
    part(mesh,offset,color)

func ring(r:float,h:float,y:float,color:String):
    var mesh=CylinderMesh.new()
    mesh.top_radius=r
    mesh.bottom_radius=r
    mesh.height=h
    part(mesh,Vector3.UP*y,color,.34)

func setup(type:String,at:Vector3):
    home=at
    kind=type
    label={"ball":"篮球","box":"快递箱","water":"水壶"}[kind]
    continuous_cd=true
    var mat=PhysicsMaterial.new()
    mat.friction=.64
    mat.bounce=.08
    match kind:
        "ball":
            shape=SphereShape3D.new()
            shape.radius=.12
            mass=.61
            mat.bounce=.78
            angular_damp=.54
            Shapes.add(self,"ball_basket")
        "box":
            shape=BoxShape3D.new()
            shape.size=Vector3(.44,.30,.34)
            mass=3.2
            panel(shape.size,Vector3.ZERO,"bc8956")
            panel(Vector3(.054,.302,.342),Vector3.ZERO,"dba966")
            panel(Vector3(.002,.303,.34),Vector3.ZERO,"94613c")
            panel(Vector3(.133,.002,.101),Vector3(.118,.151,.07),"f5eddb")
            for i in 12:
                panel(Vector3(.003+i%3*.001,.002,.028),Vector3(.072+i*.008,.152,.054),"2e4144")
            for s in [-1,1]:
                panel(Vector3(.11,.048,.003),Vector3(-.117,.045,.17*s),"194864")
                for i in 3:
                    panel(Vector3(.055-i*.012,.006,.004),Vector3(-.119,.056-.011*i,.171*s),"ffc359")
        "water":
            shape=CylinderShape3D.new()
            shape.radius=.05
            shape.height=.254
            mass=.48
            ring(.049,.205,-.021,"2c7c83")
            ring(.05,.018,-.118,"173446")
            ring(.046,.014,.087,"e2e1d5")
            ring(.041,.034,.11,"f7ac40")
            ring(.05,.011,.042,"fff3cc")
    physics_material_override=mat
    var collider=CollisionShape3D.new()
    collider.shape=shape
    add_child(collider)
    restore()

func restore():
    portions=3
    paused=false
    transform=Transform3D(Basis.IDENTITY,home)
    previous=home
    release(Vector3.ZERO)
    reset_physics_interpolation()

func grasp():
    linear_velocity=Vector3.ZERO
    angular_velocity=Vector3.ZERO
    freeze=true
    thrown=false
    collision_layer=0
    collision_mask=0

func release(v:Vector3,pass_ball:=false):
    previous=position
    collision_layer=16
    collision_mask=MASK
    freeze=false
    sleeping=false
    linear_velocity=v
    angular_velocity=v.cross(Vector3.UP)*2. if pass_ball else Vector3.ZERO
    thrown=pass_ball

func pause_motion(value:bool):
    if value==paused:return
    paused=value
    if paused:
        saved_velocity=linear_velocity
        saved_spin=angular_velocity
        freeze=true
    else:
        freeze=false
        linear_velocity=saved_velocity
        angular_velocity=saved_spin
