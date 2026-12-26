extends "res://scripts/ticket_atlas.gd"
## The map shares the projection used by the world bake and the minimap.
## Postal cards always use the player's own unmodified, HUD-free exposures.
func campus_map():
    start_book("沙河地图","CAMPUS ATLAS",MAP_TABS)
    map_view=Rect2(mx-724,my-304,930.,613.)
    var factor=map_factor()
    map_slice(map_view,map_pos,factor)
    var inside=map_view.grow(-12.)
    var cam=world.camera
    var p=player.global_position
    var pin=map_list[selection]
    for stem in world.nav.anchors:
        var pt=map_screen(stem.pos)
        if not inside.has_point(pt):continue
        disc(pt,2.3,Color(SOFT,.56))
        if map_zoom>=2.55 and stem.pos.distance_to(pin[1])>14. and map_view.grow(-78.).has_point(pt):
            pen(pt.x,pt.y+15.,stem.title,14,Color(CREAM,.85),WEN,1,131,true)
    if world.course.running:
        var route=world.course
        for j in range(route.segment,route.pads.size()):
            var a=map_screen(route.pads[j-1])
            var b=map_screen(route.pads[j])
            if inside.has_point(b) and inside.has_point(a):draw_line(a,b,Color(GOLD,.67),2.,true)
            if inside.has_point(b):disc(b,4.,GOLD)
    if world.tour.active:
        var path=world.tour.route
        var last=Vector2.INF
        for i in range(0,path.lane.line.size(),3):
            var q=map_screen(path.lane.line[i])
            if inside.has_point(q) and inside.has_point(last):
                draw_line(last,q,Color(NAVY,.87),6.,true)
                draw_line(last,q,CELADON,2.75,true)
            last=q
        for chapter in path.chapters:
            var spot=map_screen(chapter.p)
            if inside.has_point(spot):
                disc(spot,8.,NAVY)
                disc(spot,5.,GOLD if chapter==path.current else TEXT)
    for shuttle in world.traffic.buses:
        var marker=map_screen(shuttle.origin)
        if inside.has_point(marker):diamond(marker,5.,CELADON)
    var patrol=world.life.patrol
    if tab!=2 and not gear_map:
        var depot=map_screen(patrol.station.SITE)
        if inside.has_point(depot):
            diamond(depot,9.,NAVY)
            diamond(depot,6.5,Color("8bd4fd"))
            if map_view.grow(-88.).has_point(depot+Vector2(0,-60)) or map_zoom<=1.:
                pen(depot.x+15,depot.y,"南风巡警局",16,TEXT,zh,0,135,true)
    for a in patrol.team:
        if a.down:continue
        var dot=map_screen(a.body.position)
        if inside.has_point(dot):
            disc(dot,6.5,NAVY)
            diamond(dot,4.9,Color("ff9269"))
    var base_index=floori(float(selection)/10.)*10
    var paged=map_list.size()>10 or gear_map
    var placed=[]
    var arrow=map_screen(p)
    if gear_map:placed.append(arrow)
    var selected_pos=map_screen(pin[1])
    for i in map_list.size():
        var pos=map_screen(map_list[i][1])
        if tab==4 and (i<base_index or i>=base_index+10):
            if inside.has_point(pos):
                disc(pos,4.,Color(NAVY,.56))
                disc(pos,2.65,CELADON if diary.state.houses.has(str(i)) else Color(TEXT,.89))
                if map_zoom>1.46:button(pos.x-7.,pos.y-7.,14.,14.,"point",i)
            continue
        if not inside.has_point(pos):continue
        if gear_map:
            var anchor=pos
            for j in 20:
                var free=true
                for prev in placed:
                    if pos.distance_squared_to(prev)<33.*33.:
                        free=false
                        break
                if free and inside.has_point(pos):break
                pos=anchor+Vector2.from_angle(j*2.4)*(36.+floori(j/7.)*17.)
            if pos!=anchor:draw_line(anchor,pos,Color(CREAM,.82),1.4,true)
            placed.append(pos)
            if i==selection:selected_pos=pos
        var hot=i==selection
        if hot:ring(pos,17.+sin(time*5.)*1.69,Color(GOLD,.65))
        disc(pos,13.7 if hot else 11.8,NAVY)
        var tone=CREAM
        if gear_map:tone=SOFT if map_list[i][4] else world.armory.Art.TINT[map_list[i][3]]
        disc(pos,12. if hot else 10.,GOLD if hot else tone)
        pen(pos.x,pos.y,str(i+1),17,INK,NUM,1)
        button(pos.x-17.,pos.y-17.,34,34,"point",i)
    var mark=selected_pos
    if inside.has_point(mark):
        var tag=pin[0].get_slice("   ",0)
        var length=width_of(tag,18)+29.
        var px=clampf(mark.x,inside.position.x+length*.5,inside.end.x-length*.5)
        var py=mark.y-33 if mark.y>inside.position.y+51 else mark.y+33
        wash(px-length*.5,py-15,length,30,Color(NAVY,.93))
        pen(px,py,tag,18,GOLD,zh,1)
    if diary.pin.is_finite():
        var target=map_screen(diary.pin)
        if inside.has_point(target):
            diamond(target,13.,NAVY)
            diamond(target,10.,CORAL)
    if inside.has_point(arrow):
        var look=-cam.global_basis.z
        var phi=Vector2(look.x,look.z).angle()+PI*.5
        disc(arrow,16.,Color(NAVY,.79))
        glider(arrow,phi,12.7,CELADON)
    var side=map_view.position.x+38.
    var ref=Vector2(side,map_view.position.y+43.)
    disc(ref,25.,Color(NAVY,.83))
    glider(ref,NORTH.angle()+PI*.5,14.,GOLD)
    pen(side+11,ref.y-25.,"N",17,TEXT,NUM,1)
    var bar=100. if factor<1.3 else (50. if factor<3. else 20.)
    var y=map_view.end.y-29.
    stroke(side,y,side+bar*factor,y,TEXT,2.)
    stroke(side,y-4,side,y+4,TEXT,2.)
    stroke(side+bar*factor,y-4,side+bar*factor,y+4,TEXT,2.)
    pen(side+bar*factor+11.,y,"%d m"%roundi(bar),18,TEXT,NUM)
    for i in 2:
        var py=y-i*46
        wash(map_view.end.x-62,py-22,41,41,Color(NAVY,.92))
        pen(map_view.end.x-41.,py-3,"+" if i==1 else "−",23,TEXT,null,1)
        button(map_view.end.x-63,py-22,46.,42.,"zoom",1 if i else -1)
    pen(mx-722.,my+332.,"© OpenStreetMap contributors    ·    ODbL 1.0        校园轴线朝上，红色菱形表示自定标记",15,SOFT)
    var x=mx+254.
    if tab==5:
        for j in 2:
            var tx=x+115.*j
            var on=gear_map==(j==1)
            wash(tx,my-303.,112.,35.,Color(GOLD if on else CREAM,.17 if on else .06))
            pen(tx+56.,my-286.,["O  日用品","G  装备箱"][j],17,GOLD if on else TEXT,zh,1)
            button(tx,my-303.,112.,35.,"supply",j)
        if gear_map:
            var bx=map_view.position.x+114.
            for j in world.armory.IDS.size():
                var hot=gear_slot==j
                var tone=world.armory.Art.TINT[j]
                var tx=bx+103.*j
                wash(tx,map_view.position.y+12.,98.,38.,tone if hot else Color(NAVY,.94))
                var name_=world.armory.TITLES[j].get_slice("  ",0)
                pen(tx+49.,map_view.position.y+31.,world.armory.LEGENDS[j]+"   "+name_,17,INK if hot else tone,zh,1)
                button(tx,map_view.position.y+12.,98.,38.,"gear_slot",j)
    if paged:
        var title=("已游览 %d / %d   ·   "%[diary.state.houses.size(),world.wings.houses.size()]) if tab==4 else ""
        title+="%d / %d 页"%[floori(float(selection)/10.)+1,ceili(map_list.size()/10.)]
        if tab==5:pen(x+262,my-285,"%d/%d"%[1+base_index/10,ceili(map_list.size()/10.)],17,CELADON,NUM,1)
        else:pen(x+8,my-285,title,18,CELADON)
        for u in 2:
            var lx=x+300+82*u
            wash(lx,my-303,78.,35.,Color(CREAM,.09))
            pen(lx+39.,my-286,["上一页","下一页"][u],17,TEXT,zh,1)
            button(lx,my-303,78.,35.,["map_previous","map_next"][u])
    for i in range(base_index,mini(map_list.size(),base_index+10)):
        var item=map_list[i]
        var ry=(my-239+(i-base_index)*42) if paged else (my-278+i*46)
        var active=selection==i
        if active:
            wash(x,ry-22,465,44,Color(GOLD,.116))
            stroke(x,ry-22,x,ry+22,GOLD,2.5)
        var code_color=SOFT
        if gear_map and not item[4]:code_color=world.armory.Art.TINT[item[3]]
        pen(x+22,ry,"%02d"%(i+1),18,GOLD if active else code_color,NUM)
        var already=tab==4 and diary.state.houses.has(str(i))
        pen(x+70,ry,item[0],21,GOLD if active else (CELADON if already else TEXT),zh,0,308)
        pen(x+445,ry,dlabel(p.distance_to(item[1])),19,GOLD if active else SOFT,NUM,2)
        button(x,ry-22.,465,44,"focus",i)
    stroke(x,my+184.,x+465.,my+184.,FAINT)
    var place=diary.pin_name if diary.pin.is_finite() else "尚未标记目的地"
    pen(x+9,my+216,place,18,SOFT,zh,0,337.)
    if diary.pin.is_finite():
        pen(x+452,my+216,"清除",18,CORAL,zh,2)
        button(x+355,my+193.,108,45,"unmark")
    label_button(x+1,my+281,205,"F    标记",false,"mark")
    label_button(x+220,my+281,245,"Enter    前往",true,"travel")
    if gear_map:
        footer([["G","全部装备"],["O","日用品"],["UP / DN","选择"],["滚轮","缩放"],["F","标记"],["ENTER","前往"]])
    else:
        footer([["Q / E","分类"],["O","物品"],["G","装备"],["Y","训练"],["F3","饮水"],["+ / -","缩放"],["F","标记"],["ENTER","前往"]])
