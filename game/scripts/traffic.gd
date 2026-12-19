extends Node3D
## Cars follow the right-hand lane of sampled streets. Each vehicle brakes for
## slower road users, pedestrians at the kerb and the player.
const Person=preload("res://scripts/person.gd")
const Vehicle=preload("res://scripts/vehicle.gd")
const Blocks=preload("res://scripts/blocks.gd")
var world
var cars=[]
var buses=[]
var frame=0
var clock:=0.
var quality:=2
var walkers=[]
var rng=RandomNumberGenerator.new()
var parked_count:=0
var player_aboard=null

class Driver:
    var rig
    var claimed:=false
    var occupant
    var skin:=""
    var accent:=0
    var route
    var route_index:int
    var id:int
    var at:=0.
    var pace:=0.
    var speed:=0.
    var delay:=0.
    var target_stop=-1
    var current_stop=-1
    var stopped_here:=-1
    var origin:Vector3
    var head:Vector3
    var braking:=false
    var crowded:=0.
    var wait_timer:=0.
    var offset:=0.
    var interesting:=true
    var stop_in:=0.
    var stop_impact:=.0
    var lane_shift:=.0
    var requested_shift:=.0
    var diverted:=.0
    var tour_wait:=false
    var refuge:=.0
    var passing:=false
    var slip_angle:=.0

func populate(root):
    world=root
    rng.seed=3321
    for spot in world.metadata.rides:
        var v=Vehicle.new()
        v.registration=plate(parked_count+23)
        add_child(v)
        v.position=Blocks.position3(spot)
        v.rotation.y=spot[3]
        var asset=spot[5]
        # Stable across loads. Every stand contains several types of ride.
        if int(spot[4])==1:
            asset=["bike","scooter","bike","scooter_cream","scooter","bike"][parked_count%6]
        v.serial=parked_count
        v.source_id="stand-"+str(parked_count)
        v.assemble(int(spot[4]),asset,false)
        v.park()
        parked_count+=1
        world.rides.append(v)
    for r in world.nav.drives.size():
        var route=world.nav.drives[r]
        var n=[4,3,3,3,3,2,3,2,2][r]
        for i in n:
            var d=Driver.new()
            var bus=r in [6,8]
            d.id=cars.size()
            d.route_index=r
            d.route=route
            # One of the five buses covers the dormitory–east gate branch.
            if r==6 and i==2:
                d.route_index=5
                d.route=world.nav.drives[5]
            d.pace=d.route.rate*rng.randf_range(.89,1.08)
            d.speed=d.pace*.8
            d.at=route.total*fposmod((i+rng.randf_range(.0,.50))/n,1.)
            if bus:
                d.target_stop=(1 if d.route_index==5 else i)%d.route.stops.size()
                d.at=d.route.stops[d.target_stop][0]-18.
            var model=["ev","pearl","black","pearl","coffee"][(r*3+i)%5] if not bus else "shuttle"
            d.skin=Person.STYLES[(d.id*7+2)%Person.STYLES.size()]
            d.accent=(d.id*3+17)%46
            var v=Vehicle.new()
            v.registration=plate(d.id+145)
            v.source_id="road-"+str(d.id)
            v.fleet=true
            d.rig=v
            add_child(v)
            v.assemble(2,model,false)
            if bus and d.route_index==5:v.destination("支线    学生公寓")
            read_transform(d)
            v.reset_physics_interpolation()
            cars.append(d)
            if bus:buses.append(d)
    print("Commuting | ",world.rides.size()," parked, ",cars.size()," drivers incl. ",buses.size()," shuttles")

func plate(index:int)->String:
    return "沙 "+["A","C","E","F","J","K","N"][index%7]+"·%04d"%((index*371+1952)%10000)

func read_transform(d):
    var p=d.route.at(d.at)
    p.y=.046
    var fx:Vector3=d.route.direction(d.at,1.58)
    p+=Vector3(fx.z,0,-fx.x)*d.lane_shift
    d.origin=p
    d.head=fx
    d.rig.position=p
    d.rig.rotation.y=atan2(fx.x,fx.z)+d.slip_angle

