extends RefCounted
## All values saved to disk are primitive JSON data. The photo records are
## relative to a journey, so a whole profile can be moved between computers.
const HOME=Vector3(2.65,.145,268.8)
const Blocks=preload("res://scripts/blocks.gd")
const LETTERS=[
    {"title":"第一声钟","from":"陆遥","place":"世纪之钟","pos":Vector3(6.92,3.5,253.45),"near":4.,"far":52.,"edge":4.8,"view":HOME,"hint":"站在大钟南侧，让钟身落在画面中央。",
    "body":"刚来沙河时，我总拿这口钟当路标。后来相册里多了很多人在钟下等我的照片。\n\n有一张是空的。那天我先到了。"},
    {"title":"水上的字迹","from":"周小满","place":"南湖","pos":Vector3(5.,.18,117.),"near":6.,"far":64.,"edge":2.,"view":Vector3(-7,.16,146),"hint":"从南湖岸边向湖面取景，留一点天空。",
    "body":"七点，在南湖。鸭子游过去的时候，水上总有一个很轻的“人”字。\n\n我拿着本子等了好久，终于等到两只并肩游过。写给你的信，有了一个“从”字。"},
    {"title":"倒过来的天","from":"沈禾","place":"天空之镜","pos":Vector3(0.,1.75,6.),"near":5.,"far":67.,"edge":2.,"view":Vector3(0,.15,44.4),"hint":"从镜池边拍喷水的地方，晴雨都好。",
    "body":"给你留了一张靠窗的位子。今天有人站在水边，给倒过来的天空拍了整整一刻钟。\n\n我猜，冰块在杯子里融化的声音，和云朵飘过玻璃的声音差不多。"},
    {"title":"借一束光","from":"顾明","place":"图书馆中庭","pos":Vector3(118,26.21,-18.),"near":4.7,"far":42.5,"edge":1.,"view":Vector3(116,.21,-8.),"hint":"走进图书馆圆庭，抬头拍穹顶。",
    "body":"有人把银杏叶夹进了书里。合上是书签，翻开，在穹顶落下的光里，它是一张透亮的地图。\n\n借期三十天。那张地图我又看了一个秋天。"},
    {"title":"机翼下的风","from":"林展","place":"航空展坪","pos":Vector3(395.4,3.55,79.5),"near":10.,"far":71.,"edge":11.,"view":Vector3(371.,.18,91.),"hint":"展坪东侧，拍下大飞机和它的影子。",
    "body":"今早试飞，飞机在头顶盘旋了三分钟。落地时风向变了，我们十几个人一起往东跑。\n\n后来才想起来，谁也没顾上录像。还好，大家都记得。"},
    {"title":"跑道以东","from":"夏杉","place":"田径场","pos":Vector3(421.,1.,301.),"near":9.,"far":88.,"edge":4.,"view":Vector3(380.45,.21,329.),"hint":"站在红跑道上，对准场心的绿茵。",
    "body":"我记得每一圈的最后一个弯道。鞋底一下一下敲过地面，风声从右耳去了左耳。\n\n后来我跑得慢了些，才发现有人一直在内道陪跑。"},
    {"title":"休止符","from":"程音","place":"咏曼剧场","pos":Vector3(272.,1.08,282.4),"near":1.7,"far":22.,"edge":1.43,"view":Vector3(272.,.2,288.),"hint":"到体育馆北侧的剧场里拍钢琴。",
    "body":"演出结束，灯一盏盏熄掉。我回来找落在琴架上的谱子，听见最后一排有人在小声哼。\n\n我的曲子第一次独自离开了这个房间。"},
    {"title":"归来的地方","from":"写给自己","place":"南门","pos":Vector3(10.,7.5,434.),"near":6.,"far":75.,"edge":10.,"view":Vector3(10.,.21,472.),"hint":"在南门前或门内，抬起镜头拍下两侧的门楼。",
    "body":"我以为会记得某一场盛大的告别。可是今天经过南门，最先想起的是第一天，行李箱的一个轮子总往左拐。\n\n下次回来，我想轻装走一遍。"}]
