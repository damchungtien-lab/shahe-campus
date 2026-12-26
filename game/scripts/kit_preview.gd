extends SubViewport
## A separate inspection camera keeps the real weapon, hands and ammo state
## untouched when the bag is opened during a reload or in a first person view.
var stage=Node3D.new()
var lens=Camera3D.new()
var last=-1
var props={}

func _ready():
    size=Vector2i(1152,480)
    own_world_3d=true
    transparent_bg=true
    msaa_3d=Viewport.MSAA_4X
    render_target_update_mode=SubViewport.UPDATE_DISABLED
    add_child(stage)
    add_child(lens)
    lens.projection=Camera3D.PROJECTION_ORTHOGONAL
    lens.near=.01
    lens.far=5.
    lens.current=true
    lens.position=Vector3(2.2,.57,.32)
    lens.look_at(Vector3.ZERO)
    var studio=Environment.new()
    studio.background_mode=Environment.BG_COLOR
    studio.background_color=Color(0,0,0,0)
    studio.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    studio.ambient_light_color=Color("c5d6e1")
    studio.ambient_light_energy=.81
    studio.tonemap_mode=Environment.TONE_MAPPER_ACES
    lens.environment=studio
    for item in [[Vector3(1.3,2.,-.95),"ffedd7",1.71],[Vector3(-1.,.85,.2),"9ae8ff",2.27],[Vector3(.38,-.75,.12),"89bfff",.54]]:
        var light=DirectionalLight3D.new()
        light.light_color=Color(item[1])
        light.light_energy=item[2]
        add_child(light)
        light.position=item[0]
        light.look_at(Vector3.ZERO)

func stop():
    render_target_update_mode=SubViewport.UPDATE_DISABLED
    last=-1

func preview(kit,index:int,t:float,motion:bool):
    if index<0 or index>=kit.IDS.size():return
    var changing=last!=index
    if changing:
        for obj in props.values():obj.hide()
        if not props.has(index):props[index]=kit.Art.weapon(stage,kit.IDS[index])
        var node=props[index]
        node.show()
        var bb=node.get_aabb()
        for piece in node.get_children():
            if piece is MeshInstance3D and piece.visible:
                bb=bb.merge(piece.transform*piece.get_aabb())
        node.position=-bb.get_center()
        lens.size=maxf(bb.size.z/1.93,bb.size.y*1.51)
        last=index
    if not motion and not changing:return
    var yaw=sin(t*1.43)*.26 if motion else .0
    stage.rotation=Vector3(-.092,yaw,.045)
    render_target_update_mode=SubViewport.UPDATE_ALWAYS if motion else SubViewport.UPDATE_ONCE
