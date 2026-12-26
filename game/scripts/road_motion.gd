extends RefCounted
## Wheel contacts are sampled in metres on the actual 3-D collision scene.
## Displacements still go through CharacterBody3D, including airborne motion.
const UP=Vector3.UP
const GRAVITY=9.81
var world
var hero
var air=false
var duration:=.0
var pitch:=.0
var roll:=.0
var grade:=.0
var height:=.0
var start=Vector3.ZERO
var peak:=.0
var flight=Vector3.ZERO
var travel:=.0
var longest:=.0
var last_time:=.0
var launches:=0
var landings:=0
var launch_speed:=.0
var touchdown:=.0
var spring:=.0
var spring_v:=.0
var slip:=.0
var track=null
var stage=-1
var takeoff=-1
var along:=.0
var side:=.0
var front:=.0
var rear:=.0
var supported=false
var run_up=false
var axles=PackedFloat32Array()
var reference=PackedFloat32Array()

func setup(root,player):
    world=root
    hero=player

func reset():
    air=false
    duration=.0
    spring=.0
    spring_v=.0
    pitch=.0
    grade=.0
    roll=.0
    slip=.0
    supported=false
    run_up=false
    stage=-1
    takeoff=-1
    track=null
    reference.clear()
    axles.clear()
    hero.collider.rotation=Vector3.ZERO
    if hero.mount:
        hero.mount.rotation.x=.0
        hero.mount.position.y=.0
    if hero.vehicle and hero.mode!=3:
        var car=hero.vehicle
        car.shadow.visible=true
        for wheel in car.axles:
            wheel.position.y=(.35 if hero.mode==2 else (.272 if car.electric else .331))
            reference.append(wheel.position.y)
            axles.append(.0)

func take_track():
    stage=-1
    track=null
    run_up=false
    var entries=world.metadata.get("jumps",[])
    var p=hero.global_position
    for i in entries.size():
        var row=entries[i]
        var d=(p-Vector3(row[0],row[1],row[2])).rotated(UP,-row[3])
        if absf(d.x)>row[4]*.5+2.99 or d.z < -row[7]-4. or d.z>row[5]+row[8]+4.:continue
        side=d.x
        along=d.z
        track=row
        stage=i
        run_up=along> -3.5 and along<row[5]+1.8 and absf(side)<row[4]*.5+.35
        break

func hint()->String:
    if air and duration>.13:
        return "腾空  %.1f m     ·     %.2f s"%[range_now(),duration]
    if track and along< -2.:
        var best=world.journey.state.air_records.get(mark(stage),.0)
        return str(track[9])+"    ·    SHIFT + W 加速"+("    最远 %.1f m"%best if best>0. else "")
    return ""

func mark(number:int)->String:
    return str(number)+"_"+str(hero.vehicle.source if hero.vehicle else hero.mode)

func range_now()->float:
    var gap=hero.global_position-start
    return Vector2(gap.x,gap.z).length()

func height_at(t:float)->float:
    var n=track[10].size()-1
    var p=clampf(t/track[5]*n,0.,n-.00001)
    var i=floori(p)
    return track[1]+lerpf(track[10][i][1],track[10][i+1][1],p-i)

