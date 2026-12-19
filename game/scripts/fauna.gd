extends Node3D
## Locally animated wildlife. Cats follow the walker's breadcrumbs around
## corners. Ducks swim inside the actual shoreline polygon. Flocks respond
## to closing speed and choose a new place to land.
const Shapes=preload("res://scripts/objects.gd")
const IDS=["orange-tabby","calico","tuxedo","pigeon","house-sparrow","mallard-duck"]
const CAT_NAMES=["橘子","山竹","墨点"]
const CAT_HOMES=[Vector3(-.64,.1,264.83),Vector3(77.8,.09,4.2),Vector3(183,.1,117.7)]
const FLOCKS=[[-3.,248.,9,3],[12.,328.,7,3],[24.,40.,6,4],[-15.,143.,8,4],
    [323.,86.,7,3],[4.,-95.,9,3],[-180.,313.,8,4],[-26.,12.,10,4],
    [104.,41.,7,3],[264.,307.,4,4],[8.,203.,7,3]]
const FOWL=[Vector2(3,138.5),Vector2(3.86,137.7),Vector2(-1,136.),Vector2(-5.5,134.8),
    Vector2(24.,125.),Vector2(26.,127.),Vector2(30.,126.),Vector2(40.,102.),Vector2(42.,102.),Vector2(43.,104.)]
class Animal:
    var index:int
    var type:int
    var actor:Node3D
    var model:Node3D
    var animation:AnimationPlayer
    var bones:Skeleton3D
    var fright:=.0
    var flinch:=.0
    var shade:MeshInstance3D
    var size:=1.
    var name_:=""
    var home:=Vector3.ZERO
    var pos:=Vector3.ZERO
    var target:=Vector3.ZERO
    var launch:=Vector3.ZERO
    var yaw:=0.
    var speed:=0.
    var stride:=0.
    var wait:=0.
    var phase:=0.
    var alarm:=0.
    var pet:=0.
    var playing:=""
    var flight:=.0
    var air_time:=2.6
    var height:=.0
    var call:=0.
    var mood:=0
    var near:=false
    var elapsed:=0.
    var anim_step:=.0
    var hidden_time:=0.
    var hide_at:=0.
var world
var nav
var pets:=[]
var ducks:=[]
var birds:=[]
var prefabs:=[]
var animals:=[]
var living:=[]
var follower
var trace:=[]
var shore=PackedVector2Array()
var closest_shore=Vector2.INF
var lure=Vector2.INF
var call_time:=.0
var t:=0.
var frame:=0
var noise:=0.
var distance_limit:=95.
var rng=RandomNumberGenerator.new()
var wake_points=PackedVector4Array()
var tap_cooldown:=0.
var camera_time:=.0
var pet_focus
var hold_view:=.0
var show_label:=false
var loaded:=false

func initialise(root):
    world=root
    nav=root.nav
    rng.seed=990405
    for line in root.metadata.lake:shore.append(Vector2(line[0],line[1]))
    for id in IDS:
        var scene=load("res://art/animals/"+id+".glb")
        prefabs.append(scene)
    for i in CAT_HOMES.size():
        var pet=spawn(i,CAT_HOMES[i],1.176 if i==0 else 1.063)
        pet.name_=CAT_NAMES[i]
        pets.append(pet)
        pet.yaw=.61
        pet.wait=rng.randf_range(4.,10.)
    for j in FOWL.size():
        var pos=FOWL[j]
        var d=spawn(5,Vector3(pos.x,.066,pos.y),rng.randf_range(1.05,1.24))
        ducks.append(d)
        wake_points.append(Vector4(pos.x,pos.y,0.,1.))
    for group in FLOCKS:
        for i in group[2]:
            var where=Vector3(group[0],.11,group[1])+Vector3(rng.randf_range(-4.5,4.5),.0,rng.randf_range(-3.5,3.5))
            var p=nav.safe_point(where,5.)
            if p.distance_to(where)>6.:continue
            birds.append(spawn(group[3],p,rng.randf_range(1.,1.22)))
    loaded=true
    process_priority=36
