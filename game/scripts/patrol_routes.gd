extends RefCounted
## Each route starts at a numbered stand, crosses the forecourt and uses
## the same gap in the entrance. Campus intersections use a parent tree
## baked from the actual public walk mask and road surface classes.
const SIZE=1088
const MID=544
const DIR=[Vector2i.ZERO,Vector2i.RIGHT,Vector2i(1,1),Vector2i.DOWN,Vector2i(-1,1),
    Vector2i.LEFT,Vector2i(-1,-1),Vector2i.UP,Vector2i(1,-1)]
const ROAD=[Vector2(13.,488.),Vector2(11.1,483.),Vector2(11.,477.),
    Vector2(12.5,470.),Vector2(20.7,456.),Vector2(23.18,446.),Vector2(23.18,429.),
    Vector2(26.,421.),Vector2(28.,414.)]
var data=PackedByteArray()

func prepare():
    var packet=FileAccess.get_file_as_bytes("res://world/patrol_routes.dat")
    data=packet.decompress(SIZE*SIZE,FileAccess.COMPRESSION_DEFLATE)
    if data.size()!=SIZE*SIZE or code(Vector2i(28,414))!=9:
        push_error("Invalid station route map")

func code(p:Vector2i)->int:
    if p.x< -MID or p.y< -MID or p.x>=MID or p.y>=MID or data.is_empty():return 0
    return data[(p.y+MID)*SIZE+p.x+MID]

func road(p:Vector2)->bool:
    return p.y>=415. or (code(Vector2i(p.round()))&16)!=0

func near_point(goal:Vector2)->Vector2i:
    var c=Vector2i(goal.round()).clamp(Vector2i(-MID,-MID),Vector2i(MID-1,MID-1))
    if code(c):return c
    var closest=Vector2i(28,414)
    var best=INF
    # A report may be upstairs, at the lake or inside an unwalkable block.
    # Stop at the nearest reachable ground, never at a made-up interior node.
    for r in range(1,79):
        if r>best+1.:break
        for t in range(-r,r):
            for d in [Vector2i(t,-r),Vector2i(r,t),Vector2i(-t,r),Vector2i(-r,-t)]:
                var p=c+d
                if not code(p):continue
                var gap=Vector2(p).distance_to(goal)
                if gap<best:
                    best=gap
                    closest=p
    return closest

func extend(points:PackedVector2Array,to:Vector2):
    var start=points[-1]
    var n=ceili(start.distance_to(to)/1.12)
    for j in range(1,n+1):points.append(start.lerp(to,float(j)/n))

func itinerary(berth:Vector3,at:Vector3)->PackedVector2Array:
    var goal=Vector2(at.x,at.z)
    var start=Vector2(berth.x,berth.z)
    var points=PackedVector2Array([start])
    if goal.y>447. and goal.distance_to(start)<24.:
        extend(points,goal)
        return points
    extend(points,Vector2(start.x,497.9))
    extend(points,Vector2(lerpf(start.x,13.,.64),491.6))
    for p in ROAD:
        if goal.y>446. and goal.y>=p.y:
            extend(points,goal)
            return points
        extend(points,p)
    var tail=PackedVector2Array()
    var cell=near_point(goal)
    for i in 2490:
        var value=code(cell)&15
        if value==9:break
        if value<=0 or value>=DIR.size():return points
        tail.append(Vector2(cell))
        cell+=DIR[value]
    tail.reverse()
    points.append_array(tail)
    return points

# Rerouting retains the current position. Backtrack to a shared junction
# when the new destination lies on another branch of the tree.
func retarget(trail:PackedVector2Array,fresh:PackedVector2Array,patrol,here:Vector3)->PackedVector2Array:
    # Wheel samples have steering and braking error. Match by proximity,
    # never by float equality with the planned centre line.
    var lookup={}
    for i in fresh.size():lookup[Vector2i(fresh[i].round())]=i
    for index in range(trail.size()-1,-1,-1):
        var spot=trail[index]
        var cell=Vector2i(spot.round())
        var match_at=-1
        for step in DIR:
            var item=lookup.get(cell+step,-1)
            if item<=match_at:continue
            if spot.distance_squared_to(fresh[item])>2.4:continue
            var from=Vector3(spot.x,here.y,spot.y)
            if not patrol.foot_path(from,Vector3(fresh[item].x,here.y,fresh[item].y)):continue
            match_at=item
        if match_at<0:continue
        var way=trail.slice(index)
        way.reverse()
        way.append_array(fresh.slice(match_at))
        return way
    var back=trail.duplicate()
    back.reverse()
    back.append_array(fresh)
    return back