func seat(d):
    if not d.occupant:
        d.occupant=Person.new()
        d.rig.add_child(d.occupant)
        d.occupant.wear(d.skin,d.accent)
    var person=d.occupant
    person.transform=Transform3D(Basis.IDENTITY,d.rig.driver_anchor())
    person.seat_mix=1.
    person.fold=0.
    person.movement.clear()
    person.animate(.01,0.,"drive")
    person.reset_physics_interpolation()
    return person

func let_go(d):
    cars.erase(d)
    buses.erase(d)
    d.rig.fleet=false
    d.rig.solid(0)
    d.claimed=false
    d.occupant=null

func update_nearby(d,dist:float,dt:float):
    if d.claimed:return
    var car=d.rig
    if dist<3600.:
        if not d.occupant:seat(d)
        d.occupant.set_detail(0 if dist<225. else (1 if dist<841. else 2))
        var n=1 if dist<196. else 6
        if frame%n==d.id%n:
            d.occupant.wheel_turn=car.steering
            d.occupant.head_yaw=-car.steering*.48
            d.occupant.animate(dt*n,0.,"drive")
            if car.is_bus and dist<144.:car.hold_wheel(d.occupant)
        car.signal_brake(d.braking or d.speed<.14)
    elif dist>5625. and d.occupant:
        d.occupant.queue_free()
        d.occupant=null
        car.signal_brake(false)
    # Keep the chassis collidable around a player on the ground without
    # testing the full route network in the physics broadphase.
    var solid=world.player and world.player.mode!=3 and d!=player_aboard and d.origin.distance_squared_to(world.player.global_position)<512.
    car.solid(4 if solid else 0)

func close_to_road(p:Vector3,min_distance:=2.25)->bool:
    for car in cars:
        if car.origin.distance_squared_to(p)<min_distance*min_distance:return true
    return false

func coming_to(p:Vector3,ahead:=9.)->bool:
    for d in cars:
        var dif=p-d.origin
        if dif.length_squared()>ahead*ahead or d.speed<1.3:continue
        if d.head.dot(dif)>0. and absf(d.head.cross(dif).y)<1.9:return true
    return false

func room_to_yield(d,side:Vector3,offset:float,metres:float)->bool:
    # Test the lateral path as well as the shoulder. A vehicle may not
    # escape a scrape by driving onto a pedestrian or a parked bicycle.
    var length=minf(9.2,maxf(2.9,metres))
    var center=d.origin+side*(offset-d.lane_shift)*.5+d.head*length*.5
    var ext=d.rig.size3()*.5
    var box=BoxShape3D.new()
    box.size=Vector3(ext.x*2.+absf(offset-d.lane_shift)+.22,ext.y*2.-.19,ext.z*2.+length)
    var probe=PhysicsShapeQueryParameters3D.new()
    probe.shape=box
    probe.transform=Transform3D(Basis(Vector3.UP,atan2(d.head.x,d.head.z)),center+Vector3.UP*(ext.y+.19))
    probe.collision_mask=1|4|8
    probe.exclude=[world.player.get_rid(),d.rig.blocker.get_rid()] if d.rig.blocker else [world.player.get_rid()]
    if not get_world_3d().direct_space_state.intersect_shape(probe,1).is_empty():return false
    var target=d.origin+side*(offset-d.lane_shift)
    for person in walkers:
        var gap=person-target
        if absf(gap.y)>2.:continue
        if absf(gap.dot(side))<ext.x+.76 and absf(gap.dot(d.head)-.5*length)<.5*length+ext.z+.94:return false
    return world.nav.valid(target+d.head*length)

