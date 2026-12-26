extends "res://scripts/flight_instruments.gd"
func _draw():
    if world==null or world.clean:return
    w=size.x
    h=size.y
    mid=size*.5
    mx=mid.x
    my=mid.y
    inset=(size-Vector2(1600,900))*.5
    buttons.clear()
    match world.screen:
        "play","bus":
            if player.school.active and world.archive.preference.hud:flight_panel(player.school)
            else:ambient_ui()
        "talk":dialogue()
        "photo":graticule()
        "piano":keys_screen()
        "now":now_page()
        "services":services_page()
        "bag":backpack_page()
        "map":campus_map()
        "journal":logbook()
        "guide":how_to()
        "lift":lift_options()
        "trials":trials()
        "title":main_menu(false)
        "pause":main_menu(true)
        "settings":settings()
        "slots":slots()
        "credits":credits()
        _:
            pen(60.,76.,world.screen,24,TEXT,NUM)
    if world.life.timer>.0:aftermath()
    if world.fading>0.:wash(0,0,w,h,Color(NAVY,clampf(world.fading*1.77,.0,1.)))

func main_menu(paused:bool):
    var db=world.archive.current
    var x=mx-680.
    var arr=PAUSED if paused else MENU
    var a=.914 if paused else .854
    fade(0,0,x+237.,h,Color(NAVY,.98),Color(NAVY,a))
    fade(x+237.,0,618.,h,Color(NAVY,a),Color(NAVY,.0))
    fade(0,h-160.,w,160.,Color(NAVY,.0),Color(NAVY,.74),true)
    if paused:wash(0,0,w,h,Color("001728",.32))
    var top=my-373.
    plane_brand(x+19,top+7,18.,GOLD)
    pen(x+56,top+8,"SHAHE    /    WIND LETTERS",21,TEXT,NUM)
    var y=my-14.
    var delta=55.
    if paused:
        pen(x-7,top+92,"稍作停留",69,TEXT,PEN)
        pen(x,top+157,diary.current_place+"     /     第 %d 天     %s    %s"%[int(world.climate.day),world.climate.time_label(),world.climate.weather_label()],20,CELADON)
        y=my-150.
        delta=51.
    else:
        var dy=3.*sin(time*.68)
        pen(x-16,top+150+dy,"沙河",167,CREAM,PEN)
        wash(x+321,top+147+dy,34,61,RUST)
        pen(x+338,top+164+dy,"风",25,CREAM,PEN,1)
        pen(x+338,top+190+dy,"信",25,CREAM,PEN,1)
        stroke(x,top+278,x+58,top+278,Color(GOLD,.72),2.)
        pen(x+83,top+279,"风  的  来  信",40,GOLD,WEN)
    for i in arr.size():
        var sy=y+i*delta
        var active=selection==i
        var label=arr[i][0]
        if not paused and i==0 and not db.is_empty():label="继续旅程"
        if active:
            fade(x-31,sy-delta*.423,363.,delta*.846,Color("f2dbb2",.19),Color("fbd695",0.))
            stroke(x-31,sy-delta*.405,x-31,sy+delta*.405,GOLD,3.)
            plane_brand(x+9,sy+1,11.,GOLD)
        pen(x+(40 if active else 5),sy,label,26 if active else 23,GOLD if active else TEXT,WEN)
        if i==0 and not paused:
            var tag="旅程 %02d"%world.archive.slot+("    ·    "+db.get("area","") if db.size() else "")
            pen(x+180,sy+1,tag,17,SOFT,zh,0,300)
        button(x-35,sy-delta*.49,392,delta*.98,"pick",i)
    stroke(x,my+346,x+287,my+346,FAINT)
    var bl=x
    bl=cap(bl,my+386,"W / S","选择",TEXT,true)
    bl=cap(bl,my+386,"ENTER","确定",TEXT,true)
    button(bl-7,my+362,137,46,"now_page")
    bl=cap(bl,my+386,"L","此刻沙河",GOLD,true)
    cap(bl,my+386,"I","校园服务",CELADON,true)
    button(bl-7,my+362,145,46,"services_page")
    if not paused:
        pen(w-66,h-73,"北京航空航天大学    沙河校区",20,TEXT,WEN,2,-1,true)
        pen(w-66,h-42,"AUTUMN     /     2026                       SHAHE, BEIJING",17,Color(TEXT,.86),NUM,2,-1,true)
        if here<.69:wash(0,0,w,h,Color(NAVY,clampf(.93-here*1.64,.0,.9)))
    elif world.archive.last_written>0:
        pen(w-66,h-64,"本地存档    /    旅程 %02d"%world.archive.slot,18,TEXT,zh,2)
