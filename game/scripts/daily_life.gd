extends Node3D
## Free-roam exertion and contact with the environment. Quantities are
## gameplay scales. Timed courses retain their calibrated movement rules.
const Shapes=preload("res://scripts/objects.gd")
var taps=preload("res://scripts/water_stops.gd").new()
var tracks=preload("res://scripts/shoe_marks.gd").new()
var world
var hero
var stamina:=100.
var food:=100.
var water:=100.
var soaked:=.0
var traction:=1.
var winded:=false
var covered:=false
var open:=false
var manual:=0
var was_storm:=false
var timer:=.0
var clearance:=false
var last_check:=Vector3.INF
var last_heading:=.0
var recovery:=.0
var effort:=.0
var prev_jump:=false
var mass:=.0

func setup(root):
    world=root
    hero=root.player
    process_physics_priority=-6
    hero.figure.parasol=Shapes.add(hero.figure,"teal")
    hero.figure.parasol.hide()
    add_child(taps)
    taps.setup(root)
    add_child(tracks)
    tracks.setup(root)

func reset():
    var state=world.journey.state.condition
    if not state is Dictionary:state={}
    stamina=reading(state,"stamina",100.)
    water=reading(state,"water",100.)
    food=reading(state,"food",100.)
    soaked=reading(state,"soaked",.0)*.01
    winded=stamina<8.
    open=false
    manual=0
    was_storm=false
    recovery=.0
    effort=.0
    timer=.0
    prev_jump=false
    tracks.reset()
    taps.reset()

func reading(state:Dictionary,key:String,default_value:float)->float:
    var n=state.get(key,default_value)
    if not (n is int or n is float) or not is_finite(float(n)):return default_value
    return clampf(n,0.,100.)

func save_condition():
    world.journey.state.condition={"water":water,"food":food,"stamina":stamina,"soaked":soaked*100.}

func restore(meal:float,drink:float,energy:float):
    food=minf(100.,food+meal)
    water=minf(100.,water+drink)
    stamina=minf(100.,stamina+energy)
    if stamina>=30.:winded=false
    world.journey.pending_save=.82

func rest(overnight:bool):
    stamina=100.
    winded=false
    soaked=.0 if overnight else maxf(.0,soaked-.72)
    if overnight:
        food=maxf(0.,food-13.)
        water=maxf(0.,water-9.)
    recovery=.0

func toggle_umbrella():
    # Follow new weather automatically after the current spell ends.
    manual=-1 if open or manual==1 else 1
    timer=.0
    world.announce("收起雨伞" if manual<0 else "展开雨伞   ·   室外空手步行时生效")

func has_room()->bool:
    var at=hero.position+Vector3.UP*2.08+hero.forward(hero.heading)*.18+hero.right(hero.heading)*(-.1)
    var probe=PhysicsShapeQueryParameters3D.new()
    var shape=CylinderShape3D.new()
    shape.radius=.68
    shape.height=.36
    probe.shape=shape
    probe.transform=Transform3D(Basis.IDENTITY,at)
    probe.exclude=[hero.get_rid()]
    probe.collision_mask=5
    return get_world_3d().direct_space_state.intersect_shape(probe,1).is_empty()

func weather(dt:float):
    var c=world.climate
    var rain=clampf(c.drizzle,0.,1.)
    var snow=clampf(c.snow,0.,1.)
    var wet=clampf(c.wet,0.,1.)
    var storm=maxf(rain,snow)>.17
    if was_storm and not storm:manual=0
    was_storm=storm
    timer-=dt
    if timer<=.0 or hero.position.distance_squared_to(last_check)>.25 or absf(angle_difference(hero.heading,last_heading))>.4:
        covered=c.inside(hero.position+Vector3.UP*1.25) or ((storm or wet>.06 or manual>0) and hero.under_roof())
        clearance=not covered and (storm or manual>0) and has_room()
        last_check=hero.position
        last_heading=hero.heading
        timer=.133
    traction=1. if covered or world.course.running else clampf(1.-.34*wet-.49*snow,.32,1.)
    var can_hold=world.armory.active<0 and world.hands.eligible() and not world.hands.busy() and not world.hands.guarding and not hero.crouching and hero.gesture_time<=.0
    open=clearance and (manual==1 or (storm and manual==0)) and can_hold and hero.is_on_floor() and not hero.jump_pending and world.screen=="play"
    hero.figure.holding_umbrella=open
    if not open and hero.figure.gesture_weight>.0:
        hero.figure.gesture_weight=.0
        hero.figure.parasol.hide()
    var canopy=Vector4.ZERO
    if open:
        var center=hero.position+Vector3.UP*2.17+hero.forward(hero.heading)*.18-hero.right(hero.heading)*.1
        canopy=Vector4(center.x,center.y,center.z,.68)
    c.rain_mat.set_shader_parameter("canopy",canopy)
    c.snow_mat.set_shader_parameter("canopy",canopy)
    var sheltered=covered or hero.mode in [2,3] or world.screen=="bus"
    if hero.water.active:soaked=1.
    elif not sheltered and not open and storm:
        soaked=minf(1.,soaked+dt*(rain*.024+snow*.005))
    else:soaked=maxf(.0,soaked-dt*(.0016 if storm else .0055))
    hero.figure.figure.set_instance_shader_parameter("soaked",soaked)

