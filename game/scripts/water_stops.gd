extends Node3D
## In-game amenities. Local +Z is the accessible face.
const STOPS=[
    ["世纪之钟",8.6,267.5],["图书馆",105.4,-8.],
    ["东篮球场",261.62,164.6],["田径场",375.6,331.],
    ["东区食堂",437.6,-129.],["西区食堂",-259.4,-291.]]
const MOUTH=Vector3(0,1.035,.345)
var world
var hero
var fills:=0
var sips:=0
var active:=-1
var stream:MeshInstance3D
var finishes:=.0
var bases:Array[Vector3]=[]

func setup(root):
    world=root
    hero=root.player
    for row in STOPS:
        var at=Vector3(row[1],.1,row[2])
        bases.append(at)
        build(at)
    stream=block(self,Vector3.ZERO,Vector3(.015,.157,.015),"82dbed")
    reset()

func reset():
    active=-1
    fills=0
    sips=0
    finishes=.0
    stream.hide()

func block(parent,p:Vector3,size:Vector3,color:String,metal:=.0)->MeshInstance3D:
    var piece=MeshInstance3D.new()
    var mat=StandardMaterial3D.new()
    mat.albedo_color=Color(color)
    mat.metallic=metal
    mat.roughness=.31 if metal>0 else .59
    var box=BoxMesh.new()
    box.size=size
    box.material=mat
    piece.mesh=box
    piece.position=p
    parent.add_child(piece)
    return piece

func build(at:Vector3):
    var body=StaticBody3D.new()
    body.position=at
    add_child(body)
    var collider=CollisionShape3D.new()
    var box=BoxShape3D.new()
    box.size=Vector3(.62,1.58,.42)
    collider.shape=box
    collider.position.y=.76
    body.add_child(collider)
    block(body,Vector3(0,.035,0),Vector3(.68,.16,.49),"263d42")
    block(body,Vector3(0,.805,0),Vector3(.61,1.425,.39),"b6c9cb",.58)
    block(body,Vector3(0,.531,.198),Vector3(.555,.79,.018),"195761")
    block(body,Vector3(0,1.18,.20),Vector3(.55,.49,.018),"26383f",.4)
    block(body,Vector3(0,1.461,.055),Vector3(.64,.226,.55),"147587")
    block(body,Vector3(0,1.312,.29),Vector3(.084,.092,.168),"c8d7d8",.73)
    block(body,Vector3(0,.847,.296),Vector3(.512,.071,.284),"a3bfc3",.69)
    for i in 12:
        block(body,Vector3((i-5.5)*.038,.885,.326),Vector3(.019,.006,.175),"384c51")
    for i in 4:
        block(body,Vector3(0,.214+.033*i,.209),Vector3(.38,.012,.008),"0f343f")
    var label=Label3D.new()
    label.text="直饮水   WATER"
    label.font=world.font
    label.font_size=48
    label.pixel_size=.00127
    label.outline_size=0
    label.position=Vector3(0,1.46,.335)
    body.add_child(label)

func reachable(i:int)->bool:
    if i<0 or not world.hands.eligible() or not hero.is_on_floor() or hero.crouching:return false
    var d=hero.position-bases[i]
    if absf(d.x)>.37 or absf(d.y)>.21 or d.z<.55 or d.z>1.06:return false
    if hero.forward(hero.heading).z>-.5 or hero.ground_speed>.24:return false
    return world.life.clear_line(hero.position+Vector3.UP*1.2,bases[i]+MOUTH,5)

func offer(menu):
    var h=world.hands
    if h.action!="" or h.guarding:return
    for i in bases.size():
        if hero.position.distance_squared_to(bases[i])>1.49 or not reachable(i):continue
        var label="捧水喝"
        if h.held:
            if h.held.kind!="water":label="先腾出双手或取出水壶"
            else:label="接满水壶" if h.held.portions<3 else "水壶已满"
        menu.offer("fountain",label,i,-.9)
        return

func use(i:int):
    var h=world.hands
    if not reachable(i) or h.action!="" or h.guarding:return
    if h.held and (h.held.kind!="water" or h.held.portions>=3):return
    active=i
    finishes=.0
    h.action="refill" if h.held else "sip"
    h.elapsed=.0
    hero.perform("drink",1.65,bases[i])
    stream.position=bases[i]+Vector3(0,1.19,.345)

func fill_pose(dest:Vector3,t:float)->Vector3:
    if active<0:return dest
    return dest.lerp(bases[active]+MOUTH,smoothstep(0.,.37,t)*(1.-smoothstep(1.32,1.62,t)))

func flow(obj,t:float)->bool:
    if not reachable(active) or (obj and obj.kind!="water"):
        stream.hide()
        return false
    var aligned=not obj or obj.position.distance_to(bases[active]+MOUTH)<.054
    stream.visible=t>.38 and t<(1.27 if obj else .88) and aligned
    if t>.48 and t<1.27 and not aligned:return false
    if t>=1.27 and finishes==.0:
        finishes=t
        if obj:
            obj.portions=3
            fills+=1
            world.announce("水壶已接满   ·   3 口")
        else:
            sips+=1
            world.daily.restore(.0,42.,6.)
            world.announce("喝了几口清水")
        world.journey.pending_save=.82
        world.sound.emit("click",.12)
    return t<1.65

func sip(t:float):
    if not flow(null,t):
        world.hands.end_action()
        return
    var mouth=hero.position+Vector3.UP*1.53+hero.forward(hero.heading)*.20
    var dest=(bases[active]+MOUTH+Vector3.UP*.088).lerp(mouth,smoothstep(.87,1.28,t))
    var w=smoothstep(.0,.34,t)*(1.-smoothstep(1.42,1.65,t))
    for sign_ in [-1.,1.]:
        hero.figure.reach_world(dest+hero.right(hero.heading)*sign_*.061,w,sign_<0)

func update():
    if active>=0 and world.hands.action not in ["refill","sip"]:
        active=-1
        stream.hide()
