extends RefCounted
## Water is a real locomotion state. Shore checks use the same metre-space
## polyline used to triangulate the lake, independent of the NPC path grid.
const MIRROR=1
const LAKE=2
const NATATORIUM=3
const CENTER=Vector2(0.,-19.78)
const PIERS=[Vector2(-11.,-19.78),Vector2(11.,-19.78)]
const DEPTH=[.0,2.94,5.19,2.136]
const LEVEL=[.0,.085,.066,.08]
const LABELS=['','天空之镜','南湖','游泳馆']
const DRAFT=1.242
var pawn
var world
var active:=false
var zone:=0
var shore:=PackedVector2Array()
var depth:=.0
var vertical:=.0
var buoyancy:=.0
var impulse:=.0
var submerged:=.0
var film_depth:=.0
var cycle:=.0
var since_wave:=.0
var previous_stroke:=.0
var rim:=.0
var exit_time:=.0
var exit_start:=Vector3.ZERO
var exit_end:=Vector3.ZERO
var refuge:=Vector3.ZERO
var heading:=PI
var strokes:=0
var nearby:=false
var lap:=0
var end_side:=1.
var seconds:=.0
var last_time:=.0
var sprint_armed:=false
var lap_best:=.0

func initialize(hero,root):
    pawn=hero
    world=root
    for p in world.metadata.lake:shore.append(Vector2(p[0],p[1]))

func covered(p:Vector2)->bool:
    return absf(p.y+19.78)<1.524 or p.distance_squared_to(CENTER)<18.06

func basin(p:Vector3,under:=false)->int:
    if p.x>268. and p.x<293. and p.z>369.5 and p.z<382.0:return NATATORIUM
    if absf(p.x)<16. and p.z> -74.5 and p.z<40.5:
        if not under and covered(Vector2(p.x,p.z)):return 0
        return MIRROR
    if p.x> -15 and p.x<61 and p.z>76. and p.z<145.:
        if Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),shore):return LAKE
    return 0

func valid(p:Vector3,under:bool,radius:=.0)->bool:
    if basin(p,under)!=zone:return false
    if zone==NATATORIUM and (absf(p.x-280.5)>12.5-radius*.5 or absf(p.z-375.75)>6.25-radius*.7):return false
    if zone==MIRROR:
        var here=Vector2(p.x,p.z)
        for c in PIERS:
            if c.distance_squared_to(here)<pow(.44+radius,2):return false
    return true

func dry_at(p:Vector3):
    if active or p.y>.6:return
    if basin(p)==0:
        if p.distance_squared_to(refuge)>.46 and pawn._can_fit(p,false,pawn.heading):
            refuge=p+Vector3.UP*.095
            heading=pawn.heading

func reset():
    if active:
        active=false
        pawn.collision_mask=5
        pawn.cast_shadow.visible=true
        if pawn.figure.backpack:pawn.figure.backpack.visible=true
        pawn.mount.position=Vector3.ZERO
        pawn.mount.rotation=Vector3.ZERO
        pawn.figure.movement.submersion=0.
        pawn.cam.near=.093
    depth=.0
    vertical=.0
    buoyancy=.0
    impulse=.0
    submerged=.0
    film_depth=.0
    exit_time=.0
    rim=.0
    cycle=.0
    since_wave=.0
    zone=0
    lap=0
    sprint_armed=false

func maybe_enter(impact:float)->bool:
    if pawn.global_position.y>.21 or pawn.velocity.y>.075:return false
    var id=basin(pawn.global_position)
    if id==0:return false
    active=true
    zone=id
    pawn.collision_mask=0
    pawn.crouching=false
    pawn._shape()
    pawn.collision_mask=0
    pawn.dancing=false
    pawn.mount.rotation=Vector3.ZERO
    pawn.mount.position=Vector3.ZERO
    pawn.figure.carrying=""
    pawn.figure.backpack.visible=false
    pawn.gesture_time=0.
    pawn.cast_shadow.visible=false
    pawn.cam.near=.054
    if world.course.running:world.course.cancel(false)
    var pos=pawn.global_position
    if zone==NATATORIUM and (refuge.distance_to(pos)>47. or basin(refuge)!=0):refuge=Vector3(265.9,.214,375.75)
    if refuge.is_zero_approx() or refuge.distance_to(pos)>35. or basin(refuge)!=0:
        refuge=world.journey.landing(world.nav.safe_point(pos,36.))
    if basin(refuge)!=0:
        refuge=Vector3(-4.,.25,44.) if zone==MIRROR else Vector3(-9.,.25,148.)
    var v=Vector2(pawn.velocity.x,pawn.velocity.z).limit_length(4.8)
    pawn.velocity=Vector3(v.x,.0,v.y)
    pawn.ground_speed=v.length()
    buoyancy=clampf(pos.y+DRAFT-LEVEL[zone],1.18,1.52)
    impulse=-clampf(impact+.5,1.7,9.6)
    since_wave=0.
    world.tide.splash(pos,clampf(.58+impact*.1,.75,1.88))
    var seen=world.journey.state.swum
    if not seen.has(str(zone)):
        seen[str(zone)]=world.climate.day
        world.announce(LABELS[zone]+"    ·    Q 下潜    E 上浮    向岸边游即可上岸")
        if seen.has("1") and seen.has("2"):world.journey.badge("tidal")
        world.journey.pending_save=2.6
    return true

