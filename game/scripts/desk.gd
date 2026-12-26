extends "res://scripts/stationery.gd"
## All pages are navigable without the mouse. Each clickable rectangle is
## drawn in canvas coordinates, so HiDPI and window changes need no hit scaling.
const MENU=[
    ["漫游沙河","enter"],["选择旅程","slots"],["设置","settings"],["操作指南","guide"],["关于作品","credits"],["离开游戏","exit"]]
const PAUSED=[
    ["继续漫游","continue"],["校园地图","map"],["来信与相册","journal"],["计时挑战","trials"],["保存旅程","save"],["设置","settings"],["操作指南","guide"],["回到标题","return"],["保存并离开","exit"]]
const MAP_TABS=["地标","朋友","校园生活","校园各区","楼宇入口","可拾物品"]
const LOG_TABS=["来信","相册","纪念章","足迹","观光车票","运动纪录"]
const GUIDE_TABS=["漫游","交通与挑战","摄影与时间","潜水与动作","接驳与观光","球场","装备","飞行社"]
# [native world stop, index in LIVING]. The starting curb changes the chapter order.
const STATIONS=[[0,5],[1,7],[4,6],[2,4],[3,8]]
const PINS=[
    ["世纪之钟",2.65,268.8,180],["南湖",-7,146,158],["天空之镜",0,43,180],["主楼连廊",0,-109,0],
    ["图书馆圆庭",116,-8,169],["航空展坪",371,91,117],["老校机",444,-4,44],["田径场",380.45,329,168],
    ["咏曼剧场",272,288,180],["南门",10,472,180]]
const FRIENDS=["post","shelf","lake","hangar","runner","concert","brew"]
const LIVING=[
    ["树影咖啡",181.5,110.2,90],["综合体育馆",272,312,0],["东篮球场",278,142,0],["西区蓝道",-243,205,-54],
    ["实验区站",-152.9,75.71,-68.19],["图书馆站",97.1,61.71,-68.19],["体育馆站",226.76,260.78,19],["东门站",395.9,33.19,111.81],["学生公寓站",212.04,-117.78,-161],["游泳馆",241.8,375.,90],["东区食堂",435.,-129.,90],["西区食堂",-262.,-291.,0],
    ["沙河门诊部",438.02,-34.,90],["东区 · 迎风道",261.,-286.,90],["北场 · 斜阳弯",425.,-373.,-90],
    ["南场 · 小飞坡",71.,367.,90],["一号楼 · 开窗",87.96,304.25,180],
    ["篮球 · 东区半场",266.875,164.65,0],["篮球 · 体育馆",272.,343.08,0],
    ["足球 · 点球区",417.502,331.244,-12.949],["网球 · 单打",435.2,154.32,0],
    ["排球 · 发球区",355.4,151.97,0],
    ["训练区 · 翻墙",350.,330.87,180],["训练区 · 攀台",346.,330.87,180],["训练区 · 拳击",355.,330.91,180]]
const DISTRICT=["east","west","north","teaching1","teaching3","lab1","resort","conference","westhall","eastfood"]
var previous_tab:=0
var map_index:=0
var gear_map=false
var gear_slot=-1
var kit_view
var pocket_tab=0
var press_at:=Vector2.ZERO
var hold_detail:=false
var hover_button:=[]
var start_prefs={}
var recent_photo=""
var seen_tip=false

