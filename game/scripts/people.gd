extends Node3D
## All residents keep their destination, job, activity, route and clock beyond
## the visible radius. Only nearby residents need a skinned mesh and full IK.
const Blocks=preload("res://scripts/blocks.gd")
const Shapes=preload("res://scripts/objects.gd")
const Person=preload("res://scripts/person.gd")
const Vehicle=preload("res://scripts/vehicle.gd")
const FIRST=["安然","嘉宁","子昂","子言","云舒","新远","小砚","雨桐","青禾","星野","明心","思齐","一航","北辰","子沐","知恬","晨曦","清晖","亦可","望舒","星言","南溪","泽宁","向晚","晨露"]
const LAST=["刘","范","陶","陆","曹","周","邢","方","吴","郭","赵","许","程","黄","蒋","李","罗","苏","顾","马","徐","唐","陈","韩","易","袁","王","蔡","任"]
const HOME=["east1","east2","east3","east4","west6","west9","west11"]
const COURSES=["teaching1","teaching2","teaching3","teaching4","teaching5","lab1","lab3","lab7","lab8","lab9","A","B","C","F","west1"]
const BREAK=["read","library","library","plane","court","lake","prism","pool","track","gym","green","tree","cafe","north_walk","mail","resort","school"]
const ZONES=[
    ["south","north_walk","bell","teaching1","teaching2","teaching4","mail","lab1","lab3"],
    ["bell","north_walk","teaching3","lake","tree","teaching2","corridor","lab7"],
    ["prism","pool","library","gatehouse","A","B","C","read"],
    ["east1","east2","east3","east4","eastfood","shop","east","school","plane","court"],
    ["gym","court","track","arts","plane","teaching4","cafe"],
    ["westhall","west11","west6","west9","conference","north","west","lab9","west1"],
    ["read","library","pool","teaching3","tree","lake","bell","cafe"],
    ["south","north_walk","bell","teaching1","teaching2","mail","lab1","teaching5"]]
var world
var nav
var rng=RandomNumberGenerator.new()
var people=[]
var live=[]
var ticks=0
var quality:=2
var talking=null
var t:=0.
var active_count:=0
var observers:={}
var buckets={}
var asleep:=false
var last_clock:=-1.
var hide_speed:=0.
class Resident:
    var index:int
    var full_name:String
    var accent:int
    var skin:String
    var type:="walker"
    var role:=""
    var base:int
    var campus:int
    var destination:int
    var from_place:int
    var near_group:=-1
    var route
    var along:=0.
    var pace:=1.4
    var velocity:=0.
    var where:=Vector3.ZERO
    var previous:=Vector3.ZERO
    var travel:=Vector3.FORWARD
    var offset:=0.
    var sign:=1.
    var skew:=0.
    var avoid_time:=.0
    var detour=Vector3.ZERO
    var bypass:=.0
    var side_step=Vector3.ZERO
    var pause:=0.
    var greeting:=0.
    var distraction:=0.
    var homebody:=false
    var night:=false
    var activity:="走走"
    var act:="walk"
    var assigned:=""
    var chat_lines=[]
    var actor:Node3D
    var figure
    var bike
    var offset_hit:=Vector3.ZERO
    var shove:=Vector3.ZERO
    var health:=100.
    var stunned:=.0
    var down=null
    var alarm:=.0
    var escape:=Vector3.ZERO
    var witness=.0
    var look_here=Vector3.ZERO
    var tending=.0
    var concern=.0
    var at_fault=false
    var armed_injury=false
    var checked_on=false
    var hurt:=.0
    var grace:=.0
    var ride_style:="bike"
    var claimed:=false
    var protest:=0.
    var missing:=""
    var rejoin:=0.
    var kerb:=Vector3.ZERO
    var shadow
    var active:=true
    var flower:=false
    var hidden_time:=0.
    var phototime:=0.
    var initial_heading:=0.
    var angle:=0.
    var velocity_k:=0.
    var hand:=""
    var interest:=""
    var stride:=0.
    var tick_time:=0.
    var avoid:=0.
    func greeting_name()->String:return full_name

