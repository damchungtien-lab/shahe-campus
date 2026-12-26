extends RefCounted
## Nearby actions and story conversations share the same input on the ground.
## Both the HUD and the keyboard use the same ordered list of candidates.
const Blocks=preload("res://scripts/blocks.gd")
const SCALE_KEYS=[KEY_A,KEY_S,KEY_D,KEY_F,KEY_G,KEY_H,KEY_J,KEY_K,KEY_L,KEY_W,KEY_E,KEY_T,KEY_Y,KEY_U,KEY_O]
const SCALE_NAMES=["A","S","D","F","G","H","J","K","L","W","E","T","Y","U","O"]
const TUNE=[1,2,4,5,8]
const BREAKS=[
    "我总是提前一站下车。今天的云好看，多走一点也值得。",
    "昨天从图书馆出来时天黑了，镜池那边还有人在等最后一场喷泉。",
    "课表里只有十分钟的空档，可树荫里那截路真舍不得骑快。",
    "我上周开始夜跑。比起配速，我更在乎跑完有人一起去吃饭。",
    "风大的时候，别站在食堂门口研究外卖袋。我的小票上次飞出好远。",
    "今天想找个地方把信写完。或许就在湖边，有个长椅靠着树。",
    "往东走有个露天的航空展坪，傍晚时机翼的影子能铺到路上。",
    "实验区的蓝道像一段乱糟糟的航迹，我朋友说那很像他的作息。"]
var world
var hero
var diary
var choices:=[]
var subject
var prompt:=""
var command:=""
var secondary:=""
var tick:=0.
var seat_index=-1
var candidate
var kind:=""
var talker
var line:=""
var person:=""
var affiliation:=""
var camera_goal:=Vector3.ZERO
var camera_look:=Vector3.ZERO
var close_up:=0.
var chosen:=0
var instrument=preload("res://scripts/recital.gd").new()
var note_keys:=[]
var piano_times:=[]
var tuned:=false
var bus_orbit:=0.
var bus_pitch:=-.246
var bus_range:=8.55
var bus_time:=0.
var reached:=-1
var bus_label:=""
var until_ring:=0.
var pitch_stage:=0.
var waiting:=-1
var waiting_time:=0.
var directions:=""
var finale:=0.
var show_time:=0.
var music_cooldown:=0.
var had_coffee:=0.
var meal_time:=.0
var event_clock:=0.
var landmark:=""
var prev_key:=""
var since_hud:=0.
var piano_pos:Vector3
var actions=[]
var last_npc=""
func initialize(root):
    world=root
    hero=world.player
    diary=world.journey
    piano_pos=Blocks.position3(world.metadata.piano)
    for i in 15:piano_times.append(.0)
    instrument.setup(world)
func use_ride():
    if hero.water.active:
        hero.water.leave_here()
        return
    if hero.in_seat:
        hero.stand()
        return
    if hero.mode:
        hero.dismount()
        return
    if not hero.street.use():world.announce("靠近车辆按 F   ·   按 1 / 2 / 3 / 4 调用交通工具")
func offer(action:String,label:String,ref_=null,weight:=.0):
    actions.append([weight,action,label,ref_])
