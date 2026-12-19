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
var helm
var grip_error=.0
var dial
var kmh=-1
var gates=[]
var signs=[]
var aperture:=.0
var shadow:MeshInstance3D
var brake_glow:MeshInstance3D
var rear_mat:StandardMaterial3D
var parked:=false
var integrity:=100.
var electric:=false
var door:MeshInstance3D
var opening:=0.
var serial:=-1
var fleet:=false
var owned_by:=""
var source_id:=""

func assemble(mode:int,model:String,player_controlled:=true):
    type=mode
    source=model
    is_bus=model=="shuttle"
    electric=model.begins_with("scooter")
    body=Shapes.add(self,model)
    if is_bus:
        helm=Shapes.add(self,"shuttle_steer",Vector3(.616,1.368,2.338))
        helm.rotation.x=.764
        helm.visibility_range_end=32.
        dial=Label3D.new()
        dial.font_size=44
        dial.pixel_size=.00118
        dial.position=Vector3(.61,1.342,2.528)
        dial.rotation.y=PI
        dial.text="00"
        dial.outline_size=0
        dial.modulate=Color("b6f8dd")
        dial.alpha_cut=Label3D.ALPHA_CUT_DISCARD
        dial.visibility_range_end=17.
        add_child(dial)
        for z in [2.1,-1.05]:
            for s in [-1.,1.]:
                gates.append(Shapes.add(self,"shuttle_leaf",Vector3(-1.173,0.,z+s*.259)))
    if type==BIKE:
        for z in ([.566,-.542] if electric else [.53,-.54]):
            var asset="scoot_wheel" if electric else ("bike_wheel" if player_controlled else "bike_wheel_low")
            axles.append(Shapes.add(self,asset,Vector3(0,.272 if electric else .331,z)))
        if not electric:cranks=Shapes.add(self,"pedals",Vector3(.0,.335,-.054))
        shadow=Shapes.drop_shadow(self,.74 if electric else .49,2.14,.45 if electric else .35)
        if electric or player_controlled:light_at(Vector3(0,.92,.57),.55 if electric else .32)
    if type==CAR:
        door=Shapes.add(self,model+"_door",Vector3(1.107,0.,2.485) if is_bus else Vector3(.904,0.,.876))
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
            plate.modulate=Color("082120")
            plate.shaded=true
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
                signs.append(sign)
        shadow=Shapes.drop_shadow(self,3.75 if is_bus else 3.21,7.4 if is_bus else 6.16,.86)
        var shade=shadow.material_override
        shade.set_shader_parameter("wheelbase",Vector2(1.065 if is_bus else .831,base))
        shade.set_shader_parameter("span",shadow.mesh.size*.5)
        shadow.position.y=.009
        for s in [-1,1]:
            if player_controlled or s<0:light_at(Vector3(.61*s if player_controlled else 0.,.82 if is_bus else .72,2.98 if is_bus else 2.2),1.)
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
    wheels=fposmod(wheels+dt*velocity/(.272 if electric else (.332 if bike else .352)),TAU)
    if cranks and drive:pedal=fposmod(pedal-dt*velocity*1.13,TAU)
    if cranks:cranks.rotation.x=pedal
    for i in axles.size():
        var steer=steering if i<(1 if bike else 2) else 0.
        axles[i].basis=Basis(Vector3.UP,steer)*Basis(Vector3.RIGHT,wheels)
    if is_bus:
        helm.basis=Basis(Vector3.RIGHT,.764)*Basis(Vector3.BACK,-steering*1.986)
        var readout=roundi(absf(velocity)*3.6)
        if kmh!=readout:
            kmh=readout
            dial.text="%02d"%kmh
    for h in lamps:h.visible=night>.3 and not parked