func choose(array):return array[rng.randi_range(0,array.size()-1)]
func pick_id(array)->int:return nav.ids[choose(array)]
func new_human():
    var p=Resident.new()
    p.index=people.size()
    p.full_name=choose(LAST)+choose(FIRST)
    p.accent=1+rng.randi_range(0,46)
    p.skin=choose(Person.STYLES)
    p.pace=rng.randf_range(1.17,1.74)
    p.skew=rng.randf_range(-.38,.49)
    p.night=(p.index%11==0 or p.index%13==0)
    p.base=pick_id(HOME)
    p.campus=pick_id(COURSES)
    p.offset=rng.randf_range(.026,.651)
    p.stride=rng.randf_range(0.,TAU)
    p.hand=choose(["","","","phone","book","latte","","camera"])
    p.interest=choose(["天文社","摄影社","学生合唱团","跑团","滑翔机社","校报","志愿队","读书会","话剧社","乐队"])
    people.append(p)
    return p

func populate(root):
    world=root
    nav=root.nav
    rng.seed=19490715
    # Seven permanent correspondents serve as shortcuts into free-roam stories.
    correspondent("post","陆遥","lu",Vector3(13.49,.111,261.25),-.94,"摄影社","camera",["你好，我叫陆遥。你有没有注意过，钟的影子每天都落在不同的砖缝上？","我在帮毕业生做一本沙河相册。先从这里开始吧，把校钟完整地收进取景框。"])
    correspondent("shelf","顾明","shu",Vector3(111,.121,-8),2.19,"读书会","book",["穹顶下的脚步声，听上去像雨点。","书里夹着一张没寄出的明信片，上面只写了四个字，去看南湖。"])
    correspondent("lake","周小满","an",Vector3(-6.2,.108,149.15),2.83,"动物观察组","",["我每天带着本子来湖边数鸭子。今天的记录有点乱，橘子又踩到纸上了。","它是一只很有主见的猫。蹲下来和它打个招呼，也许它会陪你走一段。"])
    correspondent("hangar","林展","cheng",Vector3(331,.113,85),-1.32,"滑翔机社","",["想看看图书馆的穹顶从天上看是什么样子吗？","试试我做的遥控滑翔机。沿着光圈飞一圈，别忘了在主楼上方看看远山。"])
    correspondent("runner","夏杉","you",Vector3(379.,.126,333.),.71,"校跑团","",["我们最近在给夜跑的人做一张手绘地图。","把西边的蓝道和东边的红跑道连起来，会是一条很漂亮的线。"])
    correspondent("concert","程音","lu",Vector3(268.5,.126,284.),.77,"青年乐团","",["这里有一架一直等着人的钢琴。","坐下试一试。按顺序弹出那五个音，小夜曲就会接着唱下去。"])
    correspondent("brew","沈禾","an",Blocks.position3(world.metadata.brew),-1.57,"咖啡志愿者","latte",["风从湖那边吹过来，连咖啡都凉得比平时快。","我最喜欢雨停的那几分钟。站在图书馆门口，能同时看见两片天空。"])
    for i in 364:
        var p=new_human()
        if i<224:
            p.near_group=i%ZONES.size()
            p.base=pick_id(ZONES[p.near_group])
        if i%13==6 or i%17==11:
            p.type="bike"
            p.ride_style=["bike","scooter","scooter_cream","bike"][p.index%4]
            p.pace=rng.randf_range(3.7,5.9)+(0. if p.ride_style=="bike" else 1.22)
            p.hand=""
        var src=p.base
        if p.type=="bike" and nav.anchors[src].id in ["read","arts"]:src=nav.ids["bell"]
        var dst=next_stop(p,src)
        send(p,src,dst,true)
    for i in 10:
        var p=new_human()
        p.type="track"
        p.hand=""
        p.along=rng.randf()*nav.track.total
        p.pace=rng.randf_range(2.57,4.18)
        p.offset=(i%5)*1.2
        p.route=nav.track
        p.destination=nav.ids["track"]
        p.activity="在操场跑步"
        p.where=p.route.at(p.along)
        p.travel=p.route.direction(p.along)
    for i in root.metadata.seats.size():
        if i%3!=0 or i==0:continue
        var place=root.metadata.seats[i]
        var p=new_human()
        p.type="sit"
        p.hand=""
        p.where=Vector3(place[0],place[1],place[2])
        p.initial_heading=place[3]
        p.travel=Vector3(sin(place[3]),0,cos(place[3]))
        p.activity="坐着歇脚"
        p.destination=nav.nearest(p.where)
        p.act="sit"
    library_visitors()
    print("Campus | ",people.size()," people, ",nav.anchors.size()," anchor points, ",nav.paths.size()," routes")