func detect():
    actions=[]
    command=""
    secondary=""
    prompt=""
    candidate=null
    if world.screen!="play" or world.course.running or hero.water.active:return
    if hero.street.active:
        secondary="F / ESC   取消接手"
        return
    if hero.mode:
        secondary=["","F   停车","F   停车","F   返回放飞处"][hero.mode]
        if hero.mode<3 and hero.road.hint()!="":secondary=hero.road.hint()
        return
    if hero.in_seat:
        command="stand"
        prompt="起身"
        return
    var p=hero.global_position
    if world.life.down or absf(hero.ground_speed)>3.9:return
    if hero.parkour.active or world.athletics.active:return
    if hero.is_on_floor():
        var bay=hero.parkour.near_sash(p)
        if not bay.is_empty():
            var elevated=bay[5]>0 and bay[1].dot(p-bay[0])<.0 and world.wings.locate(p)>=0
            offer("vault","翻窗出去  ·  高处会受伤" if elevated else "翻过窗台  ·  也可按空格",null,-.56)
    if p.distance_to(hero.school.CLUB)<2.3 and hero.is_on_floor():
        offer("flight_lesson","飞行社   ·   驾驶教练机",null,-1.1)
    world.life.response.offer(self,p)
    world.furniture.offer(self,p)
    world.armory.offer(self,p)
    world.daily.taps.offer(self)
    world.athletics.offer(self,p)
    world.interiors.offer(self,p)
    var closest=world.people.near_person(p,2.76)
    if closest:
        var host=closest.type=="host"
        offer("talk","和"+closest.full_name+"聊聊",closest,p.distance_to(closest.actor.position)*(.37 if host else .6)+(.0 if host else 2.3))
    if world.fauna:world.fauna.offer(self,p)
    var distance=p.distance_to(piano_pos)
    if distance<3.03:offer("piano","弹一会儿钢琴",null,distance*.38)
    var bell=Vector3(6.92,.13,253.4)
    if p.distance_to(bell)<6.04:offer("ring","聆听世纪之钟",bell,.84)
    if diary.state.badges.has("post") and p.distance_to(Vector3(0.,.1,42.))<14.:
        if world.projection.active:
            if world.projection.input_locked<=.0:offer("end_show","结束毕业放映",null,.0)
        else:offer("finale","赴一场夜间放映",null,.0)
    for row in world.metadata.kiosks:
        if p.distance_to(Blocks.position3(row))<3.67:offer("news","阅读公告栏",row,1.68)
    for i in world.metadata.stops.size():
        var pos=Blocks.position3(world.metadata.stops[i])
        if p.distance_to(pos)<5.5:offer("stop","接驳车   ·   时刻与观光",i,1.)
    if p.x>243. and p.x<301. and p.z>286. and p.z<356. and p.y<5.:
        var closest_chair=1.46
        var chair
        for row in world.metadata.get("venue_seats",[]):
            var d=p.distance_to(Blocks.position3(row))
            if d<closest_chair:
                closest_chair=d
                chair=row
        if chair:offer("sit","坐在观众席",chair,closest_chair*.5)
    for row in world.metadata.seats:
        var pos=Blocks.position3(row)
        var gap=p.distance_to(pos)
        if gap<2.12 and not world.people.filled(pos) and world.life.clear_line(p+Vector3.UP*1.24,pos+Vector3.UP*.89,5):offer("sit","在这里坐一会儿",row,gap*.51+.46)
    var nearby=hero.street.options()
    if not nearby.is_empty():
        secondary="F   "+nearby[2]+("      Q  换车" if hero.street.alternate else "")
    var bus=world.traffic.nearby_bus(p,10.)
    if bus:offer("shuttle","上车或带团观光   ·   F 直接乘车",bus,-.1)
    if actions.is_empty():return
    actions.sort_custom(func(a,b):return a[0]<b[0])
    candidate=actions[0][3]
    command=actions[0][1]
    prompt=actions[0][2]
func interact():
    detect()
    if command=="loose":
        world.armory.loot.collect([candidate])
        return
    if command!="" and world.armory.active>=0:world.armory.holster()
    match command:
        "flight_lesson":hero.school.start()
        "assist":world.life.response.begin(world,candidate)
        "maintenance":world.furniture.report(candidate)
        "locker":world.armory.search(candidate)
        "check_on":speak(candidate)
        "fountain":world.daily.taps.use(candidate)
        "sport":world.athletics.begin(candidate)
        "vault":hero.parkour.window_requested=true
        "stand":hero.stand()
        "lift","exhibit":world.interiors.invoke(command,candidate)
        "hall":world.wings.activities.show(candidate)
        "sit":
            hero.sit(Blocks.position3(candidate),candidate[3])
            world.sound.emit("click",.024,.81)
        "ring":
            if until_ring<=0.:
                world.sound.at("century",candidate+Vector3.UP*3.,.49,1.,345.)
                caption("钟声在教学楼间回荡")
                until_ring=5.7
        "talk":speak(candidate)
        "piano":piano()
        "shuttle":stop_info(candidate.current_stop)
        "news":
            var t=candidate[4].get_slice("/",0).strip_edges()
            var live=world.climate.live
            if live.active and not live.bulletins.is_empty():
                var row=live.bulletins[0]
                var title:String=row[1]
                if title.length()>56:title=title.left(55)+"…"
                display(t,"总务部公告   ·   发布于 "+row[0],title+"。执行日期请查官网。",
                    [["此刻沙河   /   查看公告列表","now"],["阅读游戏留言","story_board"],["收好","bye"]])
            else:story_board()
        "stop":stop_info(candidate)
        "finale":start_finale()
        "end_show":world.projection.stop()
        "cat","duck":world.fauna.interact(command,candidate)
        _:
            if hero.mode!=0 or world.course.running:return
            var option=hero.street.options()
            if not option.is_empty() and option[0]=="park":use_ride()
            else:
                greet()

