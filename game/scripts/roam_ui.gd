extends "res://scripts/desk.gd"
## Instruments on top of the live world. The compass uses geographic north,
## whereas the base map follows the campus avenues, ~17.6° from north.
const NORTH=Vector2(.302,-.953)
func map_slice(rect:Rect2,at:Vector2,scale_m:float):
    var window=Rect2((at+Vector2(544.,544.))*2.-rect.size/scale_m,rect.size*2./scale_m)
    var section=window.intersection(Rect2(0,0,2176,2176))
    wash(rect.position.x,rect.position.y,rect.size.x,rect.size.y,Color("14252d"))
    if section.has_area():
        var roi=Rect2(rect.position+(section.position-window.position)*scale_m*.5,section.size*scale_m*.5)
        draw_texture_rect_region(BASEMAP,roi,section)

func target_point()->Vector3:
    if world.tour.active:return world.tour.route.current.p
    if world.course.running:return world.course.goal
    return diary.pin
func aim_world(point:Vector3,dist:float):
    var cam=world.camera
    var dir:Vector3=cam.global_transform.affine_inverse()*point
    var screen_point:Vector2
    var on_screen=false
    var edge=Vector2(mx-115,my-116)
    if dir.z<-.2:
        screen_point=cam.unproject_position(point)
        on_screen=Rect2(mid-edge,edge*2).has_point(screen_point)
    if not on_screen:
        var f=Vector2(dir.x,-dir.y)
        if dir.z>0.:f=Vector2(signf(dir.x)*maxf(absf(dir.x),5.),dir.z*.54)
        if f.length_squared()<.01:f=Vector2.DOWN
        f=f.normalized()
        screen_point=mid+f*minf(edge.x/maxf(absf(f.x),.01),edge.y/maxf(absf(f.y),.01))
        var a=f.angle()+PI*.5
        glider(screen_point,a,12.,GOLD)
    elif not world.course.running or dist>35.:
        screen_point.y-=33.
        diamond(screen_point,13.,OIL)
        diamond(screen_point,11.,GOLD,false)
        diamond(screen_point,4.7,GOLD)
        stroke(screen_point.x,screen_point.y+12,screen_point.x,screen_point.y+30,GOLD,1.5)
    elif world.course.running:return
    var text_y=screen_point.y+27. if not on_screen else screen_point.y-32.
    pen(screen_point.x,text_y,dlabel(dist),20,TEXT,NUM,1,-1,true)
func minimap():
    var p=player.global_position
    var center=Vector2(144.,h-143.)
    var radius=89.
    var unit=[.99,.72,.53,.32][player.mode]
    if world.screen=="bus":unit=.54
    var span=radius/unit
    var map_at=Vector2(p.x,p.z)
    var polygon=PackedVector2Array()
    var crop=PackedVector2Array()
    for j in 72:
        var u=Vector2.from_angle(TAU*j/72.)
        polygon.append(center+u*radius)
        crop.append((map_at+u*span)/1088.+Vector2(.5,.5))
    disc(center,radius+6,Color(NAVY,.65))
    draw_colored_polygon(polygon,Color(TEXT,.89),crop,BASEMAP)
    ring(center,radius+1.,Color(CREAM,.8),1.25)
    draw_arc(center,radius-4.,PI*1.55,PI*1.644,12,Color(TEXT,.37),2.3,true)
    var north=center+NORTH*radius
    disc(north,12.,OIL)
    pen(north.x,north.y,"N",17,GOLD,NUM,1)
    var dest=target_point()
    if dest.is_finite():
        var offset=(Vector2(dest.x,dest.z)-map_at)*unit
        offset=offset.limit_length(radius-7.)
        draw_dashed_line(center,center+offset,Color(GOLD,.81),1.9,5.)
        diamond(center+offset,9.,NAVY)
        diamond(center+offset,6.,GOLD)
    if world.tour.active:
        var path=world.tour.route
        var at=path.along
        var fragment=PackedVector2Array()
        for i in range(-10,65):
            var wp=path.lane.at(at+i*5.)
            var offset=Vector2(wp.x-p.x,wp.z-p.z)*unit
            if offset.length()>radius-7.:break
            fragment.append(center+offset)
        if fragment.size()>1:
            draw_polyline(fragment,Color("0b293bf2"),6.2,true)
            draw_polyline(fragment,CELADON,3.1,true)
        for i in range(4,33,7):
            if fragment.size()<=i+11:break
            var point=fragment[i+10]
            var f=point.direction_to(fragment[i+11])
            draw_line(point,point-6.3*f.rotated(.69),TEXT,2.,true)
            draw_line(point,point-6.3*f.rotated(-.69),TEXT,2.,true)
    elif world.course.running:
        var route=world.course
        for idx in range(route.segment+1,mini(route.pads.size(),route.segment+8)):
            var a=route.pads[idx]
            var e=(Vector2(a.x,a.z)-map_at)*unit
            if e.length()<radius-3.:disc(center+e,3.2,CELADON)
    else:
        for resident in world.people.observers.values():
            var offset=(Vector2(resident.where.x,resident.where.z)-map_at)*unit
            if offset.length()<radius-6.:
                disc(center+offset,5.1,Color(OIL,.83))
                disc(center+offset,3.9,GOLD)
        for bus in world.traffic.buses:
            var offset=(Vector2(bus.origin.x,bus.origin.z)-map_at)*unit
            if offset.length()<radius-7.:diamond(center+offset,4.7,CELADON)
    var depot=world.life.patrol.station.SITE
    var base=(Vector2(depot.x,depot.z)-map_at)*unit
    if base.length()<radius-8.:
        diamond(center+base,7.5,NAVY)
        diamond(center+base,5.4,Color("8bd4fd"))
    for officer in world.life.patrol.team:
        if officer.down:continue
        var at=officer.body.position
        var offset=(Vector2(at.x,at.z)-map_at)*unit
        if offset.length()<radius-7.:
            disc(center+offset,6.35,Color(NAVY,.92))
            diamond(center+offset,5.1,Color("ff805d"))
    var look=-world.camera.global_basis.z
    var phi=Vector2(look.x,look.z).angle()+PI*.5
    var slice=PackedVector2Array([center])
    for i in 13:slice.append(center+Vector2.UP.rotated(phi+(i-6)*.117)*64)
    draw_colored_polygon(slice,Color(CELADON,.17))
    glider(center,phi,13.,OIL)
    glider(center,phi,10.3,TEXT)
    pen(center.x,center.y+113,diary.current_place,22,TEXT,WEN,1,250,true)