func library_visitors():
    for place in [[28.3,264.,2.4],[15.,248.,-.52],[32.,239.,-1.26],[-1.4,259.2,-.7],[-3.,259.4,1.61],[59.,48.,1.3],[18.9,31.,2.42],[18.6,-22.,2.14],[118.,17.,-.34],[90.,-19.,-1.51],[115.,-2.3,2.78],[403.2,31.7,1.89],[321.8,83.,1.61],[233.,158.,.91],[439.,7.,1.53],[119.,42.,-2.93],[2.,149.4,2.9],[8.,146.92,3.1],[76.,143.,-2.91],[253.,318.,2.74],[58.,-112.,2.93]]:
        var p=new_human()
        p.type="idle"
        p.where=nav.safe_point(Vector3(place[0],.118,place[1]),5.)
        p.initial_heading=place[2]
        p.travel=Vector3(sin(place[2]),0,cos(place[2]))
        p.activity=choose(["等同学","看风景","在拍照","听歌"])
        p.hand=choose(["phone","latte","camera","book",""])
        p.destination=nav.nearest(p.where)

func correspondent(id,name_,skin,place,angle,club,item,lines):
    var p=new_human()
    p.type="host"
    p.full_name=name_
    p.skin=skin
    p.role=id
    p.where=nav.safe_point(place,5.) if not id in ["concert","brew"] else place
    p.initial_heading=angle
    p.travel=Vector3(sin(angle),0,cos(angle))
    p.hand=item
    p.interest=club
    p.destination=nav.nearest(p.where)
    p.activity="等风来"
    p.chat_lines=lines
    observers[id]=p

func next_stop(p,old:int)->int:
    var clock=fposmod(world.atmosphere.clock+p.skew,24.)
    var target=-1
    if p.near_group>=0:
        target=pick_id(ZONES[p.near_group])
    elif clock<6.7 or clock>=22.6:target=p.base
    elif clock<8. or (clock>11.45 and clock<12.93) or (clock>17.44 and clock<18.8):
        target=nav.ids["eastfood"] if nav.anchors[p.base].pos.x>0 else nav.ids["westhall"]
    elif (clock<11.45 or (clock>13.1 and clock<17.24)) and rng.randf()<.82:target=p.campus
    else:target=pick_id(BREAK)
    if target==old or target<0:
        var opts=ZONES[p.near_group] if p.near_group>=0 else BREAK
        for i in 9:
            target=pick_id(opts)
            if target!=old:break
    if p.type=="bike" and nav.anchors[target].id in ["read","arts"]:target=nav.ids["library"]
    if target==old:target=(old+1)%nav.anchors.size()
    if p.type=="bike":
        for j in 12:
            if target!=old and not nav.indoors.has(str(mini(old,target))+"_"+str(maxi(old,target))):break
            target=pick_id(["bell","teaching1","north_walk","prism","pool","plane","east1","west","court","lake"])
    return target

func send(p,src:int,dst:int,seeded:=false):
    p.from_place=src
    p.destination=dst
    p.route=nav.path(src,dst)
    p.sign=1. if src<dst else -1.
    p.along=p.route.total*rng.randf_range(.01,.993) if seeded else (0. if src<dst else p.route.total)
    p.activity="去"+nav.anchors[dst].title
    p.where=p.route.at(p.along)
    p.travel=p.sign*p.route.direction(p.along)
    p.velocity=p.pace if seeded else 0.
    p.pause=0.