func settings():
    var pref=world.prefs
    start_book("设置","PREFERENCES",pref.TABS)
    var rows=pref.ROWS[tab]
    var x=mx-712.
    for i in rows.size():
        var row=rows[i]
        var active=selection==i
        var y=my-259+i*70
        if active:
            wash(x,y-32,829,64,Color(TEXT,.091))
            stroke(x,y-32,x,y+32,GOLD,3.)
        var c=GOLD if active else TEXT
        pen(x+26,y,row[1],23,c)
        pen(x+566,y,"‹",40,c,NUM,1)
        pen(x+666,y,pref.formatted(row),23,c,zh,1)
        pen(x+769,y,"›",40,c,NUM,1)
        stroke(x,y+34,x+829,y+34,Color(FAINT,.5*FAINT.a))
        button(x,y-34,625,68,"option",i,-1)
        button(x+625,y-34,207,68,"option",i,1)
    x=mx+205.
    pen(x,my-258,"说明",28,GOLD,WEN)
    paragraph(x,my-191,pref.NOTES[rows[selection][0]],487,22,TEXT)
    stroke(x,my+99,x+503,my+99,FAINT)
    pen(x,my+155,"渲染设备",21,SOFT)
    pen(x,my+201,pref.gpu,25,TEXT,NUM,0,504)
    var status="光追已启用" if world.ray_on else ("支持硬件光追" if pref.rt_capable else "常规渲染")
    pen(x,my+252,str(DisplayServer.window_get_size().x)+" × "+str(DisplayServer.window_get_size().y)+"     "+status,18,CELADON)
    footer([["Q / E","选项卡"],["W / S","选择"],["A / D","调整"],["ESC","保存并返回"]])
func slots():
    start_book("选择旅程","THREE JOURNEYS")
    for i in 3:
        var item=slot_info[i]
        var x=mx-709.+482*i
        var y=my-244.
        var hot=i==selection
        wash(x,y,444,477,CREAM if hot else Color(CREAM,.064))
        box(x,y,444,477,Color(CREAM,.23))
        var ink=INK if hot else TEXT
        var tag=RUST if hot else CELADON
        pen(x+40,y+58,"旅程",25,ink,WEN)
        pen(x+105,y+54,"0"+str(i+1),38,tag,NUM)
        stroke(x+40,y+103,x+404,y+103,Color(ink,.24))
        if item.is_empty():
            plane_brand(x+204,y+215,65.,Color(tag,.78))
            pen(x+222,y+332,"一封空白的信",29,ink,WEN,1)
            pen(x+222,y+411,"从世纪之钟出发",19,tag,null,1)
        else:
            pen(x+40,y+162,item.get("area","沙河"),40,ink,WEN)
            pen(x+40,y+223,"第 %d 天     ·     %d 分钟"%[item.day,ceili(item.seconds/60.)],21,ink)
            pen(x+40,y+275,"%d 封来信     %d 张照片"%[item.letters.size(),item.album_count],21,ink)
            pen(x+40,y+340,item.stamp,23,tag,NUM)
            pen(x+40,y+410,"继续这段旅程",20,ink)
        button(x,y,444,477,"pick",i)
    pen(mx,my+302,"每段旅程独立保存照片、来信、朋友和计时纪录。",19,SOFT,zh,1)
    footer([["A / D","选择"],["ENTER","出发"]])
