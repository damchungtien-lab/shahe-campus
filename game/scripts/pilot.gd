extends Node
## Repeatable end-to-end input tests. Simulates keyboard events through the same
## dispatcher and physics loop as real play, even in an unfocused test window.
const Blocks=preload("res://scripts/blocks.gd")
var world
var p
var results=[]
var keys=[]
var failures=0
var camera_pass={}
var divider:StaticBody3D

# Thin partition for repeatable occlusion tests. Created only by a QA recipe.
func partition(where):
    if divider:
        divider.free()
        divider=null
    if where.is_empty():return
    divider=StaticBody3D.new()
    var collider=CollisionShape3D.new()
    collider.shape=BoxShape3D.new()
    collider.shape.size=Vector3(where[3],where[4],where[5]) if where.size()==6 else Vector3(4.,2.6,.06)
    divider.add_child(collider)
    world.add_child(divider)
    divider.position=Blocks.position3(where)

var frame_counter=0
var recording_dir=""
var csv=[]
var sole_hulls={}
var patrol_wrists={}

# Sample every physics tick, including transitions between camera cuts.
# Root-space steps exclude movement across the map and turns in place.
func patrol_event(event:String)->bool:
    var life=world.life
    var patrol=life.patrol
    var first=patrol.team[0] if patrol.team else null
    match event:
        "dispatch":return first!=null
        "gate":return first and first.gate
        "sighted":return patrol.search.sighted
        "dismount":return first and not first.on_bike
        "ready":return first and not first.on_bike and first.clearing<=.0
        "aim":return patrol.pulse.shooter!=null
        "bolt":return not patrol.pulse.bolts.is_empty()
        "near":return patrol.nearest<3.5
        "signal":return patrol.contact_owner!=null
        "warning":return patrol.contact_owner!=null and patrol.contact_time>=.84
        "secured":return patrol.contact_owner!=null and patrol.pinch>=.72
        "hold":return patrol.pinch>=.24
        "caught":return life.timer>.0 and life.recovery=="caught"
        "support":return patrol.team.size()>1
        "clear":return life.stars==0
        "home":return life.stars==0 and life.timer<=.0 and patrol.team.is_empty() and patrol.pool.all(func(a):return not a.returning and a.body.position.distance_to(a.home)<.16)
    return false

func monitor(patrol,row:Dictionary):
    var first=patrol.team[0] if patrol.team else null
    var last=patrol.team[-1] if patrol.team else null
    row.merge({"duty":patrol.on_duty(),"pool":patrol.pool.size(),"issued":patrol.issued,
        "returning":patrol.pool.filter(func(a):return a.returning).size(),
        "at_base":patrol.pool.filter(func(a):return a.body.position.distance_to(a.home)<.16 and not a.returning and not patrol.team.has(a)).size(),
        "patrol_time":patrol.patrol_time,"en_route":patrol.search.en_route,"dispatch_in":patrol.dispatch_in,
        "departures":patrol.departures.duplicate(true),"dispatch_count":patrol.departures.size(),
        "depart_error":.0,"gate":first.gate if first else false,"patrol_step":patrol.max_step,
        "arrived":first.arrived if first else false,"forced_off":first.forced_off if first else false,
        "stuck":first.stuck if first else .0,"remaining":first.to_go if first else .0,
        "patrol_z":last.body.position.z if last else .0,"patrol_x":last.body.position.x if last else .0,
        "officer_id":last.id if last else -1,
        "clue_z":patrol.search.clue.z if patrol.search.clue.is_finite() else .0,
        "breaks":patrol.contact_breaks,"grace":patrol.cooldown,"contact_time":patrol.contact_time,
        "pool_pos":patrol.pool.map(func(a):return [a.body.position.x,a.body.position.z,a.on_bike,a.returning]),
        "sec_since_departure":patrol.patrol_time-patrol.departures[-1][1] if patrol.active and patrol.departures else .0})
    if first and not first.on_bike:
        row.radio_ready=patrol.pulse.ready_for_shot(patrol,first)
        row.radio_delay=first.cooldown
        var ray_from=first.person.shoulder(false)
        var ray_to=p.position+Vector3.UP*1.09
        var hit=world.armory.ray(ray_from,ray_to)
        row.obstacle=str(hit.collider.name) if hit else ""
        row.passers=world.people.live.filter(func(actor):return actor.actor and not actor.claimed and patrol.pulse.between(actor.actor.position,ray_from,ray_to)).size()
    for record in patrol.departures:
        var home=patrol.pool[record[0]].home
        row.depart_error=maxf(row.depart_error,Vector2(home.x-record[2],home.z-record[3]).length())

func patrol_motion(sample:Dictionary):
    var signals=0
    for a in world.life.patrol.team:
        if a.gesture.signal_weight>.05:signals+=1
        var rig=a.person.rig
        var key_id=rig.get_instance_id()
        var hip=rig.get_bone_global_pose(0).origin
        var pair=[rig.get_bone_global_pose(7).origin-hip,rig.get_bone_global_pose(13).origin-hip]
        if patrol_wrists.has(key_id):
            for s in 2:
                var name_="left_step" if s==0 else "right_step"
                sample[name_]=maxf(sample[name_],pair[s].distance_to(patrol_wrists[key_id][s]))
        patrol_wrists[key_id]=pair
    sample.max_signals=maxi(sample.max_signals,signals)

