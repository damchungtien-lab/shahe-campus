extends Node3D
## Optional equipment for free roam. Resolve actions after body, traffic, IK
## and patrol ticks. The equipment pocket, number keys and save data share
## one set of item records. Switching items never transfers ammunition.
const Art=preload("res://scripts/kit_art.gd")
const Fixture=preload("res://scripts/street_fixture.gd")
const Vehicle=preload("res://scripts/vehicle.gd")
const Fall=preload("res://scripts/fall_response.gd")
const UP=Vector3.UP
const IDS=["sable","kite","ember","gale","swift","mist","nova"]
const TITLES=["玄鸟  ·  手枪","风隼  ·  短卡宾枪","余烬  ·  投掷弹","长风  ·  霰弹枪","雨燕  ·  冲锋枪","岚  ·  烟雾弹","星轨  ·  脉冲步枪"]
const KEYS=[KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_MINUS,KEY_EQUAL]
const LEGENDS=["5","6","7","8","9","−","="]
const MODES=["单发","连发","投掷","泵动","三连发","烟幕","脉冲"]
const CAP=[9,24,8,6,27,6,12]
const REFILLS=12
const WEIGHTS=[.78,2.18,.27,2.68,1.67,.23,2.42]
const PACK_WEIGHT=[.011,.013,0.,.028,.009,0.,.012]
const MAG_LABEL=["手枪弹","卡宾枪弹","余烬","霰弹","冲锋枪弹","岚","脉冲电芯"]
const INTERVAL=[.272,.113,.91,.76,.081,.83,.39]
const RELOAD=[1.15,1.32,.0,.53,1.06,.0,1.48]
const SIGHTS=[.102,.165,.0,.117,.123,.0,.165]
const MUZZLES=[Vector3(0,.076,.238),Vector3(0,.095,.49),Vector3.ZERO,Vector3(0,.09,.572),Vector3(0,.077,.27),Vector3.ZERO,Vector3(0,.092,.516)]
const REST=[Vector3(.038,-.027,.027),Vector3(.032,.042,.252),Vector3.ZERO,Vector3(.022,.014,.262),Vector3(.027,.022,.174),Vector3.ZERO,Vector3(.026,.038,.264)]
# Location, position, inventory slot, persistent case ID. The first six
# positions double as migration keys for older per-weapon daily saves.
const LOCKERS=[
    ["教学区",Vector3(41,.104,286.6),0,"steps"],
    ["公寓区",Vector3(275,.104,-4.4),1,"court"],
    ["航空展坪",Vector3(374,.104,89.4),2,"apron"],
    ["田径场",Vector3(381,.104,331),3,"track"],
    ["摄影社旁",Vector3(17.8,.104,261.25),4,"film"],
    ["南湖岸边",Vector3(-10.2,.104,146),5,"lake"],
    ["风洞廊下",Vector3(-259,.104,-105),6,"tunnel"],
    ["西侧林荫道",Vector3(-407,.104,-179),0,"grove"],
    ["东侧草坡",Vector3(236,.104,-131),0,"slope"],
    ["西南花园",Vector3(-249,.104,204),1,"garden"],
    ["北侧连廊",Vector3(-164,.104,-418),1,"north"],
    ["西区台阶",Vector3(-396,.104,-361),2,"terrace"],
    ["南侧步道",Vector3(10,.104,417),2,"avenue"],
    ["西侧长廊",Vector3(-354,.104,143),3,"arcade"],
    ["北园树影",Vector3(16,.104,-200),3,"shade"],
    ["西南栈道",Vector3(-244,.104,378),4,"walk"],
    ["东侧驿站",Vector3(457,.104,-234),4,"parcel"],
    ["西庭连廊",Vector3(-233,.104,20),5,"west"],
    ["南侧庭院",Vector3(-108,.104,235),5,"yard"],
    ["北庭花坛",Vector3(-68,.104,-130),6,"patio"],
    ["场馆外坪",Vector3(233,.104,314),6,"square"]]
# Bone pairs and radii of the posed body, in metres.
const LIMBS=[[0,1,.159],[1,2,.172],[2,3,.16],[3,4,.102],[4,4,.127],
    [5,6,.077],[6,7,.063],[11,12,.077],[12,13,.063],
    [8,9,.099],[9,10,.073],[14,15,.099],[15,16,.073]]
var world
var hero
var fx=preload("res://scripts/impact_fx.gd").new()
var loot=preload("res://scripts/field_loot.gd").new()
var boxes=[]
var tools=[]
var thrown=[]
var opened=[]
var acquired=[]
var ammo=[]
var spare=[]
var gloves=[]
var sleeves=[]
var burst_left=0
var pump_pending=false
var pump_clock:=.0
var inspect_left:=.0
var drift:=Vector2.ZERO
var drift_rate:=Vector2.ZERO
var velocity_sway:=Vector2.ZERO
var previous_view:=Vector2.ZERO
var wildlife_hits=0
var cover_clouds=[]
var smokes=0
var splashes=0
var pellet_count=0
var smoke_blocks=0
var active=-1
var last_slot=-1
var aim=false
var firing=false
var trigger=false
var focus:=.0
var draw_time:=.0
var recovery:=.0
var reload_left:=.0
var rise:=.0
var kick:=.0
var twist:=.0
var marker:=.0
var marker_kind=""
var shot_count=0
var civilian_hits=0
var officer_hits=0
var blasts=0
var bounces=0
var last_contact=""
var last_point=Vector3.ZERO
var next_report:=.0
var noise_time:=.0
var phase:=.0
var pinched=false
var rng=RandomNumberGenerator.new()
var ground_check=true

