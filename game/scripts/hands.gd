extends Node3D
## Free-roam actions. Only sample the physics space on a fixed step, after
## locomotion and the animation rig. UI, sport and instrument input take priority.
const Prop=preload("res://scripts/loose_prop.gd")
const UP=Vector3.UP
# Stable site and item keys are used in save files. Each row lists the first
# item at the travel destination and the others along the same pavement.
const SITES=[
    ["bell","世纪之钟",267.69,["ball",3.28],["box",4.65],["water",5.97]],
    ["court","东篮球场",164.6,["ball",263.8],["water",264.8]],
    ["track","田径场",331.,["water",377.7],["ball",379.]],
    ["library","图书馆圆庭",-8.,["book",107.8],["box",109.]],
    ["east","东区食堂",-129.,["bread",435.],["water",436.15]],
    ["west","西区食堂",-291.,["bread",-262.],["water",-260.85]],
    ["coffee","树影咖啡",110.2,["bread",181.5],["book",182.65]],
    ["lake","南湖岸边",146.,["book",-7.],["water",-8.2]],
    ["class","一号教学楼",304.25,["book",86.6],["water",85.4]],
    ["apron","航空展坪",91.,["book",371.],["water",372.2]],
    ["post","摄影社旁",261.25,["box",15.],["book",16.2]]]
const NOTES={
    "library":["在南湖看晚霞，记得带上相机。","南湖岸边",-7.,146.],
    "coffee":["钟声响起时，从广场向北拍。","世纪之钟",2.65,268.8],
    "lake":["听说有人把飞行的愿望写在展坪。","航空展坪",371.,91.],
    "class":["课后去圆庭看一眼穹顶。","图书馆圆庭",116.,-8.],
    "apron":["去找那架停在校园里的老飞机。","老校机",444.,-4.],
    "post":["从南岸拍一张天空的倒影。","天空之镜",0.,43.]}
const CAPACITY=6
var bag=[]
var spent=[]
var selected_item
var basketball=preload("res://scripts/pickup_ball.gd").new()
var gym=preload("res://scripts/training_yard.gd").new()
var guarding:=false
var buffered:=false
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
    add_child(gym)
    basketball.setup(self)

func reset():
    interrupt()
    gym.reset()
    bag.clear()
    spent.clear()
    selected_item=null
    if props.is_empty():
        for i in SITES.size():
            var site=SITES[i]
            for item in site.slice(3):
                var prop=Prop.new()
                add_child(prop)
                prop.site=i
                prop.uid=site[0]+"."+item[0]
                prop.setup(item[0],Vector3(item[1],.43,site[2]))
                props.append(prop)
    else:
        for prop in props:prop.restore()
    basketball.reset()
    load_items(world.journey.state.inventory)
    last=null
    hits=0
    ball_contacts=0
    passes=0
    drinks=0
    blocked=0
    bounce_count=0

func used()->int:
    var n=0
    for item in bag:n+=item.slots()
    return n

func save_items():
    var data={"packed":[],"spent":[],"water":{}}
    for item in bag:data.packed.append(item.uid)
    for item in spent:data.spent.append(item.uid)
    for item in props:
        if item.kind=="water":data.water[item.uid]=item.portions
    world.journey.state.inventory=data

func load_items(data):
    if not data is Dictionary:return
    var index={}
    var water=data.get("water",{})
    for item in props:
        index[item.uid]=item
        if item.kind=="water" and water is Dictionary:
            var n=water.get(item.uid,3)
            if n is float or n is int:item.portions=clampi(int(n),0,3)
    for key in ["spent","packed"]:
        var ids=data.get(key,[])
        if not ids is Array:continue
        for id in ids:
            if not id is String or not index.has(id):continue
            var item=index[id]
            if not item.visible:continue
            if key=="spent":
                if item.kind!="bread":continue
                spent.append(item)
            else:
                if not item.slots() or used()+item.slots()>CAPACITY:continue
                bag.append(item)
            item.grasp()
            item.hide()

func bag_rows():
    return [held]+bag if held else bag

func bag_reason(item)->String:
    if not item:return "靠近物品按 U 拿起，再打开背包。"
    if not eligible() or action!="" or not hero.is_on_floor():return "请在步行站稳后整理背包。"
    if world.armory.active>=0:return "请先按 0 收起手中的装备。"
    if held and held!=item:return "手里还有"+held.label+"，请先收好或放下。"
    if not item.slots():return "快递箱过大，只能手抱。"
    if item==held and used()+item.slots()>CAPACITY:return "空间不足，先取出一件物品。"
    return ""

func transfer(i:int):
    var rows=bag_rows()
    if i<0 or i>=rows.size():return
    var item=rows[i]
    if bag_reason(item)!="":return
    selected_item=item
    world.back()

