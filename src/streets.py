"""Road furniture, the seven portals, pool and garden details."""
from ground import *
from architecture import Face,faces
from sculpture import calligraphy
from transport import loft
from shapely import affinity
from shapely.strtree import STRtree
GATES=[
    (10.,434.,0,70.,'南门'),(218.,431.,0,16.,'南二门'),
    (482.53,36.,pi/2+.044,48.,'东门'),(499.,-214.,pi/2,22.,'东二门'),
    (219.3,-426.6,pi,43.,'北二门'),(-153.52,-433.14,pi,32.,'北门'),(-440.19,82.02,-pi/2+.053,44.,'西门')]
STONE_TILES=-13
def addprop(m,id_,x,z,rot=0,h=.105,scale=1.):
    m.extras.setdefault("props",[]).append([id_,round(x,3),round(h,3),round(z,3),round(rot,4),round(scale,3)])
def portal(m):
    target=LineString(campus_edge().exterior.coords)
    gaps=[]
    m.extras['gates']=GATES
    for x,z,rot,w,title in GATES:
        v=lambda px,pz: xz(add((x,0,z),yrot(rot,(px,0,pz))))
        pos=lambda px,y,pz:add((x,y,z),yrot(rot,(px,0,pz)))
        area=affinity.rotate(rect(x,z,w+1,14),-degrees(rot),origin=(x,z))
        gaps.append(area)
        m.transform((x,0,z),rot)
        m.sheet(0,4,w+2,21,.117,8,'bdbeba')
        m.extras['_approach'].append([x,z,23 if abs(sin(rot))>.7 else w,w if abs(sin(rot))>.7 else 27])
        if title=='南门':
            m.sheet(0,18,70,49,.126,12,'b4aeac')
            m.box(0,1.43,2.,18.28,2.68,1.45,6,'dbcdb8',hit=True)
            m.box(0,.246,2.06,18.59,.23,1.69,9,'99938d')
            calligraphy(m,0,1.49,2.742,'北京航空航天大学',1.72,.122,'f3c166',METAL)
            m.label((0,1.52,1.24),'北 京 航 空 航 天 大 学',1.05,pi,'936129')
            for u in [-9.94,-3.14,3.14,9.94]:
                m.box(u,.31,3.38,.49,.46,.34,METAL,'645b57')
                m.box(u,.53,3.38,.43,.04,.283,NIGHT,'ffe4b6')
                m.lights.append([*pos(u,1.22,4.21),5.7,1.75,'ffd8a3','night'])
            for s in [-1,1]:
                xx=s*19.42
                for zz,l in [(3.6,3.08),(-11.4,3.06)]:
                    m.box(xx,8.31,zz,3.14,16.56,l,STONE_TILES,'d5c5ac',hit=True)
                m.box(xx,11.,-3.9,3.12,9.43,12.5,STONE_TILES,'d9c7ad',hit=True)
                m.box(xx,9.26,.52,3.12,10.38,4.66,STONE_TILES,'dac7b2',hit=True)
                m.box(xx,6.41,-5.04,3.14,3.98,4.3,STONE_TILES,'d7c7b4',hit=True)
                m.box(xx,17.26,-3.9,3.18,.74,18.07,STONE_TILES,'e1d4be',hit=True)
                for zz in seq(-12.63,4.74,4.46):
                    m.box(xx,16.22,zz,3.1,2.,.69,STONE_TILES,'dbccb9')
                for yy in [2.5,4.2,13.62,15.16]:m.box(xx,yy,5.15,3.075,.036,.027,9,'5b554c')
                m.box(xx,16.12,5.169,1.84,1.83,.08,SOLID,'383736')
                m.pipe((xx,16.12,5.22),(xx,16.12,5.32),.78,PAINT,'e6e1d5',32)
                m.ring((xx,16.12,5.353),Z,.652,.036,METAL,'ad9156')
                m.label((xx,16.12,5.34),'航',.825,0,'8b7146')
                m.box(s*24.2,1.67,.6,4.41,3.16,4.32,6,'b9aa9b',hit=True)
                m.box(s*24.2,3.44,.6,4.83,.24,4.9,METAL,'7e807f')
                for a in [-1,1]:
                    m.box(s*24.2,2.01,.6+2.17*a,3.9,1.38,.076,PAINT,'294856')
                    m.box(s*24.2,2.01,.6+2.22*a,.08,1.38,.041,METAL,'99a6a2')
                for u in [10.94,15.4]:
                    m.box(u*s,.72,2,1.,1.32,.66,11,'ecc392',hit=True)
                    m.box(u*s,1.39,2,1.15,.12,.82,9,'737174')
                m.lights.append([*pos(xx,9.,6.43),12.1,2.8,'ffdaa4','night'])
            m.hit(0,1.81,42.25,71,3.6,.26)
            for s in [-1,1]:
                m.hit(s*34.87,1.81,21.24,.39,3.6,42.64)
        else:
            small=w<25
            outer=min(w*.43,14.85)
            if not small:
                for u in [-1,1]:
                    m.box(outer*u,2.94,0,2.02,5.84,4.76,STONE_TILES,'d3c7b6',hit=True)
                    m.box(outer*u,5.91,0,2.15,.18,4.88,9,'696d70')
                m.box(0,5.62,0,outer*2,1.02,3.2,METAL,'656e74',hit=True)
                m.box(0,6.16,0,outer*2+1.31,.13,4.93,METAL,'9faeb0')
                m.label((0,5.63,1.64),'北 京 航 空 航 天 大 学',.69,0,'e5c47d',True)
                m.label((0,5.63,-1.64),'北 航    ·    沙 河 校 区     '+title,.64,pi,'e5c47d',True)
            for s in [-1,1]:
                xx=(outer-2.16)*s
                m.box(xx,1.53,0,2.18,3.06,4.38,6,'d5cac2',hit=True)
                m.box(xx,2.15,0,2.23,1.22,4.42,PAINT,'305165')
                m.box(xx,3.18,0,2.73,.21,5.03,METAL,'adbbbf')
                for a in [-1,0,1]:m.box(xx,2.19,a*2.172,2.27,1.26,.097,METAL,'8b999c')
                m.label((xx,.93,-2.22),title,.36,pi,'415363')
                if not small:
                    m.lights.append([*pos(xx,4.73,0),10.,1.87,'faf0cb','night'])
                    m.box(s*3.21,4.98,0,3.2,.118,1.13,NIGHT,'fff3cf')
            m.hit(0,1.6,12.1,w+2.,3.33,.28)
            for s in [-1,1]:m.hit(s*w/2,1.6,6.,.32,3.32,16.)
        # Short low wings to the boundary, with an opening for the plaza.
        d0=26.75 if title=='南门' else min(w*.43,14.85)+1.07
        for sign in [1,-1]:
            d1=w/2+.67
            m.box((d0+d1)*.5*sign,.89,0,abs(d1-d0)+.12,1.81,.59,STONE_TILES,'c4bcb3',hit=True)
        m.clear_xf()
    perimeter=target-join(gaps)
    m.extras['boundary']=list(target.coords)
    for chain in shp.get_parts(perimeter):
        for a,b in pair(list(chain.coords)):
            x,z=a;xx,zz=b
            angle=-atan2(zz-z,xx-x)
            L=hypot(xx-x,zz-z)
            if L<.18:continue
            m.transform(((x+xx)/2,0,(z+zz)/2),angle)
            m.box(0,.245,0,L,.49,.41,17,'afb0ae')
            m.box(0,.51,0,L,.106,.48,8,'999c99')
            m.box(0,1.97,0,L,.079,.076,METAL,'393f45')
            m.box(0,.71,0,L,.069,.066,METAL,'393f45')
            row=[(-L/2,.54,0),(L/2,.54,0),(L/2,2.06,0),(-L/2,2.06,0)]
            uv=[(0,0),(L*6.26,0),(L*6.26,1),(0,1)]
            m.face(row,-14,'3d4646',uv)
            m.face(row[::-1],-14,'3d4646',uv[::-1])
            for u in seq(-L/2,L/2,5.93):
                m.box(u,1.18,0,.42,2.33,.43,6,'bfb8af')
                m.box(u,2.34,0,.5,.124,.51,8,'c4c5bf')
            m.hit(0,1.07,0,L+.1,2.26,.48)
            m.clear_xf()

