extends RefCounted
## A shared radio report. Only a new incident or a clear sighting updates
## the marker. Navigation and reinforcements use the marker while searching.
const UP=Vector3.UP
const GRACE=.85
var clue:=Vector3.INF
var sighted:=false
var en_route:=false
var lost:=.0
var nearby:=INF
var hands_up:=.0
var cooperating:=false
var gesture=preload("res://scripts/patrol_gesture.gd").new()
var outfit:=""

func reset():
    clue=Vector3.INF
    lost=.0
    sighted=false
    en_route=false
    nearby=INF
    hands_up=.0
    cooperating=false

func report(at:Vector3,travel:=true):
    en_route=travel
    clue=at
    lost=.0

func restore(state:Dictionary,at:Vector3):
    var p=state.get("last_report",[])
    if p is Array and p.size()==3 and p.all(func(v):return (v is float or v is int) and is_finite(v)):
        var saved=Vector3(p[0],p[1],p[2])
        if saved.length()<5000.:
            report(saved,state.get("dispatch_pending",false)==true)
            return
    report(at)

func searching()->bool:
    return not sighted and lost>=GRACE

func sees(patrol,a,observe_smoke:=false)->bool:
    if a.down or a.stagger>.0 or patrol.hero.mode in [3,4] or patrol.hero.water.active:return false
    var hero=patrol.hero
    var offset=hero.global_position-a.body.position
    var radius=lerpf(42.,29.,patrol.world.atmosphere.darkness)
    if offset.length_squared()>radius*radius:return false
    if offset.length_squared()>36. and hero.forward(a.heading).dot(offset.slide(UP).normalized())<-.12:return false
    var eye=a.body.position+UP*1.55
    var target=hero.global_position+UP*(.82 if hero.crouching else (1.11 if hero.mode==2 else 1.4))
    if not patrol.game.clear_line(eye,target,1|4|8):return false
    if not patrol.world.armory.obscured(eye,target):return true
    if observe_smoke:patrol.world.armory.smoke_blocks+=1
    return false

func observe(patrol,dt:float):
    var person=patrol.hero
    var game=patrol.game
    if not clue.is_finite():report(person.global_position)
    sighted=false
    nearby=INF
    for a in patrol.team:
        if not sees(patrol,a,true):continue
        sighted=true
        nearby=minf(nearby,person.global_position.distance_to(a.body.position))
    if sighted:
        report(person.global_position,false)
        game.hold=game.alert_duration()
    else:
        # Travelling to a report is different from losing sight on scene.
        # Leaving the report area starts the timer without revealing a new
        # coordinate to the units travelling there.
        if en_route:
            var away=person.global_position.distance_to(clue)>12. or person.mode in [3,4] or person.water.active
            var at_scene=patrol.team.any(func(a):return not a.down and (a.body.position.distance_to(clue)<15. or (not a.on_bike and not a.forced_off)))
            var unavailable=patrol.on_duty()==0 and patrol.issued>=patrol.desired_count()
            en_route=not (away or at_scene or unavailable or patrol.patrol_time-patrol.report_time>155.)
        if not en_route:lost+=dt
        if searching():
            game.hold=maxf(.0,game.hold-dt)
            if game.hold<=.0:
                game.incident(-1,"巡查降级")
                if game.stars<=0:return
    cooperate(patrol,dt)

func destination(patrol,a)->Vector3:
    # Walk to the last reported point first, then check nearby walkable
    # ground in different directions. Don't derive the sweep from the player.
    if a.reached<1.25 or a.body.position.distance_squared_to(clue)>55.:return clue
    var sector=floorf((a.reached-1.25)/3.4)
    for k in 4:
        var yaw=(a.id+sector)*2.4+k*1.57
        var probe=clue+patrol.hero.forward(yaw)*(3.4+.9*(a.id%3))
        if not patrol.world.nav.valid(probe):continue
        var p=patrol.ground(probe)
        if p.is_finite() and absf(p.y-clue.y)<.6:return p
    return clue

func free_to_raise(patrol)->bool:
    var hero=patrol.hero
    var w=patrol.world
    return nearby<18. and hero.active and hero.is_on_floor() and w.hands.eligible() and not w.hands.busy() and not w.daily.open and not hero.crouching and not w.tour.active and not patrol.game.down and not patrol.game.response.at_scene(hero)

func cooperate(patrol,dt:float):
    var hero=patrol.hero
    var world=patrol.world
    var moving=Input.get_vector("left","right","back","forward").length_squared()>.01
    cooperating=Input.is_action_pressed("cooperate") and not moving and absf(hero.ground_speed)<.26 and free_to_raise(patrol) and not Input.is_action_pressed("guard")
    if cooperating:
        if world.armory.active>=0:world.armory.holster()
        # Give a short reaction interval after lowering the hands. A pulse
        # already in flight still collides normally.
        patrol.pulse.quiet=maxf(.43,patrol.pulse.quiet)
        hero.gesture_time=.0
        hero.heading=rotate_toward(hero.heading,hero.view_yaw,dt*5.)
    hands_up=move_toward(hands_up,1. if cooperating else .0,dt*3.7)
    if hands_up<=.0:return
    if hero.mode!=0 or not world.hands.eligible() or world.hands.busy() or world.armory.active>=0 or world.daily.open or patrol.game.down:
        hands_up=.0
        return
    var person=hero.figure
    if person.model_name!=outfit:
        gesture.palms.clear()
        gesture.fit(person)
        outfit=person.model_name
    var mix=smoothstep(.0,1.,hands_up)
    for left in [true,false]:
        var side=1. if left else -1.
        var shoulder=person.rig.get_bone_global_pose(5 if left else 11).origin
        var wrist=shoulder+Vector3(.274*side,.347,.093)
        var palm=gesture.palm(left,Vector3(.11*side,1.,-.05),Vector3.BACK)
        gesture.arm(person,left,wrist,Vector3(.86*side,-.59,-.12),palm,mix)