func greet():
    var other=world.people.near_person(hero.global_position,5.1)
    if hero.crouching and not hero.change_height(false):return
    var to=hero.global_position+hero.forward(hero.heading)*2.
    if other and other.type in ["walker","idle","host"] and other.protest<=.0:
        to=other.where
        other.greeting=1.91
        other.distraction=12.
    hero.perform("wave",1.58,to)
func pick_target()->Vector3:return hero.global_position+hero.forward(hero.view_yaw)*1.8
func caption(s:String):
    if world.archive.preference.captions:world.caption(s)
func story_board():
    var label=candidate[4].get_slice("/",0).strip_edges()
    display(label,"游戏留言",bulletin(candidate),[["在地图上查看","map"],["打开手记","journal"],["此刻沙河   /   校区公告","now"]])

func bulletin(row)->String:
    var name_:String=row[4]
    if "图书馆" in name_:return "读书会在中庭等你。带一本读到一半的书来，或是替书里那张迷路的明信片走一段。"
    if "剧场" in name_:return "今晚的排练向所有人开放。程音把旋律留在了琴谱上，依次是 S、D、G、H、L。"
    if "航空" in name_:return "林展的航模社招募体验飞手。按 F3 驾驶教练机，按 3 放飞滑翔机。"
    if "南湖" in name_:return "观察组今天的值班人是周小满。沿岸可以近距离看野鸭，别把它们吓跑了。"
    if "西区" in name_:return "周末环校骑行从体育馆附近出发。按 G 报名，记得在弯道前松开加速。"
    return "校园摄影计划征集八张沙河的照片，陆遥会在大钟旁等你。按 P 取景，按 J 阅读每张照片背后的来信。"
func display(name_:String,tag:String,text:String,actions_:Array):
    line=text
    person=name_
    affiliation=tag
    chosen=0
    choices=actions_
    world.change("talk")
    world.sound.emit("mail",.12)