func setup(root):
    world=root
    hero=world.player
    process_physics_priority=21
    add_child(fx)
    fx.setup(root)
    loot.setup(self)
    process_priority=25
    for name_ in ["right","left"]:
        var glove=Art.attach(self,"glove_"+name_)
        var sleeve=Art.attach(self,"sleeve")
        for part in [glove,sleeve]:
            part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            part.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
            part.hide()
        gloves.append(glove)
        sleeves.append(sleeve)
    for i in LOCKERS.size():
        opened.append(0)
        var slot=LOCKERS[i][2]
        boxes.append(Art.locker(self,LOCKERS[i][1],i,slot,TITLES[slot].get_slice("  ",0)))
    for i in IDS.size():
        acquired.append(false)
        ammo.append(0)
        spare.append(0)
        var item=Art.weapon(self,IDS[i])
        item.visible=false
        tools.append(item)

func clear_scene():
    end_action()
    pins_visible(false)
    loot.clear()
    fx.reset()

func end_action():
    holster()
    for e in thrown:e.node.queue_free()
    thrown.clear()
    cover_clouds.clear()

func reset():
    clear_scene()
    last_point=Vector3.ZERO
    var saved=world.journey.state.armory
    loot.reset(saved.get("ground",{}) if saved is Dictionary else {})
    last_slot=IDS.find(saved.get("last","")) if saved is Dictionary else -1
    for i in IDS.size():
        var data=saved.get(IDS[i],{}) if saved is Dictionary else {}
        if not data is Dictionary:data={}
        acquired[i]=data.get("found",false)==true
        ammo[i]=clampi(int(data.get("rounds",0)),0,CAP[i]) if acquired[i] else 0
        spare[i]=clampi(int(data.get("reserve",0)),0,capacity(i)) if not throwable(i) else 0
    var cases=saved.get("cases",{}) if saved is Dictionary else {}
    if not cases is Dictionary:cases={}
    for i in LOCKERS.size():
        var legacy=saved.get(IDS[i],{}) if i<6 and saved is Dictionary else {}
        var day=legacy.get("day",0) if legacy is Dictionary else 0
        opened[i]=clampi(int(cases.get(LOCKERS[i][3],day)),0,world.climate.day)
        update_case(i)
        boxes[i].get_node("lid").rotation.x=-1.9 if depleted(i) else .0
    rng.seed=1793
    last_contact=""
    next_report=.0
    noise_time=.0
    wildlife_hits=0
    splashes=0
    smokes=0
    pellet_count=0
    smoke_blocks=0
    shot_count=0
    blasts=0
    bounces=0
    civilian_hits=0
    officer_hits=0
    phase=.0
    pins_visible(true)

func pins_visible(enabled:bool):
    for box in boxes:
        box.visible=enabled
        box.collision_layer=1 if enabled else 0

func throwable(i:int)->bool:
    return i in [2,5]

func save_items():
    var inventory={"cases":{},"last":IDS[last_slot] if last_slot>=0 else ""}
    for i in LOCKERS.size():
        if opened[i]>0:inventory.cases[LOCKERS[i][3]]=opened[i]
    for i in IDS.size():
        inventory[IDS[i]]={"found":acquired[i],"rounds":ammo[i],"reserve":spare[i]}
    inventory.ground=loot.history.duplicate(true)
    world.journey.state.armory=inventory

func depleted(i:int)->bool:
    return opened[i]>0 and opened[i]==world.climate.day

func update_case(i:int):
    var lit=.0 if depleted(i) else 1.
    boxes[i].get_node("lid").set_instance_shader_parameter("status_light",lit)
    boxes[i].get_node("box").set_instance_shader_parameter("status_light",lit)

func map_pin(i:int):
    var info=LOCKERS[i]
    var slot=info[2]
    var label=info[0]+"   ·   "+TITLES[slot].get_slice("  ",0)+("  已搜" if depleted(i) else "")
    return [label,boxes[i].position+Vector3(.0,.08,1.42),PI,slot,depleted(i)]

func offer(scene,pos:Vector3):
    loot.offer(scene)
    for i in boxes.size():
        var at=boxes[i].global_position
        if pos.distance_squared_to(at)>4.84 or absf(pos.y-at.y)>.72:continue
        if not world.life.clear_line(pos+UP*1.04,at+UP*.47,5):continue
        if depleted(i):
            if scene.secondary=="":scene.secondary="装备箱已空   ·   次日补给"
        else:scene.offer("locker","搜查装备箱   ·   "+TITLES[LOCKERS[i][2]],i,-2.41)

func eligible()->bool:
    return world.hands.eligible() and not world.hands.busy() and not world.hands.selected_item and not world.life.down and not world.life.response.target and not world.tour.active and world.screen=="play" and hero.active

func capacity(i:int)->int:
    return CAP[i] if throwable(i) else CAP[i]*REFILLS

func available(i:int)->int:
    return ammo[i] if throwable(i) else spare[i]

func equipment_mass()->float:
    var kg=.0
    for i in IDS.size():
        if throwable(i):kg+=WEIGHTS[i]*ammo[i]
        else:kg+=WEIGHTS[i]*int(acquired[i])+PACK_WEIGHT[i]*(ammo[i]+spare[i])
    return kg

func pocket_slot()->int:
    if active>=0:return active
    if last_slot>=0 and (acquired[last_slot] or spare[last_slot]>0):return last_slot
    for i in IDS.size():
        if acquired[i] or spare[i]>0:return i
    return 0

func pocket_block(i:int)->String:
    if active==i:return ""
    if not acquired[i]:return "已收好弹药，尚未获得装备" if spare[i]>0 else "尚未获得，按 M 查找补给"
    if throwable(i) and ammo[i]==0:return "已用尽，按 M 查找补给"
    if world.hands.held:return "请先收好或放下"+world.hands.held.label
    if not world.hands.eligible() or world.hands.busy() or world.hands.selected_item or world.life.down or world.life.response.target or world.tour.active:
        return "请结束当前动作再取出装备"
    return ""