def water_feature(m):
    # The cross-path is open, the two pools have separate low barriers.
    for s in [-1,1]:
        for i in range(11):
            m.sheet(s*(1.51+1.441*i),-19.78,1.35,3.07,.131,9,1.)
        for x in [s*15.4,s*7.36,s*1.8]:
            m.box(x,.143,-19.78,.14,.044,2.57,NIGHT,'f7d599')
    m.sheet(0,-19.78,32.1,2.97,.123,9,.76)
    m.pipe((0,.095,-19.78),(0,.178,-19.78),4.23,9,1.,52)
    for r in [4.05,3.58]:m.ring((0,.19,-19.78),Y,r,.035,PAINT,'dfc48b',64,5)
    # Inlaid paper-plane motif at the centre of the crossing.
    for s in [-1,1]:
        plane=[(0,.182,-22.63),(s*2.53,.182,-17.56),(s*.31,.182,-18.78)]
        m.face(plane if s<0 else plane[::-1],METAL,'ebd097')
        x=23.45*s;z=-68.6
        m.box(x,.446,z,9.13,.88,9.14,9,'e2d8c9',hit=True)
        m.box(x,.958,z,9.41,.15,9.41,8,'bebbb6')
        corners=[(x+cos(t*pi/2+pi*.25)*6.24,1.03,z+sin(t*pi/2+pi*.25)*6.24) for t in range(5)]
        peak=(x,5.06,z)
        for a,b in pair(corners):
            m.face([a,peak,b],NIGHT,'f3d99c')
            m.bar(a,peak,.138,.114,METAL,'444e50')
            for i in range(1,7):
                k=i/7.
                m.bar(add(a,mul(sub(peak,a),k)),add(b,mul(sub(peak,b),k)),.048,.055,METAL,'485256')
                m.bar(add(a,mul(sub(b,a),k)),peak,.045,.062,METAL,'475253')
        m.hit(x,2.13,z,7.94,4.24,7.94)
        m.extras.setdefault('plots',[]).append([x,z,9.6,9.6])
        m.lights.append([x,2.91,z,11.,1.61,'ffce73','night'])
        for xx in [9.93,11.18,12.43,13.68]:
            for zz in [-70.,-68.4,-66.8]:m.pipe((s*xx,.015,zz),(s*xx,.096,zz),.126,NIGHT,'fa8457',8)
    for x in np.arange(-14,14.1,1.8):
        for z in np.arange(-56.,-26.,1.79):
            if hypot(x*.94,z+41)<14.2:m.pipe((x,.016,z),(x,.097,z),.065,NIGHT,'fde8af',6)
    for z in [8.,10.,12.,14.,16.,18.,20.,22.]:
        for x in [-4,-2,0,2,4]:
            m.pipe((x,.0,z),(x,.128,z),.13,METAL,'3d5156',8)
            m.pipe((x,.126,z),(x,.139,z),.096,NIGHT,'99dedf',9)
    # Service rails under the fountain, suspended clear of the swim route.
    for x in [-4,-2,0,2,4]:
        m.pipe((x,-.242,7.71),(x,-.242,22.29),.052,DARKMETAL,'5b6f73',8)
        for z in [8.,10.,12.,14.,16.,18.,20.,22.]:
            m.pipe((x,-.294,z),(x,.002,z),.083,METAL,'536d7b',9,.13)
            m.ring((x,-.18,z),Y,.125,.009,NIGHT,'8fd1de',12,4)
    for z in [7.71,22.29]:
        m.pipe((-4.07,-.242,z),(4.07,-.242,z),.068,DARKMETAL,'404e55',9)
    m.extras['jets']=[[x,z] for z in [8.,10.,12.,14.,16.,18.,20.,22.] for x in [-4,-2,0,2,4]]


