extends RefCounted
## Impact supplies world velocity. Capture supplies body rotation relative
## to the pelvis. Keep both independent of the camera and the path follower.
const UP=Vector3.UP
const Motion=preload("res://scripts/motion.gd")
var elapsed:=.0
var contact_time:=.0
var settle:=.0
var rising:=.0
var face_down:=false
var yaw:=.0
var start=[]
var axis=Vector3.BACK
var stage="fall"
var flat:=.0
var bias:=.0
var strength=.0
var thud:=false
var wait_for_space:=.0
var finished:=false
var grounded:=false
var capsule:CapsuleShape3D
var footfall_at:=Vector3.ZERO
var head_height:=1.62
var bottom:=.0
var tilt=Quaternion.IDENTITY
var head_at=Vector3.ZERO
var shoes_at=Vector3.ZERO

const SIDE_CLEARANCE=.268
const EXTENT=.788
var prone:=CapsuleShape3D.new()
var sweep:=PhysicsShapeQueryParameters3D.new()
var pack_floor:=.0
var warned:=false
var crawl:=Vector3.ZERO
var crawling:=.0

func setup_sweep(world):
    prone.radius=SIDE_CLEARANCE
    prone.height=2.*(SIDE_CLEARANCE+EXTENT)
    sweep.shape=prone
    sweep.collision_mask=5
    sweep.exclude=[world.player.get_rid()]
    sweep.margin=.005

func swept_transform(at:Vector3,direction:Vector3)->Transform3D:
    return Transform3D(Basis(Quaternion(UP,direction.normalized())),at+UP*.354)

func travel_allowed(space,at:Vector3,direction:Vector3,motion:Vector3)->float:
    sweep.transform=swept_transform(at,direction)
    sweep.motion=Vector3.ZERO
    if not space.intersect_shape(sweep,1).is_empty():return .0
    if motion.length_squared()<.0000001:return 1.
    sweep.motion=motion
    return space.cast_motion(sweep)[0]

func coast(space,at:Vector3,move:Vector3)->Vector3:
    # The feet, outstretched arms and shoulders have to pass the trunk of a
    # tree or a kerb as well as the hips. Sweep ahead, then try the tangent.
    var t=travel_allowed(space,at,axis,move)
    if t>.999:return move
    var d=move*maxf(.0,t-.02)
    var left=move-d
    var best=Vector3.ZERO
    for drift in [Vector3(left.x,0.,0.),Vector3(.0,0.,left.z)]:
        if drift.length_squared()<=best.length_squared():continue
        var candidate=drift*travel_allowed(space,at+d,axis,drift)
        if candidate.length_squared()>best.length_squared():best=candidate
    return d+best

func make_room(dt:float,actor,world)->Vector3:
    if wait_for_space<.024:return Vector3.ZERO
    var origin=world.player.global_position if actor==world.player.figure else actor.global_position
    var space=actor.get_world_3d().direct_space_state
    var manual=Vector3.ZERO
    if actor==world.player.figure:
        if not warned:
            warned=true
            world.player.notice.emit("上方有遮挡  ·  WASD 挪到空处再起身")
        var player=world.player
        var pad=Input.get_vector("left","right","back","forward")
        manual=player.forward(player.view_yaw)*pad.y+player.right(player.view_yaw)*pad.x
    if manual.length_squared()>.02:
        crawl=manual
    elif crawl.length_squared()<.01 or fmod(wait_for_space,.39)<dt:
        crawl=Vector3.ZERO
        for radius in [.32,.78,1.55,2.56]:
            for i in range(12):
                var dir=axis.rotated(UP,TAU*i/12.)
                var dest=origin+dir*radius
                if not body_clear(actor,world,dest):continue
                if travel_allowed(space,origin,axis,dir*radius)<.965:continue
                var floor_q=PhysicsRayQueryParameters3D.create(dest+UP*.37,dest-UP*.42,1,[world.player.get_rid()])
                var floor_hit=space.intersect_ray(floor_q)
                if floor_hit.is_empty() or floor_hit.normal.y<.74:continue
                crawl=dir
                break
            if crawl!=Vector3.ZERO:break
    var delta=coast(space,origin,crawl*dt*.91)
    if delta.length_squared()<.000001:crawl=Vector3.ZERO
    crawling+=delta.length()
    return delta