func popups():
    if messages.size():
        var alpha=clampf(minf(toast_age*7.,(3.43-toast_age)*4.),.0,1.)
        var label=messages[0]
        var ww=maxf(380.,width_of(label,21)+103.)
        var x=mx-ww*.5
        var y=85.-8.*(1.-alpha)
        if world.course.running:y=137.
        if world.athletics.active:y=h-241.
        if world.tour.active:y=147.
        if world.screen=="piano":y=59.
        wash(x,y-26.,ww,52,Color(NAVY,.83*alpha))
        stroke(x,y-26.,x,y+26.,Color(GOLD,alpha),3.1)
        plane_brand(x+32,y,11.2,Color(GOLD,alpha))
        pen(mx+14,y,label,21,Color(TEXT,alpha),null,1)
    if caption_left>.0:
        pen(mx,h-171.,caption_text,21,Color(TEXT,minf(1.,caption_left*2.4)),zh,1,-1,true)
func graticule():
    var f=world.archive.preference.photo_grid and not clean_photo
    var color=Color(CREAM,.35)
    if f:
        for index in [1,2]:
            var x=w*index/3.
            var y=h*index/3.
            stroke(x,0,x,h,color,1.)
            stroke(0,y,w,y,color,1.)
    if not clean_photo:
        var k=diary.subject
        var col=CELADON if k>=0 else TEXT
        for a in [-1.,1.]:
            for b in [-1.,1.]:
                var p=mid+Vector2(95*a,61*b)
                draw_line(p,p-Vector2(27.*a,0),col,2.5,true)
                draw_line(p,p-Vector2(0,19.*b),col,2.5,true)
        disc(mid,2.1,col)
        fade(0,h-132,w,132,Color(NAVY,0.),Color(NAVY,.84),true)
        fade(0,0,353,96,Color(NAVY,.73),Color(NAVY,0.))
        pen(49,46,"PHOTO   /   "+("%03d"%(int(diary.state.album_count)+1)),23,TEXT,NUM,0,-1,true)
        pen(w-54,45,"%d mm"%roundi(12./tan(deg_to_rad(world.camera.fov*.5))),30,TEXT,NUM,2,-1,true)
        if k>=0:
            var line="「"+diary.LETTERS[k].title+"」    "+diary.LETTERS[k].place
            var live=world.climate.live
            if live.active and k==live.target():
                line+="   ·   "+("今日已盖章" if diary.state.daily.has(live.today) else "今日邮戳")
            elif diary.state.letters.has(str(k)):line+="   ·   已收录"
            var ww=width_of(line,20)+47
            wash(mx-ww*.5,my+96,ww,44,Color(NAVY,.77))
            pen(mx,my+118,line,20,col,zh,1)
        var x=54.
        for item in [["WASD","移镜"],["Q / E","升降"],["G","网格"],["TAB","隐藏界面"],["P","收起"]]:x=cap(x,h-48,item[0],item[1],TEXT,true)
        pen(w-55,h-48,"滚轮变焦      左键或空格拍摄",20,TEXT,null,2,-1,true)
        popups()
    if diary.flash>0.:wash(0,0,w,h,Color(TEXT,diary.flash*2.31))
func race_time():
    var course=world.course
    if course.running:
        var name_=course.EVENTS[course.event][1]
        var tm=course.fmt(course.elapsed)
        wash(mx-239.,26,478,74,Color(NAVY,.79))
        pen(mx-207.,62,name_,22,TEXT,WEN,0,146)
        pen(mx+28.,61,tm,39,GOLD,NUM,1)
        pen(mx+202.,61,"%02d / %02d"%[course.segment,course.pads.size()-1],23,TEXT,NUM,2)
        if course.remaining>.0 or course.elapsed<.68:
            var value="出发" if course.remaining<=0. else str(mini(3,ceili(course.remaining)))
            pen(mx,my-140,value,75 if value=="出发" else 117,TEXT,PEN if value=="出发" else NUM,1,-1,true)
        if course.pacing:pen(mx,123,"个人最佳    "+course.fmt(course.old_record),20,CELADON,zh,1,-1,true)
    elif course.banner_time>0.:
        var y=my-195
        wash(mx-361,y-47,722,94,Color(NAVY,.82))
        plane_brand(mx-309.,y,21.,GOLD)
        pen(mx+26,y,course.finish_text,28,TEXT,WEN,1,586.)
