extends RefCounted
## A catalogue of fixed spots, grouped into map tiles. Only nearby pieces
## have a 3D view. A floor must be loaded before it can support an item.
const SPAN=32.
const SIGHT=35.
const REACH=2.28
const RESUPPLY=180.
const UP=Vector3.UP
const Shapes=preload("res://scripts/objects.gd")
var kit
var hero
var world
var by_tile={}
var catalogue={}
var live={}
var history={}
var nearest=[]
var elapsed=.0
var visit_day=0
var previous=Vector3.INF
var taken=0
var audit_count=0
var audit_failed=[]
var audit_levels=0

func tile(p:Vector3)->Vector2i:
    return Vector2i(floori(p.x/SPAN),floori(p.z/SPAN))

func setup(owner):
    kit=owner
    hero=kit.hero
    world=kit.world
    var data=JSON.parse_string(FileAccess.get_file_as_string("res://world/field_items.json"))
    for r in data:
        var pos=Vector3(r[1],r[2],r[3])
        var key=tile(pos)
        if not by_tile.has(key):by_tile[key]=[]
        var spot={"id":r[0],"at":pos,"kind":int(r[4]),"yaw":r[5],"level":int(r[6])}
        catalogue[spot.id]=spot
        by_tile[key].append(spot)

func clear():
    for pair in live.values():pair.node.queue_free()
    live.clear()
    nearest.clear()
    previous=Vector3.INF

func reset(saved):
    clear()
    history.clear()
    visit_day=world.climate.day
    taken=0
    if not saved is Dictionary:return
    for id in saved:
        if not catalogue.has(id):continue
        var h=saved[id]
        if not h is Array or h.size()!=4:continue
        if not h.all(func(v):return (v is float or v is int) and is_finite(v)):continue
        var slot=catalogue[id].kind
        history[id]=[clampi(int(h[0]),0,amount(slot,0)),clampi(int(h[1]),0,amount(slot,1)),
            clampf(h[2],.0,world.journey.state.seconds),clampi(int(h[3]),0,visit_day)]

func amount(slot:int,part:int)->int:
    if kit.throwable(slot):return 2 if part==0 else 1
    return kit.CAP[slot]*(2 if part==0 else 3)

func expired(h:Array)->bool:
    return world.climate.day>h[3] or world.journey.state.seconds>=h[2]+RESUPPLY

# Check the silhouette and both supports, independent of any moving car.
# Walkable exterior collision uses a common plane; the art has local grades.
func support(p:Vector3,inside:bool)->Vector3:
    var q=PhysicsRayQueryParameters3D.create(p+UP*.34,p-UP*.31,1,[hero.get_rid()])
    var hit=kit.get_world_3d().direct_space_state.intersect_ray(q)
    if hit.is_empty() or hit.normal.y<.98 or absf(hit.position.y-p.y)>.087:return Vector3.INF
    if hit.collider.name!="Solids":return Vector3.INF
    if not inside:
        if hero.water.basin(p)>0:return Vector3.INF
        var grade=world.nav.floor_height(p)
        if grade<.025:grade=.025
        p.y=grade
    return p

func placement(spot:Dictionary)->Array:
    var inside=spot.level>=0
    if inside and not world.wings.active.has(spot.level):return []
    var z=hero.forward(spot.yaw)
    var x=hero.right(spot.yaw)
    var width=.56 if kit.throwable(spot.kind) else .87
    var space=kit.get_world_3d().direct_space_state
    var probe=PhysicsShapeQueryParameters3D.new()
    var shape=BoxShape3D.new()
    shape.size=Vector3(width,.79,1.36)
    probe.shape=shape
    probe.collision_mask=1
    probe.exclude=[hero.get_rid()]
    for offset in [Vector3.ZERO,z,-z,x,-x,1.65*z,-1.65*z]:
        var at=spot.at+offset
        if not inside and not world.nav.valid(at):continue
        probe.transform=Transform3D(Basis(UP,spot.yaw),at+UP*.49)
        if not space.intersect_shape(probe,1).is_empty():continue
        var first=support(at-x*width*.204,inside)
        if not first.is_finite():continue
        var second=support(at+x*width*.283+z*.14,inside)
        if second.is_finite() and absf(first.y-second.y)<.028:
            if inside or (absf(world.nav.floor_height(first+z*.53)-first.y)<.034 and absf(world.nav.floor_height(first-z*.53)-first.y)<.034):
                return [first,second]
    return []

