extends SceneTree
## Run with Godot --headless --path game --script ../qa/trainer_physics.gd.
const Motion=preload("res://scripts/trainer_motion.gd")
var checks=0
var failures=0

func check(ok:bool,label:String):
    checks+=1
    if not ok:
        failures+=1
        push_error(label)

func _initialize():
    for hz in [30,60,120]:
        var dt=1./hz
        var parked=Motion.new()
        var runway=Motion.new()
        var turn=Motion.new()
        var stall=Motion.new()
        var normal=Motion.new()
        var snowy=Motion.new()
        var intercepted=false
        var seen=false
        var at=Vector3.ZERO
        var out=Vector3.ZERO
        for m in [normal,snowy]:m.final_approach()
        var early=false
        for i in 27*hz:
            var t=i*dt
            parked.step(dt,1.,.0,.0,false,1.)
            runway.step(dt,.0,.0,1.,false,1.)
            turn.step(dt,1. if t<11.6 else .0,-1. if t>12.5 and t<15. else .0,1.,false,1.)
            if turn.took_off and not intercepted:
                at=turn.pos
                intercepted=true
            if t<5. and not turn.grounded:early=true
            stall.step(dt,1.,.0,1. if t<13. else -1.,false,1.)
            if stall.stall:seen=true
            if t>15. and stall.climb<-3.:out=stall.pos
            for m in [normal,snowy]:
                m.step(dt,.0,.0,-1. if m.pos.x>-220. else .0,m.grounded,.52 if m==snowy else 1.)
        check(not early,"Liftoff before rotation speed")
        check(parked.grounded and parked.pos.is_equal_approx(Motion.SPAWN),"Idle stick caused hover")
        check(runway.failed=="冲出跑道" and not runway.took_off,"Overrun not detected")
        check(intercepted and at.x> -114. and at.x< -30.,"Takeoff roll length")
        check(turn.pos.z<Motion.CENTER-100. and not turn.grounded,"Bank did not produce a turn")
        check(seen and out!=Vector3.ZERO,"Power-off stall failed to descend")
        check(stall.failed!="","Hard impact or departure not caught")
        check(normal.stop_done and normal.landed and normal.failed=="","Normal short final")
        check(snowy.stop_done and snowy.landed and snowy.failed=="","Low grip landing")
        check(snowy.pos.x>normal.pos.x+19.,"Wet brakes did not increase stopping distance")
        for bad in ["sink","pitch","bank","grass"]:
            var m=Motion.new()
            m.final_approach()
            m.pos=Vector3(.0,Motion.FLOOR+Motion.HEIGHT+.009,Motion.CENTER)
            if bad=="sink":m.climb=-7.
            if bad=="pitch":m.pitch=-.25
            if bad=="bank":m.bank=.31
            if bad=="grass":m.pos.z+=24.
            for j in 5:m.step(dt,.0,.0,.0,false,1.)
            check(m.failed!="","Missed unsafe arrival "+bad)
        print("TRAINER ",hz," Hz stall=",stall.failed," takeoff=",at.x," dry stop=",normal.pos.x," slick stop=",snowy.pos.x)
    print("TRAINER ",checks," checks / ",failures," failures")
    quit(1 if failures else 0)