func logbook():
    start_book("沙河手记","MY POSTCARDS",LOG_TABS)
    match tab:
        0:letters()
        1:album()
        2:stamps()
        3:statistics()
        4:tour_tickets()
        5:athletic_records()
func athletic_records():
    var stats=diary.state
    var left=mx-699.
    var top=my-261.
    pen(left,top,"球场手记",39,GOLD,WEN)
    var progress=0
    for key in world.athletics.TITLE:
        if stats.sports.get(key,{}).get("points",0)>0:progress+=1
    pen(mx+699.,top+3.,"下课别走     %d / 4"%progress,23,CELADON,zh,2)
    var columns=[0.,378.,641.,872.,1110.,1398.]
    var headings=["项目","出手","累计得分","单场最高","最长回合","对抗胜场"]
    for i in columns.size():
        pen(left+columns[i],top+85.,headings[i],20,SOFT,zh,0 if i==0 else 2)
    for i in 4:
        var key=["basket","soccer","tennis","volley"][i]
        var row=stats.sports.get(key,{})
        var tint=Color(world.athletics.COLOR[key])
        var y=top+150.+i*69.
        stroke(left,y-34.,left+1398.,y-34.,Color(CELADON,.181))
        disc(Vector2(left+9.,y),6.4,tint)
        pen(left+33.,y,world.athletics.TITLE[key],26,TEXT,zh)
        for j in 5:
            var stat=["shots","points","best","longest","wins"][j]
            var number=int(row.get(stat,0))
            var dash=(stat=="longest" and i<2) or row.is_empty()
            pen(left+columns[j+1],y,"—" if dash else str(number),26,SOFT if dash else (tint if j==1 else TEXT),NUM,2)
    stroke(left,top+392.,left+1398.,top+392.,Color(CELADON,.181))
    var practice=stats.shootaround
    pen(left,top+426.,"自由投篮",20,GOLD)
    var tally="进球 %d / %d       累计 %d 分       最多连中 %d 球"%[practice.made,practice.attempts,practice.points,practice.best]
    pen(left+1398.,top+426.,tally,20,TEXT,zh,2)
    var longest=.0
    for x in stats.air_records.values():longest=maxf(longest,x)
    var labels=["泳池最快","最远飞跃","车辆腾跃"]
    var figures=["%.2f s"%stats.pool_best if stats.pool_best>.0 else "—","%.2f m"%longest if longest>.0 else "—","%d"%int(stats.jump_count)]
    for i in 3:
        var x=left+i*481.
        pen(x,top+472.,labels[i],22,CELADON,zh)
        pen(x+410.,top+469.,figures[i],35,GOLD,NUM,2)
        stroke(x,top+515.,x+410.,top+515.,Color(CELADON,.22))
    var air=player.school.log_book()
    pen(left,top+560.,"飞行社",20,GOLD)
    var best="%.1f s"%air.best if air.has("best") else "—"
    var text="起飞 %d 次       着陆 %d 次（含练习 %d 次）       环校 %d 圈       最快 %s"
    pen(left+1398.,top+560.,text%[air.get("takeoffs",0),air.get("landings",0),air.get("practice",0),air.get("circuits",0),best],20,TEXT,zh,2)
    footer([["Q / E","分类"],["ESC","返回"]])

