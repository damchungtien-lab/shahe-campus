extends RefCounted
## Practice uses the same .61 kg ball from pickup to rebound. It is a
## free rigid body between the downward push and the next hand contact.
const UP=Vector3.UP
const LOW=.633
const HIGH=.731
const TIMER=1.0
var pose=preload("res://scripts/sport_pose.gd").new()
var shadows=[]
var hands
var hero
var world
var shooting
var from:=Vector3.ZERO
var previous:=Vector3.ZERO
var flight:=.0
var target:=Vector3.INF
var hoops:Array[Vector3]=[]
var pressed:=false
var power:=.0
var free:=false
var caught_at:=Vector3.ZERO
var elapsed:=.0
var bounced:=false
var last_v:=.0
var dribbles:=0
var lost:=0
var streak:=0
var stats:Dictionary

func setup(manager):
    hands=manager
    hero=hands.hero
    world=hands.world

func reset():
    interrupt()
    dribbles=0
    lost=0
    streak=0
    pose.setup(hero.figure,"basket")
    pose.since=8.
    shooting=null
    hoops.clear()
    for field in world.athletics.courts:
        if field[0]!="basket":continue
        var middle=Vector3(field[1],3.15,field[3])
        for end in [-1,1]:
            hoops.append(middle+hero.forward(field[4])*(field[6]*.5-1.55)*end)
    if shadows.is_empty():
        for item in hands.props:
            if item.kind=="ball":shadows.append([item,item.Shapes.drop_shadow(hands,.55,.55,.6)])
    var saved=world.journey.state.shootaround
    stats={"made":0,"attempts":0,"points":0,"best":0}
    if saved is Dictionary:
        for k in stats:
            var v=saved.get(k,0)
            if v is int or v is float:stats[k]=clampi(int(v),0,10000000)
    world.journey.state.shootaround=stats

func interrupt():
    pressed=false
    target=Vector3.INF
    free=false
    elapsed=.0
    power=.0

func input(event)->bool:
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        if event.pressed:
            if hands.action=="":pressed=true
        elif pressed:
            pressed=false
            if hands.action=="" or hands.action=="aim_ball":
                if hands.elapsed<.18 or hands.action=="":
                    hands.end_action()
                    hands.request="use"
                else:
                    hands.action="release_ball"
                    hands.elapsed=.0
        return true
    if event is InputEventKey and event.pressed and not event.echo:
        var k=event.physical_keycode if event.physical_keycode else event.keycode
        if k==KEY_X:
            hands.request="drop"
            return true
        if k==KEY_Y and hands.action=="":
            if hero.is_on_floor() and not hero.crouching and not world.daily.open:
                hands.request="dribble"
            else:world.announce("站稳并收起雨伞，再按住 Y 运球")
            return true
    return false

func choose_target(origin:Vector3)->Vector3:
    var best=INF
    var point=Vector3.INF
    var forward=hero.forward(hero.view_yaw)
    for rim in hoops:
        var diff=(rim-origin).slide(UP)
        var d=diff.length()
        if d<.68 or d>11.4 or absf(rim.y-origin.y)>3.3:continue
        var dot=diff.normalized().dot(forward)
        var error=(1.-dot)*25.+d*.01
        if dot<.976 or error>=best:continue
        if not world.life.clear_line(origin,rim,5):continue
        best=error
        point=rim
    return point

func guide_ball(at:Vector3,dt:float)->bool:
    if hands.follow_grip(at,Basis(UP,hero.heading),dt):return true
    hands.blocked+=1
    hands.interrupt()
    world.announce("手边有障碍，球已脱手")
    return false

