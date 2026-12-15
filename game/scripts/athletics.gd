extends Node3D
## Pick-up play on any marked pitch. The world keeps running around the game.
## All play is in the local coordinates of the surveyed pitch, including
## the athletics field, whose touch lines are rotated relative to the streets.
const Shapes=preload("res://scripts/objects.gd")
const Pose=preload("res://scripts/sport_pose.gd")
const Resident=preload("res://scripts/court_player.gd")
const Physics=preload("res://scripts/ball_physics.gd")
const TITLE={"basket":"篮球","soccer":"足球","tennis":"网球","volley":"排球"}
const MAIN={"basket":"投篮","soccer":"射门","tennis":"挥拍","volley":"扣球"}
const ALT={"basket":"传球","soccer":"传球","tennis":"切削","volley":"垫球"}
const COLOR={"basket":"efad60","soccer":"90e9b7","tennis":"dcea78","volley":"8dd8f2"}
const UP=Vector3.UP
const Z=Vector3.BACK
var world
var hero
var courts=[]
var active=false
var court_id=-1
var court=[]
var kind:=""
var half_z:=.0
var half_x:=.0
var net_height=.0
var goal_height=.0
var actor=Pose.new()
var squad={}
var ball=Physics.new()
var sphere
var shadow
var owner_id=-1
var last_shooter=-1
var aiming=true
var with_team=false
var score=[0,0]
var age=.0
var dribble=.0
var rhythm=0
var shots=0
var scored=0
var catches=0
var passes=0
var assists=0
var steals=0
var returns=0
var rally=0
var best_rally=0
var over_net=false
var first_bounce=false
var foot_left=false
var contest=.0
var announce_text=""
var announce_left=.0
var thrower_spot=Vector3.ZERO
var throw_at=Vector3.ZERO
var charge=.0
var pressed=0
var shot_type=0
var strength=.62
var windup=.0
var duration=.168
var queue_shot=.0
var steal_delay=.0
var player_recovery=.0
var restart=.0
var return_delay=.0
var possession_time=.0
var contact_clock={}
var guide=[]
var ideal_power=.62
var last_event=""
var possession_cool=.0
var flight_age=.0
var round_over=false
var reset_count=0
var hand_flips=0

func setup(root):
    world=root
    hero=root.player
    courts=world.metadata.get("courts",[])
    process_physics_priority=6
    set_physics_process(false)

func is_net()->bool:return kind=="volley" or kind=="tennis"

func local_hero()->Vector3:return to_local(hero.global_position)

func find_court(p:Vector3)->int:
    if p.y<-.2 or p.y>1.73:return -1
    for i in courts.size():
        var c=courts[i]
        if absf(p.z-c[3])>64. or absf(p.x-c[1])>58.:continue
        var v=Vector3(p.x-c[1],.0,p.z-c[3]).rotated(UP,-c[4])
        if absf(v.x)<c[5]*.5+.56 and absf(v.z)<c[6]*.5+.66:return i
    return -1

func offer(mom,p:Vector3):
    var i=find_court(p)
    if i<0 or hero.in_seat:return
    var field=courts[i]
    mom.offer("sport",TITLE[field[0]]+"   ·   现在开场",i,.225)

func begin(i:int):
    if active or hero.mode or hero.water.active or i<0 or hero.parkour.active:return
    if hero.crouching and not hero.change_height(false):return
    court_id=i
    court=courts[i]
    position=Vector3(court[1],court[2],court[3])
    kind=court[0]
    rotation.y=court[4]
    half_x=court[5]*.5
    half_z=court[6]*.5
    net_height=(1.105 if kind=="tennis" else 2.61)-position.y
    goal_height=2.57-position.y
    var here=local_hero()
    # In racquet and net play the end used for the serve is always local -Z.
    if (is_net() and here.z>.0) or (not is_net() and (here.z< -half_z*.312 or (absf(here.z)<half_z*.312 and cos(hero.view_yaw-rotation.y)<.0))):
        rotation.y+=PI
    active=true
    with_team=is_net()
    hero.figure.backpack.visible=false
    hero.dancing=false
    hero.gesture_time=.0
    hero.figure.carrying=""
    hero.figure.movement.clear()
    ball.use(kind)
    actor=Pose.new()
    actor.setup(hero.figure,kind)
    sphere=Shapes.add(self,"ball_"+kind)
    var size=ball.radius*3.34
    shadow=Shapes.drop_shadow(self,size,size,.68)
    # Objects are dynamic and interpolate as the frame rate changes.
    sphere.scale=Vector3.ONE
    if kind=="tennis":sphere.scale=Vector3.ONE*1.21
    shadow.position.y=.017
    age=.0
    score=[0,0]
    shots=0
    scored=0
    passes=0
    steals=0
    returns=0
    catches=0
    assists=0
    hand_flips=0
    reset_count=0
    round_over=false
    foot_left=false
    best_rally=0
    rhythm=0
    dribble=.13
    contact_clock={}
    restart=.0
    player_recovery=.0
    aiming=true
    var dir=target(1.)-local_hero()
    if is_net():dir=Vector3(-local_hero().x*.326,0,half_z*.83-local_hero().z)
    if dir.length_squared()<.3:dir=Z
    hero.view_yaw=rotation.y+atan2(dir.x,dir.z)
    hero.heading=hero.view_yaw
    hero.rotation.y=hero.heading
    hero.view_pitch=-.13 if not is_net() else -.226
    if kind=="basket":hero.view_pitch=-.054
    hero.update_camera(.03,true)
    hero.reset_physics_interpolation()
    create_team()
    serve()
    set_physics_process(true)
    world.sound.emit("ding",.104,1.25)
    note(TITLE[kind]+"    ·    "+("球友已就位" if with_team else "自由练习"),1.2)