func letters():
    var x=mx-718.
    var kept=diary.state.letters
    var focus=diary.LETTERS[selection]
    pen(x,my-274,"已收集",19,SOFT)
    pen(x+386,my-278,"%02d   /   08"%kept.size(),25,CELADON,NUM,2)
    for i in diary.LETTERS.size():
        var data=diary.LETTERS[i]
        var y=my-205+i*65
        var hot=selection==i
        if hot:
            wash(x,y-27.,408,55,Color(GOLD,.127))
            stroke(x,y-27,x,y+28,GOLD,2.7)
        pen(x+23.,y,"%02d"%(i+1),21,SOFT,NUM)
        pen(x+75,y,data.title,23,GOLD if hot else TEXT,WEN)
        if kept.has(str(i)):plane_brand(x+370.,y,12.,GOLD)
        else:diamond(Vector2(x+370,y),6.,Color(SOFT,.55),false)
        button(x,y-28,408.,56,"focus",i)
    x=mx-263.
    var top=my-284.
    var info=kept.get(str(selection),{})
    var img=null
    if info.size():img=diary.contact_sheet(info.file,true)
    wash(x+6,top+8,979,491,GHOST)
    wash(x,top,979,491,CREAM)
    for j in 20:
        disc(Vector2(x+491.,top+12.+j*24.5),3.1,Color(INK,.18))
    pen(x+39.,top+49.,focus.title,37,INK,WEN)
    pen(x+445.,top+46.,focus.place,19,Color("526768"),zh,2)
    var slot=Rect2(x+34,top+104.,420.,268.)
    if img:fit_texture(img,slot)
    else:
        var p=focus.pos
        map_slice(slot,Vector2(p.x,p.z),2.28)
        var delta=Vector2(focus.view.x-p.x,focus.view.z-p.z)*2.28
        var a=slot.get_center()
        var b=a+delta.limit_length(119.)
        ring(a,12.,GOLD,2.)
        diamond(a,6.,GOLD)
        draw_dashed_line(a,b,CELADON,1.9,6.)
        glider(b,(-delta).angle()+PI*.5,11.,CELADON)
    var foot="参考机位    ·    蓝色箭头指向拍摄对象"
    if info:foot="第 %d 天     %s     %s"%( [int(info.day),info.time,info.weather] )
    pen(x+35,top+425.,foot,18,INK,zh,0,377.)
    if info:
        postmark(x+888,top+70.,45.,Color(RUST,.78))
        pen(x+543,top+68.,"见字如面",23,RUST,WEN)
        paragraph(x+543,top+142.,focus.body,383.,23,INK,WEN,36.)
        pen(x+932,top+427.,"——  "+focus.from,26,INK,WEN,2)
    else:
        postmark(x+616,top+123.,56.,Color(RUST,.68))
        pen(x+551,top+244.,"尚未拆封",28,RUST,WEN)
        paragraph(x+551,top+312.,focus.hint+"按 P 举起相机，等取景框亮起后拍摄。",350.,22,INK,WEN,35.)
    label_button(x,my+275.,248,"F    标记机位",false,"photo_mark")
    label_button(x+266.,my+275.,277,"Enter    前往机位",true,"photo_visit")
    pen(x+975.,my+275.,"沙河邮局      /      第 %02d 封"%(selection+1),20,SOFT,WEN,2)
    footer([["Q / E","分类"],["W / S","选信"],["F","标记"],["ENTER","前往"]])
