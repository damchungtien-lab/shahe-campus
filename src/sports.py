"""Playable track, bleachers, tennis, volleyball and basketball districts."""
from districts import *
TRACK_X,TRACK_Z,TRACK_A=426.8,290.8,-.226
RUBBER=-7
NET=-8
WHITE='eceee4'
def arc(m,x,z,r,w,y,col=WHITE,theta=0,end=tau,n=80):
    pos=lambda t:(x+cos(t)*r,z+sin(t)*r)
    for (x1,z1),(x2,z2) in pair([pos(t) for t in np.linspace(theta,end,n+1)]):
        m.path(x1,z1,x2,z2,w,y,SOLID,col)
def outline(m,x,z,w,d,t,y,col=WHITE):
    for s in [1,-1]:
        m.sheet(x,z+s*d/2,w+t,t,y,SOLID,col)
        m.sheet(x+s*w/2,z,t,d-t,y,SOLID,col)
def net(m,a,b,h,bottom=.13,col='526a5a',density=10):
    x,z=a;X,Z=b
    width=hypot(X-x,Z-z)
    v=[(x,bottom,z),(X,bottom,Z),(X,bottom+h,Z),(x,bottom+h,z)]
    uv=[(0,0),(width*density,0),(width*density,h*density),(0,h*density)]
    m.face(v,NET,col,uv)
    m.face(v[::-1],NET,col,uv[::-1])
def lamps(m,x,z,height,r=1.):
    m.pipe((x,0,z),(x,height,z),.19*r,METAL,'a1acaf',10,.082*r)
    m.pipe((x,0,z),(x,1.52,z),.26*r,METAL,'6a7277',10,.25*r)
    m.hit(x,height*.5,z,.44*r,height,.44*r)
    m.box(x,height,z,2.85*r,.19,.21,METAL,'555b68')
    for i in range(-2,3):
        for j in range(2 if height>15 else 1):
            y=height+.23*r+.59*r*j
            m.box(x+i*.55*r,y,z,.48*r,.51*r,.22*r,PAINT,'4b575f')
            m.box(x+i*.55*r,y,z,.42*r,.46*r,.24*r,NIGHT,'c3dcf7')
    m.lights.append([*m.world((x,height-.32,z)),height*1.78,3.4*r,'edfbff','night'])
def fence(m,a,b,h=3.45,post=3.,block=True):
    x,z=a;X,Z=b
    L=hypot(X-x,Z-z)
    if L<.01:return
    yaw=-atan2(Z-z,X-x)
    for y in [.35,h+.13,1.66]:
        if y<h+.16:m.box((x+X)/2,y,(z+Z)/2,L,.04,.041,METAL,'355048',yaw=yaw)
    net(m,a,b,h,col='355849',density=13)
    for p in np.linspace(0,1,max(1,round(L/post))+1):
        m.box(lin(x,X,p),h*.5+.07,lin(z,Z,p),.087,h+.2,.087,PAINT,'255842')
    if block:m.hit((x+X)/2,h*.5,(z+Z)/2,L,h,.12,yaw)
def surround(m,x,z,w,d):
    for s in [-1,1]:
        for i in [-1,1]:
            fence(m,(x+i*2,z+s*d/2),(x+i*w/2,z+s*d/2))
            fence(m,(x+s*w/2,z+i*2.2),(x+s*w/2,z+i*d/2))
        for dx in np.linspace(-w/2+2,w/2-2,4):lamps(m,x+dx,z+s*(d/2+.42),10.3,.76)