func init(root):
    world=root
    player=world.player
    diary=world.journey
    zh=world.font
    mouse_filter=MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    process_priority=99
    for group in [PINS,[],LIVING,[]]:
        var children=[]
        for row in group:children.append([row[0],Vector3(row[1],.18,row[2]),deg_to_rad(row[3])])
        map_filters.append(children)
    for stop in world.daily.taps.STOPS:
        map_filters[2].append(["饮水 · "+stop[0],Vector3(stop[1],.18,stop[2]+.89),PI])
    map_filters[2].append(["南风巡警局   ·   校外",Vector3(29.,.18,495.75),deg_to_rad(-13.)])
    for id in FRIENDS:
        var p=root.people.observers[id]
        var point=diary.nav.safe_point(p.where+p.travel*2.11,4.) if id!="concert" else p.where+p.travel*2.11
        if id=="brew":point=Vector3(186.16,.14,110.8)
        if point.distance_to(p.where)>4.:point=p.where+p.travel*2.11
        map_filters[1].append([p.full_name+"   ·   "+p.interest,point,diary.face(point,p.where)])
    for id in DISTRICT:map_filters[3].append([diary.nav.title(id),diary.nav.pos(id),PI])
    var doors=[]
    for entry in world.wings.houses:
        var pos=entry.door
        var yaw=entry.entry[2]+PI
        if entry.has("foyer"):
            yaw=PI
            pos.z+=.83
        else:
            pos.x+=sin(entry.entry[2])*3.34
            pos.z+=cos(entry.entry[2])*3.34
        doors.append([entry.name,pos,yaw,int(entry.id)])
    map_filters.append(doors)
    map_filters.append([])
    map_list=map_filters[0]
func reset_messages():
    messages.clear()
    toast_age=0.
    caption_left=0.
func message(s:String):
    if s.begins_with("自由漫游   ·   "):
        # A second preset supersedes the earlier one even during the fade.
        for i in range(messages.size()-1,-1,-1):
            if messages[i].begins_with("自由漫游   ·   "):
                messages.remove_at(i)
                if i==0:toast_age=0.
    if messages.size() and messages[-1]==s:return
    if messages.size()>=3:messages.pop_front()
    messages.append(s)
    if messages.size()==1:toast_age=.0
    else:toast_age=maxf(1.87,toast_age)
func enter(id:String,prior:String):
    here=.0
    buttons.clear()
    hover_button.clear()
    pointer_mode=false
    selection=0
    tab=0
    map_grab=false
    show_detail=false
    match id:
        "now":world.climate.live.refresh()
        "services":world.services.update_time()
        "map":
            map_zoom=1.
            map_pos=Vector2.ZERO
            select_map(0,true)
        "bag":
            var kit=world.armory
            if world.hands.held:pocket_tab=0
            elif kit.active>=0 or (world.hands.bag.is_empty() and (kit.acquired.has(true) or kit.spare.max()>0)):pocket_tab=1
            elif not kit.acquired.has(true) and kit.spare.max()==0:pocket_tab=0
            select_pocket(pocket_tab)
        "photo":clean_photo=false
        "slots":
            slot_info=[]
            for i in 3:slot_info.append(world.archive.read(world.archive.slot_name(i+1)))
            selection=world.archive.slot-1
        "journal":
            if diary.state.letters.size():
                var best_stamp=""
                for key in diary.state.letters:
                    if diary.state.letters[key].file>best_stamp:
                        selection=int(key)
                        best_stamp=diary.state.letters[key].file
            else:selection=0
        "settings":tab=world.prefs.section
        "talk":selection=world.moments.chosen
        "pause","title":selection=0
        "guide":tab=0
    if prior in ["play","bus","title","pause"] and id not in ["play","bus","photo","talk","piano","title"]:world.sound.emit("click",.1,.89)
    queue_redraw()
func _process(dt):
    time+=dt
    here+=dt
    if world.screen=="bag" and tab==1 and DisplayServer.get_name()!="headless":
        if not kit_view:
            kit_view=preload("res://scripts/kit_preview.gd").new()
            add_child(kit_view)
        kit_view.preview(world.armory,selection,time,world.archive.preference.motion)
    elif kit_view:kit_view.stop()
    caption_left=maxf(caption_left-dt,.0)
    if world.screen in ["play","photo","bus","piano"]:
        if messages.size():
            toast_age+=dt
            if toast_age>3.44:
                messages.pop_front()
                toast_age=.0
    if world.screen=="map" and map_zoom>1.:
        var p=Input.get_vector("left","right","forward","back")
        if p.length_squared()>.0:
            map_pos+=p*dt*468./map_zoom
            clamp_map()
    queue_redraw()

