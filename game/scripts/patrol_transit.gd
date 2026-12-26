extends RefCounted
## The four officers and their vehicles persist between incidents. Each
## keeps actual wheel and foot tracks to retrace when the radio clears.
const UP=Vector3.UP
const STEP_TIME=.82
var routes=preload("res://scripts/patrol_routes.gd").new()

func xy(p:Vector3)->Vector2:
    return Vector2(p.x,p.z)

func trace(points:PackedVector2Array,p:Vector3,step:=1.):
    var here=xy(p)
    if points.is_empty() or here.distance_squared_to(points[-1])>=step*step:
        # Erase loops around a bench rather than repeating them on return.
        for j in range(points.size()-3,maxi(-1,points.size()-18),-1):
            if j>=0 and here.distance_squared_to(points[j])<step*step:
                points.resize(j+1)
                return
        points.append(here)

func path(a,points:PackedVector2Array):
    a.way=points
    a.cursor=0
    a.remaining=PackedFloat32Array()
    a.remaining.resize(points.size())
    var distance=.0
    for i in range(points.size()-2,-1,-1):
        distance+=points[i].distance_to(points[i+1])
        a.remaining[i]=distance
    a.to_go=distance
    a.lag=.0
    a.stuck=.0
    a.side_step=.0
    a.last_way=INF

func lights(a,seconds:float,active:bool):
    var phase=fposmod(seconds+.41*a.id,1.36)
    for i in 2:
        var on=active and phase>=i*.68 and phase<i*.68+.31
        for bulb in a.flash[i]:bulb.visible=on

func mount(a):
    a.boarding=.0
    a.person.scooter_exit=.0
    a.person.scooter_shift=.0
    a.ride.unpark()
    if a.ride.get_parent()!=a.body:a.ride.reparent(a.body,true)
    a.ride.transform=Transform3D.IDENTITY
    a.on_bike=true
    a.shadow.hide()
    a.planted=false
    a.jogging=.0
    a.body.velocity=Vector3.ZERO
    a.person.movement.clear()
    a.person.manual_grip=Vector2(-1,-1)
    a.person.animate(.016,.0,"scoot")

func stand_by(a,arrived:=false):
    a.returning=false
    a.forced_off=false
    a.down=null
    a.stagger=.0
    a.bumped=.0
    a.kick=Vector3.ZERO
    a.elapsed=.0
    a.plan=.0
    a.reached=.0
    a.track.clear()
    a.walked.clear()
    a.ridden.clear()
    a.replan=.0
    a.clearing=.0
    a.bypass=Vector3.INF
    a.bypass_time=.0
    a.cooldown=.0
    a.projector.hide()
    a.gesture.signal_weight=.0
    a.gesture.hold_weight=.0
    a.gesture.trailing.clear()
    a.lift=.0
    a.recoil=.0
    a.heading=PI
    a.body.rotation.y=PI
    if not arrived:a.body.position=a.home
    a.previous=a.body.position
    mount(a)
    path(a,PackedVector2Array())
    lights(a,.0,false)
    a.ride.park()
    a.body.add_collision_exception_with(a.ride.blocker)
    a.body.reset_physics_interpolation()

func send(a,goal:Vector3):
    a.ride.unpark()
    a.sent_from=a.body.position
    a.destination=goal
    a.ridden=PackedVector2Array([xy(a.body.position)])
    path(a,routes.itinerary(a.home,goal))
    a.cooldown=1.65
    a.replan=1.5
    a.gate=false
    a.arrival=.0
    a.arrived=false