func album():
    var photos=diary.state.photos
    var base=mx-701
    if photos.is_empty():
        plane_brand(mx,my-81.,64.,GOLD)
        pen(mx,my+56.,"你想把沙河的哪一刻留下来？",32,TEXT,WEN,1)
        pen(mx,my+123.,"漫游时按 P 举起相机，按空格或鼠标左键拍照。",20,SOFT,zh,1)
    else:
        if show_detail:
            var item=photos[selection]
            var picture=diary.contact_sheet(item.file,true)
            wash(0,0,w,h,Color("07151e",.974))
            var area=Rect2(mx-700,my-395.,1400,743.)
            if picture:fit_texture(picture,area,false)
            else:pen(mx,my,"原图已移走",26,SOFT,WEN,1)
            button(area.position.x,area.position.y,area.size.x,area.size.y,"photo",selection)
            var caption=item.place+"     "+item.time+"    /    "+item.weather
            if item.has("beijing"):
                caption=item.beijing+"    "+caption
                caption+=("    %.1f °C   ·   Open-Meteo 估算" % item.temperature) if item.has("temperature") else "    ·   模拟天气"
            pen(mx-698,my+393.,caption,23,TEXT,WEN,0,920.)
            pen(mx+697,my+393.,"A / D    上一张与下一张       Esc    返回",19,SOFT,zh,2)
            return
        var page=int(selection/6)
        for i in 6:
            var index=i+page*6
            if index>=photos.size():break
            var item=photos[index]
            var hot=index==selection
            var x=base+(i%3)*475.
            var y=my-292.+floori(i/3.)*286.
            wash(x,y,444.,259.,GOLD if hot else CREAM)
            var im=diary.contact_sheet(item.file)
            if im:fit_texture(im,Rect2(x+8,y+8,428.,206.))
            else:pen(x+222.,y+105,"原图已移走",19,INK,WEN,1)
            pen(x+18,y+235.,item.place,20,INK,WEN)
            pen(x+423.,y+235.,("今日邮戳   " if item.get("daily",false) else "")+item.time+"     /     "+item.weather,17,INK,zh,2)
            button(x,y,444.,259.,"photo",index)
        pen(base,my+303.,"第 %d 页    /    共 %d 页     ·     已拍摄 %d 张"%[page+1,ceili(photos.size()/6.),int(diary.state.album_count)],19,SOFT)
        label_button(mx+405,my+298,268.,"O    打开照片目录",false,"album")
    footer([["Q / E","分类"],["A / D","翻看照片"],["ENTER","看大图"],["O","打开目录"]])