func speak(p):
    talker=p
    world.people.talking=p
    var s=diary.state
    var name_=p.full_name
    var known=s.friends.has(name_)
    s.friends[name_]=int(s.friends.get(name_,0))+1
    var ref=p.actor.position if p.actor else p.where
    var face=ref-hero.global_position
    face.y=0.
    if face.length()<.2:face=hero.forward(hero.heading)
    face=face.normalized()
    hero.heading=atan2(face.x,face.z)
    hero.rotation.y=hero.heading
    if p.actor and p.type!="sit":
        p.actor.rotation.y=hero.heading+PI
        p.actor.reset_physics_interpolation()
    camera_look=ref+Vector3.UP*(1.33 if p.type!="sit" else .93)
    var right=face.cross(Vector3.UP)
    var eye=camera_look-face*2.55+right*.76+Vector3.UP*.215
    var probe=PhysicsRayQueryParameters3D.create(camera_look,eye+right*.2,1,[hero.get_rid()])
    var hit=hero.get_world_3d().direct_space_state.intersect_ray(probe)
    if not hit.is_empty():
        eye=camera_look-face*1.79-right*.57+Vector3.UP*.21
        probe.to=eye
        hit=hero.get_world_3d().direct_space_state.intersect_ray(probe)
        if not hit.is_empty():eye=camera_look.lerp(hit.position,.79)
    camera_goal=eye
    camera_look+=Vector3.UP*(-.09)-right*.21
    close_up=.0
    var words=""
    var possible=[]
    if p.concern>.0 and not p.checked_on:
        world.life.response.visits+=1
        p.checked_on=true
        var lines=["我缓过来了，还是在这儿先歇一会儿。","站稳了，但刚才真的吓了一跳。","谢谢你停下来。让我歇一下吧。"]
        words=lines[p.index%lines.size()]
        if p.armed_injury:
            words="我还在发抖，能帮我联系门诊部吗？"
        elif p.at_fault:
            words="你刚才过来得太快了，我根本没躲开。"
            possible.append(["对不起，我以后会慢一些","apologize"])
        possible.append(["一起确认门诊部的位置","clinic"])
        possible.append(["先在这儿陪你待一会儿","wait_here"])
    elif not p.missing.is_empty():
        words="刚才那一下可把我吓坏了！我的车呢？车牌尾号 "+p.missing.right(4)+"，你看到了吗？"
        possible.append(["说声抱歉","sorry"])
        for v in world.rides:
            if v.registration==p.missing and v.owned_by==p.full_name:
                if v.global_position.distance_to(ref)<10.:possible.push_front(["把钥匙还给对方","give_back"])
                else:possible.push_front(["标出车辆的位置","locate_ride"])
                break
    elif p.type=="host":
        words=p.chat_lines[1] if known else p.chat_lines[0]
        match p.role:
            "post":
                if s.letters.size()==8:
                    words="八封信都在了。最后，带上相册来天空之镜南岸吧，我们想把这几天放给天上的星星看。"
                    possible.append(["带我去镜池","show"])
                else:possible.append(["看看还缺哪一张","journal"])
                possible.append(["给我一个拍摄提示","clue"])
            "shelf":
                if s.delivery==2:
                    words="真是她的字！这两张卡片可以拼成一幅南湖。谢谢你，让它们又在一起了。"
                    possible.append(["把回信交给顾明","return"])
                elif s.delivery==0:
                    words="借回来的书里夹着一张明信片，上面写着“南湖，小满收”。可以帮我找找她吗？"
                    possible.append(["我来送信","carry"])
                elif s.delivery==1:possible.append(["把收件人标在地图上","carry"])
                else:words="上次的明信片已经有了相框。我们把它放在书架上，好让看书的人也能看到湖。"
                possible.append(["穹顶在哪儿？","dome"])
            "lake":
                if s.delivery==1:
                    words="这是我在南湖画的画！顾明那边的是左半张，我刚好带了另一半。能再帮我跑一趟吗？"
                    possible.append(["带回另一半","reply"])
                possible.append(["打听橘子的行踪","findcat"])
            "hangar":possible.append(["报名滑翔机穿环","race2"])
            "runner":
                possible.append(["一起跑一圈","race0"])
                possible.append(["挑战环校骑行","race1"])
            "concert":
                words="旋律就五个音，像把纸飞机折好轻轻一扔。我写在这里了，按 S、D、G、H、L。"
                possible.append(["坐到钢琴前","music"])
            "brew":
                possible.append(["来一杯手冲","drink"])
                possible.append(["听听你喜欢的雨声","shower"])
    else:
        var dest=world.nav.anchors[p.destination].title
        var id=posmod(p.index+int(s.friends[name_])+int(s.day),BREAKS.size())
        words=BREAKS[id]
        if p.route:words="我正要去"+dest+"。"+words
        elif not p.activity.is_empty():words=words+"  我就在这儿"+p.activity+"。"
        possible.append(["在地图上标出"+dest,"lead"])
        possible.append(["互相挥个手","wave"])
    possible.append(["回头见","bye"])
    var label=p.interest if p.interest else "路过沙河"
    display(name_,label,words,possible)
func end_talk():
    world.people.talking=null
    if talker:
        talker.greeting=1.32
        talker=null
    world.change("play")
    hero.update_camera(.01,true)