func model(parent:Node3D,slot:int,part:int,at:Vector3,yaw:float):
    var obj=Node3D.new()
    parent.add_child(obj)
    obj.global_position=at
    obj.rotation.y=yaw+part*.29
    if part==1 and not kit.throwable(slot):
        var pack=kit.Art.attach(obj,"refill")
        pack.set_instance_shader_parameter("accent",kit.Art.TINT[slot].srgb_to_linear())
        var tag=Label3D.new()
        tag.text=kit.LEGENDS[slot]
        tag.font=preload("res://art/fonts/BarlowCondensed-SemiBold.ttf")
        tag.font_size=52
        tag.outline_size=0
        tag.modulate=Color("142334")
        tag.pixel_size=.00073
        tag.rotation.x=-PI*.5
        tag.position=Vector3(.043,.09,0)
        tag.visibility_range_end=11.
        obj.add_child(tag)
        Shapes.drop_shadow(obj,.31,.234,.75).position.y=.003
    else:
        var body=kit.Art.weapon(obj,kit.IDS[slot])
        var bounds=body.get_aabb()
        for piece in body.get_children():
            if piece is MeshInstance3D and piece.visible:bounds=bounds.merge(piece.transform*piece.get_aabb())
        if not kit.throwable(slot):body.rotation.z=PI*.5
        var contact=body.transform*bounds
        var origin=-contact.get_center()
        origin.y=-contact.position.y+.002
        body.position=origin
        Shapes.drop_shadow(obj,contact.size.x*1.25+.055,contact.size.z*1.18+.046,.7).position.y=.003
    obj.reset_physics_interpolation()
    return obj

func materialize(spot:Dictionary):
    var kind=spot.kind
    var stock=history.get(spot.id,[amount(kind,0),amount(kind,1),.0,world.climate.day])
    if stock[0]+stock[1]<=0:return
    var places=placement(spot)
    if places.is_empty():return
    var node=Node3D.new()
    node.name="Supply_"+spot.id
    kit.add_child(node)
    var parts=[]
    for part in 2:
        if stock[part]<=0:continue
        var pack=not kit.throwable(kind) and (part==1 or stock[part]<amount(kind,0))
        var piece=model(node,kind,1 if pack else part,places[part],spot.yaw)
        parts.append({"at":places[part],"node":piece,"part":part,"id":spot.id,"slot":kind,"qty":stock[part],"pack":pack})
    live[spot.id]={"node":node,"parts":parts,"spot":spot}

func in_range(spot:Dictionary,p:Vector3)->bool:
    if spot.level>=0 and not world.wings.active.has(spot.level):return false
    if absf(spot.at.y-p.y)>3.1:return false
    return spot.at.distance_squared_to(p)<SIGHT*SIGHT

func stream(p:Vector3):
    previous=p
    for id in live.keys():
        var entry=live[id]
        if in_range(entry.spot,p):continue
        entry.node.queue_free()
        live.erase(id)
    for id in history.keys():
        if expired(history[id]) and (world.climate.day>history[id][3] or catalogue[id].at.distance_squared_to(p)>SIGHT*SIGHT):
            history.erase(id)
            if live.has(id):
                live[id].node.queue_free()
                live.erase(id)
    var c=tile(p)
    for u in range(-2,3):
        for v in range(-2,3):
            for spot in by_tile.get(c+Vector2i(u,v),[]):
                if not live.has(spot.id) and in_range(spot,p):materialize(spot)

func tick(dt:float):
    var p=hero.global_position
    elapsed-=dt
    if elapsed<=.0 or previous.distance_squared_to(p)>6.25 or world.climate.day!=visit_day:
        elapsed=.45
        visit_day=world.climate.day
        stream(p)
    nearest=close_pieces()

