extends RefCounted
## Precomputed pedestrian & lane routes. Arc length, never the frame number,
## advances a traveller. Reversed itineraries share all of the source data.
var anchors:=[]
var ids:={}
var paths:={}
var cached:={}
var drives:=[]
var passable:Image
var grades:Image
var indoors={}
var track

class Route:
    var line=PackedVector3Array()
    var arc=PackedFloat32Array()
    var total:=0.
    var loop:=false
    var rate:=0.
    var stops=[]
    func _init(points:Array,closed:bool):
        loop=closed
        for i in range(0,points.size(),2):
            var p=Vector3(points[i],.111,points[i+1])
            if i>0:
                var d=p.distance_to(line[-1])
                if d<.015:continue
                total+=d
            line.append(p)
            arc.append(total)
        if closed:
            total+=line[-1].distance_to(line[0])
            line.append(line[0])
            arc.append(total)
    func at(s:float)->Vector3:
        var t=fposmod(s,total) if loop else clampf(s,0.,total)
        var i=clampi(arc.bsearch(t),1,line.size()-1)
        return line[i-1].lerp(line[i],(t-arc[i-1])/maxf(.001,arc[i]-arc[i-1]))
    func direction(t:float,d:=1.)->Vector3:
        return (at(t+d)-at(t-d)).normalized()
    func nearest(p:Vector3)->float:
        var best=INF
        var out=0.
        for i in line.size():
            var d=p.distance_squared_to(line[i])
            if d<best:
                best=d
                out=arc[i]
        return out
    func points_array()->PackedVector3Array:return line

func prepare(data):
    var db=JSON.parse_string(FileAccess.get_file_as_string("res://world/routes.json"))
    for row in db.anchors:
        ids[row[0]]=anchors.size()
        anchors.append({"id":row[0],"title":row[1],"pos":Vector3(row[2],.111,row[3])})
    paths=db.links
    for key in db.indoors:indoors[key]=true
    grades=load("res://art/grades.png").get_image()
    if grades.is_compressed():grades.decompress()
    for drive in db.drives:
        var route=Route.new(drive.curve,true)
        route.rate=drive.speed
        for stop in drive.stops:
            route.stops.append([route.arc[int(stop[0])],int(stop[1])])
        route.stops.sort_custom(func(a,b):return a[0]<b[0])
        drives.append(route)
    var pts=[]
    for p in data.track:pts.append_array(p)
    track=Route.new(pts,true)
    passable=load("res://art/walking.png").get_image()
    if passable.is_compressed():passable.decompress()

func path(a:int,b:int):
    var key=str(mini(a,b))+"_"+str(maxi(a,b))
    if not cached.has(key):cached[key]=Route.new(paths[key],false)
    return cached[key]

func nearest(p:Vector3)->int:
    var d=INF
    var index=0
    for i in anchors.size():
        var q=p.distance_squared_to(anchors[i].pos)
        if q<d:
            d=q
            index=i
    return index

func valid(p:Vector3)->bool:
    var x=roundi(p.x)+544
    var y=roundi(p.z)+544
    if x<0 or x>=1088 or y<0 or y>=1088:return false
    return passable.get_pixel(x,y).r>.5

func safe_point(p:Vector3,radius:float=14.)->Vector3:
    if valid(p):return p
    for r in range(1,ceili(radius)+1):
        for j in range(6*r):
            var t=TAU*j/(6*r)
            var v=p+Vector3(cos(t),0,sin(t))*r
            if valid(v):return v
    return anchors[nearest(p)].pos

func pos(key:String)->Vector3:return anchors[ids[key]].pos
func title(key:String)->String:return anchors[ids[key]].title


func floor_height(p:Vector3)->float:
    var x=clampi(roundi(p.x*2.)+1088,0,2175)
    var z=clampi(roundi(p.z*2.)+1088,0,2175)
    return grades.get_pixel(x,z).r*.255