func select_map(index:int,nearest:=false,gear:=false,slot:=-1):
    gear_map=index==5 and gear
    gear_slot=slot
    if index==5:
        map_filters[5].clear()
        if gear_map:
            for i in world.armory.LOCKERS.size():
                var entry=world.armory.map_pin(i)
                if slot<0 or entry[3]==slot:map_filters[5].append(entry)
            var here=player.global_position
            map_filters[5].sort_custom(func(a,b):
                if a[4]!=b[4]:return not a[4]
                return here.distance_squared_to(a[1])<here.distance_squared_to(b[1]))
        else:
            for i in world.hands.SITES.size():map_filters[5].append(world.hands.site_pin(i))
    map_list=map_filters[index]
    tab=index
    selection=0
    if nearest:
        var best=INF
        for i in map_list.size():
            var d=player.global_position.distance_squared_to(map_list[i][1])
            if d<best:
                best=d
                selection=i
        if best>2600.:selection=0
    if map_zoom>1.:centre_map()
func centre_map():
    var p=map_list[selection][1]
    map_pos=Vector2(p.x,p.z)
    clamp_map()
func clamp_map():
    if map_view.size.y<=0:return
    var r=map_view.size*.5/map_factor()
    var limit=Vector2(maxf(.0,540.-r.x),maxf(.0,540.-r.y))
    map_pos=map_pos.clamp(-limit,limit)
func map_factor()->float:return map_view.size.y*map_zoom/1082.
func map_world(p:Vector2)->Vector3:
    var a=map_pos+(p-map_view.get_center())/map_factor()
    return Vector3(clampf(a.x,-523.,523.),.22,clampf(a.y,-523.,523.))
func map_screen(p:Vector3)->Vector2:
    return map_view.get_center()+(Vector2(p.x,p.z)-map_pos)*map_factor()
func zoom_by(delta:float,focus:Vector2):
    var initial=map_world(focus)
    map_zoom=clampf(map_zoom*pow(1.4,delta),1.,7.)
    var after=map_world(focus)
    map_pos+=Vector2(initial.x-after.x,initial.z-after.z)
    clamp_map()
func map_go():
    var pin=map_list[selection]
    diary.clear_mark()
    world.travel(pin[1],pin[2],pin[0].get_slice("   ",0))
func map_pin():
    var pin=map_list[selection]
    diary.mark(pin[1],pin[0])
    world.resume_play()
func station_trip(jump:bool):
    if world.tour.active:
        world.resume_play()
        return
    var depot=map_filters[2][STATIONS[selection][1]]
    if jump:
        diary.clear_mark()
        world.travel(depot[1],depot[2],depot[0])
    else:
        diary.mark(depot[1],depot[0])
        world.resume_play()
func pin_letter(jump:bool):
    var dst=diary.LETTERS[selection]
    if jump:
        var angle=diary.face(dst.view,dst.pos)
        world.travel(dst.view,angle,dst.place)
        var q=dst.pos-(player.global_position+Vector3.UP*1.39)
        player.view_pitch=clampf(asin(clampf(q.normalized().y,-1.,1.)),-1.2,1.06)
        player.update_camera(.01,true)
    else:
        diary.mark(dst.view,dst.place)
        world.resume_play()
func page_count()->int:
    match world.screen:
        "title":return MENU.size()
        "pause":return PAUSED.size()
        "slots","trials":return 3
        "lift":return world.interiors.lift_now[2].size()
        "settings":return world.prefs.ROWS[tab].size()
        "bag":return world.armory.IDS.size() if tab==1 else maxi(1,world.hands.bag_rows().size())
        "map":return map_list.size()
        "talk":return world.moments.choices.size()
        "journal":return [diary.LETTERS.size(),maxi(1,diary.state.photos.size()),diary.EMBLEMS.size(),1,STATIONS.size(),1][tab]
    return 1