# Signed clearance between the closest finger and an approximate sleeve
# capsule. This remains measurable when the first-person mesh is hidden.
func check_strip(row):
    var space=p.get_world_3d().direct_space_state
    var found=0
    var clear=0
    var lo=INF
    var hi=-INF
    for x in range(-250,251,5):
        for dz in [-12,-6,0,6,12]:
            var point=Vector3(x,0,550+dz)
            var q=PhysicsRayQueryParameters3D.create(point+Vector3.UP*14.,point-Vector3.UP*2.,1|4|8,[p.get_rid()])
            var hit=space.intersect_ray(q)
            if hit:
                found+=1
                lo=minf(lo,hit.position.y)
                hi=maxf(hi,hit.position.y)
                if hit.position.y<.35 and hit.normal.y>.99:clear+=1
    row.runway_samples=found
    row.clear_samples=clear
    row.runway_delta=hi-lo if found else -1.
    row.strip_height=hi if found else -1.

func check_hoops(row):
    var space=p.get_world_3d().direct_space_state
    var probe=PhysicsShapeQueryParameters3D.new()
    probe.shape=SphereShape3D.new()
    probe.shape.radius=.12
    probe.motion=Vector3.DOWN*.6
    probe.collision_mask=1
    row.open_hoops=0
    row.solid_rims=0
    for c in world.athletics.courts:
        if c[0]!="basket":continue
        for end in [-1,1]:
            var at=Vector3(c[1],3.15,c[3])+p.forward(c[4])*(c[6]*.5-1.55)*end
            probe.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*.3)
            if space.cast_motion(probe)[0]>.999:row.open_hoops+=1
            for side in 8:
                # Offset the eight drop points by half a step so the initial
                # sphere does not already intersect the backboard.
                var hit=at+p.forward((side+.5)*PI/4.)*.239
                probe.transform=Transform3D(Basis.IDENTITY,hit+Vector3.UP*.3)
                if space.cast_motion(probe)[0]<.5:row.solid_rims+=1

func sleeve_gap(officer)->float:
    var rig=officer.person.rig
    var subject=p.figure.rig
    var change=rig.global_transform.affine_inverse()*subject.global_transform
    var gap=INF
    for shoulder in [5,11]:
        var start=change*subject.get_bone_global_pose(shoulder).origin
        var end=change*subject.get_bone_global_pose(shoulder+1).origin
        for last in [37,40,43,46]:
            var near=rig.get_bone_global_pose(last-1).origin
            var tip=rig.get_bone_global_pose(last)
            var bone=officer.person.joints[last]-officer.person.joints[last-1]
            for v in [near,tip.origin,tip*(bone*.72)]:
                gap=minf(gap,v.distance_to(Geometry3D.get_closest_point_to_segment(v,start,end)))
    return gap-.087

func soles(person)->Array:
    var model=person.model_name
    if not sole_hulls.has(model):
        var mesh=person.geometry[0].surface_get_arrays(0)
        var vertices=mesh[Mesh.ARRAY_VERTEX]
        var weights=mesh[Mesh.ARRAY_WEIGHTS]
        var bones=mesh[Mesh.ARRAY_BONES]
        var hulls=[[],[]]
        for i in vertices.size():
            if vertices[i].y>.116:continue
            var best=0
            for j in range(1,4):
                if weights[4*i+j]>weights[4*i+best]:best=j
            var part=bones[4*i+best]
            if part not in [10,16]:continue
            hulls[0 if part==10 else 1].append(vertices[i]-person.joints[part])
        sole_hulls[model]=hulls
    var results_per_side=[]
    for side in 2:
        var b=10+6*side
        var xf=person.rig.global_transform*person.rig.get_bone_global_pose(b)
        var bottom=INF
        var toe=xf*Vector3(0.,-person.joints[b].y+.006,.109)
        for v in sole_hulls[model][side]:bottom=minf(bottom,(xf*v).y)
        results_per_side.append([toe.x,toe.z,bottom-person.global_position.y,person.movement.contacts[side]])
    return results_per_side

func key(name_:String,down:bool):
    var code=OS.find_keycode_from_string(name_)
    if code==KEY_NONE:push_error(name_+" is not a key")
    var e=InputEventKey.new()
    e.pressed=down
    e.physical_keycode=code
    e.keycode=code
    e.shift_pressed=("Shift" in keys)
    Input.parse_input_event(e)
    Input.flush_buffered_events()