func stamps():
    var table=diary.EMBLEMS
    var page=floori(selection/12.)
    var count=ceili(table.size()/12.)
    for i in range(page*12,mini(table.size(),page*12+12)):
        var item=table[i]
        var x=mx-707.+(i%3)*480.
        var y=my-286.+floori((i%12)/3.)*147.
        var earned=diary.state.badges.has(item[0])
        var hot=i==selection
        wash(x,y,452.,127.,Color(GOLD,.11 if hot else .043))
        if hot:box(x,y,452.,127.,Color(GOLD,.58))
        var mark=Vector2(x+63.,y+60.)
        var c=GOLD if earned else Color(SOFT,.52)
        ring(mark,34.,c,1.6)
        ring(mark,28.5,c,.97)
        if earned:plane_brand(mark.x,mark.y,17.,c)
        else:pen(mark.x,mark.y,"%02d"%(i+1),24,c,NUM,1)
        pen(x+122,y+40,item[1],25,GOLD if earned else TEXT,WEN)
        pen(x+122,y+84,item[2],17,SOFT,zh,0,314.)
        button(x,y,452,127,"focus",i)
    pen(mx,my+313,"已收集 %d / %d 枚纪念章          第 %d / %d 页"%[diary.state.badges.size(),diary.EMBLEMS.size(),page+1,count],20,CELADON,zh,1)
    footer([["Q / E","分类"],["WASD","选择"]])