func pick(i:int):
    if i<0 or i>=choices.size():return
    var choice=choices[i][1]
    var npc=talker
    end_talk()
    var state=diary.state
    if choice.begins_with("wing_"):
        world.wings.activities.act(choice)
        return
    match choice:
        "apologize":
            npc.greeting=.0
            npc.tending=2.37
            hero.perform("talk",1.84,npc.actor.position)
            world.announce(npc.full_name+"   ·   好。路口盲区大，骑车的也多，小心点。")
        "clinic":
            diary.mark(Vector3(438.02,.177,-34.),"沙河门诊部")
            npc.greeting=.0
            world.announce("门诊部已标在地图上")
        "wait_here":
            npc.greeting=.0
            npc.tending=5.6
            hero.perform("talk",3.8,npc.actor.position)
            caption(npc.full_name+"   ·   还好你在这儿。")
        "sorry":world.announce(npc.full_name+"   ·   以后小心点，车记得还我。")
        "locate_ride","give_back":
            for car in world.rides:
                if car.registration!=npc.missing or car.owned_by!=npc.full_name:continue
                if choice=="locate_ride":diary.mark(car.global_position,car.label()+"  "+car.registration)
                else:
                    car.owned_by=""
                    world.life.incident(-1,"归还车辆")
                    npc.missing=""
                    npc.protest=.0
                    npc.greeting=2.53
                    world.sound.emit("ding",.19)
                    world.announce(npc.full_name+"   ·   还好车在，一起走回去吧。")
                break
        "clue":
            var k=diary.suggestion()
            if k<0:k=2
            var note=diary.LETTERS[k]
            diary.mark(note.view,note.place)
            world.announce(note.hint)
        "dome":diary.mark(world.nav.pos("read"),"图书馆中庭")
        "carry","reply":
            var to_lake=choice=="carry"
            state.delivery=1 if to_lake else 2
            var next=world.people.observers["lake" if to_lake else "shelf"]
            diary.mark(next.where,next.full_name)
            world.announce("已收下明信片   ·   "+diary.guidance())
            world.sound.emit("mail",.25)
        "return":
            state.delivery=3
            diary.clear_mark()
            diary.badge("mail")
        "findcat":
            var pos=world.fauna.oranges() if world.fauna else world.nav.pos("bell")
            diary.mark(pos,"橘子")
        "music":piano()
        "race0","race1","race2":world.start_trial(int(choice.right(1)))
        "drink":
            state.drinks+=1
            had_coffee=100.
            world.daily.restore(4.,10.,18.)
            diary.badge("brew")
            hero.perform("drink",2.86,npc.where)
            world.sound.emit("ding",.135,.75)
            world.announce("手冲咖啡   ·   这一百秒里，跑得稍微快些")
        "shower":world.climate.set_weather(2)
        "journal","map","now","services":world.open_page(choice)
        "story_board":story_board()
        "lead":
            var point=world.nav.anchors[npc.destination]
            diary.mark(point.pos,point.title)
        "wave":
            npc.greeting=1.78
            hero.perform("wave",1.64,npc.where)
        "show":start_finale()
        "wait":
            waiting=seat_index
            waiting_time=0.
            world.announce("在站点等候   ·   来车时按 F 上车")
        "charter","sightsee":
            world.tour.enter(seat_index,choice=="sightsee")
        "board":
            var bus=world.traffic.nearby_bus(hero.global_position,12.)
            if bus:board(bus)
    diary.pending_save=.86


func piano():
    if hero.mode:return
    hero.sit(piano_pos,PI)
    hero.figure.visible=true
    hero.figure.backpack.visible=false
    hero.figure.handheld.visible=false
    note_keys=[]
    tuned=false
    world.change("piano")
    instrument.begin()
    instrument.view(0)
    for i in 15:piano_times[i]=.0

func check_melody(k:int):
    note_keys.append(k)
    if note_keys.size()>TUNE.size():note_keys.pop_front()
    if note_keys==TUNE and not tuned:
        tuned=true
        diary.badge("tune")
        music_cooldown=.67
func leave_piano():
    instrument.leave()
    hero.figure.backpack.visible=true
    hero.stand()
    world.change("play")
    hero.update_camera(.01,true)
    if tuned:
        world.sound.radio=2
        world.sound.music_on=world.archive.preference.radio
        world.announce("《南湖夜谈》   ·   旋律从你手里出发")
func stop_info(index:int):
    var name_=world.metadata.stops[index][4]
    var bus=world.traffic.nearby_bus(hero.global_position,12.)
    seat_index=index
    var headline="车已到站，下一站是"+next_stop(bus) if bus else arrivals(index)
    var line="晨光东线，四处停靠" if index==3 else "南风环线，七处停靠"
    var prompt=headline+"。也可以带四位游客走一圈。"+line+"，随时可以接手驾驶。"
    display(name_+"站","游戏模拟接驳车",prompt,[["上车" if bus else "等车","board" if bus else "wait"],["我来开观光车","charter"],["观光巡航","sightsee"],["校方日常班次","services"]])
func arrivals(stop:int)->String:
    var eta=INF
    for bus in world.traffic.buses:
        for item in bus.route.stops:
            if item[1]!=stop:continue
            var ds=fposmod(item[0]-bus.at,bus.route.total)
            var extra=0.
            for other in bus.route.stops:
                if fposmod(other[0]-bus.at,bus.route.total)<ds:extra+=9.
            eta=minf(eta,ds/(bus.pace*.91)+extra+maxf(.0,bus.delay))
    if eta>1200.:return "目前没有班次"
    return "下一班车预计还需 %d 秒"%roundi(eta)
func next_stop(d)->String:
    var idx=posmod(d.target_stop+(1 if d.delay>0 else 0),d.route.stops.size())
    return world.metadata.stops[d.route.stops[idx][1]][4]
