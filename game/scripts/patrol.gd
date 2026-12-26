extends Node3D
## Four persistent officers leave a fixed station. Transit, local foot
## pursuit and a shared radio report have independent lifetimes.
const Shapes=preload("res://scripts/objects.gd")
const Person=preload("res://scripts/person.gd")
const Vehicle=preload("res://scripts/vehicle.gd")
const Art=preload("res://scripts/kit_art.gd")
# Jacket width and chest depth in the four fitted rest poses.
const RADIO_FIT={"cheng":Vector2(1.,.177),"you":Vector2(.95,.184),"lu":Vector2(.84,.148),"lin":Vector2(1.08,.200)}
var world
var hero
var game
var team=[]
var mapped:Vector2i=Vector2i(2000,2000)
var grid=AStarGrid2D.new()
var patrol_time:=.0
const FIRST_CALL=3.6
const SUPPORT_CALL=13.
const WARNING=.92
const HOLD=3.55
const RETRY=2.2
var station=preload("res://scripts/patrol_station.gd").new()
var transit=preload("res://scripts/patrol_transit.gd").new()
var pool=[]
var dispatch_in:=.0
var issued:=0
var cooldown:=.0
var contact_time:=.0
var contact_owner=null
var report_time:=.0
var departures=[]
var max_step:=.0
var contact_breaks:=0
var leading=null
var escort=null
var detours:=0
var pinch:=.0
var nearest:=1000.
var route_total:=0
var active:=false
var rest:=.0
var search=preload("res://scripts/patrol_search.gd").new()
var needs_pose:=false
var pulse=preload("res://scripts/patrol_pulse.gd").new()

class Steward:
    var body:CharacterBody3D
    var person
    var projector
    var lift:=.0
    var recoil:=.0
    var cooldown:=.0
    var gesture=preload("res://scripts/patrol_gesture.gd").new()
    var bypass:=Vector3.INF
    var bypass_time:=.0
    var planted:=false
    var hat:MeshInstance3D
    var radio:MeshInstance3D
    var shadow:MeshInstance3D
    var ride
    var jogging:=.0
    var pace:=5.21
    var on_bike:=false
    var plan:=.0
    var reached:=.0
    var lag:=.0
    var elapsed:=.0
    var id=0
    var track=PackedVector2Array()
    var heading:=.0
    var down=null
    var stagger:=.0
    var kick:=Vector3.ZERO
    var bumped:=.0
    var previous:=Vector3.ZERO
    var home:=Vector3.ZERO
    var sent_from:=Vector3.ZERO
    var destination:=Vector3.ZERO
    var gate:=false
    var arrival:=.0
    var arrived:=false
    var returning:=false
    var forced_off:=false
    var flash=[]
    var way=PackedVector2Array()
    var remaining=PackedFloat32Array()
    var cursor:=0
    var walked=PackedVector2Array()
    var ridden=PackedVector2Array()
    var to_go:=.0
    var last_way:=INF
    var stuck:=.0
    var side_step:=.0
    var pass_side:=1.
    var replan:=.0
    var clearing:=.0
    var boarding:=.0
    var step_vector:=Vector3.ZERO
    var exit_dir=Vector3.ZERO
    var recover_in:=.0

func setup(root,manager):
    world=root
    game=manager
    # Resolve contact after the held item has posed the player's arms.
    process_physics_priority=24
    hero=world.player
    grid.cell_size=Vector2.ONE
    grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
    grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
    grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
    grid.jumping_enabled=true
    add_child(station)
    station.setup(world)
    transit.routes.prepare()
    Art.load_library()
    for i in station.BAYS:
        var a=officer(i)
        pool.append(a)
        transit.stand_by(a)
        dress(a)

# Only called on loading a world or behind the recovery fade.
func reset():
    close_case()
    for a in pool:
        transit.stand_by(a)
        dress(a)
    departures.clear()
    max_step=.0
    contact_breaks=0

