extends Node3D
const Shapes=preload("res://scripts/objects.gd")
const BIKE:=1
const CAR:=2
const PLANE:=3
var type:=0
var body:MeshInstance3D
var axles:Array=[]
var cranks:MeshInstance3D
var pedal:=0.0
var steering:=0.
var wheels:=0.0
var moving:=false
var lamps=[]
var registration:="沙 A·1952"
var source:=""
var blocker:StaticBody3D
var is_bus:=false
var shadow:MeshInstance3D
var brake_glow:MeshInstance3D
var rear_mat:StandardMaterial3D
var parked:=false

func assemble(mode:int,model:String,player_controlled:=true):
    type=mode
    source=model
    is_bus=model=="shuttle"
    body=Shapes.add(self,model)
    if type==BIKE:
        for z in [.53,-.54]:
            var q=Shapes.add(self,"bike_wheel" if player_controlled else "bike_wheel_low",Vector3(0,.331,z))
            axles.append(q)
        cranks=Shapes.add(self,"pedals",Vector3(.0,.335,-.054))
        shadow=Shapes.drop_shadow(self,.49,2.14,.35)
        if player_controlled:light_at(Vector3(0,.76,.54),.32)
    if type==CAR:
        var base=1.66 if is_bus else 1.33
        for z in [base,-base]:
            for s in [-1,1]:
                var wheel=Shapes.add(self,"wheel" if player_controlled else "wheel_low",Vector3(s*(1.065 if is_bus else .831),.35,z))
                axles.append(wheel)
        for s in [1,-1]:
            var plate=Label3D.new()
            plate.font_size=48
            plate.font=load("res://art/fonts/LXGWWenKai-Medium.ttf")
            plate.pixel_size=.00184
            plate.modulate=Color("123439")
            plate.outline_size=0
            plate.text=registration
            plate.position=Vector3(0,.48,2.16 if s>0 else -2.189)
            if is_bus:
                plate.position.z=2.939*s
                plate.position.y=.51
            plate.rotation.y=PI if s<0 else 0.
            plate.double_sided=false
            plate.alpha_cut=Label3D.ALPHA_CUT_DISCARD
            plate.visibility_range_end=30.
            add_child(plate)
            if is_bus:
                var sign=plate.duplicate()
                sign.position=Vector3(0,2.274,2.961*s)
                sign.modulate=Color("ffd88c")
                sign.text="环线    沙河校园"
                sign.pixel_size=.00327
                sign.visibility_range_end=54.
                add_child(sign)
        shadow=Shapes.drop_shadow(self,3.75 if is_bus else 3.21,7.4 if is_bus else 6.16,.86)
        for s in [-1,1]:
            if player_controlled or s<0:light_at(Vector3(.61*s if player_controlled else 0.,.72,2.2),1.)
    return self

func light_at(p:Vector3,power:float):
    var h=SpotLight3D.new()
    h.position=p
    h.rotation=Vector3(-.129,PI,0)
    h.light_color=Color("fff4db")
    h.light_energy=power*4.2
    h.spot_range=25.*power+4.0
    h.spot_angle=29.
    h.spot_attenuation=.83
    h.visible=false
    h.distance_fade_enabled=true
    h.distance_fade_begin=58
    h.distance_fade_length=24
    add_child(h)
    lamps.append(h)

func travel(dt:float,velocity:float,turn:float,night:float,drive:bool=true):
    var bike:=type==BIKE
    steering=lerpf(steering,turn,1.-exp(-dt*9.))
    wheels=fposmod(wheels+dt*velocity/(.332 if bike else .352),TAU)
    if bike and drive:pedal=fposmod(pedal-dt*velocity*1.13,TAU)
    if bike:cranks.rotation.x=pedal
    for i in axles.size():
        var steer=steering if i<(1 if bike else 2) else 0.
        axles[i].basis=Basis(Vector3.UP,steer)*Basis(Vector3.RIGHT,wheels)
    for h in lamps:h.visible=night>.3 and not parked


func park():
    parked=true
    for h in lamps:h.visible=false
    for n in get_children():
        if n is MeshInstance3D:n.visibility_range_end=164. if type==BIKE else 285.
    if not blocker:
        blocker=StaticBody3D.new()
        var col=CollisionShape3D.new()
        col.shape=BoxShape3D.new()
        col.shape.size=Vector3(1.884,1.39,4.26) if type==CAR else Vector3(.29,.94,1.66)
        col.position.y=.76 if type==CAR else .51
        blocker.add_child(col)
        add_child(blocker)

func adjust_visual_height(shift:float):
    position.y=shift

