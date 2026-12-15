extends Node3D
## Walk-through interiors. Adjacent floor slabs, staircase collision, dressing
## and lighting are streamed from a local file. No level change at the door.
const Blocks=preload("res://scripts/blocks.gd")
const Interiors=preload("res://scripts/interiors.gd")
const People=preload("res://scripts/person.gd")
var world
var book
var houses=[]
var stream:FileAccess
var active={}
var cache={}
var floor_id=-1
var index=-1
var count:=0
var pos0=Vector3.INF
var time_left=0.
var locations={}
var current={}
var advance=0.
var doorlights=[]
var stage=""
var location_name=""
var hotkey=""
var activities=preload('res://scripts/activities.gd').new()
var stations=[]
var building_name=""
var transit=false
var rays=[]
var active_light_sources=[]
var visitors=[]
var new_activity=""
var visitor_clock=0.
var in_passage=false
var baseline=""
var roof=false

class Stream:
    var bytes:PackedByteArray
    var offset:int
    func _init(blob):bytes=blob
    func get_32()->int:
        var n=bytes.decode_u32(offset)
        offset+=4
        return n
    func get_buffer(n:int)->PackedByteArray:
        var part=bytes.slice(offset,offset+n)
        offset+=n
        return part

func setup(root):
    world=root
    book=world.interiors
    activities.world=world
    houses=root.metadata.get("houses",[])
    if not houses.size():return
    stream=FileAccess.open("res://world/wings.bin",FileAccess.READ)
    if not stream or stream.get_buffer(4).get_string_from_ascii()!="WW04":
        push_error("Cannot open streamed campus storeys")
        return
    for h in houses:
        h.xf=Transform3D(Basis(Vector3.UP,h.pose[3]),Blocks.position3(h.pose))
        h.inv=h.xf.affine_inverse()
        h.center=Vector3(h.fit[0],h.base,h.fit[1])
        h.span=Vector3(h.fit[2]*.5,h.step*h.count,h.fit[3]*.5)
        h.door=Vector3(h.entry[0],.159,h.entry[1])
        for x in h.lift[2]:
            x[0]=float(x[0])
        if h.has("foyer"):h.door=Blocks.position3(h.foyer)
        h.slab_positions=[]
        for k in int(h.count):
            h.slab_positions.append(h.pose[1]+h.step*k)
            count+=1
    print("Open campus | ",houses.size()," wings, ",count," floors")
    process_priority=52

func level_at(h:Dictionary,p:Vector3)->int:
    if h.has("foyer") and p.y<h.pose[1]-.59:return -1
    if p.y>=h.roof-.42:return int(h.count)
    return clampi(floori((p.y-h.pose[1]+.403)/h.step),0,int(h.count)-1)

func locate(p:Vector3)->int:
    for h in houses:
        if absf(p.x-h.center.x)>h.span.x or absf(p.z-h.center.z)>h.span.z or p.y>h.roof+3.3:continue
        if p.y<h.center.y-.39:
            if h.has("foyer") and h.door.distance_to(p)<4.1:return int(h.id)
            if h.use!="pool" or p.y< -4.:continue
        return int(h.id)
    return -1

func title_at(p:Vector3)->String:
    var i=locate(p)
    if i<0:return ""
    var h=houses[i]
    var k=level_at(h,p)
    return h.name+"  "+h.lift[2][k+int(h.first)][3]

func read_story(h,k:int):
    var spec=h.streams[k]
    stream.seek(int(spec[0]))
    var raw=stream.get_buffer(spec[1]).decompress(int(spec[2]),FileAccess.COMPRESSION_DEFLATE)
    if raw.size()!=int(spec[2]):
        push_error("Corrupt story in "+h.name)
        return null
    var copy=Stream.new(raw)
    var cfg=JSON.parse_string(copy.get_buffer(copy.get_32()).get_string_from_utf8())
    var container=Node3D.new()
    container.name="Wing_%d_%d"%[h.id,k]
    container.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
    container.transform=h.xf.translated(Vector3.UP*h.step*k)
    add_child(container)
    for i in copy.get_32():
        var mesh=MeshInstance3D.new()
        var mat=copy.get_32()
        mesh.mesh=Blocks.read_mesh(copy)
        mesh.material_override=world.atmosphere.materials[mat]
        if mat==2:mesh.layers=2
        if mat!=0:mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        container.add_child(mesh)
    Blocks.colliders(container,cfg)
    Blocks.signs(container,cfg,world.font)
    Interiors.props(container,cfg.get("decor",[]))
    var lamp_list=[]
    for s in cfg.get("reading_lights",[]):
        var at=container.transform*Blocks.position3(s)
        lamp_list.append([at.x,at.y,at.z,s[3],s[4],s[5]])
    var ramps=[]
    for s in cfg.get("ramps",[]):
        var at=container.transform*Blocks.position3(s)
        ramps.append([at.x,at.y,at.z,s[3],s[4],s[5],s[6]+h.pose[3]])
    var sit=[]
    for s in cfg.get("inside_seats",[]):
        var at=container.transform*Blocks.position3(s)
        sit.append([at.x,at.y,at.z,s[3]+h.pose[3]])
    var obj={"node":container,"id":int(h.id),"level":k,"lights":lamp_list,"ramps":ramps,"seats":sit,"point":Vector3.INF}
    if cfg.has("point"):obj.point=container.transform*Blocks.position3(cfg.point)
    return obj

