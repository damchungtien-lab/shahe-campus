extends RigidBody3D
## Authored in metres. The rigid body owns the same shape used for hand sweeps.
const Shapes=preload("res://scripts/objects.gd")
const MASK=1|4|8|16
const NAMES={"ball":"篮球","box":"快递箱","water":"水壶","bread":"面包","book":"手记"}
const USE={"ball":"传球","box":"放下","water":"喝水","bread":"吃面包","book":"读手记"}
var uid:String
var site:int
var kind:String
var label:String
var home:Vector3
var shape:Shape3D
var lid:MeshInstance3D
var portions:=3:
    set(value):
        portions=clampi(value,0,3)
        # Empty flask and three 100 ml portions, in kilograms.
        if kind=="water":mass=.18+.10*portions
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
    label=NAMES[kind]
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
        "book":
            shape=BoxShape3D.new()
            shape.size=Vector3(.176,.039,.236)
            mass=.31
            panel(Vector3(.169,.033,.23),Vector3.ZERO,"f7eccb")
            for s in [-1,1]:
                panel(Vector3(.176,.003,.236),Vector3.UP*s*.018,"164662")
                panel(Vector3(.096,.002,.006),Vector3(.008,s*.020,.043),"f8c878")
                panel(Vector3(.065,.002,.004),Vector3(.008,s*.020,.027),"f8c878")
            panel(Vector3(.012,.039,.236),Vector3(-.082,0,0),"398c90")
            panel(Vector3(.014,.003,.05),Vector3(.05,0,.11),"e4793f")
        "bread":
            shape=BoxShape3D.new()
            shape.size=Vector3(.177,.098,.118)
            mass=.15
            var bun=SphereMesh.new()
            bun.radius=.05
            bun.height=.10
            part(bun,Vector3.UP*.004,"da873c")
            get_child(-1).scale=Vector3(1.8,1.,1.21)
            panel(Vector3(.169,.049,.108),Vector3.DOWN*.024,"f1ce8c")
            panel(Vector3(.058,.096,.116),Vector3.ZERO,"b85034")
            for s in [-1,1]:
                panel(Vector3(.037,.002,.041),Vector3.UP*s*.048,"fff1c8")
                panel(Vector3(.026,.016,.002),Vector3(0,0,s*.058),"fff1c8")
        "water":
            shape=CylinderShape3D.new()
            shape.radius=.05
            shape.height=.254
            ring(.049,.205,-.021,"2c7c83")
            ring(.05,.018,-.118,"173446")
            ring(.046,.014,.087,"e2e1d5")
            ring(.035,.016,.10,"173446")
            ring(.041,.034,.11,"f7ac40")
            lid=get_child(-1)
            ring(.05,.011,.042,"fff3cc")
    physics_material_override=mat
    var collider=CollisionShape3D.new()
    collider.shape=shape
    add_child(collider)
    restore()

func open_lid(amount:float):
    if not lid:return
    var angle=-2.15*clampf(amount,0.,1.)
    lid.rotation.z=angle
    lid.position=Vector3(.04,.094,0)+Basis(Vector3.BACK,angle)*Vector3(-.04,.016,0)

func slots()->int:
    return 3 if kind=="ball" else (0 if kind=="box" else 1)

func detail()->String:
    if kind=="water":return "还剩 %d 口，M → F3 找饮水点"%portions
    if kind=="ball":return "按住 Y 运球，K 传球。长按左键瞄准，绿区松手投篮。"
    if kind=="box":return "太大，无法装进背包。按 U 放下"
    if kind=="book":return "读一页手记，标记下一处风景"
    return "吃完恢复 12 点生命，只能吃一次"

func restore():
    show()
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
    open_lid(.0)
    previous=position
    collision_layer=16|preload("res://scripts/body_clearance.gd").BOX_LAYER if kind=="box" else 16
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