func ambient_ui():
    if not world.archive.preference.hud:return
    if world.tour.lens.running:
        scenic_view()
        return
    var a=world.moments
    var route=world.course
    if world.projection and world.projection.active and not world.life.stars and player.mode==0 and not player.water.active and player.global_position.distance_to(Vector3(0.,0.,42.))<9.:
        var show_time=world.projection.elapsed
        if show_time<6.6 or show_time>86. or player.ground_speed>.67:
            var a_fade=minf(1.,show_time*1.8)
            fade(0,h-128.,w,128.,Color(NAVY,.0),Color(NAVY,.56*a_fade),true)
            plane_brand(64.,h-67.,16.,Color(GOLD,a_fade))
            pen(99,h-67.,"毕业放映    /    我的八封来信",22,Color(TEXT,a_fade),WEN,0,-1,true)
            pen(w-55,h-67.,"P  拍照      V  切换视角      E  结束放映",18,Color(TEXT,a_fade),zh,2,-1,true)
        return
    if world.fauna.camera_time>.0:
        return
    var camera=world.camera
    var source=player.global_position
    var sky=world.climate
    var flying=player.mode==3
    var aboard=world.screen=="bus"
    var target=target_point()
    if not world.athletics.active and not world.interiors.room_name.is_empty() and not route.running:
        var l=world.interiors
        var extent=width_of(l.room_name,19)+112.
        wash(mx-extent/2,110,extent,46,Color(NAVY,.76))
        pen(mx-extent/2+27.,133.,l.area,24,GOLD,NUM)
        pen(mx-extent/2+78.,133.,l.room_name,19,TEXT,zh)
    fade(0,h-173,w,173,Color(NAVY,.0),Color(NAVY,.39),true)
    fade(0,0,w,101,Color(NAVY,.29),Color(NAVY,.0),true)
    minimap()
    if target.is_finite() and not world.athletics.active and not world.tour.active:aim_world(target,source.distance_to(target))
    pen(w-51.,47.,sky.time_label(),34,TEXT,NUM,2,-1,true)
    if sky.live.active:
        pen(w-134.,48.,"北京    "+sky.live.summary(),20,TEXT,null,2,-1,true)
        if maxf(a.had_coffee,a.meal_time)<=.1 and not world.life.stars:
            var status="模拟天气" if sky.live.weather.is_empty() else "Open-Meteo   ·   模型估算"
            pen(w-52.,79.,"L   此刻沙河     /     "+status,16,TEXT,zh,2,-1,true)
    else:
        pen(w-134.,48.,"第 %d 天     %s"%( [int(sky.day),sky.weather_label()] ),20,TEXT,null,2,-1,true)
    if world.services.enabled and not flying and not route.running and not world.life.stars and not world.athletics.active:
        local_service(source)
    if maxf(a.had_coffee,a.meal_time)>.1:
        var right_x=w-54.
        var meal=a.meal_time>a.had_coffee
        var value=maxf(a.meal_time,a.had_coffee)
        var y=163 if world.life.stars else 90
        pen(right_x,y,("饭后体力" if meal else "手冲咖啡")+"    %d s"%ceili(value),17,GOLD,null,2,-1,true)
        stroke(right_x-117.,y+19.,right_x,y+19.,GHOST,3.)
        stroke(right_x-117.,y+19.,right_x-117.+117.*value/(120. if meal else 100.),y+19.,GOLD,2.4)
    if not route.running and not world.tour.active:
        if target.is_finite():
            diamond(Vector2(55.,48.),8.,GOLD)
            pen(78.,47.,diary.pin_name,23,TEXT,WEN,0,349,true)
            pen(78.,80.,dlabel(target.distance_to(source))+"     /     X 取消",18,TEXT,zh,0,-1,true)
        elif diary.elapsed<44. or diary.places_flash>0. or diary.state.delivery in [1,2]:
            var near=diary.state.letters.size()
            plane_brand(61.,51.,15.,GOLD)
            pen(95.,47.,diary.guidance(),22,TEXT,zh,0,401,true)
            pen(95.,79.,"风的来信     %d / 8     ·     J   手记"%near,17,TEXT,zh,0,-1,true)
    if player.water.active:
        var swim=player.water
        var info="水深    %.1f m"%swim.depth if swim.depth>.18 else "水面    %.1f m/s"%player.ground_speed
        pen(w-55,h-151,info,23,TEXT,zh,2,-1,true)
        if swim.zone==3:pen(w-55,h-112,"游泳馆    /    25 m 泳道",19,GOLD,zh,2,-1,true)
        else:pen(w-55,h-112,"星光纸飞机     %d / 7"%diary.state.stars.size(),19,GOLD,zh,2,-1,true)
        if swim.rim>.02:pen(mx,h-148,"上浮后向岸边游",23,TEXT,zh,1,-1,true)
        world.tide.draw_signal(self)
    if player.mode or aboard:
        var speed=world.traffic.player_aboard.speed if aboard else absf(player.ground_speed)
        pen(w-124.,h-125.,"%d"%roundi(speed*3.6),62,TEXT,NUM,2,-1,true)
        pen(w-54.,h-117.,"km/h",23,TEXT,NUM,2,-1,true)
        if flying:pen(w-53.,h-184.,"高度    %d m"%roundi(source.y),22,TEXT,null,2,-1,true)
    if aboard:
        wash(mx-215,h-147.,430.,64.,Color(OIL,.84))
        pen(mx,h-116.,"校园接驳车    ·    "+a.bus_label,23,TEXT,zh,1)
    elif a.waiting>=0:
        pen(mx,h-95.,a.arrivals(a.waiting),23,TEXT,zh,1,-1,true)
    elif a.prompt and not route.running and world.armory.inspect_left<=.0 and world.armory.reload_left<=.0:
        var wide=width_of(a.prompt,22)+111.
        wash(mx-wide*.5,h-154,wide,60,Color(NAVY,.87))
        cap(mx-wide*.5+26,h-124,"E",a.prompt)
    if world.armory.active<0 and not route.running and not aboard and player.mode==0 and not player.water.active:
        var kit=world.armory
        for j in kit.boxes.size():
            var point=kit.boxes[j].position+Vector3.UP*.65
            var gap=source.distance_to(point)
            if gap<2.2 or gap>17. or kit.depleted(j) or camera.is_position_behind(point):continue
            var label=camera.unproject_position(point)
            if not Rect2(122.,117.,w-244.,h-310.).has_point(label):continue
            if not world.life.clear_line(camera.global_position,point,5):continue
            var slot=kit.LOCKERS[j][2]
            var tint=kit.Art.TINT[slot]
            var opacity=1.-smoothstep(12.,17.,gap)
            diamond(label,8.,Color(NAVY,opacity))
            diamond(label,5.,Color(tint,opacity))
            if gap<11.:
                var marker=kit.TITLES[slot].get_slice("  ",0)+"  ·  "+dlabel(gap)
                wash(label.x-62.,label.y-41.,124.,30.,Color(NAVY,.84))
                pen(label.x,label.y-26.,marker,17,tint,zh,1)
        for agent in world.people.observers.values():
            if not agent.actor or not agent.actor.visible:continue
            var pos=agent.where+Vector3.UP*2.21
            var d=pos.distance_to(source)
            if d<3. or d>20.5 or camera.is_position_behind(pos):continue
            var dot_pos=camera.unproject_position(pos)
            if not Rect2(40.,101.,w-80,h-305).has_point(dot_pos):continue
            var code=Color(GOLD,minf(1.,(20.5-d)*.25))
            diamond(dot_pos,6.7,Color(OIL,code.a*.75))
            diamond(dot_pos,4.8,code)
            if d<10.73:pen(dot_pos.x,dot_pos.y-23,agent.full_name,18,TEXT,zh,1,-1,true)
    if not aboard and player.mode==0 and not (player.water.active or route.running or world.athletics.active or world.tour.active):
        ground_supplies(world.armory)
    var tips="M   地图      O   背包      J   手记      Z   挥手      P   相机      G   挑战      L   此刻沙河      I   校园服务      F1   操作"
    if diary.elapsed<22.:tips="WASD   移动      SHIFT   跑      M   地图      O   背包      P   相机      L   此刻沙河      I   校园服务      F1   操作"
    if player.mode==1:tips="SHIFT   冲刺      SPACE   制动      H   车铃      F   停车"
    if player.mode==2:tips="W / S   前进与倒车      SPACE   制动      H   鸣笛      F   下车"
    if player.mode in [1,2] and player.road.hint()!="":tips=player.road.hint()
    if player.stopping:tips="自动刹停中      A / D   转向      F   取消下车"
    if flying:tips="A / D   转向      E / Q   升降      SHIFT   加速      F   返航"
    if a.secondary and not player.mode:
        tips=a.secondary+"       "+tips
        var focus=player.street.marker
        if is_instance_valid(focus) and not player.street.active and player.street.alternate:
            var at=focus.global_position+Vector3.UP*(3.12 if focus.is_bus else (1.85 if focus.type==2 else 1.44))
            if not camera.is_position_behind(at):
                var mark=camera.unproject_position(at)
                if Rect2(46.,98.,w-92.,h-275.).has_point(mark):
                    diamond(mark,9.,Color(NAVY,.76))
                    diamond(mark,5.5,GOLD)
    if player.street.active:tips="F / ESC     取消接手"
    if player.dancing:tips="B   结束跳舞       N   换一首歌"
    if player.crouching and not player.parkour.active:tips="C   站起       WASD   蹲行"
    if player.water.active:tips="Q   下潜      E   上浮      SHIFT   加速      空格   蹬水      F   回岸"
    if world.hands.hint!="":tips=world.hands.hint
    if world.hands.held and world.hands.held.kind=="ball":practice_meter()
    if world.daily.open:tips="F2   收伞      "+tips
    if player.parkour.climb.stage=="hang":
        tips="握力  %d 秒      A / D   横移      SPACE   攀上或翻墙      X   松手"%ceili(player.parkour.climb.grip)
    if aboard:tips="鼠标   环顾      M   地图      F   下车"
    if route.running:tips="X   结束计时      "+("SHIFT   加速" if not flying else "A / D   转向      E / Q   升降")
    if world.armory.active>=0:
        equipment(world.armory)
        tips="右键   瞄准      左键   "+("投掷" if world.armory.throwable(world.armory.active) else "射击      R   换弹")+"      V   视角      X   检视      O   背包      0   收起"
        if world.armory.inspect_left>.0:tips=""
    if world.athletics.active:scoreboard()
    elif world.tour.active:itinerary()
    else:pen(w-55.,h-50.,tips,18,TEXT,null,2,855.,true)
    race_time()
    status()
    popups()