def streets(m,g):
    rng=random.Random(44907)
    R=rng.uniform
    obstacles=[]
    for x,y,z,w,h,d,a in m.colliders:
        if w>500. or y-h/2>2.8 or y+h/2<.41 or w*d<.18:continue
        geom=rect(x,z,w,d)
        if abs(a)>.001:geom=affinity.rotate(geom,-degrees(a),origin=(x,z))
        obstacles.append(geom)
    obstacle=STRtree(obstacles)
    from routes import roads as drive_routes
    lanes=STRtree([LineString(np.asarray(v['curve']).reshape(-1,2)) for v in drive_routes({'roads':m.extras['roads'],'stops':[]})])
    def lane_free(x,z,r=2.12):
        return len(lanes.query(Point(x,z),predicate='dwithin',distance=r))==0
    used=[]
    shp.prepare(g['road']);shp.prepare(g['water']);shp.prepare(g['plaza'])
    def block(x,z,pad=1.5):
        return len(obstacle.query(rect(x,z,pad*2,pad*2)))>0 or any((a-x)**2+(b-z)**2<(r+pad)**2 for a,b,r in used)
    def place(x,z,a,kind,rad=.5,h=.103):
        used.append((x,z,rad))
        addprop(m,kind,x,z,a,h)
    m.extras.update(seats=[],stops=[],rides=[],parking=[],road_lamps=[],kiosks=[])
    def lamp(x,z,kind,rot=0.,force=False):
        if not force and (not lane_free(x,z) or block(x,z,.92) or shp.contains_xy(g['water'],x,z) or shp.contains_xy(g['road'],x,z)):return
        place(x,z,rot,kind,.31,.022)
        h=7.31 if kind=='bouquet' else (7.93 if kind=='avenue' else 4.02)
        m.hit(x,h*.5,z,.25,h,.25)
        q=1.9 if kind=='avenue' else 0.
        m.extras['road_lamps'].append([x+q*sin(rot),h-.25,z+q*cos(rot),1 if kind=='bouquet' else (2 if kind=='avenue' else 0)])
    def bench(x,z,yaw,forced=False):
        if not forced and (block(x,z,1.13) or shp.contains_xy(g['road'],x,z) or shp.contains_xy(g['water'],x,z)):return
        place(x,z,yaw,'bench',1.15)
        m.hit(x,.51,z,1.97,.82,.59,yaw)
        m.extras['seats'].append([x,.115,z,yaw])
    for s in [-1,1]:
        for z in [173.,198.,222.,244.,268.,291.,313.]:
            lamp(6+s*17.85,z,'bouquet',force=True)
        for z in [333.,359.,386.,405.]:
            lamp(10+s*13.96,z,'bouquet',force=True)
        for z in [179.,207.,231.,253.,277.,304.]:
            bench(6+s*20.2,z,-s*pi/2,True)
        for z in seq(-70.,36.,12.):
            lamp(s*31.,z,'park_lamp')
        for z in [-56.,-44.,-31.,-12.,1.,19.,33.]:
            bench(s*21.44,z,-s*pi/2)
            addprop(m,'bollard',s*16.62,z,0,.14)
            m.extras['road_lamps'].append([16.62*s,.94,z,3])
        for dx in seq(9.,55.,7.4):addprop(m,'bollard',s*dx,-90.,0,.103)
    for x,z,a in [(-31.2,93.,1.69),(-21.,122.,1.42),(-5.8,149.,2.98),(11.9,151.,3.24),(46.3,133.,-1.75),(45.3,95.,-1.7),(6.5,69.,0.),(-17.2,83.,1.1)]:
        o=shp.shortest_line(g['lake'],Point(x,z)).coords[0]
        v=(x-o[0],z-o[1])
        d=hypot(*v)
        if d>.001:bench(o[0]+v[0]*3.9/d,o[1]+v[1]*3.9/d,a)
    for k in range(24):
        c=g['lake'].exterior.interpolate(k/24.,normalized=True)
        v=unit((c.x-9.,0,c.y-108.))
        lamp(c.x+v[0]*5.5,c.y+v[2]*5.5,'park_lamp')
    # Litter bins, street lights and drain grilles oriented in road-local space.
    edge=campus_edge()
    shp.prepare(edge)
    for k,(p,w) in enumerate(m.extras['roads']):
        line1=LineString(p)
        for j,d in enumerate(np.arange(8.,line1.length-1.,29.5 if w>10. else 37.)):
            c=line1.interpolate(d);u=line1.interpolate(d+.85)
            if not shp.contains_xy(edge,c.x,c.y):continue
            if abs(c.x-9)<36 and c.y>150:continue
            rot=atan2(u.x-c.x,u.y-c.y)
            for side in ([-1,1] if w>10. else [1-2*(j%2)]):
                alpha=rot+side*pi/2
                dx,dz=sin(alpha),cos(alpha)
                x=c.x+(w/2+.91)*dx
                z=c.y+(w/2+.91)*dz
                lamp(x,z,'avenue',alpha+pi)
                xi=c.x+(w/2-.45)*dx
                zi=c.y+(w/2-.45)*dz
                addprop(m,'grate',xi,zi,alpha,-.073)
                if j%4==1 and not block(x+1.75*dz,z-1.75*dx,.75) and lane_free(x+1.75*dz,z-1.75*dx,2.48) and not shp.contains_xy(g['road'],x+1.75*dz,z-1.75*dx):
                    place(x+1.75*dz,z-1.75*dx,alpha,'bins')
                    m.hit(x+1.75*dz,.65,z-1.75*dx,1.17,1.16,.61,alpha)
            if j%2==0:addprop(m,'round_cover',c.x+.78,c.y+.35,rot,.016)
    for x,z,rot in [(-82.,75.,.95),(179.,64.,-2.43),(230.,57.,-2.53),(413.,50.,-2.14),(-180,80.,2.37),(151.,-114.,.71),(232.,126.,-.65),(-140.,-260.,.87)]:
        place(x,z,rot,'convex')
        m.hit(x,1.48,z,.14,2.86,.14)
    for z in seq(-198.,262.,35.):
        for x in [184.,195.]:lamp(x,z,'park_lamp')
    for center,angle in [((-195.,-203.),0.),((-249.,98.),1.45),((-257.,259.),-.91)]:
        for i in range(16):
            x,z=center
            x+=sin(i*tau/16+angle)*29.
            z+=cos(i*tau/16+angle)*28.
            if i%2:bench(x,z,i*tau/16+angle+pi)
            else:lamp(x,z,'park_lamp')
    # Entrance stands. Direction names are references to the local block, not
    # directions across other campuses.
    for x,z,a,title in [(19.7,252.,-pi/2,'风的来信   /   沙河邮局'),(68.,28.,-pi/2,'图书馆   /   读书会'),(292.,-17.1,0,'生活区   /   校园快讯'),(285.,311.,pi,'咏曼剧场   /   本周演出'),(235.,79.,pi/2,'航空展坪   /   学生航展'),(-200.,-260.,.1,'西区   /   生活服务'),(-85.,207.,pi/2,'实验区   /   校园快讯'),(-48.,125.,2.77,'南湖   /   动物观察')]:
        place(x,z,a,'notice')
        m.hit(x,1.58,z,3.24,1.49,.28,a)
        p=add((x,0,z),yrot(a,(0,2.095,.083)))
        m.label(p,title,.154,a,'faf3dd',True)
        m.extras['kiosks'].append([x,.1,z,a,title])
    for x,z,a in [(19.5,248.8,-pi/2),(-14.,222.,pi/2),(-12.8,303.,pi/2),(61.,42.,0.),(106.,37.5,0),(20.,153.,pi),(323.,69.,pi/2),(-29.,94.,1.72),(-83.,-80.,0.),(254.,267.,0.),(280.,-19.,0.),(353.,90.,2.)]:
        place(x,z,a,'bins')
        m.hit(x,.65,z,1.2,1.13,.58,a)
    for x,z,a,top,sub in [
            (19.,277.,-pi/2,'世纪之钟   ↑','图书馆   ↑'),(-8.,170.,pi/2,'南湖   →','实验区   ←'),
            (38.,69.,0,'图书馆   ↑','航空展坪   →'),(206.,58.,-.14,'图书馆   ←','体育馆   ↗'),
            (79.,-23.,-pi/2,'沙河图书馆   ↑','主楼   ←'),(-61.,42.,0,'天空之镜   ↗','西区   ←'),
            (233.,102.,-pi/2,'航空展坪   ↑','田径场   →'),(307.,-13.4,0,'学生公寓   ↑','东区食堂   →'),(-194.,-225.,pi,'北门   ↗','图书馆   →')]:
        m.transform((x,0,z),a)
        m.pipe((0,.0,0),(0,3.62,0),.063,METAL,'828a8e')
        m.pipe((0,0,0),(0,.32,0),.15,9,.91)
        for i,name in enumerate((top,sub)):
            y=3.24-i*.54
            m.box(0,y,0,2.62,.493,.086,PAINT,'194870')
            m.label((0,y,.049),name,.243,0.,'f4f6fa',True)
            m.box(0,y-.231,.046,2.59,.02,.01,SOLID,'f1cd82')
        m.hit(0,1.79,0,.15,3.58,.15)
        m.clear_xf()
    # Markings and parked EVs face the kerb. The player may borrow the marked ones.
    def parking(x,z,yaw,n,all_cars=False):
        m.transform((x,0,z),yaw)
        m.sheet(0,0,n*2.75+1,6,.119,2,'cdcdca')
        for k in range(n+1):m.sheet((k-n*.5)*2.75,0,.087,5.65,.132,SOLID,'e5e3db')
        m.sheet(0,2.83,n*2.75,.084,.135,SOLID,'dededb')
        for k in range(n):
            dx=(k-n*.5+.5)*2.75
            u,v=xz(m.world((dx,0,2.22)))
            addprop(m,'tirestop',u,v,yaw,.07)
            if not all_cars and R(0,1)<.59 and k!=0:continue
            u,v=xz(m.world((dx+R(-.24,.24),0,R(-.13,.09))))
            angle=yaw+R(-.031,.031)+(pi if rng.random()<.46 else 0.)
            typ=rng.choice(['ev','pearl','coffee','black','pearl'])
            m.extras['parking'].append([u,.133,v,angle,typ])
            m.extras['rides'].append([u,.133,v,angle,2,typ])
        m.clear_xf()
        m.extras['plots'].append([x,z,n*2.75 if abs(sin(yaw))<.7 else 6.4,6.4 if abs(sin(yaw))<.7 else n*2.75])
    for p in [(-47.,-86.,0,13),(48.,-86.,0,12),(-7.,-86.,0,5),(8.,-86.,0,5),(132.,38.5,pi,9),(453.,-8.,pi,8),(-186.,200.,pi/2,9),(272.,254.,pi,10),(235.,-77.,pi/2,7),(365.,24.,0,12),(-204.,-235.,0,9),(41.5,306.,pi/2,5),(-39.2,139.,-1.57,4)]:parking(*p)
    m.extras['rides'].append([24.,.11,271.,pi,2,'ev'])
    for x,z,yaw,n in [(23.7,262.8,.22,6),(-13.9,282.5,pi/2,4),(80.,-47.,-pi/2,13),(116.,39.2,.19,9),(303.,-11.4,0.,8),(443.,26.8,-pi,5),(161.,190.,pi/2,8),(-207.,-261.,pi,8),(231.,300.,pi/2,5),(232.,110.,pi/2,7),(20.2,405.,pi/2,3)]:
        m.transform((x,0,z),yaw)
        m.box(0,.17,-.686,n*.795,.095,.094,METAL,'b0bfc3')
        for i in range(n):
            u=(i-(n-1)*.5)*.798
            m.pipe((u-.252,.12,-.67),(u-.252,.58,-.67),.023,METAL,'8299a9',6)
            m.bar((u-.252,.58,-.67),(u+.253,.58,-.67),.035,.046,METAL,'adb8c1')
            if R(0,1)<.24 and i>0:continue
            cx,cz=xz(m.world((u,0,.03+R(-.09,.18))))
            m.extras['rides'].append([cx,.117,cz,yaw+R(-.154,.134),1,'bike'])
        m.clear_xf()
    # Paving at shuttle stops.
    for x,z,a,name in [(94.,64.3,.049+pi,'图书馆'),(399.,30.6,.049,'东门'),(-156.,78.3,pi+.049,'西区实验楼'),(209.6,-121.,pi/2,'学生公寓'),(229.2,264.,-pi/2,'综合体育馆')]:
        m.transform((x,.045,z),a)
        m.sheet(0,0,10.,4.,.079,3,.98)
        for s in [-1,1]:
            m.box(4.3*s,1.58,-.68,.11,3.16,.14,METAL,'556472',hit=True)
            m.bar((4.3*s,2.4,-.68),(4.3*s,3.01,.87),.094,.11,METAL,'696e73')
        m.box(0,3.12,0,9.83,.21,2.89,METAL,'34526a')
        m.box(0,3.34,0,10.21,.22,3.11,METAL,'adbdc8')
        m.box(0,3.03,.76,8.17,.046,.126,NIGHT,'ffe0af')
        m.box(0,1.66,-.71,8.51,1.8,.081,PAINT,'36566b',hit=True)
        m.box(0,1.71,-.65,7.64,1.34,.04,6,'e1e7df')
        m.label((0,1.96,-.62),'校 园 通 勤     /     '+name,.417,0,'19405c')
        m.label((0,1.48,-.62),'东门    ·    图书馆    ·    西区    ·    综合体育馆',.184,0,'33536e')
        m.hit(0,3.2,0,10.,.36,3.)
        m.clear_xf()
        m.extras['stops'].append([x,.11,z,a,name])
        for s in [-1,1]:bench(x+s*2.51*cos(a)+.46*sin(a),z-s*2.51*sin(a)+.46*cos(a),a,True)

