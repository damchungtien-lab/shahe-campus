extends Node3D
## Architecture shared by the library, the lifts and other campus interiors.
## Mesh instances group by floor and by bay. Detail never loads twice.
const Shapes=preload("res://scripts/objects.gd")
const Blocks=preload("res://scripts/blocks.gd")
var world
var exhibit=[]
var seats=[]
var stories=[]
var lift_data=[]
var lift_now=[]
var deck=-1
var lamps=[]
var sources=[]
var occupied={}
var latest=Vector3.INF
var time_left:=.0
var area=""
var inside=false
var room_name=""
var last_region=""
var selected_building=-1
var changed:=.0

func prepare(root):
    world=root
    var data=world.metadata
    stories=data.get("lib_levels",[])
    lift_data=data.get("lifts",[])
    exhibit=data.get("features",[])
    seats=data.get("inside_seats",[])
    sources=data.get("reading_lights",[])
    props(self,data.get("decor",[]))
    for i in 24:
        var lamp=OmniLight3D.new()
        lamp.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
        lamp.omni_attenuation=1.11
        lamp.hide()
        add_child(lamp)
        lamps.append(lamp)
    process_priority=60

static func props(parent,rows):
    var buckets={}
    for row in rows:
        var x=Vector3(row[1],row[2],row[3])
        var k=row[0]+"_%d_%d_%d"%[floori(x.x/24.),floori(x.y*.36),floori(x.z/24.)]
        if not buckets.has(k):buckets[k]=[row[0],row[6],[]]
        var a=Basis(Vector3.UP,row[4]).scaled(Vector3.ONE*row[5])
        buckets[k][2].append(Transform3D(a,x))
    for values in buckets.values():
        var n=MultiMeshInstance3D.new()
        var batch=MultiMesh.new()
        batch.transform_format=MultiMesh.TRANSFORM_3D
        batch.mesh=Shapes.get_model(values[0])
        batch.instance_count=values[2].size()
        for i in batch.instance_count:batch.set_instance_transform(i,values[2][i])
        n.multimesh=batch
        n.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
        n.name=values[0]
        n.visibility_range_end=values[1]
        n.visibility_range_end_margin=3.
        n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        parent.add_child(n)

func in_stacks(pos:Vector3)->bool:
    return absf(pos.x-118.)<34.9 and absf(pos.z+18.)<51.2 and pos.y<31.37 and pos.y> -10.6

func level(pos:Vector3)->int:
    if not in_stacks(pos):return -1
    for k in range(stories.size()-1,-1,-1):
        if pos.y>=stories[k][0]-.46:return k
    return 0

func title_at(pos:Vector3)->String:
    var k=level(pos)
    if k<0:return ""
    return "图书馆   "+stories[k][1]

func offer(mom,p:Vector3):
    if not in_stacks(p):
        world.wings.offer(mom,p)
        return
    for spec in lift_data:
        for k in spec[2].size():
            var a=spec[2][k]
            var d=Blocks.position3(a).distance_to(p)
            if d<3.27 and absf(a[1]-p.y)<1.29:mom.offer("lift","乘电梯   ·   "+spec[0],[spec,k],-.08)
    for loc in exhibit:
        var d=Blocks.position3(loc).distance_to(p)
        if d<3.15:mom.offer("exhibit","阅读   ·   "+loc[4],loc,d*.39)
    var closest=1.78
    var best
    for spot in seats:
        if absf(p.y-spot[1])>1.26:continue
        var d=p.distance_to(Blocks.position3(spot))
        if d<closest:
            if world.wings.seat_taken(spot):continue
            closest=d
            best=spot
    if best:
        var on_steps=absf(best[0]-118.)<5.52 and best[2]<-21.69 and best[2]>-34.36 and best[1]<5.5 and best[1]>=.12
        mom.offer("sit","坐看圆庭" if on_steps else "入座阅读",best,.58+closest*.69)

func invoke(id:String,candidate):
    match id:
        "lift":
            lift_now=candidate[0]
            deck=int(candidate[1])
            world.open_page("lift")
            world.ui.selection=deck
            world.sound.emit("ding",.18,1.27)
        "exhibit":
            world.moments.display(candidate[4],title_at(world.player.position),candidate[5],[["继续参观","bye"]])

func choose(k:int):
    if lift_now.is_empty():return
    var row=lift_now[2][k]
    world.resume_play()
    if k!=deck:
        var to=Blocks.position3(row)
        world.player.teleport(to,lift_now[1])
        world.journey.last_position=to
        world.journey.refresh_place()
        world.journey.pending_save=1.56
        world.fading=.68
        world.sound.emit("ding",.158,.94)
        world.announce(lift_now[0]+"    "+row[3]+"   ·   "+row[4])

func lighting(eye:Vector3):
    var visible_lights=[]
    for row in sources:
        var distance=Blocks.position3(row).distance_squared_to(eye)
        if distance<42.*42.:
            var affinity=absf(eye.y-row[1])
            visible_lights.append([distance+maxf(.0,affinity-2.95)*122.,row])
    visible_lights.sort_custom(func(a,b):return a[0]<b[0])
    var max_lights=mini(visible_lights.size(),[8,12,17,24][world.furniture.quality])
    for k in lamps.size():
        var light=lamps[k]
        light.visible=k<max_lights
        if light.visible:
            var row=visible_lights[k][1]
            light.position=Blocks.position3(row)
            light.light_color=Color(row[5])
            light.omni_range=row[3]
            light.light_energy=row[4]

func _process(dt):
    var p=world.camera.global_position
    time_left-=dt
    if time_left<=0. or p.distance_squared_to(latest)>6.25:
        lighting(p)
        latest=p
        time_left=.47
    if world.preview or not world.player or world.screen!="play":return
    var pos=world.player.global_position
    var k=level(pos)
    if k>=0:
        room_name=stories[k][2]
        area=stories[k][1]
        if room_name!=last_region:
            changed=3.4
            last_region=room_name
            var data=world.journey.state
            data.sections["lib_"+area]=world.climate.day
            if data.sections.has("lib_6F") and data.sections.has("lib_B2"):world.journey.badge("archive")
    else:
        room_name=world.wings.location_name
        area=world.wings.stage
        last_region=""
    changed=maxf(.0,changed-dt)