func credits():
    start_book("关于作品","CREDITS   &   SOURCES")
    var x=mx-693.
    pen(x,my-230,"沙河 · 风的来信",55,TEXT,PEN)
    pen(x,my-147,"北京航空航天大学沙河校区    /    独立校园漫游作品",24,GOLD,WEN)
    paragraph(x,my-64,"地面布局参照校方 2026 年秋季平面图、公开影像与开放地理数据。人物、情节、公共空间内景和部分地标为艺术创作。此作与学校没有隶属关系，仅供游戏探索。",596,21,SOFT)
    postmark(x+74,my+206,62.,Color(CORAL,.75))
    x=mx+37
    var refs=[
        ["引擎与声音","Godot Engine   /   原创配乐与合成环境音"],
        ["地图及地理数据","© OpenStreetMap contributors   ·   ODbL 1.0"],
        ["环境、人物与动物","Poly Haven   /   MakeHuman   /   vinish.dev (CC BY 4.0)"],
        ["字体","霞鹜文楷   /   马善政楷书   /   Barlow Condensed"],
        ["资料与授权","详见随附文件中的考据笔记与第三方许可。"]]
    for i in refs.size():
        var y=my-240+i*119
        pen(x,y,refs[i][0],19,CELADON)
        pen(x,y+45,refs[i][1],21,TEXT,null,0,657)
    footer([["ESC","返回"]])


const GUIDE=[
    [
        ["W A S D","相对镜头移动，配合鼠标或方向键环顾"],
        ["SHIFT / CTRL","按住冲刺或慢走，V 切换视角"],
        ["SPACE","跳跃或抓墙，再按攀上，A/D 横移，X 松手"],
        ["E","交谈、坐下、弹琴、翻过敞开的窗台"],
        ["M","地图内 Y 训练，O 物品，F3 饮水，Enter 前往"],
        ["U / X / O","拾取或放下 / 松手 / 打开背包"],
        ["左键 / K","持球长按左键投篮，Y 运球。空手出拳，Y 格挡"],
        ["J / HOME / F2","手记 / 回到大钟广场 / 开合雨伞"],
        ["F5 / ESC","保存旅程或暂停"]],
    [
        ["1 / 2 / 4","自行车、轿车、电动自行车"],
        ["3","放飞遥控滑翔机，再按一次回到放飞处"],
        ["F / Q","上车或下车，附近有多辆车时按 Q 切换"],
        ["W / S","前进或倒车，驾驶滑翔机时俯冲或抬头"],
        ["A / D","左右转向，空中横滚转弯"],
        ["E / Q","滑翔机升高或降低"],
        ["H / SPACE","车铃或鸣笛，空格制动"],
        ["SHIFT / Y","按住加速上坡，车辆受损时停稳按 Y 检修"],
        ["G / X","选择计时挑战或退出计时"]],
    [
        ["P / RMB","举起相机或收起相机"],
        ["WASD / E Q","移动相机，Shift 加速，滚轮变焦"],
        ["SPACE / LMB","拍照，原图自动保存到本地"],
        ["G / TAB","取景网格和界面开关"],
        ["T / R","快进或换天气，同时退出同步"],
        ["N","切换原创曲目或关闭电台"],
        ["F6 - F10","白天、夜晚、雪景、雨季、放晴"],
        ["F11","切换全屏与窗口"],
        ["L / I","此刻沙河 / 校园服务与天气预设"]],
    [
        ["W / SPACE","走入水中，也可以助跑后跳入"],
        ["SHIFT / CTRL","加速游泳或慢慢划水"],
        ["Q / E","按住下潜或上浮，松开保持深度"],
        ["SPACE","在水面蹬水，在水下上浮"],
        ["H","在南湖轻拍水面，吸引附近的鱼群"],
        ["F","直接回到下水处"],
        ["V / P","切换水下视角或拍摄水下照片"],
        ["C","在地面蹲行，再按一次站起"],
        ["B","跳一支舞，移动即停"]],
    [
        ["E","到站后打开接驳菜单，或在手记里选择发车站"],
        ["1 / 2 / 3","等车或乘车、自己开观光车、自动巡航"],
        ["V","切换跟车、驾驶座、靠窗乘客视角"],
        ["Q","切换手动和巡航，按 WASD 也可直接接手"],
        ["E","途中暂停或恢复巡航，到站后提前出发"],
        ["C","停靠时欣赏风景，移动鼠标可回到车上"],
        ["P","在风景镜头中拍明信片，收进手记相册"],
        ["Z","用电脑已安装的中文语音朗读导览字幕"],
        ["X / F","结束观光，停车后下车"]],
    [
        ["E","在球场开局，运球时换手或换脚，无球时抢断"],
        ["WASD / SHIFT","自由跑位，按住 Shift 冲刺"],
        ["SPACE","起跳，可在空中投篮、截击或扣球"],
        ["LMB / K","主动作，按住蓄力，松开出手"],
        ["RMB / L","传球、向队友要球、网球切削或排球垫球"],
        ["E","网球或排球中，提前按下可在近身时回击"],
        ["F","切换辅助和自由瞄准，移动鼠标改变方向"],
        ["Q","切换单练和对抗，比分归零"],
        ["R / X","重新发球或结束比赛，战绩记入手记"]],
    [
        ["M → G","装备地图，按对应装备键筛选，G 显示全部"],
        ["E / U","搜查箱子或捡一件 / 收取附近整组补给"],
        ["5 / 6 / 7","切换玄鸟手枪、风隼短卡宾枪、余烬投掷弹"],
        ["8 / 9 / − / =","长风霰弹枪、雨燕冲锋枪、岚烟雾弹、星轨脉冲步枪"],
        ["LMB / RMB","左键使用，右键瞄准，风隼可按住连发"],
        ["R / X","换弹或检视，长风逐发补装，开火可打断"],
        ["V / 0","切换第一人称视角 / 把装备收进背包"],
        ["O / Enter","打开背包，Q 或 E 换栏，选中后取出或收好"],
        ["F4","通缉时停稳，空出双手并按住，举手配合巡查"]],
    [
        ["F3","在室外步行时加入飞行社，也可到航空展坪按 E"],
        ["E / Q","增加或减少油门，松键保持当前推力"],
        ["S / W","抬头或低头，低速拉杆无法起飞"],
        ["A / D","滑跑时转向，离地后控制坡度"],
        ["C / SPACE","收放襟翼，落地后按空格制动"],
        ["V / G","切换座舱视角或显示航线"],
        ["B / X","直接练习着陆或回跑道重来"],
        ["F","结束训练，返回原来的位置"]]]