func statistics():
    var s=diary.state
    var x=mx-700.
    pen(x,my-249,"在这里的第 %d 天"%int(world.climate.day),46,GOLD,WEN)
    pen(x,my-156,"遇见了 %d 位朋友，去过 %d 处地标，听了 %d 分钟的风。"%[s.friends.size(),s.places.size(),floori(s.seconds/60.)],22,TEXT,WEN)
    var total=.0
    for n in s.walk:total+=n
    total+=s.swim
    for i in 5:
        var y=my-68.+i*78.
        var v=s.walk[i] if i<4 else s.swim
        pen(x,y,["步行与奔跑","骑行","机动车","遥控滑翔机","游泳与潜水"][i],21,TEXT)
        pen(x+654.,y,dlabel(v),26,CELADON,NUM,2)
        wash(x,y+30.,654.,4.,FAINT)
        wash(x,y+30.,654.*v/maxf(.01,total),4.,GOLD)
    if s.peak_wanted>0:
        pen(x,my+315,"最高 %d 星      拦停 %d 次      其中主动配合 %d 次"%[s.peak_wanted,s.caught,s.cooperated],18,SOFT)
    x=mx+113.
    pen(x,my-233,"来信进度",30,TEXT,WEN)
    paragraph(x,my-155.,diary.guidance(),531.,22,GOLD)
    pen(x,my-54,"最常说话的人",26,TEXT,WEN)
    var people=s.friends.keys()
    people.sort_custom(func(a,b):return s.friends[a]>s.friends[b])
    if people.is_empty():pen(x,my+17.,"走近同学，按 E 与他们聊聊。",19,SOFT)
    for i in mini(5,people.size()):
        var y=my+15.+i*57
        pen(x,y,people[i],21,TEXT)
        pen(x+528,y,"%d 次"%s.friends[people[i]],19,CELADON,zh,2)
    footer([["Q / E","分类"],["ESC","返回"]])


