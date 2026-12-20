extends "res://scripts/book_ui.gd"
## Dedicated instruments for training. All indications and cues come from
## the same motion state as the cockpit dials.
func artificial_horizon(at:Vector2,motion):
    var radius=52.
    var roll=motion.bank
    var dip=clampf(motion.pitch*92.,-radius+1.,radius-1.)
    var horizontal=Vector2.RIGHT.rotated(-roll)
    var vertical=horizontal.orthogonal()
    # The horizon stays with the world while the aircraft symbol is fixed.
    disc(at,radius+6,Color(NAVY,.88))
    disc(at,radius,Color("2c7893"))
    var start=asin(dip/radius)
    var ground=PackedVector2Array()
    for i in 41:
        ground.append(at+Vector2.from_angle(lerpf(start,PI-start,i/40.)-roll)*radius)
    draw_colored_polygon(ground,Color("9b6844"))
    for deg in [-20,-10,0,10,20]:
        var pos=dip-deg_to_rad(deg)*92.
        if absf(pos)>radius-3.:continue
        var arm=minf(sqrt(radius*radius-pos*pos),radius if not deg else (11. if abs(deg)==10 else 20.))
        var midline=at+vertical*pos
        draw_line(midline-horizontal*arm,midline+horizontal*arm,Color(TEXT,.89),2.2 if not deg else 1.3,true)
    ring(at,radius,SOFT,1.4)
    for i in range(-6,7):
        var dir=Vector2.UP.rotated(i*PI/12.)
        draw_line(at+dir*(44 if i%2==0 else 48),at+dir*51.,TEXT,1.9,true)
    disc(at,3.,GOLD)
    for sign_x in [-1.,1.]:
        stroke(at.x+sign_x*10.,at.y,at.x+sign_x*34.,at.y,NAVY,6.)
        stroke(at.x+sign_x*10.,at.y,at.x+sign_x*34.,at.y,GOLD,3.6)
        stroke(at.x+sign_x*11.,at.y,at.x+sign_x*11.,at.y+6.,GOLD,3.)

func training_chart(school):
    var m=school.m
    var origin=Vector2(145.,h-147.)
    var scale_m=.169
    var center=origin-Vector2(0.,151.)*scale_m
    wash(origin.x-104.,origin.y-104.,208.,208.,Color(NAVY,.82))
    var size_m=1088.*scale_m
    draw_texture_rect(BASEMAP,Rect2(center-Vector2.ONE*size_m*.5,Vector2.ONE*size_m),false,Color(TEXT,.63))
    var start=center+Vector2(-191.,550.)*scale_m
    var end=center+Vector2(191.,550.)*scale_m
    draw_line(start,end,NAVY,7.,true)
    draw_line(start,end,TEXT,3.4,true)
    var last=start
    if school.markers:
        for i in school.GATES.size():
            var dest=school.GATES[i][0]
            var at=center+Vector2(dest.x,dest.z)*scale_m
            var col=GOLD if i==school.gate else (CELADON if i<school.gate else SOFT)
            draw_dashed_line(last,at,Color(col,.83),1.5,4.)
            disc(at,5.3,NAVY)
            disc(at,4. if i==school.gate else 2.7,col)
            last=at
        draw_dashed_line(last,start,SOFT,1.5,4.)
    glider(center-Vector2(72.,50.),.0,6.,TEXT)
    pen(center.x-72.,center.y-67.,"N",15,TEXT,NUM,1,-1,true)
    var loc=Vector2(m.pos.x,m.pos.z)*scale_m+center
    loc=loc.clamp(origin-Vector2.ONE*91.,origin+Vector2.ONE*91.)
    glider(loc,PI-m.heading,13.,OIL)
    glider(loc,PI-m.heading,10.,GOLD)