func stow():
    if active<0:return
    var name_=TITLES[active].get_slice("  ",0)
    holster()
    world.announce("已收进背包   ·   "+name_+"      O   武器与弹药")
    world.sound.emit("mail",.09)
    world.journey.pending_save=.45

# Only the issued item fills a magazine. Collecting a loose pack during a
# reload adds reserve without skipping the remaining animation. Return the
# amount actually transferred, so partial packs can remain on the ground.
func grant(i:int,amount:int,includes_weapon:bool,top_up:=false)->int:
    if i<0 or i>=IDS.size() or amount<=0:return 0
    var first=includes_weapon and not acquired[i]
    var moved=0
    if throwable(i):
        moved=mini(amount,CAP[i]-ammo[i])
        ammo[i]+=moved
    else:
        if first or top_up:
            var fill=mini(amount,CAP[i]-ammo[i])
            ammo[i]+=fill
            moved+=fill
        var extra=mini(amount-moved,capacity(i)-spare[i])
        spare[i]+=extra
        moved+=extra
    if moved>0:
        if includes_weapon:acquired[i]=true
        last_slot=i
        world.journey.pending_save=.49
    return moved

func search(index:int):
    if index<0 or index>=LOCKERS.size() or depleted(index):return
    var i=LOCKERS[index][2]
    if not eligible():
        world.announce("请先空出双手并结束当前动作")
        return
    var amount=CAP[i]*(6 if acquired[i] else 7)
    if throwable(i):amount=CAP[i]
    var count=grant(i,amount,true,true)
    if count<=0:
        world.announce("携带量已满，补给已保留")
        return
    opened[index]=world.climate.day
    update_case(index)
    equip(i)
    world.announce(TITLES[i]+"   +%d     /     O   背包     0   收起"%count)
    world.sound.emit("shut",.18,1.18)

func cease():
    firing=false
    trigger=false
    aim=false
    burst_left=0
    inspect_left=.0

func holster():
    cease()
    if active>=0:
        tools[active].hide()
        hero.figure.manual_grip=Vector2(-1,-1)
    for part in gloves+sleeves:part.hide()
    pump_pending=false
    pump_clock=.0
    drift=Vector2.ZERO
    drift_rate=Vector2.ZERO
    velocity_sway=Vector2.ZERO
    active=-1
    draw_time=.0
    reload_left=.0
    rise=.0
    kick=.0
    focus=.0
    recovery=.0
    marker=.0
    pinched=false

func equip(i:int):
    if acquired[i] and throwable(i) and ammo[i]<=0:
        world.announce("已用尽，按 M 查找补给")
        return
    if not acquired[i]:
        world.announce("按 M 打开地图，按 G 查看装备箱，按 "+LEGENDS[i]+" 筛选")
        return
    if not eligible():
        world.announce("请先空出双手并结束当前动作")
        return
    holster()
    active=i
    last_slot=i
    world.hands.request=""
    hero.gesture_time=.0
    previous_view=Vector2(hero.view_yaw,hero.view_pitch)
    tools[i].show()
    world.sound.emit("click",.13,.77)
    pose(.0)
    tools[i].reset_physics_interpolation()

func reload():
    if active<0 or throwable(active) or reload_left>.0 or ammo[active]>=CAP[active]:return
    if spare[active]<=0:
        world.announce("备弹用尽   ·   M 再按 G 查看补给")
        return
    if active==3 and pump_clock>.0:return
    reload_left=RELOAD[active]
    inspect_left=.0
    burst_left=0
    firing=false
    trigger=false
    world.sound.emit("kit_pump" if active==3 else "kit_reload",.24,1.28 if active==3 else 1.15/RELOAD[active])

func input(e)->bool:
    if e is InputEventKey and e.pressed and not e.echo:
        var key=e.physical_keycode if e.physical_keycode else e.keycode
        if key==KEY_U and active>=0 and world.hands.nearby and world.hands.eligible():
            holster()
            return false
        if key==KEY_U and not world.hands.held and not world.hands.nearby:
            var pieces=loot.close_pieces()
            if pieces:
                loot.collect(pieces)
                return true
        if key in KEYS:
            var slot=KEYS.find(key)
            if active!=slot:equip(slot)
            return true
        if active<0:return false
        if key==KEY_0:
            stow()
            return true
        if key==KEY_R:
            reload()
            return true
        if key==KEY_X:
            if reload_left<=.0 and recovery<=.0 and not firing:
                aim=false
                inspect_left=2.18 if inspect_left<=.0 else .0
            return true
        if key in [KEY_U,KEY_K,KEY_Y]:return true
        if key in [KEY_F,KEY_P,KEY_B,KEY_Z,KEY_H,KEY_F2,KEY_1,KEY_2,KEY_3,KEY_4]:
            holster()
    if active<0 or not e is InputEventMouseButton:return false
    if e.pressed and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:inspect_left=.0
    if e.button_index==MOUSE_BUTTON_RIGHT:
        aim=e.pressed
        return true
    if e.button_index==MOUSE_BUTTON_LEFT:
        firing=e.pressed
        if e.pressed:
            if active==3 and reload_left>.0 and ammo[active]>0:reload_left=.0
            if reload_left<=0. and burst_left==0:trigger=true
        return true
    return false

# The view model follows the render camera between simulation steps. Never
# feed a spectator camera back into body IK or simulation recoil.
func _process(_dt):
    if active>=0 and hero.fps_cam and not world.frozen:pose(.0,true)