func leave_here():
    if not active:return
    var place=refuge
    var old_heading=heading
    reset()
    pawn.teleport(place,old_heading)
    world.announce("回到下水处")

func climb(intent:Vector3)->bool:
    if depth>.50 or cycle<.23 or exit_time>0. or lap>0:return false
    var p=pawn.global_position
    for angle in [.0,.44,-.44,.83,-.83,1.31,-1.31]:
        var along=intent.rotated(Vector3.UP,angle)
        for length in [.87,1.29,1.78,2.21]:
            var dry=p+along*length
            dry.y=.211
            if zone==NATATORIUM:
                if absf(dry.z-375.75)<6.82 and absf(dry.x-280.5)<13.25:continue
            if basin(dry)!=0 or not pawn._can_fit(dry,false,pawn.heading):continue
            # The sloping lake edge sometimes ends next to a planter. Reject
            # positions without walkable support before committing the exit.
            var q=PhysicsRayQueryParameters3D.create(dry+Vector3.UP*.46,dry-Vector3.UP*.49,1,[pawn.get_rid()])
            var hit=pawn.get_world_3d().direct_space_state.intersect_ray(q)
            if hit.is_empty() or hit.normal.y<.81:continue
            dry.y=maxf(.122,hit.position.y+.021)
            exit_time=.0001
            exit_start=p
            exit_end=dry
            pawn.velocity=Vector3.ZERO
            world.tide.splash(p,.62)
            return true
    return false

func climb_update(dt:float):
    exit_time+=dt
    var u=clampf(exit_time/.539,0.,1.)
    var pos=exit_start.lerp(exit_end,smoothstep(.08,1.,u))
    pos.y=lerpf(exit_start.y,exit_end.y,smoothstep(0.,.7,u))+.314*sin(PI*u)
    pawn.global_position=pos
    pawn.figure.movement.submersion=.0
    pawn.figure.animate(dt,.0,"jump" if u<.71 else "walk")
    pawn.jump_pending=false
    if u>=1.:
        reset()
        pawn.ground_speed=.0
        pawn.velocity=Vector3.ZERO
        refuge=exit_end+Vector3.UP*.074
        world.journey.last_position=refuge

func update(dt:float,input:Vector2,boost:bool):
    cycle+=dt
    since_wave+=dt
    rim=maxf(.0,rim-dt)
    if exit_time>0.:
        climb_update(dt)
        return
    if zone==NATATORIUM and lap>0:track_lap(dt)
    var intent:Vector3=pawn.right(pawn.view_yaw)*input.x+pawn.forward(pawn.view_yaw)*input.y
    var lift=Input.get_axis("ascend","descend")
    var jump=pawn.jump_pending
    pawn.jump_pending=false
    var vel:Vector3=pawn.velocity
    var target=intent*(3.72 if boost else 2.05)
    if Input.is_action_pressed("stroll"):target=intent*.82
    var a=1.-exp(-dt*(3.86 if input.length()>.1 else 2.95))
    vel=vel.lerp(target,a)
    vel.y=0.
    if intent.length_squared()>.03:
        pawn.heading=lerp_angle(pawn.heading,atan2(intent.x,intent.z),1.-exp(-dt*6.4))
    pawn.rotation.y=pawn.heading
    var p=pawn.global_position
    var under_deck=zone==MIRROR and covered(Vector2(p.x,p.z))
    if Input.is_action_pressed("jump") or jump:lift=-1.
    if rim>.01 and lift<.05:lift=-1.
    if jump and depth<.33 and not under_deck and since_wave>.68:
        # A short dolphin kick. Carry the current horizontal momentum.
        impulse=6.3
        vel+=pawn.forward(pawn.heading)*1.31
        world.tide.splash(p,.91)
        since_wave=0.
    vertical=move_toward(vertical,lift*(2.67 if boost else 1.86),dt*(10.98 if lift!=0. else 7.96))
    depth=clampf(depth+vertical*dt,1.11 if under_deck else .0,DEPTH[zone])
    if depth<.01 and vertical<0.:
        if vertical< -1.8 and since_wave>.79:
            impulse=2.49
            world.tide.splash(p,.83)
            since_wave=.0
        vertical=.0
    if depth>=DEPTH[zone] or (under_deck and depth<=1.11):vertical=maxf(.0,vertical) if under_deck and depth<1.12 else minf(.0,vertical)
    if depth<.235 and lift==.0 and not under_deck:depth=move_toward(depth,.0,dt*.64)
    var next=p+vel*dt
    var permit_deck=depth>1.08
    if not valid(next,permit_deck,.357):
        if vel.length()>.26 and intent.length()>.2 and basin(next)==0 and not under_deck:
            if lift<.05 and climb(vel.normalized()):return
            rim=.193
        var px=p+Vector3.RIGHT*vel.x*dt
        var pz=p+Vector3.BACK*vel.z*dt
        if valid(px,permit_deck,.357):next=px
        elif valid(pz,permit_deck,.357):next=pz
        else:
            vel=Vector3.ZERO
            next=p
    if intent.length_squared()>.05 and depth<.34 and lift<=.0:
        var ahead=next+intent.normalized()*(.81 if zone==NATATORIUM else .27)
        if basin(ahead)==0 and climb(intent.normalized()):return
    impulse-=dt*(buoyancy*48.+impulse*7.42)
    buoyancy+=impulse*dt
    var bob=(sin(cycle*3.71)*.027+.012*cos(cycle*5.96))*(1.-smoothstep(.0,.44,depth))
    next.y=LEVEL[zone]-DRAFT-depth+buoyancy+bob
    pawn.velocity=vel
    pawn.ground_speed=vel.length()
    pawn.global_position=next
    pawn.figure.movement.submersion=smoothstep(.06,.76,depth)
    pawn.figure.animate(dt,vel.length(),"swim")
    var stroke=pawn.figure.movement.stroke
    if stroke<previous_stroke and vel.length()>.63:
        strokes+=1
        world.tide.stroke(next,depth,vel.length())
    previous_stroke=stroke
    submerged=lerpf(submerged,smoothstep(.16,.87,depth),1.-exp(-dt*8.7))
    world.tide.sample_swimmer(dt,next,depth)