func park(patrol,a,forced:=false):
    # Leave the physical bike in place. Step off under velocity control;
    # only the visual rider changes pose, never their world position.
    a.ride.reparent(patrol,true)
    a.ride.park()
    a.body.add_collision_exception_with(a.ride.blocker)
    a.on_bike=false
    a.shadow.show()
    a.person.movement.clear()
    a.jogging=.0
    a.pace=4.36+.08*a.id
    a.walked=PackedVector2Array([xy(a.body.position)])
    a.cooldown=STEP_TIME+.8
    a.clearing=.0 if forced else STEP_TIME
    a.plan=.0
    a.bypass=Vector3.INF
    a.lag=.0
    var right=patrol.hero.right(a.heading)
    a.exit_dir=right if right.dot(a.destination-a.body.position)>=.0 else -right
    if not patrol.hero._can_fit(a.body.position+a.exit_dir*.82,false,a.heading):a.exit_dir=-a.exit_dir
    a.step_vector=a.exit_dir*.814
    lights(a,.0,false)

func recall(a):
    a.returning=true
    a.lift=.0
    a.projector.hide()
    a.person.manual_grip=Vector2(-1,-1)
    a.gesture.signal_weight=.0
    a.gesture.hold_weight=.0
    a.gesture.trailing.clear()
    a.jogging=.0
    a.clearing=.0
    a.recover_in=5.5 if a.down else .0
    a.kick=Vector3.ZERO
    lights(a,.0,false)
    retreat(a)

func retreat(a):
    var points=a.ridden.duplicate() if a.on_bike else a.walked.duplicate()
    points.reverse()
    if points.is_empty():points.append(xy(a.home if a.on_bike else a.ride.position))
    path(a,points)

func move(a,v:Vector3,dt:float)->float:
    var old=a.body.position
    v.y=-.27 if a.body.is_on_floor() else a.body.velocity.y-20.*dt
    a.body.velocity=v
    a.body.move_and_slide()
    return xy(old).distance_to(xy(a.body.position))/maxf(.001,dt)

func transition(a,dt:float,t:float):
    var pivot=a.ride.position
    var crossing=smoothstep(.13,.96,t)
    var desired=pivot+a.step_vector*crossing
    move(a,((desired-a.body.position).slide(UP)/dt).limit_length(2.42),dt)
    a.person.scooter_side=signf(a.ride.basis.x.dot(a.step_vector))
    a.person.scooter_shift=a.ride.basis.x.dot(a.body.position-pivot)
    a.person.scooter_exit=t
    a.person.animate(dt,.0,"scoot")

func step_off(a,dt:float):
    a.clearing=maxf(.0,a.clearing-dt)
    transition(a,dt,1.-a.clearing/STEP_TIME)
    trace(a.walked,a.body.position,.63)

func align(a,angle:float,dt:float)->bool:
    a.heading=rotate_toward(a.heading,angle,dt*3.2)
    a.body.rotation.y=a.heading
    a.jogging=.0
    a.person.animate(dt,.0,"scoot" if a.on_bike else "walk")
    return absf(angle_difference(a.heading,angle))<.024

