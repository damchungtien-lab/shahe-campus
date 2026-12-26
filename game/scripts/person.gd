extends Node3D
## Fitted 17-bone adult figure. Local +Z is forward. Feet and hands use
## analytic two-link chains so they can meet pedals, ground and handlebars.
const STYLES=["lin","lu","cheng","an","shu","you"]
const ID=Quaternion.IDENTITY
const Motion=preload("res://scripts/motion.gd")
var movement=Motion.new()
var hello=preload("res://scripts/greeting.gd").new()
static var wardrobe: Dictionary={}
var rig:=Skeleton3D.new()
var figure:=MeshInstance3D.new()
var joints: Array=[]
var parents: Array=[]
var geometry: Array=[]
var model_name: String
var clothing:ShaderMaterial
var stature:=1.8
var phase:=0.
var elapsed:=0.
var speed:=0.
var gait:=0.
var run:=0.
var look:=0.
var expression:="walk"
var ride_phase:=0.
var seat_mix:=1.
# A step-through scooter lets the trailing foot cross the board in front
# of the saddle. The offset is the measured displacement from the bike.
var scooter_exit:=.0
var scooter_shift:=.0
var scooter_side:=1.
var fold:=0.
var wheel_turn:=0.
var bent:=false
var recoiling:=.0
var key_accidental=[false,false]
var key_hands=[.165,-.165]
var key_goal=[.165,-.165]
var key_drop=[.0,.0]
var variant=0
var lod:=0
var backpack:Node3D
var shadow:MeshInstance3D
var head_yaw:float=0.
var torso_pose:=Transform3D.IDENTITY
var extra:=0.0
var parasol:MeshInstance3D
var handheld:MeshInstance3D
var carrying:=""
var holding_umbrella:=false
var gesture_weight:=0.
var bend_amount:=0.
var stroke_time:=0.
var sip_time:=0.
var grasp=[-1.,-1.]
var relaxed=[-1.,-1.]

static func bake(id:String):
    var path="res://cast/"+id
    var raw=JSON.parse_string(FileAccess.get_file_as_string(path+".json"))
    var skeleton=Skin.new()
    var points=[]
    for i in raw.names.size():
        var row=raw.joints[i]
        var p=Vector3(row[0],row[1],row[2])
        points.append(p)
        skeleton.add_bind(i,Transform3D(Basis.IDENTITY,-p))
    var mat:=ShaderMaterial.new()
    mat.shader=load("res://shaders/people.gdshader")
    mat.set_shader_parameter("wardrobe",load(path+".png"))
    var levels=[]
    var f=FileAccess.open(path+".bin",FileAccess.READ)
    for k in f.get_32():
        var n:=f.get_32()
        var it:=f.get_32()
        var arrays=[]
        arrays.resize(Mesh.ARRAY_MAX)
        arrays[Mesh.ARRAY_VERTEX]=f.get_buffer(n*12).to_vector3_array()
        arrays[Mesh.ARRAY_NORMAL]=f.get_buffer(n*12).to_vector3_array()
        arrays[Mesh.ARRAY_TEX_UV]=f.get_buffer(n*8).to_vector2_array()
        arrays[Mesh.ARRAY_TEX_UV2]=f.get_buffer(n*8).to_vector2_array()
        arrays[Mesh.ARRAY_BONES]=f.get_buffer(n*16).to_int32_array()
        arrays[Mesh.ARRAY_WEIGHTS]=f.get_buffer(n*16).to_float32_array()
        arrays[Mesh.ARRAY_INDEX]=f.get_buffer(it*4).to_int32_array()
        var mesh=ArrayMesh.new()
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
        mesh.surface_set_material(0,mat)
        mesh.custom_aabb=AABB(Vector3(-.83,-.19,-1.),Vector3(1.66,2.4,2.15))
        levels.append(mesh)
    wardrobe[id]=[points,raw.parents,levels,raw.names,raw.height,skeleton,mat]

