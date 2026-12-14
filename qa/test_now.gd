extends SceneTree
const Now = preload("res://scripts/shahe_now.gd")
var failures := 0
var count := 0

func check(valid:bool, label:String):
    count+=1
    if not valid:
        push_error(label)
        failures+=1

func _initialize():
    var feed=Now.new()
    var t=Time.get_unix_time_from_datetime_string("2026-12-14T04:00:00")
    feed.calendar(t)
    check(feed.today=="2026-12-14" and feed.hour==12.,"Beijing offset")
    check(feed.sunrise>7.3 and feed.sunrise<7.7 and feed.sunset>16.6 and feed.sunset<17.1,"winter daylight")
    check(feed.winter>.9 and feed.direction(feed.noon).y<.5,"winter noon")
    check(feed.direction(8.).x>0 and feed.direction(16.).x<0,"east and west")
    var target=feed.target()
    feed.calendar(t+43200)
    check(feed.hour==0 and feed.target()==(target+1)%8,"midnight rollover")
    feed.calendar(Time.get_unix_time_from_datetime_string("2024-06-21T04:00:00"))
    check(feed.winter==0 and feed.sunrise<5 and feed.sunset>19 and feed.direction(feed.noon).y>.95,"leap year solstice")
    var c={"time":t,"cloud_cover":5,"wind_speed_10m":18,"precipitation":.3,"temperature_2m":-5}
    for pair in [[0,0],[3,1],[45,5],[61,2],[75,4],[95,2]]:
        c.weather_code=pair[0]
        var sample=Now.decode_weather(JSON.stringify({"current":c}),t)
        check(sample.get("mode",-1)==pair[1] and is_equal_approx(sample.speed,5.),"weather "+str(pair))
    var raw=JSON.stringify({"current":c})
    check(Now.decode_weather(raw,t+2701).is_empty(),"stale")
    check(Now.decode_weather(raw,t-121).is_empty(),"future")
    for bad in ["garbage","[]","{}","{\"current\":1}",raw.replace("95","21"),raw.replace("18","-18")]:
        check(Now.decode_weather(bad,t).is_empty(),"bad input")
    var fake="<p>关于学院路校区的通知</p><i>2026-12-01</i><p>沙河校区测试</p> <i>2026-12-02</i>"
    check(Now.decode_news(fake)==[["2026-12-02","沙河校区测试"]],"campus filter")
    check(Now.decode_news("<b>different layout</b>").is_empty(),"unknown markup")
    feed.meteo.free()
    feed.news.free()
    feed.free()
    print(count," checks, ",failures," failures")
    quit(1 if failures else 0)
