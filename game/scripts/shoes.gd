extends RefCounted
## Foot contact router. The small atlas comes from the actual material IDs in
## the outdoor mesh. Multiple levels at the same XZ use live interior data.
const SIDE=4352
const TYPES=["stone","grass","earth","road","rubber","stone","wood","hall"]
var ground:PackedByteArray
var voices:Dictionary={}
var world
var output=[]
var next_voice=0
var previous={}
var rng=RandomNumberGenerator.new()
var last_contact=-2000
var last_type=""
var last_take=-1
var last_pose=-1
var total=0
var landings=0
var min_gap:=50.
var side=1.
var trace=[]

func init(sound):
    world=sound.world
    rng.seed=2491
    ground=FileAccess.get_file_as_bytes("res://world/shoes.bin").decompress(SIDE*SIDE,FileAccess.COMPRESSION_DEFLATE)
    var f=FileAccess.open("res://sound/shoes.bin",FileAccess.READ)
    if f.get_buffer(4).get_string_from_ascii()!="SHO1" or ground.size()!=SIDE*SIDE:
        push_error("Bad footstep data")
        return
    var rate=f.get_32()
    for group in f.get_32():
        var mat=f.get_buffer(f.get_32()).get_string_from_ascii()
        var events=[]
        for event in 3:
            var takes=[]
            for i in f.get_32():
                var stream=AudioStreamWAV.new()
                stream.format=AudioStreamWAV.FORMAT_16_BITS
                stream.mix_rate=rate
                stream.data=f.get_buffer(f.get_32()*2)
                takes.append(stream)
            events.append(takes)
        voices[mat]=events
    for i in 6:
        var player=AudioStreamPlayer.new()
        sound.add_child(player)
        output.append(player)

func surface(at:Vector3)->String:
    if world.interiors.in_stacks(at):
        if absf(at.x-118.)<5.54 and at.z<-21.75 and at.z>=-34.35 and at.y>=.1 and at.y<5.72:
            var y=.124+(-21.75-at.z)*5.476/12.6
            if absf(y-at.y)<.53:return "wood"
        if at.y>26. and at.y<26.46:return "wood"
        return "hall"
    var indoor=world.climate.inside(at)
    if indoor and at.x>244. and at.x<300. and at.z>273. and at.z<356.:
        if at.z>311. or absf(at.z-282.2)<4.48:return "wood"
        return "rubber"
    if indoor and world.wings.locate(at)>=0:return "hall"
    var x=roundi(at.x*4.)+2176
    var z=roundi(at.z*4.)+2176
    if x<0 or x>=SIDE or z<0 or z>=SIDE:return "earth"
    var id=ground[z*SIDE+x]
    if not indoor:
        if world.atmosphere.snowfall>.37:return "snow"
        if world.atmosphere.wet>.6 and id in [3,4,5]:return "wet"
    return TYPES[id]

func contact(fast:bool,impact:=.0):
    var person=world.player
    if not person or person.mode!=0 or person.water.active or output.is_empty():return
    var air=impact>1.97
    var speed=absf(person.ground_speed)
    if not air and speed<.25:return
    var now=Engine.get_physics_frames()
    var gap=float(now-last_contact)/Engine.physics_ticks_per_second
    if gap<(.135 if air else .169 if last_pose==2 else .144):return
    # Only the contacting foot samples the surface near material boundaries.
    var point=person.global_position+person.right(person.heading)*(.104*side)
    var kind=surface(point)
    var gait=2 if air else (1 if fast or speed>3.13 else 0)
    var takes=voices[kind][gait]
    var group=kind+str(gait)
    var recent=previous.get(group,[])
    var idx=rng.randi_range(0,takes.size()-1)
    while recent.has(idx):idx=(idx+1)%takes.size()
    recent.append(idx)
    if recent.size()>mini(3,takes.size()-1):recent.pop_front()
    previous[group]=recent
    var amp=.101+.036*smoothstep(.86,3.,speed)
    if fast:amp=.157
    if person.crouching:amp*=.44
    if air:amp=lerpf(.115,.265,smoothstep(2.,8.,impact))
    if not person.steps.ramp.is_empty() and not air:amp*=.82
    if kind in ["grass","wet","snow"]:amp*=.79
    amp*=world.archive.preference.steps*1.29*rng.randf_range(.91,1.04)
    if amp>.0001:
        var audio=output[next_voice]
        next_voice=(next_voice+1)%output.size()
        audio.stream=takes[idx]
        audio.volume_db=linear_to_db(amp)
        audio.pitch_scale=rng.randf_range(.962,1.029)+side*.009+.025*smoothstep(3.,7.,speed)
        audio.play()
    last_take=idx
    last_type=kind
    last_pose=gait
    min_gap=minf(min_gap,gap)
    last_contact=now
    side=-side
    total+=1
    if air:landings+=1
    if world.testing and trace.size()<8192:
        trace.append([now,kind,gait,idx,snappedf(speed,.001),snappedf(amp,.001)])

func stop():
    for voice in output:
        voice.stop()
        voice.stream=null
    output.clear()
    voices.clear()

