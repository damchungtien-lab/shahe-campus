extends RefCounted
## Clearance is measured at the feet, using the actual player capsule. The
## bottom inset avoids touching the supporting floor during overlap queries.
const WALK_RADIUS=.32
const WALK_HEIGHT=1.78
const LOW_HEIGHT=1.015
const BIKE_RADIUS=.49
const BIKE_HEIGHT=1.84
const BOX_LAYER=32
const SOLID=1|4|8|BOX_LAYER
const UP=Vector3.UP
var hero
var wheels=CollisionShape3D.new()

func setup(actor):
    hero=actor
    # Include both wheel rims in the moving body. The bevel clears the same
    # kerbs as the suspension sampler. The capsule still supports the rider.
    var profile=ConvexPolygonShape3D.new()
    var pts=PackedVector3Array()
    for x in [-.069,.069]:
        for sign_z in [-1,1]:
            for v in [Vector2(.59,.108),Vector2(.79,.21),Vector2(.86,.329),Vector2(.78,.54),Vector2(.59,.62)]:
                pts.append(Vector3(x,v.y,v.x*sign_z))
    profile.points=pts
    wheels.shape=profile
    wheels.disabled=true
    hero.add_child(wheels)

func capsule(radius:float,height:float)->CapsuleShape3D:
    var shape=CapsuleShape3D.new()
    shape.radius=radius
    shape.height=height
    return shape

func fits(shape:Shape3D,at:Vector3,yaw:=.0,exclude=null)->bool:
    var probe=PhysicsShapeQueryParameters3D.new()
    probe.shape=shape
    probe.collision_mask=SOLID
    probe.exclude=[hero.get_rid()]
    if is_instance_valid(exclude):probe.exclude=[hero.get_rid(),exclude.get_rid()]
    probe.margin=.004
    probe.transform=Transform3D(Basis(UP,yaw),at)
    return hero.get_world_3d().direct_space_state.intersect_shape(probe,1).is_empty()

func stand_here()->bool:
    # Only the upper end of the crouching capsule moves on standing.
    var start=LOW_HEIGHT-2.*WALK_RADIUS
    return fits(capsule(WALK_RADIUS,WALK_HEIGHT-start),hero.global_position+UP*((start+WALK_HEIGHT)*.5))

func bike(at:Vector3,angle:float,exclude)->bool:
    if not fits(capsule(BIKE_RADIUS,BIKE_HEIGHT-.035),at+UP*((BIKE_HEIGHT+.035)*.5),angle,exclude):return false
    # The wheels extend beyond the rider's capsule.
    var frame=BoxShape3D.new()
    frame.size=Vector3(.41,.92,1.73)
    return fits(frame,at+UP*.51,angle,exclude)

func landing(at:Vector3,origin:Vector3,down:float)->Vector3:
    var physics=hero.get_world_3d().direct_space_state
    var q=PhysicsRayQueryParameters3D.create(at+UP*.41,at-UP*down,1,[hero.get_rid()])
    var hit=physics.intersect_ray(q)
    if hit.is_empty() or hit.normal.y<.71:return Vector3.INF
    var feet=hit.position+UP*.026
    if not fits(capsule(WALK_RADIUS,WALK_HEIGHT),feet+UP*(WALK_HEIGHT*.5)):return Vector3.INF
    # A clear destination on the far side of a fence isn't an exit.
    var shoulder=PhysicsShapeQueryParameters3D.new()
    shoulder.shape=capsule(.205,.7)
    shoulder.exclude=[hero.get_rid()]
    shoulder.collision_mask=SOLID
    shoulder.transform=Transform3D(Basis.IDENTITY,origin+UP*1.14)
    shoulder.motion=feet+UP*1.14-shoulder.transform.origin
    if physics.cast_motion(shoulder)[0]<.999:return Vector3.INF
    for resident in hero.world.people.live:
        if not resident.actor or not resident.actor.visible or resident.claimed:continue
        var d=resident.actor.global_position-feet
        if absf(d.y)<1.45 and d.x*d.x+d.z*d.z<.34:return Vector3.INF
    return feet

func leave_seat()->Vector3:
    var seat=hero.global_position
    var home=hero.seat_return
    var direct=landing(home,seat,.64)
    if direct.is_finite():return direct
    var out=(home-seat).slide(UP).normalized()
    if out.length_squared()<.5:out=hero.forward(hero.heading)
    for reach in [.89,1.22,1.58]:
        for a in [.0,.72,-.72,1.23,-1.23,1.81,-1.81,PI]:
            var dest=landing(seat+out.rotated(UP,a)*reach,seat,.72)
            if dest.is_finite():return dest
    return Vector3.INF