func cycle_tab(delta:int,exact:=-1):
    var maximum=MAP_TABS.size() if world.screen=="map" else (GUIDE_TABS.size() if world.screen=="guide" else (LOG_TABS.size() if world.screen=="journal" else 3))
    tab=posmod(tab+delta,maximum) if exact<0 else exact
    selection=0
    show_detail=false
    match world.screen:
        "settings":world.prefs.section=tab
        "map":select_map(tab,true)
    world.sound.emit("mail",.08,1.13)
func advance(step:int):
    var n=page_count()
    if world.screen=="map" and absi(step)==10:
        var page=posmod(floori(selection/10.)+signi(step),ceili(n/10.))
        selection=mini(page*10+selection%10,n-1)
    else:selection=posmod(selection+step,n)
    if world.screen=="map" and map_zoom>1.:centre_map()
    if n>1:world.sound.emit("click",.082,.96)
func adjust(delta:int):
    world.prefs.change(world.prefs.ROWS[tab][selection],delta)
func select_pocket(index:int):
    pocket_tab=index
    tab=index
    selection=world.armory.pocket_slot() if tab==1 else 0

func bag_move():
    if tab==0:
        world.hands.transfer(selection)
        return
    var kit=world.armory
    var i=selection
    if kit.pocket_block(i)!="":
        world.sound.emit("click",.09,.68)
        return
    world.back()
    if kit.active==i:kit.stow()
    else:kit.equip(i)

func key_pressed(k):
    var page=world.screen
    if page=="bag":
        if k in world.armory.KEYS:
            select_pocket(1)
            selection=world.armory.KEYS.find(k)
            return
        match k:
            KEY_Q,KEY_E,KEY_TAB,KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D:
                select_pocket(1-tab)
                world.sound.emit("mail",.08,1.13)
            KEY_0:
                if world.armory.active>=0:
                    select_pocket(1)
                    bag_move()
            KEY_O,KEY_ESCAPE:world.back()
            KEY_UP,KEY_W:advance(-1)
            KEY_DOWN,KEY_S:advance(1)
            KEY_ENTER,KEY_KP_ENTER:bag_move()
            KEY_M:find_items()
        return
    if page=="services":
        match k:
            KEY_I,KEY_ESCAPE:world.back()
            KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:service_action("connect")
            KEY_1,KEY_2,KEY_3:service_action("destination",k-KEY_1)
            KEY_O:service_action("source",0)
            KEY_B:service_action("source",2)
            KEY_D:service_action("source",1)
        return
    if k==KEY_I and page in ["title","pause","now"]:
        open_services()
        return
    if k==KEY_L and page in ["title","pause"]:
        open_now()
        return
    if page=="now":
        match k:
            KEY_L,KEY_ESCAPE:world.back()
            KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:now_action("sync")
            KEY_F:now_action("daily_mark")
            KEY_G:now_action("daily_go")
            KEY_O:now_action("bulletin")
        return
    if k==KEY_ESCAPE or (page=="guide" and k==KEY_F1) or (page=="map" and k==KEY_M) or (page=="journal" and k==KEY_J) or (page=="trials" and k==KEY_G):
        if show_detail:
            show_detail=false
            return
        if page=="title":
            selection=MENU.size()-1
            return
        world.back()
        return
    if page in ["guide","map","journal","settings"] and k in [KEY_Q,KEY_E,KEY_TAB]:
        cycle_tab(-1 if k==KEY_Q else 1)
        return
    if page=="settings":
        if k in [KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT]:
            adjust(-1 if k in [KEY_LEFT,KEY_A] else 1)
            return
    if page=="map":
        if gear_map and k in world.armory.KEYS:
            select_map(5,false,true,world.armory.KEYS.find(k))
            return
        match k:
            KEY_EQUAL,KEY_KP_ADD,KEY_PLUS:zoom_by(1,map_view.get_center())
            KEY_MINUS,KEY_KP_SUBTRACT:zoom_by(-1,map_view.get_center())
            KEY_O:select_map(5,true)
            KEY_G:select_map(5,false,true)
            KEY_F3:
                select_map(2)
                selection=LIVING.size()
                for i in range(selection+1,map_list.size()):
                    var p=world.player.position
                    if p.distance_squared_to(map_list[i][1])<p.distance_squared_to(map_list[selection][1]):selection=i
                if map_zoom>1.:centre_map()
            KEY_Y:
                select_map(2)
                selection=LIVING.size()-3
                if map_zoom>1.:centre_map()
            KEY_F,KEY_SPACE:map_pin()
            KEY_X:
                diary.clear_mark()
                world.sound.emit("click",.12)
            KEY_LEFT:cycle_tab(-1)
            KEY_RIGHT:cycle_tab(1)
            KEY_UP:advance(-1)
            KEY_DOWN:advance(1)
            KEY_PAGEUP:advance(-10)
            KEY_PAGEDOWN:advance(10)
            KEY_ENTER,KEY_KP_ENTER:map_go()
        return
    if page=="journal":
        if k==KEY_F and tab==4:
            station_trip(false)
            return
        if k==KEY_F and tab==0:
            pin_letter(false)
            return
        if k==KEY_O and tab==1:
            view_folder()
            return
        if k in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
            advance(-1 if k in [KEY_LEFT,KEY_A] else 1)
            return
        if k in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:
            var n=[1,3,3,1,1,1][tab]
            advance(n*(-1 if k in [KEY_UP,KEY_W] else 1))
            return
    if page=="guide" and k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
        cycle_tab(-1 if k in [KEY_LEFT,KEY_A] else 1)
        return
    if page=="talk" and k>=KEY_1 and k<=KEY_4:
        world.moments.pick(k-KEY_1)
        return
    match k:
        KEY_W,KEY_UP,KEY_LEFT,KEY_A:advance(-1)
        KEY_S,KEY_DOWN,KEY_RIGHT,KEY_D:advance(1)
        KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E:activate()
