extends RefCounted
## Duty projectors belong to the active patrol only. A single warning
## reserves the next shot, even if four officers reach the player together.
const Art=preload("res://scripts/kit_art.gd")
const UP=Vector3.UP
const PORT=Vector3(.0,.065,.223)
var shooter=null
var source:=Vector3.ZERO
var target:=Vector3.ZERO
var warning:=.0
var windup:=.0
var quiet:=.0
var recent:=.0
var bolts=[]
var launches=0
var strikes=0
var blocked=0
var interrupted=0
var dodges=0
var warnings=0
var previous_id=-1

func reset():
    cancel()
    for bolt in bolts:bolt.node.queue_free()
    bolts.clear()
    recent=.0
    quiet=.0
    previous_id=-1

func begin():
    launches=0
    strikes=0
    warnings=0
    blocked=0
    interrupted=0
    dodges=0

func cancel():
    if shooter:
        interrupted+=1
        quiet=maxf(quiet,.34)
    shooter=null
    warning=.0

func attach(a):
    a.projector=Art.weapon(a.body,"lumen")
    a.projector.hide()

func ready_for_shot(patrol,a)->bool:
    if patrol.search.cooperating or patrol.cooldown>.0 or a.clearing>.0:return false
    if not patrol.search.sighted or not patrol.search.sees(patrol,a):return false
    var hero=patrol.hero
    if not is_instance_valid(a.body) or a.down or a.stagger>.0 or a.on_bike:return false
    var to=hero.global_position-a.body.global_position
    var distance=to.length()
    if distance<3.35 or distance>24. or absf(to.y)>4.:return false
    # Leave enough space for deceleration and a complete raise. Otherwise
    # an officer arriving at speed draws and cancels on consecutive frames.
    if a!=shooter and (distance<5.8 or a.gesture.signal_weight>.0 or a.lift>.0):return false
    return patrol.hero.forward(a.heading).dot(to.slide(UP).normalized())>.85

func safe_line(patrol,a,at:Vector3,end:Vector3)->bool:
    var kit=patrol.world.armory
    if kit.ray(at,end):return false
    if kit.obscured(at,end):
        kit.smoke_blocks+=1
        return false
    for p in patrol.world.people.live:
        if not p.actor or p.claimed:continue
        if between(p.actor.position,at,end):return false
    for mate in patrol.team:
        if mate!=a and between(mate.body.position,at,end):return false
    return true

func between(pos:Vector3,at:Vector3,end:Vector3)->bool:
    var point=Geometry3D.get_closest_point_to_segment(pos+UP,at,end)
    var gap=pos-point
    return gap.y> -1.93 and gap.y<.05 and gap.x*gap.x+gap.z*gap.z<.25

func present(patrol,a,goal:Vector3,dt:float):
    var raised=a==shooter
    var disabled=a.down!=null or a.on_bike or a.stagger>.0
    var was_visible=a.projector.visible
    a.lift=move_toward(a.lift,1. if raised else .0,dt*(3.18 if raised else 2.86))
    if disabled:a.lift=.0
    a.recoil=move_toward(a.recoil,.0,dt*5.1)
    a.projector.visible=not disabled and a.lift>.19
    if a.lift<=.0:
        a.person.manual_grip=Vector2(-1,-1)
        return
    var k=smoothstep(.11,1.,a.lift)
    var shoulder=a.person.shoulder(false)
    var grip=shoulder+patrol.hero.forward(a.heading)*lerpf(.117,.437,k)
    grip-=patrol.hero.right(a.heading)*lerpf(-.054,.088,k)
    grip.y+=lerpf(-.397,-.052,k)
    var dir=(grip+UP*.065).direction_to(goal)
    var axis=Basis.looking_at(-dir,UP)*Basis(Vector3.RIGHT,(1.-k)*.91-.16*a.recoil)
    grip-=dir*a.recoil*.041
    a.gesture.draw(a.person,grip,axis,a.lift)
    a.projector.global_transform=Transform3D(axis,grip)
    if not was_visible and a.projector.visible:a.projector.reset_physics_interpolation()
    a.projector.set_instance_shader_parameter("status_light",1.+3.*progress() if raised else .0)

func follow_hand(a):
    # At hip height use the final filtered wrist. On release the emitter
    # follows the committed firing axis, including the last recoil frame.
    if not a.projector.visible or a.lift>=.94:return
    var wrist=a.person.rig.to_global(a.person.rig.get_bone_global_pose(13).origin)
    var anchor=wrist-a.projector.global_basis*a.gesture.GRIP_RIGHT
    a.projector.global_position=anchor.lerp(a.projector.global_position,smoothstep(.61,.94,a.lift))

func progress()->float:
    return 1.-warning/windup if shooter and windup>.0 else .0