func assist_motion(dt:float):
    var now=Vector2(hero.view_yaw,hero.view_pitch)
    var delta=Vector2(angle_difference(previous_view.x,now.x),now.y-previous_view.y)
    previous_view=now
    var movement=hero.velocity.dot(hero.right(hero.view_yaw))
    var latency=Vector2(movement*.002,-hero.velocity.y*.003)
    if not world.archive.preference.motion:
        velocity_sway=Vector2.ZERO
        return
    drift_rate-=(delta.limit_length(.14)*1.53+drift*dt*184.)
    drift_rate*=exp(-dt*17.)
    drift=(drift+drift_rate*dt).limit_length(.024)
    velocity_sway=velocity_sway.lerp(latency+drift+Vector2(sin(phase)*.002,.0),1.-exp(-dt*16.))

func place_glove(index:int,where:Vector3,basis:Basis):
    var sign_=1. if index else -1.
    var glove=gloves[index]
    var sleeve=sleeves[index]
    glove.global_transform=Transform3D(basis,where)
    var wrist=where+basis*Vector3(.026*sign_,-.014,-.078)
    var elbow=world.camera.to_global(Vector3(-.24*sign_,-.36,-.084))
    var axis=elbow.direction_to(wrist)
    sleeve.global_transform=Transform3D(Basis.looking_at(-axis,UP).scaled_local(Vector3(1.,1.,maxf(.4,elbow.distance_to(wrist)/.283))),wrist)

func pose(_dt:float,render_only:=false):
    var item=tools[active]
    var fig=hero.figure
    var loaded=not throwable(active)
    var long_arm=active in [1,3,4,6]
    var presenting=smoothstep(.0,.32,draw_time)
    var lift=maxf(focus,smoothstep(.0,.44,rise))*presenting
    var t=1.-reload_left/RELOAD[active] if loaded else 1.
    var lower=smoothstep(.0,.19,t)*(1.-smoothstep(.69,.98,t))
    var turn=smoothstep(.0,.45,inspect_left)*(1.-smoothstep(1.74,2.18,inspect_left))
    var drop=(1.-presenting)*.75+.4*lower
    var walk=minf(1.,absf(hero.ground_speed)*.43)
    var running=smoothstep(4.05,5.65,hero.ground_speed)*(1.-focus)*(1.-turn)*(1.-lower)
    drop+=running*.37
    var sway=sin(phase*2.01)*(.006+.021*walk)*(1.-focus)
    var pitch=hero.view_pitch*lift-.49*(1.-lift)-.51*drop+kick*.092+sway
    var rot=Basis(UP,hero.heading+twist*kick)*Basis(Vector3.RIGHT,-pitch)*Basis(Vector3.BACK,-lower*.53+.04*sin(phase))
    var shoulder=fig.shoulder(false)
    var hand=shoulder+rot*Vector3(.067 if long_arm else .136,-.19+.228*lift-drop*.19,(.244 if long_arm else .39)+(.038*lift if loaded else .0)-kick*.047)
    var pump=smoothstep(.07,.19,pump_clock)*(1.-smoothstep(.23,.39,pump_clock))
    var offset=REST[active]-Vector3.BACK*(pump*.083)
    # Leave the shoulder before reaching for a magazine. Draw outward
    # only after clearing the well, then bring the hand back to the rest.
    var reach=smoothstep(.153,.357,t)*(1.-smoothstep(.408,.632,t))
    var across=smoothstep(.25,.417,t)*(1.-smoothstep(.421,.545,t))
    var mag_offset=Vector3(across*.052,-reach*(.126 if active==0 else .165),reach*.022)
    var touching=Vector3(.017,-.053 if long_arm else -.004,.129 if long_arm else .106)+mag_offset
    if active==3:
        mag_offset=Vector3(0.,-.026-reach*.082,-.03*reach)
        touching=Vector3(.012,.006,.094)+mag_offset
    var left_pos=offset.lerp(touching,lower)
    if hero.fps_cam:
        var cam=world.camera
        var view=cam.global_basis*Basis(UP,PI)
        var pos=Vector3(-.172,-.191,.329) if loaded else Vector3(-.191,-.14,.347)
        if long_arm:pos=Vector3(-.152,-.214,.288)
        if active==4:pos=Vector3(-.144,-.196,.302)
        if loaded:pos=pos.lerp(Vector3(.0,-SIGHTS[active],.39 if long_arm else .44),focus)
        var reload_pos=Vector3(-.041,-.021,.545) if long_arm else Vector3(-.052,-.022,.386)
        var check_pos=Vector3(-.064,-.087,.51) if long_arm else Vector3(-.061,-.079,.344)
        pos=pos.lerp(reload_pos+Vector3(.012*across,.017*reach,.0),lower)
        pos=pos.lerp(check_pos if loaded else Vector3(-.036,-.031,.297),turn)
        var bank=smoothstep(.035,.272,t)*(1.-smoothstep(.707,.968,t))
        var yaw=(.126 if long_arm else .085)*(1.-focus)+twist*kick
        yaw+=turn*(1.01+.22*sin(3.*inspect_left))+bank*(.914 if long_arm else .85)
        var bend=-.061*(1.-focus)-kick*[.105,.075,.0,.16,.049,.0,.068][active]-.04*lower-.12*turn
        var roll=bank*(.51+.079*across)+turn*(-.49+.31*sin(4.*inspect_left))
        yaw+=running*.47
        bend+=running*.32
        roll-=running*.22
        var shift=Vector3(.046*running,-(1.-presenting)*.124+sway-running*.053,-kick*.044)
        shift+=Vector3(velocity_sway.x,velocity_sway.y,.0)*(1.-focus)
        hand=cam.global_position+view*(pos+shift)
        rot=view*Basis(UP,yaw)*Basis(Vector3.RIGHT,bend)*Basis(Vector3.BACK,roll)
    elif turn>.0:
        hand+=UP*turn*.14
        rot=rot*Basis(UP,.69*turn)*Basis(Vector3.BACK,-.37*turn)
    if not loaded:
        var follow=smoothstep(.37,.78,recovery)
        hand+=rot*Vector3(.0,follow*.175,-follow*.14)
        item.visible=ammo[active]>0 and recovery<.38
    item.global_transform=Transform3D(rot,hand)
    if loaded:
        var mag=item.get_node(IDS[active]+"_mag")
        mag.position=mag_offset
        mag.visible=reload_left>.0 if active==3 else true
        mag.rotation.z=.157*across
        if active==6:
            item.set_instance_shader_parameter("status_light",.1 if ammo[active]==0 else 1.+kick)
            mag.set_instance_shader_parameter("status_light",.1 if ammo[active]==0 and t<.39 else 1.)
        item.get_node(IDS[active]+"_slide").position.z=-pump*.083 if active==3 else -.039*maxf(kick,smoothstep(.8,.84,t)*(1.-smoothstep(.85,.93,t)))
    var first=hero.fps_cam
    item.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF if first else Node.PHYSICS_INTERPOLATION_MODE_INHERIT
    for j in 2:
        gloves[j].visible=first and (j==0 or loaded)
        sleeves[j].visible=gloves[j].visible
    if first:
        gloves[0].set_instance_shader_parameter("curl_index",kick)
        gloves[1].set_instance_shader_parameter("release_fingers",clampf(lower-reach*.74+turn*.27,.0,1.))
        place_glove(0,hand+rot*Vector3(-.006,-.013,-.004),rot)
        if loaded:
            var roll=1.47*(1.-lower) if long_arm else .42*(1.-lower)
            var hold=Vector3(.0,.043,.0) if long_arm else Vector3(.029,-.01,-.004)
            place_glove(1,hand+rot*(hold.lerp(touching,lower)+Vector3.BACK*offset.z*(1.-lower)),rot*Basis(Vector3.BACK,-roll+.157*across))
    if render_only:return
    fig.reach_world(hand,1.,false)
    if loaded:fig.reach_world(hand+rot*left_pos,1.,true)
    fig.manual_grip=Vector2(.91 if loaded else -.1,.93)

