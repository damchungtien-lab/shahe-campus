extends Node3D
## Free-roam actions. Only sample the physics space on a fixed step, after
## locomotion and the animation rig. UI, sport and instrument input take priority.
const Prop=preload("res://scripts/loose_prop.gd")
const UP=Vector3.UP
const PLACES=[
    ["ball",3.28,267.69],["box",4.65,267.69],["water",5.97,267.69],
    ["ball",263.8,164.6],["water",264.8,164.6],["box",15.,261.25],
    ["ball",379.,331.],["water",377.7,331.],["box",109.,-8.]]
var world
var hero
var props=[]
var held
var nearby
var last
var hint:=""
var request:=""
var action:=""
var elapsed:=.0
var straighten:=false
var touched:=false
var left:=false
var previous_fist:Vector3
var hits:=0
var ball_contacts:=0
var blocked:=0
var passes:=0
var drinks:=0
var bounce_count:=0
var last_vy:=.0
var lift_origin:Vector3

func setup(root):
    world=root
    hero=root.player
    process_physics_priority=12

func reset():
    interrupt()
    if props.is_empty():
        for row in PLACES:
            var prop=Prop.new()
            add_child(prop)
            prop.setup(row[0],Vector3(row[1],.43,row[2]))
            props.append(prop)
    else:
        for prop in props:prop.restore()
    last=null
    hits=0
    ball_contacts=0
    passes=0
    drinks=0
    blocked=0
    bounce_count=0

func busy()->bool:
    return held!=null or action!=""

func eligible()->bool:
    return hero.mode==0 and not (hero.in_seat or hero.street.active or hero.water.active or hero.parkour.active or hero.dancing or world.course.running or world.athletics.active or world.life.stun>0. or world.life.timer>0.)

func input(e)->bool:
    if not eligible():return false
    var cmd=""
    if e is InputEventKey and e.pressed and not e.echo:
        var code=e.physical_keycode if e.physical_keycode else e.keycode
        if code==KEY_U:cmd="place" if held else "lift"
        elif code==KEY_K:cmd="use"
        elif code==KEY_X and held:cmd="drop"
    elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
        cmd="use"
    if cmd=="":return false
    if action=="" or cmd=="drop":request=cmd
    return true

func end_action():
    action=""
    if straighten and hero.crouching:hero.change_height(false)
    straighten=false

func interrupt():
    request=""
    if hero:hero.figure.manual_grip=Vector2(-1.,-1.)
    hint=""
    nearby=null
    end_action()
    if held:drop(hero.velocity)

func drop(v:Vector3,pass_ball:=false):
    held.release(v,pass_ball)
    held=null

func accessible(obj)->bool:
    var at=hero.global_position
    var d=obj.position-at
    if d.y<-.18 or d.y>1.65 or Vector2(d.x,d.z).length()>1.48:return false
    if d.dot(hero.forward(hero.heading))<-.12 or obj.linear_velocity.length()>2.7:return false
    return world.life.clear_line(at+UP*(.86 if hero.crouching else 1.21),obj.position,5)

func begin(cmd:String):
    if cmd=="drop":
        interrupt()
        return
    if not hero.is_on_floor() or (hero.ground_speed>3.45 and not held):return
    if cmd=="lift":
        if not nearby or not accessible(nearby):
            world.announce("面向身旁的篮球、水壶或快递箱，再按 U")
            return
        held=nearby
        last=held
        lift_origin=held.position
        held.grasp()
        last_vy=.0
    if cmd=="use":
        if not held:cmd="jab"
        elif held.kind=="ball":cmd="pass"
        elif held.kind=="box":cmd="place"
        elif held.portions>0:cmd="drink"
        else:
            world.announce("水壶已空")
            return
    if cmd in ["lift","place"] and not hero.crouching and (cmd=="place" or held.position.y-hero.position.y<.7):
        straighten=hero.change_height(true)
    hero.gesture_time=.0
    action=cmd
    elapsed=.0
    touched=false
    if action=="jab":
        left=not left
        previous_fist=hero.figure.shoulder(left)

# Swept volume and a final overlap check (cast_motion skips initial overlaps).
# If the object cannot follow, leave it on the last clear side of the obstacle.
func sweep_query():
    var query=PhysicsShapeQueryParameters3D.new()
    query.shape=held.shape
    query.exclude=[hero.get_rid(),held.get_rid()]
    query.collision_mask=Prop.MASK
    query.transform=held.transform
    return query