func step(patrol,dt:float,paused:bool):
    var hero=patrol.hero
    var game=patrol.game
    var world=patrol.world
    var exempt=paused or not hero.active or hero.in_seat or hero.street.active or game.timer>.0 or game.down or game.response.at_scene(hero) or game.response.target or world.athletics.active or world.tour.active or patrol.rest>.0 or game.stars<=0
    if exempt:
        reset()
        for a in patrol.team:
            a.lift=.0
            a.recoil=.0
            a.projector.hide()
            a.person.manual_grip=Vector2(-1,-1)
        return
    quiet=maxf(.0,quiet-dt)
    recent=maxf(.0,recent-dt)
    advance(patrol,dt)
    if game.timer>.0:
        reset()
        return
    var goal=hero.global_position+UP*(.68 if hero.crouching else 1.09)
    if shooter and (not patrol.team.has(shooter) or not ready_for_shot(patrol,shooter)):cancel()
    if not shooter and quiet<=.0 and not patrol.leading and patrol.nearest>2.65 and game.immunity<=.0:
        var pick=null
        var score=INF
        for a in patrol.team:
            if not ready_for_shot(patrol,a) or a.elapsed<.29 or a.cooldown>.0:continue
            var dist=goal.distance_to(a.body.position)+(5. if a.id==previous_id else .0)
            if dist>=score:continue
            if not safe_line(patrol,a,a.person.shoulder(false),goal):continue
            pick=a
            score=dist
        if pick:
            shooter=pick
            target=goal
            source=pick.body.global_position
            windup=1.53-.065*game.stars
            warning=windup
            warnings+=1
            world.sound.at("kit_lock",source+UP,.46,1.02,56.)
    for a in patrol.team:
        a.cooldown=maxf(.0,a.cooldown-dt)
        present(patrol,a,target if a==shooter else goal,dt)
    if not shooter:return
    # Commit before launch. The pulse never follows a moving player.
    if warning>.42:target=goal
    var muzzle=shooter.projector.to_global(PORT)
    if patrol.leading or not safe_line(patrol,shooter,shooter.person.shoulder(false),goal) or (shooter.lift>.92 and not safe_line(patrol,shooter,muzzle,target)):
        cancel()
        return
    source=shooter.body.global_position
    warning=maxf(.0,warning-dt)
    if warning<=.0:
        var dir=muzzle.direction_to(target)
        var node=world.armory.fx.pulse(muzzle,dir)
        bolts.append({"node":node,"v":dir*23.,"time":1.34,"from":source,"strength":6.+2.*game.stars})
        launches+=1
        previous_id=shooter.id
        shooter.cooldown=3.55-.115*game.stars
        shooter.recoil=1.
        shooter=null
        quiet=2.78-.115*game.stars
        world.sound.at("kit_pulse",muzzle,.78,1.02,74.)

func advance(patrol,dt:float):
    var world=patrol.world
    var game=patrol.game
    for i in range(bolts.size()-1,-1,-1):
        var b=bolts[i]
        var at=b.node.global_position
        var end=at+b.v*dt
        b.time-=dt
        # Sweep against the actual player shape, including the car hull,
        # with the same occluders as the firing line.
        var query=PhysicsRayQueryParameters3D.create(at,end,1|4|16)
        query.hit_from_inside=true
        var hit=patrol.get_world_3d().direct_space_state.intersect_ray(query)
        if not hit and b.time>.0:
            b.node.global_position=end
            continue
        # Remove before damage. A fatal hit resets the rest of this volley.
        b.node.queue_free()
        bolts.remove_at(i)
        if hit:
            if hit.collider==patrol.hero:
                var hp=game.hp
                if patrol.hero.mode==2 and patrol.hero.vehicle:
                    var car=patrol.hero.vehicle
                    car.integrity=maxf(.0,car.integrity-b.strength*.65)
                    car.dent(hit.position,hit.normal,3.4)
                    game.damage(b.strength*.32,"巡警脉冲")
                else:game.damage(b.strength,"巡警脉冲")
                if game.hp<hp:
                    strikes+=1
                    source=b.from
                    recent=.58
                    world.sound.emit("kit_thud",.46,.79)
                    world.journey.pending_save=.4
            else:blocked+=1
            world.armory.fx.pulse_hit(hit.position,-b.v.normalized())
        else:dodges+=1
        if game.timer>.0:return

func inspect()->Dictionary:
    return {"warnings":warnings,"patrol_aim":shooter!=null,"patrol_shots":launches,
        "patrol_hits":strikes,"pulse_blocked":blocked,"pulse_interrupts":interrupted,
        "pulse_misses":dodges,"pulses":bolts.size(),"windup":progress()}