func ray(a:Vector3,b:Vector3,ignore=null)->Dictionary:
    var omit=[hero.get_rid()]
    if ignore:omit.append(ignore.get_rid())
    var q=PhysicsRayQueryParameters3D.create(a,b,1|4|16,omit)
    q.hit_from_inside=true
    return get_world_3d().direct_space_state.intersect_ray(q)

# Water has no solid surface in the swimming controller. Limit the ray
# to the actual basin and preserve a nearer bridge, kerb, prop or vehicle.
func contact(a:Vector3,b:Vector3)->Dictionary:
    var result=ray(a,b)
    # The campus has a continuous horizontal walking slab at 10 cm.
    # Its top sits slightly ABOVE the visible pools, including on the
    # last short step of a falling droplet. Ignore just that face inside
    # an open basin. Keep bridge decks, coping and all prop colliders.
    if result and result.collider.name=="Solids" and result.normal.y>.999 and absf(result.position.y-.10)<.001 and hero.water.basin(result.position)>0:
        result={}
    if a.y<=b.y or b.y>.086 or a.y<.065:return result
    var limit=a.distance_squared_to(result.position) if result else INF
    for i in range(1,hero.water.LEVEL.size()):
        var h=hero.water.LEVEL[i]
        if a.y<h or b.y>h:continue
        var p=a.lerp(b,(a.y-h)/(a.y-b.y))
        if a.distance_squared_to(p)<limit and hero.water.basin(p)==i:
            return {"water":i,"position":p,"normal":UP}
    return result

func obscured(a:Vector3,b:Vector3)->bool:
    for cloud in cover_clouds:
        var nearest=Geometry3D.get_closest_point_to_segment(cloud.point,a,b)
        if nearest.distance_squared_to(cloud.point)<cloud.radius*cloud.radius:return true
    return false

func fog(at:Vector3):
    smokes+=1
    last_contact="mist"
    last_point=at
    world.sound.at("kit_hiss",at,.49,.93,55.)
    cover_clouds.append({"point":at+UP*1.18,"age":.0,"next":.0,"radius":.0})
    alert_people(at)

func haze(dt:float):
    for i in range(cover_clouds.size()-1,-1,-1):
        var c=cover_clouds[i]
        c.age+=dt
        if c.age>7.5:
            cover_clouds.remove_at(i)
            continue
        c.radius=3.2*smoothstep(.0,.86,c.age)*(1.-smoothstep(5.15,7.5,c.age))
        if c.age<c.next or c.age>5.67:continue
        c.next+=.16
        for j in 4:
            var out=Vector3.BACK.rotated(UP,rng.randf()*TAU)
            var span=rng.randf_range(.22,.78)*c.radius
            var start=c.point+out*span+UP*rng.randf_range(-.91,.41)
            var move=out*.55+UP*rng.randf_range(.18,.64)
            fx.puff(start,move,rng.randf_range(2.7,4.1),2.12,Color(.33,.422,.453,.95))

func targets()->Array:
    var actors=[]
    for p in world.people.live:
        if p.actor and p.figure and not p.claimed and p.actor.visible:
            actors.append([p,p.figure,false])
    for a in world.life.patrol.team:
        if is_instance_valid(a.body):actors.append([a,a.person,true])
    return actors