func wake(p):
    if p.actor:return
    p.actor=Node3D.new()
    add_child(p.actor)
    p.actor.position=p.where
    p.actor.rotation.y=atan2(p.travel.x,p.travel.z)
    p.figure=Person.new()
    p.actor.add_child(p.figure)
    p.figure.wear(p.skin,p.accent)
    p.figure.phase=p.stride
    p.figure.elapsed=p.stride*3.
    p.figure.set_detail(2)
    if p.type=="bike":
        p.bike=Vehicle.new()
        p.actor.add_child(p.bike)
        p.bike.source_id="rider-"+str(p.index)
        p.bike.registration=world.traffic.plate(p.index+2000)
        p.bike.assemble(1,p.ride_style,false)
        p.bike.pedal=p.stride
        p.figure.animate(.03,p.pace,p.bike.pose(),p.stride)
    elif p.type!="sit":p.shadow=Shapes.drop_shadow(p.actor,.95,1.19,.44)
    if p.type in ["walker","host"] and p.index%3==0 and p.role not in ["brew","concert"]:
        p.figure.backpack=Shapes.add(p.figure,"pack")
        p.figure.backpack.visibility_range_end=42.
    if p.hand:
        p.figure.handheld=Shapes.add(p.figure,p.hand)
        p.figure.handheld.visibility_range_end=30.
        p.figure.carrying=p.hand
    p.actor.reset_physics_interpolation()
    live.append(p)

func sleep_resident(p):
    p.stride=p.figure.phase
    p.actor.queue_free()
    p.actor=null
    p.down=null
    p.figure=null
    p.shadow=null
    p.bike=null
    live.erase(p)
    p.alarm=.0
    p.avoid_time=.0
    p.detour=Vector3.ZERO
    p.bypass=.0
    p.side_step=Vector3.ZERO
    p.offset_hit=Vector3.ZERO


func near_person(p:Vector3,radius:=2.65):
    var best=null
    var threshold=radius
    for k in live:
        if k.claimed or k.down or k.alarm>.0 or k.stunned>.0 or (k.type=="bike" and k.velocity>2.):continue
        var d=p.distance_to(k.actor.position)
        if k.type=="host":d*=.78
        if d<threshold and k.actor.visible and world.life.clear_line(p+Vector3.UP*1.26,k.actor.position+Vector3.UP*(.91 if k.type=="sit" else 1.26),5):
            threshold=d
            best=k
    return best

func filled(seat:Vector3):
    for p in live:
        if p.type=="sit" and p.where.distance_to(seat)<1.03:return true
    return false

func tick_stream():
    var eye=world.camera.global_position
    var hour=world.atmosphere.clock
    var rad:float=[65.,92.,127.,176.][quality]
    var max_people:int=[24,43,74,109][quality]
    var incoming=[]
    var count=0
    for p in people:
        if p.claimed:continue
        var dist=eye.distance_squared_to(p.where)
        var q=hour+p.skew
        var busy=p.type=="host" or p.night or (q>6.65 and q<22.1) or (q>=5.5 and q<23.8 and p.index%3==0)
        if p.type=="sit" and world.atmosphere.rain>.45:busy=false
        if not busy and p.actor and dist<144.0:busy=true
        p.active=busy
        if p.actor:
            if p!=talking and (not busy or dist>pow(rad+20.,2)):sleep_resident(p)
            else:count+=1
        elif busy and dist<rad*rad:
            incoming.append([dist,p])
    incoming.sort_custom(func(a,b):return a[0]<b[0])
    var allowance=15 if count<12 else 6
    for pair in incoming:
        if allowance<=0:break
        if count>=max_people and pair[0]>400.:break
        wake(pair[1])
        count+=1
        allowance-=1
    active_count=count

