extends Node
## Offline photography controller for the live game. Keyframes are in metres
## and vertical degrees. Only the camera is animated here. Actor input enters
## through the same controls as normal play, including the fixed physics step.
const Blocks=preload("res://scripts/blocks.gd")
var world
var actor
var pilot
var lens:CameraAttributesPractical
var shot={}
var rig
var count:=0
var total:=0
var fps:=30
var cursor:=.0
var sequence:=""
var report=[]
var errors:=0
var measures=[]

func begin(test,job:Dictionary,base:String):
    pilot=test
    actor=pilot.p
    world=pilot.world
    process_priority=-96
    world.clean=true
    lens=CameraAttributesPractical.new()
    world.camera.attributes=lens
    var view=world.get_viewport()
    world.archive.preference.quality=int(job.get("quality",3))
    world.prefs.quality()
    view.scaling_3d_scale=clampf(job.get("scale",1.),.5,2.)
    view.use_taa=job.get("taa",true)
    if job.get("rt",false):world.enable_rt(true)
    if job.has("dof") and bool(job.dof):
        RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_HIGH,true)
    fps=int(job.get("fps",30))
    sequence=base.path_join(job.get("destination","reel"))
    DirAccess.make_dir_recursive_absolute(sequence)
    for i in 18:await get_tree().physics_frame
    var output_size=view.get_texture().get_size()
    print("FILM  ",output_size," @",fps,"   scale ",view.scaling_3d_scale)
    for scene in job.clips:
        await photograph(scene)
    shot={}
    change_keys([])
    actor.filming=false
    actor.show()
    var stream=FileAccess.open(sequence.path_join("_takes.json"),FileAccess.WRITE)
    if stream:
        stream.store_string(JSON.stringify(report," "))
        stream.close()
    world.camera.attributes=null
    print("TAKES ",report.size(),"  write errors ",errors)
    world.finish(1 if errors else 0)

func change_keys(pressed:Array):
    for key in pilot.keys:pilot.key(key,false)
    pilot.keys=pressed
    for key in pressed:pilot.key(key,true)

func events(ev:Dictionary):
    if ev.has("key"):
        pilot.key(ev.key,true)
        pilot.key(ev.key,false)
    if ev.has("keys"):change_keys(ev.keys)
    if ev.has("yaw"):
        actor.view_yaw=deg_to_rad(ev.yaw)
        actor.since_look=-9.
    if ev.has("pitch"):actor.view_pitch=deg_to_rad(ev.pitch)
    if ev.has("zoom"):actor.zoom=ev.zoom

func present(scene:Dictionary)->Vector3:
    return Blocks.position3(scene.get("pos",[2.65,.161,268.8]))

func photograph(scene:Dictionary):
    shot={}
    change_keys([])
    var key=scene.id
    var folder=sequence.path_join(key)
    DirAccess.make_dir_recursive_absolute(folder)
    if world.screen=="piano":world.moments.leave_piano()
    if world.screen=="bus":world.moments.leave_bus()
    if world.screen=="talk":world.moments.end_talk()
    actor.filming=not scene.get("standard",false)
    actor.active=true
    var continuing=scene.get("carry",false)
    if not continuing:actor.teleport(present(scene),deg_to_rad(scene.get("heading",180.)))
    actor.zoom=1.
    actor.photo=false
    actor.fps_cam=false
    actor.visible=scene.get("hero",false)
    actor.active=actor.visible
    if not continuing:
        world.life.patrol.reset()
        world.life.stars=0
        world.life.hold=.0
        world.life.timer=.0
        world.life.recovery=""
        world.life.hp=100.
    world.climate.inspect(scene)
    if scene.get("show",false):world.climate.extra_show=52.
    else:world.climate.extra_show=.0
    if scene.has("rt"):world.enable_rt(scene.rt)
    rig=null
    if scene.has("street"):
        await pilot.meet_traffic(scene.street)
    if scene.has("car"):
        for d in world.traffic.cars:
            if d.id==int(scene.car):rig=d.rig
    if scene.has("travel"):
        for v in world.rides:
            if v.serial==int(scene.travel):rig=v
    if scene.has("pet"):rig=world.fauna.pets[int(scene.pet)].actor
    if scene.has("duck"):rig=world.fauna.ducks[int(scene.duck)].actor
    if not rig and scene.has("orbit"):rig=actor
    if not continuing and actor.visible and scene.get("start","")!="":
        pilot.key(scene.start,true)
        pilot.key(scene.start,false)
    lens.dof_blur_far_enabled=scene.get("blur",.0)>0.
    lens.dof_blur_near_enabled=lens.dof_blur_far_enabled and scene.get("near",true)
    lens.dof_blur_amount=scene.get("blur",.0)
    lens.dof_blur_far_transition=scene.get("transition",11.)
    lens.dof_blur_near_transition=scene.get("front",2.4)
    shot=scene
    total=int(scene.frames)
    count=0
    measures=[]
    cursor=.0
    point(.0)
    world.wings.ensure(world.camera.position,true)
    world.camera.reset_physics_interpolation()
    var enter=int(scene.get("preroll",21))
    if scene.has("init"):events(scene.init)
    for i in enter:await RenderingServer.frame_post_draw
    if scene.has("warm"):
        for ev in scene.warm:
            events(ev)
            for k in int(ev.get("ticks",1)):await get_tree().physics_frame
    var begin_ms=Time.get_ticks_msec()
    var frames_written=0
    var cues=scene.get("events",[])
    for f in total:
        count=f
        cursor=float(f)/maxf(1.,float(total-1))
        for cue in cues:
            if f==int(cue.f):events(cue)
        await RenderingServer.frame_post_draw
        var record=not scene.has("sample") or scene.sample.has(float(f))
        if record:
            var name_=folder.path_join("%05d.jpg"%f)
            var im=world.get_viewport().get_texture().get_image()
            var error=im.save_jpg(name_,.985)
            if error!=OK:
                errors+=1
                push_error("Cannot write "+name_)
            frames_written+=1
        if f%4==0 or f==total-1:
            var pos=actor.global_position
            var eye=world.camera.global_position
            measures.append([f,eye.x,eye.y,eye.z,pos.x,pos.y,pos.z,actor.mode,actor.figure.expression,actor.ground_speed,world.life.stars,actor.street.phase])
    if scene.has("expect_mode") and actor.mode!=int(scene.expect_mode):
        errors+=1
        push_error("Take "+key+" missed desired action")
    var ms=Time.get_ticks_msec()-begin_ms
    var meta={"name":key,"count":total,"render_ms":ms,"written":frames_written,"data":measures}
    report.append(meta)
    var info=FileAccess.open(folder.path_join("take.json"),FileAccess.WRITE)
    if info:
        info.store_string(JSON.stringify(meta))
        info.close()
    print("TAKE ",key,"  ",frames_written," frames, ",ms,"ms  mode ",actor.mode," end ",actor.global_position)
    shot={}