func trace(from:Vector3,to:Vector3,actors:Array)->Dictionary:
    var result=contact(from,to)
    var end:Vector3=to if result.is_empty() else result.position
    var fwd=from.direction_to(to)
    var limit=from.distance_to(end)
    if limit<.001:return result
    for row in actors:
        var fig=row[1]
        var mid=fig.global_position+UP*.95
        if Geometry3D.get_closest_point_to_segment(mid,from,end).distance_squared_to(mid)>4.:continue
        var skeleton=fig.rig
        var xf=skeleton.global_transform
        var pts=[]
        for i in 17:pts.append(xf*skeleton.get_bone_global_pose(i).origin)
        for pair in LIMBS:
            var a=pts[pair[0]]
            var b=pts[pair[1]]
            var r=pair[2]
            var pt=Geometry3D.get_closest_points_between_segments(from,end,a,b) if a!=b else [Geometry3D.get_closest_point_to_segment(a,from,end),a]
            var sq=pt[0].distance_squared_to(pt[1])
            if sq>r*r:continue
            var near=maxf(.0,from.distance_to(pt[0])-sqrt(maxf(.0,r*r-sq)))
            if near>=limit:continue
            limit=near
            var impact=from+near*fwd
            var bone=pair[0] if impact.distance_squared_to(a)<impact.distance_squared_to(b) else pair[1]
            result={"actor":row,"position":impact,"bone":bone}
    for animal in world.fauna.living:
        if not animal.actor or not animal.actor.visible:continue
        if Geometry3D.get_closest_point_to_segment(animal.pos,from,end).distance_squared_to(animal.pos)>1.2:continue
        var joints=world.fauna.joints(animal)
        for j in 2:
            var pt=Geometry3D.get_closest_points_between_segments(from,end,joints[j],joints[j+1])
            var r=[.123,.123,.123,.081,.048,.107][animal.type]*animal.size
            var sq=pt[0].distance_squared_to(pt[1])
            if sq>=r*r:continue
            var near=maxf(.0,from.distance_to(pt[0])-sqrt(r*r-sq))
            if near>=limit:continue
            limit=near
            result={"animal":animal,"position":from+near*fwd}
    return result

func alert_people(at:Vector3):
    for animal in world.fauna.living:
        if animal.pos.distance_squared_to(at)<121. and world.life.clear_line(at,animal.pos+UP*.14,5):
            world.fauna.startle(animal,at,false)
    for p in world.people.live:
        if not p.actor or p.down or p.claimed or p.type in ["sit","bike"] or p.stunned>.0:continue
        var d=p.actor.position-at
        if d.length_squared()>256. or absf(d.y)>3.:continue
        if not world.life.clear_line(p.actor.position+UP*1.28,at,5):continue
        p.alarm=2.38+fmod(float(p.index)*.731,1.67)
        p.escape=d.slide(UP).normalized()
        p.witness=.0
        p.greeting=.0
        p.distraction=18.
        p.tending=.0

func react(row,bone:int,point:Vector3,dir:Vector3,strength:float):
    var actor=row[0]
    var fig=row[1]
    var was_down=actor.down!=null
    var impulse=dir.slide(UP).normalized()*strength
    if row[2]:
        actor.kick=impulse
        actor.stagger=1.64
        actor.bumped=1.41
        actor.jogging=.0
        if not actor.down:
            world.life.patrol.officer_down(actor)
            actor.down=Fall.new()
            actor.down.begin(world,fig,impulse,4.8)
            actor.stagger=actor.down.duration()
        officer_hits+=1
        last_contact="patrol"
    else:
        actor.alarm=.0
        world.life.affect(actor,impulse,21.+strength*3.,1.14,false,true)
        actor.at_fault=true
        civilian_hits+=1
        last_contact="resident"
    world.life.response.allow_time=.0
    fx.mark_body(fig,bone,point,dir)
    marker=.24
    marker_kind=last_contact
    if not was_down:world.life.incident(3 if row[2] else 2,"袭击巡警" if row[2] else "伤及行人")

func surface(hit,dir:Vector3):
    var body=hit.collider
    var car=body.get_parent()
    if hit.normal.length_squared()<.1:hit.normal=-dir
    var steel=body is Fixture or car is Vehicle or body in boxes
    last_contact="metal" if steel else "stone"
    fx.impact(hit,last_contact)
    if car is Vehicle:
        car.integrity=maxf(.0,car.integrity-4.)
        car.dent(hit.position,hit.normal,4.21)
    elif body is RigidBody3D and not body.freeze:
        body.apply_impulse(dir*.81,hit.position-body.global_position)

func projectile(eye:Vector3,origin:Vector3,dir:Vector3,cover:Dictionary,actors:Array,seen:Dictionary):
    var aim_end=eye+dir*112.
    var sight=trace(eye,aim_end,actors)
    var target=sight.get("position",aim_end)
    if (target-origin).dot(dir)<.0:target=aim_end
    var line=origin.direction_to(target)
    var hit=cover if cover else trace(origin,origin+line*112.,actors)
    pellet_count+=1
    if active==6:fx.arc(origin,hit.get("position",target))
    if not hit:return
    last_point=hit.position
    # A group of pellets makes separate surface marks, but a single
    # reaction and one incident per living subject.
    if hit.has("actor"):
        var fig=hit.actor[1]
        if seen.has(fig):return
        seen[fig]=true
        react(hit.actor,hit.bone,hit.position,line,[3.2,3.79,0.,4.6,2.84,.0,4.2][active])
    elif hit.has("animal"):
        if seen.has(hit.animal):return
        seen[hit.animal]=true
        wildlife_hits+=1
        last_contact="wildlife"
        marker=.18
        world.fauna.startle(hit.animal,origin,true)
        fx.spray(hit.position,line,.48)
        world.sound.at("kit_thud",hit.position,.27,1.16)
        world.life.incident(1,"惊扰动物")
    elif hit.has("water"):
        last_contact="water"
        splashes+=1
        fx.splash(hit.position,line,.55 if active==3 else 1.)
    else:surface(hit,line)