func _physics_process(dt):
    if not world or world.frozen:return
    ticks+=1
    t+=dt
    if ticks%13==1 or ticks<5 or absf(last_clock-world.atmosphere.clock)>.9:
        tick_stream()
        last_clock=world.atmosphere.clock
    var eye=world.camera.global_position
    var player=world.player
    if ticks%6==1:
        buckets.clear()
        for p in live:
            var k=Vector2i(floori(p.where.x/3.),floori(p.where.z/3.))
            if not buckets.has(k):buckets[k]=[]
            buckets[k].append(p)
    for p in people:
        if not p.active or p.claimed:continue
        if p.protest>0. and talking!=p:p.protest-=dt
        p.concern=maxf(.0,p.concern-dt)
        p.witness=maxf(.0,p.witness-dt)
        p.alarm=maxf(.0,p.alarm-dt)
        p.tending=maxf(.0,p.tending-dt)
        if not p.actor:
            if ticks%18!=p.index%18:continue
            if p.hurt>0.:
                p.shove=Vector3.ZERO
                p.offset_hit=Vector3.ZERO
                p.stunned=.0
                p.hurt=.0
                p.health=100.
                p.grace=.0
            if p.route:advance(p,dt*18.,false)
            continue
        var near=eye.distance_squared_to(p.where)
        if p.greeting>0.:p.greeting-=dt
        if p.distraction>0.:p.distraction-=dt
        var chatting=talking==p
        var fleeing=p.alarm>.0 and not p.down and p.stunned<=.0
        var watching=not fleeing and p.witness>.0 and not chatting and not p.down
        var involved=p.tending>.0 and not chatting and not p.down
        if p.route and not fleeing and not chatting and p.stunned<=.0 and p.greeting<.34 and not watching and not involved:advance(p,dt,true)
        if watching or involved:p.velocity=move_toward(p.velocity,.0,7.1*dt)
        if p.down:
            p.actor.position=p.where+p.detour
            p.actor.position.y=nav.floor_height(p.actor.position)+.006
            p.figure.animate(dt,.0,"walk")
            continue
        if fleeing:
            var at=p.where+p.detour+p.offset_hit
            p.velocity=.0
            p.side_step=Vector3.ZERO
            for angle in [.0,.71,-.71,1.35,-1.35]:
                var path=p.escape.rotated(Vector3.UP,angle)
                var speed=lerpf(1.17,3.61,smoothstep(.0,.85,p.alarm))
                var delta=path*speed*dt
                var end=at+delta
                if not world.life.spacing.can_move(end) or absf(nav.floor_height(end)-nav.floor_height(at))>.21:continue
                if not world.life.clear_line(at+Vector3.UP,end+Vector3.UP+path*.34,5):continue
                p.side_step=path*speed
                p.detour+=delta
                break
        elif player and p.type!="sit" and (p.detour.length_squared()>.0 or (player.mode==2 and player.global_position.distance_squared_to(p.where)<102.)):
            pass_vehicle(p,player,dt)
        else:p.side_step=Vector3.ZERO
        var pos=p.where+p.detour
        if p.type!="sit":pos.y=nav.floor_height(pos)+.006
        p.actor.position=pos
        var look_at_player=false
        var dif=Vector3.ZERO
        var turn=p.travel
        if p.side_step.length_squared()>.11:turn=p.side_step.normalized()
        if not fleeing and player and player.mode!=3 and player.global_position.distance_squared_to(pos)<24.:
            dif=player.global_position-pos
            dif.y=0
            look_at_player=true
            if chatting or p.protest>0. or (p.type=="host" and dif.length()<3.69) or p.greeting>.05:turn=dif
            if not chatting and p.distraction<=0. and player.mode==0 and p.type in ["host","idle"] and p.where.distance_to(player.global_position)<3.8:
                p.greeting=1.8
                p.distraction=42.
        if (watching or involved) and p.side_step.is_zero_approx():
            dif=(p.look_here if watching else player.global_position)-pos
            dif.y=.0
            look_at_player=true
            if p.type not in ["sit","bike"]:turn=dif
        if turn.length_squared()>.01:p.actor.rotation.y=lerp_angle(p.actor.rotation.y,atan2(turn.x,turn.z),1.-exp(-dt*8.9))
        var lod=0 if near<19.*19. else (1 if near<43.*43. else 2)
        p.figure.set_detail(lod)
        var every=1 if lod==0 else (2 if lod==1 else (3 if near<5100. else 5))
        p.tick_time+=dt
        if (ticks+p.index)%every and p.stunned<=.0:continue
        var step=p.tick_time
        p.tick_time=0.
        var gesture="talk" if chatting and p.type!="sit" and p.hand=="" else p.act
        var vel=p.velocity if p.route and not chatting else 0.
        if p.side_step.length_squared()>.053 and not chatting:vel=p.side_step.length()
        var lean=0.
        if p.stunned>.0:vel=.0
        if fleeing:gesture="walk"
        elif p.type=="bike":gesture=p.bike.pose()
        elif p.type!="sit" and (watching or involved):
            gesture="talk" if involved or p.index%4==2 else "walk"
        elif p.protest>3.2 and not chatting:gesture="protest"
        elif p.greeting>.02 and not chatting and p.type!="sit":gesture="wave"
        elif p.hand=="camera" and p.type in ["host","idle"] and not chatting and fposmod(t+p.stride,11.4)<2.3:gesture="camera"
        if look_at_player:
            lean=clampf(angle_difference(p.actor.rotation.y,atan2(dif.x,dif.z)),-.68,.68)
        p.figure.head_yaw=lerpf(p.figure.head_yaw,lean,minf(1.,step*7.))
        var umbrella=(world.atmosphere.rain>.19 or world.atmosphere.snowfall>.36) and p.type in ["walker","host","idle"] and not under_cover(pos)
        p.figure.holding_umbrella=umbrella
        if umbrella and not p.figure.parasol:
            p.figure.parasol=Shapes.add(p.figure,["umber","teal","slate","red"][p.index%4])
        if p.hand and p.figure.handheld:
            p.figure.handheld.visible=gesture!="wave"
        if p.bike:
            p.bike.travel(step,p.velocity,0.,world.atmosphere.darkness,true)
            p.figure.animate(step,p.velocity,gesture,p.bike.pedal)
        else:p.figure.animate(step,vel,gesture)
        if gesture=="camera" and p.figure.handheld:
            p.figure.handheld.visible=true
            p.figure.handheld.position=Vector3(.01,p.figure.stature-.147,.247)
        if p.shadow:p.shadow.visible=near<1296.