func spawn(kind:int,pos:Vector3,size_:float):
    var animal=Animal.new()
    animal.index=animals.size()
    animal.type=kind
    animal.size=size_
    animal.home=pos
    animal.pos=pos
    animal.target=pos
    animal.phase=rng.randf_range(0.,TAU)
    animal.yaw=animal.phase
    animal.wait=rng.randf_range(.08,5.)
    animal.call=rng.randf_range(8.,20.)
    animals.append(animal)
    return animal
func wake(a):
    if not a.actor:
        a.actor=Node3D.new()
        add_child(a.actor)
        a.actor.name="CampusAnimal_"+str(a.index+1)
        a.model=prefabs[a.type].instantiate()
        a.actor.add_child(a.model)
        var skeletons=a.model.find_children("*","Skeleton3D",true,false)
        if not skeletons.is_empty():a.bones=skeletons[0]
        a.model.scale=Vector3.ONE*a.size
        a.animation=a.model.find_child("*AnimationPlayer*",true,false)
        if not a.animation:
            var players=a.model.find_children("*","AnimationPlayer",true,false)
            if players.size():a.animation=players[0]
        if a.animation:
            a.animation.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
            for name_ in a.animation.get_animation_list():
                a.animation.get_animation(name_).loop_mode=Animation.LOOP_LINEAR
        if a.type!=5:
            var length_m=[.71,.71,.71,.41,.21][a.type]*a.size
            a.shade=Shapes.drop_shadow(a.actor,length_m*.68,length_m,.56)
        if a.type==5:
            a.model.position.y=-.166*a.size
        if a.index in [0,3,14] and a.animation:
            print("Animal rig | ",IDS[a.type]," ",a.animation.get_animation_list())
    a.actor.position=a.pos
    a.actor.rotation.y=a.yaw
    a.actor.show()
    a.actor.reset_physics_interpolation()
    a.near=true
    living.append(a)
func clip(a,id:String,rate:float,dt:float):
    if not a.animation or not a.near:return
    var anim=a.animation
    if id!=a.playing:
        if not anim.has_animation(id):return
        anim.play(id,.23,rate)
        if not a.playing and id=="Idle":anim.seek(anim.current_animation_length*fposmod(a.phase,1.),true)
        a.playing=id
    anim.speed_scale=rate
    a.anim_step+=dt
    var far=world.camera.global_position.distance_squared_to(a.pos)
    if a.anim_step>(.058 if far>25.*25. else .0):
        anim.advance(a.anim_step)
        a.anim_step=.0

func restart():
    follower=null
    pet_focus=null
    trace.clear()
    call_time=.0
    tap_cooldown=.0
    camera_time=.0
    for a in animals:
        if a.fright>.0:
            a.target=a.home
            a.wait=.0
        a.fright=.0
        a.flinch=.0
        if a.actor:a.actor.rotation.z=.0
    for a in pets:
        a.pos=a.home
        a.target=a.pos
        a.wait=rng.randf_range(6.,15.)
        a.speed=.0
        a.pet=.0
        if a.actor:
            a.actor.position=a.pos
            a.actor.reset_physics_interpolation()
func oranges()->Vector3:return pets[0].pos
func near_shore(p:Vector2)->Vector2:
    var best=INF
    var hit=Vector2.INF
    for i in range(1,shore.size()):
        var nearest=Geometry2D.get_closest_point_to_segment(p,shore[i-1],shore[i])
        var d=(nearest-p).length_squared()
        if d<best:
            best=d
            hit=nearest
    return hit
