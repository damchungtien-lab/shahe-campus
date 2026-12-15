extends RefCounted
## Settings kept independently of the three journeys. All toggles apply live.
const TABS=["画面","声音","操控与时间"]
const ROWS=[
    [["quality","画面预设",["节能","均衡","高","摄影"]],["scale","渲染比例",[.5,.62,.74,.85,1.,1.12,1.25]],["raytrace","硬件光线追踪"],["shadows","日光阴影"],["fullscreen","全屏"],["vsync","垂直同步"],["hud","漫游界面"],["photo_grid","取景网格"]],
    [["volume","总音量",.05],["music","配乐音量",.05],["radio","校园电台"],["captions","环境音字幕"],["steps","脚步音量",.05]],
    [["sensitivity","镜头灵敏度",.1],["invert","反转纵向视角"],["motion","跟随镜头摇摆"],["time_scale","时间流速",[0.,.25,.5,1.,2.,4.]],["weather","天气自动变化"]]]
const NOTES={
    "quality":"预设会调整植被、人物、雨雪、阴影距离和水面倒影的精度。",
    "scale":"只调整三维世界的分辨率，文字和界面保持原始清晰度。",
    "raytrace":"使用 Vulkan 光线追踪计算静态物体遮蔽、反射与间接光，首次启用会短暂停顿。",
    "shadows":"树木、人物和建筑会在阳光下投出移动的影子。",
    "fullscreen":"按 F11 可以随时切换全屏和窗口。",
    "vsync":"将画面刷新与显示器同步。关闭后可以减少部分设备的输入延迟。",
    "hud":"按 Tab 隐藏或显示漫游提示。菜单和地图始终可用。",
    "photo_grid":"按 P 举起相机后，显示三分构图参考线。",
    "volume":"调整游戏中全部声音的音量。",
    "music":"分别调整三首原创乐曲与环境声的平衡。",
    "steps":"单独调节走路、跑步和落地声。慢走与蹲行的声音会更轻。",
    "radio":"漫游时按 N 切换曲目。默认曲目会随昼夜和交通方式改变。",
    "captions":"显示钟声、猫叫与其他校园声响的简短提示。",
    "sensitivity":"调整鼠标与方向键转动镜头的速度。",
    "invert":"向上移动鼠标时向下看。",
    "motion":"让飞行时的镜头跟随机翼轻轻倾斜。",
    "time_scale":"标准速度下，约三分半钟经过一小时。设为暂停仍可按 T 换时段。",
    "weather":"自动在晴天、云、阵雨、雨后与薄雾之间过渡。按 R 还可以切换到小雪。"}
var world
var prefs:Dictionary
var rt_capable:=false
var gpu:=""
var isolated:=false
var section:=0
var scale_changed=false
var base_size:=Vector2i(1600,900)
func initialise(root,args):
    world=root
    prefs=world.archive.preference
    isolated=world.testing
    gpu=RenderingServer.get_video_adapter_name()
    rt_capable=world.ray.supported()
    if not rt_capable:prefs.raytrace=false
    if "--rt" in args and rt_capable:prefs.raytrace=true
    if "--low" in args:
        prefs.quality=0
        prefs.raytrace=false
        prefs.scale=.68
        prefs.fullscreen=false
    if "--windowed" in args:prefs.fullscreen=false
    if "--fullscreen" in args:prefs.fullscreen=true
    if "--disable-vsync" in OS.get_cmdline_args():prefs.vsync=false
    if not isolated:
        var screen=DisplayServer.screen_get_usable_rect()
        if screen.size.x<1620 or screen.size.y<955:
            var w=mini(1440,mini(screen.size.x-68,floori((screen.size.y-88)*16./9.)))
            base_size=Vector2i(w,roundi(w*9./16.))
            DisplayServer.window_set_size(base_size)
            DisplayServer.window_set_position(screen.position+(screen.size-base_size)/2)
        if prefs.fullscreen:window()
        apply_sync()
    quality()
    for id in ["sensitivity","scale","time_scale","weather","raytrace"]:apply(id)

func quality():
    var q=prefs.quality
    world.grove.density=q
    world.grove.refresh()
    world.mirror.preset=q
    world.furniture.quality=q
    world.traffic.quality=q
    world.people.quality=q
    world.climate.set_quality(q)
    var sky=world.atmosphere
    sky.quality=q
    sky.sun.shadow_enabled=prefs.shadows
    sky.sun.directional_shadow_max_distance=[75.,126.,210.,296.][q]
    sky.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q==0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
    sky.sun.directional_shadow_split_1=.22 if q==0 else .085
    sky.env.ssao_enabled=q>=1
    sky.env.ssr_enabled=q>=2
    sky.env.ssr_max_steps=144 if q==3 else 88
    sky.env.glow_enabled=q>=1
    sky.env.ssil_enabled=q==3
    sky.env.ssil_radius=3.94
    sky.env.ssil_intensity=.83

func window():
    if isolated:return
    if prefs.fullscreen:
        base_size=DisplayServer.window_get_size()
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
    else:
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
        DisplayServer.window_set_size(base_size)
        var h=DisplayServer.screen_get_usable_rect()
        DisplayServer.window_set_position(h.position+(h.size-base_size)/2)
func apply_sync():
    if not isolated:
        DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if prefs.vsync else DisplayServer.VSYNC_DISABLED)
func apply(id:String):
    match id:
        "scale":
            var view=world.get_viewport()
            view.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
            view.scaling_3d_scale=prefs.scale
            view.use_taa=true
        "quality","shadows":quality()
        "raytrace":
            if prefs.raytrace and not rt_capable:
                world.announce("设备未开放所需的 Vulkan 光追功能")
                prefs.raytrace=false
            if prefs.raytrace!=world.ray_on:
                prefs.raytrace=world.enable_rt(prefs.raytrace)
        "time_scale":world.climate.time_scale=prefs.time_scale
        "weather":world.climate.auto_weather=prefs.weather
        "volume","music","radio":world.sound.preference()
        "vsync":apply_sync()
        "fullscreen":window()
        "sensitivity":world.sensitivity=prefs.sensitivity
func formatted(row:Array)->String:
    var id=row[0]
    var v=prefs[id]
    if id=="quality":return row[2][v]
    if id=="raytrace" and not rt_capable:return "设备不支持"
    if v is bool:return "开" if v else "关"
    if id in ["volume","music","steps","scale"]:return "%d %%"%roundi(v*100)
    if id=="time_scale" and v==0.:return "暂停"
    return str(snappedf(v,.01))+" ×"
func change(row:Array,d:int):
    var id=row[0]
    var now=prefs[id]
    if id=="quality":
        prefs[id]=posmod(now+d,4)
    elif now is bool:prefs[id]=not now
    elif row[2] is Array:
        var arr=row[2]
        var k=0
        var diff=INF
        for i in arr.size():
            if absf(arr[i]-now)<diff:
                k=i
                diff=absf(arr[i]-now)
        prefs[id]=arr[posmod(k+d,arr.size())]
    else:
        var val=snappedf(now+row[2]*d,.01)
        prefs[id]=clampf(val,.35,2.5) if id=="sensitivity" else clampf(val,0.,1.)
    apply(id)
    world.sound.emit("click",.114,1.04+.04*d)
func flip(key:String):
    prefs[key]=not prefs[key]
    apply(key)
    world.archive.store_preferences()