func ground_supplies(kit):
    var loot=kit.loot
    if kit.focus>.15 or kit.inspect_left>.0 or player.street.active:return
    var cam=world.camera
    for entry in loot.live.values():
        var part=0
        while part<entry.parts.size() and entry.parts[part].qty<=0:part+=1
        if part==entry.parts.size():continue
        var piece=entry.parts[part]
        var point=piece.at+Vector3.UP*.34
        var gap=player.global_position.distance_to(point)
        if gap>21. or gap<2.18 or absf(player.position.y-point.y)>2.9 or cam.is_position_behind(point):continue
        var at=cam.unproject_position(point)
        if not Rect2(70.,124.,w-140.,h-335.).has_point(at):continue
        if not world.life.clear_line(cam.global_position,point,5):continue
        var slot=piece.slot
        var a=1.-smoothstep(13.,21.,gap)
        var tone=Color(kit.Art.TINT[slot],a)
        var text_=loot.label(piece)+"   "+dlabel(gap)
        var size_=width_of(text_,17)+24.
        if gap<11.:
            wash(at.x-size_*.5,at.y-53,size_,28,Color(OIL,.86*a))
            pen(at.x,at.y-39,text_,17,tone,zh,1)
        for j in [0,1]:
            var tint=Color(OIL,.81*a) if j==0 else tone
            var span=5.8 if j==0 else 2.6
            draw_polyline(PackedVector2Array([at+Vector2(-7,-15),at+Vector2(0,-8),at+Vector2(7,-15)]),tint,span,true)
    if loot.nearest.is_empty():return
    var x=48.
    var top=my-106.
    var n=mini(loot.nearest.size(),3)
    wash(x,top,288,48+n*49,Color(NAVY,.84))
    pen(x+17,top+23,"附近物资",19,TEXT,WEN)
    if not world.hands.held and not world.hands.nearby:
        pen(x+272,top+23,"U    全部拾取",17,GOLD,zh,2)
    for i in n:
        var piece=loot.nearest[i]
        var y=top+68+i*49
        var selected=world.moments.command=="loose" and world.moments.candidate==piece
        var color=kit.Art.TINT[piece.slot]
        wash(x+7,y-21,274,43,Color(color,.145 if selected else .042))
        wash(x+7,y-21,3,43,color)
        pen(x+27,y,"E" if selected else "·",19,GOLD if selected else SOFT,zh,1)
        pen(x+48,y,loot.label(piece),18,TEXT,zh,0,155)
        pen(x+266,y,loot.units(piece) if loot.can_fit(piece) else "已满",18,color,zh,2)

func practice_meter():
    var ball=world.hands.basketball
    var state=world.hands.action
    if state=="dribble":
        pen(mx+128.,my+104.,"运球  %d"%ball.dribbles,20,CREAM,zh,0,-1,true)
        return
    if not state in ["aim_ball","release_ball"]:return
    var point=ball.target
    var cam=world.camera
    var label="自由投篮"
    if point.is_finite() and not cam.is_position_behind(point):
        var loc=cam.unproject_position(point)
        var dist=(point-player.position).slide(Vector3.UP).length()
        var radius=clampf(166./maxf(1.,dist),13.,43.)
        ring(loc,radius+2.,Color(OIL,.68),3.)
        ring(loc,radius,Color(CELADON,.88),2.)
        label=("三分" if dist>=6.75 else "两分")+"    %.1f 米"%dist
    var x=mx+106.
    var y=my+67.
    wash(x,y,219.,73.,Color(OIL,.88))
    pen(x+13.,y+22.,label,19,TEXT)
    pen(x+205.,y+21.,"%d / %d"%[ball.stats.made,ball.stats.attempts],18,GOLD,NUM,2)
    var bar=x+14.
    wash(bar,y+48.,190.,6.,FAINT)
    wash(bar+190.*ball.LOW,y+45.,190.*(ball.HIGH-ball.LOW),12.,CELADON)
    wash(bar+190.*ball.power-1.75,y+40.,3.5,22.,CREAM)