func offer(manager,p:Vector3):
    for a in pets:
        var d=p.distance_to(a.pos)
        if d<2.64 and a.near and a.fright<=.0:
            manager.offer("cat",("让"+a.name_+"歇一会儿") if follower==a else "摸摸"+a.name_,a,.22*d)
    if absf(p.x-20.)<46. and absf(p.z-111.)<40.:
        var pos=Vector2(p.x,p.z)
        var bank=near_shore(pos)
        if pos.distance_to(bank)<4.9:manager.offer("duck","轻声唤来湖里的野鸭",bank,.69)
func interact(id,item):
    if tap_cooldown>.0:return
    var p=world.player
    if id=="cat":
        if item.fright>.0:return
        tap_cooldown=2.21
        var a=item
        a.wait=4.1
        a.pet=2.54
        a.target=p.global_position+p.global_position.direction_to(a.pos)*.685
        a.target.y=nav.floor_height(a.target)
        p.perform("pet",2.21,a.pos)
        p.heading=world.journey.face(p.global_position,a.pos)
        p.rotation.y=p.heading
        p.velocity=Vector3.ZERO
        pet_focus=a
        camera_time=2.72
        if follower==a:
            follower=null
            world.announce(a.name_+"停了下来，懒洋洋地伸了个腰")
        else:
            follower=a
            trace.clear()
            trace.append(p.global_position)
            world.announce(a.name_+"跟上了你   ·   再按 E 可以和它道别")
            if a.type==0:world.journey.badge("cat")
        world.sound.at("meow",a.pos,.246,rng.randf_range(.87,1.12),27.)
        world.moments.caption(a.name_+"喵了一声")
    elif id=="duck":
        tap_cooldown=3.4
        lure=item.lerp(Vector2(20.,113.),.085)
        call_time=29.
        var pos=Vector3(lure.x,.1,lure.y)
        p.perform("wave",1.9,pos)
        world.sound.at("duck",pos,.248,1.11,55.)
        world.moments.caption("湖面传来回应")
        world.journey.badge("duck")
        for a in ducks:a.wait=.0
func steer(a,dt,spd:float,accel:float,turn:float):
    var delta=a.target-a.pos
    delta.y=.0
    if delta.length_squared()>.003:
        a.yaw=lerp_angle(a.yaw,atan2(delta.x,delta.z),1.-exp(-turn*dt))
    var aim=Vector3(sin(a.yaw),0.,cos(a.yaw))
    var amount=clampf(aim.dot(delta.normalized()),.0,1.)
    a.speed=move_toward(a.speed,spd*amount,accel*dt)
    return a.pos+aim*minf(a.speed*dt,delta.length())
func wander(a,max_m:float):
    for i in 8:
        var pt=a.home+Vector3(rng.randf_range(-max_m,max_m),0.,rng.randf_range(-max_m,max_m))
        if nav.valid(pt) and nav.valid(a.pos.lerp(pt,.5)):
            a.target=pt
            return
    a.target=a.home
# Use the same animated rig as the visible animal, including a sitting
# cat, a banking bird and the submerged part of a duck.
func joints(a)->Array:
    var points=[]
    for bone in ["Hips","Chest","Head"]:
        var index=a.bones.find_bone(bone) if a.bones else -1
        if index>=0:points.append(a.bones.to_global(a.bones.get_bone_global_pose(index).origin))
        else:points.append(a.pos+Vector3.UP*[.218,.21,.22,.145,.061,.05][a.type]*a.size)
    return points

func startle(a,source:Vector3,struck:bool):
    if struck:a.flinch=.33
    if a.fright>1. and not struck:return
    a.fright=4.68 if struck else 2.89
    if a==follower:
        trace.clear()
        follower=null
    if a==pet_focus:
        camera_time=.0
        pet_focus=null
        if world.player.gesture=="pet":world.player.gesture_time=.0
    a.pet=.0
    a.wait=.0
    if a.type in [3,4]:
        if a.flight<=.0:a.alarm=.0
        return
    var away=(a.pos-source).slide(Vector3.UP).normalized()
    if away.is_zero_approx():away=Vector3.BACK
    for length in [6.,3.,1.4]:
        for angle in [.0,.81,-.81,1.52,-1.52]:
            var q=a.pos+away.rotated(Vector3.UP,angle)*length
            if a.type==5:
                if not Geometry2D.is_point_in_polygon(Vector2(q.x,q.z),shore):continue
            elif not nav.valid(q) or not nav.valid(q.lerp(a.pos,.5)):continue
            if not world.life.clear_line(a.pos+Vector3.UP*.21,q+Vector3.UP*.21,5):continue
            a.target=q
            return