func curve(path:Array,t:float)->Array:
    if path.size()==1:return path[0]
    var seg=clampi(floori(t*(path.size()-1)),0,path.size()-2)
    var u=t*(path.size()-1)-seg
    var a=path[maxi(0,seg-1)]
    var b=path[seg]
    var c=path[seg+1]
    var d=path[mini(path.size()-1,seg+2)]
    var out=[]
    for i in b.size():
        var x=b[i]+(b[i]-c[i]) if seg==0 else a[i]
        var y=c[i]+(c[i]-b[i]) if seg==path.size()-2 else d[i]
        out.append(cubic_interpolate(b[i],c[i],x,y,u))
    return out

func _process(_delta):
    if shot.is_empty() or not world or world.quit_pending:return
    point(cursor)

func point(t:float):
    if shot.get("standard",false):return
    var cam=world.camera
    if shot.get("ease",false):t=smoothstep(0.,1.,t)
    var eye:Vector3
    var target:Vector3
    var fov=48.
    var roll=.0
    var focus=.0
    if shot.has("orbit") and is_instance_valid(rig):
        var qs=curve(shot.orbit,t)
        var xf=rig.get_global_transform_interpolated()
        var pivot=xf.origin
        var az=deg_to_rad(qs[0])
        var heading=xf.basis.get_euler().y
        if shot.get("relative",true):az+=heading
        eye=pivot+actor.forward(az)*qs[1]+Vector3.UP*qs[2]
        target=pivot+Vector3.UP*qs[3]+actor.forward(heading)*qs[4]+actor.right(az)*qs[5]
        fov=qs[6]
        roll=qs[7] if qs.size()>7 else .0
    elif shot.has("rail"):
        var qs=curve(shot.rail,t)
        eye=Vector3(qs[0],qs[1],qs[2])
        target=Vector3(qs[3],qs[4],qs[5])
        if shot.get("lock",false) and is_instance_valid(rig):target+=rig.get_global_transform_interpolated().origin
        fov=qs[6]
        roll=qs[7] if qs.size()>7 else .0
    else:return
    if shot.has("sun"):
        var phase=shot.sun
        world.atmosphere.clock=lerpf(phase[0],phase[1],t)
        world.atmosphere.update_lighting()
        world.climate.visuals()
    if shot.has("focus"):
        focus=lerpf(shot.focus[0],shot.focus[1],t)
    else:focus=eye.distance_to(target)
    if lens.dof_blur_far_enabled:
        lens.dof_blur_far_distance=focus+shot.get("behind",.42)
        lens.dof_blur_near_distance=maxf(.05,focus-shot.get("ahead",.33))
    cam.global_position=eye
    if eye.distance_squared_to(target)>.001:cam.look_at(target,Vector3.UP)
    if absf(roll)>.001:cam.rotate_object_local(Vector3.BACK,deg_to_rad(roll))
    cam.fov=fov