func wear(id:String, outfit:=0):
    if not wardrobe.has(id):bake(id)
    var data=wardrobe[id]
    joints=data[0]
    parents=data[1]
    geometry=data[2]
    stature=data[4]
    model_name=id
    movement.prepare(id)
    clothing=data[6]
    variant=outfit
    rig.name="Skeleton"
    add_child(rig)
    for i in joints.size():
        rig.add_bone(data[3][i])
        var pos:Vector3=joints[i]
        if i>0:
            rig.set_bone_parent(i,int(parents[i]))
            pos-=joints[int(parents[i])]
        rig.set_bone_rest(i,Transform3D(Basis.IDENTITY,pos))
        rig.set_bone_pose_position(i,pos)
    rig.add_child(figure)
    figure.skeleton=NodePath("..")
    figure.skin=data[5]
    figure.mesh=geometry[0]
    if outfit:
        var coats=["cb714a","a6b4b5","5e889d","a9493c","3e625a","7672a7","c6a563","607497","968a7c","f0efeb","5d474b","8caa7d"]
        var legs=["354556","645a4d","4d5966","274265","485463","48434a","777678","6e736c"]
        var c=Color(coats[outfit%coats.size()])
        c.a=.81
        figure.set_instance_shader_parameter("shirt",c)
        figure.set_instance_shader_parameter("trousers",Color(legs[(outfit+4)%legs.size()]))
        figure.set_instance_shader_parameter("hair",Color(["e7d8cd","6c696e","9d939c","dad7d1"][outfit%4]))
    animate(0.,0.,"walk")

func set_detail(level:int):
    level=mini(level,geometry.size()-1)
    if lod!=level:
        lod=level
        figure.mesh=geometry[lod]
        figure.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod<2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func joint_rot(bone:int,axis:Vector3,value:float):
    rig.set_bone_pose_rotation(bone,Quaternion(axis,value))

func solve(bone:int,root:Vector3,goal:Vector3,hint:Vector3,parent_rotation:Quaternion,end:Quaternion,hand:=false):
    var a:Vector3=joints[bone+1]-joints[bone]
    var b:Vector3=joints[bone+2]-joints[bone+1]
    var len1:=a.length()
    var len2:=b.length()
    var aim:=goal-root
    var dist:=clampf(aim.length(),absf(len1-len2)+.001,len1+len2-.00008)
    # Near the shoulder a view-model can place the target at the joint.
    # Keep a well-defined bend plane throughout that part of the motion.
    var f:=aim.normalized() if aim.length_squared()>1e-10 else Vector3.BACK
    var bend:=hint.slide(f)
    if bend.length_squared()<1e-8:
        bend=(Vector3.DOWN if absf(f.y)<.95 else Vector3.RIGHT).slide(f)
    bend=bend.normalized()
    var along:float=(dist*dist+len1*len1-len2*len2)/(2.*dist)
    var joint:=f*along+bend*sqrt(maxf(.0,len1*len1-along*along))
    var qa=Quaternion(a/len1,joint.normalized())
    var qb=Quaternion(b/len2,(f*dist-joint).normalized())
    rig.set_bone_pose_rotation(bone,(parent_rotation.inverse()*qa).normalized())
    rig.set_bone_pose_rotation(bone+1,(qa.inverse()*qb).normalized())
    rig.set_bone_pose_rotation(bone+2,(qb.inverse()*end).normalized() if not hand else end)