func close_case():
    needs_pose=false
    pulse.reset()
    search.reset()
    for a in team:transit.recall(a)
    team.clear()
    active=false
    patrol_time=.0
    report_time=.0
    dispatch_in=FIRST_CALL
    issued=0
    leading=null
    escort=null
    contact_owner=null
    contact_time=.0
    pinch=.0
    cooldown=.0
    detours=0
    nearest=1000.
    rest=.0

func request(previous_stars:int):
    if previous_stars<=0:
        close_case()
        departures.clear()
        max_step=.0
        contact_breaks=0
    elif issued>0 and desired_count()>maxi(1,previous_stars-1):
        dispatch_in=maxf(dispatch_in,SUPPORT_CALL)
    search.report(hero.global_position)
    report_time=patrol_time

func desired_count()->int:
    return clampi(game.stars-1,1,station.BAYS) if game.stars else 0

func on_duty()->int:
    var count=0
    for a in team:
        if not a.down:count+=1
    return count

func dispatch(dt:float):
    if issued>=desired_count() or hero.street.active:return
    dispatch_in=maxf(.0,dispatch_in-dt)
    if dispatch_in>.0:return
    for a in pool:
        if a.returning or team.has(a) or a.body.position.distance_to(a.home)>.16:continue
        transit.send(a,search.clue)
        team.append(a)
        issued+=1
        departures.append([a.id,patrol_time,a.sent_from.x,a.sent_from.z])
        dispatch_in=SUPPORT_CALL
        return

func officer_down(a):
    if a.on_bike:transit.park(self,a,true)
    a.clearing=.0
    if pulse.shooter==a:pulse.cancel()
    if contact_owner==a:interrupt_contact()
    if leading==a:leading=null
    if escort==a:escort=null
    dispatch_in=maxf(dispatch_in,SUPPORT_CALL)

func rebuild(loc:Vector3):
    var c=Vector2i(roundi(loc.x),roundi(loc.z))
    if c.distance_squared_to(mapped)<361:return
    mapped=c
    grid.region=Rect2i(c-Vector2i(52,52),Vector2i(105,105))
    grid.update()
    var image=world.nav.passable
    for x in range(c.x-52,c.x+53):
        for z in range(c.y-52,c.y+53):
            if x< -544 or z< -544 or x>=544 or z>=544 or image.get_pixel(x+544,z+544).r<.5:
                grid.set_point_solid(Vector2i(x,z),true)

func ground(test:Vector3)->Vector3:
    var cast=PhysicsRayQueryParameters3D.create(test+Vector3.UP*1.07,test-Vector3.UP*3.61,1,[hero.get_rid()])
    var result=get_world_3d().direct_space_state.intersect_ray(cast)
    if result.is_empty() or result.normal.y<.82:return Vector3.INF
    if not hero._can_fit(result.position+Vector3.UP*.025,false,0.):return Vector3.INF
    return result.position+Vector3.UP*.012

func officer(i:int):
    var a=Steward.new()
    a.id=i
    a.home=station.berth(i)
    a.body=CharacterBody3D.new()
    a.body.collision_layer=0
    a.body.collision_mask=1|4|8
    a.body.floor_snap_length=.38
    a.body.floor_max_angle=deg_to_rad(49.)
    a.body.position=a.home
    a.body.add_collision_exception_with(hero)
    var col=CollisionShape3D.new()
    col.shape=CapsuleShape3D.new()
    col.shape.height=1.752
    col.shape.radius=.291
    col.position.y=.879
    a.body.add_child(col)
    add_child(a.body)
    a.person=Person.new()
    a.body.add_child(a.person)
    a.person.wear(["cheng","you","lu","lin"][a.id%4],a.id*7+5)
    a.gesture.fit(a.person)
    a.person.figure.set_instance_shader_parameter("shirt",Color("183f54"))
    a.person.figure.set_instance_shader_parameter("trousers",Color("20344a"))
    a.person.figure.set_instance_shader_parameter("hair",Color("2b2321"))
    Art.uniform(a.person)
    a.hat=Art.attach(a.person,"patrol_cap")
    a.radio=Art.attach(a.person,"duty_radio")
    a.shadow=Shapes.drop_shadow(a.body,1.23,1.21,.64)
    a.ride=Vehicle.new()
    a.body.add_child(a.ride)
    a.ride.assemble(1,"scooter_cream",false)
    a.ride.source_id="duty-%d"%i
    a.ride.registration="南风 0%d"%(i+1)
    a.flash=station.livery(a.ride,i)
    pulse.attach(a)
    return a