const EMBLEMS=[
    ["post","风的来信","收齐八张校园明信片"],
    ["mail","过期的邮戳","把书里的明信片送到南湖，再带回回信"],
    ["tune","五个音的夜晚","在剧场弹出程音的旋律"],
    ["cat","一小段同行","与橘子成为朋友"],
    ["duck","湖上的笔画","和野鸭打个招呼"],
    ["shuttle","靠窗的位置","乘一次校园接驳车"],
    ["brew","一杯秋天","尝尝沈禾的手冲"],
    ["lantern","很久以后的我们","到镜池参加夜间放映"],
    ["run","追上昨天","完成一圈田径场计时"],
    ["bike","沙河环游","完成骑行之约"],
    ["flight","从鸟的眼睛看","完成航模社穿环挑战"],
    ["excursion","一车风景","在观光停靠时为三个不同的景点拍下明信片"],
    ["guide","风从车窗吹进来","带着游客完整走完任意一条观光线"],
    ["tour_pair","沙河向导","完成南风环线和晨光东线"],
    ["courts","下课别走","在篮球、足球、网球和排球中各得一次分"],
    ["airsport","一瞬失重","从试车道起跳，腾空超过九米后落地"],
    ["ramble","校园熟客","走到二十处不同的校园地标"],
    ["tidal","两片天空","在南湖和天空之镜里游泳"],
    ["stars","打捞北斗","潜水寻回全部七架星光纸飞机"],
    ["archive","一栋书的高度","到过图书馆 B2 和 6F"],
    ["ten","串楼日记","踏进十个不同的楼翼"],
    ["visitor","走遍沙河","走进全部新开放的楼翼"],
    ["lap","蓝色泳道","在游泳馆完成一次往返计时"],
    ["audit","旁听生","参加五次不同的楼内活动"]]
var world
var hero
var archive
var nav
var state:Dictionary
var active:=false
var pin:=Vector3.INF
var pin_name:=""
var current_place:=""
var subject:=-1
var pending_save:=0.
var interval:=0.
var recording:=false
var traveled_since:=0.
var warmup:=0.
var texture_cache:={}
var last_check:=0.
var elapsed:=0.
var flare:=0.
var flash:=0.
var places_flash:=0.
var last_position:=HOME
var mark_seen:={}

func empty()->Dictionary:
    return {"condition":{},"inventory":{},"armory":{},"daily":{},"photos":[],"letters":{},"places":{},"badges":{},"best":{},"friends":{},"time":15.35,"weather":0,"day":1,"where":[HOME.x,HOME.y,HOME.z],"yaw":PI,"walk":[0.,0.,0.,0.],"seconds":0.,"hint":0,"delivery":0,"stamp":"","outfit":0,"area":"世纪之钟","waypoint":[],"marked":"","album_count":0,"drinks":0,"night":false,"swim":0.,"swum":{},"stars":{},"sections":{},"houses":{},"sessions":{},"pool_best":0.,"base_camp":[],"meals":0,"health":100.,"wanted":0,"alert_timer":.0,"dispatch_pending":false,"alert_history":{},"peak_wanted":0,"injuries":0,"takeovers":0,"caught":0,"cooperated":0,"last_report":[],"pilot_log":{},"shootaround":{},"fainted":0,"air_records":{},"jump_count":0,"sports":{},"tour_lines":{},"tour_pics":{},"tour_best":0,"tours":0,"visitors":0}
func initialize(root):
    world=root
    hero=root.player
    archive=root.archive
    nav=root.nav
    state=empty()
    hero.moved.connect(count)
func count(kind:int,ds:float):
    if active:
        state.walk[kind]+=ds
        traveled_since+=ds
func face(src:Vector3,to:Vector3)->float:
    return atan2(to.x-src.x,to.z-src.z)