func drive(patrol,a,dt:float):
    var here=a.body.position
    var p=xy(here)
    var homeward=a.returning
    var riding=a.on_bike
    if a.boarding>.0:
        a.boarding=maxf(.0,a.boarding-dt)
        transition(a,dt,a.boarding/STEP_TIME)
        if a.boarding<=.0:
            if xy(a.body.position).distance_to(xy(a.ride.position))>.06:
                a.boarding=dt
                return
            mount(a)
            retreat(a)
        return
    if not homeward:
        a.elapsed+=dt
        a.replan-=dt
        if here.z<434. and a.home.z>434.:a.gate=true
        if a.replan<=.0 and a.destination.distance_squared_to(patrol.search.clue)>225.:
            a.replan=1.85
            a.destination=patrol.search.clue
            var newer=routes.itinerary(a.home,a.destination)
            path(a,routes.retarget(a.ridden,newer,patrol,here))
    lights(a,patrol.patrol_time,not homeward)
    var last=a.way.size()-1
    var near=1.25 if riding else .59
    while a.cursor<last and p.distance_squared_to(a.way[a.cursor])<near*near:
        a.cursor+=1
    var goal=a.way[last]
    var gap=p.distance_to(goal)
    a.to_go=a.remaining[a.cursor]+p.distance_to(a.way[a.cursor])
    var visible=not homeward and patrol.search.sees(patrol,a)
    if not homeward and (a.to_go<2.1 or (visible and here.distance_to(patrol.hero.position)<14.8) or a.stuck>3.25):
        if not a.arrived:
            a.arrived=true
            a.arrival=a.elapsed
        a.forced_off=a.stuck>3.25
        park(patrol,a)
        return
    if homeward and a.cursor==last and gap<(.072 if riding else .83):
        var angle=PI if riding else a.ride.rotation.y
        if align(a,angle,dt):
            if riding:stand_by(a,true)
            else:
                a.step_vector=(here-a.ride.position).slide(UP)
                a.boarding=STEP_TIME
        return
    var j=a.cursor
    var ahead=clampf(1.47+a.jogging*.21,1.47,4.6) if riding else 1.16
    while j<last and p.distance_to(a.way[j])<ahead:j+=1
    var aim=a.way[j]
    var desired=(aim-p).normalized()
    var intent=Vector3(desired.x,0,desired.y)
    var speed=15.4 if routes.road(p) else 8.15
    if homeward:speed=11.1 if riding else 2.86
    if here.z>488. or (here.z>421. and here.z<449.):speed=minf(speed,7.2)
    if not homeward and visible:
        speed=minf(speed,sqrt(17.8*maxf(1.,here.distance_to(patrol.hero.position)-14.)))
    # Look ahead through the bend, with enough braking room for a full stop.
    var bend=a.way[mini(j+6,last)]-aim
    if bend.length_squared()>1.:
        var strength=desired.dot(bend.normalized())
        speed=minf(speed,lerpf(3.9,16.4,smoothstep(.19,.97,strength)))
    if a.to_go<12.:speed=minf(speed,sqrt(maxf(.1,15.*a.to_go)))
    if a.cursor==last:speed=minf(speed,gap*4.6)
    var progress=a.to_go<a.last_way-.14
    if progress:a.last_way=a.to_go
    a.stuck=.0 if progress else a.stuck+dt
    if a.stuck>.54:
        # Rejoin the route around a moving obstacle, using the nearest
        # clear forward sample. No catch-up warp, even far from the camera.
        for k in range(mini(last,a.cursor+8),a.cursor,-1):
            var point=Vector3(a.way[k].x,here.y,a.way[k].y)
            if patrol.foot_path(here,point):
                a.cursor=k
                break
    if a.lag>.21 and a.side_step<=.0:
        a.side_step=.74
        a.pass_side*=-1.
    if a.side_step>.0:
        a.side_step-=dt
        intent=intent.rotated(UP,a.pass_side*1.16)
        speed=minf(speed,3.3)
    var angle=atan2(intent.x,intent.z)
    var error=angle_difference(a.heading,angle)
    var turn=4.35 if riding else 7.1
    a.heading=rotate_toward(a.heading,angle,turn*dt)
    a.body.rotation.y=a.heading
    speed*=smoothstep(-.05,.93,cos(error))
    if patrol.rest>.0 or patrol.hero.street.active:speed=.0
    var brake=21. if absf(error)>.86 else 12.3
    a.jogging=move_toward(a.jogging,speed,dt*(6.8 if speed>a.jogging else brake))
    if a.cursor==last:a.jogging=minf(a.jogging,gap*6.2)
    var rate=move(a,patrol.hero.forward(a.heading)*a.jogging,dt)
    a.lag=a.lag+dt if rate<.7 and a.jogging>1. else .0
    if riding:
        a.ride.travel(dt,rate,clampf(error,-.46,.46),patrol.world.atmosphere.darkness)
        a.person.animate(dt,rate,"scoot")
    else:a.person.animate(dt,rate,"walk")
    if not homeward:trace(a.ridden,a.body.position)