func valid_near(id:Vector2i)->Vector2i:
    if grid.is_in_boundsv(id) and not grid.is_point_solid(id):return id
    for dst in [1.,2.,3.2,4.2]:
        for s in 8:
            var v=id+Vector2i((Vector2.from_angle(PI*s*.25)*dst).round())
            if grid.is_in_boundsv(v) and not grid.is_point_solid(v):return v
    return id

func floor_vector(a,b)->Vector3:
    return Vector3(b.x-a.x,.0,b.z-a.z)

# A low case or a bench can be invisible both to the metre grid and to a
# chest-height sight ray. Check foot clearance separately from visibility.
func foot_path(start:Vector3,end:Vector3)->bool:
    var lift=Vector3.UP*.225
    var side=floor_vector(start,end).normalized().cross(Vector3.UP)*.288
    for offset in [lift,lift+side,lift-side]:
        if not game.clear_line(start+offset,end+offset,1|4|8):return false
    return true

func bypass_direction(a,here:Vector3,goal:Vector3,dt:float,intent:Vector3)->Vector3:
    a.bypass_time-=dt
    if a.bypass.is_finite():
        var way=floor_vector(here,a.bypass)
        if a.bypass_time>.0 and way.length()>.21 and not foot_path(here,goal):
            return way.normalized()
        a.bypass=Vector3.INF
    if a.bypass_time>.0 or foot_path(here,goal):return intent
    a.bypass_time=.21
    var forward=floor_vector(here,goal).normalized()
    var across=forward.cross(Vector3.UP)
    var best=INF
    # Hold one side until clear. A left/right decision on every tick
    # makes the body pivot back and forth against a symmetrical obstacle.
    for width in [1.05,1.65,2.26]:
        for side in [1.,-1.]:
            for t in [.58,.40,.19,.0]:
                var p=here.lerp(goal,t)+across*width*side
                var cost=p.distance_to(here)+p.distance_to(goal)
                if cost>=best or not foot_path(here,p) or not foot_path(p,goal):continue
                if not hero._can_fit(p,false,a.heading):continue
                best=cost
                a.bypass=p
        if a.bypass.is_finite():break
    # Very close to opposite faces of a wide bench, neither corner
    # sees both endpoints. Go to the near corner and replan from there.
    if not a.bypass.is_finite() and here.distance_squared_to(goal)<10.:
        for width in [1.06,1.68,2.31]:
            for side in [1.,-1.]:
                var first=here+across*width*side
                var second=goal+across*width*side
                if not foot_path(here,first) or not foot_path(first,second) or not foot_path(second,goal):continue
                if not hero._can_fit(first,false,a.heading) or not hero._can_fit(second,false,a.heading):continue
                a.bypass=first
                break
            if a.bypass.is_finite():break
    if not a.bypass.is_finite():return intent
    detours+=1
    a.bypass_time=1.1
    return floor_vector(here,a.bypass).normalized()