func hold_wheel(person):
    if not helm:return
    # Align the hand's curling axis with the tangent of the rim. Offset the
    # wrist by the hand length instead of placing the joint on the wheel.
    var rig=person.rig
    var spin=rig.get_bone_global_pose(2).basis.get_rotation_quaternion()
    grip_error=.0
    for sign_side in [-1.,1.]:
        var arm=5 if sign_side>0. else 11
        var base=17 if sign_side>0. else 32
        var start=rig.get_bone_global_pose(arm).origin
        var middle=person.joints[base+6]-person.joints[arm+2]
        var curl=Vector3(.484,-.582*sign_side,-.654*sign_side)
        var hand_forward=middle.normalized()
        var finger_axis=curl.slide(hand_forward).normalized()
        var rest=Basis(finger_axis,hand_forward.cross(finger_axis),hand_forward)
        var to_rig=rig.global_basis.inverse()
        var radial=to_rig*helm.global_basis*Vector3(.964*sign_side,.266,.0).normalized()
        var forward=(to_rig*global_basis.z).slide(radial).normalized()
        var tangent=radial.cross(forward).normalized()
        var target=rig.to_local(helm.global_position)+radial*.209
        var wanted=target+radial*.027-forward*.088
        var orientation=Basis(tangent,forward.cross(tangent),forward)
        var end=(orientation*rest.inverse()).orthonormalized().get_rotation_quaternion()
        person.solve(arm,start,wanted,Vector3(sign_side*.65,-1.,-.31),spin,end)
        var actual=rig.get_bone_global_pose(arm+2)
        var palm=actual.origin+actual.basis*hand_forward*.088-radial*.027
        grip_error=maxf(grip_error,target.distance_to(palm))


func destination(message:String):
    for label in signs:label.text=message

func slide_gates(dt:float,open:bool):
    var next=move_toward(aperture,1. if open else .0,dt*1.57)
    if aperture==next:return
    aperture=next
    var slide=smoothstep(.07,.98,aperture)
    for i in gates.size():
        gates[i].position=Vector3(-1.173-.071*smoothstep(.0,.23,aperture),.0,
            (2.1 if i<2 else -1.05)+(.259+.518*slide)*(-1. if i%2==0 else 1.))

func driver_anchor()->Vector3:
    return Vector3(.616,.48,1.853) if is_bus else Vector3(.391,0.,.015)

func pose()->String:
    if type==CAR:return "drive"
    return "scoot" if electric else "cycle"

func label()->String:
    if type==BIKE:return "电动自行车" if electric else "自行车"
    if is_bus:return "校园接驳车"
    return "电动轿车"

func control(open:float):
    opening=clampf(open,0.,1.)
    if door:door.rotation.y=-1.19*opening

func handle()->Vector3:
    var local=Vector3(.055,1.129,-.705) if is_bus else Vector3(.054,.799,-.866)
    return door.to_global(local)

func signal_brake(on:bool):
    if type!=CAR:return
    if brake_glow:
        brake_glow.visible=on
        return
    if not on:return
    brake_glow=MeshInstance3D.new()
    var strip=BoxMesh.new()
    strip.size=Vector3(.59,.043,.048)
    brake_glow.mesh=strip
    rear_mat=StandardMaterial3D.new()
    rear_mat.emission_enabled=true
    rear_mat.emission=Color("ff2514")
    rear_mat.emission_energy_multiplier=4.6
    rear_mat.albedo_color=Color("ff4229")
    brake_glow.material_override=rear_mat
    brake_glow.position=Vector3(.0,2.48,-2.878) if is_bus else Vector3(.0,.808,-2.177)
    brake_glow.visibility_range_end=93.
    brake_glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(brake_glow)

func size3()->Vector3:
    if is_bus:return Vector3(2.215,2.68,5.83)
    if type==CAR:return Vector3(1.884,1.39,4.26)
    return Vector3(.402 if electric else .29,.94,1.66)

func solid(layer:int):
    if layer!=0 and not blocker:
        blocker=StaticBody3D.new()
        blocker.collision_mask=0
        var col=CollisionShape3D.new()
        col.shape=BoxShape3D.new()
        col.shape.size=size3()
        col.position.y=.5*col.shape.size.y+.046
        blocker.add_child(col)
        add_child(blocker)
    if blocker and blocker.collision_layer!=layer:blocker.collision_layer=layer

func park():
    parked=true
    if is_bus:slide_gates(1.,false)
    control(0.)
    signal_brake(false)
    for h in lamps:h.visible=false
    for n in get_children():
        if n is MeshInstance3D:n.visibility_range_end=164. if type==BIKE else 285.
    solid(1)

func unpark():
    solid(0)
    parked=false
    control(0.)
    signal_brake(false)
    for n in get_children():
        if n is MeshInstance3D and n!=brake_glow:n.visibility_range_end=.0
    if type==BIKE and lamps.is_empty():light_at(Vector3(0,.79,.55),.32)
    if type==CAR and lamps.size()==1:
        lamps[0].position.x=.61
        light_at(Vector3(-.61,lamps[0].position.y,lamps[0].position.z),1.)
    if not electric:
        for i in axles:
            var kind="bike_wheel" if type==BIKE else "wheel"
            if i.mesh!=Shapes.get_model(kind):i.mesh=Shapes.get_model(kind)