func read_wheels(dt:float):
    var rig=hero.vehicle
    var frame=hero.global_transform
    var at=frame.origin
    var base=rig.axles[0].position.z
    var space=hero.get_world_3d().direct_space_state
    var front_hits=0
    var rear_hits=0
    var left=.0
    var right=.0
    var dl=0
    var dr=0
    front=.0
    rear=.0
    for i in rig.axles.size():
        var wheel=rig.axles[i].position
        var pos=frame*Vector3(wheel.x,0,wheel.z)
        var ray=PhysicsRayQueryParameters3D.create(pos+UP*1.02,pos-UP*1.17,1,[hero.get_rid()])
        var hit=space.intersect_ray(ray)
        var contact=not hit.is_empty() and hit.normal.y>.69
        var y=hit.position.y-at.y if contact else -.18
        if contact and absf(y-wheel.z*sin(pitch))<.79:
            if wheel.z>.0:
                front+=y
                front_hits+=1
            else:
                rear+=y
                rear_hits+=1
            if wheel.x>.0:
                left+=y
                dl+=1
            elif wheel.x<.0:
                right+=y
                dr+=1
        axles[i]=lerpf(axles[i],clampf(y, -.5,.7),1.-exp(-dt*32.))
    if front_hits:front/=float(front_hits)
    if rear_hits:rear/=float(rear_hits)
    supported=front_hits>0 or rear_hits>0
    height=.0
    grade=.0
    if front_hits and rear_hits:
        grade=atan2(front-rear,2.*base)
        height=(front+rear)*.5
    elif supported:
        grade=pitch
        height=front-base*sin(pitch) if front_hits else rear+base*sin(pitch)
    # Keep the tangent over the last axle length. Past the lip an individual
    # contact ray immediately sees the ground several metres farther below.
    if run_up and along>=-base and along<track[5]+.4:
        var alignment=cos(hero.heading-track[3])
        var ahead=base*alignment
        var t=clampf(along,.0,track[5])
        var slope=atan2(height_at(minf(t+.06,track[5]))-height_at(maxf(t-.06,.0)),
            minf(t+.06,track[5])-maxf(t-.06,.0))
        var limit=atan(tan(slope)*alignment)
        var expected=height_at(t)-at.y
        if absf(expected)<.254 and absf(side)<track[4]*.5-.13 and (absf(ahead)+along>track[5] or absf(grade-limit)>.22):
            grade=limit
            height=expected
            supported=true
    var ground_roll=atan2(left/dl-right/dr,1.67) if dl and dr else .0
    var cornering=clampf(hero.steering*hero.ground_speed*.013,-.069,.069)
    roll=lerpf(roll,clampf(ground_roll+cornering,-.34,.34),1.-exp(-dt*9.))

func begin_air(id:int):
    air=true
    takeoff=id
    duration=.0
    flight=hero.velocity
    start=hero.global_position
    launch_speed=flight.length()
    peak=start.y
    if id>=0:launches+=1

func velocity_step(dt:float,throttle:float,turn:float,brake:bool):
    take_track()
    var f=hero.forward(hero.heading)
    var speed=hero.ground_speed
    var bicycle=hero.mode==1
    if air:
        duration+=dt
        flight.y=maxf(-48.,flight.y-GRAVITY*dt)
        var drag=exp(-dt*(.053 if bicycle else .024))
        flight.x*=drag
        flight.z*=drag
        hero.velocity=flight
        var horiz=Vector2(flight.x,flight.z).length()
        hero.ground_speed=signf(speed)*horiz
        var target=clampf(atan2(flight.y,maxf(horiz,2.))*.65,-.37,.52)
        if flight.y<.0 and hero.global_position.y<1.6:target*=.24
        pitch=lerpf(pitch,target,1.-exp(-dt*2.1))
        roll=move_toward(roll,-turn*(.28 if bicycle else .13),dt*.58)
        hero.vehicle.shadow.visible=false
        return
    read_wheels(dt)
    var damp=1.-exp(-dt*(22. if run_up else 12.))
    pitch=lerpf(pitch,clampf(grade,-.55,.55),damp)
    var is_ground=hero.is_on_floor() or (supported and height> -.17 and height<.19)
    var resist=sin(grade)*GRAVITY
    if brake and is_ground:
        # Static friction holds a parked vehicle until gravity exceeds grip.
        var limit=world.daily.braking(bicycle)*cos(grade)
        hero.ground_speed=move_toward(speed-dt*resist,.0,dt*limit)
    elif not brake and (absf(speed)>.2 or (absf(resist)>.43 and absf(throttle)<.05)):
        if absf(speed)<.03 and absf(resist)>.43 and absf(throttle)<.05:hero.ground_speed=-signf(resist)*.043
        if throttle*speed>0.:resist*=.84
        hero.ground_speed-=dt*resist
    if not is_ground:
        hero.velocity.y-=dt*GRAVITY
        if hero.velocity.y< -1.55:begin_air(-1)
        return
    # Limit lateral grip when turning sharply at speed. Wet roads release
    # earlier. Airborne wheels leave the velocity vector untouched.
    var grip=10.4*world.daily.traction
    if brake:grip*=.52
    var right=hero.right(hero.heading)
    var lateral=hero.velocity.dot(right)
    slip=move_toward(lateral,0.,dt*grip)
    if absf(speed)<3. or world.course.running:slip=.0
    var effective=hero.ground_speed
    if absf(slip)>.16:
        effective=signf(effective)*sqrt(maxf(effective*effective-slip*slip,.0))
        hero.ground_speed*=exp(-dt*minf(.85,absf(slip)*.052))
    hero.velocity=f*effective*cos(grade)+right*slip
    hero.velocity.y=effective*sin(grade)
    if run_up and along>=track[5]-.32 and along<track[5]+.23 and absf(side)<track[4]*.5-.1 and hero.velocity.dot(hero.forward(track[3]))>1.17 and hero.global_position.y>track[1]+track[6]-.53:
        begin_air(stage)
    elif not run_up and absf(grade)<.007:
        hero.velocity.y=-.19
    else:
        hero.velocity.y+=clampf((height+.023)*13.,-1.54,1.72)
    hero.vehicle.shadow.visible=true