func equipment(kit):
    var i=kit.active
    if kit.inspect_left>.0:return
    var center=Vector2(mx,my)
    var s=lerpf(12.,4.,kit.focus)+kit.kick*12.+world.player.ground_speed*1.75
    var ink=Color("ffb373") if kit.pinched else TEXT
    if kit.reload_left<=.0 and kit.inspect_left<=.0:
        var ads=player.fps_cam and kit.focus>.92
        var optic=ads and i in [1,6]
        var luminous=Color("8cffff") if i==6 else Color("ff5740")
        disc(center,3.8 if optic else 2.7,Color(NAVY,.61))
        disc(center,2.28 if optic else 1.55,luminous if optic else ink)
        if optic:
            for j in 4:
                var start=PI*.5*j
                draw_arc(center,12.,start+.27,start+1.3,10,Color(NAVY,.75),3.6,true)
                draw_arc(center,12.,start+.27,start+1.3,10,luminous,1.6,true)
        for k in 4:
            var d=Vector2.from_angle(k*PI*.5)
            if kit.marker>.0:
                var arc=d.rotated(PI*.25)
                draw_line(center+arc*7.,center+arc*15.,Color("ff8965",minf(1.,kit.marker*12.)),2.33,true)
            if ads:continue
            draw_line(center+d*s,center+d*(s+7.),Color(NAVY,.59),3.62,true)
            draw_line(center+d*s,center+d*(s+7.),ink,1.52,true)
    if kit.pinched:pen(mx,my+42.,"前方遮挡",17,ink,zh,1,-1,true)
    var left=w-282.
    var top=my-63. if player.fps_cam else h-193.
    wash(left,top,227.,99.,Color(NAVY,.81))
    wash(left,top,3.,99.,GOLD)
    pen(left+18.,top+24.,kit.TITLES[i],19,TEXT,zh)
    pen(w-70.,top+24.,kit.LEGENDS[i],16,GOLD,NUM,2)
    var stock="%02d"%kit.ammo[i]
    pen(w-70.,top+66.,stock if kit.throwable(i) else stock+"  /  %02d"%kit.spare[i],31,ink if kit.ammo[i] else GOLD,NUM,2)
    var label="换弹中" if kit.reload_left>.0 else (kit.MODES[i] if kit.ammo[i] else "已空")
    pen(left+18.,top+68.,label,17,SOFT,zh)
    var ratio=1.-kit.reload_left/kit.RELOAD[i] if kit.reload_left>.0 else float(kit.ammo[i])/kit.CAP[i]
    wash(left+3.,top+96.,224.*ratio,3.,GOLD if kit.reload_left>.0 else CELADON)

func local_service(source:Vector3):
    var feeds=world.services
    var note=""
    var p=Vector2(source.x,source.z)
    if p.distance_to(Vector2(118,-18))<58.:
        var seat=feeds.library.get("座位")
        if seat:
            note="预约空闲  %d / %d     ·     %s"%[seat.available,seat.total,Time.get_time_string_from_unix_time(seat.time).left(5)]
    else:
        for id in ["eastfood","westhall"]:
            if source.distance_to(world.nav.pos(id))>46.:continue
            var area="东区" if id=="eastfood" else "西区"
            var count=0
            for name_ in feeds.meals:
                if name_.begins_with(area) and feeds.meal_state(feeds.meals[name_],feeds.minute)[0]:count+=1
            if not feeds.meals.is_empty():note=area+"食堂   ·   按表供餐 %d 处"%count
    if note:
        var length_=width_of(note,18)+99.
        wash(w-length_-49.,120.,length_,45.,Color(NAVY,.86))
        cap(w-length_-32.,142.,"I",note,CELADON,true)
func scenic_view():
    var trip=world.tour
    var fade_in=smoothstep(.0,.55,trip.timer)
    fade(0.,.0,w,143.,Color("07141ea8"),Color("07141e00"),true)
    fade(0.,h-217.,w,217.,Color("04142100"),Color("041421de"),true)
    plane_brand(62.,58.,15.,GOLD)
    pen(94.,58.,trip.route.label,22,TEXT,WEN,0,-1,true)
    pen(218.,59.,"%02d   /   %02d"%[trip.passed,trip.route.chapters.size()-1],19,CREAM,NUM,0,-1,true)
    pen(w-55.,58.,"P   留一张照片       C   回到车上       E   出发",19,TEXT,zh,2,-1,true)
    pen(63.,h-121.,trip.lens.scene,38,Color(CREAM,fade_in),WEN,0,-1,true)
    var words=trip.route.current.text
    paragraph(65.,h-67.,words,w-129.,22,Color(TEXT,fade_in),WEN,31.)
    stroke(.0,h-4.,w*clampf(trip.timer/6.46,.0,1.),h-4.,GOLD,3.)
    popups()

func itinerary():
    var trip=world.tour
    var path=trip.route
    var layover=trip.state=="pause"
    var driving=trip.state=="road"
    var change="巡航" if trip.cruise else "手动"
    var info="前往" if driving else ("上客" if trip.state=="boarding" else "抵达")
    var kilometers=dlabel(path.remaining)
    if driving and path.distance<12.:kilometers="停稳" if not trip.cruise else "即将停靠"
    if trip.rider_pause:kilometers="暂停"
    if trip.ask_leave:kilometers="停车中"
    if trip.slow_time>1. and trip.obstruction!="":kilometers="礼让"+trip.obstruction
    var focus=path.current.title
    var tint=CELADON if trip.cruise else GOLD
    wash(45.,31.,395.,106.,Color(NAVY,.87))
    stroke(45.,31.,45.,137.,tint,3.8)
    pen(69.,57.,path.label+"   /   "+change,20,tint,zh)
    pen(415.,57.,"%02d   /   %02d"%[trip.passed,path.chapters.size()-1],18,SOFT,NUM,2)
    pen(69.,103.,info+"    "+focus,27,TEXT,WEN)
    var status=kilometers if driving else ("%d 位入座"%trip.guests.seated if trip.state!="pause" else "停靠中")
    pen(415.,103.,status,19,tint,zh,2)
    var along=clampf(path.covered/path.total,.0,1.)
    stroke(45.,137.,440.,137.,Color(CREAM,.27),2.)
    stroke(45.,137.,45.+395.*along,137.,tint,3.)
    for stop in path.chapters:
        disc(Vector2(45.+395.*stop.dist/path.total,137.),3.8,TEXT if path.covered>=stop.dist-4. else Color(NAVY,.95))
    if driving and not trip.cruise:
        var cue="前方慢行" if path.remaining<35. else "沿线直行"
        if path.remaining<10.:cue="在此停稳"
        elif absf(path.turn)>.27:cue="前方左转" if path.turn>0. else "前方右转"
        if trip.off_lane>6.:cue="驶回线路"
        pen(62.,172.,cue,21,GOLD,zh,0,-1,true)
        if path.distance<85. or trip.off_lane>6.:aim_world(path.current.p+Vector3.UP*1.93,path.distance)
    var extras=""
    if driving:extras="E  "+("继续" if trip.rider_pause else "暂停")+"      " if trip.cruise else "WASD  驾驶      "
    elif layover:extras="C  观景      E  继续      "
    pen(w-56.,h-51.,extras+"Q  "+("接手" if trip.cruise else "巡航")+"      V  座位      Z  "+("关闭语音" if trip.spoken else "语音")+"      X  结束",18,TEXT,zh,2,-1,true)
    if trip.caption_left>.005:
        var fade_in=smoothstep(.0,.28,trip.age-trip.last_guide)
        var k=fade_in*smoothstep(.0,.57,trip.caption_left)
        var y=h-202. if trip.view!=1 else 34.
        var half=326. if trip.view==1 else 407.
        var height=137. if trip.view==1 else 122.
        wash(mx-half,y,half*2.,height,Color(NAVY,.84*k))
        stroke(mx-half,y,mx-half,y+height,Color(tint,k),3.4)
        pen(mx-half+26.,y+27.,trip.title,21,Color(tint,k),zh)
        pen(mx+half-26.,y+27.,"舒适度   %d"%roundi(trip.ease),17,Color(SOFT,k),zh,2)
        paragraph(mx-half+26.,y+62.,trip.text,half*2.-49.,20,Color(TEXT,k),WEN,29.)