# Only run after returning to the physics loop. A blocked withdrawal leaves
# the original rigid body in the bag, so a retry cannot duplicate it.
func finish_transfer():
    var item=selected_item
    selected_item=null
    if not item or not bag_rows().has(item) or bag_reason(item)!="":return
    if item==held:
        held=null
        item.hide()
        bag.append(item)
        world.announce("已收好"+item.label+"   ·   背包 %d / %d"%[used(),CAPACITY])
    else:
        var front=hero.forward(hero.heading)
        var pos=hero.position+UP*(.64 if hero.crouching else 1.08)+front*.56
        var query=PhysicsShapeQueryParameters3D.new()
        query.shape=item.shape
        query.exclude=[hero.get_rid(),item.get_rid()]
        query.collision_mask=Prop.MASK
        query.transform=Transform3D(Basis(UP,hero.heading),pos)
        query.margin=.01
        if not world.life.clear_line(pos-front*.56,pos,5) or not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
            world.announce("前方空间不足，物品仍在背包中")
            return
        bag.erase(item)
        held=item
        last=item
        item.transform=query.transform
        item.reset_physics_interpolation()
        item.show()
        world.announce("已取出"+item.label+"   ·   左键或 K "+Prop.USE[item.kind])
    world.journey.pending_save=.65
    world.sound.emit("mail",.09)

func site_pin(i:int)->Array:
    var site=SITES[i]
    var names=PackedStringArray()
    var dest=Vector3(site[3][1],.21,site[2]+1.)
    var found=false
    for item in props:
        if item.site!=i:continue
        if not item.visible or item==held or item.position.distance_to(item.home)>1.5:continue
        names.append(item.label)
        if not found:
            dest.x=item.position.x
            dest.z=item.position.z+1.
            found=true
    return [site[1]+"   ·   "+("、".join(names) if found else "已取走"),dest,PI]

func busy()->bool:
    return held!=null or action!=""

func eligible()->bool:
    return hero.mode==0 and not (hero.in_seat or hero.street.active or hero.water.active or hero.parkour.active or hero.dancing or world.course.running or world.athletics.active or world.life.stun>0. or world.life.timer>0.)

func input(e)->bool:
    if not eligible():return false
    if held and held.kind=="ball" and basketball.input(e):return true
    var cmd=""
    if e is InputEventKey and e.pressed and not e.echo:
        var code=e.physical_keycode if e.physical_keycode else e.keycode
        if code==KEY_U:cmd="place" if held else "lift"
        elif code==KEY_K:cmd="use"
        elif code==KEY_X and held:cmd="drop"
    elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
        cmd="use"
    if cmd=="":return false
    if action=="jab" and cmd=="use" and elapsed>.265:
        buffered=true
        return true
    if action=="" or cmd=="drop":request=cmd
    return true

func end_action():
    basketball.interrupt()
    if held and held.kind=="water":held.open_lid(.0)
    action=""
    if straighten and hero.crouching:hero.change_height(false)
    straighten=false

func interrupt():
    request=""
    guarding=false
    buffered=false
    selected_item=null
    if hero and hero.parkour.climb.stage=="":hero.figure.manual_grip=Vector2(-1.,-1.)
    hint=""
    nearby=null
    if basketball.free:held=null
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
            world.announce("面向身旁的物品，再按 U   ·   M 地图查找物品")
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
        elif held.kind=="book":
            var note=NOTES[SITES[held.site][0]]
            world.announce(note[0])
            world.journey.mark(Vector3(note[2],.21,note[3]),note[1])
            return
        elif held.kind=="bread":cmd="eat"
        elif held.portions>0:cmd="drink"
        else:
            world.announce("水壶已空   ·   按 M 再按 F3 找饮水点")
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
    if basketball.free or not held or planar.length_squared()<.0001:return v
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
    var bottle=held.kind in ["water","bread"]
    var side=.229 if bottle else .0
    # Follow the animated torso throughout the crouch/stand crossfade.
    var shoulders=(hero.figure.shoulder(true)+hero.figure.shoulder(false))*.5
    var height=clampf(shoulders.y-hero.position.y-.276,.57,1.115)
    var front=.46 if bottle else .584
    var tilt=.0
    if action=="place":
        height=lerpf(height,.18,smoothstep(.0,.32,elapsed))
        front+=.15
    if action in ["drink","eat"]:
        var t=smoothstep(.0,.37,elapsed)*(1.-smoothstep(.75,1.09,elapsed))
        side*=1.-t
        height+=.445*t
        front-=.203*t
        tilt=(1.26 if held.kind=="water" else .38)*t
    if action=="pass":
        var t=smoothstep(.0,.19,elapsed)
        front+=.156*t
        height+=.239*t
    var dest=hero.position+UP*height+r*side+f*front
    if held.kind=="water":
        var lid=.0
        if action=="drink":lid=smoothstep(.0,.22,elapsed)*(1.-smoothstep(.8,1.09,elapsed))
        if action=="refill":lid=smoothstep(.0,.24,elapsed)*(1.-smoothstep(1.34,1.65,elapsed))
        held.open_lid(lid)
    if action=="refill":
        dest=world.daily.taps.fill_pose(dest,elapsed)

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
    if action=="refill":
        if not world.daily.taps.flow(held,elapsed):end_action()
    elif action=="lift" and elapsed>=.4:end_action()
    elif action=="place" and elapsed>=.32:
        drop(hero.velocity)
        end_action()
    elif action=="pass" and elapsed>=.19:
        var pitch=clampf(hero.view_pitch+.27,-.55,1.15)
        drop(hero.velocity+(f*cos(pitch)+UP*sin(pitch))*7.6,true)
        passes+=1
        end_action()
    elif action=="eat" and elapsed>=1.09:
        spent.append(held)
        held.hide()
        held=null
        world.daily.restore(27.,.0,12.)
        world.life.heal(12.)
        world.announce("吃完了面包")
        end_action()
    elif action=="drink" and elapsed>=1.09:
        held.portions-=1
        drinks+=1
        world.daily.restore(.0,24.,8.)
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
        if gym.touch(self,previous_fist,fist):touched=true
        var p=null if touched or gym.active else contact(previous_fist,fist,.092)
        if p and p.grace<=.0 and f.dot(p.actor.position-hero.position)>.35 and world.life.clear_line(start,p.actor.position+UP*1.18,5):
            touched=true
            hits+=1
            world.life.affect(p,f*2.27,9.,.51)
            world.life.incident(1,"与行人发生冲突")
            world.sound.emit("bump",.135,1.1)
    previous_fist=fist
    if elapsed>=.51 or (elapsed>=.411 and buffered):
        end_action()
        if buffered:request="use"
        buffered=false

