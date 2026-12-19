extends RefCounted
## A fall is visible to nearby residents. They can look over, stop and call
## out. The victim remembers what happened for the next conversation.
const UP=Vector3.UP
var helpers:=0
var observers:=0
var visits:=0
var helped=-1
var held_for:=.0
var target=null
var arm_left:=false
var peak_reach:=.0
var distance_to_grip:=99.
var calls:=0
var incident_point:=Vector3.INF
var allow_time:=.0

func reset(people):
    target=null
    allow_time=.0
    held_for=.0
    for person in people:
        person.concern=.0
        person.witness=.0
        person.checked_on=false
        person.at_fault=false
        person.armed_injury=false
        person.alarm=.0
        person.tending=.0

func at_scene(hero)->bool:
    return allow_time>.0 and hero.mode==0 and hero.position.distance_squared_to(incident_point)<24.

func impact(world,pos:Vector3,subject=null,driving:=false,armed:=false):
    if subject:
        subject.concern=36.
        subject.checked_on=false
        subject.witness=.0
        subject.tending=.0
        subject.at_fault=driving
        if driving:
            incident_point=pos
            allow_time=8.91
    var closest=null
    var nearest=INF
    for who in world.people.live:
        if who==subject or who.claimed or not who.actor or who.down or who.stunned>.0 or who.type=="bike":continue
        var delta=pos-who.actor.position
        if absf(delta.y)>1.63 or delta.length_squared()>125.:continue
        if not world.life.clear_line(who.actor.position+UP*1.46,pos+UP*.88,5):continue
        who.look_here=pos
        who.witness=2.16+fmod(who.index*.765,2.63)
        who.distraction=maxf(who.distraction,who.witness+9.)
        who.greeting=.0
        observers+=1
        var dist=delta.length_squared()
        if dist<nearest:
            nearest=dist
            closest=who
    if closest and nearest<64.:
        calls+=1
        var lines=["当心，还有车过来！","慢一点！你们还好吗？","看着点前面！"] if subject else ["同学，能听到我说话吗？","别急，我在旁边。","同学，你怎么样？"]
        if armed:lines=["快离开这儿！","大家小心！","有人受伤了，快叫人来！"]
        world.moments.caption(closest.full_name+"   ·   "+lines[closest.index%lines.size()])

func offer(scene,pos:Vector3):
    if target or scene.world.hands.busy():return
    for person in scene.world.people.live:
        if person.claimed or not person.actor or person.concern<=.0 or person.checked_on:continue
        var spot=person.actor.position
        var gap=pos.distance_to(spot)
        if gap>2.18 or absf(pos.y-spot.y)>.79:continue
        if not scene.world.life.clear_line(pos+UP*1.12,spot+UP*(.51 if person.down else 1.23),5):continue
        if person.down:
            scene.offer("assist","照看"+person.full_name+"，等对方起身",person,gap*.18-2.)
        elif person.stunned<=.0:
            scene.offer("check_on","问问"+person.full_name+"的情况",person,gap*.18-1.42)

func begin(world,subject):
    if not subject or not subject.actor or not subject.down or target:return
    var hero=world.player
    if hero.crouching and not hero.change_height(false):return
    target=subject
    var left=target.figure.shoulder(true)
    var right=target.figure.shoulder(false)
    arm_left=left.distance_squared_to(hero.position)<right.distance_squared_to(hero.position)
    held_for=.0
    peak_reach=.0
    distance_to_grip=99.
    hero.perform("attend",1.32,subject.actor.position)
    subject.tending=1.5
    world.moments.caption("你   ·   我在这儿。慢慢来。")

func step(world,dt:float):
    allow_time=maxf(.0,allow_time-dt)
    if not target:return
    var person=target
    var hero=world.player
    if not person.actor or person.claimed or hero.mode!=0 or hero.water.active or hero.parkour.active or hero.in_seat or world.life.down or world.hands.busy() or world.screen!="play" or hero.position.distance_to(person.actor.position)>2.48 or hero.ground_speed>1.52:
        target=null
        if hero.gesture=="attend":hero.gesture_time=.0
        return
    held_for+=dt
    person.tending=1.4
    hero.action_focus=person.actor.position
    var progress=1.
    if person.down:progress=clampf((person.down.elapsed-person.down.settle)/person.down.rising,.0,1.)
    if progress<.64:
        hero.gesture_time=.28
        hero.gesture="attend"
    elif hero.gesture=="attend":hero.gesture_time=.0
    var reach=smoothstep(.06,.46,held_for)*(1.-smoothstep(.71,.962,progress))
    # Stay within an ordinary arm span. When too far apart, keep the offered
    # hand visible without stretching either skeleton or moving the NPC.
    var a=hero.figure.shoulder(false)
    var b=person.figure.shoulder(arm_left)
    var join=a.lerp(b,.51)-UP*lerpf(.087,.173,smoothstep(.1,.83,progress))
    var apart=a.distance_to(b)
    # Avoid a false late reach toward the legs as the torso comes upright.
    var from_feet=person.down and person.down.axis.dot(hero.position-person.actor.position)*(-1. if not person.down.face_down else 1.)<-.64
    if from_feet:reach=.0
    else:reach*=1.-smoothstep(1.026,1.307,apart)
    if reach>.001:
        peak_reach=maxf(reach,peak_reach)
        hero.figure.reach_world(join,reach,false)
        var assist=reach*smoothstep(.124,.32,progress)
        person.figure.reach_world(join,assist,arm_left)
        if assist>.53:
            var end_a=hero.figure.rig.to_global(hero.figure.rig.get_bone_global_pose(13).origin)
            var end_b=person.figure.rig.to_global(person.figure.rig.get_bone_global_pose(7 if arm_left else 13).origin)
            distance_to_grip=minf(distance_to_grip,end_a.distance_to(end_b))
    if not person.down:
        target=null
        person.checked_on=true
        person.tending=2.62
        person.greeting=.0
        person.distraction=13.
        helped=person.index
        helpers+=1
        world.moments.caption(person.full_name+"   ·   "+("请先把武器收好，帮我叫医生。" if person.armed_injury else ("我能站稳。下次到路口慢一点，拜托了。" if person.at_fault else "谢谢你在这儿等我。")))
        world.sound.emit("click",.033,1.13)

func inspect()->Dictionary:
    return {"bystanders":observers,"bystander_lines":calls,"assists":helpers,"checking":target!=null,
        "checked_by_name":visits,"assisted_id":helped,"help_reach":peak_reach,"help_grip":distance_to_grip}