# A carried carton reaches a wall before the carrier does. Stop horizontal
# travel on contact without cancelling gravity or locking the player in place.
func limit_walk(v:Vector3,dt:float)->Vector3:
    var planar=Vector3(v.x,0,v.z)
    if action=="lift":return UP*v.y
    if not held or planar.length_squared()<.0001:return v
    var query=sweep_query()
    query.motion=planar*dt
    var safe=get_world_3d().direct_space_state.cast_motion(query)[0]
    if safe<1.:
        blocked+=1
        return planar*maxf(0.,safe-.08)+UP*v.y
    return v

func follow_grip(target:Vector3,rotation_:Basis,dt:float)->bool:
    var query=sweep_query()
    query.motion=held.position.move_toward(target,dt*5.8)-held.position
    var space=get_world_3d().direct_space_state
    var fraction=space.cast_motion(query)[0]
    var result=Transform3D(held.basis.orthonormalized().slerp(rotation_,minf(1.,dt*15.)),held.position+query.motion*fraction)
    query.motion=Vector3.ZERO
    query.transform=result
    if space.intersect_shape(query,1).is_empty():held.transform=result
    return held.position.distance_to(target)<.26 or (action=="lift" and elapsed<.38) or (fraction>.999 and held.position.distance_to(target)<.42)

func carry(dt:float):
    var f=hero.forward(hero.heading)
    var r=hero.right(hero.heading)
    var bottle=held.kind=="water"
    var side=.229 if bottle else .0
    # Follow the animated torso throughout the crouch/stand crossfade.
    var shoulders=(hero.figure.shoulder(true)+hero.figure.shoulder(false))*.5
    var height=clampf(shoulders.y-hero.position.y-.276,.57,1.115)
    var front=.46 if bottle else .584
    var tilt=.0
    if action=="place":
        height=lerpf(height,.18,smoothstep(.0,.32,elapsed))
        front+=.15
    if action=="drink":
        var t=smoothstep(.0,.37,elapsed)*(1.-smoothstep(.75,1.09,elapsed))
        side*=1.-t
        height+=.445*t
        front-=.203*t
        tilt=1.26*t
    if action=="pass":
        var t=smoothstep(.0,.19,elapsed)
        front+=.156*t
        height+=.239*t
    var dest=hero.position+UP*height+r*side+f*front
    if action=="lift":dest=lift_origin.lerp(dest,smoothstep(.155,.386,elapsed))
    if not follow_grip(dest,Basis(r,tilt)*Basis(UP,hero.heading),dt):
        blocked+=1
        interrupt()
        world.announce("前方空间不足，已松手")
        return
    var width=.218 if held.kind=="box" else .114
    var weight=smoothstep(.0,.17,elapsed) if action=="lift" else 1.
    hero.figure.reach_world(held.position+r*(.044 if bottle else width),weight,false)
    if not bottle:hero.figure.reach_world(held.position-r*width,weight,true)
    if action=="lift" and elapsed>=.4:end_action()
    elif action=="place" and elapsed>=.32:
        drop(hero.velocity)
        end_action()
    elif action=="pass" and elapsed>=.19:
        var pitch=clampf(hero.view_pitch+.27,-.55,1.15)
        drop(hero.velocity+(f*cos(pitch)+UP*sin(pitch))*7.6,true)
        passes+=1
        end_action()
    elif action=="drink" and elapsed>=1.09:
        held.portions-=1
        drinks+=1
        world.life.heal(4.)
        world.announce("喝了一口水   ·   剩余 %d 口"%held.portions)
        end_action()

# Residents have animated route controllers rather than physics bodies. Sweep
# against their upright capsule and reject contacts on the far side of a wall.
func contact(a:Vector3,b:Vector3,radius:float):
    var best=null
    var distance=INF
    for p in world.people.live:
        if p.claimed or p.bike or p.type=="sit" or not p.actor or not p.actor.visible:continue
        var origin=p.actor.position
        if origin.distance_squared_to(b)>4.5:continue
        var pair=Geometry3D.get_closest_points_between_segments(a,b,origin+UP*.31,origin+UP*1.48)
        if pair[0].distance_to(pair[1])>.268+radius:continue
        var d=a.distance_squared_to(pair[0])
        if d>=distance or not world.life.clear_line(a,pair[1],5):continue
        best=p
        distance=d
    return best

