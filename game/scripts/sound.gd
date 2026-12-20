extends Node
## Original sound bed: cross-fades are keyed to the time, actual listener
## position, speed, nearby residents and the rain mask used by the GPU.
var world
var bank={}
var loops={}
var oneshots=[]
var spatial=[]
var engines=[]
var shot_index=0
var scene_index=0
var sound_ids=0
var t:=0.
var hour:=-1
var last_note=-1.
var random=RandomNumberGenerator.new()
var amount:=.75
var score:=.55
var music_on:=true
var radio=-1
var horn_lock:=0.
var footsteps:=0
var shoes=preload("res://scripts/shoes.gd").new()
var capture_mix=false
var pcm:=PackedByteArray()
var in_hall:=false
var last_soil:=""
var cached_buses=[]
var radio_names=["风的来信","起飞前一分钟","南湖夜谈"]
var meter:AudioEffectCapture
var limiter:=AudioEffectHardLimiter.new()
var measured:=0.
var sample_frames:=0

func clip(id:String):
    if not bank.has(id):
        bank[id]=load("res://sound/"+id+".ogg")
    return bank[id]

func loop(id:String):
    var p=AudioStreamPlayer.new()
    var asset=clip(id)
    asset.loop=true
    p.stream=asset
    p.volume_db=-80.
    add_child(p)
    loops[id]=p
    p.play()
    return p

func init(root):
    world=root
    random.seed=405
    for id in ["wind","birds","insects","rain","quiet","courtyard","fountain","letters","airport","nocturne","tires","rotor","engine","bus","drift"]:loop(id)
    for i in 18:
        var p=AudioStreamPlayer.new()
        add_child(p)
        oneshots.append(p)
    for i in 10:
        var s=AudioStreamPlayer3D.new()
        s.unit_size=4.2
        s.max_distance=92.
        s.attenuation_filter_cutoff_hz=6100.
        add_child(s)
        spatial.append(s)
    for i in 4:
        var s=AudioStreamPlayer3D.new()
        s.unit_size=4.5
        s.max_distance=48.
        s.attenuation_filter_cutoff_hz=4700.
        s.volume_db=-80.
        add_child(s)
        engines.append(s)
    if world.player:
        var p=world.player
        shoes.init(self)
        p.footfall.connect(foot)
        p.landed.connect(touchdown)
        p.collided.connect(func():emit("bump",.27,random.randf_range(.91,1.12)))
    preference()
    limiter.ceiling_db=-1.32
    limiter.release=.156
    AudioServer.add_bus_effect(0,limiter)
    if world.testing and "--monitor-audio" in OS.get_cmdline_user_args():
        meter=AudioEffectCapture.new()
        capture_mix="--save-mix" in OS.get_cmdline_user_args()
        meter.buffer_length=1.2
        AudioServer.add_bus_effect(0,meter)

func preference():
    amount=world.archive.preference.volume
    score=world.archive.preference.music
    music_on=world.archive.preference.radio
    AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.00001,amount)))

func emit(id:String,gain:=.32,pitch:=1.):
    if oneshots.is_empty():return
    var player=oneshots[shot_index]
    shot_index=(shot_index+1)%oneshots.size()
    player.stream=clip(id)
    player.volume_db=linear_to_db(maxf(.00001,gain))
    player.pitch_scale=pitch
    player.play()
    sound_ids+=1

func at(id:String,where:Vector3,gain:=.33,pitch:=1.,reach:=65.):
    if spatial.is_empty():return
    var s=spatial[scene_index]
    scene_index=(scene_index+1)%spatial.size()
    s.stream=clip(id)
    s.global_position=where
    s.max_distance=reach
    s.unit_size=(7. if id.begins_with("court_") else 4.) if reach<122. else 42.
    s.volume_db=linear_to_db(maxf(.00001,gain))
    s.pitch_scale=pitch
    s.play()
    sound_ids+=1

func foot(fast:bool,impact:=.0):
    shoes.contact(fast,impact)
    last_soil=shoes.last_type
    footsteps=shoes.total

func touchdown(impact:float):
    if world.player.mode in [1,2]:
        if impact>2.11:
            emit("bump",clampf(impact*.015,.042,.214),1.23 if world.player.mode==1 else .78)
        return
    if impact>1.97:foot(false,impact)

func ring():
    if horn_lock>0.:return
    horn_lock=.8
    if world.player.mode==1:
        if world.player.vehicle.electric:emit("horn",.131,1.55)
        else:emit("cycle",.254)
    elif world.player.mode==2:emit("horn",.23)
    else:emit("ding",.13,1.11)

func next_station():
    var value=radio+1
    if value>2:value=-1
    radio=value
    music_on=radio>=0
    world.archive.preference.radio=music_on
    world.announce("校园电台   ·   "+(radio_names[radio] if radio>=0 else "静音"))
    emit("click",.1)

func fade(id:String,gain:float,dt:float,k:=3.4):
    var p=loops[id]
    var a=db_to_linear(p.volume_db)
    var v=lerpf(a,maxf(0.,gain),1.-exp(-dt*k))
    p.volume_db=linear_to_db(maxf(.00001,v))
    p.stream_paused=v<.000035 and gain<.00001