func tick_agent(a,dt:float,loc:Vector3)->float:
    a.elapsed+=dt
    a.plan-=dt
    a.stagger=maxf(.0,a.stagger-dt)
    a.bumped=maxf(.0,a.bumped-dt)
    var here=a.body.position
    var dist=here.distance_to(loc)
    var goal=loc+Vector3(hero.velocity.x,0,hero.velocity.z)*(.25 if search.sighted and dist>5.1 else .0)
    var waiting=game.response.at_scene(hero)
    var avoiding=search.sighted and hero.mode in [1,2] and absf(hero.ground_speed)>1.16
    var lanes=hero.right(hero.heading)
    var side=lanes.dot(here-loc)
    var away=signf(side) if absf(side)>.13 else (-1. if a.id%2 else 1.)
    var clearance=3.47 if hero.mode==2 else 2.42
    if avoiding:
        goal=loc+lanes*away*clearance-hero.forward(hero.heading)*1.36
        if dist<13. and absf(side)<clearance:
            goal=here+lanes*away*(clearance-absf(side)+1.47)
            a.track.clear()
    var direct=floor_vector(here,goal)
    var intent=direct.normalized()
    if a.plan<=.0:
        a.plan=.47+.127*cos(a.id*5.)
        a.track.clear()
        if not avoiding and dist>3.8 and dist<44. and absf(loc.y)<.48 and absf(here.y)<.51 and not game.clear_line(here+Vector3.UP,loc+Vector3.UP):
            rebuild(loc)
            var pt=valid_near(Vector2i(roundi(here.x),roundi(here.z)))
            var end=valid_near(Vector2i(roundi(loc.x),roundi(loc.z)))
            if grid.is_in_boundsv(pt) and grid.is_in_boundsv(end):
                a.track=grid.get_point_path(pt,end,true)
                route_total+=1
    while not a.track.is_empty():
        var node=a.track[0]
        var next=Vector3(node.x-here.x,.0,node.y-here.z)
        if next.length()<.92:a.track.remove_at(0)
        else:
            intent=next.normalized()
            break
    for b in team:
        if b==a:continue
        var dif=floor_vector(b.body.position,here)
        if dif.length_squared()<1.72:intent+=dif.normalized()*(1.-smoothstep(.35,1.27,dif.length()))*1.05
    # A witness or the person on the ground also occupies space.
    for other in world.people.live:
        if not other.actor or other.claimed or absf(here.y-other.actor.position.y)>1.51:continue
        var delta=floor_vector(other.actor.position,here)
        if delta.length_squared()>8.:continue
        if other.down:delta-=other.down.closest_offset(delta)
        var margin=1.56 if other.down else .808
        if delta.length_squared()<pow(margin+.71,2.):
            intent+=delta.normalized()*(1.-smoothstep(margin-.16,margin+.71,delta.length()))*1.97
    if not avoiding and hero.mode==0 and dist<5.3 and absf(loc.y-here.y)<.25 and not a.down:
        intent=bypass_direction(a,here,loc,dt,intent)
    else:
        a.bypass=Vector3.INF
        a.bypass_time=.0
    if a.lag>.41 and dist>1.52 and not a.bypass.is_finite():
        intent=intent.rotated(Vector3.UP,(1. if a.id%2 else -1.)*1.14)
        if a.lag>1.25:a.lag=.0
    var attending=a==escort and not waiting and not avoiding and not a.bypass.is_finite()
    if attending and dist<1.88:intent=direct.normalized()
    if not a.down and intent.length_squared()>.0001:
        var turn=4.2 if a.planted else 9.4
        a.heading=rotate_toward(a.heading,atan2(intent.x,intent.z),dt*turn)
    a.body.rotation.y=a.heading
    var stop=1.89 if hero.mode==2 else (.785 if hero.mode==1 else a.gesture.standoff)
    if escort and not attending and not avoiding:stop+=.97
    if waiting:stop=2.48
    if a.planted and (dist>stop+.21 or avoiding or a.bypass.is_finite()):a.planted=false
    if not avoiding and dist<stop+.046 and not a.bypass.is_finite():a.planted=true
    var speed=minf(a.pace,maxf(.0,dist-stop)*4.94)
    if a.planted:speed=.0
    if attending and a.planted and hero.mode==0 and dist<stop-.055:
        speed=-minf(1.92,(stop-.055-dist)*8.)
    if a.bypass.is_finite():
        speed=clampf(speed,1.53,3.86)*clampf(hero.forward(a.heading).dot(intent),.21,1.)
    if a==pulse.shooter and not avoiding:speed=minf(speed,.74)
    if a.down or a.stagger>.0 or rest>.0 or hero.street.active:speed=.0
    a.jogging=move_toward(a.jogging,speed,dt*(13.2 if a.jogging<speed else 25.8))
    var velocity=hero.forward(a.heading)*a.jogging+a.kick
    velocity.y=-.27 if a.body.is_on_floor() else a.body.velocity.y-20.*dt
    a.kick=a.kick.move_toward(Vector3.ZERO,dt*12.)
    # Steering a search around the last sighting must not let a runner
    # pass straight through a stationary player hidden by a cloud.
    if not search.sighted and hero.mode==0 and absf(hero.position.y-here.y)<1.34:
        var offset=floor_vector(hero.position,here)
        var gap=offset.length()
        if gap>.001 and gap<1.14:
            var normal=offset/gap
            var closing=-velocity.dot(normal)
            var permitted=maxf(.0,gap-.64)/dt
            if closing>permitted:velocity+=normal*(closing-permitted)
    a.body.velocity=velocity
    a.body.move_and_slide()
    var rate=floor_vector(here,a.body.position).length()/maxf(.001,dt)
    if a.jogging>2. and rate<.89:a.lag+=dt
    elif a.lag<.42:a.lag=.0
    else:a.lag+=dt
    a.person.animate(dt,rate,"talk" if waiting and dist<stop+.77 else "walk")
    if a.down:
        a.down.update(dt,world,a.person,null,true)
    transit.trace(a.walked,a.body.position,.8)
    here=a.body.position
    dist=here.distance_to(loc)
    var reach=2.38 if hero.mode==2 else 1.18
    var touches=absf(side)<(1.44 if hero.mode==2 else .78)
    if search.sighted and dist<reach and not a.down and a.stagger<=0. and rest<=0. and not hero.street.active:
        var impact=absf(hero.ground_speed)
        if touches and impact>4.1 and hero.mode in [1,2] and a.bumped<=.0:
            a.bumped=2.1
            a.stagger=1.47
            a.kick=floor_vector(loc,a.body.position).normalized()*minf(7.,impact*.68)
            game.impact_vehicle(impact,1.)
            game.incident(1,"撞到巡逻队")
        elif impact<(.72 if hero.mode else 1.25) and absf(here.y-loc.y)<.67 and not game.down and search.sees(self,a) and game.clear_line(here+Vector3.UP,loc+Vector3.UP,5):
            if (hero.mode!=0 or foot_path(here,loc)) and hero.forward(a.heading).dot(floor_vector(here,loc).normalized())>.64:
                if not leading or a==escort or (leading!=escort and dist<leading.body.position.distance_to(loc)):leading=a
    return dist