func animate(dt:float, velocity:float,action:String="walk",pedal:float=0.0):
    elapsed+=dt
    hello.update(self,dt,action=="wave")
    if action=="drink":sip_time=sip_time+dt if expression=="drink" else .0
    else:sip_time=0.
    expression=action
    speed=lerpf(speed,velocity,1.-exp(-dt*14.))
    gait=smoothstep(.02,1.22,speed)
    run=smoothstep(2.42,5.65,speed)
    if action=="cycle":phase=pedal
    var u=phase
    var walking:=action=="walk" or action=="wave"
    var cycling:=action=="cycle"
    var driving:=action=="drive"
    var scooting:=action=="scoot"
    var seated:=action in ["sit","piano","drive","scoot"]
    var rain_pose=holding_umbrella and walking
    gesture_weight=lerpf(gesture_weight,1. if rain_pose else 0.,1.-exp(-dt*8.))
    if is_instance_valid(parasol):
        parasol.visible=gesture_weight>.32
        if parasol.visible:
            parasol.position=Vector3(.21+lean_offset(),stature-.47+.014*sin(phase),.18)
            parasol.rotation.z=.138
    if is_instance_valid(handheld):handheld.visible=(walking or action=="drink") and carrying!="" and hello.lift<.23
    shape_hands(dt,action)
    var leap:=action=="jump"
    var petting:=action in ["pet","pickup","attend"]
    if petting:
        stroke_time+=dt
        bend_amount=move_toward(bend_amount,1.,dt*2.94)
    else:
        bend_amount=move_toward(bend_amount,0.,dt*4.06)
        if bend_amount<=0.:stroke_time=.0
    var bend:=bend_amount>.001 and not cycling and not seated
    var ease:=smoothstep(0.,1.,bend_amount)
    var wt:float=gait if walking else 0.
    # No procedural pose is needed for unburdened locomotion.
    if not movement.library.is_empty() and not bend and not cycling and not seated and action in ["walk","jump","swim","dance","crouch","talk","wave"] and carrying=="" and gesture_weight<.001:
        movement.animate(self,dt,velocity,action)
        if backpack:backpack.transform=torso_pose.translated_local(Vector3(.0,-.058,.074))
        return
    var hip:Vector3=joints[0]
    var breath:=sin(elapsed*2.48+variant*.7)
    var twist:=wt*.115*cos(u)
    var pitch:=.036+run*.21*wt
    var lean:float=(.006+.029*wt)*sin(u)+.008*breath
    var head_tilt:=.018*sin(elapsed*1.7)
    hip.y+=-.014+breath*.002-wt*(.021+.037*run+(.032+.026*run)*cos(2.*u))
    hip.x+=lean
    if driving:
        hip=Vector3(0.,.506,-.003).lerp(Vector3(.0,.958,.015),1.-seat_mix)
        pitch=-.04+fold*.55
        hip.y-=fold*.098
        lean=.003*sin(elapsed*3.1)
        twist=-wheel_turn*.066
    elif scooting:
        var lift_body=smoothstep(.08,.83,scooter_exit)
        hip=Vector3(0.,.956,-.244).lerp(hip,lift_body)
        hip.y+=.038*sin(scooter_exit*PI)
        pitch=lerpf(.27,.036,lift_body)
        lean=.011*breath-.105*scooter_side*sin(scooter_exit*PI)
    elif cycling:
        hip=Vector3(.012*sin(pedal),.961+.012*sin(pedal*2.),-.24)
        twist=.036*sin(pedal)
        pitch=.45
    elif action=="piano":
        hip=Vector3(0.,.635,-.029)
        pitch=.273
        for idx in 2:
            key_hands[idx]=move_toward(key_hands[idx],key_goal[idx],dt*1.28)
            key_drop[idx]=maxf(.0,key_drop[idx]-dt)
    elif seated:
        hip=Vector3(0,.628,-.14)
        pitch=.103
    elif bend:
        hip+=Vector3(-.044,-.44,-.052)*ease
        pitch=lerpf(pitch,.96,ease)
    elif leap:
        hip.y-=.061
        pitch=.23
    var pelvis=Quaternion(Vector3.UP,-twist*.54)*Quaternion(Vector3.BACK,-lean*.75)
    var chest1=Quaternion(Vector3.RIGHT,pitch*.46)*Quaternion(Vector3.UP,twist*.78)
    var chest2=Quaternion(Vector3.RIGHT,pitch*.54)*Quaternion(Vector3.UP,twist*.67)
    var spin=pelvis*chest1*chest2
    var spine_pos:Vector3=hip+pelvis*(joints[1]-joints[0])
    var chest_pos:Vector3=spine_pos+(pelvis*chest1)*(joints[2]-joints[1])
    torso_pose=Transform3D(Basis(spin),chest_pos)
    rig.set_bone_pose_position(0,hip)
    rig.set_bone_pose_rotation(0,pelvis)
    rig.set_bone_pose_rotation(1,chest1)
    rig.set_bone_pose_rotation(2,chest2)
    rig.set_bone_pose_rotation(3,Quaternion(Vector3.RIGHT,-pitch*(.40 if not bend else .22)+head_tilt))
    rig.set_bone_pose_rotation(4,Quaternion(Vector3.UP,head_yaw+.046*sin(elapsed*.76)-twist*.55)*Quaternion(Vector3.RIGHT,-pitch*(.41 if not bend else .17)))
    for j in 2:
        var side:=1. if j==0 else -1.
        var b:=5+j*6
        var leg:=b+3
        var shoulder:Vector3=chest_pos+spin*(joints[b]-joints[2])
        var step:float=u+j*PI
        var along:=cos(step)
        var lift:=maxf(0.,-sin(step))
        var up:=pow(lift,1.24)*(.113+.215*run)
        var stance:Vector3=hip+pelvis*(joints[leg]-joints[0])
        var standing:Vector3=joints[leg+2]
        standing.x=side*lerpf(.112,.067,wt)
        standing.y+=.003
        standing.z=side*.032*(1.-wt)+along*wt*(.288+.14*run)
        standing.y+=up*wt
        var sole:=Quaternion(Vector3.UP,side*.074)*Quaternion(Vector3.RIGHT,(lift*.43-.17*along)*wt)
        if driving:
            var lift_foot=smoothstep(.0,.82,seat_mix) if side<0. else smoothstep(.18,1.,seat_mix)
            standing=Vector3(.135*side,.093,.067*side).lerp(Vector3(side*.13,.297,.399),lift_foot)
            sole=Quaternion(Vector3.RIGHT,-.18*seat_mix)
        elif scooting:
            var first=side*scooter_side>.0
            var reach_floor=smoothstep(.02,.47,scooter_exit) if first else smoothstep(.44,.95,scooter_exit)
            var shift=smoothstep(.0,.66,scooter_exit) if first else smoothstep(.34,.98,scooter_exit)
            var target_x=.686*scooter_side+.127*side
            var foot_x=lerpf(.137*side,target_x,shift)-scooter_shift
            foot_x=lerpf(foot_x,side*.121,smoothstep(.69,1.,scooter_exit))
            var shoe_height=lerpf(.426,standing.y,reach_floor)+(.065 if first else .096)*sin(reach_floor*PI)
            standing=Vector3(foot_x,shoe_height,lerpf(.057,standing.z,reach_floor)+.096*sin(reach_floor*PI))
            sole=Quaternion(Vector3.RIGHT,.015+.17*sin(reach_floor*PI))
        elif cycling:
            standing=Vector3(.157*side,.393+.172*sin(step),.046+.172*cos(step))
            sole=Quaternion(Vector3.RIGHT,.088*sin(step))
        elif seated:
            standing=Vector3(.172*side,.091,.304)
            sole=ID
        elif bend:
            standing=standing.lerp(Vector3(.18*side,.09,.148*side),ease)
        elif leap:
            standing.y+=.14+.081*side
            standing.z=side*.23
            sole=Quaternion(Vector3.RIGHT,.32)
        solve(leg,stance,standing,Vector3(.093*side,0,1.),pelvis,sole)
        var goal:=shoulder+Vector3(side*(.062+.017*wt),-.482+run*.2*wt,.058)
        var reach:=-.278*along*wt
        goal.z+=reach+(.162*run*wt)
        goal.y+=absf(reach)*.44
        var hint:=Vector3(side*.36,-.35,-1.)
        if driving:
            var turn=wheel_turn*.98
            goal=Vector3(side*.166*cos(turn),.912+side*.143*sin(turn),.35+.053*side*sin(turn))
            goal=Vector3(side*.278,1.013,.14).lerp(goal,seat_mix)
            hint=Vector3(side*.51,-1.,-.32)
        elif scooting:
            var release=smoothstep(.25,.87,scooter_exit) if side*scooter_side>.0 else smoothstep(.08,.69,scooter_exit)
            goal=Vector3(.29*side-scooter_shift,1.083,.235).lerp(goal,release)
            hint=Vector3(side*.48,-1.,-.47)
        elif cycling:
            goal=Vector3(.269*side,1.13,.425)
        elif action=="piano":
            var hit_key=smoothstep(.0,.115,key_drop[j])*(1.-smoothstep(.19,.26,key_drop[j]))
            var raised=1. if key_accidental[j] else .0
            goal=Vector3(key_hands[j],.91+.027*raised-.045*hit_key+.004*breath,.469+.05*raised+.012*hit_key)
            hint=Vector3(side*.34,-1.,-.39)
        elif seated:
            goal=Vector3(.178*side,.764,.245)
        elif bend and action=="attend":
            # Wait with an open hand below the knee until the other person's
            # arm is within reach. Never stroke the ground while assisting.
            goal=goal.lerp(Vector3(side*.228,.546+.041*side,.274),ease)
            hint=hint.lerp(Vector3(side*.44,-.18,-1.),ease)
        elif bend:
            var lift_hand=.018*cos(stroke_time*8.)
            if side<0.:
                goal=goal.lerp(Vector3(-.015,.439+lift_hand,.436+.053*sin(stroke_time*8.)),ease)
                hint=hint.lerp(Vector3(-.41,-.1,-1.),ease)
            else:goal=goal.lerp(Vector3(.253,.61,.254),ease)
        elif leap:
            goal+=Vector3(.14*side,.14,.14+side*.25)
        elif action=="protest":
            var up_hand=.5+.5*sin(elapsed*5.12+side*.76)
            goal=shoulder+Vector3(side*(.137+.101*up_hand),-.341+.145*up_hand+.14*(1.-side),.39+.084*up_hand)
            hint=Vector3(side*.46,-.91,-.37)
        elif action=="drink" and side<0. and handheld:
            var k=smoothstep(.08,.81,sip_time)*(1.-smoothstep(1.86,2.71,sip_time))
            var tip=smoothstep(.76,1.59,sip_time)*(1.-smoothstep(1.81,2.31,sip_time))
            var cup=Vector3(-.18,1.18,.36).lerp(Vector3(-.007,stature-.246,.218),k)
            cup+=Vector3(.0,.042*tip,.054*sin(k*PI))
            goal=cup+Vector3(-.078,-.038,-.054)
            hint=Vector3(-.85,-1.,.54)
            handheld.position=cup
            handheld.rotation.x=-.49*tip
        elif action=="camera":
            goal=Vector3(.087*side,stature-.18,.263)
        if walking and side>0. and gesture_weight>.002:
            goal=goal.lerp(Vector3(.21,stature-.47,.18),gesture_weight)
        if walking and side<0. and handheld:
            match carrying:
                "camera":
                    goal=Vector3(-.14,1.1+breath*.012,.344)
                    handheld.position=goal+Vector3(.071,0,.042)
                "phone":
                    goal=Vector3(-.127,1.168+breath*.023,.338)
                    handheld.position=goal+Vector3(.015,.066,.057)
                    handheld.rotation.x=.67
                "latte":
                    handheld.rotation.x=0.
                    goal=Vector3(-.257,.984+breath*.027,.312)
                    handheld.position=goal+Vector3(.016,.055,.089)
                "book":
                    goal=Vector3(-.265,.971+.017*breath,.145)
                    handheld.position=goal+Vector3(.02,0.,.117)
                    handheld.rotation.z=1.21
        if action=="piano":
            var fingers=Quaternion(Vector3.UP,-side*.28)*Quaternion(Vector3.RIGHT,-.154)
            solve(b,shoulder,goal,hint,spin,fingers)
        else:solve(b,shoulder,goal,hint,spin,Quaternion(Vector3.RIGHT,.14 if cycling else .40),true)
    movement.animate(self,dt,velocity,action)
    if backpack:
        backpack.transform=torso_pose