func camera_point(eye:Vector3,pivot:Vector3,first_person:bool,photo:bool)->Vector3:
    var surface=LEVEL[zone]
    if first_person and not photo:
        var pos=pawn.global_position+pawn.forward(pawn.view_yaw)*(.24+.29*smoothstep(.06,1.6,pawn.ground_speed))
        eye=pos+Vector3.UP*(DRAFT+.245)
    if not photo:
        var sub=pawn.global_position.y+DRAFT+.31
        if not first_person:sub+=clampf(-sin(pawn.view_pitch)*1.52,-.61,.49)
        eye.y=lerpf(maxf(eye.y,surface+.27),minf(sub,surface-.13),submerged)
    eye.y=maxf(eye.y,-2.92 if zone==NATATORIUM else (-4.29 if zone==1 else -6.46))
    if eye.y<surface+.12 and not valid(eye,true,.19):
        var start=pawn.global_position+Vector3.UP*(DRAFT+.17)
        var low=.0
        var high=1.
        for i in 7:
            var f=(low+high)*.5
            if valid(start.lerp(eye,f),true,.21):low=f
            else:high=f
        eye=start.lerp(eye,maxf(.0,low-.05))
    if zone==MIRROR and covered(Vector2(eye.x,eye.z)) and eye.y<surface+.164:
        eye.y=minf(eye.y,-.48)
    return eye


func toggle_lap():
    if zone!=NATATORIUM or exit_time>0.:return
    if lap>0:
        lap=0
        sprint_armed=false
        world.announce("已离开计时   ·   自由游")
        return
    lap=1
    seconds=.0
    end_side=1. if pawn.position.x<280.5 else -1.
    sprint_armed=true
    var lane=clampi(roundi((pawn.position.z-375.75)/2.5),-2,2)
    pawn.position=Vector3(280.5-end_side*12.075,LEVEL[3]-DRAFT,375.75+lane*2.5)
    pawn.velocity=Vector3.ZERO
    pawn.heading=end_side*PI*.5
    pawn.view_yaw=pawn.heading
    pawn.view_pitch=-.139
    buoyancy=.0
    impulse=.0
    depth=.0
    vertical=.0
    pawn.reset_physics_interpolation()
    pawn.update_camera(.01,true)
    world.sound.emit("ding",.26,1.32)
    world.announce("50 m 往返   ·   按 W 开始，触壁自动转身")

func track_lap(dt:float):
    if sprint_armed:
        if Input.get_action_strength("forward")<.1:return
        sprint_armed=false
        world.sound.emit("ding",.28,1.5)
    seconds+=dt
    if (pawn.position.x-280.5)*end_side<12.061:return
    world.tide.splash(pawn.position,1.2)
    end_side=-end_side
    pawn.heading=end_side*PI*.5
    pawn.view_yaw=pawn.heading
    pawn.velocity=Vector3(end_side*2.37,.0,0.)
    pawn.view_pitch=-.146
    pawn.update_camera(.01,true)
    if lap==1:
        lap=2
        world.sound.emit("ding",.22,1.16)
        world.announce("折返   ·   %.2f 秒"%seconds)
    else:
        lap=0
        var save=world.journey.state
        var record=save.pool_best<=0. or seconds<save.pool_best
        if record:save.pool_best=seconds
        world.journey.badge("lap")
        last_time=seconds
        world.journey.pending_save=.91
        world.announce(("个人最佳   ·   " if record else "50 m   ·   ")+"%.2f 秒"%seconds)
        world.sound.emit("star",.28,1.24)