func stop(quiet:=false):
    if not active:return
    active=false
    set_physics_process(false)
    sphere.queue_free()
    shadow.queue_free()
    actor.close()
    clear_team()
    guide.clear()
    if hero.mode==0 and not hero.in_seat:hero.figure.backpack.visible=true
    owner_id=-1
    round_over=false
    charge=.0
    hero.figure.movement.clear()
    hero.jump_pending=false
    hero.gesture_time=.0
    hero.view_pitch=-.144
    if not quiet:
        var summary="本场    %s    %d : %d"%[TITLE[kind],score[0],score[1]]
        if best_rally>1:summary+="   ·   最长 %d 拍"%best_rally
        world.announce(summary)
    update_stats()
    pressed=0
    kind=""
    court_id=-1

func update_stats():
    var table=world.journey.state.sports
    if not table.has(kind):table[kind]={"points":0,"shots":0,"longest":0,"best":0,"wins":0}
    var record=table[kind]
    record.longest=maxi(record.longest,best_rally)
    record.best=maxi(record.best,score[0])
    world.journey.pending_save=1.87

func note(s:String,d:=1.26):
    announce_text=s
    announce_left=d
    last_event=s

func clear_team():
    for other in squad.values():
        other.motion.close()
        other.collision_layer=0
        other.queue_free()
    squad.clear()

func create_team():
    clear_team()
    if not with_team:return
    var p=local_hero()
    var here={2:Vector3(.48,.012,half_z*(.75 if kind=="tennis" else .52))}
    if not is_net():
        var forward=clampf(p.z,-half_z+.96,half_z-.96)
        var ally=Vector3(-half_x*.46,.03,clampf(forward+half_z*.312,-half_z+1.,half_z-.834))
        if kind=="soccer":ally.x=-9.7
        here={1:ally,2:Vector3(2.21,.03,minf(half_z-1.82,forward+3.62))}
        if kind=="soccer":here[3]=Vector3(.0,.02,half_z-.76)
    for id in here:
        var at=here[id]
        if at.distance_to(p)<1.72:at.x-=1.95
        var player=Resident.new()
        add_child(player)
        player.make(int(id),at,kind)
        squad[id]=player

func target(sign_z:float)->Vector3:
    if kind=="basket":return Vector3(.0,3.15-position.y,sign_z*(half_z-1.55))
    if kind=="soccer":return Vector3(.0,.963,sign_z*(half_z+.325))
    return Vector3(.0,ball.radius,sign_z*half_z*.639)

func forward()->Vector3:return hero.forward(hero.view_yaw-rotation.y)
func turn_to(from:Vector3,dest:Vector3)->Vector3:return Vector3(dest.x-from.x,.0,dest.z-from.z).normalized()
func player_pos(id:int)->Vector3:return local_hero() if id==0 else squad[id].position
func player_aim(id:int)->Vector3:return forward() if id==0 else squad[id].basis.z

func serve():
    hero.dancing=false
    pressed=0
    charge=.0
    shot_type=0
    windup=.0
    queue_shot=.0
    steal_delay=.0
    contest=.0
    player_recovery=.0
    restart=.0
    first_bounce=false
    over_net=false
    return_delay=.0
    last_shooter=-1
    rally=0
    take(0,false)
    ball.hold(ball_spot(0,false))
    ball.after_score=.0
    sphere.position=ball.p
    sphere.reset_physics_interpolation()
    shadow.reset_physics_interpolation()
    update_stats()

func take(id:int,sound:=true):
    owner_id=id
    possession_time=.0
    possession_cool=.223
    if sound:
        if id==0:catches+=1
        impact("court_kick" if kind=="soccer" else "court_basket",2.8)
    return_delay=.0
    ball.bounces=0