func oncoming(d,limit:float,side:Vector3,center:Vector3)->float:
    var player=world.player
    if not player or player.mode!=2 or not player.vehicle or d.delay>.0 or d.claimed:
        d.passing=false
        return limit
    var gap=player.global_position-center
    var ahead=d.head.dot(gap)
    if gap.length_squared()>523. or absf(gap.y)>2.39 or ahead< -6.83:
        d.passing=false
        return limit
    var forward=player.forward(player.heading)
    var alignment=d.head.dot(forward)
    var across=gap.dot(side)
    var other=player.vehicle.size3()*.5
    var margin=other.x*absf(alignment)+other.z*absf(forward.dot(side))+d.rig.size3().x*.5+.57
    if d.passing and (absf(across)>margin+1.42 or alignment>-.39):d.passing=false
    if not d.passing:
        if ahead<4.1 or alignment>-.77 or absf(across)>margin:return limit
        var sign_=signf(across) if absf(across)>.08 else 1.
        var offset=-sign_*minf(1.08 if d.rig.is_bus else 1.39,margin-absf(across)+.17)
        if not room_to_yield(d,side,offset,ahead-4.1):return limit
        d.refuge=offset
        d.passing=true
    if d.passing:
        if absf(d.requested_shift)>.06 and d.requested_shift*d.refuge<.0:return .0
        if absf(d.requested_shift)<absf(d.refuge):d.requested_shift=d.refuge
        return minf(limit,4.2)
    return limit

func braking_limit(d)->float:
    var safe:float=d.pace
    var buffer:float=3.9 if d.rig.is_bus else 3.0
    # Turning speed and right of way on the main road.
    var upcoming:Vector3=d.route.direction(d.at+6.2,2.3)
    safe*=lerpf(.37,1.,smoothstep(.35,.994,d.head.dot(upcoming)))
    var me=d.origin
    var heading=d.head
    if world.tour.active:safe=world.tour.reserve_turn(d,safe)
    elif d.tour_wait:d.tour_wait=false
    if world.player and world.player.mode!=3 and player_aboard!=d:
        var gap=world.player.global_position-me
        if gap.length_squared()<395. and absf(gap.y)<2.6:
            var ahead=gap.dot(heading)
            var lateral=1.93
            var clearance=1.38
            if world.player.mode==2 and world.player.vehicle:
                # A bus turning through the junction occupies nearly six
                # metres across our lane. Project both axes of the hull.
                var ext=world.player.vehicle.size3()*.5
                var along=world.player.forward(world.player.heading)
                var c=absf(heading.dot(along))
                var s=absf(heading.cross(along).y)
                clearance=c*ext.z+s*ext.x+.29
                lateral=s*ext.z+c*ext.x+(1.35 if d.rig.is_bus else 1.21)
            if ahead>0. and absf(heading.cross(gap).y)<lateral:
                var gap_left=maxf(.0,ahead-buffer-clearance)
                safe=minf(safe,minf(gap_left,sqrt(gap_left*10.6)))
                if ahead<maxf(4.87,buffer+clearance):safe=0.
    for other in cars:
        if d==other:continue
        var delta=other.origin-me
        if delta.length_squared()>272.:continue
        var ahead=heading.dot(delta)
        var lane=absf(heading.cross(delta).y)
        if ahead<.02 or lane>2.3:continue
        var relative=heading.dot(other.head)
        if relative<-.56 and lane>1.5:continue
        if relative<.45 and other.id>d.id and other.speed<.9:continue
        var target=maxf(0.,ahead-buffer-(3.1 if other.rig.is_bus else 2.43))
        safe=minf(safe,target)
    d.requested_shift=.0
    if d.interesting:
        # A player can leave a vehicle in a traffic lane. Test the oriented
        # footprint and feed a local lane change into the ordinary steering.
        var side=Vector3(heading.z,.0,-heading.x)
        var center=me-side*d.lane_shift
        var first=INF
        for obstacle in world.rides:
            var v=obstacle.global_position-center
            if v.length_squared()>380. or absf(v.y)>1.8:continue
            var gap=v.dot(heading)
            if gap< -4.97 or gap>first:continue
            var b=obstacle.global_basis
            var extent=obstacle.size3()*.5
            var extra=absf(side.dot(b.x))*extent.x+absf(side.dot(b.z))*extent.z
            var across=v.dot(side)
            var clear=extra+(1.37 if d.rig.is_bus else 1.17)
            if absf(across)>clear:continue
            var t=across-signf(across if absf(across)>.001 else -1.)*(clear+.31)
            var probe=obstacle.global_position+side*(t-across)
            if not world.nav.valid(probe):
                t=across+signf(across if absf(across)>.001 else -1.)*(clear+.32)
                probe=obstacle.global_position+side*(t-across)
                if absf(t)>4. or not world.nav.valid(probe):
                    if gap>=.0:safe=minf(safe,maxf(.0,gap-buffer-1.62))
                    continue
            d.requested_shift=t*(1.-smoothstep(5.65,17.6,gap))*smoothstep(-4.97,-2.85,gap)
            if gap>1. and gap<10.6:safe=minf(safe,3.25)
            first=gap
        safe=oncoming(d,safe,side,center)
        safe=minf(safe,world.furniture.clearance(me,heading,buffer,1.48 if d.rig.is_bus else 1.21))
        for person in walkers:
            var delta=person-me
            if delta.length_squared()>204.:continue
            var ahead=heading.dot(delta)
            if ahead>0. and absf(heading.cross(delta).y)<1.63:
                safe=minf(safe,maxf(0.,ahead-buffer-.79))
    return safe

