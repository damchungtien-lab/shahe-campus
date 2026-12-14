extends Node
## Public pages only. Each source has its own validity and refresh interval.
const URLS = [
    "https://lib.buaa.edu.cn/app/custom/bjhkhtdxtsg_sjtj/index.html",
    "https://www.buaa.edu.cn/info/1065/1757.htm",
    "https://www.buaa.edu.cn/info/1065/1762.htm"]
const MAX_AGE = 600
const OFFSET = 28800
const KEYS = {"座位":"SPACE_SEAT","研讨间":"SPACE_ROOM","寄存柜":"SPACE_LOCKER","在馆":"SPACE_IN_LIBRARY"}
const ROUTES = ["沙河校区→学院路校区","学院路校区→沙河校区","沙河校区→地铁沙河站","地铁沙河站→沙河校区"]
var enabled := false
var library := {}
var meals := {}
var buses := {}
var status := ["未连接","未连接","未连接"]
var requests := []
var due := [0,0,0]
var local := 0
var minute := 0
var weekday := 0
var stamp := ""
var last_second := -1

func _ready():
    for i in URLS.size():
        var req := HTTPRequest.new()
        add_child(req)
        req.timeout=10.
        req.body_size_limit=524288
        req.max_redirects=0
        req.request_completed.connect(receive.bind(i))
        requests.append(req)
    update_time()

func update_time():
    local=int(Time.get_unix_time_from_system())+OFFSET
    minute=posmod(local,86400)/60
    weekday=Time.get_date_dict_from_unix_time(local).weekday
    stamp=Time.get_datetime_string_from_unix_time(local,true).left(16)

func toggle():
    enabled=not enabled
    if enabled:
        last_second=-1
        _process(0.)
    else:
        for i in requests.size():
            requests[i].cancel_request()
            if status[i]=="正在读取":
                due[i]=0
                status[i]="未连接"

func _process(_dt):
    var now:=int(Time.get_unix_time_from_system())
    if now==last_second:return
    last_second=now
    update_time()
    if not enabled:return
    for key in library.keys():
        if not fresh(library[key].time,local):
            library.erase(key)
            status[0]="部分统计过期"
    var ticks:=Time.get_ticks_msec()
    for i in requests.size():
        if ticks<due[i]:continue
        due[i]=ticks+(120000 if i==0 else 21600000)
        status[i]="正在读取"
        if requests[i].request(URLS[i])!=OK:failed(i)

func failed(i:int):
    due[i]=Time.get_ticks_msec()+(120000 if i==0 else 600000)
    status[i]="更新失败" if i==0 else "日常表读取失败"
    if i==1:meals={}
    if i==2:buses={}

func receive(result:int,code:int,_headers,body:PackedByteArray,i:int):
    if not enabled:return
    if result!=HTTPRequest.RESULT_SUCCESS or code!=200:
        failed(i)
        return
    update_time()
    var html:=body.get_string_from_utf8()
    var data:Dictionary
    match i:
        0:data=parse_library(html,local)
        1:data=parse_meals(html)
        2:data=parse_buses(html)
    if data.is_empty():
        failed(i)
        return
    status[i]="读取于 "+stamp.right(5)
    match i:
        0:
            library=data
            if not data.has("座位"):status[i]="座位数据不可用"
            else:print("Library Shahe ",data["座位"])
        1:meals=data
        2:buses=data
    print("Campus service ",i," entries ",data.size())

static func fresh(t:int,now:int)->bool:
    return t>0 and t<=now+90 and now-t<=MAX_AGE

static func count_ok(v)->bool:
    return typeof(v) in [TYPE_INT,TYPE_FLOAT] and v>=0 and v<=50000 and floor(v)==v

