extends Node3D
## Every recurring object shares a single mesh. Light pools have no per-source
## shadow maps. The nearest visible lamps use a recycled set of omni lights.
const Shapes=preload("res://scripts/objects.gd")
const Blocks=preload("res://scripts/blocks.gd")
const Fixture=preload("res://scripts/street_fixture.gd")
var loose=[]
var fixtures=[]
var repaired:=0
var contacts:=0
var matched:=0
var reported:=0
var last_hit
var assigned:=0
var last_impact:=.0

# The archive contains both the placed prop and a coarse static hit box.
# Positions in the prop stream are rounded to millimetres.
func match_colliders(data)->Dictionary:
    var removed={}
    var sites={}
    for r in data.props:
        if r[0] in Fixture.TYPES and r[0]!="bollard":
            sites[Vector2i(roundi(r[1]*1000.),roundi(r[3]*1000.))]=r[0]
    for i in data.hit.size():
        var r=data.hit[i]
        var key=Vector2i(roundi(r[0]*1000.),roundi(r[2]*1000.))
        var bins=r[3] in [1.17,1.2] and r[4] in [1.16,1.13] and r[5] in [.58,.61]
        var pole=r[3]==.25 and r[5]==.25 and r[4] in [4.02,7.31,7.93]
        if not (bins or pole):continue
        var match_key=key
        if not sites.has(key):
            # Float round-off can put the two sources either side of a grid line.
            for nearby in sites:
                if nearby.distance_squared_to(key)<=25:
                    match_key=nearby
                    break
        if sites.has(match_key) and (sites[match_key]=="bins")==bins:
            removed[i]=true
            sites.erase(match_key)
    matched=removed.size()
    if not sites.is_empty():push_error("Missing fixture colliders: "+str(sites.size()))
    return removed
var root
var positions=[]
var pool=[]
var remembered:=Vector3.INF
var power:=-1.0
var quality:=2
var last_quality=-1

func populate(world):
    root=world
    var sets={}
    var circuits={}
    for r in root.metadata.road_lamps:
        var item=[Blocks.position3(r),int(r[3]),null]
        positions.append(item)
        circuits[Vector2i(roundi(r[0]*100.),roundi(r[2]*100.))]=item
    for r in root.metadata.props:
        var id=r[0]
        var xf=Transform3D(Basis(Vector3.UP,r[4]).scaled(Vector3.ONE*r[5]),Vector3(r[1],r[2],r[3]))
        if id in Fixture.TYPES:
            var rig=Fixture.new()
            rig.setup(id,xf)
            add_child(rig)
            fixtures.append(rig)
            if id!="bins":
                var lamp=xf.origin+xf.basis.z*(1.9 if id=="avenue" else .0)
                var key2=Vector2i(roundi(lamp.x*100.),roundi(lamp.z*100.))
                var pair=circuits.get(key2)
                if not pair:
                    for k in circuits:
                        if k.distance_squared_to(key2)<=2:
                            pair=circuits[k]
                            break
                if pair:
                    pair[2]=rig
                    assigned+=1
                elif id=="bollard":positions.append([lamp+Vector3.UP*.78,3,rig])
            continue
        var key=id+"_"+str(floori(r[1]/135.0))+"_"+str(floori(r[3]/135.0))
        if not sets.has(key):sets[key]=[id,[]]
        sets[key][1].append(xf)
    for val in sets.values():
        var n=MultiMeshInstance3D.new()
        var b=MultiMesh.new()
        b.transform_format=MultiMesh.TRANSFORM_3D
        b.mesh=Shapes.get_model(val[0])
        b.instance_count=val[1].size()
        for i in b.instance_count:b.set_instance_transform(i,val[1][i])
        n.multimesh=b
        n.name=val[0]
        n.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
        var dim=val[0] in ["round_cover","grate","tirestop"]
        if dim:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        n.visibility_range_end=141 if dim else (620 if val[0] in ["avenue","bouquet"] else 229)
        n.visibility_range_end_margin=12
        add_child(n)
    if assigned!=root.metadata.road_lamps.size():push_error("Missing electrical connections")
    for i in 112:
        var light=OmniLight3D.new()
        light.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
        light.visible=false
        light.omni_attenuation=1.37
        add_child(light)
        pool.append(light)
    process_priority=52