func run(root,path):
    world=root
    p=world.player
    process_priority=45
    if "--film" in OS.get_cmdline_user_args():
        recording_dir=path.get_basename()+"_frames/"
        DirAccess.make_dir_recursive_absolute(recording_dir)
        RenderingServer.frame_post_draw.connect(record_frame)
    var job=JSON.parse_string(FileAccess.get_file_as_string(path))
    if job is Dictionary and job.get("check_windows",false):
        await audit_windows(path)
        return
    if job is Dictionary and job.has("clips"):
        var director=preload("res://scripts/director.gd").new()
        add_child(director)
        await director.begin(self,job,path.get_base_dir())
        return
    for i in 12:await get_tree().physics_frame
    for item in job:
        camera_pass=item.get("lens",{})
        if item.has("weather"):world.climate.set_weather(int(item.weather),true)
        if item.has("fast"):
            Engine.time_scale=clampf(item.fast,.05,10.)
        if item.has("rt"):world.enable_rt(item.rt)
        if item.has("quality"):
            world.archive.preference.quality=int(item.quality)
            world.prefs.quality()
        if item.has("keylist"):
            for letter in item.keylist:
                key(letter,true)
                key(letter,false)
        var px=1.
        if item.has("canvas_width"):
            px=float(get_window().size.x)/float(item.canvas_width)
        if item.has("mouse"):
            var m=InputEventMouseMotion.new()
            m.set_meta("replay",true)
            m.relative=Vector2(item.mouse[0],item.mouse[1])*px
            m.position=Vector2(item.get("x",0),item.get("y",0))*px
            Input.parse_input_event(m)
            Input.flush_buffered_events()
        if item.has("click"):
            for down in ([bool(item.pressed)] if item.has("pressed") else [true,false]):
                var m=InputEventMouseButton.new()
                m.set_meta("replay",true)
                m.pressed=down
                m.button_index=int(item.get("button",1))
                m.position=Vector2(item.click[0],item.click[1])*px
                Input.parse_input_event(m)
                Input.flush_buffered_events()
        if item.has("partition"):partition(item.partition)
        if item.has("pos"):
            p.teleport(Blocks.position3(item.pos),deg_to_rad(item.get("heading",180.)))
            await get_tree().physics_frame
        if item.has("street"):
            await meet_traffic(item.street)
        if item.has("time"):
            world.atmosphere.clock=item.time
            world.atmosphere.update_lighting()
        if item.has("key"):
            key(item.key,true)
            key(item.key,false)
        if item.has("observe_unit"):
            var id=int(item.observe_unit)
            var who=world.life.patrol.pool[id]
            var pt=who.person.rig.global_transform*who.person.rig.get_bone_global_pose(2).origin
            var look=pt-world.camera.global_position
            p.view_yaw=atan2(look.x,look.z)
            p.view_pitch=asin(look.normalized().y)
            p.since_look=-15.
        if item.has("look"):
            var delta=Blocks.position3(item.look)-p.global_position-Vector3.UP*1.39
            p.view_yaw=atan2(delta.x,delta.z)
            p.view_pitch=asin(delta.normalized().y)
            p.since_look=-15.
        if item.has("yaw"):
            p.since_look=-15.
            p.view_yaw=deg_to_rad(item.yaw)
        if item.has("pitch"):p.view_pitch=deg_to_rad(item.pitch)
        if item.has("zoom"):p.zoom=item.zoom
        if item.has("keys"):
            for last in keys: key(last,false)
            keys=item.keys
            for k in keys:key(k,true)
        if item.get("check_loot",false):await audit_loot()
        var reached=true
        if item.has("walkto"):reached=await walk_path(item.walkto,item.get("hurry",false))
        if item.has("follow"):await follow_course(item.follow)
        if item.has("journey_to"):await ride_tour(item.journey_to,item.get("until",350.))
        if item.has("swimto"):await follow_swim(int(item.swimto))
        var start=p.position
        var ms=Time.get_ticks_msec()
        var frames=Engine.get_frames_drawn()
        var watch=item.get("patrol",false)
        var motion={"left_step":.0,"right_step":.0,"max_signals":0}
        # Keep sampling while waiting for a screenshot. One render frame can
        # contain several physics ticks, including ticks between two steps.
        var sampler=patrol_motion.bind(motion)
        if watch:get_tree().physics_frame.connect(sampler)
        else:patrol_wrists.clear()
        var event=item.get("until_patrol","")
        var reached_event=event==""
        var waited=0
        for i in int(item.get("ticks",36)):
            await get_tree().physics_frame
            waited+=1
            if event!="" and patrol_event(event):
                reached_event=true
                break
        if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
        if watch:get_tree().physics_frame.disconnect(sampler)
        var fps=(Engine.get_frames_drawn()-frames)*1000./maxi(1,Time.get_ticks_msec()-ms)
        var row={"id":item.get("id",""),"stopping":p.stopping,"pos":[p.position.x,p.position.y,p.position.z],"mode":p.mode,"speed":p.ground_speed,"move":start.distance_to(p.position),"yaw":rad_to_deg(p.heading),"game_fps":fps,"ground":p.is_on_floor(),"photo":p.photo,"ok":true}
        row.merge({"air":p.road.air,"airtime":p.road.last_time,"jump_distance":p.road.travel,"takeoffs":p.road.launches,
            "jump_landings":p.road.landings,"peak":p.road.peak,"track":p.road.stage,"tilt":rad_to_deg(p.road.pitch),
            "grade":rad_to_deg(p.road.grade),"slip":p.road.slip,"touchdown":p.road.touchdown,"along":p.road.along})
        row.merge({"vaulting":p.parkour.active,"crossed":p.parkour.crossed,"vaults":p.parkour.cleared,
            "barred":p.parkour.blocked,"vertical":p.velocity.y,"height":p.position.y,
            "last_vault":p.parkour.last_kind,"impact":p.parkour.last_impact,
            "support":p.parkour.hand_contact.length(),"vault_phase":p.parkour.phase})
        row.merge({"climb":p.parkour.climb.stage,"hang_time":p.parkour.climb.grip,"grabs":p.parkour.climb.grabs,
            "pad_hits":world.hands.gym.strikes,"blocks":world.hands.gym.blocks,"guard":world.hands.guarding,
            "combo":world.hands.gym.combo,"left_hand":world.hands.left})
        var tour=world.tour
        row.merge({"tour":tour.state,"drive_auto":tour.cruise,"tour_view":tour.view,"tour_shots":tour.lens.seen,"tour_scene":tour.lens.scene,
            "tour_cut":tour.lens.running,"tour_stills":tour.stills,"trip_pics":world.journey.state.tour_pics.size(),"tour_stop":tour.route.segment,
            "guests":tour.guests.seated if tour.guests else 0,"tour_count":tour.finish_count,"tour_board":tour.has_passengers,
            "tour_pass":tour.passed,"tour_off":tour.off_lane,"tour_max":tour.off_max,"tour_lag":tour.slow_time,
            "tour_arc":tour.route.axis,"tour_left":tour.route.remaining,"tour_dst":tour.route.distance,
            "tour_bump":tour.bumps,"tour_comfort":tour.ease,"tour_ann":tour.beats,"tour_voice":not tour.voice.is_empty(),
            "tour_tts":tour.spoken_lines,"tour_door":tour.bus.aperture if is_instance_valid(tour.bus) else .0,
            "grip_error":tour.bus.grip_error if is_instance_valid(tour.bus) else 0.,
            "station":world.moments.seat_index,"tour_lines":world.journey.state.tour_lines.size(),"tour_time":tour.age,"tour_places":tour.visited,"visitors":world.journey.state.visitors})
        var court=world.athletics
        var orb=court.ball
        row.merge({"sport":court.kind,"court":court.court_id,"holding":court.owner_id,"last_touch":court.last_shooter,
            "team":court.squad.size(),"assist":court.aiming,"points":court.score[0],"opponent":court.score[1],
            "shots":court.shots,"passes":court.passes,"steals":court.steals,"returns":court.returns,"catches":court.catches,
            "bounces":orb.surface_hits,"rim":orb.rim_hits,"net":orb.net_hits,"board":orb.board_hits,"post":orb.post_hits,
            "ballpos":[orb.p.x,orb.p.y,orb.p.z],"bvel":[orb.v.x,orb.v.y,orb.v.z],"bheight":orb.p.y,"bspeed":orb.v.length(),
            "round_end":court.round_over,"squad_ball":str(court.squad[2].position) if court.squad.has(2) else "","squad_err":court.squad[2].motion.contact_error if court.squad.has(2) else .0,
            "sport_event":court.last_event,"held_time":court.charge,"guide":court.guide.size(),"rally":court.rally,
            "best_rally":court.best_rally,"contact_error":court.actor.contact_error,"juggle":court.rhythm,"hand_flips":court.hand_flips,"sport_badge":world.journey.state.badges.has("courts")})
        var diary=world.journey
        var album=diary.state
        row.merge({"screen":world.screen,"action":world.moments.command,"person":world.moments.person,"time":world.climate.time_label(),"weather":world.climate.mode,"cat":world.fauna.follower!=null,"called":world.fauna.call_time>0.,"saved":world.archive.current.size()>0,"recovered":world.archive.recovered,"slot":world.archive.slot,"letters":album.letters.size(),"subjects":diary.subject,"photos":album.album_count,"route":album.delivery,"badges":album.badges.size(),"choice":world.ui.selection,"tab":world.ui.tab,"sit":p.in_seat,"race":world.course.running,"event":world.course.event,"trial_time":world.course.elapsed,"record":world.course.old_record,"segment":world.course.segment,"music":world.moments.tuned,"pin":diary.pin.is_finite(),"badge":album.badges.has(item.get("badge","")),"rt":world.ray_on and world.ray.loaded,"rt_count":world.ray.trace_count,"clean":world.clean,"quality":world.prefs.prefs.quality,"sound":world.sound.measured})
        row.merge({"swim":p.water.active,"depth":p.water.depth,"zone":p.water.zone,"strokes":p.water.strokes,"sub":world.tide.wet,"stars":diary.state.stars.size(),"anim":p.figure.expression,"eye":[world.camera.position.x,world.camera.position.y,world.camera.position.z],"swam":diary.state.swim,"lap":p.water.lap,"pb":diary.state.pool_best})
        var instrument=world.moments.instrument
        row.merge({"midi":instrument.last_pitch,"key_count":instrument.hits,"accidentals":instrument.black_hits,
            "range":instrument.played.size(),"held":instrument.down.size(),"pedal":instrument.pedal,
            "keys_view":instrument.angle,"take":instrument.rec,"playback":instrument.replay,
            "events":instrument.score.size(),"octave":instrument.shift,"exported":not instrument.saved_file.is_empty()})
        if item.get("check_hoops",false):check_hoops(row)
        if item.get("check_strip",false):check_strip(row)
        row.merge(p.school.inspect())
        row.merge(world.hands.inspect())
        row.merge(world.hands.basketball.inspect())
        row.crouching=p.crouching
        row.foot_x=p.position.x
        row.foot_z=p.position.z
        if item.has("observe_prop"):
            for obj in world.hands.props:
                if obj.uid!=item.observe_prop:continue
                row.observed=[obj.position.x,obj.position.y,obj.position.z]
                row.prop_push=Vector2(obj.position.x-obj.home.x,obj.position.z-obj.home.z).length()
                row.prop_clearance=(obj.position-p.position).dot(p.forward(p.heading))
                row.item_speed=obj.linear_velocity.length()
                row.prop_v=[obj.linear_velocity.x,obj.linear_velocity.y,obj.linear_velocity.z]
        if divider:
            var probe=PhysicsShapeQueryParameters3D.new()
            probe.shape=p.collider.shape
            probe.transform=p.collider.global_transform
            probe.exclude=[p.get_rid()]
            row.in_fixture=false
            for hit in p.get_world_3d().direct_space_state.intersect_shape(probe):
                if hit.collider==divider:row.in_fixture=true
        row.merge(world.armory.inspect())
        if item.get("check_loot",false):row.loot_rejected=world.armory.loot.audit_failed
        row.merge(world.daily.inspect())
        var personal=world.life.spacing
        row.merge({"bodies":personal.human_contacts,"seated":personal.seat_contacts,"animals":personal.pet_contacts,
            "pairs":personal.pair_contacts,"nearest_npc":personal.nearest,"nearest_pet":personal.nearest_cat,
            "nearest_sit":personal.nearest_seat,"overlap":personal.max_penetration})
        var shoe=world.sound.shoes
        row.merge({"step":shoe.last_type,"steps":shoe.total,"walk_mode":shoe.last_pose,"landings":shoe.landings,"step_gap":shoe.min_gap})
        var hello=p.figure.hello
        row.merge({"wave":hello.lift,"wave_swing":hello.swing,"wave_count":hello.count,
            "wrist":p.figure.rig.get_bone_global_pose(13).origin.y,
            "elbow":p.figure.rig.get_bone_global_pose(12).origin.y})
        row.merge({"reached":reached,"story":world.interiors.level(p.position),"section":world.interiors.area,"floor":world.interiors.room_name})
        var wing=world.wings.locate(p.position)
        var story=world.wings.level_at(world.wings.houses[wing],p.position) if wing>=0 else -9
        row.merge({"wing":wing,"tier":story,"visits":diary.state.houses.size(),"decks":world.wings.active.size(),"activity":diary.state.sessions.size()})
        row.merge({"fish":world.tide.shoal.left>0.,"startled":world.tide.shoal.startled})
        var live=world.climate.live
        row.merge({"sync":live.active,"meteo":not live.weather.is_empty(),"notices":live.bulletins.size(),"daily":album.daily.size(),"target":live.target(),"sun_y":world.atmosphere.sun_dir.y})
        row.merge({"screening":world.projection.active})
        var svc=world.services
        row.merge({"seat_time":svc.library.get("座位",{}).get("time",0),"online":svc.enabled,"stats":svc.library.size(),"seats":svc.library.get("座位",{}).get("available",-1),"meals":svc.meals.size(),"services":svc.buses.size(),"snowing":world.climate.snow_obj.visible,"raining":world.climate.rain_obj.visible,"winter":world.atmosphere.winter})
        var film=world.projection
        row.merge({"show":film.active,"on_screen":film.shown,"slide":film.slide,"photos_shown":film.seen,"formation":film.current,"projection_time":film.elapsed})
        var road=p.street
        var selected=road.options(Input.is_action_pressed("sprint")) if world.screen=="play" else []
        var car=p.vehicle if p.vehicle else (road.rig if road.active else null)
        row.merge({"model":car.source if car else "","plate":car.registration if car else "","ride":car.source_id if car else "","door":car.opening if car else .0,"drive":road.active,"phase":road.phase,"grip":road.last_contact,"transfer":road.transfers,"track_plate":road.last_plate,"took_moving":road.was_moving,"available":selected[0] if selected else "","vehicles":world.rides.size(),"drivers":world.traffic.cars.size(),"owner":road.last_owner,"poses":p.figure.expression,"pending":world.moments.secondary})
        var life=world.life
        row.merge(life.response.inspect())
        var fallen=world.people.live.filter(func(u):return u.down!=null)
        var post=fallen[0] if fallen else null
        var struck=life.down
        row.merge({"fall_stage":struck.stage if struck else "","head_y":struck.head_height if struck else p.figure.rig.get_bone_global_pose(4).origin.y,
            "knockdowns":life.falls,"standups":life.recovered_falls,"capsule_y":p.collider.position.y,"fallen":fallen.size(),
            "npc_falls":life.resident_falls,"npc_rises":life.resident_rises,"fallen_id":life.last_fall_id,"npc_head":post.down.head_height if post else -1.,
            "npc_at":[post.actor.position.x,post.actor.position.y,post.actor.position.z] if post else [],
            "npc_head_at":[post.down.head_at.x,post.down.head_at.y,post.down.head_at.z] if post else [],
            "fall_clear_wait":struck.wait_for_space if struck else .0,"pack_floor":struck.pack_floor if struck else .0,
            "face_down":struck.face_down if struck else false,"npc_fall_stage":post.down.stage if post else "","npc_face_down":post.down.face_down if post else false})
        var search=life.patrol.search
        row.sighted=search.sighted
        row.searching=search.searching()
        row.clue_x=search.clue.x if search.clue.is_finite() else .0
        row.alert_left=life.hold
        row.alert_score=life.heat.score
        row.serious_reports=life.heat.serious
        row.highest_alert=album.peak_wanted
        row.hands_up=search.hands_up
        row.voluntary=album.cooperated
        var skeleton=p.figure.rig
        row.both_raised=[5,11].all(func(j):return skeleton.get_bone_global_pose(j+2).origin.y>skeleton.get_bone_global_pose(j).origin.y+.19)
        row.merge({"health":life.hp,"wanted":life.stars,"reason":life.last_reason,"cause":life.last_cause,"arrests":album.caught,"injured":album.fainted,"recovery":life.recovery,"wardens":life.patrol.team.size(),"runners":life.patrol.team.filter(func(a):return a.on_bike).size(),"pressure":life.patrol.pinch,"distance":minf(1000.,life.patrol.nearest),"body_hits":life.walker_contacts,"bump":life.crowd_contacts,"collision":life.car_contacts,"traffic_hits":life.traffic_contacts,"integrity":car.integrity if car else 0.,"hurt":world.people.live.filter(func(x):return x.hurt>.0).size()})
        row.merge(life.patrol.pulse.inspect())
        row.merge(world.furniture.inspect())
        row.merge({"dents":car.bent_panels if car else 0,"lamps_out":car.lamps_out.size() if car else 0,
            "crumple":car.crumple if car else .0,"unique_skin":car!=null and not p.school.active and car.body.mesh!=car.Shapes.get_model(car.source)})
        if event!="":
            row.event_reached=reached_event
            row.waited=waited
            if not reached_event:row.ok=false
        if watch:
            monitor(life.patrol,row)
            row.merge(motion)
            row.unit=life.patrol.team.map(func(a):return [a.body.position.x,a.body.position.y,a.body.position.z,a.jogging])
            var escort=life.patrol.escort
            if escort:row.sleeve_gap=sleeve_gap(escort)
            row.merge({"detours":life.patrol.detours,"stop_signals":life.patrol.team.filter(func(a):return a.gesture.signal_weight>.05).size(),
                "stop_starts":escort.gesture.starts if escort else 0,"stop_weight":escort.gesture.signal_weight if escort else .0,
                "arrest_hold":escort.gesture.hold_weight if escort else .0,"planted":escort.planted if escort else false,
                "projectors":life.patrol.team.filter(func(a):return a.projector.visible).size()})
        if item.has("near_drivers"):
            row.near_drivers=[]
            for d in world.traffic.cars:
                if d.origin.distance_squared_to(p.position)<625.:
                    row.near_drivers.append([d.id,d.rig.source,d.origin.x,d.origin.z,d.head.x,d.head.z,d.speed,d.offset,d.lane_shift,d.requested_shift])
        if item.has("traffic"):
            row.fleet=world.traffic.cars.map(func(d):return [d.id,d.rig.source,d.rig.registration,roundi(d.speed*10)])
            row.locals=world.people.live.filter(func(a):return a.bike!=null).map(func(a):return [a.index,a.ride_style,a.velocity])
        if item.has("buses"):
            row.buses=world.traffic.buses.map(func(b):return [b.current_stop,b.target_stop,int(b.delay*10),snappedf(b.stop_in,.01),snappedf(b.origin.distance_to(p.position),.01)])
        if item.has("expect"):
            for k in item.expect:
                var expected=item.expect[k]
                if not row.has(k):row.ok=false
                elif expected is Array:row.ok=row.ok and row[k]>=expected[0] and row[k]<=expected[1]
                else:row.ok=row.ok and row[k]==expected
        if not row.ok:failures+=1
        if item.has("path") and DisplayServer.get_name()!="headless":
            var saved=get_viewport().get_texture().get_image().save_png(item.path)
            if saved!=OK:push_error("Couldn't save test image "+item.path)
        results.append(row)
        print("QA ",JSON.stringify(row))
    for k in keys:key(k,false)
    var out=FileAccess.open(path+".result.json",FileAccess.WRITE)
    out.store_string(JSON.stringify(results,"  "))
    out.close()
    print("INPUT TEST ",results.size()," phases, ",failures," failures")
    if world.sound.capture_mix:
        var report=FileAccess.open(path+".steps.json",FileAccess.WRITE)
        report.store_string(JSON.stringify([AudioServer.get_mix_rate(),world.sound.shoes.trace]))
        report.close()
        var raw_mix=FileAccess.open(path+".mix.f32",FileAccess.WRITE)
        raw_mix.store_buffer(world.sound.pcm)
        raw_mix.close()
    print("MIXED frames=",world.sound.sample_frames," peak=",world.sound.measured," cues=",world.sound.sound_ids," footfalls=",world.sound.footsteps)
    if not recording_dir.is_empty():
        RenderingServer.frame_post_draw.disconnect(record_frame)
        var frames=FileAccess.open(path+".frames.json",FileAccess.WRITE)
        frames.store_string(JSON.stringify(csv))
        frames.close()
    world.finish(1 if failures else 0)

