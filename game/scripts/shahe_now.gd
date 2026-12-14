extends Node
## Optional session-only link. No user position, save or device identifiers in requests.
const WEATHER = "https://api.open-meteo.com/v1/forecast?latitude=40.1524&longitude=116.2643&current=temperature_2m,weather_code,cloud_cover,precipitation,wind_speed_10m&timeformat=unixtime"
const NOTICES = "https://zwb.buaa.edu.cn/xxgg/tzgg.htm"
const OFFSET = 28800
const LAT = 40.1524 * PI / 180.
const AXIS = 17.58 * PI / 180.
const MAX_AGE = 2700
var active := false
var weather := {}
var bulletins := []
var meteo_status := "尚未联网"
var news_status := "开启同步后，读取北航总务部的沙河校区公告"
var climate
var meteo := HTTPRequest.new()
var news := HTTPRequest.new()
var due_weather := 0
var due_news := 0
var today := ""
var local_day := 0
var hour := 0.
var sunrise := 0.
var sunset := 0.
var noon := 0.
var decl := 0.
var winter := 0.
var fall := 0.
var last_checked := -1
var start_hour := 0.
var start_mode := 0
var original_day := 1
var start_date := 0

func _ready():
    climate = get_parent()
    for req in [meteo, news]:
        add_child(req)
        req.timeout = 9.
        req.max_redirects = 0
        req.body_size_limit = 16384 if req == meteo else 524288
    meteo.request_completed.connect(receive_weather)
    news.request_completed.connect(receive_news)
    calendar(int(Time.get_unix_time_from_system()))

func calendar(now:int):
    var local := now + OFFSET
    hour = posmod(local, 86400) / 3600.
    if today!="" and local_day == floori(local / 86400.): return
    local_day = floori(local / 86400.)
    today = Time.get_date_string_from_unix_time(local)
    # NOAA fractional-year approximation at noon. Campus axes follow src/survey.py.
    var year := today.left(4).to_int()
    var first := Time.get_unix_time_from_datetime_string("%04d-01-01" % year)
    var end := Time.get_unix_time_from_datetime_string("%04d-01-01" % (year+1))
    var g := TAU * (local_day * 86400 - first) / (end - first)
    # Northern Beijing palette. This is an artistic seasonal cycle, not a phenology feed.
    var day := local_day*86400-first
    var d := day/86400.
    winter = 1.-smoothstep(60.,104.,d)+smoothstep(304.,344.,d)
    fall = maxf(1.-smoothstep(61.,101.,d),smoothstep(241.,300.,d))
    var eq := 229.18 * (.000075 + .001868*cos(g) - .032077*sin(g) - .014615*cos(2*g) - .040849*sin(2*g))
    decl = .006918 - .399912*cos(g) + .070257*sin(g) - .006758*cos(2*g) + .000907*sin(2*g) - .002697*cos(3*g) + .00148*sin(3*g)
    noon = 12. + (4.*(120.-116.2643) - eq)/60.
    var span := rad_to_deg(acos((cos(deg_to_rad(90.833))-sin(LAT)*sin(decl))/(cos(LAT)*cos(decl))))/15.
    sunrise = noon-span
    sunset = noon+span

func direction(h:float)->Vector3:
    var a := (h-noon)*PI/12.
    var east := -cos(decl)*sin(a)
    var south := sin(LAT)*cos(decl)*cos(a)-cos(LAT)*sin(decl)
    var up := sin(LAT)*sin(decl)+cos(LAT)*cos(decl)*cos(a)
    return Vector3(east*cos(AXIS)-south*sin(AXIS),up,east*sin(AXIS)+south*cos(AXIS))

static func hm(h:float)->String:
    var minutes := posmod(roundi(h*60.),1440)
    return "%02d:%02d" % [minutes/60,minutes%60]

static func valid_time(sample:int, now:int)->bool:
    return sample <= now+120 and now-sample <= MAX_AGE