func _process(_dt):
    var eye=root.camera.global_position
    var d=root.atmosphere.darkness
    if d<=.014:
        if power>.014:
            for lamp in pool:lamp.visible=false
        power=d
        return
    if last_quality!=quality or power<=.014 or eye.distance_squared_to(remembered)>20.:
        remembered=eye
        last_quality=quality
        var r2:float=pow([68.,104.,141.,188.][quality]+maxf(0.,eye.y)*1.2,2.)
        var ranked=[]
        for pair in positions:
            if pair[2] and pair[2].damaged:continue
            var dist=eye.distance_squared_to(pair[0])
            if dist<r2:ranked.append([dist,pair[0],pair[1],pair[2]])
        ranked.sort_custom(func(a,b):return a[0]<b[0])
        var max_count=[18,44,78,112][quality]
        for i in pool.size():
            var lamp=pool[i]
            lamp.visible=i<ranked.size() and i<max_count
            if not lamp.visible:continue
            var style=ranked[i][2]
            lamp.set_meta("fixture",ranked[i][3])
            lamp.position=ranked[i][1]
            lamp.light_color=Color(["ffd797","ffdea8","ffedcb","ffc979"][style])
            lamp.omni_range=[9.5,21.6,20.2,3.45][style]
            lamp.set_meta("level",[1.3,3.6,3.39,.8][style])
        power=-1.
    if absf(power-d)>.005:
        power=d
        for lamp in pool:
            if lamp.visible:lamp.light_energy=d*lamp.get_meta("level",1.)


func contact(body,velocity:Vector3,normal:Vector3,point:Vector3)->bool:
    if not body is Fixture:return false
    var player=root.player
    if player.mode==3 or body.cooldown>.0:return true
    var relative=velocity-body.linear_velocity
    var speed=maxf(.0,-relative.dot(normal))
    var kg=73. if player.mode==0 else (104. if player.mode==1 else (5100. if player.vehicle.is_bus else 1660.))
    if player.mode==0 and (body.kind!="bins" or speed<1.64):return true
    var first=not body.damaged
    var released=body.strike(speed,kg,-normal,point)
    if released and first:register_hit(body,point,speed)
    if player.mode in [1,2] and speed>2.01 and root.life.car_interval<=.0:
        var factor=(.17 if body.kind=="bins" else (.37 if body.kind=="bollard" else .83)) if released else 1.
        if not first:factor=.19
        var retained=.18
        if released:
            var absorbed=body.TYPES[body.kind][3] if first else .0
            retained=sqrt(maxf(.0,1.-2.*absorbed/(kg*speed*speed)))*kg/(kg+body.mass)
        root.life.impact_vehicle(speed,factor,retained)
        if not root.course.running:player.vehicle.dent(point,normal,speed*sqrt(factor))
    return true

func blast(rig,point:Vector3,n:Vector3,strength:float):
    var first=not rig.damaged
    var speed=11.*strength
    if rig.strike(speed,890.,n,point) and first:register_hit(rig,point,speed)

func register_hit(body,point:Vector3,speed:float):
    loose.append(body)
    last_hit=body
    contacts+=1
    last_impact=speed
    last_quality=-1
    if body.kind!="bins":
        root.sound.at("shut",point,.41,.66,59.)
        root.caption("灯杆供电已切断   ·   步行靠近可报修")
        root.life.incident(1,"损坏路灯")
    else:
        root.sound.at("bump",point,.21,1.43,29.)
        if speed>3.8:root.caption("注意路面障碍   ·   停稳后可步行报修")
    for p in root.people.live:
        if p.actor and not p.down and p.type!="bike" and p.actor.position.distance_squared_to(point)<58.:
            p.look_here=point
            p.witness=1.63
            p.greeting=.0

func offer(scene,pos:Vector3):
    if root.hands.busy():return
    for rig in loose:
        var dist=minf(pos.distance_to(rig.closest(pos)),pos.distance_to(rig.home.origin))
        if dist>2.94:continue
        if rig.reported:
            if scene.secondary=="":scene.secondary="养护已受理   ·   请让出施工范围"
        else:
            scene.offer("maintenance","通知养护人员清障" if rig.kind=="bins" else "报修路灯，放置警示灯",rig,dist*.22-.86)