func position_engines(dt:float,eye:Vector3,level:float):
    var close=[]
    for driver in world.traffic.cars:
        var d=driver.origin.distance_squared_to(eye)
        if d<1380.:close.append([d,driver])
    close.sort_custom(func(a,b):return a[0]<b[0])
    for i in engines.size():
        var s=engines[i]
        if i>=close.size():
            s.volume_db=move_toward(s.volume_db,-80.,dt*67.)
            if s.volume_db< -75.:s.stop()
            continue
        var car=close[i][1]
        var base=clip("bus" if car.rig.is_bus else "engine")
        if not s.playing or s.stream!=base:
            s.stream=base
            s.play(random.randf_range(.0,1.99))
        s.global_position=car.origin+Vector3.UP*.74
        s.pitch_scale=.56+.071*car.speed
        s.volume_db=linear_to_db(.00001+level*(.051+.014*car.speed))

func _process(dt):
    if not world or not world.player:return
    t+=dt
    horn_lock=maxf(0.,horn_lock-dt)
    var hero=world.player
    var eye=world.camera.global_position
    var env=world.atmosphere
    var indoor=world.climate.inside(eye)
    var playing=world.screen in ["play","photo","bus"]
    var live=(1. if playing else .37)
    var dive=world.tide.wet
    fade("drift",.287*live if dive else .0,dt,6.8)
    var amb=live*(.21 if indoor else 1.)*(.095 if dive else 1.)
    var active=1. if not world.frozen else .36
    var near_pool=1.-smoothstep(5.,59.,eye.distance_to(Vector3(.0,.38,15.)))
    var close_people=0
    for resident in world.people.live:
        if eye.distance_squared_to(resident.where)<728.:close_people+=1
    var flight=hero.mode==3
    var wind=(.033+.02*world.climate.wind)*amb
    if flight:wind+=.12*active
    var quiet=(.029 if indoor else .009)
    var rain=env.rain*.28*amb
    fade("wind",wind,dt)
    fade("quiet",quiet*live,dt)
    fade("rain",rain,dt)
    fade("fountain",.122*near_pool*amb if world.climate.jet_obj.visible else .0,dt)
    fade("courtyard",(.014+minf(.077,.0066*close_people))*live*(.61 if indoor else 1.)*(1.0-.8*env.darkness),dt)
    fade("insects",.083*env.darkness*(1.-env.rain)*amb*(1.-env.snowfall),dt)
    fade("birds",(.023 if world.athletics.active else .071)*(1.-env.rain)*(1.-env.darkness)*amb*(1.-env.snowfall*.63),dt)
    var speed=absf(hero.ground_speed)
    fade("tires",.087*smoothstep(0.,8.,speed)*active if hero.mode==1 else .0,dt)
    loops.tires.pitch_scale=clampf(.48+speed*.091,.48,1.82)
    var e_mode=hero.mode==1 and hero.vehicle.electric
    fade("engine",(.05+.047*smoothstep(0.,9.,speed))*active if hero.mode==2 else (.042*active*smoothstep(.2,5.,speed) if e_mode else .0),dt)
    loops.engine.pitch_scale=clampf(1.23+speed*.093,1.23,2.7) if e_mode else clampf(.62+speed*.052,.62,1.96)
    var rotor_on=flight and (not hero.school.active or not hero.school.m.failed)
    fade("rotor",.084*active if rotor_on else .0,dt)
    loops.rotor.pitch_scale=(.59+.93*hero.vehicle.rpm) if hero.school.active else .65+.021*speed
    fade("bus",.068 if world.screen=="bus" else .0,dt)
    var channel=radio if radio>=0 else (1 if flight or hero.mode==2 else (2 if env.darkness>.54 else 0))
    var mix=score*(.38 if world.screen=="title" else .186)
    if world.screen in ["talk","journal","pause","map","settings"]:mix*=.56
    if world.athletics.active:mix*=.72
    if dive:mix*=.44
    if world.projection and world.projection.active:mix*=1.-world.projection.gain
    if world.screen=="piano" or not music_on:mix=0.
    for i in 3:fade(["letters","airport","nocturne"][i],mix if i==channel else .0,dt,1.25)
    var hr=floori(env.clock)
    if hr!=hour and hr>=7 and hr<=21 and hour>=0 and env.clock-hr<.012 and playing:
        at("century",Vector3(6.9,3.6,253.5),.58,1.,477.)
    hour=hr
    position_engines(dt,eye,amb)
    if meter:
        var frames=meter.get_frames_available()
        if frames>0:
            var b=meter.get_buffer(frames)
            if capture_mix and sample_frames<AudioServer.get_mix_rate()*240:
                pcm.append_array(b.to_byte_array())
            sample_frames+=frames
            for i in range(b.size()):measured=maxf(measured,maxf(absf(b[i].x),absf(b[i].y)))


func resume_for_shutdown():
    set_process(false)
    for p in loops.values()+oneshots+spatial+engines:
        p.volume_db=-80.
        p.stream_paused=false

func shutdown():
    set_process(false)
    shoes.stop()
    for p in loops.values()+oneshots+spatial+engines:
        p.stream_paused=false
        p.stop()
        p.stream=null
    bank.clear()
    for i in range(AudioServer.get_bus_effect_count(0)-1,-1,-1):
        if AudioServer.get_bus_effect(0,i) in [meter,limiter]:AudioServer.remove_bus_effect(0,i)
    meter=null