func view_folder():
    if world.archive.writable and not world.testing:OS.shell_open(world.archive.album_dir())
func activate():
    var page=world.screen
    match page:
        "title","pause":
            var action=(MENU if page=="title" else PAUSED)[selection][1]
            match action:
                "enter":world.enter(true)
                "continue":world.back()
                "save":
                    world.resume_play()
                    diary.save_now(true)
                "return":world.to_title()
                "exit":world.leave()
                _:world.open_page(action)
        "slots":
            world.archive.select(selection+1)
            world.enter(true)
        "settings":adjust(1)
        "talk":world.moments.pick(selection)
        "lift":world.interiors.choose(selection)
        "map":map_go()
        "trials":world.start_trial(selection)
        "journal":
            if tab==0:pin_letter(true)
            elif tab==1 and diary.state.photos.size()>0:show_detail=not show_detail
            elif tab==4:station_trip(true)
        "guide":cycle_tab(1)
        "credits":world.back()
func hit(p:Vector2):
    for i in range(buttons.size()-1,-1,-1):
        if buttons[i][0].has_point(p):return buttons[i]
    return []
func pointer(e):
    mouse_at=e.position
    if e is InputEventMouseMotion:
        if map_grab and world.screen=="map":
            map_pos-=e.relative/map_factor()
            drag_count+=e.relative.length()
            clamp_map()
            return
        pointer_mode=true
        var under=hit(mouse_at)
        if world.screen=="piano" and world.moments.instrument.pointer:
            world.moments.instrument.drag(int(under[2]) if under.size() and under[1]=="keyboard" else -1)
        if under.size() and under[1] in ["pick","option","focus","keyboard","person","view"]:
            if under[1]!="keyboard" and under[2]>=0:selection=under[2]
            hovered_label=under[1]
        return
    if not e is InputEventMouseButton:return
    if not e.pressed:
        if e.button_index==MOUSE_BUTTON_LEFT:
            map_grab=false
            if world.screen=="piano":
                world.moments.instrument.pointer=false
                world.moments.instrument.drag(-1)
        return
    var action=hit(e.position)
    if e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
        var step=1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
        if world.screen=="map" and map_view.has_point(e.position):zoom_by(-step,e.position)
        else:advance(step)
        return
    if e.button_index==MOUSE_BUTTON_RIGHT:
        if world.screen=="map" and map_view.has_point(e.position):
            diary.mark(map_world(e.position),"自定位置")
        elif world.screen=="talk":world.moments.end_talk()
        elif world.screen=="piano":world.moments.leave_piano()
        elif show_detail:show_detail=false
        elif world.screen!="title":world.back()
        return
    if e.button_index!=MOUSE_BUTTON_LEFT:return
    if world.screen=="map" and map_view.has_point(e.position) and action.is_empty():
        map_grab=true
        drag_count=0.
        return
    if action.is_empty():return
    var i=action[2]
    match action[1]:
        "now_page":open_now()
        "services_page":open_services()
        "connect","destination","source","preset":service_action(action[1],i)
        "sync","daily_mark","daily_go","bulletin":now_action(action[1])
        "pick":
            selection=i
            activate()
        "option":
            selection=i
            adjust(action[3])
        "back":
            if show_detail:show_detail=false
            else:world.back()
        "focus":
            selection=i
            if world.screen=="map":
                if e.double_click:map_go()
                elif map_zoom>1.:centre_map()
        "station_mark":station_trip(false)
        "station_jump":station_trip(true)
        "station_select":
            selection=i
            if e.double_click:station_trip(true)
        "supply":select_map(5,i==0,i==1)
        "gear_slot":select_map(5,false,true,i)
        "map_previous":advance(-10)
        "map_next":advance(10)
        "point":
            selection=i
            if e.double_click:map_go()
        "tab":cycle_tab(0,i)
        "keyboard":
            world.moments.instrument.pointer=true
            world.moments.instrument.drag(i)
        "transpose":world.moments.instrument.transpose(i)
        "view_keys":world.moments.instrument.view(world.moments.instrument.angle+1)
        "record_keys":world.moments.instrument.record_toggle()
        "play_keys":world.moments.instrument.replay_toggle()
        "leave":world.moments.leave_piano()
        "pocket":select_pocket(i)
        "bag_focus":
            selection=i
            if e.double_click:bag_move()
        "bag_move":bag_move()
        "find_items":find_items()
        "travel":map_go()
        "mark":map_pin()
        "unmark":diary.clear_mark()
        "album":view_folder()
        "photo_visit":pin_letter(true)
        "photo_mark":pin_letter(false)
        "photo":
            if show_detail:show_detail=false
            else:
                selection=i
                show_detail=true
        "page":advance(i)
        "zoom":zoom_by(i,map_view.get_center())