func begin(restore:bool):
    var data=archive.current if restore else {}
    state=empty()
    for k in state:
        if data.has(k):state[k]=data[k]
    active=true
    elapsed=0.
    warmup=1.2
    places_flash=3.4
    current_place=""
    interval=0.
    traveled_since=0.
    texture_cache.clear()
    pin=Vector3.INF
    pin_name=""
    if state.waypoint.size()==3:
        pin=Blocks.position3(state.waypoint)
        pin_name=state.marked
    world.climate.day=int(state.day)
    world.atmosphere.clock=state.time
    world.climate.set_weather(int(state.weather),true)
    var here=Blocks.position3(state.where)
    if absf(here.x)>542. or absf(here.z)>526. or (here.y< -1 and not world.interiors.in_stacks(here)) or here.y>115.:here=HOME
    world.wings.ensure(here,true)
    if not hero._can_fit(here,false,state.yaw):here=landing(here)
    hero.teleport(here,state.yaw)
    last_position=here
    refresh_place()
    if not archive.writable:world.announce(archive.error_info)
    elif archive.recovered:world.announce("已从上一份备份恢复旅程")
    elif restore and not data.is_empty():world.announce("回到"+current_place+"   ·   第 %d 天"%int(state.day))
    elif not world.testing:world.announce("新的旅程   ·   按 P 举起相机，拍下眼前的钟")
    pending_save=2.8
func landing(target:Vector3)->Vector3:
    var o=Vector3(target.x,.21,target.z)
    for r in [0.,1.4,2.8,4.5,7.,10.,16.]:
        for j in (1 if r==0. else 16):
            var pos=o+Vector3(cos(j*.392699),0,sin(j*.392699))*r
            if (nav.valid(pos) or r==0.) and hero._can_fit(pos,false,0.):
                var hit=hero.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pos+Vector3.UP*.43,pos-Vector3.UP*.49,1,[hero.get_rid()]))
                if not hit.is_empty():return pos
    return nav.anchors[nav.nearest(o)].pos+Vector3.UP*.16
func go(pos:Vector3,yaw:float=PI,title:String=""):
    var found=landing(pos)
    hero.teleport(found,yaw)
    last_position=found
    refresh_place()
    if title:world.announce("已抵达   ·   "+title)
    places_flash=2.9
    world.sound.emit("ding",.126,.86)
    pending_save=1.7
func save_now(notify:=false)->bool:
    if not active:return false
    world.life.sync()
    state.alert_history=world.life.heat.snapshot()
    world.hands.save_items()
    world.armory.save_items()
    world.daily.save_condition()
    var live=world.climate.live
    state.day=live.original_day if live.active else world.climate.day
    state.time=live.start_hour if live.active else world.atmosphere.clock
    state.weather=live.start_mode if live.active else world.climate.mode
    state.area=current_place
    var p=last_position
    if hero.mode==3:p=hero.return_location
    if hero.water.active:p=hero.water.refuge
    if hero.in_seat:p=hero.seat_return
    if world.traffic.player_aboard:p=nav.safe_point(world.traffic.player_aboard.origin)
    state.where=[p.x,p.y,p.z]
    state.yaw=hero.saved_heading if hero.mode==3 else hero.heading
    state.waypoint=[pin.x,pin.y,pin.z] if pin.is_finite() else []
    state.marked=pin_name
    interval=0.
    pending_save=0.
    var ok=archive.commit(state)
    if notify:
        world.announce(("旅程 %02d 已保存"%archive.slot) if ok else archive.error_info)
        world.sound.emit("mail" if ok else "click",.17)
    return ok