func guard_pose():
    var f=hero.forward(hero.heading)
    for side in [true,false]:
        var pos=hero.figure.shoulder(side)+f*.29+UP*.124
        pos+=hero.right(hero.heading)*(.099 if side else -.099)
        hero.figure.reach_world(pos,1.,side)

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
        if obj.visible and (obj!=held or basketball.free):obj.pause_motion(paused)
    if paused:
        request=""
        return
    basketball.track(dt)
    var available=eligible() and world.screen=="play"
    if not available:interrupt()
    nearby=null
    var nearest=INF
    for obj in props:
        if obj==held or not obj.visible:continue
        update_prop(obj)
        if held or not accessible(obj):continue
        var dist=obj.position.distance_squared_to(hero.position)
        if dist<nearest:
            nearest=dist
            nearby=obj
    hint=""
    if not available:return
    if world.armory.active>=0:
        guarding=false
        request=""
        return
    if selected_item:finish_transfer()
    if request!="":
        begin(request)
        request=""
    elapsed+=dt
    guarding=not busy() and hero.is_on_floor() and not hero.crouching and Input.is_action_pressed("guard")
    gym.tick(self,dt)
    if action=="jab":jab()
    elif action=="sip":world.daily.taps.sip(elapsed)
    elif held:basketball.controls(dt)
    elif guarding:guard_pose()
    var grip=Vector2(-1.,-1.)
    if action=="jab" or guarding:grip=Vector2(1.1,1.1)
    elif held:
        if held.kind=="water":grip.y=.82
        elif held.kind=="ball":grip=Vector2(.36,.36)
        else:grip=Vector2(.22,.22)
    hero.figure.manual_grip=grip
    if action=="sip":hint="正在捧水喝      移动中断"
    elif action=="refill":hint="正在接水      移动或 X   中断"
    elif held and held.kind=="ball":
        if action=="dribble":hint="连续运球   ·   松开 Y 收球      X   松手"
        elif action=="aim_ball":hint="瞄向篮筐   ·   绿区松开左键投篮      X   松手"
        else:hint="篮球      按住 Y 运球      长按左键投篮      K 传球      O 背包      U 放下"
    elif held:
        var use=Prop.USE[held.kind]
        hint=held.label+"      O   背包      U   放下      X   松手      左键 / K   "+use
    elif nearby:hint="U   拿起"+nearby.label+"      F1   操作"
    else:
        hint=gym.hint(hero)
        if guarding and hint=="":hint="拳击防守    ·    松开 Y 解除"

func inspect()->Dictionary:
    var obj=last if last else nearby
    return {"packed":bag.size(),"capacity_used":used(),"spent_food":spent.size(),
        "first_packed":bag[0].uid if bag else "","water_left":held.portions if held and held.kind=="water" else -1,
        "carried":held.kind if held else "","near_prop":nearby.kind if nearby else "",
        "manual":action,"hits":hits,"ball_contacts":ball_contacts,"prop_passes":passes,"drinks":drinks,
        "obstructed":blocked,"prop_bounces":bounce_count,"prop_y":obj.position.y if obj else -1.,
        "prop_z":obj.position.z if obj else -1.,"prop_speed":obj.linear_velocity.length() if obj else .0}