func begin(world,actor,impulse:Vector3,speed:float):
    var f=actor.global_basis.z.slide(UP).normalized()
    var incoming=impulse.slide(UP).normalized()
    if incoming.length_squared()<.2:incoming=f
    var forward=incoming.dot(f)
    face_down=forward>.0
    strength=smoothstep(2.4,15.,speed)
    var desired=incoming if face_down else -incoming
    var point=world.player.global_position if actor==world.player.figure else actor.global_position
    setup_sweep(world)
    var space=actor.get_world_3d().direct_space_state
    var slide=incoming*clampf(impulse.length_squared()/21.04,.0,1.97)
    axis=desired
    var best=-1.
    # Plan the whole fall. Prefer the impact direction unless an adjacent
    # object would intercept the hands, head or feet during the slide.
    for deviation in [.0,.39,-.39,.82,-.82,1.18,-1.18,1.565,-1.565]:
        var check=desired.rotated(UP,deviation)
        var allowed=travel_allowed(space,point,check,slide)
        var score=allowed-.156*absf(deviation)
        if score>best:
            axis=check
            best=score
        if best>.999:break
    yaw=f.signed_angle_to(axis,UP)
    bias=clampf(incoming.dot(f.cross(UP)),-1.,1.)
    start=actor.movement.current(actor.rig)
    actor.movement.contacts=[false,false]
    contact_time=lerpf(.592,.425,strength)
    settle=contact_time+lerpf(.42,.99,strength)
    rising=lerpf(1.36,1.88,strength)
    footfall_at=point

func duration()->float:return settle+rising

func body_clear(actor,world,point:=Vector3.INF)->bool:
    if point==Vector3.INF:point=world.player.global_position if actor==world.player.figure else actor.global_position
    var space=actor.get_world_3d().direct_space_state
    var test=PhysicsShapeQueryParameters3D.new()
    if capsule==null:
        capsule=CapsuleShape3D.new()
        capsule.height=1.735
        capsule.radius=.319
    test.shape=capsule
    # Pavement render height can differ from the continuous motion slab.
    # Measure available headroom above the physical support, not the shoes.
    var on_floor=point+UP*.188
    var ground=space.intersect_ray(PhysicsRayQueryParameters3D.create(on_floor,point-UP*.16,1,[world.player.get_rid()]))
    if not ground.is_empty() and ground.normal.y>.68:point.y=maxf(point.y,ground.position.y)
    test.transform=Transform3D(Basis.IDENTITY,point+UP*.918)
    test.collision_mask=5
    if actor==world.player.figure:test.exclude=[world.player.get_rid()]
    var blocks=space.intersect_shape(test,1)
    if not blocks.is_empty() and world.testing and wait_for_space==.0:
        var item=blocks[0]
        var col=item.collider
        var owner=col.shape_find_owner(item.shape)
        print("FALL obstruction ",col.get_path()," at ",col.global_transform*col.shape_owner_get_transform(owner).origin," shape ",item.shape," player ",point)
    return blocks.is_empty()

func update_ground(actor,world):
    # The rig origin is at shoe level. Estimate a support plane through
    # the shoulders and heel contacts rather than rotating about the feet.
    var origin=actor.global_position
    var space=actor.get_world_3d().direct_space_state
    var heights=[]
    for i in [-.648,.0,.648]:
        var point=origin+axis*i
        var q=PhysicsRayQueryParameters3D.create(point+UP*.371,point-UP*.621,1,[world.player.get_rid()])
        var hit=space.intersect_ray(q)
        var surface=origin.y if hit.is_empty() else hit.position.y
        if absf(surface-origin.y)<.122 and origin.y<.19:
            surface=world.nav.floor_height(point)+.006
        heights.append(surface-origin.y)
    var slope=clampf((heights[2]-heights[0])/1.296,-.29,.29)
    bottom=clampf(maxf(heights[1],(heights[0]+heights[2])*.5),-.092,.22)
    var relative=actor.global_basis.inverse()*axis
    var direction=(relative+UP*slope).normalized()
    tilt=Quaternion(relative.normalized(),direction)