# Place the player at a test station beside an actual simulated vehicle.
# These hooks don't stop, reskin, or take control of the selected actor.
func meet_traffic(choice):
    var vehicle
    if choice.has("driver"):
        for d in world.traffic.cars:
            if d.id==int(choice.driver):vehicle=d.rig
    if choice.has("spot"):
        for car in world.rides:
            if car.serial==int(choice.spot):vehicle=car
    if choice.has("rider"):
        for who in world.people.people:
            if who.type!="bike" or who.claimed:continue
            if str(choice.rider)==str(who.index) or (who.ride_style==str(choice.rider) and who.velocity>.25):
                p.teleport(who.where+Vector3.UP*.1,PI)
                for i in 17:await get_tree().physics_frame
                vehicle=who.bike
                break
    if not vehicle:
        push_error("No target vehicle for "+str(choice))
        return
    var station=vehicle.to_global(Blocks.position3(choice.get("offset",[1.92,.0,2.58])))
    station.y=world.nav.floor_height(station)+.116
    var aim=vehicle.global_position-station
    # Aim at the selected car, including when two traffic lanes meet.
    p.teleport(station,atan2(aim.x,aim.z))
    for i in 2:await get_tree().physics_frame

# Route-following test input. The ordinary controller moves the body. No
# transforms or scores are changed by this driver during a timed event.
var controls={}
func send_control(id:String,value:float):
    var amount=clampf(value,0.,1.)
    if controls.has(id) and absf(Input.get_action_strength(id)-amount)<.001:return
    controls[id]=amount
    var e=InputEventAction.new()
    e.action=id
    e.pressed=amount>.001
    e.strength=amount
    Input.parse_input_event(e)
