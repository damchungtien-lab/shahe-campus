extends Node
## Repeatable end-to-end input tests. Simulates keyboard events through the same
## dispatcher and physics loop as real play, even in an unfocused test window.
const Blocks=preload("res://scripts/blocks.gd")
var world
var p
var results=[]
var keys=[]
var failures=0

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
    var job=JSON.parse_string(FileAccess.get_file_as_string(path))
    for i in 12:await get_tree().physics_frame
    for item in job:
        if item.has("pos"):
            p.teleport(Blocks.position3(item.pos),deg_to_rad(item.get("heading",180.)))
            await get_tree().physics_frame
        if item.has("time"):
            world.atmosphere.clock=item.time
            world.atmosphere.update_lighting()
        if item.has("key"):
            key(item.key,true)
            key(item.key,false)
        if item.has("yaw"):
            p.since_look=-15.
            p.view_yaw=deg_to_rad(item.yaw)
        if item.has("pitch"):p.view_pitch=deg_to_rad(item.pitch)
        if item.has("zoom"):p.zoom=item.zoom
        if item.has("keys"):
            for last in keys: key(last,false)
            keys=item.keys
            for k in keys:key(k,true)
        var start=p.position
        var ms=Time.get_ticks_msec()
        var frames=Engine.get_frames_drawn()
        for i in int(item.get("ticks",36)):await get_tree().physics_frame
        await RenderingServer.frame_post_draw
        var fps=(Engine.get_frames_drawn()-frames)*1000./maxi(1,Time.get_ticks_msec()-ms)
        var row={"id":item.get("id",""),"pos":[p.position.x,p.position.y,p.position.z],"mode":p.mode,"speed":p.ground_speed,"move":start.distance_to(p.position),"yaw":rad_to_deg(p.heading),"game_fps":fps,"ground":p.is_on_floor(),"photo":p.photo,"ok":true}
        if item.has("expect"):
            for k in item.expect:
                var expected=item.expect[k]
                if expected is Array:row.ok=row.ok and row[k]>=expected[0] and row[k]<=expected[1]
                else:row.ok=row.ok and row[k]==expected
            if not row.ok:failures+=1
        if item.has("path"):
            var saved=get_viewport().get_texture().get_image().save_png(item.path)
            if saved!=OK:push_error("Couldn't save test image "+item.path)
        results.append(row)
        print("QA ",JSON.stringify(row))
    for k in keys:key(k,false)
    var out=FileAccess.open(path+".result.json",FileAccess.WRITE)
    out.store_string(JSON.stringify(results,"  "))
    out.close()
    print("INPUT TEST ",results.size()," phases, ",failures," failures")
    get_tree().quit(1 if failures else 0)
