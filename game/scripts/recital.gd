extends RefCounted
## Concert grand. MIDI 21..108, with a sliding 15-key computer keyboard.
## The model, fingers, UI, polyphonic mixer and recorder all use the same
## pitch. Keyboard and pointer owners are separate for overlapping notes.
const SCALE=[0,2,4,5,7,9,11,12,14,1,3,6,8,10,13]
const BLACK=[0,1,3,4,5,7]
const NAMES=["C","C#","D","D#","E","F","F#","G","G#","A","A#","B"]
const MAX_TIME=120000
const MAX_EVENTS=5000
const COLORS=[Color("f9f5eb"),Color("181821")]
var world
var holder:Node3D
var model=[]
var travel=[]
var pool=[]
var sounds={}
var shift=0
var angle=0
var down={}
var owners={}
var pedal=false
var pointer=false
var finger=-1
var last_pitch=-1
var last_slot=-1
var hits=0
var played=[]
var black_hits=0
var rec=false
var replay=false
var score=[]
var clock=0.
var cursor=0
var flash=0.
var status=""
var saved_file=""
var previous_slot=-1
var clip_path=""

func setup(root):
    world=root
    holder=Node3D.new()
    holder.name="TheatreKeys"
    holder.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
    world.add_child(holder)
    holder.position=world.moments.piano_pos+Vector3(0.,.005,-1.12)
    var meshes=[]
    for kind in 2:
        var key=BoxMesh.new()
        key.size=Vector3(.02665,.022,.238) if kind==0 else Vector3(.016,.028,.156)
        var mat=StandardMaterial3D.new()
        mat.albedo_color=COLORS[kind]
        mat.roughness=.213 if kind==1 else .31
        key.material=mat
        meshes.append(key)
    var index=0
    for n in range(21,109):
        var black=is_black(n)
        var key=MeshInstance3D.new()
        key.mesh=meshes[1 if black else 0]
        key.visibility_range_end=27.
        key.name="Key_%02d"%n
        var center=(index-25.5-(.5 if black else 0.))*.0282
        var hinge=Vector3(center,.79 if black else .767,.336)
        var lever=.08 if black else .116
        key.position=hinge+Vector3.BACK*lever
        if not black:index+=1
        holder.add_child(key)
        model.append([key,hinge,lever])
        travel.append(0.)
    for i in 28:
        var p=AudioStreamPlayer.new()
        world.sound.add_child(p)
        pool.append({"voice":p,"pitch":-1,"age":.0,"gain":.0,"release":false})

func load_strings():
    if not sounds.is_empty():return
    for i in 9:sounds[60+SCALE[i]]=world.sound.clip("note%d"%i)
    var f=FileAccess.open("res://sound/strings.bin",FileAccess.READ)
    if f.get_buffer(4).get_string_from_ascii()!="KEYS":return
    while f.get_position()+8<=f.get_length():
        var n=f.get_32()
        var blob=f.get_buffer(f.get_32())
        sounds[n]=AudioStreamOggVorbis.load_from_buffer(blob)

func begin():
    load_strings()
    shift=0
    angle=0
    last_slot=-1
    last_pitch=-1
    hits=0
    black_hits=0
    played=[]
    rec=false
    replay=false
    status=""
    flash=0.
    release_all()
    if previous_slot==world.archive.slot:return
    saved_file=""
    previous_slot=world.archive.slot
    score=[]
    clip_path=world.archive.directory.path_join("recital-%d.json"%previous_slot)
    var f=FileAccess.open(clip_path,FileAccess.READ)
    if f and f.get_length()<400000:
        var notes=JSON.parse_string(f.get_as_text())
        if notes is Array and notes.size()<=MAX_EVENTS+100:
            for event in notes:
                if not event is Array or event.size()!=3 or not (event[0] is float and event[1] is float and event[2] is float):continue
                var when=clampi(int(event[0]),0,MAX_TIME)
                if event[1]!=64 and event[1]!=128 and event[1]!=144:continue
                if event[1]!=64 and (event[2]<21 or event[2]>108):continue
                score.append([when,int(event[1]),int(event[2])])

func leave():
    if rec:finish_recording()
    replay=false
    release_all()
    for v in pool:
        v.release=true
    for i in model.size():
        if travel[i]>.0:move_key(i,0.)

