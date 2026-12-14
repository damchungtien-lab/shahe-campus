"""Roads, plazas and planted beds. Survey IDs are stable OSM way ids, never array indices in the engine."""
from mesh import *
import basins
from shapely.ops import unary_union
from scipy.interpolate import splprep,splev
from shapely import affinity
SURVEY=json.loads(Path('data/survey.json').read_text(encoding='utf8'))
ways=SURVEY['ways']
def pts(i):return ways[i]['pts']
def survey_poly(i):return Polygon(pts(i)).buffer(0)
def line(points,width):return LineString(points).buffer(width*.5,quad_segs=4)
def smooth(points,n=128,closed=False,smoothness=1):
    pts=np.array(points,dtype=float)
    tck,u=splprep(pts.T,s=smoothness,per=closed,k=min(3,len(pts)-1))
    return np.array(splev(np.linspace(0,1,n),tck)).T.tolist()
def join(p):return unary_union(p)
def fix(q):return shp.set_precision(q,.002)
def strips(m,poly,y,t,h,tex,col):
    if poly.is_empty:return
    inner=poly.buffer(-t,quad_segs=2)
    m.flat(poly.difference(inner),y+h,tex,col)
    m.sides(poly,y,y+h,tex,shade(col,.85))
    m.sides(inner,y+h,y,tex,shade(col,.84))
def circle(x,z,r):return Point(x,z).buffer(r,quad_segs=32)
def pond():
    pts2=pts(15)
    return Polygon(smooth(pts2,100,True,2)).buffer(0)
def campus_edge():return survey_poly(0)
def mroad(x):return 60.1-x*.049
def road_network():
    roads=[]
    def road(p,w=7.5):roads.append((p,w))
    road(pts(203)[1:]+pts(207)[1:13],14)
    road([(219,-424),(219,-211),(220,48),(219,138),(219,240),(218,320),(218,431)],13.4)
    road(pts(191)[:-3],11)
    road(pts(201),8)
    road(pts(211),7)
    road(pts(186),7)
    road(pts(202)[1:],8)
    road(pts(223));road(pts(222));road([(-468,-173),(-331,-173),(-245,-167)],6.5)
    road([(-470,-420),(-332,-420),(-153,-423)])
    road([(-472,-420),(-467,-175),(-459,-45),(-451,76)])
    road([(-460,-54),(-314,-48)])
    road([(-443,101),(-420,310),(-408,415),(-304,418),(-130,416)])
    road([(-420,310),(-354,311),(-278,311),(-235,280)])
    road(pts(194));road(pts(197));road(pts(198),7.7)
    road(pts(42),7.2);road(pts(199),7.8);road(pts(200),6.7)
    road(pts(177)[1:]);road([(-170,-99),(-171,-80),(-171,-15)],5.5)
    road([(161,-96),(163,51)],7.7)
    road([(339,-213),(341,-59),(332,-59),(332,44)],6.3)
    road(pts(225),8.2);road(pts(183)[1:],7.4)
    road([(220,239),(360,238),(350,279),(338,358),(338,404)],6.6)
    road([(219,269),(307,267),(310,270),(310,354),(338,358)],5.8)
    road([(345,238),(345,404)],4.3)
    road([(219,-337),(488,-337)],4.2)
    for x in [-9,29]:road([(x,325),(x+1,413),(x+1,434)],9)
    return roads