func board(d):
    reached=d.current_stop
    bus_orbit=.37
    bus_pitch=-.246
    bus_time=.0
    waiting=-1
    hero.hide()
    hero.collision_layer=0
    world.traffic.player_aboard=d
    world.change("bus")
    caption("接驳车关门，发动机响了")
    world.sound.emit("ding",.22,.8)
    diary.badge("shuttle")
    bus_camera(.02,true)
func leave_bus():
    var bus=world.traffic.player_aboard
    if not bus:return
    var point=bus.origin+bus.head.cross(Vector3.UP)*3.25
    if bus.current_stop>=0:point=Blocks.position3(world.metadata.stops[bus.current_stop])+bus.head*.86
    var aim=atan2(bus.head.x,bus.head.z)
    world.traffic.player_aboard=null
    hero.show()
    hero.collision_layer=1
    world.change("play")
    diary.go(point,aim)
    world.announce("下车   ·   "+diary.current_place)
func bus_camera(dt:float,snap:=false):
    var bus=world.traffic.player_aboard
    if not bus:return
    var cam=world.camera
    hero.global_position=bus.origin
    var focus=bus.rig.get_global_transform_interpolated().origin+Vector3.UP*1.9
    var target=atan2(bus.head.x,bus.head.z)+bus_orbit
    hero.view_yaw=target if snap else lerp_angle(hero.view_yaw,target,1.-exp(-dt*4.34))
    hero.heading=target
    var delta=hero.forward(hero.view_yaw)*cos(bus_pitch)+Vector3.UP*sin(bus_pitch)
    var eye=focus-delta*bus_range
    var probe=PhysicsRayQueryParameters3D.create(focus,eye,1,[hero.get_rid()])
    var hit=hero.get_world_3d().direct_space_state.intersect_ray(probe)
    cam.global_position=eye if hit.is_empty() else focus.lerp(hit.position,.96)
    if cam.global_position.distance_to(focus)>.01:cam.look_at(focus)
    cam.fov=59.
    bus_label="下站   "+next_stop(bus)
    if bus.current_stop>=0:
        var name_=world.metadata.stops[bus.current_stop][4]
        bus_label="到站   "+name_
        if reached!=bus.current_stop:
            reached=bus.current_stop
            world.sound.emit("ding",.241,1.17)
            caption("已到达"+name_+"站")
func start_finale():
    world.atmosphere.clock=19.13
    world.climate.set_weather(0,true)
    world.climate.extra_show=95.
    diary.go(Vector3(0.,.18,42.),PI)
    hero.view_pitch=.213
    hero.update_camera(.1,true)
    diary.badge("lantern")
    finale=90.
    diary.state.night=true
    world.ui.reset_messages()
    if world.projection:world.projection.begin()
    diary.pending_save=.42
func update(dt:float):
    tick-=dt
    instrument.update(dt)
    for i in 15:piano_times[i]=maxf(0.,piano_times[i]-dt)
    if world.screen=="talk" and talker:
        close_up+=dt
        var cam=world.camera
        var alpha=1.-exp(-dt*7.)
        var goal=Transform3D(Basis.IDENTITY,camera_goal).looking_at(camera_look)
        cam.global_transform=cam.global_transform.interpolate_with(goal,alpha)
        cam.fov=lerpf(cam.fov,43.,alpha)
        if talker.figure:talker.figure.animate(dt,0.,"sit" if talker.type=="sit" else "talk")
        hero.figure.animate(dt,0.,"walk")
    if world.screen=="piano":
        hero.figure.animate(dt,0.,"piano")
        if music_cooldown>0.:
            music_cooldown-=dt
            if music_cooldown<=0.:
                world.sound.emit("achievement",.178,.91)
    if world.frozen:return
    if world.screen=="bus":bus_camera(dt)
    if world.screen!="play":return
    if tick<=0.:
        tick=.095
        detect()
    until_ring=maxf(.0,until_ring-dt)
    had_coffee=maxf(0.,had_coffee-dt)
    meal_time=maxf(.0,meal_time-dt)
    finale=maxf(.0,finale-dt)
    if waiting>=0:
        waiting_time+=dt
        if hero.global_position.distance_to(Blocks.position3(world.metadata.stops[waiting]))>15.:waiting=-1
        elif world.traffic.nearby_bus(hero.global_position,11.):
            world.sound.emit("ding",.27,1.3)
            world.announce("车已到站   ·   F 上车")
            waiting=-1