func jab():
    var figure=hero.figure
    var start=figure.shoulder(left)
    var f=hero.forward(hero.heading)
    var reach=smoothstep(.07,.196,elapsed)*(1.-smoothstep(.213,.425,elapsed))
    var target=start+f*(.22+.54*reach)-UP*(.18-.073*reach)+hero.right(hero.heading)*(.166 if left else -.166)
    var wall=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start,target+f*.09,5,[hero.get_rid()]))
    if wall:target=wall.position.move_toward(start,.09)
    var weight=smoothstep(0.,.078,elapsed)*(1.-smoothstep(.28,.49,elapsed))
    figure.reach_world(target,weight,left)
    figure.reach_world(figure.shoulder(not left)+f*.246-UP*.205,weight*.9,not left)
    var fist=figure.rig.to_global(figure.rig.get_bone_global_pose(7 if left else 13).origin)+f*.061
    if not touched and elapsed>=.1 and elapsed<=.24:
        var p=contact(previous_fist,fist,.092)
        if p and p.grace<=.0 and f.dot(p.actor.position-hero.position)>.35 and world.life.clear_line(start,p.actor.position+UP*1.18,5):
            touched=true
            hits+=1
            world.life.affect(p,f*2.27,9.,.51)
            world.life.incident(1,"与行人发生冲突")
            world.sound.emit("bump",.135,1.1)
    previous_fist=fist
    if elapsed>=.51:end_action()

func update_prop(obj):
    if obj.position.y< -12.:
        obj.restore()
        return
    if obj==last and obj.kind=="ball":
        if last_vy< -.6 and obj.linear_velocity.y>.48:
            bounce_count+=1
            if hero.position.distance_squared_to(obj.position)<180.:world.sound.at("bump",obj.position,.14,1.4)
        if absf(obj.linear_velocity.y)>.2:last_vy=obj.linear_velocity.y
    if obj.thrown:
        if obj.linear_velocity.length()<1.:obj.thrown=false
        else:
            var p=contact(obj.previous,obj.position,.12)
            if p:
                var n=(obj.position-p.actor.position)*Vector3(1,0,1)
                n=n.normalized()
                if obj.linear_velocity.dot(n)<0.:
                    var speed=-obj.linear_velocity.dot(n)
                    obj.linear_velocity=obj.linear_velocity.bounce(n)*.51
                    obj.thrown=false
                    ball_contacts+=1
                    if speed>2. and p.grace<=.0:
                        world.life.affect(p,-n*.84,0.,.26)
                        world.sound.emit("bump",.102,1.22)
    obj.previous=obj.position

func _physics_process(dt:float):
    if not world:return
    var paused=world.frozen or not world.journey.active
    for obj in props:
        if obj!=held:obj.pause_motion(paused)
    if paused:
        request=""
        return
    var available=eligible() and world.screen=="play"
    if not available:interrupt()
    nearby=null
    var nearest=INF
    for obj in props:
        if obj==held:continue
        update_prop(obj)
        if held or not accessible(obj):continue
        var dist=obj.position.distance_squared_to(hero.position)
        if dist<nearest:
            nearest=dist
            nearby=obj
    hint=""
    if not available:return
    if request!="":
        begin(request)
        request=""
    elapsed+=dt
    if action=="jab":jab()
    elif held:carry(dt)
    var grip=Vector2(-1.,-1.)
    if action=="jab":grip=Vector2(1.1,1.1)
    elif held:
        if held.kind=="water":grip.y=.82
        elif held.kind=="ball":grip=Vector2(.36,.36)
        else:grip=Vector2(.22,.22)
    hero.figure.manual_grip=grip
    if held:
        var use={"ball":"传球","water":"喝水","box":"放下"}[held.kind]
        hint=held.label+"      U   放下      X   松手      左键 / K   "+use
    elif nearby:hint="U   拿起"+nearby.label+"      F1   操作"

func inspect()->Dictionary:
    var obj=last if last else nearby
    return {"carried":held.kind if held else "","near_prop":nearby.kind if nearby else "",
        "manual":action,"hits":hits,"ball_contacts":ball_contacts,"prop_passes":passes,"drinks":drinks,
        "obstructed":blocked,"prop_bounces":bounce_count,"prop_y":obj.position.y if obj else -1.,
        "prop_z":obj.position.z if obj else -1.,"prop_speed":obj.linear_velocity.length() if obj else .0}