func impact(id:String,energy:float):
    if age<float(contact_clock.get(id,-1.)) or energy<.365:return
    contact_clock[id]=age+.069
    var gain=clampf(.075+.027*energy,.046,.32)
    if id=="court_rim":gain*=.68
    var pitch=clampf(.83+.036*energy+.042*sin(age*9.67),.738,1.27)
    # Keep the close transient audible while a boom camera moves behind
    # glass or behind a fence. Distant impacts remain diegetic.
    var distance=local_hero().distance_to(ball.p)
    if distance<3.1:world.sound.emit(id,gain*.5*(1.-smoothstep(.65,3.1,distance)),pitch)
    world.sound.at(id,to_global(ball.p),gain,pitch,86.)

func input(event)->bool:
    if not active:return false
    var button=0
    if event is InputEventMouseButton:
        if event.button_index==MOUSE_BUTTON_LEFT:button=1
        if event.button_index==MOUSE_BUTTON_RIGHT:button=2
    elif event is InputEventKey:
        var k=event.physical_keycode if event.physical_keycode else event.keycode
        if event.echo:return k in [KEY_K,KEY_L,KEY_Q,KEY_R,KEY_F,KEY_E,KEY_X]
        if k==KEY_K:button=1
        if k==KEY_L:button=2
        if event.pressed:
            match k:
                KEY_X:
                    stop()
                    return true
                KEY_F:
                    aiming=not aiming
                    note("辅助瞄准" if aiming else "自由瞄准    ·    鼠标控制落点")
                    return true
                KEY_Q:
                    with_team=not with_team
                    score=[0,0]
                    round_over=false
                    create_team()
                    serve()
                    note("球友已就位" if with_team else "自由练习")
                    return true
                KEY_R:
                    if round_over:score=[0,0]
                    round_over=false
                    reset_count+=1
                    serve()
                    note("重新发球" if is_net() else "回到脚下" if kind=="soccer" else "重新持球",.81)
                    return true
                KEY_E:
                    if is_net():
                        swing_request(1,.62)
                    elif owner_id==0:
                        hand_flips+=1
                        foot_left=not foot_left
                        actor.is_left=foot_left
                        dribble=.04
                    elif steal_delay<=0.:
                        steal_delay=.63
                        contest=.31
                    return true
                KEY_1,KEY_2,KEY_3,KEY_4,KEY_Z,KEY_B,KEY_Y,KEY_C,KEY_H:
                    return true
    if not button:return false
    if event.pressed:
        if not round_over and windup<=.0 and restart<=.0:
            pressed=button
            charge=.0
    elif pressed==button:
        swing_request(button,effective_power())
        pressed=0
        charge=.0
    return true

func meter_power()->float:
    return clampf(.162+charge*.756,.085,1.21)

func effective_power()->float:
    if not aiming:return meter_power()
    if charge<.138:return ideal_power
    var gap=meter_power()-ideal_power
    # Assisted shots have a readable sweet spot across 30/60/120 Hz input.
    # Ease back to an unadjusted shot instead of jumping at its edges.
    return ideal_power+gap*smoothstep(.058,.131,absf(gap))

func swing_request(action:int,power:float):
    if restart>.0 or player_recovery>.0 or windup>.0 or round_over:return
    strength=power
    shot_type=action
    if owner_id==0:
        duration=.165 if kind=="basket" else (.16 if kind=="soccer" else .192)
        windup=duration
    elif is_net():
        queue_shot=.551 if aiming else .441
        if can_return(0):shoot(0,action,power)
    elif owner_id==1 and action==2:
        return_delay=.14
    else:
        contest=.277
        steal_delay=.53
        queue_shot=.284

func ball_spot(id:int,shooting:bool)->Vector3:
    var who=player_pos(id)
    var aim=player_aim(id)
    var side=aim.cross(UP)
    var hand= -1. if foot_left and id==0 else 1.
    var gap=maxf(.0,who.y)
    var wind=1.0-smoothstep(.0,duration,windup) if windup>.0 else .0
    var high=clampf(maxf(charge*2.4,wind*1.71),.0,1.) if id==0 else .0
    if shooting:high=1.
    match kind:
        "basket":
            var h=.142+.974*(1.-pow(2.*dribble-1.,2.))
            var grip=who+aim*.34+side*(.392*hand)+UP*h
            var raised=who+aim*.411+side*(.089*hand)+UP*(1.948 if shot_type!=2 else 1.355)
            return grip.lerp(raised,high)
        "soccer":
            var speed=hero.ground_speed if id==0 else squad[id].fast
            var free=who+aim*(.463+.049*minf(speed,6.7)+.097*cos(TAU*dribble))+side*(.13*hand)
            free.y=ball.radius+gap*.17
            return free
        "tennis":
            return who+aim*.51+side*lerpf(-.24,.416,high)+UP*lerpf(1.017,1.614,high)
        _:
            return who+aim*.46+UP*lerpf(1.163,1.958,high)

