extends Node3D
## Fictional outdoor practice area west of the field. The same collision
## surfaces used by the art are queried by normal climbing and boxing.
const CENTER=Vector3(350.,.115,330.)
const PAD=Vector3(5.,1.31,.0)
var head:Node3D
var lean:=.0
var sway:=.0
var strikes:=0
var blocks:=0
var combo:=0
var streak:=.0
var cue:=.0
var bright:StandardMaterial3D
var active:=false

func part(parent:Node3D,at:Vector3,size:Vector3,color:String,solid:=false):
    var box=BoxMesh.new()
    box.size=size
    var mat=StandardMaterial3D.new()
    mat.albedo_color=Color(color)
    mat.roughness=.68
    var obj=MeshInstance3D.new()
    obj.mesh=box
    obj.material_override=mat
    obj.position=at
    parent.add_child(obj)
    if solid:
        var body=StaticBody3D.new()
        var shape=CollisionShape3D.new()
        shape.shape=BoxShape3D.new()
        shape.shape.size=size
        body.add_child(shape)
        body.position=at
        parent.add_child(body)
    return mat

func _ready():
    position=CENTER
    for i in 2:
        var x=-4. if i==1 else .0
        var d=2.12 if i==1 else .34
        var h=2.19 if i==1 else 2.43
        part(self,Vector3(x,h*.5,-d*.5),Vector3(3.52,h,d),"225166",true)
        for s in [-1,1]:
            part(self,Vector3(x+s*1.66,h*.5,-d*.5),Vector3(.134,h+.016,d+.022),"112f44")
        for j in 9:
            part(self,Vector3(x-1.4+j*.35,h*.5,.003),Vector3(.327,h-.18,.012),"427779" if i else "387185")
        part(self,Vector3(x,h-.045,-d*.5),Vector3(3.53,.094,d+.038),"edab56")
        for j in 3:
            part(self,Vector3(x,h-.49-.117*j,.021),Vector3(.67-.16*j,.04,.012),"e2e7d9")
        for j in 2:
            part(self,Vector3(x,.016,1.24 if j==0 else -d-1.24),Vector3(3.46,.03,2.44),"294655")
    part(self,Vector3(5,.08,0),Vector3(.78,.16,.78),"1a3444",true)
    part(self,Vector3(5,.52,0),Vector3(.11,.87,.11),"517184",true)
    head=Node3D.new()
    add_child(head)
    head.position=Vector3(5,.62,0)
    part(head,Vector3(0,.69,0),Vector3(.53,.92,.38),"923f30")
    part(head,Vector3(0,.69,.196),Vector3(.43,.68,.04),"ce5b37")
    for s in [-1,1]:
        part(head,Vector3(0,.69+s*.382,0),Vector3(.54,.062,.395),"202c38")
    bright=part(head,Vector3(0,.69,.22),Vector3(.247,.247,.022),"ffc674")
    part(head,Vector3(0,.69,.233),Vector3(.162,.162,.016),"93372c")
    var body=StaticBody3D.new()
    var shape=CollisionShape3D.new()
    shape.shape=BoxShape3D.new()
    shape.shape.size=Vector3(.53,.92,.38)
    body.add_child(shape)
    body.position=PAD
    add_child(body)

func reset():
    strikes=0
    blocks=0
    combo=0
    cue=.0
    streak=.0
    active=false
    lean=.0
    sway=.0

func facing(hero)->bool:
    var d=hero.position-CENTER
    return absf(d.x-5.)<.55 and d.z>.45 and d.z<1.27 and absf(d.y)<.27 and hero.forward(hero.heading).z<-.76

func touch(hands,a:Vector3,b:Vector3)->bool:
    if not facing(hands.hero):return false
    var center=CENTER+PAD+Vector3(0,0,.22)
    var point=Geometry3D.get_closest_point_to_segment(center,a,b)
    if absf(point.x-center.x)>.32 or absf(point.y-center.y)>.39 or absf(point.z-center.z)>.156:return false
    if not hands.world.life.clear_line(a,center,5):return false
    strikes+=1
    combo+=1
    streak=2.25
    sway-=2.26
    cue=.94
    hands.world.sound.at("bump",center,.21,.91)
    return true

func tick(hands,dt:float):
    sway+=(-68.*lean-7.9*sway)*dt
    lean+=sway*dt
    head.rotation.x=lean
    streak=maxf(.0,streak-dt)
    if streak<=.0:combo=0
    active=hands.eligible() and not hands.held and facing(hands.hero)
    if not active:
        cue=.0
        combo=0
    if cue>.0:
        cue=maxf(.0,cue-dt)
        if cue<=.0:
            if hands.guarding:
                blocks+=1
                streak=2.25
                hands.world.sound.emit("ding",.13,1.24)
            else:combo=0
    bright.albedo_color=Color("83e2d3" if cue>.0 else "ffc674")

func hint(hero)->String:
    if active:
        var task="按住 Y 格挡" if cue>.0 else "左键 / K  拳击"
        return "拳靶    %d 次      连击  %d      格挡  %d      "%[strikes,combo,blocks]+task
    var d=hero.position-CENTER
    if absf(d.y)<.36 and d.z>0. and d.z<2.8 and (absf(d.x)<1.7 or absf(d.x+4.)<1.7):
        return "面向墙沿站近，按空格双手抓住"
    return ""