# Targets in world XZ. As with keyboard navigation, movement remains relative to
# the view. Only the test driver chooses input directions and release points.
func walk_path(points:Array,run_fast:bool)->bool:
    var clear=true
    for goal in points:
        var timer=.0
        var stuck=.0
        var nearest=INF
        while timer<55.:
            var line=Vector2(goal[0]-p.position.x,goal[1]-p.position.z)
            var dist=line.length()
            if dist<.147:break
            if nearest-dist>.022:
                stuck=.0
                nearest=dist
            var angle=angle_difference(p.view_yaw,atan2(line.x,line.y))
            var step=clampf(angle,-.19,.19)
            p.mouse_motion(Vector2(-step/.00245/world.sensitivity,0.))
            var amount=maxf(.135,smoothstep(.07,.83,dist))
            var ahead=cos(angle-step)*amount
            var right=-sin(angle-step)*amount
            send_control("forward",ahead)
            send_control("back",-ahead)
            send_control("right",right)
            send_control("left",-right)
            send_control("sprint",1. if dist>1.49 and run_fast else 0.)
            Input.flush_buffered_events()
            await get_tree().physics_frame
            timer+=1./Engine.physics_ticks_per_second
            stuck+=1./Engine.physics_ticks_per_second
            if stuck>1.31:
                clear=false
                break
        if timer>=55.:clear=false
        if not clear:
            print("WALK BLOCKED ",goal," at ",p.position)
            break
    for id in controls:send_control(id,0.)
    Input.flush_buffered_events()
    return clear