func ball_in_hand(dt:float):
    if owner_id<0:return
    var speed=hero.ground_speed if owner_id==0 else squad[owner_id].fast
    var previous=dribble
    dribble=fposmod(dribble+dt*(1.776+minf(6.,speed)*.137),1.)
    if dribble<previous and charge<.18 and windup<=.0:
        if kind=="basket":
            impact("court_basket",4.36)
            rhythm+=1
        if kind=="soccer" and speed>.97:impact("court_kick",1.76)
    var old=ball.p
    var goal=ball_spot(owner_id,false)
    var root=player_pos(owner_id)+UP*.87
    if absf(goal.z)>half_z-.81 or absf(goal.x)>half_x-.81 or (is_net() and absf(goal.z)<.45):
        var ray=PhysicsRayQueryParameters3D.create(to_global(root),to_global(goal),1,[hero.get_rid()])
        var collision=get_world_3d().direct_space_state.intersect_ray(ray)
        if not collision.is_empty() and collision.normal.y<.626:
            goal=to_local(collision.position)+(root-goal).normalized()*(ball.radius+.055)
    ball.hold(goal)
    if kind=="soccer":
        ball.omega=UP.cross((goal-old)/dt).limit_length(12.)/ball.radius
    elif kind=="basket":ball.omega=Vector3(2.3+speed,.66,1.22)
    else:ball.omega=Vector3(.3,.04,.5)
    ball.rotate_ball(dt)


func shot_plan(id:int,action:int,power:float)->Array:
    var origin=ball_spot(id,true) if owner_id==id else ball.p
    var aim=player_aim(id) if id==0 else -Z
    var side=aim.cross(UP)
    var primary=id==0 or id==1
    var end=1. if primary else -1.
    if id==0 and not is_net():end=-1. if aim.z<-.18 else 1.
    if id==1:aim=turn_to(origin,target(end))
    var dest=target(end)
    var planar=Vector2(dest.x-origin.x,dest.z-origin.z).length()
    var bearing=turn_to(origin,dest)
    var lift=(hero.view_pitch+.127) if id==0 else .0
    var error=power-ideal_power
    var angle=atan2(bearing.cross(aim).y,bearing.dot(aim))
    var assisted=aiming and id==0
    var duration_=1.
    var spin=Vector3.ZERO
    var passing=false
    if action==2 and not is_net() and with_team and (id==0 or id==1):
        var mate=1-id
        var target_body=hero if mate==0 else squad[mate]
        var delta=player_pos(mate)-origin
        var time=clampf(delta.length()/(13.1 if kind=="basket" else 19.4),.31,1.4)
        var velocity=target_body.velocity.rotated(UP,-rotation.y)
        dest=player_pos(mate)+velocity*.588*time
        dest.y=1.17 if kind=="basket" else ball.radius
        var v=ball.ballistic(origin,dest,time)
        if kind=="soccer":
            v.y=clampf(v.y*.39,.32,1.632)
            v+=turn_to(origin,dest)*1.88
        return [origin,v,Vector3.ZERO,dest,time,true]
    match kind:
        "basket":
            # A quick release assists a plausible shot. A long hold can
            # deliberately overshoot, and manual aim retains the exact azimuth.
            var dir=bearing
            if id==0:
                var excess=signf(angle)*maxf(.0,absf(angle)-.172)
                dir=bearing.rotated(UP,excess if assisted else angle)
            else:
                var miss=.057*sin(age*3.714+id*.73)
                dir=bearing.rotated(UP,miss)
            var distance=clampf(planar,.43,23.)
            if not assisted and id==0:distance=clampf(7.75+lift*4.,1.46,19.8)
            if action==2 and id==0:
                distance=clampf(distance*.42,2.53,7.9)
                dest.y=ball.radius
            dest.x=origin.x+dir.x*distance*maxf(.298,1.+error*1.14)
            dest.z=origin.z+dir.z*distance*maxf(.298,1.+error*1.14)
            duration_=clampf(.737+distance*.069+lift*.273,.62,1.926)
            if action==2:duration_*=.67
            spin=dir.cross(UP)*(10.+power*6.)
        "soccer":
            var primary_shot=action==1
            var dir=aim
            if id!=0:
                dest.x=sin(age*2.417)*2.53
                dir=turn_to(origin,dest)
            elif assisted:
                var deviation=signf(angle)*maxf(.0,absf(angle)-.067)
                dir=bearing.rotated(UP,deviation)
            var offset=clampf(1.03+lift*4.3+error*2.74,.14,4.1)
            if primary_shot:
                var span=clampf(planar+.07,1.54,37.8)
                var shot_speed=clampf(22.82+error*16.7,10.1,33.1)
                if id!=0:shot_speed=20.
                duration_=clampf(span/shot_speed,.17,1.73)
                dest=origin+dir*span
                dest.y=offset
            else:
                dest=origin+dir*(5.9+power*11.6)
                dest.y=.12
                duration_=.269+power*.329
            spin=UP*clampf((1. if foot_left else -1.)*error*24.,-15.,15.)+UP.cross(dir)*8.
        "tennis","volley":
            var tennis=kind=="tennis"
            var low=action==2
            var width=4.08 if tennis else half_x
            var fraction=(.454 if low else .76) if tennis else (.544 if low else .747)
            dest.z=end*half_z*clampf(fraction+error*.97-lift*.31,.13,1.35)
            var flight_distance=absf(dest.z-origin.z)
            if id!=0:
                var spread=.214+minf(.58,rally*.049)
                var d=1. if (rally+scored)%4<2 else -1.
                dest.x=clampf((local_hero().x*.345)+d*width*spread,-width*.94,width*.94)
                if rally>5 and (rally+score[1])%9==0:dest.z*=1.71
            elif assisted:
                dest.x=clampf(origin.x*.37+aim.x*flight_distance*.743,-half_x*1.18,half_x*1.18)
            else:
                dest.x=origin.x+aim.x*flight_distance
                if aim.z<.05:dest.z=origin.z+aim.z*flight_distance
            dest.y=ball.radius
            var length=Vector2(dest.x-origin.x,dest.z-origin.z).length()
            if tennis:
                duration_=clampf(.666+length*(.033 if id==0 else .038),.817,1.68)
                if low:duration_+=.23
            else:
                duration_=clampf(1.265+length*.029,1.39,1.85)
                if low:duration_+=.206
            if id==0:duration_*=clampf(1.-error*.39,.78,1.29)
            if id==0 and not assisted:
                # Pitch controls loft directly. A low, hard stroke may run
                # into the net even when the lateral aim is accurate.
                duration_*=clampf(1.+lift*.77,.48,1.54)
            if id!=0 or assisted:
                # Raise the arc until it clears the cord. A badly mistimed
                # stroke or uncompensated free aim can still hit the net.
                var idx=0
                while idx<11 and absf(error)<.231:
                    var cross_time=duration_*clampf(-origin.z/(dest.z-origin.z+.00001),.02,.98)
                    var vtest=ball.ballistic(origin,dest,duration_)
                    if ball.future(origin,vtest,cross_time).y>net_height+ball.radius+.295:break
                    duration_+=.081
                    idx+=1
            spin=UP.cross(turn_to(origin,dest))*(-24. if low else 29.)
    return [origin,ball.ballistic(origin,dest,duration_),spin,dest,duration_,passing]

