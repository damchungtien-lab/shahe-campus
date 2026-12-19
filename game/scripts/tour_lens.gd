extends RefCounted
## Live postcard views. All shot coordinates are in world metres. They leave
## the vehicle, weather, visitors and sky on the same running simulation.
const SHOTS={
    "图书馆":[Vector3(112.1,1.935,-1.6),Vector3(116.6,2.31,-3.63),Vector3(118.,8.74,-35.),63.,59.],
    "东门":[Vector3(505.,2.1,27.7),Vector3(502.,2.55,33.2),Vector3(482.,3.3,36.),46.,44.],
    "航空展坪":[Vector3(366.94,1.18,92.31),Vector3(374.24,1.49,91.21),Vector3(395.,4.69,79.2),48.,50.],
    "咏曼剧场":[Vector3(266.13,2.31,295.7),Vector3(269.81,2.16,296.53),Vector3(272.,2.27,282.62),45.,41.],
    "世纪之钟":[Vector3(8.74,1.18,282.1),Vector3(5.23,1.48,274.64),Vector3(6.94,3.37,253.4),30.6,35.],
    "西区实验楼":[Vector3(-181.,12.3,76.5),Vector3(-192.,14.6,72.4),Vector3(-235.,11.39,8.),51.,48.],
    "天空之镜":[Vector3(-4.6,1.45,39.4),Vector3(1.12,1.62,34.28),Vector3(0.,8.3,-132.),49.,47.],
    "学生公寓":[Vector3(219.,12.26,-111.7),Vector3(224.,15.66,-108.5),Vector3(263.,7.,-146.),46.,43.],
    "东区食堂":[Vector3(429.6,1.99,-120.2),Vector3(430.46,1.51,-122.3),Vector3(439.,3.6,-130.),57.,53.],
    "草地上的机翼":[Vector3(387.8,6.98,58.4),Vector3(393.,5.23,60.74),Vector3(394.,3.87,82.3),50.,47.]}

var running=false
var declined=false
var shot=[]
var scene=""
var seen=0
var began=.0
var last_frame=.0

func prepare(location:String):
    scene=location
    shot=SHOTS.get(location,[])
    running=false
    declined=false

func leave():
    running=false
    declined=true

func watch(t:float):
    if shot.is_empty():return
    running=true
    declined=false
    began=t
    last_frame=.0
    seen+=1

func update(cam:Camera3D,elapsed:float,motion:bool):
    var u=clampf((elapsed-began)/5.52,.0,1.) if motion else .46
    var s=lerpf(u,smoothstep(.0,1.,u),.52)
    var pos:Vector3=shot[0].lerp(shot[1],s)
    cam.global_position=pos
    cam.look_at(shot[2],Vector3.UP)
    cam.fov=lerpf(shot[3],shot[4],s)
    if last_frame==.0:cam.reset_physics_interpolation()
    last_frame=elapsed

