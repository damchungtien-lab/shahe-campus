extends Control
## Shared type, paper, cartography and simple vector ornaments. All coordinates
## use the expanded canvas, independent of the 3D render target resolution.
const NAVY=Color("0a2030")
const OIL=Color("112d3d")
const CELADON=Color("83e2d3")
const SOFT=Color("a9c3c8")
const INK=Color("233944")
const TEXT=Color("fffaf0")
const CREAM=Color("f9f2e2")
const GOLD=Color("ffd597")
const RUST=Color("d2573e")
const CORAL=Color("fa956b")
const FAINT=Color(.75,.86,.92,.25)
const LITE=Color(.97,.98,.95,.12)
const GHOST=Color(.0,.0,.0,.33)
const WEN=preload("res://art/fonts/LXGWWenKai-Medium.ttf")
const PEN=preload("res://art/fonts/MaShanZheng-Regular.ttf")
const NUM=preload("res://art/fonts/BarlowCondensed-SemiBold.ttf")
const BASEMAP=preload("res://art/plan.png")
var zh:Font
var shades={}
var line_cache={}
var world
var player
var diary
var mx:float
var my:float
var w:float
var h:float
var mid:Vector2
var inset=Vector2.ZERO
var buttons:=[]
var mouse_at=Vector2(-200,-200)
var time:=.0
var here:=.0
var selection:=0
var tab:=0
var pointer_mode:=false
var caption_text:=""
var caption_left:=.0
var clean_photo:=false
var messages:=[]
var toast_age:=.0
var notes_time:=.0
var hovered_label:=""
var current_pointer=""
var slot_info=[]
var list_count:=0
var help_idx:=0
var show_detail:=false
var map_pos:=Vector2.ZERO
var map_view:=Rect2()
var map_zoom:=1.
var map_grab:=false
var drag_count:=0.
var photo_index:=0
var letter_focus:=-1
var scroll_page:=0
var active_tag:=""
var map_list:=[]
var city_points:=[]
var best_spots:=[]
var map_filters=[]
var zoom_steps:=[1.,1.35,1.9,2.9,4.,5.5,7.]
var key_pressed_time=0.
var emblem_view=0
var ui_scale=1.
var mini_map:Texture2D
var shadow_ink:=Color(.04,.08,.11,.52)
var overlay=Color("081924",.924)
var entered_time=.0

func wash(x:float,y:float,width_:float,height_:float,c:Color):
    draw_rect(Rect2(x,y,width_,height_),c)
func stroke(x1:float,y1:float,x2:float,y2:float,c:Color,thickness:=1.):
    draw_line(Vector2(x1,y1),Vector2(x2,y2),c,thickness,true)
func box(x:float,y:float,ww:float,hh:float,c:Color,width_:=1.):
    draw_rect(Rect2(x,y,ww,hh),c,false,width_,true)
func button(x:float,y:float,ww:float,hh:float,action:String,id:=-1,aux:=0):
    buttons.append([Rect2(x,y,ww,hh),action,id,aux])
func fade(x:float,y:float,ww:float,hh:float,c:Color,end:Color,vertical:=false):
    var id=hash([c,end,vertical])
    if not shades.has(id):
        var g=GradientTexture2D.new()
        g.gradient=Gradient.new()
        g.gradient.colors=PackedColorArray([c,end])
        g.width=1 if vertical else 128
        g.height=128 if vertical else 1
        g.fill_to=Vector2(0,1) if vertical else Vector2(1,0)
        shades[id]=g
    draw_texture_rect(shades[id],Rect2(x,y,ww,hh),false)
func width_of(s:String,fs:int,f:Font=null)->float:
    if not f:f=zh
    return f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
func pen(x:float,y:float,s:String,fs:int=22,col:Color=TEXT,f:Font=null,align:int=0,span:float=-1.,shadow:bool=false):
    if s.is_empty():return
    if not f:f=zh
    var width_=width_of(s,fs,f)
    if span>0. and width_>span:
        fs=maxi(12,floori(fs*span/width_))
        width_=width_of(s,fs,f)
    var px=x-(width_*.5 if align==1 else (width_ if align==2 else 0.))
    var py=y+.5*(f.get_ascent(fs)-f.get_descent(fs))
    var q=Vector2(roundf(px),roundf(py))
    if shadow:
        draw_string_outline(f,q+Vector2(0,1),s,0,-1,fs,4,Color(shadow_ink,col.a*.61))
        draw_string(f,q+Vector2(1,2),s,0,-1,fs,Color(shadow_ink,col.a*.72))
    draw_string(f,q,s,0,-1,fs,col)
func paragraph(x:float,y:float,s:String,ww:float,fs:int,col:Color,f:Font=null,step:=0.)->float:
    if not f:f=zh
    var k=hash([s,ww,fs,f.get_instance_id()])
    if not line_cache.has(k):
        var lines=[]
        for part in s.split("\n",true):
            var chunk=""
            var n=0.
            for letter in part:
                var step_=width_of(letter,fs,f)
                if n+step_>ww-.8 and letter not in "。？！、，）』；：」”":
                    lines.append(chunk)
                    n=.0
                    chunk=""
                chunk+=letter
                n+=step_
            lines.append(chunk)
        if line_cache.size()>220:line_cache.clear()
        line_cache[k]=lines
    if step<=.0:step=fs*1.62
    for ln in line_cache[k]:
        pen(x,y,ln,fs,col,f,0,ww+fs)
        y+=step*(.44 if ln.is_empty() else 1.)
    return y
func disc(pos:Vector2,r:float,col:Color):
    draw_circle(pos,r,col,true,-1.,true)