func shoot(id:int,action:int,power:float):
    if restart>.0 or round_over:return
    var choice=shot_plan(id,action,power)
    var own=owner_id==id
    owner_id=-1
    last_shooter=id
    flight_age=.0
    first_bounce=false
    over_net=false
    thrower_spot=player_pos(id)
    throw_at=choice[3]
    ball.launch(choice[0],choice[1],choice[2])
    var style=actor if id==0 else squad[id].motion
    style.play(to_global(choice[0]),action,power,foot_left if id==0 else false)
    if id==0:
        if choice[5]:passes+=1
        else:
            shots+=1
            world.journey.state.sports[kind].shots+=1
        if is_net() and not own:returns+=1
        queue_shot=.0
        player_recovery=.246
    elif squad.has(id):
        squad[id].grace=.265
    if is_net():
        rally+=1
        best_rally=maxi(best_rally,rally)
    var sfx={"basket":"court_basket","soccer":"court_kick","tennis":"court_tennis","volley":"court_volley"}
    impact(sfx[kind],2.95 if kind=="basket" else 10.15)
    if choice[5]:note("传球",.51)
    windup=.0
    possession_cool=.256

func score_point(own:bool,points:int,label:String):
    if restart>.0 or round_over:return
    var index=0 if own else 1
    score[index]+=points
    if own:
        scored+=1
        world.sound.emit("ding",.083,1.34)
    else:world.sound.emit("click",.095,.93)
    note(label+"    +"+str(points) if own else label,1.63)
    restart=1.35 if not is_net() else 1.561
    update_stats()
    var stat=world.journey.state.sports[kind]
    if own:stat.points+=points
    if with_team and score[index]>=5 and score[index]-score[1-index]>=2:
        round_over=true
        if own:stat.wins+=1
        restart=.0
        note(("赢下这场" if own else "下次再战")+"   ·   按 R 再来",1200.)
    var complete=true
    for sport in TITLE.keys():
        if world.journey.state.sports.get(sport,{}).get("points",0)<1:complete=false
    if complete:world.journey.badge("courts")
    if not is_net() and with_team:
        for who in squad.values():who.timer=.0