func ride_tour(stop:int,limit:float):
    var tour=world.tour
    var ticks=0
    while tour.active and (stop<0 or tour.passed<stop) and ticks<limit*60:
        await get_tree().physics_frame
        ticks+=1
        if ticks%240==0:
            print("ROUTE %d %.1f  %s  %s    %.1f m/s, arc %.1f, left %.1f, off %.2f, bumps %d, %s"%[
                tour.route.segment,tour.age,tour.state,str(p.global_position),p.ground_speed,tour.route.axis,
                tour.route.remaining,tour.route.lateral,tour.bumps,tour.obstruction])
            if tour.slow_time>2.8:
                for ped in world.people.live:
                    if ped.where.distance_to(p.global_position)<6.:
                        print("BLOCK ",ped.index," ",ped.type," ",ped.where," dir ",ped.travel," speed ",ped.velocity," pause ",ped.pause," actual ",ped.actor.position)
                for vehicle in world.traffic.cars:
                    if vehicle.origin.distance_to(p.global_position)<9.:
                        print("WAIT ",vehicle.id," ",vehicle.origin," head ",vehicle.head," speed ",vehicle.speed," yield ",vehicle.tour_wait)
        if tour.state=="road" and not tour.cruise:break

func follow_course(limit:float):
    var trial=world.course
    var elapsed=.0
    var prev_segment=0
    var turn=.0
    while trial.running and elapsed<limit:
        var goal=trial.goal
        var remaining=goal-p.global_position
        var planar=Vector2(remaining.x,remaining.z).length()
        var heading=atan2(remaining.x,remaining.z)
        var yaw=angle_difference(p.heading,heading)
        if prev_segment!=trial.segment:
            prev_segment=trial.segment
            print("FOLLOW ",trial.event,".#",prev_segment," t=",snappedf(elapsed,.1)," at=",p.global_position," aim=",goal)
        send_control("sprint",1.)
        if trial.event==0:
            var step=clampf(angle_difference(p.view_yaw,heading),-.073,.073)
            p.mouse_motion(Vector2(-step/.00245/world.sensitivity,0.))
            send_control("forward",1.)
            turn=0.
        elif trial.event==1:
            turn=clampf(-yaw*2.05+p.steering*2.14,-1.,1.)
            send_control("forward",1.)
        elif trial.event==2:
            var elev=atan2(remaining.y,planar)
            turn=clampf(-yaw*1.83-p.bank*.42,-1.,1.)
            var lift=clampf(elev*2.09-p.flight_pitch*.49,-1.,1.)
            send_control("ascend",lift)
            send_control("descend",-lift)
        send_control("left",-turn)
        send_control("right",turn)
        Input.flush_buffered_events()
        await get_tree().physics_frame
        elapsed+=1./Engine.physics_ticks_per_second
    for id in controls:send_control(id,0.)
    Input.flush_buffered_events()


