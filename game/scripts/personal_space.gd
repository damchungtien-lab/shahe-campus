extends RefCounted
## Near-field contact pass after route following and the player's movement.
## Sliding contacts are independent of damage cooldowns. They also work for
## seated figures, sleeping pets, and people who have just stopped moving.
var world
var hero
var space:PhysicsDirectSpaceState3D
var body=CapsuleShape3D.new()
var query=PhysicsShapeQueryParameters3D.new()
var people=[]
var occupied=[]
var occupied_pairs=[]
var pairs=[]
var human_contacts:=0
var seat_contacts:=0
var pet_contacts:=0
var pair_contacts:=0
var max_penetration:=0.
var nearest:=99.
var nearest_cat:=99.
var nearest_seat:=99.
var last_origin:=Vector3.INF
var testing=false
const UP=Vector3.UP
const RANGE2=24.*24.

func setup(root):
    world=root
    hero=world.player
    testing=world.testing
    body.height=1.31
    body.radius=.264
    query.shape=body
    query.collision_mask=5
    query.exclude=[hero.get_rid()]

func clear_stats():
    max_penetration=.0
    nearest=99.
    nearest_cat=99.
    nearest_seat=99.

func can_move(p:Vector3)->bool:
    if not space:space=hero.get_world_3d().direct_space_state
    query.transform=Transform3D(Basis.IDENTITY,p+UP*.937)
    return space.intersect_shape(query,1).is_empty()

func same_floor(a:Vector3,b:Vector3,high:=1.59)->bool:
    return a.y-b.y<high and a.y-b.y> -1.57

func xy(p:Vector3)->Vector3:
    return Vector3(p.x,.0,p.z)

func displace(person,delta:Vector3)->Vector3:
    var at=person.actor.position
    if delta.length_squared()<.0000001 or person.type=="sit":return Vector3.ZERO
    var shift=delta
    # When a shoulder brushes a pillar, try the tangent instead of shoving
    # the resident into it. The next route update retains this correction.
    if not can_move(at+shift):
        if absf(shift.x)>.001 and can_move(at+Vector3(shift.x,0,0)):shift.z=.0
        elif absf(shift.z)>.001 and can_move(at+Vector3(0,0,shift.z)):shift.x=.0
        else:return Vector3.ZERO
    person.offset_hit+=shift
    person.actor.position+=shift
    person.avoid_time=.204
    return shift

func collect():
    people.clear()
    occupied.clear()
    occupied_pairs.clear()
    pairs.clear()
    var origin=hero.global_position
    for p in world.people.live:
        if p.claimed or not p.actor or not p.actor.visible:continue
        var pos=p.actor.position
        if pos.distance_squared_to(origin)>RANGE2:continue
        if p.type=="sit":
            occupied.append(p.actor)
            continue
        for other in people:
            if other.actor.position.distance_squared_to(pos)<3.98:pairs.append([other,p])
        people.append(p)
    for seated in world.wings.visitors:
        if seated.visible and seated.global_position.distance_squared_to(origin)<72.:occupied.append(seated)
    for seat in occupied:
        for p in people:
            if seat.global_position.distance_squared_to(p.actor.position)<3.42:occupied_pairs.append([p,seat])

func solve_pair(a,b):
    var p=xy(a.actor.position-b.actor.position)
    if a.down:p+=a.down.closest_offset(-p)
    if b.down:p-=b.down.closest_offset(p)
    var radius=.712 if a.bike or b.bike else .638
    if p.length_squared()>=radius*radius or not same_floor(a.actor.position,b.actor.position):return
    if not world.life.clear_line(a.actor.position+UP,b.actor.position+UP,5):return
    var length=p.length()
    var n=p/length if length>.0001 else Vector3.RIGHT.rotated(UP,a.index*.724)
    var correction=n*(radius-length+.001)
    var share=.5
    if not a.route and b.route:share=.08
    if not b.route and a.route:share=.92
    if a.down:share=.0
    if b.down:share=1.
    var first=displace(a,share*correction)
    var second=displace(b,first-correction)
    var residual=correction-first+second
    if residual.length_squared()>.00001:displace(a,residual)
    pair_contacts+=1