const TIPS=[
    ["第一封信","站在钟前按 P，把钟放进镜头。取景框亮起后按空格，再按 P 收起相机，按 J 拆信。","地图里的朋友","按 M 打开地图，用 Q / E 换到朋友页。陆遥在钟旁，顾明等在图书馆，周小满在湖边。"],
    ["接驳车","在站点按 E 查看班次。车到身边时按 F 可直接上车。靠近车辆按 Shift + F 接手驾驶，按 F 或 Esc 可取消。","校园巡查","抢车或严重碰撞会引来巡逻队。下车后和原车主交谈可归还车辆。受伤时可去门诊部、宿舍或食堂恢复生命。"],
    ["相册","J 打开手记，用 Q / E 换页。A / D 翻看照片，Enter 放大，O 打开本地目录。","时间的礼物","为八张来信拍齐照片之后，去天空之镜南岸按 E。也可以在大钟旁和陆遥聊聊。"],
    ["两片天空","在南湖或天空之镜朝岸边游可自动上岸。潜下去可以从镜池的步道下穿过去。游戏里的水深和潜游路线是虚构的。","打捞北斗","水下藏着七架星光纸飞机，镜池三架，南湖四架。下潜后跟随标记靠近，集齐后再去夜游。"],
    ["一日向导","按 J，切到观光车票，选中站台后按 Enter 出发。学生公寓发晨光东线，其余四站发南风环线。","沿路停一停","手动驾驶时，在每站的标记前停稳。跟车视角巡航会自动展示风景，按 P 收藏三个不同景点可得纪念章。"],
    ["临场发挥","自由练习可在东篮球场按 U 捡球，按住 Y 运球，松开收球。面朝篮圈，按住左键到绿区松开，K 传球。按 E 切到正式球局。","组队开赛","篮球和足球会有一名队友，网球和排球由对手接发。先得五分且领先两分的一方获胜，按 R 可再来一场。"],
    ["附近物资","地上有装备和弹药，满载会留下余量。可先捡弹药，再找对应的装备。装备不占日用品格，随旅程保存。","校园巡查","巡警从南门外出发。被示停时可跑开或按住 F4 配合。失去视线后逐星降级。只有持续发生严重事件才会升到高星。"],
    ["从 09 起飞","按住 E 加满油门，约 80 km/h 时按住 S，离地十余米后松开。穿环时轻点 A 或 D 转弯。连续大角度抬头会失速。","落地再签到","按 B 进入着陆练习。保持机翼水平，接近入口时按住 Q 收油。落地后按空格刹停。练习计入手记，环校需连续穿过八环再落地。"]]