func report(rig):
    if not rig in loose or rig.reported:return
    root.player.perform("phone",1.72,rig.home.origin)
    rig.request_service()
    reported+=1
    root.sound.emit("click",.19,1.3)
    root.announce("养护站已收到位置   ·   请离开现场 12 米，留出作业空间")

func pause_motion(value:bool):
    for rig in loose:rig.pause_motion(value)

func reset():
    for rig in loose:rig.restore()
    loose.clear()
    last_hit=null
    last_quality=-1
    last_impact=.0
    repaired=0
    contacts=0
    reported=0

# Samples of the transformed shaft (including its overhang) are projected onto
# the driver's lane. A sideways pole and a pole pointing down the road differ.
func clearance(pos:Vector3,heading:Vector3,front:float,width:float)->float:
    var safe=INF
    for rig in loose:
        if pos.distance_squared_to(rig.global_position)>900.:continue
        for i in ceili(rig.height/.36)+1:
            var at=rig.global_transform*Vector3(0,minf(i*.36,rig.height),0)
            var diff=at-pos
            if diff.y>2.45 or diff.y<-.62:continue
            var radius=.65 if rig.kind=="bins" else rig.half_width
            if rig.kind=="bouquet" and i*.36>6.9:radius=1.24
            var ahead=diff.dot(heading)
            if ahead<-.12 or absf(diff.cross(heading).y)>width+radius:continue
            safe=minf(safe,maxf(.0,ahead-front-radius-.32))
    return safe

func detour(pos:Vector3,f:Vector3,side:Vector3)->float:
    for s in [-1.,1.]:
        var path=pos+side*s*1.24
        if root.nav.valid(path) and clearance(path,f,.5,.42)>3.2:return s*1.24
    return .0

func _physics_process(dt):
    if not root or not root.player or root.frozen or not root.journey.active:return
    for i in range(loose.size()-1,-1,-1):
        var rig=loose[i]
        rig.age+=dt
        rig.cooldown=maxf(.0,rig.cooldown-dt)
        var tail=rig.global_transform*Vector3.UP*rig.height
        if not rig.sounded and rig.age>.22 and (rig.global_basis.y.y<.18 or rig.sleeping):
            rig.sounded=true
            root.sound.at("bump",tail,.25,.71 if rig.kind!="bins" else 1.18,46.)
        if rig.reported:
            rig.countdown-=dt
            rig.bulb.light_energy=1.9 if fmod(rig.age,.88)<.32 else .06
        if rig.position.y> -16.:
            if not rig.reported or rig.countdown>.0:continue
            var here=root.player.global_position
            if minf(here.distance_to(rig.home.origin),here.distance_to(rig.closest(here)))<12.:continue
        if not rig.clear_site():continue
        loose.remove_at(i)
        root.armory.fx.remove_marks(rig)
        rig.restore()
        repaired+=1
        last_quality=-1
        root.announce("养护站   ·   路面已经清理完毕" if rig.kind=="bins" else "养护站   ·   灯杆已更换，供电恢复")

func inspect()->Dictionary:
    var rig=last_hit
    var live=false
    if rig:
        for lamp in pool:
            if lamp.visible and lamp.get_meta("fixture",null)==rig:live=true
    return {"fixtures":fixtures.size(),"replaced":matched,"wired":assigned,"loose":loose.size(),
        "reported":reported,"fixed":repaired,"fixture_hits":contacts,"fixture_speed":last_impact,
        "fixture":rig.kind if rig else "","incline":rig.global_basis.y.y if rig else 1.,
        "drift":rig.position.distance_to(rig.home.origin) if rig else .0,
        "lamp_lit":live,"beacon":rig!=null and rig.reported,
        "fixture_pos":[rig.position.x,rig.position.y,rig.position.z] if rig else [],
        "fixture_rest":rig.sleeping if rig else false,
        "fixture_off":rig!=null and rig.kind!="bins" and rig.shell.get_instance_shader_parameter("line_power")==.0}