func follow_swim(index:int):
    # Swim using ordinary controller inputs. The shore and depth state
    # machine can block this test just as they can block a real traversal.
    var t=0
    while p.water.active and t<1500 and not world.journey.state.stars.has(str(index)):
        var vector=world.tide.STARS[index]-p.global_position-Vector3.UP*1.32
        var d=Vector2(vector.x,vector.z).length()
        var angle=atan2(vector.x,vector.z)
        var step=clampf(angle_difference(p.view_yaw,angle),-.12,.12)
        p.mouse_motion(Vector2(-step/.00245/world.sensitivity,0.))
        send_control("sprint",1. if d>3. else .0)
        send_control("forward",smoothstep(.3,2.35,d))
        var lift=clampf((vector.y+p.water.vertical*.14)*1.4,-1.,1.)
        send_control("ascend",lift)
        send_control("descend",-lift)
        Input.flush_buffered_events()
        await get_tree().physics_frame
        t+=1
    for id in controls:send_control(id,.0)
    Input.flush_buffered_events()

# Load each actual streamed storey before testing support, including ramps
# and furniture. No teleport, free-camera view or fake collider is involved.
func audit_loot():
    var loot=world.armory.loot
    var wings=world.wings
    var old=wings.is_processing()
    wings.set_process(false)
    var loaded=[]
    for spot in loot.catalogue.values():
        if spot.level>=0 and not wings.active.has(spot.level):
            var h=wings.houses[spot.level>>5]
            var group=wings.read_story(h,spot.level%32)
            if group:
                wings.active[spot.level]=group
                loaded.append(spot.level)
        if spot.level>=0:loot.audit_levels+=1
        loot.audit_count+=1
        var found=loot.placement(spot)
        if found.size()!=2:loot.audit_failed.append(spot.id)
        if loaded.size()>=8 or loot.audit_count==loot.catalogue.size():
            for key in loaded:
                wings.active[key].node.queue_free()
                wings.active.erase(key)
            loaded.clear()
            await get_tree().physics_frame
    wings.set_process(old)