func how_to():
    start_book("操作指南","FIELD NOTES",GUIDE_TABS)
    var x=mx-692.
    var rows=GUIDE[tab]
    for i in rows.size():
        var y=my-264.+i*67.
        var row=rows[i]
        pen(x,y,row[0],24,GOLD,NUM)
        pen(x+189,y,row[1],21,TEXT,zh,0,588.)
        stroke(x,y+31.,x+795.,y+31.,Color(CELADON,.122))
    var notes=TIPS[tab]
    x=mx+187.
    for i in 2:
        var top=my-247.+i*258
        plane_brand(x+13.,top,14.7,CELADON)
        pen(x+57.,top,notes[2*i],29,TEXT,WEN)
        paragraph(x,top+67,notes[2*i+1],480,21,SOFT,null,38.)
    footer([["Q / E","换页"],["ESC","返回"]])
func trials():
    start_book("计时挑战","AGAINST THE CLOCK")
    var course=world.course
    var best=diary.state.best
    for j in 3:
        var spec=course.EVENTS[j]
        var x=mx-714.+483.*j
        var y=my-266.
        var hot=selection==j
        wash(x,y,453,516,Color(CREAM,.14 if hot else .047))
        if hot:stroke(x,y-3.,x+453.,y-3.,GOLD,3.14)
        var area=Rect2(x+12,y+13,429,192)
        if course.gates.size()<=j:course.prepare(j)
        var line=course.gates[j]
        var lo=Vector2.INF
        var hi=-Vector2.INF
        for loc in line:
            var v=Vector2(loc.x,loc.z)
            hi=hi.max(v)
            lo=lo.min(v)
        var factor=minf(370./(hi.x-lo.x+1.),150./(hi.y-lo.y+1.))
        map_slice(area,(lo+hi)*.5,factor)
        var poly=PackedVector2Array()
        for pos in line:poly.append(area.get_center()+(Vector2(pos.x,pos.z)-(lo+hi)*.5)*factor)
        draw_polyline(poly,GOLD if hot else CELADON,3.,true)
        for dot in poly:disc(dot,2.3,TEXT)
        plane_brand(poly[0].x,poly[0].y,11.,CORAL)
        pen(x+30.,y+250.,spec[1],30,GOLD if hot else TEXT,WEN)
        pen(x+420,y+249.,["跑步","骑行","飞行"][j],19,SOFT,null,2)
        paragraph(x+30.,y+306.,spec[2],388.,19,TEXT,zh,30.)
        stroke(x+30.,y+399,x+421.,y+399.,FAINT)
        var record=course.fmt(best[spec[0]].time) if best.has(spec[0]) else "—"
        pen(x+30.,y+440.,"个人最佳",18,SOFT)
        pen(x+422.,y+440.,record,24,CELADON,NUM,2)
        pen(x+30.,y+478.,"金翼目标",18,SOFT)
        pen(x+422.,y+478.,course.fmt(spec[4]),24,GOLD,NUM,2)
        button(x,y-15.,453.,555.,"pick",j)
    pen(mx,my+308.,"按 Enter 前往起点，倒计时后出发。中途按 X 可以自由离开。",20,SOFT,zh,1)
    footer([["A / D","选择"],["ENTER","开始"],["ESC","返回"]])