func push_player(delta:Vector3):
    if delta.length_squared()<.00000002:return
    var wall=hero.move_and_collide(delta,false,.0005)
    if wall:
        var leftover=wall.get_remainder().slide(wall.get_normal())
        if leftover.dot(delta)>.0000001:hero.move_and_collide(leftover,false,.0005)
    var n=delta.normalized()
    if hero.velocity.dot(n)<.0:hero.velocity=hero.velocity.slide(n)

func against_player(p):
    var here=p.actor.position
    var pos=hero.global_position
    if not same_floor(pos,here):return
    var d=xy(here-pos)
    if d.length_squared()>5.48:return
    if p.down:d+=p.down.closest_offset(-d)
    if world.life.down:d-=world.life.down.closest_offset(d)
    # Bikes use a short capsule in plan, not a point directly under the seat.
    if p.bike and not p.down:
        var axis=p.actor.basis.z
        d-=axis*clampf(d.dot(axis),-.567,.568)
    # Keep the carried volume out of a pedestrian as well as the backpack.
    var held=world.hands.held
    var carried_offset=Vector3.ZERO
    var radius=.662 if not p.bike else .613
    if held and held.position.y>here.y and held.position.y<here.y+1.68:
        var gap_to_prop=xy(here-held.position)
        var margin=.32+(.259 if held.kind=="box" else (.12 if held.kind=="ball" else .05))
        if margin-gap_to_prop.length()>radius-d.length() and world.life.clear_line(held.position,here+UP,5):
            d=gap_to_prop
            radius=margin
            carried_offset=xy(held.position-pos)
    var gap=d.length()
    if gap>=radius:return
    if not world.life.clear_line(pos+UP,here+UP,5):return
    var n=d/gap if gap>.0001 else hero.right(hero.heading)
    var depth=radius-gap
    var solved=Vector3.ZERO
    if not hero.in_seat:
        var ratio=.16 if p.route else .025
        if p.stunned>.0 or p.grace>.0:ratio=.72
        elif absf(hero.ground_speed)<.24:ratio=.93
        if p.offset_hit.length_squared()>1.16 and p.offset_hit.dot(n)>0.:ratio=.0
        if p.down:ratio=.0
        elif world.life.down:ratio=1.
        solved=displace(p,n*depth*ratio)
        push_player(-n*(depth-solved.dot(n)+.001))
    if p.down or world.life.down:
        human_contacts+=1
        return
    var passed=xy(p.actor.position-hero.global_position-carried_offset).dot(n)
    if passed<radius-.0005:displace(p,n*(radius-passed))
    human_contacts+=1

func against_seats():
    for pair in occupied_pairs:
        var subject=pair[0]
        var chair=pair[1]
        var heading=chair.global_basis.z
        for offset in [-.06,.281]:
            var pos=chair.global_position+heading*offset
            var a=subject.actor.position
            if not same_floor(a,pos,1.21):continue
            var away=xy(a-pos)
            if away.length_squared()<.535*.535:displace(subject,(away.normalized() if away.length_squared()>.0001 else heading)*(.535-away.length()))
    for seat in occupied:
        var position=seat.global_position
        var dir=seat.global_basis.z
        # Pelvis is just behind the seat centre. Allow walking behind the
        # backrest, while blocking the legs and shoes in front of the seat.
        for point in [position-dir*.06,position+dir*.281]:
            if hero.in_seat or not same_floor(hero.global_position,point,1.361):continue
            var d=xy(hero.global_position-point)
            var length=d.length()
            if length>=.583:continue
            push_player((d/length if length>.0001 else dir)*(.584-length))
            seat_contacts+=1