func flight_panel(school):
    var m=school.m
    var sky=world.climate
    var apron=m.grounded and not m.landed
    var bad=m.failed!=""
    var cue="S 拉杆抬头    W 推杆低头    A / D 压坡转弯"
    var info="自由飞行"
    var tint=GOLD
    var next=school.gate
    var dest=Vector3.INF
    if school.markers and next<school.GATES.size():
        dest=school.GATES[next][0]
        info="环校    %d / %d     ·     %s"%[next,school.GATES.size(),school.GATES[next][2]]
    elif next==school.GATES.size() or school.approach:
        info="着陆练习" if school.approach else "环校    8 / 8     ·     返场"
        if not m.grounded:dest=Vector3(-157.,1.2,550.)
    if bad:
        tint=CORAL
        cue=m.failed+"    ·    X 重来    B 练习着陆    F 离开"
    elif school.logged:
        cue="接地  %.1f m/s    ·    已记录     X 再飞一次     F 结束"%m.contact_speed
        tint=CELADON
    elif m.stall:
        tint=CORAL
        cue="失速    ·    松开 S，降低机头，加油门恢复速度"
    elif m.landed:
        cue="Q 收油至 0%    ·    按住空格刹停，计入手记"
    elif apron:
        if m.brake:cue="松开空格，按住 E 加至全油门"
        elif m.speed<19.5:cue="按住 E 加至全油门    ·    约 80 km/h 时拉杆"
        else:cue="现在按住 S 抬头    ·    离地约 12 米后松开"
    elif school.approach or next==school.GATES.size():
        if not m.flaps:cue="C 放襟翼，拉平机翼    ·    对准 09 跑道"
        elif m.pos.x< -231.:cue="保持跑道居中    ·    距入口约 30 米时按住 Q"
        else:cue="Q 收油    ·    下降小于 3.3 m/s，接地后空格刹停"
    elif m.altitude()<10. and m.airborne<7.:cue="保持 S 平稳爬升，离地约 12 米后松开"
    elif next==1 and school.markers:cue="A 左转对准下一个环，轻点 S 提高高度"
    elif m.altitude()>288. or maxf(absf(m.pos.x),absf(m.pos.z))>1060.:
        tint=CORAL
        cue="接近训练空域边缘，请降低高度或转向校园"
    fade(0,0,w,142.,Color(NAVY,.49),Color(NAVY,.0),true)
    fade(0,h-211.,w,211.,Color(NAVY,.0),Color(NAVY,.59),true)
    plane_brand(58.,49.,17.,GOLD)
    pen(92.,47.,"飞行社    /    SH-52",25,TEXT,zh,0,-1,true)
    pen(92.,83.,info,19,GOLD,zh,0,-1,true)
    pen(w-51.,47.,sky.time_label(),34,TEXT,NUM,2,-1,true)
    pen(w-134.,48.,sky.weather_label()+"    ·    模拟跑道 09",19,TEXT,zh,2,-1,true)
    if not bad and dest.is_finite() and dest.distance_to(m.pos)>43.:
        aim_world(dest,dest.distance_to(m.pos))
    training_chart(school)
    var x=w-361.
    var y=h-217.
    wash(x,y,317.,171.,Color(NAVY,.78))
    artificial_horizon(Vector2(x+70.,y+71.),m)
    pen(x+71.,y+143.,"航向  %03d°"%posmod(roundi(180.-rad_to_deg(m.heading)),360),16,SOFT,zh,1)
    var stat=[["速度","%.0f"%round(m.speed*3.6),"km/h"],["高度","%.1f"%m.altitude(),"m"],["升降","%+.1f"%m.climb,"m/s"]]
    for i in stat.size():
        var row=stat[i]
        var yy=y+30.+i*34.
        pen(x+142.,yy,row[0],17,SOFT)
        pen(x+244.,yy-1.,row[1],30,CORAL if m.stall else TEXT,NUM,2)
        pen(x+252.,yy,row[2],18,TEXT,NUM)
    pen(x+142.,y+130.,"油门   %d%%"%roundi(100.*m.power),16,SOFT)
    pen(x+294.,y+130.,"襟翼"+("放" if m.flaps else "收"),16,CELADON if m.flaps else SOFT,zh,2)
    wash(x+143.,y+148.,150.,5.,FAINT)
    wash(x+143.,y+148.,150.*m.power,5.,GOLD)
    var width=width_of(cue,22)+56.
    wash(mx-width*.5,h-145.,width,52.,Color(NAVY,.83))
    pen(mx,h-120.,cue,22,tint,zh,1)
    pen(mx,h-68.,"E / Q  油门     W / S  俯仰     A / D  转向     C  襟翼     空格  刹车     V  视角",18,TEXT,zh,1,-1,true)
    pen(mx,h-34.,"B  着陆练习      G  航线      X  重来      F  结束      F1  指南",18,TEXT,zh,1,-1,true)
    popups()