func fire():
    var item=tools[active]
    if ammo[active]<=0:
        firing=false
        burst_left=0
        world.sound.emit("click",.153,.78)
        if not throwable(active) and spare[active]>0:reload()
        else:world.announce("已用尽   ·   在地图查找装备箱")
        return
    var cam=world.camera
    var dir=-cam.global_basis.z
    var eye=cam.global_position
    var shoulder=hero.figure.shoulder(false)
    var muzzle=item.to_global(MUZZLES[active])
    var cover=ray(shoulder,muzzle)
    var origin=muzzle if not cover else cover.position-dir*.05
    if throwable(active) and cover:
        world.announce("前方有遮挡，无法投掷")
        return
    ammo[active]-=1
    shot_count+=1
    recovery=INTERVAL[active]
    world.journey.pending_save=.71
    rise=1.
    if throwable(active):
        toss(origin,dir)
        return
    if active==4:
        if burst_left==0:burst_left=mini(3,ammo[active]+1)
        burst_left-=1
        if burst_left==0:recovery=.262
    var actors=targets()
    var spread=lerpf(.012,.0009,focus)+.009*kick+.0019*hero.ground_speed
    var side=cam.global_basis.x
    var vertical=cam.global_basis.y
    dir=(dir+side*rng.randf_range(-spread,spread)+vertical*rng.randf_range(-spread,spread)).normalized()
    last_contact="air"
    last_point=eye+dir*112.
    var eject=item.to_global(Vector3(-.021,.08,.055))
    fx.discharge(origin,dir,eject,-item.global_basis.x,active)
    world.sound.emit("kit_"+IDS[active],.48,rng.randf_range(.96,1.04))
    fx.reflect_sound(origin,dir)
    if next_report<=.0:
        world.life.incident(1,"枪响")
        next_report=2.47
    var seen={}
    for j in (8 if active==3 else 1):
        var d=dir
        if j>0:
            var angle=j*2.39996+rng.randf_range(-.31,.31)
            d=(dir+(side*cos(angle)+vertical*sin(angle))*sqrt(j/7.)*lerpf(.062,.047,focus)).normalized()
        projectile(eye,origin,d,cover,actors,seen)
    if noise_time<=.0:
        alert_people(shoulder)
        noise_time=.42
    if active==3:
        pump_pending=true
        pump_clock=.001
    kick=1.
    twist=rng.randf_range(-.044,.044)
    if world.archive.preference.motion:
        world.life.shake=maxf(world.life.shake,.035 if active==3 else .018)
        hero.view_pitch=minf(1.29,hero.view_pitch+[.018,.012,.0,.043,.008,.0,.015][active])

func toss(origin:Vector3,dir:Vector3):
    var node=Art.weapon(self,IDS[active])
    node.global_position=origin
    node.reset_physics_interpolation()
    thrown.append({"node":node,"mist":active==5,"v":dir*11.1+UP*3.27+hero.velocity*.51,"time":1.79,"rest":false,"wet":false})
    world.sound.emit("click",.21,.57)
    last_contact="flight"

func tick_throw(dt:float):
    for i in range(thrown.size()-1,-1,-1):
        var e=thrown[i]
        var q=e.node
        e.time-=dt
        if not e.rest:
            e.v-=UP*9.81*dt
            var to=q.position+e.v*dt
            var hit=contact(q.position,to+e.v.normalized()*.047)
            if hit.has("water"):
                fx.splash(hit.position,e.v.normalized(),1.36)
                splashes+=1
                q.position=hit.position
                e.rest=true
                e.wet=true
            elif not hit.is_empty():
                var n=hit.normal if not hit.normal.is_zero_approx() else -e.v.normalized()
                q.position=hit.position+n*.052
                e.v=e.v.bounce(n)*.46
                world.sound.at("kit_ping",q.position,.14,.62)
                bounces+=1
                if e.v.length()<.64:e.rest=true
            else:q.position=to
            q.rotate_x(dt*e.v.length()*1.52)
        if e.time<=.0:
            # Recovery can clear all remaining throws during damage resolution.
            var at=q.global_position
            thrown.remove_at(i)
            q.queue_free()
            if e.mist:fog(at)
            elif e.wet:
                blasts+=1
                last_contact="water"
                last_point=at
                fx.splash(last_point,UP,2.85)
                world.life.incident(1,"水面冲击")
            else:detonate(at)
            if world.life.timer>.0:return

func detonate(at:Vector3):
    blasts+=1
    last_point=at
    last_contact="blast"
    world.sound.at("kit_blast",at,.81,1.,165.)
    world.life.incident(2,"爆炸")
    fx.burst(at)
    for row in targets():
        var fig=row[1]
        var chest=fig.rig.to_global(fig.rig.get_bone_global_pose(2).origin)
        var d=at.distance_to(chest)
        if d>6.7 or not ray(at,chest).is_empty():continue
        var dir=at.direction_to(chest)
        react(row,2,chest-dir*.12,dir,1.7+4.*(1.-d/6.7))
    alert_people(at)
    var player_at=hero.position+UP
    var gap=player_at.distance_to(at)
    if world.archive.preference.motion:world.life.shake=maxf(world.life.shake,.14*(1.-smoothstep(2.,25.,gap)))
    if gap<6.7 and ray(at,player_at).is_empty():
        world.life.damage((1.-gap/6.7)*86.,"爆炸冲击")
        if gap<4.6:world.life.knock_down(at.direction_to(player_at).slide(UP)*4.,5.7)
    for rig in world.furniture.fixtures:
        var point=rig.closest(at+UP*.76)
        var dist=point.distance_to(at)
        if dist>5.6 or not ray(at,point,rig).is_empty():continue
        var n=(point-at).slide(UP).normalized()
        if n.is_zero_approx():n=Vector3.BACK
        world.furniture.blast(rig,point,n,1.-dist/5.6)
    for p in world.hands.props:
        if not p.visible or p.freeze or p.position.distance_to(at)>5.3:continue
        if ray(at,p.position,p).is_empty():p.apply_central_impulse((at.direction_to(p.position)+UP*.57)*p.mass*4.9)
    for car in world.rides:
        if not is_instance_valid(car) or not car.blocker or car.global_position.distance_to(at)>7.:continue
        var pt=car.global_position+UP*.74
        if not ray(at,pt,car.blocker).is_empty():continue
        var amount=1.-smoothstep(.0,7.,at.distance_to(pt))
        car.dent(at,at.direction_to(pt),4.3+amount*8.)
        car.integrity=maxf(.0,car.integrity-27.*amount)