func present_team(dt:float,loc:Vector3,waiting:bool):
    # Give just one officer the stop gesture, keeping the same lead while
    # the player skirts the edge of the arrest radius.
    if leading:escort=leading
    if escort and (not team.has(escort) or escort.down or escort.stagger>.0 or escort.body.position.distance_to(loc)>3.22):
        escort=null
    if search.sighted and not escort and nearest<2.65:
        for a in team:
            if a.on_bike or a.down or a.stagger>.0 or a.clearing>.0 or not search.sees(self,a):continue
            if a.body.position.distance_to(loc)<2.65 and (not escort or a.body.position.distance_to(loc)<escort.body.position.distance_to(loc)):escort=a
    var changing=false
    for a in team:
        if a!=escort and a.gesture.signal_weight>.05:changing=true
    for a in team:
        var stop=search.sighted and a==escort and search.sees(self,a) and cooldown<=.0 and not changing and not waiting and not game.down and not hero.street.active and absf(hero.ground_speed)<3.89
        if stop:
            stop=hero.forward(a.heading).dot(floor_vector(a.body.position,loc).normalized())>.58 and game.clear_line(a.body.position+Vector3.UP,loc+Vector3.UP,5)
        a.gesture.update(a,hero,dt,stop,pinch if a==leading else .0)
        a.gesture.settle(a,dt)
        pulse.follow_hand(a)
        dress(a)