func now_page():
    var live=world.climate.live
    start_book("此刻沙河","SHAHE   /   LOCAL TIME")
    var x=mx-694.
    var y=my-283.
    var right=mx+95.
    var linked=live.active
    var sample=live.weather
    pen(x,y,live.today.replace("-","  /  ")+"      北京时间",22,SOFT)
    pen(x-3,y+86,world.climate.time_label() if linked else live.hm(floorf(live.hour*60.)/60.),98,TEXT,NUM)
    disc(Vector2(x+253,y+76),5.,CELADON if linked else SOFT)
    pen(x+274,y+76,"同步中" if linked else "自由漫游",23,CELADON if linked else SOFT)
    var temp=live.summary() if linked else "未同步"
    pen(x+688,y+73,temp,37,GOLD,WEN,2,270.)
    var wind="风速 %.1f m/s    ·    %s" % [sample.speed,Time.get_time_string_from_unix_time(sample.time+live.OFFSET).left(5)] if linked and not sample.is_empty() else ""
    pen(x+688,y+121,wind+"    "+(live.meteo_status if linked else "天气未连接"),18,SOFT,zh,2)
    # Local solar elevation throughout the day, in Beijing civil time.
    var baseline=y+291.
    var curve=PackedVector2Array()
    for i in 145:
        var altitude=live.direction(i/6.).y
        var pt=Vector2(x+688.*i/144.,baseline-118.*altitude)
        curve.append(pt)
        if altitude>0.:stroke(pt.x,baseline,pt.x,pt.y,Color(GOLD,.084),4.9)
    draw_polyline(curve,Color(GOLD,.76),2.,true)
    stroke(x,baseline,x+688,baseline,FAINT)
    for h0 in [live.sunrise,live.sunset]:
        var px=x+688.*h0/24.
        disc(Vector2(px,baseline),4.,GOLD)
        pen(px+(51. if h0<12. else -51.),baseline+29.,("日出   " if h0<12. else "日落   ")+live.hm(h0),19,TEXT,zh,1)
    var marker=Vector2(x+688.*live.hour/24.,baseline-118.*live.direction(live.hour).y)
    disc(marker,18,Color(GOLD,.13))
    disc(marker,8,GOLD)
    pen(x,y+447,"光照依据校区经纬度估算，天气来自 Open-Meteo 网格模型。",19,SOFT)
    pen(x,y+481,"人流、动物与接驳车由游戏模拟。按 T 或 R 可退出同步。",19,SOFT)
    label_button(x,y+564,308.,"Enter    "+("恢复自由漫游" if linked else "开启联网同步"),true,"sync")
    label_button(x+343,y+564,343.,"I    校园服务与天气预设",false,"services_page")
    stroke(mx+49,y-3,mx+49,y+592,FAINT)
    var letter=diary.LETTERS[live.target()]
    pen(right,y,"今日邮戳",32,GOLD,WEN)
    pen(mx+691,y,"已收集   %d   天" % diary.state.daily.size(),20,CELADON,zh,2)
    var collected=diary.state.daily.has(live.today)
    pen(right,y+65,letter.place+"     /     "+("今日已盖章" if collected else "等待快门"),26,TEXT)
    pen(right,y+109,letter.hint,20,TEXT,zh,0,590.)
    pen(right,y+148,"开启同步后，按 P 取景，空格拍照。每天零点换一处地标。",19,SOFT,zh,0,598.)
    label_button(right,y+220,265,"F    标记机位",false,"daily_mark")
    label_button(right+295,y+220,294,"G    前往拍摄",false,"daily_go")
    stroke(right,y+290,mx+690,y+290,FAINT)
    pen(right,y+342,"北航总务部   /   沙河公告",26,TEXT,WEN)
    pen(mx+690,y+342,"O    查看官网",19,GOLD,zh,2)
    button(mx+545,y+313,160,58,"bulletin")
    if linked:
        for i in live.bulletins.size():
            var row=live.bulletins[i]
            pen(right,y+400+48*i,row[0],21,CELADON,NUM)
            var title=row[1].trim_prefix("关于").trim_suffix("的通知")
            title=title.trim_prefix("沙河校区")
            if title.length()>30:title=title.left(29)+"…"
            pen(right+107,y+400+48*i,title,19,TEXT,zh,0,490.)
        pen(right,y+566,live.news_status+"    ·    所列为发布日期，执行时间请查原文。",18,SOFT,zh,0,590.)
    else:
        paragraph(right,y+422,"开启同步后将访问 Open-Meteo 和北航总务部，读取沙河附近的天气与校区公告。游戏使用固定坐标，无需定位。",575,21,SOFT,zh,37.)
    footer([["L","返回漫游"],["ENTER","切换同步"],["O","在浏览器打开公告页"]])