func walk_accel(v:Vector3,goal:Vector3)->float:
    # Preserve fine positioning at a walking pace. At a run, transfer the
    # full horizontal velocity through turns and limit the change by grip.
    var blend=smoothstep(1.8,4.2,maxf(v.length(),goal.length()))
    var limit=lerpf(20.,10.6,blend)
    if goal.length_squared()>.0 and v.dot(goal)>=v.length_squared():limit=lerpf(22.,13.6,blend)
    return limit*traction/(1.+.026*mass)

func braking(bike:bool)->float:
    if world.course.running:return 17.
    return (6.4 if bike else 8.85)*traction

func pace()->float:
    var fresh=smoothstep(6.,38.,stamina)
    return lerpf(.57,1.,fresh)*clampf(1.-.019*mass,.81,1.)

func carried_mass()->float:
    var h=world.hands
    var kilograms:float=h.held.mass if h.held else .0
    for item in h.bag:kilograms+=item.mass
    return kilograms+world.armory.equipment_mass()

func exert(dt:float):
    var h=world.hands
    var v=absf(hero.ground_speed)
    if hero.mode==0:
        var velocity=hero.get_real_velocity()
        v=minf(v,Vector2(velocity.x,velocity.z).length())
    var intensity=.0
    var jump=hero.mode==0 and not hero.is_on_floor() and not hero.water.active and not hero.parkour.active and hero.velocity.y>1.
    if not hero.in_seat and world.screen=="play":
        if hero.water.active:intensity=.49+minf(v*.16,.64)
        elif hero.parkour.active:intensity=1.36
        elif hero.mode==0 and hero.is_on_floor():
            intensity=clampf((v-2.5)/3.9,0.,1.2)
            if not hero.steps.ramp.is_empty() and v>1.:intensity+=.26
            if h.action=="jab":intensity=maxf(intensity,.64)
        elif hero.mode==1 and hero.vehicle and not hero.vehicle.electric and Input.is_action_pressed("forward"):
            if not hero.stopping and not Input.is_action_pressed("jump"):intensity=clampf((v-6.)/7.,0.,.96)
    var extra=1.+.052*mass+.14*soaked
    if jump and not prev_jump:
        stamina=maxf(.0,stamina-3.2*extra)
        recovery=.68
    prev_jump=jump
    effort=intensity*extra
    water=maxf(.0,water-dt*(.026+.34*effort))
    food=maxf(.0,food-dt*(.018+.135*effort))
    if effort>.035:
        stamina=maxf(.0,stamina-dt*2.13*effort)
        recovery=.68
    else:
        recovery=maxf(.0,recovery-dt)
        if recovery<=.0 or hero.in_seat:
            var rate=10. if hero.in_seat else (4.84 if v<.2 else 2.65)
            var factor=.42+.34*smoothstep(0.,38.,water)+.24*smoothstep(0.,31.,food)
            stamina=minf(100.,stamina+dt*rate*factor)
    if stamina<6. and not winded:
        winded=true
        world.announce("放慢脚步   ·   坐下来休息会恢复得更快")
    elif stamina>=30.:winded=false

func _physics_process(dt):
    if not world or world.frozen or not world.journey.active or world.quit_pending:return
    mass=carried_mass()
    weather(dt)
    taps.update()
    if world.life.timer<=.0 and not world.course.running and not world.athletics.active:exert(dt)

func inspect()->Dictionary:
    return {"stamina":stamina,"hydration":water,"satiety":food,"wet_clothes":soaked,"umbrella":open,
        "grip_ratio":traction,"shelter":covered,"pack_mass":mass,"winded":winded,"prints":tracks.count,
        "refills":taps.fills,"sips":taps.sips,"brake_rate":braking(hero.mode==1)}