func basket_good(dir):
    if restart>.0:return
    var dist=Vector2(thrower_spot.x,thrower_spot.z-dir*(half_z-1.55)).length()
    var value=3 if dist>6.405 else 2
    var ours=dir>.0 or not with_team
    impact("court_net",5.3)
    score_point(ours,value,("三分命中" if value>2 else "投篮命中") if ours else "对方得分")
    if last_shooter==1:assists+=1

func goal(dir):
    score_point(dir>.0 or not with_team,1,"进球" if dir>.0 or not with_team else "对方破门")

func net_fault():
    if restart>.0 or round_over:return
    score_point(last_shooter==2,1,"对方触网" if last_shooter==2 else "触网")

func crossed_net():over_net=true

func ground_touch(strike:float):
    var sample={"basket":"court_basket","soccer":"court_turf","volley":"court_volley","tennis":"court_tennis"}
    impact(sample[kind],strike*.718)
    if not is_net() or restart>.0 or round_over:return
    var me=last_shooter==0
    var limit=4.114 if kind=="tennis" else half_x
    var wrong_end=ball.p.z*(1. if me else -1.)<.0
    var out=absf(ball.p.z)>half_z+ball.radius or absf(ball.p.x)>limit+ball.radius
    if not first_bounce:
        first_bounce=true
        if not over_net or wrong_end or out:
            score_point(not me,1,("对方出界" if not me else "出界") if out else "未过网")
            return
        if kind=="volley":
            score_point(me,1,"落点得分" if me else "球已落地")
            return
    elif ball.bounces>=2:
        score_point(me,1,"二次落地" if me else "未能回击")


func can_return(id:int)->bool:
    if not is_net() or owner_id!=-1 or last_shooter==id or restart>.0 or not over_net:return false
    var rel=ball.p-player_pos(id)
    var tennis=kind=="tennis"
    if ball.p.z*(1 if id>0 else -1)<.0:return false
    if rel.y<(.24 if tennis else .26) or rel.y>(2.14 if tennis else 2.4):return false
    var lateral=rel.x
    var reach=1.216 if tennis else .937
    if absf(rel.z)>reach:return false
    var shoulder=to_local((hero.figure if id==0 else squad[id].body).shoulder(false))
    var delta=ball.p-shoulder
    if tennis and (delta+UP*clampf(.764-rel.y,.0,.217)).length()>1.016:return false
    if not tennis and absf(lateral)>.875:return false
    return Vector2(rel.x,rel.z).length()<reach

func net_run(other,dt:float):
    var tennis=kind=="tennis"
    var dest=Vector3(.0,.0,half_z*(.792 if tennis else .665))
    var pace=4.53
    if last_shooter==0 and owner_id<0 and restart<=.0 and not round_over:
        pace=5.7 if tennis else 5.12
        var bounce_at=throw_at
        if first_bounce:
            bounce_at=ball.p+ball.v*.164
            bounce_at.z=clampf(bounce_at.z,.67,half_z+.844)
        var along=-1.437 if tennis else -.713
        dest=Vector3(bounce_at.x,.0,bounce_at.z+along)
        if over_net:dest.x=lerpf(ball.p.x,dest.x,.46)
        dest.x=clampf(dest.x,-half_x+.17,half_x-.163)
        dest.z=clampf(dest.z,.72,half_z+.67)
        if flight_age<.177:dest=other.position
        if not tennis and over_net and ball.p.y>2.6 and absf(ball.p.z-dest.z)<1.13 and ball.v.y< -1.2 and other.grace<=.0:
            other.jump_velocity=3.36
            other.grace=.315
        if can_return(2) and (ball.v.y<.0 or first_bounce) and ball.p.y<(1.31 if tennis else 2.146):
            shoot(2,1,.608+.033*sin(age*3.64))
    other.target=dest
    other.look=ball.p
    other.jog(dt,self,pace)

func pick_up(id:int)->bool:
    if owner_id!=-1 or restart>.0 or round_over:return false
    var here=player_pos(id)
    var d=ball.p-here
    var reach=.856 if kind=="basket" else .977
    if id==3:reach=1.045
    if id==0 and contest>.0:reach+=.445
    if d.y> (2.11 if id==3 else (1.958 if kind=="basket" else .834)) or d.y<-.16:return false
    if Vector2(d.x,d.z).length()>reach:return false
    if flight_age<.134 or (last_shooter==id and flight_age<.476):return false
    if id==0 and (absf(hero.ground_speed)>.6 or contest>.0):return true
    return not (id==last_shooter and ball.v.length()>7.2 and flight_age<.81)