func reachable(piece:Dictionary)->bool:
    var p=hero.global_position
    return piece.qty>0 and p.distance_squared_to(piece.at)<REACH*REACH and absf(p.y-piece.at.y)<.67 and world.life.clear_line(p+UP*1.04,piece.at+UP*.17,5)

func can_collect()->bool:
    return world.journey.active and hero.active and world.screen=="play" and hero.is_on_floor() and world.hands.eligible() and not world.life.down and not world.life.response.target and not world.tour.active and world.hands.action=="" and not world.hands.selected_item

func close_pieces()->Array:
    var pieces=[]
    if not can_collect():return pieces
    var p=hero.global_position
    for group in live.values():
        if group.spot.at.distance_squared_to(p)>22.:continue
        for piece in group.parts:
            if reachable(piece):pieces.append(piece)
    pieces.sort_custom(func(a,b):return p.distance_squared_to(a.at)<p.distance_squared_to(b.at))
    return pieces

func label(piece:Dictionary)->String:
    if piece.pack:return kit.MAG_LABEL[piece.slot]
    return kit.TITLES[piece.slot].replace("  ·  ","")

func units(piece:Dictionary)->String:
    if kit.throwable(piece.slot):return "× %d"%piece.qty
    return ("%d 发" if piece.pack else "含 %d 发")%piece.qty

func can_fit(piece:Dictionary)->bool:
    return (not piece.pack and not kit.acquired[piece.slot]) or kit.available(piece.slot)<kit.capacity(piece.slot)

func offer(scene):
    var near=close_pieces()
    for piece in near:
        if can_fit(piece):
            scene.offer("loose","拾取   ·   "+label(piece),piece,.33)
            return
    if near and scene.secondary=="":scene.secondary="该类补给已满"

func collect(pieces:Array):
    if not can_collect():return
    var first=-1
    var total=0
    var summary=[]
    for piece in pieces:
        if not reachable(piece) or not can_fit(piece):continue
        var slot=piece.slot
        var fresh=not kit.acquired[slot]
        var title=label(piece)
        var count=kit.grant(slot,piece.qty,not piece.pack)
        if count<=0:continue
        if fresh and kit.acquired[slot] and first<0:first=slot
        var h=history.get(piece.id,[amount(slot,0),amount(slot,1),0,0])
        piece.qty-=count
        h[piece.part]=piece.qty
        h[2]=world.journey.state.seconds
        h[3]=world.climate.day
        history[piece.id]=h
        if piece.qty<=0:piece.node.hide()
        elif not piece.pack and not kit.throwable(slot):
            # Once the gun is in the bag, only the unclaimed rounds remain.
            piece.pack=true
            var entry=live[piece.id]
            piece.node.queue_free()
            piece.node=model(entry.node,slot,1,piece.at,entry.spot.yaw)
        if not kit.throwable(slot) and not fresh:title=kit.MAG_LABEL[slot]
        summary.append(title+(" +%d"%count if kit.throwable(slot) else " +%d 发"%count))
        taken+=1
        total+=count
    if total==0:
        world.announce("携带量已满，物资保留在原地")
        return
    if first>=0 and kit.active<0 and kit.eligible():kit.equip(first)
    world.sound.emit("mail",.16,1.23)
    var caption="   ·   ".join(summary) if summary.size()<=2 else "已拾取 %d 件附近物资"%summary.size()
    world.announce(caption+"     /     O   背包")
    nearest=close_pieces()

func inspect()->Dictionary:
    var head=nearest[0] if nearest else null
    return {"loose_near":nearest.size(),"loot_taken":taken,"loot_sites":catalogue.size(),"loot_saved":history.size(),
        "loot_first":head.slot+5 if head else 0,"loot_left":head.qty if head else 0,
        "loot_id":head.id if head else "","loot_part":head.part if head else -1,"loot_pack":head.pack if head else false,
        "loot_tested":audit_count,"loot_errors":audit_failed.size(),"loot_floors":audit_levels}
