"""Scenic context outside the mapped campus. This is an impression of north-west
Beijing seen across the boundary. Its roads and buildings are not a second survey.
"""
from mesh import *
from ground import campus_edge
CITY=3
def atmosphere_ridges(m,rng):
    n=512
    def unit_noise(n0,repeat=1):
        v=[rng.uniform(-1,1) for _ in range(n0)]
        return np.interp(np.arange(n)*n0/n,np.arange(n0+1),v+v[:1])
    # Two distant undulating ridges and a nearer broken foothill skirt.
    for j,(center,vertical) in enumerate([(1835,99.),(2310,212.),(2950,319.)]):
        ns=sum(unit_noise(k)*.61**i for i,k in enumerate([15,36,72,131,274,510]))
        var=unit_noise(14);rough=unit_noise(110)
        a=np.arange(n)*tau/n
        heights=vertical*((.09+.91*np.clip(.37-.56*np.sin(a)-.49*np.cos(a),0,1))*(.92+.32*ns))
        lines=[]
        for k,h in enumerate([-.05,.18,.45,.72,.93,1.,.31]):
            pts=[]
            for i,t in enumerate(a):
                offset=var[i]*167+rough[i]*(47+sin(k*1.8+1.13)*36)+rng.uniform(-4.,4.)
                r=center+offset+[-418,-350,-228,-116,-48,0,71][k]
                y=heights[i]*h+rng.uniform(-1.3,1.3)-1.4
                pts.append((sin(t)*r,y,cos(t)*r))
            if len(lines):
                prev=lines[-1]
                for i in range(n):
                    x=(i+1)%n
                    base=shade(['687866','64737c','747f98'][j],.93+.031*rough[i]+rng.uniform(-.04,.03))
                    m.face([prev[i],pts[i],pts[x]],-12,base)
                    m.face([prev[i],pts[x],prev[x]],-12,base)
            lines.append(pts)
def boulevard(m,a,b,w=24.):
    x,z=a;dx=b[0]-x;dz=b[1]-z
    length=hypot(dx,dz)
    offset=lambda t,u: (x+dx*t/length-dz*u/length,z+dz*t/length+dx*u/length)
    def line(t0,t1,u,width,level,col):m.path(*offset(t0,u),*offset(t1,u),width,level,-11,col)
    line(0,length,0,w,.019,'505154')
    line(0,length,0,.82,.031,'bab4a1')
    for side in [-1,1]:
        line(0,length,side*(w*.5+1.42),2.77,.043,'979699')
        line(0,length,side*(w*.5-.55),.137,.045,'dad7c5')
        for t in np.arange(0,length-5,15.):
            line(t,t+5,side*w*.257,.14,.046,'c1c1c2')