func adjust_animals(dt:float):
    if not world.fauna:return
    var near=[]
    var inner=hero.mode==0 and not hero.in_seat
    for a in world.fauna.living:
        if a.type==5 or a.flight>0. or hero.global_position.distance_squared_to(a.pos)>256.:continue
        var cat=a.type<3
        var r=.311 if cat else .132
        var push=Vector3.ZERO
        var d=xy(a.pos-hero.global_position)
        var reach=.636 if cat else .459
        var depth=hero.global_position.y-a.pos.y
        if inner and depth<(.414 if cat else .247) and depth> -1.44:
            if cat and a.pet<=0. and d.length_squared()<5.2:
                var closing=xy(hero.velocity)
                var q=d-closing*clampf(d.dot(closing)/maxf(.001,closing.length_squared()),.0,.26)
                if q.length_squared()<.646 and closing.length_squared()>.23 and closing.dot(d)>.0:
                    var side=closing.normalized().cross(UP)
                    if side.dot(d)<.0:side=-side
                    push+=side*minf(dt*3.31,.84-q.length())
            var remain=d+push
            if remain.length()<reach:
                push+=(remain.normalized() if remain.length()>.001 else hero.right(hero.heading))*(reach-remain.length()+.002)
                pet_contacts+=1
        if not inner and hero.mode in [1,2] and absf(depth)<1.13:
            var forward=hero.forward(hero.heading)
            var right=hero.right(hero.heading)
            var long=.98 if hero.mode==1 else (3.08 if hero.vehicle.is_bus else 2.34)
            var wide=.364 if hero.mode==1 else (1.2 if hero.vehicle.is_bus else 1.)
            var look=d.dot(forward)
            var side=d.dot(right)
            if absf(look)<long+r and absf(side)<wide+r:push=right*((1. if side>=0. else -1.)*(wide+r)-side)
        for p in people:
            var rel=xy(a.pos+push-p.actor.position)
            if rel.length_squared()>1.1 or absf(a.pos.y-p.actor.position.y)>.47:continue
            var dif=r+.318-rel.length()
            if dif>0.:push+=(rel.normalized() if rel.length()>.001 else Vector3.RIGHT)*dif
        for b in near:
            var rel=xy(a.pos+push-b.pos)
            var gap=rel.length()
            var depth2=r+(.311 if b.type<3 else .132)-gap
            if depth2>.0:push+=(rel/gap if gap>.001 else Vector3.RIGHT)*depth2
        near.append(a)
        if push.length_squared()>.00000001:
            var goal=a.pos+push
            if world.nav.valid(goal) or (world.nav.valid(a.pos)==false and can_move(goal)):
                a.pos=goal
                a.pos.y=world.nav.floor_height(goal)+.004
                a.actor.position=a.pos
                if a.pet<=.0:
                    a.target=a.pos+push.normalized()*.39
                    a.wait=.21
                    if cat:a.speed=maxf(a.speed,1.13)
            elif inner and depth<.33 and depth> -1.04 and d.length()<reach:
                push_player(-(d.normalized() if d.length()>.001 else hero.right(hero.heading))*(reach-d.length()))

func inspect():
    var here=hero.global_position
    for p in people:
        if not same_floor(here,p.actor.position):continue
        nearest=minf(nearest,xy(here-p.actor.position).length())
    for a in occupied:
        if same_floor(here,a.global_position,1.3):nearest_seat=minf(nearest_seat,xy(here-a.global_position).length())
    if world.fauna:
        for a in world.fauna.pets:
            if a.near and absf(here.y-a.pos.y)<.39:nearest_cat=minf(nearest_cat,xy(here-a.pos).length())
    for pair in pairs:
        var d=pair[0].actor.position-pair[1].actor.position
        if absf(d.y)<1.13:max_penetration=maxf(max_penetration,.62-xy(d).length())

func update(dt:float):
    if not hero.visible or world.screen!="play" or hero.water.active or hero.street.active or hero.mode==3:return
    space=hero.get_world_3d().direct_space_state
    if last_origin.distance_squared_to(hero.global_position)>9.:clear_stats()
    last_origin=hero.global_position
    collect()
    for pass_index in 3:
        for pair in pairs:solve_pair(pair[0],pair[1])
        if hero.mode==0:
            against_seats()
            for p in people:against_player(p)
    adjust_animals(dt)
    if testing and hero.mode==0 and not hero.in_seat:inspect()