func dialogue():
    var msg=world.moments
    var count=msg.choices.size()
    var y=h-296.
    fade(0.,h-479.,w,479.,Color("06101e",0.),Color("06101e",.87),true)
    wash(mx-645,y,1290,241,Color(NAVY,.907))
    stroke(mx-645.,y,mx-645.,y+241.,GOLD,3.2)
    pen(mx-596.,y+49.,msg.person,33,GOLD,WEN)
    pen(mx-576.+width_of(msg.person,33,WEN),y+52.,msg.affiliation,18,CELADON)
    paragraph(mx-596,y+108.,msg.line,644,23,TEXT,WEN,37.)
    stroke(mx+140,y+31.,mx+140,y+210.,FAINT)
    var sy=y+120.-(count-1)*30.
    for i in count:
        var p=sy+i*60.
        if selection==i:
            wash(mx+175,p-26,430,52,Color(GOLD,.134))
            plane_brand(mx+202.,p,10.6,GOLD)
        else:pen(mx+202.,p,"%02d"%(i+1),17,SOFT,NUM,1)
        pen(mx+234.,p,msg.choices[i][0],21,GOLD if selection==i else TEXT,zh,0,340)
        button(mx+169,p-29.,440.,58.,"pick",i)
    pen(mx+632,h-28,"↑ ↓   选择      Enter   确定      Esc   道别",17,TEXT,null,2)
func keys_screen():
    var action=world.moments
    var piano=action.instrument
    var base=h-219.
    var left=mx-351.
    fade(0,h-372,w,372,Color(NAVY,.0),Color(NAVY,.96),true)
    fade(0,0,590.,139.,Color(NAVY,.63),Color(NAVY,.0))
    pen(54.,48.,"咏曼剧场   /   自由演奏",26,TEXT,WEN,0,-1,true)
    var hint="风的来信" if action.tuned else "试着弹下     S   D   G   H   L"
    pen(55.,86.,hint,20,GOLD,zh,0,-1,true)
    var message=""
    if piano.rec or piano.replay:
        var seconds=int(piano.clock*.001)
        message=("●   录音" if piano.rec else "回放")+"     %02d分%02d秒"%[seconds/60,seconds%60]
    elif piano.flash>0.:message=piano.status
    elif not piano.down.is_empty():
        var names=PackedStringArray()
        for n in piano.down:names.append(piano.note_name(n))
        message="     ".join(names)
    elif piano.last_pitch>=0:message=piano.note_name(piano.last_pitch)
    else:message="按住 Shift 延音    ·    鼠标按住滑奏"
    pen(mx,base-26,message,23,CORAL if piano.rec else TEXT,zh,1,690.,true)
    wash(left-5,base-5,711,160,Color("0b171f"))
    wash(left-1,base-4,702,4,RUST)
    var hover=-1
    if pointer_mode and Rect2(left,base,702.,149.).has_point(mouse_at):
        hover=clampi(int((mouse_at.x-left)/78.),0,8)
        if mouse_at.y<base+83.:
            for j in 6:
                if absf(mouse_at.x-left-78.*(1+piano.BLACK[j]))<21.:hover=j+9
    for i in 9:
        var x=left+78*i
        var enabled=piano.enabled(i)
        var amount=1. if piano.held(i) else action.piano_times[i]/.46
        var shift=amount*4.
        var c=CREAM.lerp(CORAL,amount) if enabled else INK
        if hover==i and amount<.05 and enabled:c=GOLD
        wash(x+1,base,75.,149.,Color("a49c8a") if enabled else NAVY)
        fade(x+1,base+shift,75.,144.,c*.81,c,true)
        if not enabled:continue
        pen(x+38.,base+97.+shift,piano.note_name(piano.pitch(i)),16,Color(INK,.64),NUM,1)
        pen(x+38.,base+125.+shift,action.SCALE_NAMES[i],25,INK,NUM,1)
        button(x,base,78.,149.,"keyboard",i)
    for j in 6:
        var i=j+9
        var x=left+(1+piano.BLACK[j])*78.-.5
        var enabled=piano.enabled(i)
        var q=1. if piano.held(i) else action.piano_times[i]/.46
        wash(x-22.,base,45.,87.,Color(.02,.03,.04,.35))
        wash(x-20.,base,40.,83.,Color("071119"))
        var tone=Color("22323e").lerp(RUST,q)
        if hover==i and enabled and q<.05:tone=Color("435d61")
        fade(x-18.,base+1,36.,75.+4*q,Color("0b151e").lerp(RUST,q),tone,true)
        stroke(x-17,base+76.+4*q,x+17,base+76.+4*q,Color(TEXT,.25))
        if enabled:
            pen(x,base+20,piano.note_name(piano.pitch(i)),14,Color(TEXT,.65),NUM,1)
            pen(x,base+55.+q*4.,action.SCALE_NAMES[i],23,TEXT,NUM,1)
        button(x-21.,base,42.,84.,"keyboard",i)
    for s in [-1,1]:
        var x=mx+s*409.
        pen(x,base+62,"Z" if s<0 else "X",27,GOLD,NUM,1,-1,true)
        pen(x,base+95,"低八度" if s<0 else "高八度",16,TEXT,zh,1,-1,true)
        button(x-47.,base+23.,94,109.,"transpose",s)
    var controls=[["V   镜头","view_keys"],["R   停录" if piano.rec else "R   录奏","record_keys"],["P   停止" if piano.replay else "P   回放","play_keys"],["Shift   延音",""],["Esc   离开","leave"]]
    for i in controls.size():
        var x=mx+(i-2)*146.
        var color=GOLD if (i==3 and piano.pedal) or (i==2 and piano.replay) or (i==1 and piano.rec) else TEXT
        pen(x,h-35.,controls[i][0],18,color,zh,1,-1,true)
        if controls[i][1]!="":button(x-66.,h-58.,132.,51.,controls[i][1])
    if piano.pedal:stroke(mx+94.,h-15.,mx+198.,h-15.,GOLD,2.)

func wanted_star(at:Vector2,r:float,ink:Color):
    var points=PackedVector2Array()
    for j in range(10):
        var angle=PI*(j*.2-.5)
        points.append(at+Vector2.from_angle(angle)*r*(1. if j%2==0 else .46))
    draw_colored_polygon(points,ink)
    points.append(points[0])
    draw_polyline(points,ink,1.,true)