func item_icon(kind:String,at:Vector2,scale_:float):
    draw_set_transform(at,0,Vector2.ONE*scale_)
    match kind:
        "ball":
            disc(Vector2.ZERO,42,Color("e58a48"))
            ring(Vector2.ZERO,41,INK,2.8)
            stroke(-40,0,40,0,INK,2.6)
            stroke(0,-40,0,40,INK,2.6)
            for side in [-1,1]:
                var angle=PI if side==1 else .0
                draw_arc(Vector2(side*57,0),38,angle-.94,angle+.94,32,INK,2.6,true)
        "water":
            wash(-19,-33,38,73,Color("4eabae"))
            wash(-17,-45,34,12,GOLD)
            wash(-19,-27,38,4,CREAM)
            wash(-19,32,38,8,INK)
            wash(-12,-15,4,34,Color(CREAM,.46))
            plane_brand(3,1,8.,CREAM)
        "book":
            wash(-31,-38,64,80,INK)
            wash(-31,-36,62,75,CREAM)
            wash(-32,-41,64,75,Color("28717e"))
            wash(-27,-41,3,75,CELADON)
            plane_brand(4,-14,14.,GOLD)
            stroke(-9,11,16,11,CREAM,2.)
            wash(12,30,8,18,CORAL)
        "box":
            wash(-46,-32,92,67,Color("c79159"))
            wash(-7,-32,14,20,GOLD)
            wash(-37,7,34,17,CREAM)
            for i in 7:stroke(-33+i*4,10,-33+i*4,21,INK,1.+i%2)
        "bread":
            for s in [-1,1]:disc(Vector2(19*s,0),27,Color("cd8647"))
            wash(-19,-27,38,54,GOLD)
            wash(-14,-29,28,58,Color("ba533a"))
            plane_brand(0,0,10.,CREAM)
    draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func backpack_page():
    start_book("随身背包","FIELD KIT")
    var hands=world.hands
    var daily=world.daily
    var stats=[["体力",daily.stamina],["饱腹",daily.food],["水分",daily.water],["衣物湿度",daily.soaked*100.]]
    for i in stats.size():
        var left=mx-436.+i*201.
        var value=stats[i][1]
        var color=Color("89d7f5") if i==3 else (CELADON if value>=30 else GOLD)
        pen(left,my-380,stats[i][0],20,TEXT)
        pen(left+161,my-380,"%d%%"%roundi(value),22,color,NUM,2)
        wash(left,my-355,161,5,FAINT)
        wash(left,my-355,1.61*value,5,color)
    pen(mx+534,my-381,"随身重量",19,SOFT,zh,2)
    pen(mx+534,my-354,"%.2f kg"%daily.carried_mass(),23,GOLD,NUM,2)
    var rows=hands.bag_rows()
    var item=rows[selection] if selection<rows.size() else null
    var x=mx-704.
    var y=my-276.
    for i in 2:
        var left=x+i*173
        var selected=i==tab
        wash(left,y-23,164,46,Color(CELADON,.105) if selected else Color(NAVY,.57))
        pen(left+82,y,["日用品","武器与弹药"][i],21,GOLD if selected else SOFT,zh,1)
        if selected:stroke(left,y+22,left+164,y+22,GOLD,2.)
        button(left,y-23,164,46,"pocket",i)
    if tab==1:
        weapons_page(x,y)
        return
    pen(x+746,y,"%d  /  %d 格"%[hands.used(),hands.CAPACITY],22,GOLD,zh,2)
    for i in hands.CAPACITY:
        wash(x+386+i*43,y-4,37,8,GOLD if i<hands.used() else FAINT)
    if rows.is_empty():
        plane_brand(x+354,my-52,50.,CELADON)
        pen(x+354,my+52,"日用品栏为空",32,TEXT,WEN,1)
        pen(x+354,my+107,"按 M 找物品，走近按 U 拿起，再按 O 整理。",21,SOFT,zh,1)
    for i in rows.size():
        var obj=rows[i]
        var top=y+74+i*75
        var active=selection==i
        if active:
            wash(x,top-34,746,68,Color(GOLD,.115))
            wash(x,top-34,4,68,GOLD)
        item_icon(obj.kind,Vector2(x+48,top),.525)
        pen(x+101,top,obj.label,24,GOLD if active else TEXT)
        pen(x+277,top,hands.SITES[obj.site][1],19,SOFT)
        pen(x+569,top,"手中" if obj==hands.held else "包内",19,GOLD if obj==hands.held else CELADON)
        pen(x+716,top,"%d 格"%obj.slots() if obj.slots() else "—",19,SOFT,zh,2)
        button(x,top-34,746,68,"bag_focus",i)
    var cx=mx+411.
    wash(cx-287,y-24,574,607,Color(NAVY,.64))
    ring(Vector2(cx,my-157),103.,Color(CELADON,.21),1.6)
    ring(Vector2(cx,my-157),89.,Color(CELADON,.14),1.)
    if item:item_icon(item.kind,Vector2(cx,my-157),1.44)
    else:plane_brand(cx,my-157,43.,GOLD)
    pen(cx,my-4,item.label if item else "物品地图",36,TEXT,WEN,1)
    pen(cx,my+52,item.detail() if item else "食堂有面包，球场有篮球，图书馆有手记。",21,SOFT,zh,1,508)
    var reason=hands.bag_reason(item)
    if reason!="":
        pen(cx,my+126,reason,20,CORAL if item else CELADON,zh,1,508)
    else:
        var label="收进背包" if hands.held else "取到手中"
        label_button(cx-236,my+148,472,"Enter    "+label,true,"bag_move")
    label_button(cx-236,my+235,472,"M    去地图找物品",false,"find_items")
    footer([["Q / E","切换分栏"],["UP / DN","选择物品"],["ENTER","收纳或取出"],["M","物品地图"],["O","返回"]])