func ring(pos:Vector2,r:float,col:Color,t:=1.6):
    draw_arc(pos,r,0.,TAU,64,col,t,true)
func diamond(pos:Vector2,rad:float,col:Color,solid:=true):
    var q=PackedVector2Array([pos+Vector2(0,-rad),pos+Vector2(rad,0),pos+Vector2(0,rad),pos+Vector2(-rad,0)])
    if solid:draw_colored_polygon(q,col)
    else:
        q.append(q[0])
        draw_polyline(q,col,1.7,true)
func glider(loc:Vector2,rot:float,r:float,col:Color):
    var dir=Vector2.UP.rotated(rot)
    var a=Vector2.RIGHT.rotated(rot)
    var q=PackedVector2Array([loc+dir*r*1.27,loc-dir*r*.79-a*r*.94,loc-dir*r*.34,loc-dir*r*.79+a*r*.94])
    draw_colored_polygon(q,col)
    draw_line(loc-dir*r*.31,loc+dir*r*1.19,Color(NAVY,.4),r*.066,true)
func plane_brand(x:float,y:float,r:float,col:Color):
    var p=Vector2(x,y)
    var a=p+Vector2(1.,-.84)*r
    var b=p+Vector2(-1.21,.01)*r
    var c=p+Vector2(.1,.73)*r
    var m=p+Vector2(-.28,.16)*r
    draw_colored_polygon(PackedVector2Array([a,b,m]),col)
    draw_colored_polygon(PackedVector2Array([a,m+Vector2(.081,.051)*r,c]),col)
    stroke(x-.22*r,y+.27*r,x-.73*r,y+.75*r,Color(col,.8),1.42)
    stroke(x-.45*r,y+.22*r,x-1.12*r,y+.72*r,Color(col,.62),1.42)
func postmark(x:float,y:float,r:float,col:Color):
    var c=Vector2(x,y)
    ring(c,r,col,1.7)
    ring(c,r*.89,col,1.36)
    for i in range(3):
        var wave=PackedVector2Array()
        for j in 64:
            var a=float(j)/63.
            wave.append(c+Vector2(.94+a*1.3,.18*(i-1)+.072*sin(a*TAU*1.3))*r)
        draw_polyline(wave,col,1.62,true)
    plane_brand(x,y-.198*r,r*.411,col)
    stroke(x-r*.72,y+r*.176,x+r*.72,y+r*.176,col,1.6)
    pen(x,y+r*.44,"SHAHE",roundi(r*.39),col,NUM,1)
func cap(x:float,y:float,k:String,label:String,col:=TEXT,small:=false)->float:
    var fs=17 if small else 19
    var size_=maxf(29.,width_of(k,fs,NUM)+21.)
    wash(x,y-14.,size_,28.,Color(col,.13))
    box(x,y-14.,size_,28.,Color(col,.52),1.)
    pen(x+size_*.5,y,k,fs,col,NUM,1)
    if label:pen(x+size_+11.,y,label,fs,col)
    return x+size_+width_of(label,fs)+41.
func fit_texture(texture:Texture2D,rect:Rect2,cover:=true):
    var n=texture.get_size()
    var ratio=rect.size/n
    var fact=maxf(ratio.x,ratio.y) if cover else minf(ratio.x,ratio.y)
    if cover:
        var src=Rect2((n-rect.size/fact)*.5,rect.size/fact)
        draw_texture_rect_region(texture,rect,src)
    else:draw_texture_rect(texture,Rect2(rect.get_center()-n*fact*.5,n*fact),false)
func dlabel(metres:float)->String:
    if metres>=1000.:return ("%.2f km"%(metres*.001))
    return "%d m"%roundi(metres)
func start_book(title:String,sup:String,tabs:Array=[]):
    wash(0,0,w,h,overlay)
    fade(0,0,w,h,Color("204653",.43),Color("193342",.0),true)
    stroke(mx-724,my-331,mx+724,my-331,FAINT)
    plane_brand(mx-697,my-373,20.,GOLD)
    pen(mx-655,my-380,title,38,TEXT,WEN)
    pen(mx-652,my-348,sup,16,CELADON,NUM)
    if not tabs.is_empty():
        var pitch=minf(143.,1032./tabs.size())
        var x=mx+566-tabs.size()*pitch
        for i in tabs.size():
            var c=GOLD if i==tab else SOFT
            pen(x+pitch*.5,my-370,tabs[i],21,c,null,1)
            if i==tab:stroke(x+17,my-333,x+pitch-17,my-333,GOLD,3.)
            button(x,my-406,pitch-3.,75,"tab",i)
            x+=pitch
    cap(mx+608,my-370,"ESC","返回")
    button(mx+596,my-408,143,79,"back")
func footer(items:Array):
    stroke(mx-724,my+353,mx+724,my+353,FAINT)
    var x=mx-721.
    for pair in items:x=cap(x,my+390,pair[0],pair[1],SOFT,true)
    pen(mx+722,my+390,"SHAHE   /   WIND LETTERS",19,CELADON,NUM,2)
func label_button(x:float,y:float,ww:float,label:String,emphasis:bool,code:String):
    var rect=Rect2(x,y-26.,ww,52.)
    var hot=rect.has_point(mouse_at) and pointer_mode
    if emphasis:wash(x,y-26.,ww,52.,CREAM if hot else GOLD)
    else:
        box(x,y-26.,ww,52.,GOLD,1.35)
        if hot:wash(x,y-26.,ww,52.,Color(GOLD,.17))
    pen(x+ww*.5,y,label,20,INK if emphasis else GOLD,zh,1)
    button(x,y-26.,ww,52.,code)