func status():
    var life=world.life
    var pos=Vector2(51,h-280)
    var danger=Color("ff8364")
    var health_color=CELADON if life.hp>=51 else (GOLD if life.hp>23 else danger)
    var driving=player.mode in [1,2] and player.vehicle
    var y=pos.y
    var x=pos.x
    # Two compact bars above the radar stay legible against snow or sky.
    var bg=Color("041727a7")
    wash(x-4,y-4,194,23,bg)
    stroke(x+5,y+7.5,x+15,y+7.5,health_color,3.)
    stroke(x+10,y+2.5,x+10,y+12.5,health_color,3.)
    wash(x+24,y+5,122.,5,FAINT)
    wash(x+24,y+5,122.*life.hp*.01,5.,health_color)
    pen(x+182,y+6,"%d"%ceili(life.hp),20,TEXT,NUM,2)
    if driving:
        var value=player.vehicle.integrity
        wash(x-4,y+21,194,22,bg)
        var tint=GOLD if value>32. else danger
        ring(Vector2(x+10,y+32),5.,tint,2.)
        wash(x+24,y+29,122,5,FAINT)
        wash(x+24,y+29,122.*value*.01,5,tint)
        pen(x+182,y+30,"%d"%ceili(value),20,TEXT,NUM,2)
        if value<90:pen(x+1,y-23,"Y   停车检修",16,TEXT,zh,0,-1,true)
    var daily=world.daily
    if daily.stamina<99. or daily.food<25. or daily.water<25.:
        var tint=GOLD if daily.stamina<30. else CELADON
        var top=y-29. if not driving else y-54.
        wash(x-4,top,194,23,bg)
        pen(x+2,top+11,"体力",16,tint)
        wash(x+45,top+9,101,5,FAINT)
        wash(x+45,top+9,1.01*daily.stamina,5,tint)
        pen(x+182,top+10,"%d"%ceili(daily.stamina),20,TEXT,NUM,2)
        if daily.water<25. or daily.food<25.:
            pen(x,top-17,"口渴   M → F3 找水" if daily.water<25. else "饥饿   去食堂用餐",17,GOLD,zh,0,-1,true)
    if life.stars>0:
        var top=Vector2(w-65,91)
        var search=life.patrol.search
        var can_stop=search.free_to_raise(life.patrol)
        fade(w-338.,68.,302.,99. if can_stop else 80.,Color(NAVY,0.),Color(NAVY,.68))
        pen(top.x-151,top.y,"通缉",19,TEXT,zh,2,-1,true)
        for i in range(5):
            var center=top-Vector2((4-i)*31.,0.)
            wanted_star(center,13.9,Color(NAVY,.76))
            wanted_star(center,11.47,(danger if life.stars>=4 else GOLD) if i<life.stars else Color(TEXT,.27))
        var patrol=life.patrol
        var label="南风巡警局   ·   调度中"
        if search.searching():
            label="正在搜索   ·   %d 秒后%s"%[ceili(life.hold),"解除" if life.stars==1 else "降星"]
            wash(w-231.,top.y+48.,178.,3.,FAINT)
            wash(w-231.,top.y+48.,178.*life.hold/life.alert_duration(),3.,CELADON)
        elif search.sighted:
            label="追踪中   ·   现场 %d 人"%patrol.team.filter(func(a):return not a.down and a.body.position.distance_to(player.position)<44.).size()
        elif patrol.on_duty()>0:
            var gap=INF
            for a in patrol.team:
                if a.down:continue
                gap=minf(gap,a.to_go if a.on_bike else a.body.position.distance_to(search.clue))
            label="巡警赶来   ·   距现场 %d 米"%ceili(gap)
        elif patrol.dispatch_in>.0:
            label="南风巡警局   ·   %d 秒后出发"%ceili(patrol.dispatch_in)
        else:label="等待巡警返局"
        if life.notice_time>1.1:label=life.last_reason+"   ·   "+("已发现" if search.sighted else "已接报")
        if can_stop:
            var prompt="保持举手   ·   松开取消" if search.cooperating else "停稳后按住 F4 举手配合"
            pen(w-53.,top.y+59.,prompt,16,CELADON,zh,2,270.,true)
        var pulse=life.patrol.pulse
        if pulse.shooter or pulse.recent>.0 or pulse.bolts.size()>0:
            var d=(pulse.source-player.global_position).slide(Vector3.UP).normalized()
            var bearing=Vector2(d.dot(player.right(player.view_yaw)),-d.dot(player.forward(player.view_yaw))).angle()
            var v=Vector2.from_angle(bearing)
            var c=Vector2(mx,my)
            var t=pulse.progress()
            var color=Color("ff6745") if pulse.recent>.0 else Color("ffb463")
            var a=.29+.21*t
            draw_arc(c,99.,bearing-a,bearing+a,24,Color(NAVY,.69),8.,true)
            draw_arc(c,99.,bearing-a,bearing+a,24,color,3.+2.*t,true)
            draw_colored_polygon(PackedVector2Array([c+v*113.,c+v*103.+v.orthogonal()*5.,c+v*103.-v.orthogonal()*5.]),color)
            if pulse.shooter:
                label="巡警瞄准   ·   注意躲避"
                wash(w-234.,top.y+45.,180.,2.,Color(NAVY,.65))
                wash(w-234.,top.y+45.,180.*t,2.,color)
            else:label="脉冲命中" if pulse.recent>.0 else "脉冲来袭"
        pen(w-53.,top.y+33.,label,18,TEXT,zh,2,261.,true)
        if patrol.contact_owner:
            wash(mx-158,h-241,316,72,Color(OIL,.88))
            var notice="正在登记" if search.cooperating else ("巡警示停" if patrol.pinch<=.0 else "正在被拦停")
            pen(mx,h-223,notice,20,CREAM,zh,1)
            var hint="保持 F4 配合登记" if search.cooperating else ("Shift + WASD   跑开" if player.mode==0 else "移动车辆可中断")
            pen(mx,h-202,hint,16,CELADON,zh,1)
            wash(mx-86,h-188,172.,4.,FAINT)
            wash(mx-86,h-188,172.*life.patrol.pinch,4.,danger)
    var cam=world.camera
    for p in world.people.live:
        if p.hurt<=.0 or not p.actor or not p.actor.visible:continue
        var source=p.actor.position+Vector3.UP*2.04
        if cam.global_position.distance_squared_to(source)>760. or cam.is_position_behind(source):continue
        var spot=cam.unproject_position(source)
        if not Rect2(44,105,w-88,h-175).has_point(spot):continue
        wash(spot.x-33,spot.y-4,66,9,Color(NAVY,.91))
        wash(spot.x-31,spot.y-2,62.*p.health*.01,5.,danger if p.health<=45 else GOLD)
    if life.flash>0.:
        var tint=Color(.67,.099,.06,snappedf(life.flash*.58,.044))
        fade(0.,0.,w,157,tint,Color(tint,0.),true)
        fade(0.,h-149.,w,149.,Color(tint,0.),tint,true)
        fade(0.,0.,151.,h,tint,Color(tint,0.))
        fade(w-151.,0.,151.,h,Color(tint,0.),tint)