def hoops(m,x,z,w=15.,d=28.,indoor=False):
    y=.154 if indoor else .138
    title='综合体育馆' if indoor else ('东区篮球场' if x>0 else '北区篮球场')
    m.extras.setdefault('courts',[]).append(['basket',x,y,z,.0,w,d,title])
    if not indoor:m.sheet(x,z,w+.6,d+.6,.127,RUBBER,'408c70')
    outline(m,x,z,w,d,.077,y)
    m.sheet(x,z,w,.078,y,SOLID,WHITE)
    arc(m,x,z,1.8,.071,y+.001,n=32)
    for s in [-1,1]:
        cz=z+s*(d*.5-1.55)
        end=z+s*d*.5
        three=6.4
        m.sheet(x,end-2.9*s,4.83,5.8,y-.003,RUBBER,'cf8b70' if not indoor else '296491')
        outline(m,x,end-s*2.9,4.87,5.8,.071,y)
        arc(m,x,end-s*5.8,1.8,.071,y+.001,n=32)
        arc(m,x,cz,three,.074,y+.001,theta=pi if s>0 else 0,end=tau if s>0 else pi,n=42)
        for side in [-1,1]:m.sheet(x+side*three,end-.78*s,.074,1.56,y,SOLID,WHITE)
        bx=end+.88*s; board=end-1.17*s
        m.box(x,.56,bx,.68,.9,1.29,PAINT,'154766',hit=True)
        m.bar((x,.89,bx),(x,3.21,bx-.58*s),.23,.22,PAINT,'0c5d65')
        m.bar((x,3.21,bx-.58*s),(x,3.55,board),.17,.18,METAL,'92a7a2')
        m.bar((x,2.24,bx-.32*s),(x,3.44,board-.07*s),.092,.11,PAINT,'175972')
        m.box(x,3.59,board,1.82,1.08,.056,SOLID,'daebe6',hit=True)
        m.hit(x,1.84,bx-.31*s,.248,2.48,.386)
        m.hit(x,3.13,cz,.48,.068,.477)
        m.limit=88
        for ww,hh,yy,cc in [(1.74,1,3.59,'184463'),(.62,.44,3.47,'c65036')]:
            for sign in [-1,1]:
                m.box(x,yy+hh*.5*sign,board-.033*s,ww,.035,.011,PAINT,cc)
                m.box(x+ww*.5*sign,yy,board-.033*s,.035,hh,.011,PAINT,cc)
        m.ring((x,3.15,cz),Y,.239,.023,PAINT,'cb4620',n=18,m=4)
        m.box(x,3.15,cz+s*.32,.21,.055,.23,PAINT,'cb4620')
        for i in range(10):
            t=i*tau/10
            for t2 in [t+.44,t-.44]:
                m.bar((x+.23*sin(t),3.14,cz+.23*cos(t)),(x+.154*sin(t2),2.76,cz+.154*cos(t2)),.009,.009,SOLID,'d5d6d5')
        m.limit=0