def ground(m):
    rng=random.Random(1815)
    m.extras['roads']=road_network()
    drive=fix(join([line(p,w) for p,w in road_network()]).buffer(3,quad_segs=4).buffer(-3,quad_segs=4))
    # Central walk, teaching courtyards and the two promenades surrounding the pool.
    plaza=[survey_poly(14),rect(7,237,61,150),rect(96,228,129,166),rect(-105,274,118,88),
           rect(-119,159,87,124),rect(-24,243,48,36),rect(0,-16,42,150),
           rect(0,-111,143,32),rect(0,-86,141,17),rect(0,45,144,14),rect(116,31,87,38),
           rect(117,-81,87,25),rect(-176,-35,183,110),rect(124,-18,84,115),rect(4,157,27,31),
           rect(446,-7,48,32),rect(461,22,45,13),rect(324,-5,168,20),
           rect(326,-124,163,21),rect(-246,-300,91,20),rect(-450,84,38,47),
           rect(203,99,25,25),rect(11,430,77,39),rect(270,270,79,25),
           rect(-89,-87,32,18),rect(-281,-50,16,99)]
    beds=[rect(6,211,20,59),rect(9,305,19,21),rect(11,349,16,18),rect(12,394,16,18),
          rect(6.9-9,247,7,9),rect(6.9+9,247,7,9),rect(6.9-9,260,7,9),rect(6.9+9,260,7,9),
          rect(5,171,4,8),rect(38,255,7,27),rect(36,192,7,42),rect(-18,210,7,42),
          rect(-38,277,6,49),rect(101,223,12,22),rect(-109,273,23,12),
          rect(-121,138,24,13),rect(106,190,11,12),rect(62,253,17,16),
          rect(6,332,8,3)]
    pool=rect(0,-17,32,115);lake=pond()
    # Geometry around central fountain and lake. Water gets a separate draw layer.
    for water,level in [(pool,.085),(lake,.066)]:
        m.flat(water,level,SOLID,1,kind=WATER)
    basins.mirror(m,pool)
    basins.south_lake(m,lake)
    strips(m,pool.buffer(.65,join_style='mitre'),.04,.65,.165,9,'dfdeda')
    strips(m,lake.buffer(.35),.02,.35,.18,17,'aaa69a')
    water_first=len(m.colliders)
    m.hit(0,-.88,-47.85,31.9,4.12,53.1)
    m.hit(0,-.88,11.1,31.9,4.12,58.7)
    m.ramps.extend([])
    for (x,z),(xx,zz) in pair(list(lake.exterior.coords)):
        m.hit((x+xx)/2,-.82,(z+zz)/2,hypot(xx-x,zz-z)+.1,4.4,.4,-atan2(zz-z,xx-x))
    m.extras['shore_range']=[water_first,len(m.colliders)]
    paths=[]; garden=[]
    def path(path,w=2.4):paths.append(line(path,w))
    for s in [-1,1]:
        for x in [29,54,66]:path([(s*x,-89),(s*x,48)],3 if x!=29 else 4.5)
        for z in [-74,-40,-16,11,39]:path([(s*17,z),(s*69,z)],3.5 if z==-16 else 2.5)
        path([(s*26,312),(s*26,168)],3)
    # Mapped winding exercise paths in the western garden.
    for e in ways:
        if e['kind']!='highway' or e['tags'].get('highway') not in ('footway','path','cycleway','pedestrian'):continue
        p=e['pts'];x,z=np.mean(p,axis=0)
        if -313<x<-168 and 74<z<309:
            garden.append(line(p,2.6))
        elif 225<x<477 and 46<z<135:path(p,3.6)
        elif -158<x<158 and -425<z<-240:path(p,2.5)
        elif -68<x<155 and 67<z<150:path(p,2.2)
    path([(-54,69),(-55,88),(-43,118),(-20,140),(7,152),(42,153),(81,136),(165,132)],4)
    path([(-64,83),(-35,87),(-20,81),(0,69)],2.2)
    path([(-63,165),(-12,166)],5);path([(0,149),(1,162)],9)
    path([(318,42),(326,84),(326,139)],4.4)
    path([(220,95),(326,84),(430,93)],3.5)
    path([(220,-160),(359,-161),(423,-164)],4)
    path([(218,-96),(410,-98)],3.5)
    for x in [180,195]:
        path([(x,321),(x,57)],2.8)
    for z in [147,217,286]:path([(167,z),(220,z)],3)
    for z in [105,215]:path([(-316,z),(-430,z)],3.4)
    for z in [-342,-226]:path([(-471,z),(-330,z)],3.6)
    path([(-397,-410),(-397,-173)],3.4)
    path([(-303,-184),(-343,-136),(-386,-121),(-447,-122)],3)
    for z in [176,238,305]:path([(220,z),(345,z)],3.3)
    path(smooth([(-176,-203),(-142,-219),(-100,-196),(-63,-202),(-18,-221),(16,-199),(57,-200),(102,-192),(142,-195),(158,-187)]),3.0)
    for x in [-105,-5,109]:path([(x,-248),(x,-167)],2.8)
    for x in range(-315,220,55):
        if x<-127:continue
        path([(x,415),(x+12,444),(x+33,443)],2)
    # District-specific paved approaches to each entrance.
    for b in m.extras.pop('_approach',[]):plaza.append(rect(*b))
    walks=fix(join([*paths,lake.buffer(4.5),drive.buffer(2.85,quad_segs=2)]))
    pads=fix(join(plaza).difference(join(beds)))
    water=fix(lake.union(pool))
    garden=fix(join(garden))
    plaza=fix(pads.difference(drive).difference(water))
    walks=fix(walks.difference(join([drive,plaza,garden,water])))
    garden=fix(garden.difference(drive))
    grass=fix(box(-650,-625,650,625).difference(join([drive,plaza,walks,garden,water])))
    for geom,y,tex,c in [(grass,0,1,1.),(drive,.032,2,1.),(walks,.105,3,.92),(plaza,.105,4,1.),(garden,.072,12,'428deb')]:
        m.flat(geom.difference(rect(118,-18,67.4,101.1)).difference(rect(280.5,375.75,25.02,12.52)),y,tex,c)
    m.sides(drive,.035,-.015,8,.96)
    m.sides(walks,-.015,.106,8,.96);m.sides(plaza,-.015,.106,8,1.)
    m.sides(garden,-.015,.073,8,.95)
    m.sheet(0,0,4800,4800,-17.72,14,'8c9375')
    import reading
    reading.ground_void(m)
    for x,z in [(0,60),(-73,64),(73,56),(164,51),(221,48),(330,44),(425,39),(-169,69),(-315,76)]:
        for i in range(-7,8):
            m.box(x,.037,z+i*.88,4.3,.007,.415,SOLID,shade('efefe6',rng.uniform(.79,.98)),yaw=.049)
    for x in seq(-421,469,8.0):
        z=mroad(x)
        if min(abs(x-q) for q in [-315,-171,-73,0,73,165,220,330,425])>12:
            m.path(x-2,z+.10,x+2,z-.10,.15,.039,SOLID,'d8b766')
    for z in seq(-407,412,8):
        if min(abs(z-q) for q in [-340,-210,-98,-58,48,138,239,320,413])>12:
            m.path(219,z-1.9,219,z+1.9,.13,.039,SOLID,'dcc38c')
    # Flush dark stone joints and banding on the long axis.
    for z in [149,161,181,241,265,278,291,316,339,360,380,406,424]:
        x=6 if z<316 else 10
        a=rect(x,z,54,.32).intersection(plaza)
        m.flat(a,.113,9,.78)
    for x in [-19.3,19.3]:
        m.sheet(x,-17,.38,115,.115,9,.78)
    for z in [-77,42]:m.sheet(0,z,39,.42,.114,9,.85)
    m.extras['lake']=list(lake.exterior.coords)
    return dict(grass=grass,road=drive,paths=walks,plaza=plaza,lake=lake,pool=pool,water=water,garden=garden,beds=beds)

