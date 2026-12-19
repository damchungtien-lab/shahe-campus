extends "res://scripts/roam_ui.gd"
## Timetable and keepsakes use a separate preview of the real lane. Browsing
## other departure points while travelling must not change the active route.
const TicketRoute=preload("res://scripts/tour_route.gd")
var timetable={}
func tour_tickets():
    var data=diary.state
    var left=mx-712.
    var top=my-291.
    pen(left,top+24.,"选一站上车",33,GOLD,WEN)
    for i in STATIONS.size():
        var station=STATIONS[i]
        var y=top+102.+i*79.
        var hot=i==selection
        var tint=GOLD if hot else TEXT
        var line="晨光东线" if station[0]==3 else "南风环线"
        if hot:
            wash(left,y-34.,399,68.,Color(GOLD,.114))
            stroke(left,y-34.,left,y+34.,GOLD,3.)
        pen(left+17.,y,"%02d"%(i+1),19,CELADON,NUM)
        pen(left+70.,y,LIVING[station[1]][0],24,tint)
        pen(left+375.,y,line,19,SOFT,zh,2)
        button(left,y-34.,399,68.,"station_select",i)
    if world.tour.active:
        label_button(left,top+537.,275.,"Enter    继续当前观光",false,"station_jump")
    else:
        label_button(left,top+537.,160.,"F    标记",false,"station_mark")
        label_button(left+177.,top+537.,222.,"Enter    前往站台",true,"station_jump")
    var depot=STATIONS[selection][0]
    if not timetable.has(depot):
        var preview=TicketRoute.new()
        preview.prepare(world,depot)
        timetable[depot]=preview
    var route=timetable[depot]
    var x=left+452.
    var size=966.
    var count=route.chapters.size()-1
    var dark=Color("465f66")
    wash(x+7,top+9.,size,493.,GHOST)
    wash(x,top,size,493.,CREAM)
    for i in 22:
        disc(Vector2(x+509.,top+12.+i*22.34),3.28,Color(INK,.21))
    pen(x+31.,top+55.,route.label,39,INK,WEN)
    pen(x+477.,top+55.,"%.2f km"%[route.total*.001],19,dark,NUM,2)
    var frame=Rect2(x+31.,top+104.,446.,292.)
    ticket_map(frame,route)
    pen(x+32.,top+443.,LIVING[STATIONS[selection][1]][0]+"  发车",22,INK)
    var done=data.tour_lines.has(route.label)
    if done:postmark(x+413,top+414.,51.,Color(RUST,.79))
    pen(x+477.,top+451.,"已走完" if done else "待出发",18,RUST,zh,2)
    pen(x+550.,top+53.,"沿途明信片",28,RUST,WEN)
    var collected=0
    for i in count:
        var title=route.chapters[i].title
        var shot=data.tour_pics.get(title,"")
        var y=top+125.+i*(304./maxi(1,count-1))
        if i<count-1:stroke(x+567.,y,x+567.,y+304./(count-1),Color(dark,.38),1.8)
        disc(Vector2(x+567.,y),15.,RUST if shot else dark)
        pen(x+567.,y,str(i+1),18,CREAM,NUM,1)
        pen(x+600.,y,title,23,INK,zh)
        if shot:
            collected+=1
            var im=diary.contact_sheet(shot,false)
            if im:fit_texture(im,Rect2(x+852.,y-21.,78.,42.))
            else:pen(x+929.,y,"已收集",19,RUST,zh,2)
        else:stroke(x+885.,y,x+927.,y,Color(dark,.36),1.57)
    pen(x+930.,top+55.,"%02d   /   %02d"%[collected,count],22,RUST,NUM,2)
    var summary=["完成行程","接待游客","最佳舒适度"]
    var numbers=[str(int(data.tours)),str(int(data.visitors)),str(int(data.tour_best))+" / 100" if data.tours else "—"]
    for i in 3:
        var b=x+i*331.
        pen(b,top+561.,summary[i],21,CELADON)
        pen(b+300.,top+561.,numbers[i],28,GOLD,NUM,2)
    footer([["Q / E","分类"],["A / D","选择站台"],["E","到站后查看班次与观光服务"]])

func ticket_map(rect:Rect2,route):
    var lo=Vector2.INF
    var hi=-Vector2.INF
    var lane=route.lane
    for u in range(0,lane.line.size(),5):
        var p=lane.line[u]
        var q=Vector2(p.x,p.z)
        hi=hi.max(q)
        lo=lo.min(q)
    var scale_m=minf((rect.size.x-61.)/(hi.x-lo.x+1.),(rect.size.y-57.)/(hi.y-lo.y+1.))
    var middle=(hi+lo)*.5
    map_slice(rect,middle,scale_m)
    wash(rect.position.x,rect.position.y,rect.size.x,rect.size.y,Color(NAVY,.22))
    var line=PackedVector2Array()
    for u in range(0,lane.line.size(),3):
        var p=lane.line[u]
        line.append(rect.get_center()+(Vector2(p.x,p.z)-middle)*scale_m)
    line.append(line[0])
    draw_polyline(line,Color(INK,.85),7.,true)
    draw_polyline(line,Color(GOLD,.96),3.35,true)
    for i in range(route.chapters.size()-2,-1,-1):
        var at=route.chapters[i].p
        var q=rect.get_center()+(Vector2(at.x,at.z)-middle)*scale_m
        disc(q,15.6,NAVY)
        disc(q,13.3,GOLD if i==0 else CREAM)
        pen(q.x,q.y,str(i+1),18,INK,NUM,1)