static func parse_library(html:String,now:int)->Dictionary:
    var re:=RegEx.create_from_string('(?is)<script[^>]*id="sjtj-data"[^>]*>(.*?)</script>')
    var found:=re.search(html)
    if not found:return {}
    var parser:=JSON.new()
    if parser.parse(found.get_string(1))!=OK or not parser.data is Dictionary:return {}
    var meta=parser.data.get("meta")
    var space=parser.data.get("space")
    if not meta is Dictionary or not space is Dictionary or not meta.get("sources") is Dictionary:return {}
    var out:={}
    var timestamp:=RegEx.create_from_string("^[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01]) ([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]$")
    for key in KEYS:
        var source=meta.sources.get(KEYS[key])
        if not source is Dictionary or source.get("status")!="SUCCESS" or source.get("hasData")!=true:continue
        var date=source.get("dataTime")
        if not date is String or not timestamp.search(date):continue
        var t:=Time.get_unix_time_from_datetime_string(date)
        if not fresh(t,now) or Time.get_datetime_string_from_unix_time(t,true)!=date:continue
        if key=="在馆":
            if not space.get("people") is Array:continue
            for tile in space.people:
                if not tile is Dictionary or not str(tile.get("label","")).begins_with("当前在馆人数") or not tile.get("campuses") is Array:continue
                for c in tile.campuses:
                    if c is Dictionary and c.get("name")=="沙河校区" and count_ok(c.get("value")):
                        out[key]={"value":int(c.value),"time":t}
            continue
        if not space.get("usage") is Dictionary or not space.usage.get(key) is Dictionary:continue
        var row=space.usage[key].get("沙河校区")
        if row is Dictionary and count_ok(row.get("free")) and count_ok(row.get("total")) and row.total>0 and row.free<=row.total:
            out[key]={"available":int(row.free),"total":int(row.total),"time":t}
    return out

static func rows(html:String)->Array:
    var result:=[]
    var row_re:=RegEx.create_from_string("(?is)<tr\\b[^>]*>(.*?)</tr>")
    var cell_re:=RegEx.create_from_string("(?is)<t[dh]\\b[^>]*>(.*?)</t[dh]>")
    var trim:=RegEx.create_from_string("(?is)<[^>]*>|\\s+|&nbsp;")
    for row in row_re.search_all(html):
        var cells:=[]
        for cell in cell_re.search_all(row.get_string(1)):
            cells.append(trim.sub(cell.get_string(1),"",true).replace("﹕",":").replace("：",":"))
        if not cells.is_empty():result.append(cells)
    return result

static func minutes(s:String)->int:
    var parts:=s.split(":")
    if parts.size()!=2 or parts[0].length()>2 or parts[1].length()!=2:return -1
    if not parts[0].is_valid_int() or not parts[1].is_valid_int():return -1
    var h:=parts[0].to_int()
    var m:=parts[1].to_int()
    if h<0 or h>23 or m<0 or m>59:return -1
    return h*60+m

static func hm(value:int)->String:
    return "%02d:%02d"%[value/60,value%60]

static func parse_meals(html:String)->Dictionary:
    var result:={}
    for row in rows(html):
        for i in row.size():
            var name:String=row[i]
            if not (name.begins_with("沙河东区") or name.begins_with("沙河西区")) or not "食堂" in name:continue
            var periods:=[]
            for cell in row.slice(i+1):
                var pair=cell.split("至")
                if pair.size()!=2:continue
                var start:=minutes(pair[0])
                var end:=minutes(pair[1])
                if start>=0 and start<end:periods.append([start,end])
            if not periods.is_empty():result[name.trim_prefix("沙河")]=periods
    return result

static func parse_buses(html:String)->Dictionary:
    var result:={}
    for table in RegEx.create_from_string("(?is)<table\\b[^>]*>.*?</table>").search_all(html):
        var grid:=rows(table.get_string())
        if grid.size()<4 or grid[0].size()!=2 or grid[1].size()!=1:continue
        var days=["星期一至星期五","星期六至星期日"].find(grid[1][0])
        if days<0:continue
        var width:int=grid[2].size()
        if width not in [4,6]:continue
        for col in 2:
            var route:=ROUTES.find(grid[0][col])
            if route<0:continue
            var idx:int=col*width/2+1
            if grid[2][idx] not in ["运行时间","发车时间"]:continue
            var times:=[]
            for row in grid.slice(3):
                if row.size()!=width:continue
                var departure:=minutes(row[idx])
                if departure>=0 and not times.has(departure):times.append(departure)
            times.sort()
            if not times.is_empty():result[route*2+days]=times
    return result

static func next_bus(table:Dictionary,route:int,day:int,m:int)->Array:
    for offset in 2:
        var weekend:=posmod(day+offset,7) in [0,6]
        var slot:=route*2+int(weekend)
        if not table.has(slot):return []
        for departure in table[slot]:
            var diff:int=departure+offset*1440-m
            if diff>=0:return [departure,diff,offset]
    return []

static func meal_state(periods:Array,m:int)->Array:
    for interval in periods:
        if m<interval[0]:return [false,hm(interval[0])+" 开始"]
        if m<interval[1]:return [true,"至 "+hm(interval[1])]
    return [false,"今日已结束"]
