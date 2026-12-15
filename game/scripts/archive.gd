extends RefCounted
## Three independent local journeys. Writes use a checked temporary file and
## retain the preceding revision. An interrupted commit cannot empty the slot.
const FORMAT=2
const DEFAULTS={
    "quality":2,"volume":.72,"music":.55,"steps":.72,"sensitivity":1.0,"invert":false,
    "scale":1.0,"vsync":true,"fullscreen":false,"hud":true,"time_scale":1.,
    "weather":true,"slot":1,"captions":true,"radio":true,"raytrace":false,
    "photo_grid":true,"shadows":true,"motion":true,"height":900}
var directory:=""
var preference:Dictionary=DEFAULTS.duplicate(true)
var backup_mode=false
var writable:=false
var isolated:=false
var slot:=1
var error_info:=""
var current:Dictionary={}
var recovered=false
var root
var memory_only:={}
var last_written:=0
var sequence:=0

func probe(path:String)->bool:
    if DirAccess.make_dir_recursive_absolute(path)!=OK:return false
    var name_=path.path_join("test_"+str(OS.get_process_id())+".probe")
    var handle=FileAccess.open(name_,FileAccess.WRITE)
    if not handle:return false
    handle.store_line("沙河")
    handle.flush()
    var ok=handle.get_error()==OK
    handle.close()
    if ok:ok=FileAccess.get_file_as_string(name_).strip_edges()=="沙河"
    DirAccess.remove_absolute(name_)
    return ok

func initialise(world,args):
    root=world
    isolated=world.testing or world.preview or "--profile" in args
    var name_="local"
    if isolated:
        name_="test_session"
        if "--profile" in args:
            var index=args.find("--profile")+1
            if index<args.size():name_="qa_"+args[index].validate_filename().left(30)
    var primary=OS.get_user_data_dir().path_join(name_)
    var base=OS.get_executable_path().get_base_dir()
    if OS.has_feature("editor"):base=ProjectSettings.globalize_path("res://../.cache").simplify_path()
    var portable=base.path_join("WindLetters_Data").path_join(name_)
    if "--portable" in args or FileAccess.file_exists(base.path_join("portable.txt")):
        var tmp=primary
        primary=portable
        portable=tmp
    directory=primary
    if probe(primary):writable=true
    elif probe(portable):
        writable=true
        directory=portable
        backup_mode=true
    if not writable:error_info="当前位置无法写入，进度只在本次游戏中有效"
    print("Profile storage | ",directory," ",writable," alternate=",backup_mode)
    var options=read("options")
    for key in preference:
        if not options.has(key):continue
        var v=options[key]
        if typeof(preference[key])==TYPE_INT and (v is float or v is int):
            preference[key]=int(v)
        elif typeof(preference[key])==typeof(v):preference[key]=v
    preference.quality=clampi(preference.quality,0,3)
    preference.volume=clampf(preference.volume,0.,1.)
    preference.steps=clampf(preference.steps,0.,1.)
    preference.music=clampf(preference.music,0.,1.)
    preference.scale=clampf(preference.scale,.5,1.25)
    preference.sensitivity=clampf(preference.sensitivity,.35,2.5)
    preference.time_scale=clampf(preference.time_scale,0.,4.)
    slot=clampi(preference.slot,1,3)
    current=read(slot_name())
    album_dir()
    return preference

func slot_name(i:int=-1)->String:return "journey_%d"%(slot if i<0 else i)
func album_dir()->String:
    var path=directory.path_join("album_%d"%slot)
    if writable:DirAccess.make_dir_recursive_absolute(path)
    return path

func select(id:int)->Dictionary:
    slot=clampi(id,1,3)
    preference.slot=slot
    current=read(slot_name())
    album_dir()
    store_preferences()
    return current

func decode(path:String)->Dictionary:
    if not FileAccess.file_exists(path):return {}
    var handle=FileAccess.open(path,FileAccess.READ)
    if not handle:return {}
    var data=handle.get_as_text()
    handle.close()
    var parser=JSON.new()
    if parser.parse(data)!=OK or not (parser.data is Dictionary):return {}
    var wrapped:Dictionary=parser.data
    if wrapped.get("format",0)!=FORMAT:return {}
    var body=wrapped.get("payload","")
    if not (body is String) or body.sha256_text()!=wrapped.get("sha256",""):return {}
    if parser.parse(body)!=OK or not (parser.data is Dictionary):return {}
    return parser.data

func read(key:String)->Dictionary:
    if not writable:return memory_only.get(key,{}).duplicate(true)
    var path=directory.path_join(key+".json")
    var result=decode(path)
    if not result.is_empty():return result
    for ext in [".tmp",".bak"]:
        result=decode(path+ext)
        if not result.is_empty():
            recovered=true
            return result
    return {}

func failure()->bool:
    error_info="保存失败，请检查磁盘空间或目录权限"
    return false

func write(key:String,data:Dictionary)->bool:
    memory_only[key]=data.duplicate(true)
    if not writable:return false
    var path=directory.path_join(key+".json")
    var body=JSON.stringify(data,"",true,true)
    var wrapper={"format":FORMAT,"payload":body,"sha256":body.sha256_text()}
    var file=FileAccess.open(path+".tmp",FileAccess.WRITE)
    if not file:return failure()
    file.store_string(JSON.stringify(wrapper))
    file.flush()
    var ok=file.get_error()==OK
    file.close()
    if not ok or decode(path+".tmp").is_empty():return failure()
    if FileAccess.file_exists(path):
        if not decode(path).is_empty():
            if FileAccess.file_exists(path+".bak"):DirAccess.remove_absolute(path+".bak")
            if DirAccess.rename_absolute(path,path+".bak")!=OK:return failure()
        else:
            var hold=path+".damaged_"+str(Time.get_ticks_usec())
            if DirAccess.rename_absolute(path,hold)!=OK:return failure()
    if DirAccess.rename_absolute(path+".tmp",path)!=OK:
        if not FileAccess.file_exists(path) and FileAccess.file_exists(path+".bak"):
            DirAccess.rename_absolute(path+".bak",path)
        return failure()
    error_info=""
    return true

func store_preferences()->bool:return write("options",preference)
func commit(data:Dictionary)->bool:
    current=data.duplicate(true)
    current.stamp=Time.get_datetime_string_from_system(false,true)
    var ok=write(slot_name(),current)
    if ok:last_written=Time.get_ticks_msec()
    return ok

func photo_path()->String:
    sequence+=1
    var stamp=Time.get_datetime_string_from_system().replace(":","").replace("-","").replace("T","_")
    var name_="SHAHE_%s_%04d.png"%[stamp,sequence]
    while FileAccess.file_exists(album_dir().path_join(name_)):
        sequence+=1
        name_="SHAHE_%s_%04d.png"%[stamp,sequence]
    return album_dir().path_join(name_)