static func decode_weather(raw:String, now:int)->Dictionary:
    var parser := JSON.new()
    if parser.parse(raw)!=OK: return {}
    var doc = parser.data
    if not doc is Dictionary or not doc.get("current") is Dictionary: return {}
    var c:Dictionary = doc.current
    for key in ["time","temperature_2m","weather_code","cloud_cover","wind_speed_10m","precipitation"]:
        if typeof(c.get(key)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(c[key]): return {}
    if not valid_time(int(c.time),now): return {}
    if absf(c.temperature_2m)>85. or c.cloud_cover<0. or c.cloud_cover>100. or c.wind_speed_10m<0. or c.wind_speed_10m>500. or c.precipitation<0. or c.precipitation>500.: return {}
    var code := int(c.weather_code)
    if c.weather_code!=code: return {}
    var cloud:float = c.cloud_cover*.01
    var mode := 0
    var label := "晴"
    match code:
        0,1,2,3:
            mode = 1 if code>=2 or cloud>.45 else 0
            label = ["晴","少云","多云","阴"][code]
        45,48:
            label = "雾"
            mode = 5
        71,73,75,77,85,86:
            label = "雪"
            mode = 4
        51,53,55,56,57,61,63,65,66,67,80,81,82,95,96,99:
            label = "雷雨" if code>=95 else "雨"
            mode = 2
        _: return {}
    var strength := clampf(sqrt(c.precipitation)*.8,.22,1.)
    var rain := strength if mode==2 else 0.
    var snow := strength if mode==4 else 0.
    var fog := .95 if mode==5 else rain*.21+snow*.3
    var wet := minf(1.,rain*1.55+snow*.36+fog*.15)
    var wind := clampf(c.wind_speed_10m/13.,.1,3.)
    return {"time":int(c.time),"label":label,"mode":mode,"temp":c.temperature_2m,"speed":c.wind_speed_10m/3.6,
        "spec":[maxf(cloud,.68 if mode in [2,4,5] else 0.),wet,rain,snow,wind,fog]}

static func decode_news(html:String)->Array:
    var pattern := RegEx.new()
    pattern.compile("<p>\\s*([^<>]{0,110}沙河[^<>]{1,110})\\s*</p>\\s*<i>([0-9]{4}-[0-9]{2}-[0-9]{2})</i>")
    var rows := []
    for item in pattern.search_all(html):
        var title := item.get_string(1).strip_edges()
        if "学院路" in title or title.length()>95: continue
        rows.append([item.get_string(2),title])
        if rows.size()>=3: break
    return rows

func receive_weather(result:int, code:int, _headers, body:PackedByteArray):
    if not active: return
    var data := {}
    if result==HTTPRequest.RESULT_SUCCESS and code==200:
        data = decode_weather(body.get_string_from_utf8(),int(Time.get_unix_time_from_system()))
    if data.is_empty():
        due_weather = Time.get_ticks_msec()+120000
        meteo_status = "天气暂不可用" if weather.is_empty() else "更新失败 · 使用上次数据"
        return
    weather = data
    meteo_status = "模型估算"
    climate.mode = weather.mode
    print("Shahe weather ",weather.time," ",weather.label," ",weather.temp," C")

func receive_news(result:int, code:int, _headers, body:PackedByteArray):
    if not active: return
    var rows := []
    if result==HTTPRequest.RESULT_SUCCESS and code==200:
        rows = decode_news(body.get_string_from_utf8())
    if rows.is_empty():
        due_news = Time.get_ticks_msec()+600000
        news_status = "未取得沙河公告" if bulletins.is_empty() else "更新失败 · 保留上次标题"
    else:
        bulletins = rows
        news_status = "读取于 "+hm(hour)
        print("Shahe notices ",rows.size()," latest ",rows[0][0])

func start():
    if active: return
    start_hour = climate.sky.clock
    start_mode = climate.mode
    original_day = climate.day
    calendar(int(Time.get_unix_time_from_system()))
    start_date = local_day
    active = true
    last_checked = -1
    refresh()
    climate.apply_light()

func stop(restore:=true):
    if not active: return
    active = false
    if meteo_status=="正在更新":
        due_weather = 0
        meteo_status = "已取消"
    if news_status=="正在读取公告":
        due_news = 0
        news_status = "已取消"
    meteo.cancel_request()
    news.cancel_request()
    climate.sky.live_sun = Vector3.ZERO
    climate.sky.winter = 0.
    if restore:
        climate.sky.clock = start_hour
        climate.day = original_day
        climate.set_weather(start_mode,true)
    else:
        climate.apply_light()

func refresh():
    var now := int(Time.get_unix_time_from_system())
    if now==last_checked: return
    last_checked = now
    calendar(now)
    if not weather.is_empty() and not valid_time(weather.time,now):
        weather = {}
        meteo_status = "数据已过期"
        due_weather = 0
    if not active: return
    climate.sky.clock = hour
    climate.day = original_day + maxi(0,local_day-start_date)
    climate.sky.live_sun = direction(hour)
    climate.sky.winter = winter
    if not weather.is_empty(): climate.mode = weather.mode
    var ticks := Time.get_ticks_msec()
    if ticks>=due_weather:
        due_weather = ticks+900000
        meteo_status = "正在更新"
        if meteo.request(WEATHER)!=OK:
            meteo_status = "天气暂不可用"
            due_weather = ticks+120000
    if ticks>=due_news:
        due_news = ticks+3600000
        news_status = "正在读取公告"
        if news.request(NOTICES)!=OK:
            news_status = "公告暂不可用"
            due_news = ticks+600000

func target()->int:
    return posmod(local_day,8)

func summary()->String:
    if weather.is_empty(): return "模拟天气"
    return "%s   %.1f °C" % [weather.label,weather.temp]