func cat(a,dt):
    var hero=world.player
    a.wait-=dt
    a.call-=dt
    a.pet-=dt
    var close=hero!=null and world.screen=="play" and hero.global_position.distance_to(a.pos)<2.85
    var gap=a.pos.distance_to(a.target)
    var speed=.0
    var is_friend=a==follower and hero
    if a.fright>.0:
        speed=minf(gap*3.8,3.92)
        if gap<.18:a.wait=.4
    elif a.pet>0.:
        if gap>.016:speed=minf(2.25,gap*5.64)
        if a.pet<1.6 and a.pet+dt>=1.6:
            world.sound.at("purr_note",a.pos,.153,1.,16.)
        if gap<.028 and hero:
            a.yaw=lerp_angle(a.yaw,world.journey.face(a.pos,hero.global_position),dt*7.)
            a.target=a.pos
    elif is_friend and not trace.is_empty():
        while trace.size()>1 and trace[0].distance_to(a.pos)<.65:trace.pop_front()
        var dist=hero.global_position.distance_to(a.pos)
        a.target=trace[0]
        if dist>1.55:speed=clampf((dist-1.33)*1.34,.46,5.39)
        elif dist<1.49:
            a.target=a.pos
            a.yaw=lerp_angle(a.yaw,world.journey.face(a.pos,hero.global_position),1.-exp(-dt*4.7))
    elif close:
        a.target=a.pos
        a.yaw=lerp_angle(a.yaw,world.journey.face(a.pos,hero.global_position),1.-exp(-dt*4.3))
        if a.call<=0.:
            world.sound.at("meow",a.pos,.116,rng.randf_range(.9,1.15),22.)
            a.call=11.72
    elif a.wait<=0.:
        if gap>.18:speed=clampf(gap*.87,.38,.84)
        else:
            a.wait=rng.randf_range(7.,19.)
            a.mood=rng.randi_range(0,2)
            wander(a,2.3 if a.type==0 else 3.3)
    var prior_yaw=a.yaw
    var next=steer(a,dt,speed,6.3,9.)
    if speed<.05:a.yaw=prior_yaw
    if nav.valid(next) or a.pet>0. or next.distance_to(a.pos)<.003:a.pos=next
    else:
        a.target=a.pos
        a.wait=1.3
        if is_friend and trace.size()>1:trace.pop_front()
    var pad=Vector3(sin(a.yaw),0,cos(a.yaw))*.14
    var front=nav.floor_height(a.pos+pad)
    var back=nav.floor_height(a.pos-pad)
    a.pos.y=(front+back)*.5+.0025
    a.model.rotation.x=lerpf(a.model.rotation.x,atan2(back-front,.28),minf(dt*14.,1.))
    var id="Idle"
    var rate=1.
    if a.speed>.08:
        id="Walk" if a.speed<1.31 else ("Trot" if a.speed<2.47 else "Run")
        rate=clampf(a.speed/{"Walk":.83,"Trot":1.88,"Run":3.96}[id],.55,1.61)
    elif a.pet>1.8:id="Meow"
    elif a.pet>0. or (a.mood==1 and not is_friend) or (is_friend and close):id="Sit"
    clip(a,id,rate,dt)
