extends RefCounted
## Interactive hall directories. Short activities share the dialogue page,
## while their effects live in the same journey as the rest of campus.
var world
var h={}
var tier=0
var question=0
var title=""
var anchor=Vector3.ZERO
const QUIZ=[
    ["一张纸折出左右对称的两个机翼，放手后纸飞机能在空中向前滑行。下列哪一种力始终指向地面？","重力","升力","轻轻的纸飞机也有重量。"],
    ["操场跑道的弯道处，为什么外圈选手通常要向前错开起跑？","外圈半径更大","外圈风更大","角度相同时，半径越大，弧长越长。"],
    ["一圈校园观察记录里，哪一项可以直接描述一段声音的音高？","频率","响度","听到的音高主要随基频变化，响度反映声音有多响。"],
    ["从沙河图书馆圆庭抬头，能看到被空中花园围住的穹顶。花园在游戏里的哪一层？","六层","地下一层","从六层的露台回望，正好和中庭的天窗相遇。"],
    ["站在湖岸面对自己的水中倒影，哪一项在平静水面反射时发生了翻转？","垂直于水面的方向","沿岸的东西方向","水面像一面水平放置的镜子。"],
    ["在相同的镜位拍摄同一栋楼，拉长镜头的焦距，画面会有什么变化？","取景范围变窄","取景范围变宽","在游戏的摄影模式里滚动滚轮也能看到这个变化。"],
    ["空中航拍想让主楼和图书馆同时入镜，应该先试哪一种镜头？","广角","长焦","广角镜头在同一位置能收进更大的场景。"],
    ["一架滑翔机在无风的空中绕操场一周又回到了原地。它的水平位移是多少？","零","一圈的长度","位移由起点和终点决定，路程记录走过的路径。"]]
const MEALS=["番茄鸡蛋面","麻酱凉面","香菇鸡肉饭","葱油拌面","三鲜水饺","红豆小圆子"]
const VIEW_TEXT=["楼顶的风比楼下大。站到电梯旁，按 E 选 R，可以看见另一侧的校园。","隔着玻璃，最忙的是楼下的自行车。上天台试一试长焦，把校园的道路压成一行。","这栋楼也有属于自己的天际线。电梯里的 R 通向天台，按 P 可以留下一张相片。"]
const LABELS={"canteen":"点一份热饭","dorm":"回宿舍休息","hotel":"住一晚","clinic":"休息片刻","pool":"泳池使用说明","site":"参观未来展","post":"认领一件包裹","tunnel":"气流课堂","class":"旁听小测","lab":"做一道实验题","forum":"参加交流会","office":"校园问答","design":"设计工作坊","studio":"创作小测"}
func label(building:Dictionary)->String:
    return LABELS.get(building.use,"打开活动卡")
func show(ref):
    h=ref[0]
    tier=int(ref[1])
    question=posmod(int(h.id)+tier*3,QUIZ.size())
    title=h.lift[2][tier+int(h.first)][4]
    anchor=world.player.position
    var head=h.name+"  ·  "+str(tier+1)+"F"
    var text=""
    var choices=[]
    match h.use:
        "canteen":
            var a=posmod(int(h.id)+tier+world.climate.day,MEALS.size())
            text="刚出锅的两份热食。吃完去校园散步吧，接下来的两分钟里跑起来也会更轻快。"
            for j in 2:choices.append([MEALS[(a+j)%MEALS.size()],"wing_eat"+str((a+j)%MEALS.size())])
        "dorm","hotel":
            text="把背包放下，睡到清晨再出发。也可以把这里设为落脚点，以后在任意楼内的活动牌选择回来。所有卧室和陈设均为游戏创作。"
            choices=[["睡到早上七点","wing_morning"],["设为落脚点","wing_home"]]
        "clinic":
            text="走廊上放着一只安静的挂钟。想在候诊区看看窗外变幻的光线吗？"
            choices=[["休息一小时，恢复生命","wing_wait"]]
        "pool":
            text="沿五条泳道的任一条入水。在水中按 H 进入 50 米往返计时，W 出发，Shift 加速，触壁自动转身。再次按 H 取消。"
            choices=[["走到出发台","wing_pool"]]
        "site":
            text="这里是依照施工体量创作的未来展厅。楼内空间、展览与天台是对落成之后的想象。在真正的校园里，请在施工区域以外参观。"
            choices=[["去天台看看","wing_roof"]]
        "post":
            text="包裹里有一封写给未来自己的信，还有一张折了四次的地图。图上的一个地点被金色的墨水圈了起来。"
            choices=[["把地点标在地图上","wing_parcel"]]
        _:
            var q=QUIZ[question]
            text=q[0]
            choices=[[q[1],"wing_right"],[q[2],"wing_wrong"]]
            if posmod(int(h.id)+tier+world.climate.day,2)==0:choices.reverse()
    if world.journey.state.base_camp.size()==4 and choices.size()<3:choices.append(["回落脚点","wing_return"])
    choices.append(["离开","bye"])
    world.moments.display(title,head,text,choices)