# Override the live motion at the shoulder only while the hand is on a door
# or another character. The wrist target is set in world coordinates.
func reach_world(target:Vector3,weight:float,left:=false):
    if weight<=.001:return
    var b=5 if left else 11
    var rot=rig.get_bone_global_pose(2).basis.get_rotation_quaternion()
    var shoulder=rig.get_bone_global_pose(b).origin
    var before=[]
    for i in 3:before.append(rig.get_bone_pose_rotation(b+i))
    var local=rig.to_local(target)
    var gap=local.distance_to(shoulder)
    if gap<.0001:return
    # Offset the wrist from the contact point without crossing the shoulder.
    local=local.move_toward(shoulder,minf(.074,gap*.68))
    solve(b,shoulder,local,Vector3(.56 if left else -.56,-.97,-.27),rot,Quaternion(Vector3.RIGHT,-.09),true)
    for i in 3:rig.set_bone_pose_rotation(b+i,before[i].slerp(rig.get_bone_pose_rotation(b+i),weight))

func shoulder(left:=true)->Vector3:
    return rig.to_global(rig.get_bone_global_pose(5 if left else 11).origin)

func recoil(u:float,deep:bool,left:bool):
    # Coordinated bend at waist, shoulder and knee. Leave the player's root
    # on the floor so there is no camera pop while the pose recovers.
    bent=true
    recoiling=lerpf(recoiling,u,.29)
    var amount=smoothstep(.0,1.,recoiling)
    var sign_=1. if left else -1.
    if deep:
        var height=rig.get_bone_pose_position(0)
        rig.set_bone_pose_position(0,height-Vector3.UP*.263*amount)
        for i in [8,14]:
            var a=rig.get_bone_pose_rotation(i)
            rig.set_bone_pose_rotation(i,a.slerp(Quaternion(Vector3.RIGHT,-1.14),amount))
            var c=rig.get_bone_pose_rotation(i+1)
            rig.set_bone_pose_rotation(i+1,c.slerp(Quaternion(Vector3.RIGHT,1.49),amount))
    var lean=Quaternion(Vector3.RIGHT,amount*(.67 if deep else .28))*Quaternion(Vector3.BACK,amount*sign_*.21)
    rig.set_bone_pose_rotation(1,(lean*rig.get_bone_pose_rotation(1)).normalized())
    var chest=rig.get_bone_global_pose(2)
    torso_pose=chest
    if backpack:backpack.transform=chest.translated_local(Vector3(.0,-.058,.074))
    for i in 2:
        var goal=rig.to_global(chest.origin+Vector3((.26 if i==0 else -.26),.154,.451))
        reach_world(goal,amount,i==0)