def context(m):
    rng=random.Random(381364)
    u=rng.uniform; pick=rng.choice
    m.surf=CITY
    m.cell=362
    m.flat(rect(0,0,5530,5530).difference(rect(0,0,1180,1180)),-.365,-11,'7a805c')
    # Walk all the way across the outlying scenery to the foothills. The
    # four extra ground sheets meet the campus plane without covering the
    # wells in the library or either of the swimming basins.
    for outer in [(-1280.,0.,1280.,3840.),(1280.,0.,1280.,3840.),(0.,-1275.,1280.,1290.),(0.,1275.,1280.,1290.)]:
        cx,cz,wid,dep=outer
        m.hit(cx,-.87,cz,wid,1.74,dep)
        m.sheet(cx,cz,wid,dep,.004,-11,'7c805f')
    rim=campus_edge().buffer(3.1)
    roads=[((-1566,-466),(1590,-475)),((-1490,498),(1570,463)),((524,-1576),(537,1398)),((-564,-1690),(-441,1444)),((-1334,106),(-493,69.78)),((541,25.27),(1360,-10)),((178,-1626),(199,-480)),((260,490),(331,1698))]
    for p,q in roads:boulevard(m,p,q,24. if p[0]<480 else 28.)
    reserve=[LineString([p,q]).buffer(16.41 if p[0]<480 else 18.48,cap_style=2) for p,q in roads]
    for side in [-1,1]:
        for v in [710,897,1097]:
            reserve.extend([rect(side*(v+32),0.,20.,2730),rect(0.,side*v,2870,21.)])
    road_space=shp.union_all(reserve)
    shp.prepare(road_space)
    # Link each public gate to the road ring with a break in the verge.
    for x,z,yaw,w,label in m.extras['gates']:
        extent=(485.-z if cos(yaw)>.7 else z+471. if cos(yaw)<-.7 else 530.-x if sin(yaw)>0 else x+495.)
        if extent<7.:continue
        a=10. if label!='南门' else 40.
        left=(x+sin(yaw)*a,z+cos(yaw)*a)
        right=(x+sin(yaw)*extent,z+cos(yaw)*extent)
        m.path(*left,*right,min(12.,w*.48),.119,-11,'525556')
        # Soft stop line and a flush pedestrian crossing before each join.
        axis=(sin(yaw),cos(yaw))
        transverse=(cos(yaw),-sin(yaw))
        def stripe(t,k,width,length,col):
            cx=x+axis[0]*t+transverse[0]*k
            cz=z+axis[1]*t+transverse[1]*k
            m.path(cx-axis[0]*length*.5,cz-axis[1]*length*.5,cx+axis[0]*length*.5,cz+axis[1]*length*.5,width,.129,-11,col)
        if extent-a>13.:
            width=min(12.,w*.48)
            for k in np.arange(-width*.5+.57,width*.5-.36,.857):stripe(extent-9.,k,.425,2.86,'d2cfc1')
            stripe(extent-11.28,width*.248,width*.47,.231,'e8ebde')
            stripe((extent-12.+a)*.5,.0,.133,extent-a-12.,'d0ad5a')
        for side in (-1,1):
            k=side*(min(12.,w*.48)*.5+1.15)
            m.path(left[0]+cos(yaw)*k,left[1]-sin(yaw)*k,right[0]+cos(yaw)*k,right[1]-sin(yaw)*k,2.24,.122,-11,'a4a09a')
            v=k-side*1.43
            m.path(left[0]+cos(yaw)*v,left[1]-sin(yaw)*v,right[0]+cos(yaw)*v,right[1]-sin(yaw)*v,.12,.126,-11,'e6e0c8')
    # Secondary streets and different groups of neighbouring flats, schools,
    # small north-side houses and fields. Batches are larger than on campus.
    for side in [-1,1]:
        for v in [710,897,1097]:
            m.sheet(side*(v+32),0.,16.,2730,.018,-11,'535558')
            m.sheet(0.,side*v,2870,17.,.019,-11,'54575b')
    for ix in range(-10,11):
        for iz in range(-10,11):
            x,z=ix*143+u(-8,8),iz*124+u(-6,6)
            if abs(x)<540. and abs(z)<474.:continue
            if x*x+z*z>1610**2:continue
            village=z<-520 and (abs(x)<500 or rng.random()<.51)
            tower=(x>650. or x<-645. or z>830.) and rng.random()<.39
            field=rng.random()<.38 or (z<-691 and rng.random()<.51)
            if ix in [-5,-4] and iz in [-1,0,1]:tower=False
            if abs(z)<547 and abs(x)<555:continue
            if min(abs(z-491.),abs(z+469.))<45:continue
            if x>470 and abs(z-29)<33:continue
            col=pick(['6b8259','879055','938863','667e4b','848455','838661'])
            m.sheet(x,z,137,115,.008,-11,col)
            if field:
                for s in range(5):
                    m.sheet(x+(s-2)*26.,z,25.,111.,.012,-11,shade(col,u(.8,1.04)))
                continue
            floors=rng.randint(13,23) if tower else rng.randint(4,8)
            if village:floors=rng.randint(1,3)
            theme=pick(['d7ccbf','cac5b6','c6afa2','aaadaf','c8c3b9','c8b3a7','b8a092'])
            if village:theme=pick(['8e7c72','b3a592','b9aca7'])
            terrace=pick(['9d958c','9b9eac','85675e','acaca6'])
            rows=4 if village else (2 if tower else 3)
            offices=not village and not tower and rng.random()<.54
            ncol=4 if village else pick([1,2,2])
            m.sheet(x,z,133.,112.,-.052,-11,'979081' if village else 'a4a295')
            for j in range(rows):
                for i in range(ncol):
                    cx=x+(i+.5-ncol*.5)*(121./ncol)
                    cz=z+(j+.5-rows*.5)*(99./rows)
                    if min(abs(cx-528.),abs(cx+511))<28 or abs(cz-38+.045*cx)<20:continue
                    fw=round(u(69,110)/ncol/3.1)*3.1; fd=u(10,17.5) if not offices else u(16.,22.)
                    h=(floors+rng.randint(0,1))*(3.25 if not offices else 4.18)
                    # Reserve the whole facade, including its projecting bays.
                    # Merely filtering building centres left some over the road.
                    if shp.intersects(road_space,rect(cx,cz,fw+1.38,fd+3.22)):
                        u(.91,1.05)
                        continue
                    m.transform((cx,0,cz),.021 if x>0 else -.041)
                    style=-10 if offices else -9
                    m.box(0,h*.5-.15,0,fw,h+.36,fd,style,shade(theme,u(.91,1.05)),bottom=False)
                    m.hit(0,h*.5-.15,0,fw,h+.36,fd)
                    m.sheet(0,0,fw+.59,fd+.62,h+.065,-11,terrace)
                    if not village and hypot(cx,cz)<1094:
                        m.box(0,h+.34,0,fw+.39,.64,fd+.33,-11,shade(theme,.89),bottom=False)
                        m.box(-fw*.17,h+1.86,fd*.1,fw*.22,3.,fd*.45,-11,theme,bottom=False)
                        for u1 in seq(-fw*.45,fw*.45,13.3):
                            m.box(u1,h*.5,fd*.5+.63,2.57,h+.11,1.43,style,shade(theme,.91),bottom=False)
                        if tower:
                            m.box(fw*.39,h+.24,-fd*.16,1.7,3.4,1.7,-11,'b8b7b5',bottom=False)
                    m.clear_xf()
    # Far hills face inwards. A little more parallax than a flat sky decal.
    m.cell=1300
    atmosphere_ridges(m,rng)
    m.surf=0
    m.cell=88
    return rim