func place_of(p:Vector3)->String:
    if p.x>179 and p.x<191 and p.z>103.6 and p.z<116.4:return "树影咖啡"
    if world.interiors.in_stacks(p):return world.interiors.title_at(p)
    var place=world.wings.title_at(p)
    if place:return place
    if p.x>244. and p.x<300. and p.z>274. and p.z<356.:return "咏曼剧场" if p.z<304. else "综合体育馆"
    if absf(p.x)<21. and p.z>240 and p.z<280:return "世纪之钟"
    if absf(p.x)<23. and p.z> -80 and p.z<55:return "天空之镜"
    if p.x> -52 and p.x<56 and p.z>75 and p.z<154:return "南湖"
    if p.x>348 and p.x<486 and p.z>229 and p.z<392:return "田径场"
    if p.x>238 and p.x<420 and p.z>51 and p.z<111:return "航空展坪"
    return nav.anchors[nav.nearest(p)].title
func refresh_place():
    var pos=hero.global_position
    var name_=place_of(pos)
    if name_!=current_place:
        current_place=name_
        places_flash=3.42
    var anchor=nav.anchors[nav.nearest(pos)]
    if anchor.pos.distance_to(pos)<22. and not state.places.has(anchor.id):
        state.places[anchor.id]=world.climate.day
        if state.places.size()>=20:badge("ramble")
    if pin.is_finite() and pin.distance_to(pos)<5. and not world.course.running:
        world.announce("到达   ·   "+pin_name)
        world.sound.emit("ding",.16,1.11)
        clear_mark()
func clear_mark():
    pin=Vector3.INF
    pin_name=""
func mark(pos:Vector3,label:String):
    pin=pos
    pin_name=label
    world.announce("已标记   ·   "+label)
    world.sound.emit("ding",.11)
func badge(id:String):
    if state.badges.has(id):return
    state.badges[id]=world.climate.day
    pending_save=1.1
    for item in EMBLEMS:
        if item[0]==id:
            world.announce("获得纪念章   ·   "+item[1])
            world.sound.emit("achievement",.255)
            break
func suggestion()->int:
    for i in LETTERS.size():
        if not state.letters.has(str(i)):return i
    return -1
func guidance()->String:
    var live=world.climate.live
    if live.active and not state.daily.has(live.today):
        return "今日邮戳   ·   拍摄"+LETTERS[live.target()].place
    if state.delivery==1:return "把书里的明信片交给南湖的周小满"
    if state.delivery==2:return "带着回信到图书馆找顾明"
    var i=suggestion()
    if i>=0:return "拍摄"+LETTERS[i].place
    if not state.badges.has("lantern"):return "到天空之镜南岸看毕业放映"
    return "风的来信   ·   %d / %d 枚纪念章"%[state.badges.size(),EMBLEMS.size()]
func evaluate()->int:
    var cam=world.camera
    var eye:Vector3=cam.global_position
    var aim:Transform3D=cam.global_transform.affine_inverse()
    var ratio=cam.get_viewport().get_visible_rect().size.aspect()
    var slope=tan(deg_to_rad(cam.fov*.5))
    var best=INF
    var winner=-1
    for i in LETTERS.size():
        var letter=LETTERS[i]
        var dst=letter.pos
        var vector:Vector3=aim*dst
        if vector.z>=-.4:continue
        var dist=eye.distance_to(dst)
        if dist<letter.near or dist>letter.far:continue
        var dy=-vector.z*slope
        var deviation=Vector2(vector.x/(dy*ratio),vector.y/dy)
        if absf(deviation.x)>.735 or absf(deviation.y)>.764:continue
        if i==3 and (eye.y>20. or absf(eye.x-118.)>19. or absf(eye.z+18.)>26.):continue
        if i==6 and (eye.y>7. or absf(eye.x-272.)>27. or eye.z>304. or eye.z<274.):continue
        var probe=PhysicsRayQueryParameters3D.create(eye,dst,1,[hero.get_rid()])
        var obstacle=cam.get_world_3d().direct_space_state.intersect_ray(probe)
        if not obstacle.is_empty() and dst.distance_to(obstacle.position)>letter.edge:continue
        var d=deviation.length()+minf(.5,dist/200.)+(.6 if state.letters.has(str(i)) else 0.)
        if d<best:
            best=d
            winner=i
    return winner