def courts(m):
    for x,z,w,d,count in [(277.,189.5,81.,92.,(4,3)),(-66.,-291.,72.,61.,(4,2))]:
        m.extras.setdefault('plots',[]).append([x,z,w,d])
        m.sheet(x,z,w,d,.119,RUBBER,'317455' if x>0 else '224c73')
        surround(m,x,z,w,d)
        for xx in np.linspace(x-w*.5+w/count[0]/2,x+w*.5-w/count[0]/2,count[0]):
            for zz in np.linspace(z-d*.5+d/count[1]/2,z+d*.5-d/count[1]/2,count[1]):
                hoops(m,xx,zz,d=26.3)
    for x,z,w,d,count in [(355.4,171.,72.,54.,(5,2)),(435.2,163.4,85.,42.,(5,1))]:
        tennis=x>380
        m.sheet(x,z,w,d,.117,RUBBER,'668796' if tennis else '639697')
        surround(m,x,z,w,d)
        for xx in np.linspace(x-w*.5+w/count[0]/2,x+w*.5-w/count[0]/2,count[0]):
            for zz in np.linspace(z-d*.5+d/count[1]/2,z+d*.5-d/count[1]/2,count[1]):
                cw,cd=(10.97,23.77) if tennis else (9,18)
                m.extras.setdefault('courts',[]).append(['tennis' if tennis else 'volley',xx,.137,zz,.0,cw,cd,'东区网球场' if tennis else '东区排球场'])
                m.sheet(xx,zz,cw,cd,.124,RUBBER,'335f99' if tennis else 'c0775d')
                outline(m,xx,zz,cw,cd,.071,.137)
                for s in [-1,1]:
                    if tennis:
                        m.sheet(xx+s*4.11,zz,.076,cd,.131,SOLID,WHITE)
                        m.sheet(xx,zz+s*6.4,8.2,.076,.131,SOLID,WHITE)
                    else:m.sheet(xx,zz+s*3,cw,.074,.131,SOLID,WHITE)
                    y=1.14 if tennis else 2.64
                    m.box(xx+s*(cw/2+.6),y*.5,zz,.098,y,.099,PAINT,'235544')
                if tennis:m.sheet(xx,zz,.074,12.84,.132,SOLID,WHITE)
                net(m,(xx-cw/2-.59,zz),(xx+cw/2+.59,zz),.92,y-1.,'252938',15)
                m.box(xx,y-.065,zz,cw+1.21,.052,.041,SOLID,WHITE)
                m.hit(xx,y-.507,zz,cw+1.23,1.006,.117)
                for side in (-1,1):m.hit(xx+side*(cw/2+.6),y*.5,zz,.122,y,.134)
    # Horizontal bars and the long exercise lane south of the outdoor exhibits.
    m.sheet(327,125.2,183.2,9.6,.124,RUBBER,'5589ac')
    for z in [121.,129.3]:
        m.sheet(327,z,183,.12,.128,SOLID,WHITE)
    for x in seq(246,408,13.5):
        for j in range(4):
            m.pipe((x+1.6*j,0,122.4),(x+1.6*j,2.53,122.4),.056,PAINT,'154776',7)
        for j in range(3):m.pipe((x+1.6*j,2.43-.125*j,122.4),(x+1.6*(j+1),2.43-.125*j,122.4),.032,METAL,'d5d5d6',7)
        for j in range(4):
            m.hit(x+1.6*j,1.26,122.4,.107,2.53,.107)
            if j<3:m.hit(x+.8+1.6*j,2.43-.125*j,122.4,1.61,.082,.081)
    m.sheet(348,218,56,32,.118,RUBBER,'52736d')
    for i,x in enumerate(seq(323,368,6.2)):
        for z in [207.,218.,230.]:
            for s in [-1,1]:
                m.box(x+s*.46,.72,z,.068,1.34,.088,PAINT,'e2b44f')
                m.box(x+s*.46,1.36,z,.088,.084,2.26,METAL,'c7c2b6')
            for s in [-1,1]:
                m.hit(x+s*.46,.75,z,.098,1.41,.177)
                m.hit(x+s*.46,1.36,z,.103,.121,2.26)

def track_point(x,z):
    return xz(add((TRACK_X,0,TRACK_Z),yrot(TRACK_A,(x,0,z))))
