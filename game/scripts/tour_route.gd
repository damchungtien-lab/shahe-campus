extends RefCounted
## Each chapter is addressed by the curb, not the landmark. The camera and
## passengers can turn toward the subject without altering the driving path.
const GRAND=[
    [0,94.,56.,118.,-22.,"图书馆","从圆庭往上看，书架沿着弧线一层层展开。走上木阶两边的楼梯，去二楼找一扇面朝校园的窗。"],
    [1,399.,42.,465.,34.,"东门","从东门进来，第一眼常常落在天空。等车转过弯，留意草地上的机翼。"],
    [-1,354.,135.,348.,86.,"航空展坪","二〇二五年，沙河馆的室外展区迎来了十二架退役飞机。草地像一页摊开的飞行日记。"],
    [4,217.,264.,271.,312.,"咏曼剧场","同一座综合馆，能听见球鞋摩擦地板的声音，也能听见一架钢琴。演出散场时，台阶上还坐着人。"],
    [-1,7.,322.,7.,254.,"世纪之钟","把钟、湖面和远处的主楼放在同一个画框里。正好赶上整点的话，先别急着走。"],
    [2,-156.,69.,-228.,30.,"西区实验楼","实验室的灯一盏盏亮起来，校园的另一半故事才刚刚开始。拐过前面的树荫，我们就回到中轴线。"],
    [-1,-5.,62.,0.,1.,"天空之镜","主楼、镜池和南门串起了校园中轴。风停的时候，水面的倒影会替天空补上另一半。"]]
const EAST=[
    [3,220.,-121.,260.,-145.,"学生公寓","一天的第一站，是楼下的车铃声。沿着宿舍区的小路转个弯，就能闻到早餐的香气。"],
    [-1,424.,-136.,437.,-129.,"东区食堂","午间的队伍散去，靠窗的位置就空了出来。你记得第一顿在沙河吃的饭吗？"],
    [1,399.,39.,446.,3.,"东门","校门内，展品与来往的同学共用一片天空。换乘南风环线，还能从展坪另一面看过去。"],
    [-1,278.,44.,325.,87.,"草地上的机翼","沙河馆把展览延伸到室外。趁着天还亮，从机翼的影子底下走过，听听草地上的风。"]]

var lane
var chapters=[]
var total:=.0
var origin:=.0
var axis:=.0
var stop=-1
var label=""
var branch=false
var segment=0
var covered=.0
var lateral=.0
var along=.0
var remaining=.0
var distance=.0
var lane_point=Vector3.ZERO
var current={}
var turn=.0

func prepare(world,index:int):
    stop=index
    branch=index==3
    lane=world.nav.drives[5 if branch else 8]
    label="晨光东线" if branch else "南风环线"
    total=lane.total
    var rows=EAST if branch else GRAND
    chapters.clear()
    for item in rows:
        var arc=lane.nearest(Vector3(item[1],.111,item[2]))
        if item[0]==index:origin=arc
        chapters.append({"stop":item[0],"at":arc,"p":lane.at(arc),"look":Vector3(item[3],6.,item[4]),"title":item[5],"text":item[6]})
    for row in chapters:row["dist"]=fposmod(row.at-origin,total)
    chapters.sort_custom(func(a,b):return a.dist<b.dist)
    var home=chapters[0].duplicate()
    home.dist=total
    chapters.append(home)
    segment=0
    current=chapters[0]
    along=origin
    covered=.0
    axis=.0
    distance=.0
    lateral=.0
    remaining=.0

func next():
    segment+=1
    current=chapters[segment]

func track(p:Vector3):
    # Project the driver's position onto the centre of the lane to eliminate
    # the 1.8 metre steps in the navigation data.
    var t=lane.nearest(p)
    var direction=lane.direction(t,1.21)
    along=fposmod(t+(p-lane.at(t)).dot(direction),lane.total)
    lane_point=lane.at(along)
    lateral=(p-lane_point).dot(Vector3(direction.z,0.,-direction.x))
    axis=fposmod(along-origin,total)
    if axis>total-51. and segment<2:axis-=total
    if axis<53. and segment==chapters.size()-1:axis+=total
    distance=p.distance_to(current.p)
    remaining=maxf(.0,current.dist-axis)
    if remaining<.1 and distance>8.:remaining=distance
    var a=lane.direction(along+3.)
    var b=lane.direction(along+21.)
    turn=atan2(a.cross(b).y,a.dot(b))
    if absf(lateral)<18. and segment>0:
        covered=maxf(chapters[segment-1].dist,minf(current.dist,axis))