func under_cover(p):
    return (p.x>182.3 and p.x<190.4 and p.z>104. and p.z<116.) or (p.x>84. and p.x<153. and p.z>-70. and p.z<33.) or (p.x>244.5 and p.x<299.5 and p.z>274. and p.z<356.)

# The same visible driver joins the pedestrian simulation. The first few
# steps bridge from the kerb to a point on the nearest walking itinerary.
func return_on_foot(p,person,point:Vector3,plate:String):
    if not p:
        p=new_human()
        p.skin=person.model_name
        p.accent=person.variant
        p.hand=""
        p.actor=Node3D.new()
        add_child(p.actor)
        person.reparent(p.actor,false)
        p.figure=person
        live.append(p)
        var start=nav.nearest(point)
        var best=INF
        var target=p.campus
        var along=0.
        for i in nav.anchors.size():
            if start==i:continue
            var road=nav.path(start,i)
            var d=road.nearest(point)
            var err=point.distance_squared_to(road.at(d))
            if err<best:
                best=err
                target=i
                along=d
        send(p,start,target)
        p.along=along
    p.type="walker"
    p.claimed=false
    p.pace=1.52
    p.velocity=.0
    p.where=point
    p.kerb=point
    p.rejoin=0.01
    p.protest=5.65
    p.missing=plate
    p.figure.seat_mix=1.
    p.figure.fold=0.
    p.figure.transform=Transform3D.IDENTITY
    p.shadow=Shapes.drop_shadow(p.actor,.95,1.19,.44)
    p.actor.position=point
    var v=world.player.global_position-point
    p.actor.rotation.y=atan2(v.x,v.z)
    p.actor.reset_physics_interpolation()
    return p

func pass_vehicle(p,player,dt:float):
    # Bypass a slowly moving or stopped vehicle on the nearer side. Preserve
    # the choice all the way past the rear wheels before rejoining the route.
    var before=p.detour
    var wanted=Vector3.ZERO
    var actual=p.where+before+p.offset_hit
    var gap=actual-player.global_position
    var stay=false
    if player.mode==2 and absf(gap.y)<1.52 and p.stunned<=.0 and p.protest<.01:
        var f=player.forward(player.heading)
        var r=player.right(player.heading)
        var long=gap.dot(f)
        var side=gap.dot(r)
        var half=3.03 if player.vehicle.is_bus else 2.21
        var pad=2.17 if player.vehicle.is_bus else 1.89
        if p.bike:pad+=.31
        var turning=long>half-1.84 and long<half+3.62
        var slow=absf(player.ground_speed)<3.58
        var envelop=absf(long)<half+.41 and absf(side)<pad-.278
        # A person already crossing the road in front of the bumper can
        # finish crossing. A stationary one needs a way off the centreline.
        var walking_across=long>half+1.21 and absf(p.travel.dot(r)*p.velocity)>.6
        stay=absf(long)<half+4.34 and absf(side)<pad+.91 and (absf(p.bypass)>.1 or (slow and (turning or envelop) and not walking_across))
        if stay:
            if p.bypass==.0:p.bypass=signf(side) if absf(side)>.068 else (1. if p.index%2 else -1.)
            var lane=pad*p.bypass
            var step=maxf(.0,(lane-side)*p.bypass)
            wanted=before+r*(step*p.bypass)
            if step<.001 and absf(side)>pad+.14:wanted=Vector3.ZERO
            wanted=wanted.limit_length(pad+.754)
    if not stay:p.bypass=.0
    var slip=before.move_toward(wanted,dt*(2.28 if stay else 1.17))
    if slip!=before and world.life.spacing.can_move(p.where+slip+p.offset_hit):p.detour=slip
    var motion=(p.detour-before)/dt
    p.side_step=motion+p.travel*p.velocity if motion.length_squared()>.001 else Vector3.ZERO

