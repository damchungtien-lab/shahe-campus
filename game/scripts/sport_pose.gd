extends RefCounted
## Additive court performances. Solve at the end of locomotion so a player
## can keep moving, jumping and facing the ball during a throw or return.
const UP=Vector3.UP
const Shapes=preload("res://scripts/objects.gd")
var actor
var racquet
var since:=8.
var swing:=1.
var last_ball=Vector3.ZERO
var catch_mix:=.0
var stroke=0
var is_left=false
var contact_error=.0
var measured=false

func setup(figure,kind):
    actor=figure
    if kind=="tennis":
        racquet=Shapes.add(actor,"racquet")

func close():
    if racquet:racquet.queue_free()
    actor=null

func play(where:Vector3,how:int,force:float,left=false):
    since=.0
    last_ball=where
    measured=false
    stroke=how
    swing=force
    is_left=left

func spine(twist:float,bow:float,dip:float):
    var r=actor.rig
    var old=[r.get_bone_global_pose(10),r.get_bone_global_pose(16)]
    r.set_bone_pose_rotation(1,(Quaternion(UP,twist*.42)*Quaternion(Vector3.RIGHT,bow*.44)*r.get_bone_pose_rotation(1)).normalized())
    r.set_bone_pose_rotation(2,(Quaternion(UP,twist*.58)*Quaternion(Vector3.RIGHT,bow*.56)*r.get_bone_pose_rotation(2)).normalized())
    r.set_bone_pose_rotation(3,(Quaternion(UP,-twist*.47)*Quaternion(Vector3.RIGHT,-bow*.22)*r.get_bone_pose_rotation(3)).normalized())
    if dip<=.0:return
    var pelvis=r.get_bone_pose_rotation(0)
    r.set_bone_pose_position(0,r.get_bone_pose_position(0)-UP*dip)
    for i in 2:
        var b=8+6*i
        actor.solve(b,r.get_bone_global_pose(b).origin,old[i].origin,Vector3(.08 if not i else -.08,.0,1.),pelvis,old[i].basis.get_rotation_quaternion())