func service_header(x:float,y:float,title:String,source:String,index:int):
    pen(x,y,title,30,TEXT,WEN)
    pen(x+647.,y,source,18,CELADON,zh,2)
    button(x+459.,y-22.,194.,44.,"source",index)

func services_page():
    var feed=world.services
    start_book("校园服务","SHAHE   /   CAMPUS SERVICES")
    var x=mx-698.
    var y=my-286.
    var r=mx+51.
    var online=feed.enabled
    pen(mx+407,my-369,"北京时间    "+feed.stamp,22,TEXT,zh,2)
    stroke(mx,my-287,mx,my+241,FAINT)
    service_header(x,y,"沙河图书馆","O    查看图书馆统计",0)
    service_header(r,y,"沙河食堂","D    查看营业时间表",1)
    service_header(x,y+298,"班车与摆渡车","B    查看校方时刻表",2)
    if online:
        var seat=feed.library.get("座位")
        if seat:
            pen(x,y+78,str(seat.available),68,GOLD,NUM)
            pen(x+width_of(str(seat.available),68,NUM)+18.,y+90,"/   %d   预约座位空闲"%seat.total,21,TEXT)
            var stamp=Time.get_time_string_from_unix_time(seat.time)
            pen(x+647,y+90,stamp+"    校方数据",17,SOFT,zh,2)
            stroke(x,y+129,x+647,y+129,FAINT,5.)
            if seat.available>0:
                stroke(x,y+129,x+647.*seat.available/seat.total,y+129,GOLD,5.)
        else:
            pen(x,y+81,"预约空座暂不可用    ·    "+feed.status[0],21,SOFT)
        for i in 3:
            var kind=["在馆","研讨间","寄存柜"][i]
            var value=feed.library.get(kind)
            var left=x+i*223.
            pen(left,y+169,["当前在馆","空闲研讨间","空闲寄存柜"][i],17,SOFT)
            var number="—"
            if value:
                number="%d 人"%value.value if i==0 else "%d / %d"%[value.available,value.total]
                pen(left+106,y+169,Time.get_time_string_from_unix_time(value.time).left(5),15,SOFT)
            pen(left,y+204,number,24,TEXT)
        pen(x,y+243,"统计仅覆盖预约系统，实际空座以现场为准。  "+feed.status[0],17,SOFT,zh,0,647.)
        for i in 4:
            var t=feed.next_bus(feed.buses,i,feed.weekday,feed.minute)
            var cy=y+355+i*41.
            pen(x,cy,feed.ROUTES[i].replace("校区","").replace("→","   →   "),20,TEXT)
            if not t.is_empty():
                pen(x+443,cy,("明日   " if t[2] else "")+feed.hm(t[0]),22,GOLD,zh,2)
                pen(x+646,cy,("计划发车时刻" if t[1]==0 else "距发车 %d 分钟"%t[1]),17,SOFT,zh,2)
            else:pen(x+647,cy,feed.status[2] if feed.buses.is_empty() else "无匹配班次",18,SOFT,zh,2)
        pen(x,y+524,"日常计划，不含临时调班、余票及 GPS 定位。",17,SOFT)
        pen(r,y+47,"按校方营业表计算，未接入排队人数。    "+feed.status[1],17,SOFT,zh,0,648.)
        for i in 2:
            var zone="东区" if i==0 else "西区"
            var top=y+102+i*224.
            pen(r,top,zone,23,GOLD,WEN)
            stroke(r+71,top,r+647,top,FAINT)
            var row=0
            for id in feed.meals:
                if not id.begins_with(zone) or row>=4:continue
                var state=feed.meal_state(feed.meals[id],feed.minute)
                var sy=top+45.+42.*row
                pen(r,sy,id.trim_prefix(zone),19,TEXT,zh,0,331.)
                var col=CELADON if state[0] else SOFT
                disc(Vector2(r+358,sy),4.,col)
                pen(r+377,sy,"供餐时段" if state[0] else "非供餐时段",17,col)
                pen(r+647,sy,state[1],18,col,zh,2)
                row+=1
            if row==0:pen(r,top+65,"暂无时段数据",19,SOFT)
    else:
        paragraph(x,y+66,"查看沙河校区的预约空座、在馆人数、空闲研讨间与寄存柜。各项标明校方更新时间，超过 10 分钟的数字自动隐藏。",624,23,SOFT,zh,43.)
        paragraph(x,y+359,"按北京时间查往返学院路和地铁沙河站的下一班车。依据学校日常时刻表推算，暂不提供车辆定位。",620,23,SOFT,zh,43.)
        paragraph(r,y+66,"分别查看东西区食堂各楼层的供餐时段和下一次开餐时间。暂时没有可核实的现场拥挤度。",625,23,SOFT,zh,43.)
        pen(r,y+298,"数据来自哪里",30,TEXT,WEN)
        paragraph(r,y+359,"开启后读取北航官网与图书馆的公开页面，无需登录。服务查询独立于游戏天气，切到雪夜也能查到现实中的班次。回到标题后停止联网。",624,22,SOFT,zh,39.)
    stroke(x,y+553,mx+698,y+553,FAINT)
    label_button(x,y+598,313,"Enter    "+("停止校园查询" if online else "读取校方数据"),true,"connect")
    pen(x+354,y+598,"游戏场景",18,SOFT)
    for i in 5:
        var left=x+470+i*189.
        var hot=Rect2(left,y+574,167,48).has_point(mouse_at)
        wash(left,y+574,167,48,Color(CELADON,.22 if hot else .085))
        pen(left+83,y+598,"F%d    %s"%[6+i,world.climate.SCENE_NAMES[i]],19,TEXT,zh,1)
        button(left,y+574,167,48,"preset",i)
    footer([["I","返回"],["1","标记图书馆"],["2","标记东区食堂"],["3","标记西区食堂"],["F6 - F10","手动切景，退出天气同步"]])