func dribble(dt:float):
    var obj=hands.held
    var forward=hero.forward(hero.heading)
    var right=hero.right(hero.heading)
    var contact=hero.position+forward*.36+right*.39+UP*1.01
    var bend=1.-smoothstep(.36,1.11,obj.position.y-hero.position.y)
    pose.spine(-.16,.104+.13*bend,.045+.034*bend)
    var keep=Input.is_action_pressed("guard") and hero.is_on_floor() and not hero.crouching
    if not free:
        if not keep:
            gather(obj)
            return
        if not guide_ball(contact,dt):return
        hero.figure.reach_world(obj.position+UP*.113,1.,false)
        if obj.position.distance_to(contact)>.08 or hands.elapsed<.115:return
        # A hand supplies energy only here. Set the initial rolling spin
        # from the running speed, leaving floor friction and rebound to Jolt.
        var pace=hero.velocity.slide(UP)
        obj.release(pace+Vector3.DOWN*4.08)
        obj.angular_velocity=UP.cross(pace)/.12
        free=true
        elapsed=.0
        bounced=false
        last_v=-4.08
        return
    elapsed+=dt
    var height=obj.position.y-hero.position.y
    var vy=obj.linear_velocity.y
    if not bounced and last_v< -1. and vy>1. and height<.49:
        bounced=true
        dribbles+=1
        world.sound.at("court_basket",obj.position,.21,1.)
    last_v=vy
    var reach=hero.figure.shoulder(false)
    var palm=obj.position+UP*.119
    var dist=reach.distance_to(palm)
    var offset=(contact-obj.position).slide(UP).length()
    if offset>.79 or elapsed>.82 or height<-.12 or (bounced and vy<-.28):
        # Losing a bounce must leave the actual momentum and spin untouched.
        lose()
        return
    hero.figure.reach_world(palm,1.-smoothstep(.59,1.13,dist)*.61,false)
    if not bounced or vy<.0 or height<.93 or dist>.662 or offset>.34:return
    if not world.life.clear_line(reach,obj.position,5):return
    obj.grasp()
    free=false
    if not keep:gather(obj)

func gather(obj):
    caught_at=obj.position-hero.position
    hands.action="catch_ball"
    hands.elapsed=.0

func settle(dt:float):
    # Begin the two-handed catch at the actual rebound, not at the usual
    # carrying point in front of the chest. Keep walking during the gather.
    var t=smoothstep(.0,.21,hands.elapsed)
    var middle=hero.forward(hero.heading)*.58+UP*1.09
    var at=hero.position+caught_at.lerp(middle,t)
    if not guide_ball(at,dt):return
    var right=hero.right(hero.heading)
    hero.figure.reach_world(hands.held.position+right*.114,1.,false)
    hero.figure.reach_world(hands.held.position-right*.114,t,true)
    if t>=1.:hands.end_action()

func lose():
    lost+=1
    hands.held=null
    hands.end_action()
    world.announce("球脱手了   ·   跑近按 U 捡球")

func aim(dt:float):
    var obj=hands.held
    var winding=hands.action=="aim_ball"
    var f=hero.forward(hero.heading)
    var side=hero.right(hero.heading)
    var t=smoothstep(.0,.34,hands.elapsed) if winding else 1.
    var follow=.0 if winding else smoothstep(.0,.153,hands.elapsed)
    pose.spine(.073*t-.16*follow,.08*t-.177*follow,.112*t*(1.-follow) if hero.is_on_floor() else .0)
    var center=(hero.figure.shoulder(true)+hero.figure.shoulder(false))*.5
    var at=center+f*(.493-.114*t+.184*follow)+UP*(-.271+.53*t+.167*follow)
    if not guide_ball(at,dt):return
    hero.figure.reach_world(obj.position+side*.065-UP*.093,1.,false)
    hero.figure.reach_world(obj.position-side*.102,1.-follow*.8,true)
    if winding:
        power=clampf(hands.elapsed/TIMER,.0,1.)
        target=choose_target(obj.position)
    elif follow>=1.:
        launch(obj)
        hands.end_action()