func take_loose():
    if owner_id!=-1 or restart>.0 or round_over:return
    if pick_up(0):
        take(0)
        if queue_shot>.0:swing_request(shot_type,strength)
        return
    for id in squad:
        if pick_up(id):
            take(id)
            return

func field_run(other,dt:float):
    var here=local_hero()
    var soccer=kind=="soccer"
    var index=other.slot
    var pace=(6.221 if soccer else 4.84)
    var dest=other.position
    var look=ball.p
    var rival=index>=2
    var zone=half_z-1.5
    var attack=target(-1. if rival else 1.)
    var loose=ball.p+ball.v*.19
    if restart>.0 or round_over:
        dest=other.position
    elif index==3:
        # Keeper narrows the angle but has a reaction delay and a finite reach.
        dest=Vector3(clampf(ball.p.x*.337,-2.78,2.78),.0,half_z-.85)
        pace=4.52
        if owner_id<0 and ball.v.z>3.27 and flight_age>.204:
            var lookahead=maxf(.0,(half_z-.8-ball.p.z)/ball.v.z)
            dest.x=clampf(ball.p.x+lookahead*ball.v.x,-3.49,3.49)
        if owner_id==3 and possession_time>1.04:
            if squad.has(2):
                var point=squad[2].position
                var time=clampf(point.distance_to(other.position)/13.,.57,1.72)
                ball.launch(ball_spot(index,false),ball.ballistic(ball.p,point+UP*.185,time))
                other.motion.play(to_global(ball.p),1,.56)
                owner_id=-1
                last_shooter=3
                flight_age=.0
    elif owner_id==index:
        look=attack
        var dest_len=other.position.distance_to(attack)
        dest=attack
        dest.x+=sin(age*1.58)*(1.2 if soccer else .52)
        if index==1:
            if return_delay>.0:
                return_delay=maxf(.0,return_delay-dt)
                if return_delay<=.0:shoot(1,2,.63)
            elif possession_time>.92 and (dest_len< (19. if soccer else 6.6) or possession_time>1.87):
                shoot(1,1 if dest_len<(22. if soccer else 7.) else 2,.617)
        elif dest_len<(16.1 if soccer else 6.5) and possession_time>.72:shoot(2,1,.574+.064*cos(age))
        if rival and contest>.0 and hero.is_on_floor() and here.distance_to(other.position)<1.723:
            take(0)
            steals+=1
            other.grace=.81
            contest=.0
            note("断球",.56)
    elif owner_id<0:
        if last_shooter==index and flight_age<.47:dest=other.position
        elif last_shooter==0 and index==1 and shot_type==2:dest=throw_at
        elif last_shooter==0 and index==1 and flight_age<.711:dest=other.position
        else:dest=loose
    elif rival:
        var carrier=player_pos(owner_id)
        var block=turn_to(carrier,target(1.))
        dest=carrier+block*(1.07 if soccer else 1.39)+block.cross(UP)*(.419*sin(age*1.72))
        if owner_id==3:dest=here+Vector3(3.,.0,3.2)
        if other.grace<=.0 and possession_cool<=.0 and owner_id!=3 and possession_time>2.7 and carrier.distance_to(other.position)<1.58:
            # Show an approach before stealing. Protect the ball by turning
            # away, changing hands or passing it across the defending line.
            var d=ball.p-other.position
            if Vector2(d.x,d.z).length()<.966 and windup<=.0 and ball.p.y<1.54 and hero.is_on_floor():
                take(2)
                other.grace=.54
                note("被断球   ·   靠近后按 E 抢回",1.438)
    else:
        var s=-1. if here.x>=.0 else 1.
        dest=Vector3(here.x+s*minf(half_x*.61,9.45),.0,here.z+minf(half_z*.37,8.31))
        if owner_id>=2:dest=player_pos(owner_id)+Vector3(-2.42,.0,-1.57)
    dest.x=clampf(dest.x,-half_x+.414,half_x-.414)
    dest.z=clampf(dest.z,-zone,half_z-(.759 if index==3 else 1.42))
    other.target=dest
    other.look=look
    if not rival:pace*=.87
    other.jog(dt,self,pace)