func swim(a,dt):
    a.wait-=dt
    a.call-=dt
    var phase=a.phase+t*.51
    var delta=a.target.distance_to(a.pos)
    var attracted=call_time>0.
    var speed=.0
    if a.fright>.0:
        speed=minf(2.21,delta*1.65)
    elif a.wait<.0 or attracted:
        if attracted:
            var f=a.index-3
            var p=lure.lerp(Vector2(20.,112.),.045)+Vector2.from_angle(f*2.38+t*.093)*(.49+.21*f)
            if not Geometry2D.is_point_in_polygon(p,shore):p=lure
            a.target=Vector3(p.x,.066,p.y)
            speed=clampf(delta*.75,.097,2.32)
            if a.call<0. and delta<5.:
                world.sound.at("duck",a.pos,.139,rng.randf_range(.84,1.21),42.)
                a.call=rng.randf_range(9.,18.)
        elif delta<.38:
            var pt=Vector2(a.home.x,a.home.z)+Vector2.from_angle(rng.randf_range(0.,TAU))*rng.randf_range(2.,8.)
            if Geometry2D.is_point_in_polygon(pt,shore):
                a.target=Vector3(pt.x,.066,pt.y)
                a.wait=rng.randf_range(1.1,3.)
        else:speed=.34+.12*sin(phase)
    var next=steer(a,dt,speed,.86,2.12)
    if Geometry2D.is_point_in_polygon(Vector2(next.x,next.z),shore):a.pos=next
    else:a.target=a.home
    a.pos.y=.067+sin(phase*5.)*.007
    a.model.rotation.x=(.018+.009*a.speed)*sin(phase*8.)
    a.model.rotation.z=.021*cos(phase*3.3)
    clip(a,"Peck" if a.speed<.08 and sin(phase*.58)>.64 else "Idle",.62,dt)
    var amp=.11+minf(.91,a.speed)
    wake_points[a.index-3]=Vector4(a.pos.x,a.pos.z,sin(a.yaw)*amp,cos(a.yaw)*amp)


func flock(a,dt,hero):
    var near=hero and world.screen in ["play","bus"] and hero.mode!=3
    var target_speed=absf(hero.ground_speed) if near else .0
    var radius=(3.12 if a.type==3 else 4.61)+minf(3.,target_speed*.23)
    if a.alarm<=.0 and a.flight<=.0 and near and (a.fright>.0 or hero.global_position.distance_to(a.pos)<radius):
        var dir=hero.global_position.direction_to(a.pos)
        dir.y=.0
        dir=dir.normalized().rotated(Vector3.UP,rng.randf_range(-.92,.92))
        var dest=a.pos+dir*(rng.randf_range(6.,12.)+.40*target_speed)
        a.launch=a.pos
        a.target=nav.safe_point(dest,4.)
        if a.target.distance_to(a.pos)>19.:a.target=a.home
        a.air_time=rng.randf_range(2.23,3.83)
        a.flight=a.air_time
        a.height=rng.randf_range(2.9,6.96)
        a.alarm=a.air_time+2.1
        if noise<=0.:
            noise=1.8
            world.sound.at("wings",a.pos,.241,rng.randf_range(.87,1.08),27.)
            world.moments.caption("一阵扑翅声")
    a.alarm-=dt
    a.wait-=dt
    if a.flight>.0:
        a.flight=maxf(.0,a.flight-dt)
        var f=1.-a.flight/a.air_time
        var last=a.pos
        var offset=Vector3(1.41*cos(a.phase),a.height,1.48*sin(a.phase))
        var next=a.launch.lerp(a.target,f)+offset*sin(f*PI)
        next.y=nav.floor_height(next)+.013+a.height*(1.-pow(absf(f*2.-1.),2.5))
        a.yaw=world.journey.face(last,next)
        a.pos=next
        a.model.rotation.x=lerpf(-.39,.36,f)
        a.shade.visible=false
        clip(a,"Glide" if f>.47 and f<.76 else "Fly",1.28,dt)
        if a.flight<=.0:
            a.model.rotation.x=.0
            a.wait=rng.randf_range(1.,3.)
    else:
        var speed=.0
        if a.wait<.0:
            if a.target.distance_to(a.pos)<.21:
                a.wait=rng.randf_range(1.,3.2)
                wander(a,4.9)
            else:speed=.49 if a.type==3 else .362
        var next=steer(a,dt,speed,1.4,5.2)
        if nav.valid(next):a.pos=next
        else:a.target=a.pos
        a.pos.y=nav.floor_height(a.pos)+.009
        a.shade.visible=true
        clip(a,"Walk" if speed>.01 else ("Peck" if sin(t*1.2+a.phase)>.07 else "Idle"),1.,dt)