func launch(obj):
    var origin=obj.position
    var aim_dir=hero.forward(hero.view_yaw)
    var launch_v:Vector3
    target=choose_target(origin)
    var near_court=false
    for rim in hoops:
        if rim.distance_squared_to(origin)<256.:
            near_court=true
            break
    if target.is_finite():
        # Solve a discrete, damped trajectory at release. There is no
        # mid-flight aim correction. Running sideways and timing still matter.
        var distance=(target-origin).slide(UP).length()
        var g=maxf(.01,float(ProjectSettings.get_setting("physics/3d/default_gravity",9.8))*obj.gravity_scale)
        # A flat chord through the centre can still clip the near rim.
        # Choose a descending angle with clearance for the ball's radius.
        var rise=maxf(.1,target.y-origin.y)
        var time=clampf(sqrt(2.*(rise+distance*1.34)/g),.88,1.82)
        var drag=maxf(.0001,float(ProjectSettings.get_setting("physics/3d/default_linear_damp",.1))+obj.linear_damp)
        var step=1./float(Engine.physics_ticks_per_second)
        var retain=1.-drag*step
        var travel=step*retain*(1.-pow(retain,time/step))/(1.-retain)
        launch_v=(target-origin+UP*g*retain*(time-travel)/drag)/travel
        var error=power-clampf(power,LOW,HIGH)
        launch_v*=1.+error*.46
        launch_v+=hero.velocity.slide(UP)*.26
    else:
        var angle=clampf(hero.view_pitch+.74,.25,1.39)
        launch_v=(aim_dir*cos(angle)+UP*sin(angle))*(5.+6.7*power)+hero.velocity*.55
    if near_court:
        if shooting:miss()
        from=hero.position
        shooting=obj
        previous=origin
        flight=.0
        stats.attempts+=1
        world.journey.pending_save=1.1
    pose.play(origin,1,power)
    hands.drop(launch_v.limit_length(13.6),true)
    obj.angular_velocity=aim_dir.cross(UP)*9.8
    hands.last_vy=launch_v.y
    world.sound.at("court_basket",origin,.085,1.25)

func miss():
    if not shooting:return
    shooting=null
    streak=0

func mark_shadows():
    for pair in shadows:
        var obj=pair[0]
        var decal=pair[1]
        decal.visible=false
        if not obj.visible or hero.position.distance_squared_to(obj.position)>26.*26.:continue
        var q=PhysicsRayQueryParameters3D.create(obj.position,obj.position-UP*2.6,1,[hero.get_rid()])
        var hit=hands.get_world_3d().direct_space_state.intersect_ray(q)
        if not hit or hit.normal.y<.93:continue
        var floor=hit.position.y
        if absf(floor-.10)<.07:floor=maxf(floor,world.nav.floor_height(obj.position))
        var height=maxf(0.,obj.position.y-floor-.12)
        var falloff=smoothstep(.01,2.45,height)
        decal.position=Vector3(obj.position.x,floor+.009,obj.position.z)
        decal.scale=Vector3.ONE*(.74+falloff*.95)
        decal.material_override.set_shader_parameter("density",.67*(1.-falloff))
        decal.visible=true

func track(dt:float):
    mark_shadows()
    if pose.since<.6:
        if hands.eligible() and not hands.busy() and world.armory.active<0 and not world.daily.open:
            pose.animate(dt,"basket",previous,false,.0,false,.0)
        else:pose.since=1.
    if not shooting:return
    flight+=dt
    var obj=shooting
    if obj.freeze or flight>4.2 or not obj.visible:
        miss()
        return
    var at=obj.position
    if previous.y>=3.15 and at.y<3.15 and obj.linear_velocity.y<0.:
        var cross=previous.lerp(at,(previous.y-3.15)/maxf(.00001,previous.y-at.y))
        for rim in hoops:
            if rim.distance_squared_to(cross)>.128*.128:continue
            var value=3 if (from-rim).slide(UP).length()>=6.75 else 2
            stats.made+=1
            stats.points+=value
            streak+=1
            stats.best=maxi(stats.best,streak)
            # A single drag impulse as the ball pulls the net taut.
            obj.linear_velocity=Vector3(0,maxf(-4.6,obj.linear_velocity.y),0)+obj.linear_velocity.slide(UP)*.39
            world.sound.at("court_net",rim,.41,.99)
            world.announce(("三分命中" if value==3 else "两分命中")+"   ·   %d 连中     %d / %d 球"%[streak,stats.made,stats.attempts])
            world.journey.pending_save=.75
            shooting=null
            return
    if flight>.38 and at.y<.6:miss()
    previous=at

func controls(dt:float):
    if pressed and hands.action=="" and hands.held and hands.held.kind=="ball":
        hands.action="aim_ball"
        hands.elapsed=.0
    if hands.action=="dribble":dribble(dt)
    elif hands.action=="catch_ball":settle(dt)
    elif hands.action in ["aim_ball","release_ball"]:aim(dt)
    else:hands.carry(dt)

func inspect()->Dictionary:
    return {"dribbles":dribbles,"lost_balls":lost,"free_ball":free,"rim_lock":target.is_finite(),"shot_power":power,
        "shooting":shooting!=null,"attempts":stats.get("attempts",0),"field_goals":stats.get("made",0),
        "practice_points":stats.get("points",0),"streak":streak}