func ensure(p:Vector3,force=false):
    if houses.is_empty() or not stream:return
    if not force and time_left>.0 and p.distance_squared_to(pos0)<9.:return
    time_left=.163
    pos0=p
    var desired={}
    var queued=[]
    for h in houses:
        var dx=maxf(0.,absf(p.x-h.center.x)-h.span.x)
        var dz=maxf(0.,absf(p.z-h.center.z)-h.span.z)
        if dx>26. or dz>26. or p.y>h.roof+9.6:continue
        var dis=dx*dx+dz*dz
        var portal=p.distance_squared_to(h.door)
        if dis>14.44 and portal>20.*20.:continue
        if p.y<h.base-1. and not h.has("foyer") and h.use!="pool":continue
        var lvl=level_at(h,p)
        var near=dis<9. or portal<75.
        # Include the floor below the player (return flights), and enough
        # ceiling to avoid pop-in when the camera climbs the last few risers.
        var lower=maxi(0,lvl-1)
        var upper=mini(int(h.count)-1,lvl+1 if near else maxi(lvl,0))
        if lvl<0:upper=0
        for j in range(lower,upper+1):
            var key=int(h.id)*32+j
            desired[key]=1
            if not active.has(key):queued.append([key,h,j])
    var changed=false
    for key in active.keys():
        if not desired.has(key):
            var deck=active[key]
            active.erase(key)
            deck.node.queue_free()
            changed=true
    for task in queued:
        var result=read_story(task[1],task[2])
        if result:
            active[task[0]]=result
            changed=true
    if changed:rebind()

func rebind():
    active_light_sources=[]
    var all_ramps=world.metadata.get("step_ramps",[]).duplicate()
    for deck in active.values():
        active_light_sources.append_array(deck.lights)
        all_ramps.append_array(deck.ramps)
    book.sources=world.metadata.get("reading_lights",[])+active_light_sources
    book.time_left=.0
    if world.player:world.player.steps.prepare(all_ramps)

func offer(mom,p:Vector3):
    var id=locate(p)
    if id<0:return
    var h=houses[id]
    var k=level_at(h,p)
    var label=k+int(h.first)
    var dest=h.lift[2][label]
    var d=Blocks.position3(dest).distance_to(p)
    if d<2.29 and absf(dest[1]-p.y)<1.3:
        mom.offer("lift","乘电梯   ·   "+h.name,[h.lift,label],-.12)
    var key=id*32+k
    if k<0 or k>=h.count or not active.has(key):return
    var deck=active[key]
    if deck.point.is_finite():
        var gap=deck.point.distance_to(p)
        if gap<1.73:mom.offer("hall",activities.label(h),[h,k],-.29+gap*.126)
    var close=1.61
    var best
    for seat in deck.seats:
        var dist=Blocks.position3(seat).distance_to(p)
        if dist<close:
            if seat_taken(seat):continue
            close=dist
            best=seat
    if best:mom.offer("sit","坐一会儿",best,.58+close*.69)