def stadium(m):
    m.extras.setdefault('courts',[]).append(['soccer',TRACK_X,.154,TRACK_Z,TRACK_A,68.,105.,'东区田径场'])
    m.transform((TRACK_X,0,TRACK_Z),TRACK_A)
    # 84.39 m straights with a 36.5 m inner bend.
    half=42.195
    axis=LineString([(0,-half),(0,half)])
    oval=lambda r:axis.buffer(r,quad_segs=42)
    ground=oval(48.15)
    turf=oval(36.5)
    m.flat(ground,.119,RUBBER,'bd5b44')
    m.flat(turf,.131,RUBBER,'559263')
    # Cutting stripes, keeper areas and corner arcs.
    for j in range(16):
        m.sheet(0,-52.5+(j+.5)*6.5625,68.,6.5625,.136,RUBBER,'478751' if j%2 else '559658')
    outline(m,0,0,68,105,.14,.151)
    m.sheet(0,0,68,.135,.152,SOLID,WHITE)
    arc(m,0,0,9.15,.135,.156)
    m.pipe((0,.151,0),(0,.155,0),.18,SOLID,WHITE)
    for s in [-1,1]:
        goal=s*52.5
        for w,d in [(40.32,16.5),(18.32,5.5)]:outline(m,0,goal-s*d/2,w,d,.122,.152)
        arc(m,0,s*41.5,9.15,.131,.153,theta=pi+.65 if s>0 else .65,end=tau-.65 if s>0 else pi-.65)
        m.pipe((0,.151,s*41.5),(0,.154,s*41.5),.18,SOLID,WHITE)
        for side in [-1,1]:
            x=side*3.66
            m.pipe((x,.12,goal),(x,2.57,goal),.065,PAINT,'ececec')
            m.bar((x,2.55,goal),(x,2.5,goal+s*1.4),.064,.064,PAINT,'d8d7d4')
            m.bar((x,2.5,goal+s*1.4),(x,.14,goal+s*1.4),.049,.049,PAINT,'d8d7d4')
            net(m,(x,goal),(x,goal+s*1.4),2.35,col='cdd5d7',density=7)
            m.hit(x,1.3,goal,.14,2.55,.13)
            m.pipe((side*34,.13,goal),(side*34,1.83,goal),.024,PAINT,'eeeaaa',6)
            m.face([(side*34,1.83,goal),(side*34,1.46,goal),(side*34+.55,1.65,goal)],SOLID,'f4703a')
        m.pipe((-3.66,2.57,goal),(3.66,2.57,goal),.065,PAINT,'ebecee')
        m.hit(0,2.57,goal,7.32,.128,.119)
        for side in [-1,1]:m.hit(side*3.66,1.31,goal+s*.72,.072,2.46,1.38)
        net(m,(-3.66,goal+s*1.4),(3.66,goal+s*1.4),2.38,col='d4d5ce',density=7)
        m.hit(0,1.3,goal+s*1.4,7.32,2.48,.12)
    for i in range(9):
        r=36.5+i*1.22
        m.flat(oval(r+.036)-oval(r-.036),.142,SOLID,'f4ece1')
        if i==8:continue
        m.sheet(-r-.61,half,1.201,.115,.149,SOLID,WHITE)
        m.sheet(r+.61,-half,1.201,.115,.149,SOLID,WHITE)
        angle=i*1.22*tau/(r+.33)
        x,z=-cos(angle)*(r+.61),-half-sin(angle)*(r+.61)
        m.path(x+.59*cos(angle),z+.59*sin(angle),x-.59*cos(angle),z-.59*sin(angle),.096,.15,SOLID,'fff6ed')
        for j in range(-4,5):m.sheet(-r-.61,j*8.,.44,.121,.154,SOLID,'e8d4b5')
        # White 1-8 digits painted in 7-segment stencils just before finish.
        for k in ['bc','abged','abgcd','fgbc','afgcd','afgecd','abc','abcdefg'][i]:
            dx,dz,wi,de={'a':(0,-.44,.59,.10),'b':(.24,-.22,.1,.42),'c':(.24,.22,.1,.42),'d':(0,.44,.59,.10),'e':(-.24,.22,.1,.42),'f':(-.24,-.22,.1,.42),'g':(0,0,.59,.10)}[k]
            m.sheet(-r-.61+dx,41.17+dz,wi,de,.151,SOLID,WHITE)
    # Finish-line grandstand on the west straight.
    m.box(-58.45,1.6,0,14.4,3.12,79.,8,'c6c7c6',hit=True)
    for i in range(12):
        x=-51.9-i*.99;y=3.39+i*.425
        m.box(x,y-.22,0,1.,.44,79.,8,'deddd9')
        m.limit=230
        for j in range(6):
            z=-32.5+j*13.
            col=['3572ad','245885','316698','447faf','3274a4','568abd'][(i//3+j)%6]
            m.box(x,y+.33,z,.49,.086,11.7,PAINT,col)
            m.box(x-.223,y+.54,z,.083,.44,11.7,PAINT,col)
            m.box(x-.12,y+.16,z,.13,.32,11.4,METAL,'969894')
            if i%2==0:
                for v in np.linspace(-5.85,5.85,21):
                    m.box(x-.225,y+.55,z+v,.091,.45,.022,SOLID,'1f384a')
        m.limit=0
    # Accessible steps at both ends of the stand.
    m.ramps.append([*m.world((-57.5,3.32,0)),79.,12.1,5.0,pi/2+TRACK_A])
    for s in [1,-1]:
        for i in range(21):m.box(-52.4,.135+.151*i,s*(46.75-.341*i),3.1,.17,.36,8,'cfd3d4')
        m.ramps.append([*m.world((-52.4,.108,s*43.29)),3.2,7.4,3.17,(0 if s==1 else pi)+TRACK_A])
    m.box(-65.23,7.9,0,.22,10.3,79,6,'ceccc4')
    m.hit(-65.23,7.9,0,.223,10.3,79)
    for z in seq(-38,38,9.5):
        m.bar((-64,3.,z),(-65.7,16.35,z),.42,.49,PAINT,'e0e3df')
        m.bar((-65.5,14.,z),(-48.6,13.75,z),.28,.28,METAL,'adb1bb')
        for i in range(6):
            x=-65.4+i*2.8
            m.bar((x,14.,z),(x+2.8,15.84-i*.22,z),.134,.134,PAINT,'bdbec2')
            m.bar((x+2.8,14.,z),(x+2.8,15.84-i*.22,z),.106,.106,PAINT,'bdbec2')
    for i in range(9):
        x=-66.7+i*2.25
        arch=lambda xx:15.73+sin((xx+69.)*.143)*1.07-(xx+66.)*.044
        m.bar((x,arch(x),0),(x+2.26,arch(x+2.26),0),82.,.32,METAL,'cad2d6')
    m.box(-48.7,13.65,0,.24,1.04,81,PAINT,'195286')
    m.label((-48.55,13.73,0),'北 京 航 空 航 天 大 学      ·      沙 河 校 区',.72,pi/2,'f1f2ed',True)
    for x,z in [(-38,-77),(-41,73),(41,70),(42,-65),(-50,-42),(48,24)]:lamps(m,x,z,21.,1.48)
    # Infield north end display.
    for x in [-4,4]:m.box(x,3.1,-91,.42,6.2,.42,METAL,'474c56',hit=True)
    m.box(0,6.8,-91,12,5.2,.56,METAL,'344451')
    m.box(0,6.8,-90.67,11.56,4.65,.14,SOLID,'172535')
    m.label((0,7.8,-90.57),'沙 河  ·  田 径 场',.68,0,'d4eefb',True)
    m.label((0,5.94,-90.55),'4 0 0   M',1.23,0,'f4c674',True)
    m.clear_xf()
    # Counterclockwise circuit starting at the southern end of the west straight.
    lane=LineString(oval(37.3).exterior.coords)
    start=lane.project(Point(-37.3,half))
    direction=1 if lane.interpolate(start+1).y>half else -1
    m.extras['track']=[track_point(*lane.interpolate((start+direction*u*lane.length/64)%lane.length).coords[0]) for u in range(64)]


def keyboard(m,x,z):
    m.transform((x,.135,z))
    dark='181821'
    # Concert grand with the tapered treble side, an offset tail, and a
    # matching lid. Its brass plate and damper rails are inside the rim.
    rim=[(-.792,.329),(-.792,-1.102)]
    rim+=[(-.402+.39*cos(a),-1.102+.39*sin(a)) for a in seq(pi,1.56*pi,.181)[1:]]
    rim+=[(-.159,-1.423),(.061,-1.261),(.162,-1.014),(.192,-.834),(.268,-.676),(.378,-.587),(.567,-.487),(.704,-.382),(.777,-.261),(.792,-.148),(.792,.329)]
    case=Polygon(rim)
    m.flat(case,.69,PAINT,dark)
    m.flat(case,.643,PAINT,dark,reverse=True)
    m.sides(case,.643,1.023,PAINT,dark)
    m.sides(case.buffer(-.045),1.023,.746,SOLID,'272126')
    m.flat(case.difference(case.buffer(-.046)),1.024,PAINT,'26222a')
    m.flat(case.buffer(-.036),.785,METAL,'c39649')
    m.sides(case.buffer(.001),.682,.694,METAL,'b6985e')
    def lid(x,z):return (-.79+(x+.79)*.89,1.031+(x+.79)*.456,z)
    for tri in shp.constrained_delaunay_triangles(case).geoms:
        points=list(tri.exterior.coords)[:3]
        if tri.exterior.is_ccw:points.reverse()
        face=[lid(*p) for p in points]
        m.face([add(p,(0,.041,0)) for p in face],PAINT,'16141d')
        m.face(face[::-1],PAINT,'201c24')
    for a,b in pair(rim+rim[:1]):
        p,q=lid(*a),lid(*b)
        m.quad(p,sub(q,p),(0,.041,0),PAINT,dark)
        m.quad(p,(0,.041,0),sub(q,p),PAINT,dark)
    for xx in seq(-.68,.68,.017):
        stop=case.buffer(-.095).intersection(LineString([(xx,.17),(xx,-1.6)])).bounds[1]
        m.pipe((xx,.873,.158),(xx*.993,.868,stop),.00182,METAL,'be9660' if xx<-.19 else 'ccc29e',4)
        m.pipe((xx,.784,stop),(xx,.875,stop),.004,METAL,'9f7334',5)
    for xx in [-.61,-.263,.041,.522]:
        zz=case.buffer(-.05).intersection(LineString([(xx,.17),(xx,-1.6)])).bounds[1]
        m.bar((xx,.91,.27),(xx,.91,zz),.031,.035,METAL,'c7a157')
    m.box(0,.669,.441,1.585,.137,.289,PAINT,dark)
    m.box(0,.891,.285,1.585,.274,.091,PAINT,dark)
    m.box(0,.714,.589,1.58,.009,.007,METAL,'b89459')
    for a,b in [(-.676,.31),(.676,.31),(-.41,-1.234)]:
        m.box(a,.602,b,.161,.131,.181,PAINT,dark)
        m.pipe((a,.094,b),(a,.594,b),.041,PAINT,dark,12,.076)
        m.pipe((a,.04,b),(a,.109,b),.046,METAL,'dca957',12)
        m.ball((a,.042,b),(.052,.039,.058),METAL,'b38942')
    m.hit(0,.728,.095,1.552,.588,.958)
    m.hit(-.288,.72,-.794,.984,.624,.928)
    m.hit(-.37,.72,-1.29,.572,.626,.283)
    for s in [-1,1]:
        m.bar((.079*s,.61,.504),(.082*s,.106,.397),.038,.059,PAINT,dark)
    m.box(0,.114,.427,.245,.073,.129,PAINT,dark)
    for j in [-1,0,1]:
        m.bar((j*.071,.099,.44),(j*.078,.077,.636),.033,.019,METAL,'d9b878')
        m.ball((j*.078,.077,.64),(.023,.012,.04),METAL,'d9b878')
    # The 52 ivory and 36 ebony keys are hinged real-time meshes. Keep a
    # felt bed underneath and brass cheek plates on the outer registers.
    m.box(0,.749,.452,1.493,.009,.248,SOLID,'281f22')
    m.box(0,.785,.33,1.47,.018,.015,SOLID,'8d1e2f')
    for s in [-1,1]:
        m.box(s*.757,.781,.44,.049,.074,.284,PAINT,dark)
        m.box(s*.757,.821,.438,.041,.005,.271,METAL,'bc9565')
    m.label((0.,.958,.337),'风   的   来   信',.043,0,'e1b878',True)
    m.bar((.684,1.021,-.219),(.573,1.734,-.32),.027,.028,PAINT,'201d22')
    for xx in [-.62,.62]:
        m.pipe((xx,1.034,.24),(xx,1.032,.341),.012,METAL,'d7b777',7)
    m.box(0,.42,1.1,.84,.082,.41,PAINT,'241f25')
    m.box(0,.47,1.1,.833,.081,.406,SOLID,'302a30')
    for s in [-1,1]:
        for end in [-1,1]:m.box(s*.344,.213,1.1+end*.149,.054,.402,.052,PAINT,dark)
        m.pipe((s*.42,.39,1.1),(s*.444,.39,1.1),.035,METAL,'d9ba7e',11)
    m.hit(0,.267,1.1,.844,.49,.432)
    m.clear_xf()
    m.extras['piano']=[x,.13,z+1.12]
def complex_hall(m):
    x,z=272.,315.
    plot(m,x,z,55,82,5.1)
    # L-shaped multi-purpose complex. Interior is a fictional game set.
    m.sheet(x,z,55.,82.,.129,11,'f8dfb9')
    m.box(x,15.48,z,55.2,.6,82.5,16,'eeeae6',hit=True)
    m.box(x,15.88,z,56.6,.32,83.8,METAL,'d1d2cf')
    for xx in seq(245,299,2.4):m.box(xx,16.23,z,.096,.46,82.9,METAL,'b4bfc0')
    for f in faces(m,x,z,55,82):
        n=round(f.L/4.55)
        f.box(0,12.,0,f.L,6.59,.42,16,'f1f0ea',hit=True)
        f.window(0,10.7,.24,f.L,3.4,1.86,3.4,'8ca9b7',0)
        f.box(0,12.65,.37,f.L,.15,.51,METAL,'c6c3bf')
        f.box(0,8.41,0.,f.L,1.12,.7,6,'edebe3',hit=True)
        f.box(0,7.68,0,f.L,.17,1.72,METAL,'bcbfc0')
        for i in range(n+1):
            u=(i/n-.5)*f.L
            f.box(u,7.83,.25,.28,15.66,.66,6,'d9d7d3',hit=True)
            f.box(u,8.,.55,.11,14.58,.16,METAL,'c0c3c3')
        gate=f.L==82 or f.yaw==pi
        gap=7.74 if gate else 0.
        span=(f.L-gap)/2
        for s in [-1,1]:
            center=s*(span+gap)*.5
            f.box(center,4.,0,span,7.9,.37,5,'e8e1d6',hit=True)
            f.window(center,4.53,.21,span-.24,5.6,1.63,2.8,'6c8b9b',1)
            f.window(center,4.53,-.24,span-.24,5.6,1.63,2.8,'64838f',1) # outward facing
            for y in [1.65,4.5,7.28]:f.box(center,y,.29,span,.13,.34,METAL,'afb3b8')
            for dx in seq(-span/2+.8,span/2-.8,3.15):
                f.box(center+dx,4.52,-.24,.064,5.97,.11,METAL,'aa9580')
        if gate:
            f.box(0,5.05,1.94,14.5,.37,5.4,METAL,'aeb6b6',hit=True)
            f.box(0,6.48,.01,8.,2.89,.44,6,'ded8c6',hit=True)
            f.box(0,6.48,.28,9.5,1.82,.32,PAINT,'314653')
            title='咏 曼 剧 场' if f.yaw==pi else '综 合 体 育 馆'
            f.label(title,0,6.42,.46,.87,'ffe6ae',True)
            for s in [-1,1]:
                f.box(5.74*s,2.52,4.03,.25,5.05,.27,METAL,'aaacad',hit=True)
                f.box(2.36*s,4.8,3.72,3.72,.069,.069,LIGHT,'ffe8be')
            f.label('体 育 馆     |     咏 曼 剧 场',0,4.1,-.64,.43,'e1d0b0')
    # Theatre to the north, with two doors and a warm backlit concert shell.
    m.sheet(x,292.5,54.4,36.42,.139,12,'672c33')
    for xx,w in [(251,13),(272,18),(293,13)]:
        m.box(xx,6.3,311.,w,12.6,.47,6,'b29b8b',hit=True)
        m.box(xx,3.75,311.26,w-.45,1.84,.12,11,'835545')
    m.label((272,3.82,311.36),'咏 曼 剧 场     /     北 航 秋 夜',.63,0,'f7cc8f',True)
    for xx in [247.9,296.1]:
        m.box(xx,2.3,314.1,1.13,4.38,.42,PAINT,'214461',hit=True)
        m.label((xx,3.24,314.34),'音乐会',.26,0,'ffda89')
        m.label((xx,2.34,314.34),'♪',.65,0,'eef6ff')
        m.label((xx,1.1,314.34),'19:00',.24,0,'e1b979')
    # leave the northern doorway clear by using side wings & crossover
    m.sheet(272.,282.2,32.,9.,.149,11,'ecce9f')
    m.box(272,6.24,277.55,33,12.5,.36,11,'ac8d6e',hit=True)
    m.box(272,5.13,277.81,17,5.31,.24,PAINT,'1f3645')
    m.label((272,5.46,277.96),'风  的  来  信',1.32,0,'fce2a2',True)
    m.label((272,3.94,277.96),'青 年 音 乐 会     /     沙 河',.38,0,'eedab7',True)
    for s in [-1,1]:
        for i in range(17):
            xx=272.+s*(10.7+.396*i)
            m.pipe((xx,.1,279.1),(xx,12.8,279.1),.34,16,shade('a62a36',.81+sin(i*.721)*.13),8)
        for j in range(7):
            m.box(272+s*24.36,5.4,279+j*4.6,1.26,10.6,4.2,11,'cead90',yaw=s*.16,hit=True)
            m.box(272+s*23.46,5.4,279+j*4.6,.08,7.95,.091,LIGHT,'fad5a1')
    keyboard(m,272,282.6)
    for i in range(14):
        cz=290.+i*1.23
        for side in [-1,1]:
            for u in [5.25,15.37]:
                xx=272.+side*u
                m.box(xx,.46,cz,8.15,.21,.53,16,'99293b')
                m.box(xx,.79,cz+.28,8.16,.72,.16,16,'8e2639')
                m.box(xx,.268,cz,8.10,.26,.34,METAL,'292433')
                m.hit(xx,.362,cz,8.14,.414,.509)
                m.hit(xx,.792,cz+.28,8.14,.737,.153)
                for seat_x in np.linspace(-3.722,3.722,12):
                    m.extras.setdefault('venue_seats',[]).append([xx+seat_x,.11,cz-.031,pi])
                for v in np.linspace(-4.06,4.06,13):
                    m.box(xx+v,.67,cz,.064,.083,.59,11,'be955f')
                    m.box(xx+v,.77,cz+.28,.048,.74,.173,PAINT,'502532')
    hoops(m,272,337.1,indoor=True)
    for side in [-1,1]:
        for i in range(5):
            xx=272.+side*(17.+i*1.32)
            m.box(xx,.34+i*.31,337.,1.34,.42,31.,8,.95)
            m.box(xx,.66+i*.31,337.,.81,.26,30.54,PAINT,'3e7eac' if i%2 else '215889')
            m.box(xx+side*.38,.91+i*.31,337.,.16,.63,30.54,PAINT,'306385')
            m.hit(xx,.421+i*.31,337.,1.29,.692,30.86)
            m.hit(xx+side*.38,.93+i*.31,337.,.154,.594,30.53)
            for zz in np.arange(322.7,352.,1.05):
                m.extras.setdefault('venue_seats',[]).append([xx,.328+i*.31,zz,-side*pi*.5])
    for zz in np.linspace(279,353,10):
        m.box(272,14.62,zz,54.5,.47,.35,METAL,'878d94')
        for xx in [252,264,280,292]:
            m.box(xx,14.3,zz,7.43,.18,.23,LIGHT,'f5e3c6')
    for xx in [257,272,287]:
        for zz in [282,299,314,332,347]:
            m.lights.append([xx,8.,zz,18.,3.2 if zz<315 else 4.5,'ffcc88' if zz<315 else 'f6f0e6','inside'])
    wing(m,283.5,375.,74.,31.,2,'glass','游泳馆',3)
    wing(m,318.,394.,139.,8.,1,'utility','室内跑廊',0,pad=1.15)
def sports(m):
    stadium(m)
    courts(m)
    complex_hall(m)

