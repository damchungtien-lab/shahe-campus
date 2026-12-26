extends SceneTree
## Standalone tests for the same incident history used by campus_life.gd.
## Godot --headless --path game --script ../qa/wanted_scale.gd
const Wanted=preload("res://scripts/wanted_level.gd")
var checks:=0
var failures:=0

func check(condition:bool,label:String):
    checks+=1
    if condition:return
    failures+=1
    push_error(label)

func advance(w,seconds:float,hz:int):
    for step in roundi(seconds*hz):w.tick(1./hz)

func check_rate(hz:int):
    var w=Wanted.new()
    w.record(1)
    check(w.level==1,"first minor")
    w.record(2)
    w.record(2)
    check(w.level==2 and w.score==35. and w.serious==1,"sound and multiple reactions have one cause")
    w.record(3)
    w.record(3)
    check(w.level==3 and w.score==96. and w.serious==1,"upgrade, do not add")
    w.reset()
    for i in 90:
        w.record(1)
        advance(w,4.,hz)
    check(w.level==2 and w.serious==0 and w.score<=60.,"minor ceiling")
    w.reset()
    for i in 3:
        w.record(2)
        check(w.level==[2,2,3][i],"normal escalation")
        advance(w,6.,hz)
    check(w.score==105.,"three independent reports")
    w.reset()
    for i in 12:
        w.record(3)
        if i<10:check(w.level==3,"short burst does not qualify for a fourth star")
        if i==10:check(w.level==4,"exact threshold independent of physics rate")
        advance(w,4.,hz)
    check(w.level==4,"fourth band after sustained major reports")
    for i in 24:
        w.record(3)
        advance(w,4.,hz)
    check(w.level==4,"cannot rush the fifth band")
    advance(w,7.,hz)
    check(w.level==4,"time alone cannot add stars")
    var again=Wanted.new()
    again.restore(w.level,JSON.parse_string(JSON.stringify(w.snapshot())))
    again.record(3)
    check(again.level==5,"fifth band reachable after a sustained high alert")
    w.reset()
    w.record(3)
    for i in range(1,6):
        advance(w,9.,hz)
        w.record(3)
    check(w.level==4,"six severe incidents over time")
    for i in 30:
        advance(w,6.,hz)
        w.record(1)
    check(w.level==4 and w.serious==0,"minor reports cannot maintain a major streak")
    w.record(3)
    check(w.level==4 and w.serious==1,"fresh streak after a lull")
    w.reset()
    for i in 22:
        w.record(2)
        advance(w,6.,hz)
    check(w.level==4,"many ordinary reports still need time")
    for i in 5:
        advance(w,5.,hz)
        w.record(2)
    check(w.level==5,"full sustained sequence")
    w.reset(2)
    check(w.score==34. and not w.serious and w.window==.0,"downgrade clears escalation carryover")
    w.reset()
    check(w.snapshot().is_empty(),"cleared case")
    w.record(1)
    advance(w,.5,hz)
    again.restore(w.level,JSON.parse_string(JSON.stringify(w.snapshot())))
    again.record(2)
    check(again.score==35. and again.level==2,"same incident across a save")
    again.restore(2,{"score":"bad","serious":-3,"strongest":INF,"window":[]})
    check(again.score==34. and again.level==2 and not again.serious,"broken history")
    again.restore(3,null)
    check(again.score==96. and again.level==3,"pre-history save")
    again.restore(4,{"score":99999,"serious":100,"span":200.,"fourth_age":3.,"at_four":11})
    again.record(3)
    check(again.level==4,"cannot skip the fourth band")
    again.restore(3,{"score":257,"serious":40,"span":220.})
    again.record(3)
    check(again.level==4 and again.fourth_age==0 and again.at_four==0,"one upper transition per report")

func _initialize():
    for hz in [30,60,120]:check_rate(hz)
    print("WANTED LEVEL ",checks," checks, ",failures," failures")
    quit(1 if failures else 0)