func update(dt:float,world,actor,bike=null,stay_down:=false)->bool:
    if finished:return false
    if actor.movement.library.size()<=Motion.RISE_FRONT:return false
    var rig:Skeleton3D=actor.rig
    var move=actor.movement
    var next=elapsed+dt
    if stay_down and elapsed<settle:next=minf(next,settle-.0001)
    if next>=settle and elapsed<settle and not body_clear(actor,world):
        next=settle-.0001
        wait_for_space+=dt
    elapsed=next
    var raised=clampf((elapsed-settle)/rising,.0,1.)
    var progress=clampf(elapsed/contact_time,.0,1.)
    var mix=smoothstep(.0,.435 if not face_down else .867,progress)
    var target
    var rest=Motion.RISE_FRONT if face_down else Motion.RISE_BACK
    if elapsed<settle:
        stage="fall" if progress<1. else "down"
        if face_down:
            var brace=clampf((elapsed-contact_time*.52)/(contact_time*.89),.0,.998)
            target=move.sample_clip(Motion.BRACE,brace)
            # Match the low hands of the capture to gravity, not a sudden
            # drop into the first frame of the catch.
            var eased=progress*progress
            var lean=Quaternion(Vector3.RIGHT,.23*(1.-progress))
            target=target.duplicate()
            target[3]=(lean*target[3]).normalized()
            target[0].y=lerpf(maxf(.84,start[0].y),target[0].y,smoothstep(.0,.89,eased))
        else:
            target=move.sample_clip(Motion.FALL_BACK,clampf(elapsed/contact_time*.547,.0,1.))
        target=move.mix_pose(start,target,mix)
        if elapsed>contact_time:
            var k=smoothstep(contact_time+.078,settle,elapsed)
            target=move.mix_pose(target,move.sample_clip(rest,.0),k)
    else:
        stage="rise"
        target=move.sample_clip(rest,raised)
        var base=move.current(rig)
        target=move.mix_pose(target,base,smoothstep(.714,1.,raised))
    if progress>=.94 and not thud:
        thud=true
        world.sound.at("bump",actor.global_position,.089+.089*strength,1.31,23.)
        if actor==world.player.figure:world.life.shake=maxf(.023+.043*strength,world.life.shake)
    flat=smoothstep(.24,.992,progress)*(1.-smoothstep(.29,.86,raised))
    grounded=progress>=.95 and raised<.67
    if flat>.007:update_ground(actor,world)
    var turn=smoothstep(.0,.91,progress)*(1.-smoothstep(.58,.985,raised))
    var swivel=Quaternion(UP,yaw*turn)
    var pack=.043*flat if actor.backpack and not face_down else .0
    var origin=swivel*target[0]
    origin.y+=bottom*flat+pack
    var roll=bias*.16*sin(progress*PI)
    var root=(Quaternion.IDENTITY.slerp(tilt,flat)*swivel*Quaternion(Vector3.BACK,roll)*target[2]).normalized()
    rig.set_bone_pose_position(0,origin)
    rig.set_bone_pose_rotation(0,root)
    for i in range(1,17):rig.set_bone_pose_rotation(i,target[2+i])
    actor.torso_pose=rig.get_bone_global_pose(2)
    if actor.backpack:
        var tf=actor.torso_pose
        if not face_down:
            # The fabric compresses under the chest load, around the straps.
            var contact=flat*smoothstep(.35,.995,tf.basis.z.y)
            var depth=1.-.406*contact
            tf.origin+=tf.basis.z*(.112*(1.-depth))
            tf.basis=tf.basis.scaled_local(Vector3(1.+.101*contact,1.+.025*contact,depth))
            var contact_y=INF
            for px in [-.117,.117]:
                for py in [-.079,.237]:
                    contact_y=minf(contact_y,(tf*Vector3(px,py,-.369)).y)
            pack_floor=contact_y-bottom
            if pack_floor<-.005:
                tf.origin.y-=pack_floor*contact
                pack_floor*=1.-contact
        actor.backpack.transform=tf
    if actor.handheld:actor.handheld.visible=false
    if actor.parasol:actor.parasol.visible=false
    if bike:
        var spin=1. if bias>=.0 else -1.
        var drop=smoothstep(.04,.87,progress)*(1.-smoothstep(.73,1.,raised))
        bike.rotation.z=spin*1.404*drop
        bike.position=Vector3(-spin*.493*drop,.153*drop,.049*drop)
    head_at=actor.to_global(rig.get_bone_global_pose(4).origin)
    shoes_at=actor.to_global(.5*(rig.get_bone_global_pose(10).origin+rig.get_bone_global_pose(16).origin))
    head_height=head_at.y-actor.global_position.y
    finished=raised>=1.
    return not finished

func closest_offset(delta:Vector3)->Vector3:
    # Closest point on the fallen torso/leg capsule to a nearby passer-by.
    return axis*clampf(delta.dot(axis),-EXTENT*flat,EXTENT*flat)