func strike(x:float,black:bool):
    var hand=0 if x<-.004 else 1
    key_goal[hand]=clampf(-x+(.041 if hand==0 else -.041),-.631,.631)
    if hand==0:key_goal[1]=minf(key_goal[1],key_goal[0]-.146)
    else:key_goal[0]=maxf(key_goal[0],key_goal[1]+.146)
    key_accidental[hand]=black
    key_drop[hand]=.26

func end_recoil():
    bent=false
    recoiling=.0

func lean_offset()->float:
    return .021*gait*sin(phase)


var manual_grip:=Vector2(-1.,-1.)
var gather_fingers:=.0
var last_gather:=.0

func shape_hands(dt:float,action:String):
    if joints.size()<47:return
    # Thumb opposition plus a graded curve from index finger to little finger.
    for s in 2:
        var w=.277+.36*run
        if action in ["cycle","scoot","drive","camera"]:w=.86
        if action=="piano":w=.035+.058*smoothstep(.0,.14,key_drop[s])
        if action=="swim":w=.044
        if (action=="wave" and s==1) or action=="protest":w=.03
        if gesture_weight>.51 and s==0:w=.82
        if carrying!="" and s==1:w=.55 if carrying!="book" else .32
        if s==1 and hello.lift>0.:w=lerpf(w,.047+.025*hello.swing,hello.weight)
        if action=="drink" and s==1:w=.54
        if action in ["pet","attend"]:w=.11
        if manual_grip[s]>=.0:w=manual_grip[s]
        grasp[s]=lerpf(grasp[s],w,1.-exp(-dt*13.)) if grasp[s]>=0 else w
        var spread_changed=s==1 and absf(gather_fingers-last_gather)>.001
        if absf(relaxed[s]-grasp[s])<(.009 if lod==0 else .158) and not (s==1 and hello.weight>0.) and not spread_changed:continue
        if s==1:last_gather=gather_fingers
        relaxed[s]=grasp[s]
        var sign_side=1. if s==0 else -1.
        var axis=Vector3(.484,-.582*sign_side,-.654*sign_side)
        var opp=Vector3(-.308,-.59*sign_side,.745*sign_side)
        var base=17+s*15
        for finger in 5:
            var q=grasp[s]
            for knuckle in 3:
                var t=[1.16,1.40,.81][knuckle]
                var ang=minf(1.22,t*q*(.80+.052*finger))
                if finger==0:
                    ang=ang*[.55,.62,.45][knuckle]
                    joint_rot(base+knuckle,opp.normalized(),ang)
                else:
                    var idx=base+finger*3+knuckle
                    joint_rot(idx,axis.normalized(),ang)
                    if s==1 and knuckle==0 and gather_fingers>.0:
                        # Adduct the fingers around the rest-pose palm normal.
                        var close=Quaternion(Vector3(.749,-.662,.003).normalized(),[.0,.17,-.012,-.16,-.30][finger]*gather_fingers)
                        rig.set_bone_pose_rotation(idx,close*rig.get_bone_pose_rotation(idx))
                    if s==1 and knuckle==0 and hello.weight>.001:
                        var spread=(finger-2.51)*(.073+.009*hello.swing)*hello.weight
                        var palm=hello.rest.inverse()*Vector3.BACK
                        rig.set_bone_pose_rotation(idx,Quaternion(palm,spread)*rig.get_bone_pose_rotation(idx))