func aftermath():
    var life=world.life
    var caught=life.recovery=="caught"
    var f=clampf((3.35-life.timer)*3.,.0,1.)*smoothstep(.05,.56,life.timer)
    wash(0.,0.,w,h,Color(NAVY,.49*f))
    var color=Color(CORAL if caught else GOLD,f)
    var title="配合巡查" if life.voluntary else "被巡逻队拦下"
    pen(mx,my-44.,title if caught else "暂时失去意识",65,color,WEN,1)
    stroke(mx-105,my+18.,mx+105,my+18.,color,2.)
    var result="登记 15 分钟    ·    通缉解除" if life.voluntary else "通缉解除    ·    返回世纪之钟"
    pen(mx,my+65.,result if caught else "送往沙河门诊部    ·    生命恢复",23,Color(TEXT,f),zh,1)


func scoreboard():
    var game=world.athletics
    var tint=Color(game.COLOR[game.kind])
    var label=game.TITLE[game.kind]
    var primary=game.MAIN[game.kind]
    var other=game.ALT[game.kind]
    if not game.with_team and not game.is_net():other="低传"
    if game.is_net() and game.owner_id==0:primary="发球"
    var mode="对抗" if game.with_team else "单练"
    var marker=game.to_global(game.ball.p)
    var view=world.camera
    if game.aiming and game.is_net() and game.last_shooter==2 and game.owner_id<0 and game.restart<=.0 and not game.round_over:
        # Project the circle in the plane of the surface so its depth and
        # size are legible while the camera orbits an incoming lob.
        var landing=game.incoming_landing()
        var radius=.31+clampf(game.ball.p.y*.086,.0,.35)
        if landing.z<.0 and not game.first_bounce:
            var arc=PackedVector2Array()
            for i in 29:
                var a=TAU*i/28.
                var q=game.to_global(landing+Vector3(sin(a),.0,cos(a))*radius)
                if view.is_position_behind(q):break
                arc.append(view.unproject_position(q))
            if arc.size()==29:
                draw_polyline(arc,Color("1529388c"),4.6,true)
                draw_polyline(arc,Color(tint,.98),2.25,true)
    var tracked=not view.is_position_behind(marker)
    if tracked:
        var center=view.unproject_position(marker)
        var rad=clampf(15.-.47*marker.distance_to(view.global_position),5.5,12.)
        if game.kind=="tennis" and game.owner_id<0:
            draw_arc(center,rad,.0,TAU,24,Color("14242abe"),3.,true)
            draw_arc(center,rad,.0,TAU,24,Color(tint,.8),1.4,true)
        if game.owner_id<0 and game.restart<=.0 and (game.ball.p-game.local_hero()).length()>5.:
            diamond(center-Vector2(.0,rad+17.),5.,tint)
        tracked=Rect2(36.,99.,w-72.,h-236.).has_point(center)
    if not tracked and game.owner_id!=0:
        var ray=marker-player.global_position
        var bearing=atan2(ray.x,ray.z)-player.view_yaw
        var point=mid+Vector2(-sin(bearing)*(mx-92.),-cos(bearing)*(my-174.))
        diamond(point,17.,Color(NAVY,.77))
        diamond(point,8.,tint)
        pen(point.x,point.y+32.,"%d m"%roundi(ray.length()),18,TEXT,NUM,1,-1,true)
    for i in game.guide.size():
        var t=game.guide[i]
        if view.is_position_behind(t):continue
        var pt=view.unproject_position(t)
        if i+1==game.guide.size():
            draw_arc(pt,11.,.0,TAU,22,tint,2.42,true)
            draw_circle(pt,3.1,TEXT)
        else:draw_circle(pt,2.65,Color(tint,.88))
    wash(mx-209.,40.,418.,69.,Color(NAVY,.892))
    stroke(mx-209.,40.,mx-209.,109.,tint,4.)
    pen(mx-181.,75.,label,25,tint,zh)
    pen(mx-112.,75.,mode,18,TEXT,zh)
    var text="%02d   ·   %02d"%[game.score[0],game.score[1]]
    if not game.with_team:text="%02d"%game.score[0]
    pen(mx+31.,75.,text,31,TEXT,NUM,1)
    var attempts=("%d 拍"%game.rally if game.is_net() else "%d 次"%game.shots)
    pen(mx+181.,75.,attempts,19,Color(TEXT,.83),zh,2)
    if game.announce_left>.0:
        var alpha=smoothstep(0.,.36,game.announce_left)
        pen(mx,151.,game.announce_text,25,Color(tint,alpha),zh,1,-1,true)
    if game.pressed:
        var val=clampf(game.meter_power()/1.2,0.,1.)
        var perfect=game.ideal_power/1.2
        wash(mx-161.,h-192.,322.,63.,Color(NAVY,.86))
        pen(mx,h-171.,(primary if game.pressed==1 else other)+"    "+str(roundi(val*100.))+"%",18,TEXT,zh,1)
        wash(mx-136.,h-151.,272.,6.,Color(TEXT,.29))
        if game.aiming:wash(mx-136.+(perfect-.05)*272.,h-153.,27.2,10.,Color("80d197"))
        wash(mx-136.,h-151.,val*272.,6.,tint)
        stroke(mx-136.+val*272.,h-158.,mx-136.+val*272.,h-140.,TEXT,2.)
    elif game.is_net() and game.can_return(0):
        wash(mx-95.,h-171.,190.,40.,Color(NAVY,.868))
        pen(mx,h-150.,"现在回击",22,tint,zh,1)
    var act="接球" if game.is_net() else ("换边" if game.owner_id==0 else "抢球")
    var lineup="单练" if game.with_team else "叫球友"
    var aiming="辅助" if game.aiming else "自由"
    pen(w-56,h-83,"左键 / K  "+primary+"      右键 / L  "+other+"      按住蓄力      E  "+act,20,TEXT,zh,2,-1,true)
    pen(w-56,h-45,"F  "+aiming+"瞄准      Q  "+lineup+"      R  重置球      X  离场",18,tint,zh,2,-1,true)