func dress(a):
    var helmet=a.person.rig.get_bone_global_pose(4)
    var model=a.person.model_name
    var brim=maxf(.068,a.person.stature-a.person.joints[4].y-.098)
    if model=="lu":brim+=.007
    a.hat.transform=helmet.translated_local(Vector3(.0,brim,-.010))
    var fit:Vector2=RADIO_FIT[model]
    a.radio.transform=a.person.rig.get_bone_global_pose(2).translated_local(Vector3(-.082*fit.x,.14,fit.y)).scaled_local(Vector3(fit.x,1.,1.))


func interrupt_contact():
    if contact_owner:
        cooldown=RETRY
        contact_breaks+=1
    contact_owner=null
    contact_time=.0
    pinch=.0

func contact(dt:float):
    var free=not leading or game.response.at_scene(hero) or game.down or hero.street.active
    if free or (contact_owner and contact_owner!=leading):
        interrupt_contact()
        return
    if cooldown>.0:return
    contact_owner=leading
    contact_time+=dt
    var voluntary=search.cooperating and search.hands_up>.9
    var delay=.34 if voluntary else WARNING
    var duration=1.15 if voluntary else HOLD
    pinch=clampf((contact_time-delay)/duration,.0,1.)
    if pinch>=.9999:game.recover("caught")

func home_shift(dt:float):
    station.lighting(world.atmosphere.darkness)
    for a in pool:
        var displacement=a.previous.distance_to(a.body.position)
        max_step=maxf(max_step,displacement)
        a.previous=a.body.position
        if team.has(a):continue
        if a.returning:
            if a.down:
                a.recover_in=maxf(.0,a.recover_in-dt)
                a.person.animate(dt,.0)
                if not a.down.update(dt,world,a.person,null,a.recover_in>.0):
                    a.down=null
                    a.person.movement.clear()
            else:transit.drive(self,a,dt)
        elif hero.position.distance_squared_to(a.home)<150.*150.:
            a.person.animate(dt,.0,"scoot")
        else:continue
        dress(a)

func update(dt:float):
    home_shift(dt)
    if game.stars<=0:
        if active or not team.is_empty():close_case()
        return
    var paused=world.screen!="play" or world.course.running
    if paused:return
    patrol_time+=dt
    var loc=hero.global_position
    active=true
    nearest=INF
    leading=null
    rest=maxf(.0,rest-dt)
    cooldown=maxf(.0,cooldown-dt)
    search.observe(self,dt)
    if not game.stars:return
    dispatch(dt)
    var sheltered=hero.water.active or hero.mode==3 or hero.mode==4
    for a in team:
        var gap=a.body.position.distance_to(search.clue)
        if search.sighted or not search.searching():a.reached=.0
        elif gap<1.45 or a.reached>.0:a.reached+=dt
        if a.on_bike:transit.drive(self,a,dt)
        elif a.clearing>.0:transit.step_off(a,dt)
        else:tick_agent(a,dt,loc if search.sighted else search.destination(self,a))
        if not a.down:nearest=minf(nearest,a.body.position.distance_to(loc))
    pulse.step(self,dt,sheltered)
    if game.timer>.0:return
    if sheltered:leading=null
    contact(dt)
    needs_pose=true
    game.sync()

func _physics_process(dt:float):
    if not needs_pose:return
    needs_pose=false
    present_team(dt,hero.global_position,game.response.at_scene(hero))