func contact_sheet(file:String,full:=false):
    var path=archive.album_dir().path_join(file.get_file())
    var key=file+("+" if full else "")
    if texture_cache.has(key):return texture_cache[key]
    if not FileAccess.file_exists(path):return null
    var small=path.get_basename()+".thumb.jpg"
    var im=Image.load_from_file(small if not full and FileAccess.file_exists(small) else path)
    if not im:return null
    if not full and im.get_width()>480:im.resize(480,roundi(480.*im.get_height()/im.get_width()),Image.INTERPOLATE_LANCZOS)
    var tex=ImageTexture.create_from_image(im)
    if texture_cache.size()>=32:texture_cache.clear()
    if full:
        for id in texture_cache.keys():
            if id.ends_with("+"):texture_cache.erase(id)
    texture_cache[key]=tex
    return tex
func photograph():
    if recording:return
    if not archive.writable:
        world.announce(archive.error_info)
        return
    recording=true
    var letter=evaluate()
    var scenic=world.tour.lens.scene if world.tour.lens.running else ""
    var current_slot=archive.slot
    world.ui.hide()
    world.sound.emit("shutter",.34)
    await RenderingServer.frame_post_draw
    var image=world.get_viewport().get_texture().get_image()
    world.ui.show()
    if not active or archive.slot!=current_slot:
        recording=false
        return
    var path=archive.photo_path()
    var err=image.save_png(path)
    if err!=OK:
        world.announce("照片写入失败   ·   "+error_string(err))
        recording=false
        return
    var shape=image.get_size()
    image.resize(436,roundi(436.*shape.y/shape.x),Image.INTERPOLATE_LANCZOS)
    image.save_jpg(path.get_basename()+".thumb.jpg",.88)
    var info={"file":path.get_file(),"day":world.climate.day,"time":world.climate.time_label(),"place":current_place,"letter":letter,"shape":[shape.x,shape.y],"weather":world.climate.weather_label()}
    var live=world.climate.live
    if live.active:
        info.beijing=live.today
        if not live.weather.is_empty():
            info.model_time=live.weather.time
            info.temperature=live.weather.temp
        if letter==live.target() and not state.daily.has(live.today):
            info.daily=true
            state.daily[live.today]=letter
            world.announce("今日邮戳   ·   "+LETTERS[letter].place+"   "+live.today)
            world.sound.emit("achievement",.22)
    if scenic!="":
        info.place=scenic
        info["tour"]=world.tour.route.label
        state.tour_pics[scenic]=info.file
        world.tour.stills+=1
        if state.tour_pics.size()>=3:badge("excursion")
    state.photos.push_front(info)
    state.album_count+=1
    # The entire archive stays on disk. Bound the contact sheet's cost.
    if state.photos.size()>720:state.photos.pop_back()
    flash=.27
    if letter>=0 and not state.letters.has(str(letter)):
        state.letters[str(letter)]=info
        world.sound.emit("photo_success",.28)
        world.announce("收到「"+LETTERS[letter].title+"」   ·   J 拆信")
        if state.letters.size()==LETTERS.size():badge("post")
    else:world.announce("照片已冲印   ·   J 查看相册")
    save_now()
    recording=false
func update(dt:float):
    flash=maxf(.0,flash-dt)
    if not active:return
    if world.screen=="photo":
        last_check-=dt
        if last_check<=0.:
            subject=evaluate()
            last_check=.1
    if world.frozen:return
    elapsed+=dt
    warmup=maxf(0.,warmup-dt)
    places_flash=maxf(0.,places_flash-dt)
    state.seconds+=dt
    interval+=dt
    last_check-=dt
    if last_check<=0.:
        last_check=.269
        refresh_place()
    if hero.is_on_floor() and not hero.parkour.active and not hero.water.active and hero.mode!=3 and not hero.in_seat and not world.traffic.player_aboard:last_position=hero.global_position
    if pending_save>0.:
        pending_save-=dt
        if pending_save<=0.:save_now()
    if interval>55.:save_now()