func _physics_process(dt):
    if not world or world.frozen:return
    clock+=dt
    frame+=1
    var eye=world.camera.global_position
    var dark=world.atmosphere.darkness
    if frame%5==0:
        walkers.clear()
        if world.people:
            for p in world.people.live:
                if p.figure!=null and p.actor:walkers.append(p.actor.position)
    for d in cars:
        var dist=eye.distance_squared_to(d.origin)
        d.interesting=dist<19600.
        d.rig.visible=dist<([162.,245.,385.,620.][quality]**2)
        if d.claimed:continue
        if d.rig.is_bus:
            if d.delay>0.:
                d.delay-=dt
                if d.delay<=0.:
                    d.current_stop=-1
                    d.target_stop=(d.target_stop+1)%d.route.stops.size()
            d.rig.slide_gates(dt,d.delay>.84 and d.speed<.26)
            d.stop_in=fposmod(d.route.stops[d.target_stop][0]-d.at,d.route.total)
        if frame%4==d.id%4:
            d.offset=braking_limit(d)
        var limit=d.offset
        if d.rig.is_bus:
            if d.delay>0:limit=0.
            elif d.stop_in<14.:
                limit=minf(limit,maxf(0.45,d.stop_in*.86))
                if d.stop_in<.17:
                    d.current_stop=d.route.stops[d.target_stop][1]
                    d.stopped_here=d.current_stop
                    d.delay=8.45
                    d.speed=0.
                    limit=0.
        if d.stop_impact>.0:
            limit=.0
            d.stop_impact-=dt
        d.braking=limit<d.speed-.15
        d.speed=move_toward(d.speed,limit,(6.7 if d.braking else 2.46)*dt)
        if limit<.05 and d.speed<.75:d.speed=0.
        if d.speed<.05 and d.delay<=0.:
            d.wait_timer+=dt
            if d.wait_timer>16 and not d.interesting:
                d.at+=10.4
                d.wait_timer=0.
        else:d.wait_timer=0.
        var prior=d.lane_shift
        d.lane_shift=move_toward(d.lane_shift,d.requested_shift,dt*minf(1.91 if d.passing else 2.3,(.316 if d.passing else .46)*d.speed))
        var aim=atan2(d.lane_shift-prior,dt*maxf(1.6,d.speed))
        d.slip_angle=lerpf(d.slip_angle,aim,1.-exp(-dt*6.1))
        d.at=fposmod(d.at+d.speed*dt,d.route.total)
        if d.interesting or frame%3==d.id%3:
            var previous=d.rig.rotation.y
            read_transform(d)
            if d.rig.visible:
                var turn=clampf(angle_difference(previous,d.rig.rotation.y)*6.,-.53,.53)
                d.rig.travel(dt if d.interesting else dt*3.,d.speed,turn,dark,true)
        update_nearby(d,dist,dt)

func nearby_bus(p:Vector3,range_m:=9.):
    var out=null
    var d=range_m
    for bus in buses:
        if bus.claimed or bus.delay<=0.25:continue
        var actual=p.distance_to(bus.origin)
        # A shelter can serve both directions. Distance to the opposite lane is
        # larger than the generic interaction radius on 沙航中路.
        if bus.current_stop>=0:
            var stop=Blocks.position3(world.metadata.stops[bus.current_stop])
            var waiting_here=stop.distance_to(p)
            if waiting_here<5.7 and actual<17.:actual=waiting_here+actual*.16
        if actual<d:
            d=actual
            out=bus
    return out