func weapons_page(x:float,y:float):
    var kit=world.armory
    var k=selection
    var count=kit.acquired.count(true)
    pen(x+746,y,"已获得    %d / %d"%[count,kit.IDS.size()],22,GOLD,zh,2)
    for i in kit.IDS.size():
        var top=y+74+i*75
        var picked=i==k
        var tint=kit.Art.TINT[i]
        var has=kit.acquired[i]
        var held=i==kit.active
        var rounds=kit.ammo[i]+kit.spare[i]
        var status="手中" if held else ("包内" if has else ("仅弹药" if rounds else "未获得"))
        if has and kit.throwable(i) and rounds==0:status="已用尽"
        if picked:
            wash(x,top-34,746,68,Color(tint,.105))
            wash(x,top-34,4,68,tint)
        wash(x+23,top-21,46,42,Color(tint,.16 if has else .047))
        pen(x+46,top,kit.LEGENDS[i],26,tint if has else SOFT,NUM,1)
        pen(x+91,top,kit.TITLES[i],23,TEXT if has else SOFT)
        pen(x+376,top,kit.MODES[i],18,SOFT)
        pen(x+504,top,status,19,GOLD if held else (CELADON if has else SOFT))
        var stock=str(kit.ammo[i]) if kit.throwable(i) else "%d  /  %d"%[kit.ammo[i],kit.spare[i]]
        pen(x+721,top,stock if has or rounds else "—",23,tint if rounds else SOFT,NUM,2)
        button(x,top-34,746,68,"bag_focus",i)
    var cx=mx+411.
    var color=kit.Art.TINT[k]
    wash(cx-287,y-24,574,607,Color(NAVY,.78))
    fade(cx-286,y-23,572,295,Color(color,.112),Color(color,.014),true)
    for i in 13:
        var tick=cx-247.+i*41.17
        stroke(tick,y+255,tick,y+255-(10. if i%3==0 else 4.),Color(color,.33))
    pen(cx-250,y+7,kit.TITLES[k],25,TEXT,WEN)
    pen(cx+250,y+7,"%02d   /   07"%(k+1),19,color,NUM,2)
    if kit_view and kit_view.last==k:
        draw_texture_rect(kit_view.get_texture(),Rect2(cx-266,y+23,532,222),false)
    var fields=[["装填",kit.ammo[k],kit.CAP[k]],["备弹",kit.spare[k],kit.capacity(k)]]
    if kit.throwable(k):fields=[["携带数量",kit.ammo[k],kit.CAP[k]]]
    var width_=466./fields.size()
    for i in fields.size():
        var field=fields[i]
        var left=cx-233+i*width_
        pen(left,my+31,field[0],20,SOFT)
        pen(left+width_-15,my+30,"%d  /  %d"%[field[1],field[2]],23,color,NUM,2)
        wash(left,my+57,width_-15,4,FAINT)
        wash(left,my+57,(width_-15)*field[1]/field[2],4,color)
    var reason=kit.pocket_block(k)
    if reason!="":
        pen(cx,my+146,reason,21,CORAL if kit.acquired[k] else CELADON,zh,1,518)
    else:
        var label="收进背包" if kit.active==k else ("切换到手中" if kit.active>=0 else "取到手中")
        label_button(cx-236,my+148,472,"Enter    "+label,true,"bag_move")
    label_button(cx-236,my+235,472,"M    查找同类装备箱",false,"find_items")
    footer([["Q / E","切换分栏"],["UP / DN","选择装备"],["ENTER","收纳或取出"],["0","收起"],["O","返回"]])
