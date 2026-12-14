extends SceneTree
const S=preload("res://scripts/campus_services.gd")
var failures:=0
var checks:=0

func check(ok:bool,why:String):
    checks+=1
    if not ok:
        failures+=1
        push_error(why)

func _initialize():
    var now=Time.get_unix_time_from_datetime_string("2026-12-14 12:00:00")
    var good={"status":"SUCCESS","hasData":true,"dataTime":"2026-12-14 11:59:00"}
    var row={"沙河校区":{"free":0,"total":5},"学院路校区":{"free":12,"total":30}}
    var info={"meta":{"sources":{"SPACE_SEAT":good,"SPACE_IN_LIBRARY":good}},"space":{
        "usage":{"座位":row},"people":[{"label":"当前在馆人数","campuses":[{"name":"沙河校区","value":6}]}]}}
    var html='<script type="application/json" id="sjtj-data">'+JSON.stringify(info)+'</script>'
    var data=S.parse_library(html,now)
    check(data.size()==2 and data["座位"].available==0,"zero is valid")
    check(data["在馆"].value==6 and data["座位"].total==5,"independent sources")
    check(S.parse_library(html.replace("沙河校区","其他校区"),now).is_empty(),"campus filter")
    check(S.parse_library(html,now+540).size()==2,"10 minute boundary")
    check(S.parse_library(html,now+541).is_empty(),"expired")
    check(S.parse_library(html,now-151).is_empty(),"future")
    check(S.parse_library(html.replace("SUCCESS","FAILED"),now).is_empty(),"upstream failure")
    check(S.parse_library(html.replace("true","false"),now).is_empty(),"missing data")
    check(S.parse_library(html.replace("11:59","99:99"),now).is_empty(),"malformed timestamp")
    check(S.parse_library(html.replace('"free":0','"free":8'),now).size()==1,"free above total")
    check(S.parse_library(html.replace('"free":0','"free":-1'),now).size()==1,"negative free")
    check(S.parse_library('<script id="sjtj-data">[</script>',now).is_empty(),"invalid JSON")
    check(S.parse_library("<html>Login</html>",now).is_empty(),"unsupported page")
    var food=S.parse_meals("<tr><td>沙河东区第一食堂</td><td><span>7﹕00 至 9：00</span></td><td>12:00至13:30</td></tr><tr><td>学院路食堂</td><td>6:00至7:00</td></tr>")
    check(food.size()==1,"only Shahe dining")
    var periods=food["东区第一食堂"]
    check(S.meal_state(periods,420)==[true,"至 09:00"],"open boundary")
    check(S.meal_state(periods,540)==[false,"12:00 开始"],"closed boundary")
    check(S.meal_state(periods,810)==[false,"今日已结束"],"after last meal")
    check(S.minutes("24:00")==-1 and S.minutes("09:65")==-1,"invalid clock")
    var header="<table><tr><td>沙河校区→地铁沙河站</td><td>地铁沙河站→沙河校区</td></tr><tr><td>星期一至星期五</td></tr>"
    var grid=header+"<tr><td></td><td>发车时间</td><td></td><td>运行时间</td></tr><tr><td>1</td><td>7:00</td><td>1</td><td>07:20</td></tr></table>"
    var bus=S.parse_buses(grid+grid.replace("星期一至星期五","星期六至星期日").replace("7:00","8:00"))
    check(bus.size()==4 and bus[6]==[440],"return route")
    check(S.next_bus(bus,2,5,420)==[420,0,0],"exact minute")
    check(S.next_bus(bus,2,5,1439)==[480,481,1],"Friday to Saturday")
    check(S.next_bus(bus,2,0,1439)==[420,421,1],"Sunday to Monday")
    check(S.next_bus(bus,1,0,420).is_empty(),"missing route")
    var feed=S.new()
    feed.enabled=true
    feed.library=data
    feed.receive(HTTPRequest.RESULT_TIMEOUT,0,[],PackedByteArray(),0)
    check(feed.status[0]=="更新失败" and feed.library==data,"transient failure retains timestamp")
    feed.meals=food
    feed.buses=bus
    for i in [1,2]:feed.receive(HTTPRequest.RESULT_SUCCESS,403,[],PackedByteArray(),i)
    check(feed.buses.is_empty() and feed.meals.is_empty(),"HTTP error hides schedule")
    feed.library["座位"].time=1
    feed.library["在馆"].time=1
    feed._process(0.)
    check(feed.library.is_empty(),"stale data purged on tick")
    feed.free()
    print("SERVICES TEST ",checks," checks, ",failures," failures")
    quit(1 if failures else 0)