func probe_world(from:Vector3):
    if (ball.p-from).length_squared()<.000004:return
    # Goal posts, rings, boards and the two nets use exact round contacts
    # above. The real fence, hall and seating remain part of the live level.
    if kind=="basket" and absf(ball.p.x)<1.42 and absf(absf(ball.p.z)-half_z)<2.81 and ball.p.y>2.27:return
    if kind=="soccer" and absf(ball.p.x)<4.1 and absf(absf(ball.p.z)-half_z)<1.93:return
    if is_net() and absf(ball.p.z)<1.24:return
    if absf(ball.p.x)<half_x-.53 and absf(ball.p.z)<half_z-.47:return
    var direction=(ball.p-from).normalized()
    var q=PhysicsRayQueryParameters3D.create(to_global(from),to_global(ball.p+direction*ball.radius),1,[hero.get_rid()])
    var hit=get_world_3d().direct_space_state.intersect_ray(q)
    if not hit.is_empty() and hit.normal.y<.79:
        var n=hit.normal.rotated(UP,-rotation.y)
        ball.p=to_local(hit.position)+n*(ball.radius+.003)
        var intensity=ball.reflect(n,.48,.33)
        if intensity>.54:impact("court_board",intensity*.61)

func free_flight(dt:float):
    flight_age+=dt
    var old=ball.p
    ball.step(dt,self)
    probe_world(old)
    if restart>.0 or round_over:return
    if is_net():
        if queue_shot>.0 and can_return(0):shoot(0,shot_type,strength)
        elif ball.flight_time>4.6 or absf(ball.p.x)>half_x+3.82 or absf(ball.p.z)>half_z+6.92:
            score_point((last_shooter==0)==first_bounce,1,"界外" if not first_bounce else "回合结束")
    else:
        take_loose()
        var pad=3.4 if kind=="soccer" else 1.53
        if absf(ball.p.x)>half_x+pad or absf(ball.p.z)>half_z+pad:
            restart=.96
            note("出界   ·   重新开球",.893)
        if not with_team and ball.rolling and ball.v.length()<1.23 and ball.flight_time>=4.2:
            restart=.9
            note("捡回球",.87)

func incoming_landing()->Vector3:
    var a=ball.p
    var b=ball.v
    var lo=.0
    var hi=3.9
    for j in 10:
        var t=(lo+hi)*.5
        if ball.future(a,b,t).y>ball.radius:lo=t
        else:hi=t
    var bounce=ball.future(a,b,hi)
    bounce.y=.031
    return bounce

func update_guide():
    guide.clear()
    if owner_id!=0 or not pressed:return
    shot_type=pressed
    var plan=shot_plan(0,pressed,effective_power())
    var top=16
    for n in range(1,top+1):
        var p=ball.future(plan[0],plan[1],plan[4]*n/top)
        if p.y<.0:break
        guide.append(to_global(p))
    if not guide.is_empty():throw_at=plan[3]

func presentation(dt:float):
    sphere.transform=Transform3D(ball.turn,ball.p)
    if kind=="tennis":sphere.scale=Vector3.ONE*1.21
    shadow.position=Vector3(ball.p.x,.017,ball.p.z)
    shadow.scale=Vector3.ONE*(1.+minf(1.6,ball.p.y*.188))
    shadow.material_override.set_shader_parameter("density",.68/(1.+ball.p.y*.775))
    var wind=1.-windup/duration if windup>.0 else .0
    actor.animate(dt,kind,to_global(ball.p),owner_id==0,clampf(charge*2.22,.0,1.),is_net() and last_shooter==2,wind)
    for other in squad.values():other.animate_game(dt,self)
    update_guide()

func _physics_process(dt:float):
    if not active or world.frozen or world.screen!="play" or world.quit_pending:return
    var here=local_hero()
    if hero.mode or hero.water.active or hero.in_seat or absf(here.y)>3.52 or absf(here.x)>half_x+5.47 or absf(here.z)>half_z+6.42 or world.life.timer>.0 or world.course.running:
        stop()
        return
    age+=dt
    announce_left=maxf(.0,announce_left-dt)
    queue_shot=maxf(.0,queue_shot-dt)
    possession_cool=maxf(.0,possession_cool-dt)
    contest=maxf(.0,contest-dt)
    player_recovery=maxf(.0,player_recovery-dt)
    steal_delay=maxf(.0,steal_delay-dt)
    if pressed:charge=minf(1.41,charge+dt)
    elif not windup:charge=.0
    if restart>.0:
        restart=maxf(.0,restart-dt)
        if restart<=.0:serve()
    if hero.is_on_floor() and (pressed or windup>.0 or hero.ground_speed<.185 or is_net()):
        hero.heading=rotate_toward(hero.heading,hero.view_yaw,dt*14.4)
        hero.rotation.y=hero.heading
    if windup>.0:
        windup=maxf(.0,windup-dt)
        if windup<=.00001 and owner_id==0:shoot(0,shot_type,strength)
    if owner_id>=0:
        possession_time+=dt
        ball_in_hand(dt)
    else:free_flight(dt)
    for who in squad.values():
        if is_net():net_run(who,dt)
        else:field_run(who,dt)
    presentation(dt)