func advance(p,dt:float,present:bool):
    if p.protest>0.:
        p.velocity=.0
        return
    if p.rejoin>0.:
        var dest=p.route.at(p.along)
        var v=dest-p.where
        var l=v.length()
        if l>.12:
            p.travel=v.normalized()
            p.velocity=move_toward(p.velocity,p.pace,dt*6.5)
            p.where=p.where.move_toward(dest,minf(l,dt*p.velocity))
            return
        p.rejoin=0.
    if p.pause>0.:
        p.pause-=dt
        p.velocity=move_toward(p.velocity,0.,dt*5.1)
        if p.pause<=0.:send(p,p.destination,next_stop(p,p.destination))
        return
    var target=p.pace
    var face=p.travel
    var side=Vector3(-face.z,0.,face.x)
    var steering=0.
    if present:
        var player=world.player
        if player and player.mode!=3 and p.type!="track":
            var gap=player.global_position-p.where
            var extra=1.3 if player.mode>=2 else .2
            if gap.length_squared()<pow(3.43+extra,2) and gap.dot(face)>-.23 and absf(gap.dot(side))<.86+extra:
                if gap.length()<1.5+extra:target=0.
                else:target*=.65
                steering=-.64 if gap.dot(side)>0. else .64
        if p.type!="track" and world.traffic.coming_to(p.where+p.travel*1.4,9.):
            target=0.
            p.avoid=minf(p.avoid+dt,2.)
            if p.avoid>1.68:target=p.pace
        else:p.avoid=0.
        if p.type!="track":
            var key=Vector2i(floori(p.where.x/3.),floori(p.where.z/3.))
            var around=[]
            for cell in [key,key+Vector2i.LEFT,key+Vector2i.RIGHT,key+Vector2i.UP,key+Vector2i.DOWN]:
                if buckets.has(cell):around.append_array(buckets[cell])
            for other in around:
                if other==p:continue
                var gap:Vector3=other.where-p.where
                if gap.length_squared()>3.43:continue
                if gap.dot(face)>.04 and absf(gap.dot(side))<.74:
                    steering=.58 if gap.dot(side)<0. else -.58
                    if gap.length_squared()<.86 and absf(gap.dot(side))<.39:target*=.2
                    if other.travel.dot(face)>.64 and other.route and other.velocity>.2:target=minf(target,other.velocity*.86)
    if present and not world.furniture.loose.is_empty():
        var obstruction=world.furniture.clearance(p.where,face,.53,.46)
        if obstruction<3.:
            var bypass=world.furniture.detour(p.where,face,side)
            steering=bypass
            if absf(bypass)<.1 or obstruction<.47:target=minf(target,obstruction)
    p.velocity=move_toward(p.velocity,target,dt*(6.5 if target>2. else 5.1))
    p.along+=p.sign*p.velocity*dt
    if p.type!="track" and (p.along>p.route.total or p.along<0.):
        p.pause=rng.randf_range(5.2,23.9)
        p.along=clampf(p.along,0.,p.route.total)
    var f:Vector3=p.sign*p.route.direction(p.along,1.0 if p.type!="bike" else 1.74)
    p.travel=f
    p.angle=lerpf(p.angle,steering,1.-exp(-dt*4.))
    var center=p.route.at(p.along)
    var offset=p.offset+p.angle+.07*sin(p.stride+t*.43)
    var step=Vector3(-f.z,0.,f.x)*offset
    var next=center+step
    if p.type=="track":
        next.y=.148
    elif absf(offset)>.22 and not nav.valid(next):next=center
    elif under_cover(next):next.y=.131
    p.where=next

