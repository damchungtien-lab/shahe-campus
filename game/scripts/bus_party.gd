extends Node3D
## Four passengers board through real sliding door openings. Paths use chassis
## space, so feet, the aisle and seated poses keep their alignment on a slope.
const Person=preload("res://scripts/person.gd")
const SEATS=[
    Vector3(.631,.411,.979),Vector3(-.631,.411,.979),
    Vector3(.631,.411,-1.895),Vector3(-.631,.411,-1.895)]
const SPACING=1.61
const LENGTH=3.01
const TIME=5.66
var actors=[]
var traces=[]
var seated=0
var leaving=false
var motion=.0
var active=false
var hidden=-1
var flick=.0
var bus
var guest_wardrobe=["an","lu","cheng","you"]

func setup(parent,shown:=true):
    parent.add_child(self)
    bus=parent
    for i in 4:
        var visitor=Person.new()
        add_child(visitor)
        visitor.wear(guest_wardrobe[i],(i*7+4)%28)
        visitor.head_yaw=-.19+float(i)*.15
        visitor.set_detail(0)
        actors.append(visitor)
        var z=2.1 if i<2 else -1.05
        var seat=SEATS[i]
        var at=Vector3(-2.01,.04,z-.04+(i%2)*.876)
        if i>=2:at.z=z+.04-(i%2)*.876
        traces.append([at,Vector3(-1.646,.043,z),Vector3(-1.368,.225,z),
            Vector3(-.926,.51,z),Vector3(.0,.526,z),
            Vector3(.0,.526,seat.z+.193),seat+Vector3(.0,.113,.137),seat])
        visitor.position=at if shown else seat
        visitor.animate(.01,0.,"walk" if shown else "sit")
        visitor.reset_physics_interpolation()
    active=shown
    seated=0 if shown else 4

func begin_exit():
    leaving=true
    active=true
    motion=.0
    hidden=-1

func set_view(index:int):
    hidden=index
    for i in actors.size():actors[i].visible=i!=hidden

func point(path:Array,x:float)->Vector3:
    var marks=[.0,.37,.626,.943,1.485,2.166,2.611,LENGTH]
    if x<=.0:return path[0]
    if x>=LENGTH:return path[-1]
    for n in marks.size()-1:
        if x<=marks[n+1]:
            var u=(x-marks[n])/(marks[n+1]-marks[n])
            if n==6:u=smoothstep(.0,1.,u)
            return path[n].lerp(path[n+1],u)
    return path[-1]

func tick(dt:float,steering:float,braking:float,watching:float):
    motion+=dt
    flick+=dt
    seated=0
    for i in actors.size():
        var body=actors[i]
        var id=(1-i%2) if leaving else i%2
        var t=motion-.751-SPACING*id
        if leaving:t=LENGTH-t
        var old=body.position
        var target=point(traces[i],t)
        var velocity=(target-old)/maxf(.0001,dt)
        var walk=Vector2(velocity.x,velocity.z).length()
        var sits=t>2.654 or not active
        if not active:
            target=SEATS[i]
            walk=.0
        if sits:
            seated+=1
            body.rotation.y=rotate_toward(body.rotation.y,.0,dt*7.4)
            var shifting=sin(flick*.73+.53*i)
            body.head_yaw=lerpf(body.head_yaw,clampf(watching+shifting*.17,-.88,.88),1.-exp(-dt*3.55))
            body.rotation.z=lerpf(body.rotation.z,clampf(steering*.21,-.049,.049),1.-exp(-dt*4.6))
            body.rotation.x=lerpf(body.rotation.x,clampf(braking*.006,-.02,.067),1.-exp(-dt*4.1))
            body.animate(dt,.0,"sit")
        else:
            var yaw=PI*.5 if not leaving else -PI*.5
            if walk>.3:yaw=atan2(velocity.x,velocity.z)
            if t>2.32:yaw=.0
            body.rotation.y=rotate_toward(body.rotation.y,yaw,dt*9.)
            body.head_yaw=0.
            body.animate(dt,walk,"walk")
            # Lower the head just below the door edge, then ease onto the seat.
            if t>.6 and t<1.62:target.y-=.037*sin(PI*(t-.6)/1.02)
        body.position=target
        body.visible=(i!=hidden)
    if active and motion>=TIME and not leaving:
        active=false
        seated=4