func shutdown():
    release_all()
    for v in pool:
        v.voice.stop()
        v.voice.stream=null
    pool.clear()
    sounds.clear()

func is_black(n:int)->bool:return (n%12) in [1,3,6,8,10]
func pitch(k:int)->int:return 60+shift*12+SCALE[k]
func enabled(k:int)->bool:return pitch(k)>=21 and pitch(k)<=108
func note_name(n:int)->String:return NAMES[n%12]+str(floori(n/12.)-1)
func held(k:int)->bool:return down.has(pitch(k))
func slot_of(midi:int)->int:return SCALE.find(midi-60-shift*12)

func view(id:int):
    angle=posmod(id,3)
    var at=world.moments.piano_pos
    var cam=world.camera
    cam.global_position=at+[Vector3(2.28,1.79,.89),Vector3(0.,2.076,-.444),Vector3(-1.58,1.31,.66)][angle]
    cam.look_at(at+[Vector3(-.02,.83,-.39),Vector3(0.,.845,-.478),Vector3(0.,.94,-.36)][angle])
    cam.fov=[49.,48.,46.][angle]
    cam.reset_physics_interpolation()

func input(k:int,pressed:bool):
    var slot=world.moments.SCALE_KEYS.find(k)
    if slot>=0:
        if pressed:
            if not owners.has(k) and enabled(slot):press(slot,k)
        else:release(k)
    elif k==KEY_SHIFT:
        set_pedal(pressed)
    elif pressed:
        match k:
            KEY_Z,KEY_X:transpose(-1 if k==KEY_Z else 1)
            KEY_V:view(angle+1)
            KEY_R:record_toggle()
            KEY_P:replay_toggle()
            KEY_SPACE,KEY_ESCAPE:world.moments.leave_piano()

func transpose(direction:int):
    if replay:return
    shift=clampi(shift+direction,-4,3)
    for i in 15:world.moments.piano_times[i]=.0

func release_all():
    pointer=false
    finger=-1
    for key in owners.keys():release(key)
    for n in down.keys():note_off(n)
    set_pedal(false)

func drag(k:int):
    if k==finger:return
    release(-1)
    finger=k
    if k>=0 and enabled(k):press(k,-1)

func press(slot:int,owner:int):
    if replay:
        replay=false
        release_all()
    owners[owner]=pitch(slot)
    if not down.has(pitch(slot)):
        note_on(pitch(slot),true)

func release(owner:int):
    if not owners.has(owner):return
    var n=owners[owner]
    owners.erase(owner)
    if n not in owners.values():note_off(n)

func note_on(n:int,live:bool):
    if not sounds.has(n) or down.has(n):return
    down[n]=true
    last_pitch=n
    var slot=slot_of(n)
    last_slot=slot
    hits+=1
    if is_black(n):black_hits+=1
    if not n in played:played.append(n)
    if slot>=0:
        world.moments.piano_times[slot]=.46
        if live:world.moments.check_melody(slot)
    world.player.figure.strike(model[n-21][1].x,is_black(n))
    if rec:score.append([roundi(clock),144,n])
    var pick=null
    var rank=-1.
    for v in pool:
        if v.pitch==n:v.release=true
        if v.pitch<0:
            if not pick or rank<100.:pick=v
            rank=100.
            continue
        var priority=(10. if v.release else 0.)+v.age
        if priority>rank:
            rank=priority
            pick=v
    var voice:AudioStreamPlayer=pick.voice
    pick.pitch=n
    pick.release=false
    pick.age=.0
    pick.gain=.395/(1.+.12*(down.size()-1))*(1.-.337*smoothstep(76.,108.,n))
    voice.stream=sounds[n]
    voice.volume_db=linear_to_db(pick.gain)
    voice.play()
    world.sound.sound_ids+=1
    world.sound.last_note=world.sound.t

func note_off(n:int):
    if not down.has(n):return
    down.erase(n)
    if rec:score.append([roundi(clock),128,n])
    if not pedal:
        for v in pool:
            if v.pitch==n:v.release=true

func set_pedal(value:bool):
    if pedal==value:return
    pedal=value
    if rec:score.append([roundi(clock),64,127 if value else 0])
    if not pedal:
        for v in pool:
            if not down.has(v.pitch):v.release=true