func animate(dt:float,kind:String,point:Vector3,holding:bool,charge:float,ready:bool,windup:float):
    since+=dt
    catch_mix=move_toward(catch_mix,1. if holding or ready else .0,dt*6.5)
    var rig=actor.rig
    var here=actor.global_position
    var forward=actor.global_basis.z
    var right=-actor.global_basis.x
    var end=1.-smoothstep(.121,.573,since)
    var weight=smoothstep(.06,.97,catch_mix)
    var wind=smoothstep(.0,.98,windup)
    var loading=maxf(wind,charge)
    var t=smoothstep(.018,.337,since)
    match kind:
        "basket":
            var dribble=clampf(point.y-here.y-.46,.0,.75)
            var palm=point+UP*.118
            var pass_ball=stroke==2
            var handed=-1. if is_left else 1.
            var high=here+UP*(1.94 if not pass_ball else 1.337)+forward*.498+right*.128*handed
            var fingers=high+forward*.153-UP*(.038+t*.275)
            spine(.16*loading-.169*end,.06*weight-.112*wind,.116*charge*(1.-wind))
            if weight>.0:
                var side=-1. if is_left else 1.
                var hand=here+forward*.304+right*.324*side+UP*(.823+.366*dribble)
                hand=hand.lerp(palm,clampf((point.y-here.y-.458)/.537,.0,1.))
                var target=hand.lerp(point+right*(.092*side)-UP*.054,loading)
                actor.reach_world(target,weight,is_left)
                actor.reach_world(point-right*.142*side+UP*.018,weight*loading,not is_left)
            if end>.0:
                actor.reach_world(fingers,end,is_left)
                actor.reach_world(high-right*.22*handed-UP*(t*.258),end*(1.-t*.58),not is_left)
                var hand_id=7 if is_left else 13
                rig.set_bone_pose_rotation(hand_id,rig.get_bone_pose_rotation(hand_id)*Quaternion(Vector3.RIGHT,.663*end))
        "soccer":
            if end>.0 or loading>.0:
                var left=is_left
                var foot=8 if left else 14
                var hand_side=1. if left else -1.
                var kick=sin(PI*clampf((since+.021)/.47,.0,1.))
                var backswing=loading*(1.-wind)
                var swing_mix=maxf(loading,end)
                spine((.28*backswing-.247*end)*hand_side,.125*swing_mix,.062*loading)
                var before=rig.get_bone_global_pose(foot+2)
                var toe=Vector3(.122*hand_side,.131+.185*backswing+kick*.36,.48+.161*kick-.862*backswing)
                var ankle=before.origin.lerp(toe,swing_mix)
                actor.solve(foot,rig.get_bone_global_pose(foot).origin,ankle,Vector3(.35*hand_side,.08,1.),rig.get_bone_pose_rotation(0),Quaternion(Vector3.RIGHT,.247-.48*kick))
                actor.reach_world(here+(right*hand_side*.753+UP*1.267+forward*.064),swing_mix,not left)
        "tennis":
            var prep=maxf(.36*weight,loading)
            var turn=lerpf(-.44*prep,.61*end,end)
            var bend=clampf(here.y+.764-last_ball.y,.0,.217)*end
            spine(turn,.156*maxf(prep,end)+bend*.34,maxf(bend,.077*prep))
            var side=-1. if is_left else 1.
            var target=here+forward*(.422-.28*prep)+right*(.34*side+.114*prep)+UP*(1.13+.127*prep)
            var focus=here+UP*(1.213+.31*t)+forward*(.485+.172*(1.-t))+right*lerpf(.431*side,-.313*side,t)
            if end>.0:focus.y=clampf(last_ball.y+.133*t,here.y+.63,here.y+1.97)
            var wrist=target.lerp(focus,end)
            var contact=1.-smoothstep(.025,.143,since)
            if contact>.001:
                # Shoulder, wrist and string bed form a triangle at impact.
                # Use the off-arm bend direction to select a fore/backhand.
                var origin=rig.to_global(rig.get_bone_global_pose(11).origin)
                var contact_ray=last_ball-origin
                var len=clampf(contact_ray.length(),.133,.952)
                var axis=contact_ray.normalized()
                var curve=(right*.526-UP*.65-forward*.16).slide(axis).normalized()
                var chord=(len*len+.518*.518-.438*.438)/(2.*len)
                var aim=axis*chord+curve*sqrt(maxf(.0,.518*.518-chord*chord))
                wrist=wrist.lerp(origin+aim+aim.normalized()*.074,contact)
            actor.reach_world(wrist,.998)
            actor.reach_world(here+UP*1.25+forward*.35-right*.335,.7,true)
            var hand=rig.to_global(rig.get_bone_global_pose(13).origin)
            var angle=.857+.684*prep-end*(.42+1.48*t)
            var up=(UP*cos(angle)+right*side*sin(angle)+forward*(.43-prep*.69)).normalized()
            if contact>.001:up=up.lerp((last_ball-hand).normalized(),contact).normalized()
            if not measured and since<.05:
                contact_error=(hand+up*.438).distance_to(last_ball)
                measured=true
            var across=up.cross(forward).normalized()
            if across.length_squared()<.01:across=up.cross(UP).normalized()
            racquet.global_transform=Transform3D(Basis(across,up,across.cross(up)).orthonormalized(),hand+up*.052)
        "volley":
            var overhead=stroke!=2
            spine(.098*end,.164*weight-.15*wind,.114*loading)
            for i in 2:
                var signum=1. if i==0 else -1.
                var tip=point+right*(.114*signum)-UP*.063
                if ready and not holding:tip=here+UP*.974+forward*.51+right*(.079*signum)
                actor.reach_world(tip,weight,i==0)
                if end>.0:
                    var goal=here+UP*(1.93-.279*t if overhead else 1.22+.23*t)+forward*.505+right*(.119*signum)
                    var strike=last_ball+right*(.095*signum)-UP*.046
                    actor.reach_world(strike.lerp(goal,smoothstep(.031,.22,since)),end,i==0)