func companion():
    if not follower:return
    var hero=world.player
    var p=hero.global_position
    var gap=follower.pos.distance_to(p)
    if gap>36. or hero.mode or world.traffic.player_aboard or hero.global_position.y>2.2:
        var friend=follower
        follower=null
        friend.home=CAT_HOMES[friend.type]
        friend.target=friend.pos
        friend.wait=6.
        if gap>36.:
            friend.pos=friend.home
            friend.target=friend.home
            if friend.actor:friend.actor.reset_physics_interpolation()
        world.announce(friend.name_+"停在了身后，回头看看它吧")
        return
    if not trace.size() or p.distance_to(trace[-1])>.655:trace.append(p)
    if trace.size()>63:trace.pop_front()
func focus_pet(dt):
    if camera_time<=0. or not pet_focus or not world.player or world.screen!="play":return
    var p=world.player
    if p.ground_speed>.91 or p.mode!=0:
        camera_time=.0
        return
    var cam=world.camera
    var pivot=pet_focus.pos+Vector3.UP*.26
    var right=p.right(p.heading)
    var eye=pivot+right*1.76+Vector3.UP*.55+p.forward(p.heading)*.39
    var q=PhysicsRayQueryParameters3D.create(pivot,eye,1,[p.get_rid()])
    var hit=cam.get_world_3d().direct_space_state.intersect_ray(q)
    if hit:eye=pivot.lerp(hit.position,.92)
    if eye.distance_to(pivot)>.14:
        var target=Transform3D(Basis.IDENTITY,eye).looking_at(pivot-p.forward(p.heading)*.32+Vector3.UP*.244)
        var fade=smoothstep(0.,.44,camera_time)*(1.-smoothstep(2.28,2.72,camera_time))
        cam.global_transform=cam.global_transform.interpolate_with(target,fade)
        cam.fov=lerpf(cam.fov,46.,fade)
    camera_time-=dt
func _physics_process(dt):
    if not loaded or world.frozen:return
    t+=dt
    noise-=dt
    call_time-=dt
    tap_cooldown-=dt
    frame+=1
    if frame<4 or frame%11==0:
        var eye=world.camera.global_position
        var quality=world.climate.quality
        for a in animals:
            var d=eye.distance_squared_to(a.pos)
            var range_m=([36.,51.,66.,86.][quality] if a.type in [3,4] else [56.,75.,98.,138.][quality])
            if a.near and d>(range_m+13.)*(range_m+13.):
                a.actor.hide()
                a.near=false
                living.erase(a)
            elif not a.near and d<range_m*range_m:wake(a)
    companion()
    for a in living:
        a.fright=maxf(.0,a.fright-dt)
        a.flinch=maxf(.0,a.flinch-dt)
        a.actor.rotation.z=sin(a.flinch*19.)*a.flinch*.71
        if a.type<3:cat(a,dt)
        elif a.type==5:swim(a,dt)
        else:flock(a,dt,world.player)
        a.actor.position=a.pos
        a.actor.rotation.y=a.yaw
    if frame%2==0:world.atmosphere.materials[2].set_shader_parameter("fowl",wake_points)
func _process(dt):
    if not world.frozen:focus_pet(dt)