func move_key(i:int,value:float):
    travel[i]=value
    var spec=model[i]
    var key:MeshInstance3D=spec[0]
    key.rotation.x=value*.052
    key.position=spec[1]+key.basis.z*spec[2]

func update(dt:float):
    for v in pool:
        if v.pitch<0:continue
        v.age+=dt
        if v.release and v.age>.138:
            v.gain*=exp(-dt*(5.48 if world.screen=="piano" else 12.))
            v.voice.volume_db=linear_to_db(maxf(.00001,v.gain))
        if v.gain<.00039 or not v.voice.playing:
            v.voice.stop()
            v.pitch=-1
    if world.screen!="piano":return
    if rec or replay:clock=minf(MAX_TIME,clock+dt*1000.)
    if rec and (clock>=MAX_TIME or score.size()>=MAX_EVENTS):finish_recording()
    if replay:
        while cursor<score.size() and score[cursor][0]<=clock:
            var event=score[cursor]
            var value=int(event[2])
            cursor+=1
            match int(event[1]):
                144:
                    if slot_of(value)<0:shift=clampi(floori(value/12.)-5,-4,3)
                    note_on(value,false)
                128:note_off(value)
                64:set_pedal(value>0)
        if cursor>=score.size():
            replay=false
            release_all()
            notify("回放结束")
    flash=maxf(.0,flash-dt)
    for i in 88:
        var n=i+21
        var slot=slot_of(n)
        var pressed=down.has(n) or (slot>=0 and world.moments.piano_times[slot]>.354)
        if not pressed and travel[i]==.0:continue
        move_key(i,move_toward(travel[i],1. if pressed else 0.,dt*(24. if pressed else 10.)))

func notify(message:String):
    status=message
    flash=3.7

func record_toggle():
    if rec:
        finish_recording()
        return
    if replay:replay=false
    release_all()
    score=[]
    saved_file=""
    clock=0.
    rec=true

func replay_toggle():
    if rec:finish_recording()
    release_all()
    if replay:
        replay=false
        return
    if score.is_empty():
        notify("按 R 录下第一段旋律")
        return
    clock=0.
    cursor=0
    replay=true

func finish_recording():
    release_all()
    rec=false
    if score.is_empty():
        notify("没有录到音符")
        return
    var file=FileAccess.open(clip_path,FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify(score))
        file.close()
    var folder=world.archive.directory.path_join("Music")
    DirAccess.make_dir_recursive_absolute(folder)
    var stamp=Time.get_datetime_string_from_system().replace(":","-")
    var path=folder.path_join("Shahe-%d-%s.mid"%[world.archive.slot,stamp])
    var count=1
    while FileAccess.file_exists(path):
        count+=1
        path=folder.path_join("Shahe-%d-%s-%d.mid"%[world.archive.slot,stamp,count])
    if write_midi(path):
        saved_file=path
        notify("已保存到旅程目录  /  Music")
    else:notify("MIDI 写入失败，仍可在琴前回放")

# Format 0. With 500 ticks/quarter at 120 BPM, one tick is one millisecond.
func write_midi(path:String)->bool:
    var f=FileAccess.open(path,FileAccess.WRITE)
    if not f:return false
    var track=PackedByteArray([0,255,81,3,7,161,32,0,192,0])
    var prev=0
    for event in score:
        var delta=maxi(0,int(event[0])-prev)
        prev=int(event[0])
        var q=PackedByteArray([delta&127])
        while delta>127:
            delta=delta>>7
            q.insert(0,(delta&127)|128)
        track.append_array(q)
        if event[1]==64:track.append_array(PackedByteArray([176,64,event[2]]))
        else:track.append_array(PackedByteArray([event[1],event[2],81 if event[1]==144 else 0]))
    track.append_array(PackedByteArray([0,255,47,0]))
    f.big_endian=true
    f.store_buffer("MThd".to_ascii_buffer())
    f.store_32(6)
    f.store_16(0)
    f.store_16(1)
    f.store_16(500)
    f.store_buffer("MTrk".to_ascii_buffer())
    f.store_32(track.size())
    f.store_buffer(track)
    f.flush()
    var result=f.get_error()==OK
    f.close()
    return result