func touch(impact:float):
    air=false
    touchdown=impact
    spring_v=-minf(2.1,maxf(.0,impact)*.182)
    if impact>3.:world.life.shake=maxf(world.life.shake,minf(.087,impact*.005))
    if takeoff>=0 and duration>.15:
        travel=range_now()
        longest=maxf(longest,travel)
        last_time=duration
        landings+=1
        var key=mark(takeoff)
        var state=world.journey.state
        var pb=state.air_records.get(key,.0)
        state.jump_count+=1
        if travel>pb:
            state.air_records[key]=travel
            world.journey.pending_save=1.6
        if travel>9.:world.journey.badge("airsport")
        var line="%.1f 米    ·    腾空 %.2f 秒"%[travel,last_time]
        world.announce(("新纪录    " if travel>pb else "落地    ")+line)
    takeoff=-1
    duration=.0

func after(dt:float,impact:float):
    var car=hero.vehicle
    if air:
        peak=maxf(peak,hero.global_position.y)
        if hero.is_on_floor() and (flight.y<=.0 or (duration>.26 and not run_up)):
            touch(impact)
        elif hero.is_on_wall() and absf(hero.velocity.y)<15.:
            flight.x=hero.velocity.x
            flight.z=hero.velocity.z
        elif hero.is_on_ceiling():flight.y=minf(.0,flight.y)
    if hero.mode==2:
        hero.collider.rotation=Vector3(-pitch,0.,roll*.64)
    elif hero.mode==1:hero.space_check.wheels.rotation.x=-pitch
    spring_v+=dt*(-202.*spring-17.4*spring_v)
    spring+=dt*spring_v
    spring=clampf(spring,-.095,.055)
    if track and hero.global_position.y<.183 and not air:hero.mount.position.y=.119-hero.global_position.y
    if air:hero.mount.position.y=.0
    hero.mount.position.y+=spring
    hero.mount.rotation.x=-pitch
    hero.mount.rotation.z=roll if hero.mode==2 else -hero.bank+roll
    if hero.mode==2:
        for i in car.axles.size():
            var tire=car.axles[i]
            var delta=-.058 if air else axles[i]-tire.position.z*sin(pitch)-tire.position.x*sin(roll)+.012-spring
            tire.position.y=reference[i]+clampf(delta,-.091,.083)
    if car.shadow:car.shadow.visible=not air