func camera_figure():
    if camera_pass.has("officer"):
        for a in world.life.patrol.team:
            if a.id==int(camera_pass.officer):return a.person
    if camera_pass.has("resident"):
        var which=int(camera_pass.resident)
        if which<0:which=world.life.last_fall_id
        for person in world.people.live:
            if person.index==which and person.actor and person.figure:return person.figure
    return p.figure

func record_frame():
    if not camera_pass.get("record",false):return
    var save=get_viewport().get_texture().get_image().save_jpg(recording_dir+"%06d.jpg"%frame_counter,.965)
    if save!=OK:push_error("Recording write error")
    var person=camera_figure()
    var joints=[]
    for i in [0,4,7,10,13,16]:
        var tip=person.rig.global_transform*person.rig.get_bone_global_pose(i)
        var pos=tip.origin
        joints.append([pos.x,pos.y,pos.z])
    for i in [10,16]:
        var tf=person.rig.global_transform*person.rig.get_bone_global_pose(i)
        for dz in [-.058,.115,.181]:
            var pt=tf*Vector3(0.,-person.joints[i].y+.012,dz)
            joints.append([pt.x,pt.y,pt.z])
    csv.append([frame_counter,p.position.x,p.position.y,p.position.z,p.ground_speed,p.heading,person.phase,person.expression,joints,soles(person),person.global_position.y])
    frame_counter+=1
func _process(_dt):
    if not world or camera_pass.is_empty() or world.quit_pending:return
    var cam=world.camera
    if not camera_pass.has("angle"):return
    var pivot=p.get_global_transform_interpolated().origin
    if camera_pass.has("resident") or camera_pass.has("officer"):pivot=camera_figure().get_global_transform_interpolated().origin
    if camera_pass.has("at"):pivot=Vector3(camera_pass.at[0],camera_pass.at[1],camera_pass.at[2])
    var az=deg_to_rad(camera_pass.get("angle",0.))+camera_pass.get("rate",0.)*frame_counter
    var range_m=camera_pass.get("range",3.9)
    cam.position=pivot+p.forward(az)*range_m+Vector3.UP*camera_pass.get("height",1.22)
    cam.look_at(pivot+Vector3.UP*camera_pass.get("aim",.99))
    cam.fov=camera_pass.get("fov",37.)


# Load the exact streamed room on each side. Probe the actual physics space
# after the server has registered both the shell and the current floor.
func audit_windows(path:String):
    for i in 12:await get_tree().physics_frame
    p.active=false
    var count=0
    var checked=0
    var bad=[]
    for row in world.metadata.window_bays:
        var center=Blocks.position3(row)
        var outward=p.forward(row[3])
        for s in [-1.,1.]:
            if s>0. and row[8]>0:continue
            var origin=center+outward*(s*1.29)+Vector3.UP*.024
            p.teleport(origin,row[3]+(PI if s>0. else .0))
            await get_tree().physics_frame
            var near=p.parkour.near_sash(origin,-outward*s)
            var why=""
            if near.is_empty():why="no prompt"
            elif not p.parkour.plan_sash(near):why="path"
            elif not p._can_fit(origin,false,p.heading):why="approach"
            elif not p._can_fit(center-outward*s*1.32+Vector3.UP*.012,false,p.heading):why="clearance"
            var cast=p.parkour.ray(origin+Vector3.UP*.33,origin-Vector3.UP*.53)
            if cast.is_empty():why="no floor"
            if why!="":bad.append([int(row[7]),int(row[8]),row[0],row[2],int(s),why])
            checked+=1
        count+=1
        if count%100==0:print("WINDOW ",count," tested, ",bad.size()," paths flagged")
    var file=FileAccess.open(path+".result.json",FileAccess.WRITE)
    file.store_string(JSON.stringify({"total":count,"paths":checked,"problems":bad}))
    file.close()
    print("WINDOW AUDIT ",count," openings, ",checked," paths, ",bad.size()," flags")
    world.finish(1 if bad.size() else 0)