func _process(dt):
    if houses.is_empty():return
    time_left-=dt
    var live=world.player and world.screen=="play"
    var p=world.player.global_position if live else world.camera.global_position
    if world.preview or live:ensure(p)
    if not live:
        if world.preview:inhabit(p,dt)
        return
    inhabit(p,dt)
    var i=locate(p)
    var k=level_at(houses[i],p) if i>=0 else -1
    if i==index and k==floor_id:return
    floor_id=k
    index=i
    if world.atmosphere:
        var bounds=Vector4(0.,0.,-1.,-1.)
        if i>=0:
            var h=houses[i]
            if k>=0 and k<h.count:
                bounds=Vector4(h.center.x,h.center.z,h.span.x-.232,h.span.z-.232)
        world.atmosphere.materials[0].set_shader_parameter("room_xz",bounds)
        world.atmosphere.materials[0].set_shader_parameter("floor_top",houses[i].roof if i>=0 else -8.)
    if i<0:
        current={}
        location_name=""
        stage=""
        roof=false
        return
    current=houses[i]
    var data=world.journey.state
    var spec=current.lift[2][k+int(current.first)]
    roof=k==current.count
    stage=spec[3]
    location_name=spec[4]
    book.changed=3.86
    if k>=0 and not roof:
        if not data.houses.has(str(i)):
            data.houses[str(i)]=world.climate.day
            world.journey.pending_save=1.46
            if data.houses.size()>=10:world.journey.badge("ten")
            if data.houses.size()==houses.size():world.journey.badge("visitor")
        data.sections[str(i)+"_"+stage]=world.climate.day


func seat_taken(row:Array)->bool:
    var point=Blocks.position3(row)
    for who in visitors:
        if who.visible and who.position.distance_squared_to(point)<.256:return true
    return false

func inhabit(p:Vector3,dt:float):
    visitor_clock-=dt
    var t=world.atmosphere.clock
    if visitor_clock<=0. or p.distance_squared_to(last_check)>32.:
        last_check=p
        visitor_clock=.49
        var possible=[]
        var present={}
        if book.in_stacks(p) and p.y>.05 and p.y<31.:
            possible=book.seats.duplicate()
        for deck in active.values():
            if absf(deck.node.position.y-p.y)<4.86:
                possible.append_array(deck.seats)
        var chosen=[]
        var busy=(smoothstep(6.,8.,t)*(1.-smoothstep(21.4,23.6,t)))
        var held={}
        for v in visitors:
            if v.visible:held[v.position]=v
        var max_count=8 if world.preview else [4,7,10,14][world.furniture.quality]
        for seat in possible:
            var point=Blocks.position3(seat)
            if absf(point.y-p.y)>4.7:continue
            if absf(point.x-118.)<1.03 and point.z>=-34.35 and point.z<=-21.7 and point.y>=.12 and point.y<5.4:continue
            var dist=point.distance_squared_to(p)
            if dist>29.*29.:continue
            if world.player:
                if world.player.in_seat and dist<.44:continue
                if dist<.65 and not seat_taken(seat):continue
                if world.player.in_seat and world.player.seat_return.distance_squared_to(point)<.42:continue
            var seed_=absi(hash(str(snappedf(point.x,.1))+"."+str(snappedf(point.y,.1))+"."+str(snappedf(point.z,.1))))
            if seed_%100>=roundi(5.+busy*26.):continue
            var pk=Vector3i(roundi(point.x*2.),roundi(point.y*2.),roundi(point.z*2.))
            if present.has(pk):continue
            present[pk]=true
            chosen.append([dist,point,seat[3],seed_,dist*(.62 if held.has(point) else 1.)])
        chosen.sort_custom(func(a,b):return a[4]<b[4])
        chosen.resize(mini(chosen.size(),max_count))
        # A layout refresh must not swap identities between nearby chairs.
        var unused=visitors.duplicate()
        for c in chosen:
            if held.has(c[1]):unused.erase(held[c[1]])
        for c in chosen:
            var who=held.get(c[1])
            if not who and unused.is_empty():
                var i=visitors.size()
                var actor=People.new()
                add_child(actor)
                actor.wear(People.STYLES[(i*5+1)%People.STYLES.size()],1+(i*7)%33)
                actor.elapsed=4.63*i
                visitors.append(actor)
                who=actor
            if not who:who=unused.pop_back()
            who.visible=true
            var move=not who.position.is_equal_approx(c[1])
            if move:
                who.position=c[1]
                who.rotation.y=c[2]
                who.movement.clear()
                who.animate(.0,0.,"sit")
                who.reset_physics_interpolation()
            who.set_detail(0 if c[0]<49. else 1)
        for v in unused:v.visible=false
    for i in visitors.size():
        var v=visitors[i]
        if v.visible:
            v.head_yaw=.24*sin(v.elapsed*.572+i*2.05)*(.5+.5*cos(v.elapsed*.194))
            v.animate(dt,0.,"sit")
var last_check=Vector3.INF