func act(choice:String):
    var state=world.journey.state
    var notice=""
    match choice:
        "wing_wrong":
            world.moments.display("再想一想",title,"换个角度观察，会不会得到另外一种答案？",[["再答一次","wing_retry"],["先离开","bye"]])
            return
        "wing_retry":
            show([h,tier])
            return
        "wing_right":
            world.moments.display("正确",title,QUIZ[question][3]+" "+VIEW_TEXT[question%3],[["去天台","wing_roof"],["留在这里","bye"]])
        "wing_morning":
            world.daily.rest(true)
            world.climate.live.stop(false)
            world.life.heal(100.)
            if world.atmosphere.clock>=7.:world.climate.day+=1
            world.atmosphere.clock=7.
            world.atmosphere.update_lighting()
            world.fading=.83
            notice="早上七点   ·   新的一天"
        "wing_home":
            state.base_camp=[anchor.x,anchor.y+.097,anchor.z,world.player.heading]
            notice="已设为落脚点   ·   "+h.name
        "wing_return":
            if state.base_camp.size()==4:
                var x=state.base_camp
                world.player.teleport(Vector3(x[0],x[1],x[2]),x[3])
                world.fading=.66
                world.journey.refresh_place()
            return
        "wing_pool":
            world.player.teleport(Vector3(265.91,.242,375.75),PI*.5)
            notice="入水后按 H 开始计时"
        "wing_roof":
            var dest=h.lift[2].back()
            world.player.teleport(Vector3(dest[0],dest[1],dest[2]),h.lift[1])
            world.fading=.63
            notice=h.name+"    /    天台"
        "wing_parcel":
            var k=world.journey.suggestion()
            if k<0:k=posmod(world.climate.day,8)
            var letter=world.journey.LETTERS[k]
            world.journey.mark(letter.view,letter.place)
            notice="信封上画的是   ·   "+letter.place
        "wing_wait":
            world.daily.rest(false)
            world.climate.live.stop(false)
            world.life.heal(100.)
            world.atmosphere.clock+=1.
            if world.atmosphere.clock>=24.:
                world.atmosphere.clock-=24.
                world.climate.day+=1
            world.atmosphere.update_lighting()
            notice="窗外的时间   ·   "+world.climate.time_label()
        _:
            if choice.begins_with("wing_eat"):
                state.meals+=1
                world.daily.restore(76.,22.,45.)
                world.moments.meal_time=120.
                world.life.heal(42.)
                notice=MEALS[int(choice.right(1))]+"   ·   饭后体力充沛"
    var key=str(h.id)+"_"+str(tier)
    state.sessions[key]=world.climate.day
    if state.sessions.size()>=5:world.journey.badge("audit")
    world.journey.pending_save=1.
    world.sound.emit("ding",.17,1.26)
    if notice:world.announce(notice)