func _physics_process(dt):
    if not world or not world.journey.active or world.frozen:return
    if ground_check:
        ground_check=false
        for box in boxes:
            var hit=ray(box.position+UP*1.62,box.position-UP*.53,box)
            if hit and hit.normal.y>.87:box.position.y=hit.position.y
    loot.tick(dt)
    phase+=dt*2.7
    for i in boxes.size():
        var lid=boxes[i].get_node("lid")
        var target=-1.9 if depleted(i) else .0
        if lid.rotation.x!=target:
            update_case(i)
            lid.rotation.x=move_toward(lid.rotation.x,target,dt*3.85)
    next_report=maxf(.0,next_report-dt)
    noise_time=maxf(.0,noise_time-dt)
    fx.tick(dt)
    tick_throw(dt)
    haze(dt)
    if active<0:return
    if not eligible():
        holster()
        return
    assist_motion(dt)
    inspect_left=maxf(.0,inspect_left-dt)
    if pump_clock>.0:
        pump_clock+=dt
        if pump_pending and pump_clock>=.155:
            pump_pending=false
            var item=tools[active]
            fx.fragment(item.to_global(Vector3(-.034,.067,.063)),-item.global_basis.x*1.52+UP*1.14,"hull")
            world.sound.emit("kit_pump",.31,1.)
        if pump_clock>.49:pump_clock=.0
    draw_time+=dt
    recovery=maxf(.0,recovery-dt)
    if throwable(active) and ammo[active]<=0 and recovery<=.0:
        holster()
        return
    kick=maxf(.0,kick-dt*6.8)
    rise=maxf(.0,rise-dt*1.76)
    marker=maxf(.0,marker-dt)
    focus=move_toward(focus,1. if aim and reload_left<=.0 and inspect_left<=.0 else .0,dt*5.6)
    if reload_left>.0:
        reload_left=maxf(.0,reload_left-dt)
        if reload_left<=.0:
            var add=mini(spare[active],CAP[active]-ammo[active])
            if active==3:add=mini(add,1)
            ammo[active]+=add
            spare[active]-=add
            world.journey.pending_save=.52
            if active==3 and spare[active]>0 and ammo[active]<CAP[active]:reload()
    var pending=trigger or burst_left>0 or (firing and active==1)
    if pending:rise=1.
    pose(dt)
    var muzzle=tools[active].to_global(MUZZLES[active])
    pinched=not ray(hero.figure.shoulder(false),muzzle).is_empty()
    if pending and draw_time>.31 and reload_left<=.0 and recovery<=.0:
        trigger=false
        fire()

func inspect()->Dictionary:
    var out={"equipped":active+5 if active>=0 else 0,"aiming":aim,"focus":focus,"reload":reload_left>.0,
        "shells":fx.dropped,"holes":fx.pits.size(),"scars":fx.injuries.size(),"officer_hits":officer_hits,
        "resident_hits":civilian_hits,"rounds_fired":shot_count,"blast_count":blasts,"in_flight":thrown.size(),
        "throw_bounces":bounces,"last_hit":last_contact,"last_hit_at":[last_point.x,last_point.y,last_point.z],
        "startled_people":world.people.live.filter(func(u):return u.alarm>.0).size(),
        "patrol_down":world.life.patrol.team.filter(func(u):return u.down!=null).size(),"smoke":fx.plumes,"sparks":fx.sparks,"arcs":fx.arcs,
        "blocked":pinched,"equipped_mesh":active>=0 and tools[active].visible}
    out.merge({"mist_count":smokes,"clouds":cover_clouds.size(),"smoke_blocks":smoke_blocks,
        "sprays":fx.blood_events,"splashes":splashes,"ripples":fx.rings.size(),"water_returns":fx.wet_falls,
        "wildlife_hits":wildlife_hits,"pellets":pellet_count,"burst_left":burst_left,"pumping":pump_clock>.0,
        "inspecting":inspect_left>.0,"gloves":gloves[0].visible,"stains":fx.stains.size()})
    out.merge(loot.inspect())
    out.case_count=LOCKERS.size()
    out.kit_owned=acquired.count(true)
    out.kit_packed=out.kit_owned-int(active>=0)
    out.kit_mass=equipment_mass()
    out.kit_focus=world.ui.selection+5 if world.screen=="bag" and world.ui.tab==1 else 0
    out.opened_cases=opened.count(world.climate.day)
    out.map_count=world.ui.map_list.size() if world.screen=="map" else 0
    for i in IDS.size():
        out[IDS[i]]=ammo[i]
        out[IDS[i]+"_reserve"]=spare[i]
        out[IDS[i]+"_owned"]=acquired[i]
        out[IDS[i]+"_empty"]=depleted(i)
    return out