func find_items():
    var slot=selection if world.screen=="bag" and tab==1 else -1
    world.change("map")
    select_map(5,slot<0,slot>=0,slot)

func open_services():
    if world.screen=="title":world.enter(true)
    elif world.screen=="pause":world.resume_play()
    world.open_page("services")

func service_action(code:String,index:=-1):
    var feeds=world.services
    match code:
        "connect":
            feeds.toggle()
            world.sound.emit("click",.14)
        "destination":
            var p=Vector3(116,.21,-8.) if index==0 else world.nav.pos("eastfood" if index==1 else "westhall")
            diary.mark(p,["沙河图书馆","东区食堂","西区食堂"][index])
            world.resume_play()
        "source":
            if not world.testing:OS.shell_open(feeds.URLS[index])
        "preset":world.select_scene(world.climate.SHORTCUTS[index])

func open_now():
    if world.screen=="title":world.enter(true)
    elif world.screen=="pause":world.resume_play()
    world.open_page("now")

func now_action(action:String):
    var live = world.climate.live
    match action:
        "sync":
            if live.active:live.stop()
            else:live.start()
            world.sound.emit("click",.14)
        "daily_mark","daily_go":
            selection=live.target()
            pin_letter(action=="daily_go")
        "bulletin":
            if not world.testing:OS.shell_open(live.NOTICES)