func lift_options():
    var data=world.interiors.lift_now
    var group=data[2]
    wash(0,0,w,h,Color(NAVY,.49))
    var tall=minf(674.,group.size()*59.+58.)
    var line=minf(59.,(tall-40.)/group.size())
    var x=mx-364.
    var y=my-(tall+135.)*.5
    wash(x,y,728.,tall+135.,Color(NAVY,.956))
    box(x,y,728.,tall+135.,Color(GOLD,.34))
    plane_brand(x+53.,y+57.,14.,GOLD)
    pen(x+95.,y+57.,data[0]+"   ·   电梯",30,TEXT,WEN,0,603.)
    for i in group.size():
        var top=y+108.+line*i
        var row=group[i]
        var current=i==world.interiors.deck
        var active=selection==i
        if active:wash(x+24.,top,680.,line-6,Color(GOLD,.147))
        var center=top+line*.5-3.
        pen(x+50.,center,row[3],24,GOLD if active else TEXT,NUM)
        pen(x+146.,center,row[4],20,GOLD if active else TEXT,zh,0,427.)
        if current:pen(x+659.,center,"本层",17,CELADON,zh,2)
        elif active:pen(x+659.,center,"前往",17,GOLD,zh,2)
        button(x+24.,top,680.,line-3,"pick",i)
    pen(mx,y+tall+81.,"↑  ↓   选层        ENTER   确定        ESC   返回",19,SOFT,zh,1)

