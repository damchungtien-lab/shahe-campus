"""Functional floors in Shahe Library and a kit of original indoor furnishings.
Floor heights in game metres. Only areas established by public materials are
labelled as such; routes, cases, artworks and shelf contents are invented.
"""
from mesh import *
from transport import Model,rounded,route
from shapely.ops import unary_union
from functools import lru_cache
from pathlib import Path

FOYER=.124
LEVELS=[-9.08,-4.48,FOYER,5.60,10.72,15.84,20.96,26.08]
NAMES=['密集书库','艺术馆','圆庭与阅学空间','学者文库与特色馆藏','科学阅览','数字研讨','静音自习','航空航天阅览与天空别院']
TAGS=['B2','B1','1F','2F','3F','4F','5F','6F']
X0=118.
Z0=-18.
SHAFT_X=25.82
SHAFT_Z=-23.25
RUN=11.1
BAY=2.48
STEPS=33
TOOLS=Path("game/world/models")
def rect_copy(x,z,w,d):return rect(X0+x,Z0+z,w,d)
def opening(x0,z0):
    return rect(x0,z0,2*BAY+.04,RUN-.026)
def wells():
    return unary_union([opening(X0+s*SHAFT_X,Z0+SHAFT_Z) for s in [-1,1]])
def shell():
    return rect_copy(0,0,67.42,101.2)
def circle(x,z,r):return Point(x,z).buffer(r,quad_segs=32)
def decorate(m,id_,x,y,z,yaw=0,scale=1.,reach=42):
    m.extras.setdefault('decor',[]).append([id_,round(x,3),round(y,3),round(z,3),round(yaw,5),round(scale,3),reach])
def obstacle(m,x,y,z,w,h,d,yaw=0):
    # Above- and below-ground fittings must not change the baked ground map.
    m.extras.setdefault('indoor_hits',[]).append([x,y,z,w,h,d,yaw])
def seat(m,x,y,z,yaw):
    m.extras.setdefault('inside_seats',[]).append([x,y,z,yaw])
def feature(m,x,y,z,yaw,title,desc):
    m.extras.setdefault('features',[]).append([x,y,z,yaw,title,desc])
def light(m,x,y,z,r,k,col='ffebd5'):
    m.extras.setdefault('reading_lights',[]).append([x,y,z,r,k,col])
def floor_slab(m,poly,y,material=8,col=1.,thick=.31):
    m.flat(poly,y,material,col)
    m.flat(poly,y-thick,-19,'f0eeea',reverse=True)
    m.sides(poly,y-thick,y,6,.99)
    soup=m.extras.setdefault('slabs',[])
    for ring in poly_iter(poly):
        for face in shp.constrained_delaunay_triangles(ring).geoms:
            v=list(face.exterior.coords)[:3]
            if not face.exterior.is_ccw:v.reverse()
            soup.append([round(y,4),*[round(q,5) for pair_ in v for q in pair_]])
def ground_void(m):
    from ground import join
    # Cut an actual hole in the main collision plane. The polygon floor above
    # the two basements retains two continuously traversable stair openings.
    b=shell().bounds
    for g in [box(-640,-630,b[0],630),box(b[2],-630,640,630),box(b[0],-630,b[2],b[1]),box(b[0],b[3],b[2],630)]:
        x,z,X2,Z2=g.bounds
        m.hit((x+X2)/2,-1.9,(z+Z2)/2,X2-x,4.,Z2-z)
def staircase(m,cx,cz,from_y,height,length,width,yaw=0,wood=False,rail=True):
    # A continuous sloped collider under the tread centres gives stable capsule
    # contact. The exposed treads and risers use different material finishes.
    c,s=cos(yaw),sin(yaw)
    def point(x,y,z):return (cx+c*x+s*z,from_y+y,cz-s*x+c*z)
    n=round(height/.161)
    rise=height/n
    run=length/n
    m.ramps.append([cx,from_y+.007,cz,width,length,height,yaw])
    for j in range(n):
        z=length/2-(j+.5)*run
        y=(j+.67)*rise
        m.box(*point(0,y-.141,z),width,.282,run+.015,11 if wood else 3,'e0d1b9' if wood else 'e0e5e2',yaw)
        m.box(*point(0,y+.001,z+run*.411),width-.025,.006,.042,METAL,'c5af87' if wood else '838988',yaw)
        if j%3==0:
            for sign in [-1,1]:
                m.box(*point(sign*(width/2-.15),y-.053,z+run*.51),.16,.027,.012,LIGHT,'ffe6ac',yaw)
    m.bar(point(0,-.198,length/2),point(0,height-.198,-length/2),width,.149,0,'dadbd1')
    if rail:
        for side in (-1,1):
            xx=side*(width*.5-.042)
            p=point(xx,.96,length/2)
            q=point(xx,.96+height,-length/2)
            m.pipe(p,q,.038,METAL,'745e43',8)
            m.bar(point(xx,.28,length/2),point(xx,.28+height,-length/2),.061,.145,METAL,'8a8071')
            for j in range(12):
                v=j/11
                x,y,z=point(xx,height*v,length*(.5-v))
                m.pipe((x,y,z),(x,y+.945,z),.024,METAL,'988764',6)
            # Segment midpoints keep the collider inside the actual sloping
            # rail, including the half-turn landings of longer flights.
            for j in range(7):
                v=(j+.5)/7.
                x,y,z=point(xx,height*v,length*(.5-v))
                obstacle(m,x,y+.367,z,.084,.989,length/7+.006,yaw)
def kit():
    # Polished wood carrel and upholstered shell, four bent metal legs.
    m=Model()
    rounded(m,0,.435,0,.538,.09,.545,11,'eed9b7',.042)
    for s in [-1,1]:
        for t in [-1,1]:
            m.pipe((.24*s,.0,t*.251),(.196*s,.413,t*.168),.019,DARKMETAL,'4b4a44',6,.025)
        m.bar((.185*s,.35,-.173),(.19*s,.833,-.309),.049,.044,11,'debc96')
    rounded(m,0,.745,-.273,.504,.276,.091,11,'c8a881',.038)
    rounded(m,0,.76,-.226,.407,.196,.046,SOLID,'475d59',.019)
    m.save('reader_chair')
    for mode in ['lamp','screen','quiet','desk']:
        m=Model()
        m.box(0,.756,0,3.75,.075,1.415,11,'f5e2c1')
        for s in [-1,1]:
            m.box(s*1.57,.372,0,.104,.742,1.28,11,'baa184')
            m.box(s*1.57,.032,0,.21,.043,1.37,METAL,'625648')
        m.box(0,.57,0,3.44,.16,.12,11,'dcb792')
        for j,x in enumerate([-.934,.934]):
            if mode=='lamp':
                m.pipe((x,.79,0),(x,.827,0),.128,METAL,'8e7040',12,.086)
                m.pipe((x,.82,0),(x,1.19,0),.016,METAL,'c1a064',8)
                m.pipe((x-.239,1.238,0),(x+.239,1.238,0),.087,PAINT,'316a5c',10)
                m.box(x,1.175,0,.44,.047,.146,LIGHT,'ffe1a6')
                for side in [-1,1]:
                    m.pipe((x+side*.231,1.24,.0),(x+side*.242,1.24,.0),.08,METAL,'c6943b',8)
            if mode=='quiet':
                m.box(x,1.027,0,1.868,.47,.045,SOLID,'4a8977')
                m.box(x,1.31,0,1.74,.037,.094,LIGHT,'ffe2ad')
                m.box(x-.914,1.027,0,.04,.47,1.34,SOLID,'628583')
            for side in [-1,1]:
                if mode=='screen':
                    m.box(x,.814,side*.257,.32,.025,.215,DARKMETAL,'414349')
                    m.box(x,.931,side*.237,.056,.26,.056,DARKMETAL,'42454b')
                    m.box(x,1.137,side*.22,.677,.409,.062,DARKMETAL,'323a3f')
                    m.box(x,1.137,side*.254,.632,.361,.012,-22,'408daf' if j else '7f6e9b')
                    m.box(x,.807,side*.51,.51,.025,.18,DARKMETAL,'4f5659')
                    for i in range(4):
                        m.box(x,.824,side*.51+i*.036-.05,.455,.01,.022,SOLID,'a2a7ac')
                elif (j*2+side)!=-1:
                    m.box(x,.803,side*.461,.474,.022,.274,0,'f9f4dc',side*.15)
                    m.box(x,.817,side*.461,.009,.005,.247,0,'9a9391',side*.15)
                    m.box(x+.31,.814,side*.514,.012,.013,.174,METAL,'545a68',-.36)
                    for i in [-1,1]:
                        for u in range(5):
                            m.box(x+i*.109+.012*u,.817,side*.46+.036*(u-2),.135,.003,.004,SOLID,'94938c',side*.15)
        m.save('reading_'+mode)
    for version in range(3):
        m=Model()
        rng=random.Random(109+version*556)
        R=rng.uniform
        w=2.626
        for i in [-1,0,1]:m.box((w/2-.024)*i,1.176,0,.055,2.353,.619,11,'b89a76')
        for level in range(7):
            y=.09+level*.362
            m.box(0,y,0,w,.044,.627,11,'ddbc96')
            if level==6:continue
            for s in [-1,1]:
                for b in [-1,1]:
                    x=b*.649
                    h=R(.255,.307)
                    # A separate spine shader resolves hundreds of titles and
                    # embossed foils without modelling unseen pages.
                    m.box(x,y+.022+h*.5,s*.163,1.21,h,.254,11,'e5d7bd')
                    x1=x-1.21*s*.5
                    m.quad((x1,y+.022,s*.296),(1.21*s,0,0),(0,h,0),-17,1.,uv=[(0.,0.),(1.,0.),(1.,1.),(0.,1.)],param=version*100+level*7+s*2+b)
        m.box(0,2.322,0,w+.061,.092,.675,11,'cfad8a')
        m.save('shelf'+str(version))
    m=Model()
    for a in [-1,1]:
        for b in [-1,1]:m.box(a*.518,.429,b*.303,.05,.84,.05,METAL,'785d43')
    m.box(0,.863,0,1.224,.087,.801,11,'bf9869')
    m.box(0,.915,0,1.13,.027,.691,SOLID,'443933')
    for q in [-1,1]:
        m.box(q*.274,.932,0,.441,.019,.55,0,'f5e6c5',q*.2)
        for i in range(7):
            m.box(q*.274,.943,i*.056-.164,.32-i*.012,.004,.012,SOLID,'746a5d',q*.2)
        for b in [-1,1]:m.box(q*.581,1.056,b*.362,.022,.297,.022,METAL,'876d4f')
        m.box(q*.551,1.123,0,.024,.024,.78,LIGHT,'ffeed7')
    m.box(0,1.212,0,1.181,.02,.76,1,'bedaed',kind=4)
    m.save('cabinet')
    # Wide, open baskets with broad-leaved evergreen planting.
    m=Model()
    m.pipe((0,0,0),(0,.49,0),.213,0,'a4afb1',14,.31)
    m.pipe((0,.49,0),(0,.507,0),.302,18,.54,14)
    rng=random.Random(940)
    for i in range(24):
        a=i*2.38
        p=mul((sin(a),0,cos(a)),.1)
        h=rng.uniform(.36,.93)
        l=rng.uniform(.33,.73)
        u=(sin(a),0,cos(a));v=(cos(a),0,-sin(a))
        base=add(p,(0,.46,0))
        for j in range(6):
            k=j/5
            c=add(base,add(mul(Y,h*(sin(k*2.33)+.16*k)),mul(u,l*k**1.38)))
            d=mul(v,sin(k*pi)*.125)
            if j:
                for sign in [-1,1]:
                    pts=[last,add(last,mul(prev,sign)),add(c,mul(d,sign)),c]
                    col=['467d54','367651','5f8552'][i%3]
                    m.face(pts,SOLID,col)
                    m.face(pts[::-1],SOLID,col)
            last=c;prev=d
    m.save('ficus')
def chair_contact(m,x,y,z,yaw,width=.473,depth=.455,height=.817):
    obstacle(m,x,y+.238,z,width,.463,depth,yaw)
    back=add((x,y+.445+(height-.445)*.5,z),yrot(yaw,(0.,0.,-depth*.5-.017)))
    obstacle(m,*back,width,height-.445,.071,yaw)
def table(m,x,y,z,mode='lamp',yaw=0,allow=True):
    decorate(m,'reading_'+mode,x,y,z,yaw,1.,38)
    obstacle(m,x,y+.44,z,3.78,.8,1.39,yaw)
    for dx in (-.94,.94):
        for s in (-1,1):
            u=add((x,y,z),yrot(yaw,(dx,0.,s*1.02)))
            heading=yaw+(pi if s==1 else 0.)
            decorate(m,'reader_chair',*u,heading,1.,29)
            chair_contact(m,*u,heading,.523,.517,.877)
            if allow:seat(m,*u,heading)
def shelves(m,x,y,z,n,axis=0,variant=0):
    for k in range(n):
        dx=(k-(n-1)*.5)*2.66
        decorate(m,'shelf'+str((variant+k)%3),*add((x,y,z),yrot(axis,(dx,0,0))),axis,1.,48)
    obstacle(m,x,y+1.156,z,n*2.66,2.31,.62,axis)
def plant(m,x,y,z,scale=1.):
    decorate(m,'ficus',x,y,z,0,scale,36)
    obstacle(m,x,y+.241*scale,z,.397*scale,.482*scale,.397*scale)


def shafts(m):
    m.extras['lib_stairs']=[]
    for s in [-1,1]:
        cx=X0+s*SHAFT_X
        cz=Z0+SHAFT_Z
        for k,(low,high) in enumerate(pair(LEVELS)):
            direction=0 if k%2==0 else pi
            center=cx+(BAY*.5)*(-1 if k%2==0 else 1)
            stair_width=BAY-.02
            staircase(m,center,cz,low,high-low,RUN,stair_width,direction,False)
            m.extras['lib_stairs'].append([center,cz,low,high,direction])
        for k,y in enumerate(LEVELS):
            # Mark the next flight at eye level at each landing.
            for sign in [-1,1]:
                x=cx+s*(BAY+.24)
                z=cz+sign*(RUN/2+1.30)
                m.box(x,y+1.35,z,.19,2.7,1.84,11,'a89786')
                m.label((x-s*.123,y+1.68,z),TAGS[k],.62,-s*pi/2,'fff4cf',True)
                go=sign==(1 if k%2==0 else -1)
                label=('上楼 ↑   下楼 ↓' if 0<k<7 else ('上楼 ↑' if k==0 else '下楼 ↓')) if go else '阅览区'
                m.label((x-s*.128,y+.98,z),label,.22,-s*pi/2,'fffbce',True)
                obstacle(m,x,y+1.35,z,.19,2.7,1.84)
            if k>=1:
                # Close the far lip of the stair void. The near side and the
                # half-turn landing remain open in the direction of travel.
                for side in (-1,1):
                    xx=cx+side*BAY
                    m.box(xx,y+.422,cz,.082,.86,RUN,8,'c3beaf')
                    m.box(xx,y+.883,cz,.097,.043,RUN,METAL,'7d6541')
                    obstacle(m,xx,y+.437,cz,.072,.91,RUN)
                if k==len(LEVELS)-1:
                    sign=1 if k%2 else -1
                    xstop=cx+sign*BAY*.5
                    m.box(xstop,y+.437,cz,BAY,.88,RUN,8,'d6d0c8')
                    obstacle(m,xstop,y+.43,cz,BAY,.86,RUN)
                    m.box(xstop,y+.892,cz,BAY,.054,RUN,11,'eadcb8')
        light(m,cx,1.23,cz-RUN*.38,8.,1.11)
def lift_face(m,x,y,z,yaw,code='LIB',floor='1F'):
    m.transform((x,y,z),yaw)
    m.box(0,1.853,-.404,3.881,3.707,.914,6,'d6cebe')
    m.box(0,1.31,.088,2.22,2.62,.18,METAL,'403d3d')
    for s in [-1,1]:
        m.box(s*.483,1.244,.186,.952,2.49,.056,METAL,'92988e')
        m.box(s*1.04,1.294,.143,.08,2.61,.17,METAL,'c8bd9e')
    m.box(0,2.921,.111,1.82,.351,.126,DARKMETAL,'272e32')
    m.label((0,2.923,.188),floor+'     ↑  ↓',.187,0,'eeb578',True)
    m.box(1.348,1.28,.102,.264,.682,.072,DARKMETAL,'3c3734')
    for j in range(2):
        m.pipe((1.348,1.18+j*.191,.124),(1.348,1.18+j*.191,.145),.061,LIGHT,'ffd793',10)
    m.label((0,3.43,.143),'电 梯   /   LIFT',.21,0,'4b4941')
    m.clear_xf()
def lifts(m):
    x=X0+24.58
    z=Z0+8.49
    yaw=-pi/2
    records=[]
    for k,y in enumerate(LEVELS):
        lift_face(m,x,y,z,yaw,'LIB',TAGS[k])
        pos=add((x,y,z),yrot(yaw,(0,.087,1.87)))
        obstacle(m,x+.28,y+1.853,z,1.22,3.707,3.881)
        records.append([*pos,TAGS[k],NAMES[k]])
        light(m,x-1.42,y+2.84,z,7.,1.29)
    m.extras.setdefault('lifts',[]).append(['图书馆',pi,records])
    m.extras['lib_levels']=[[float(y),TAGS[k],NAMES[k]] for k,y in enumerate(LEVELS)]

# The public atrium photos show broad oak seats between two flights of dark
# stone. One collision plane lets people change lanes even halfway up. The
# gait sampler resolves three different tread patterns on that plane.
FORUM_LIP=15.9*sin(5*tau/64)
FORUM_END=16.35
FORUM_RUN=12.6
FORUM_HALF=5.53
OAK=-25
FLUTES=-26
def forum(m,x,z):
    low=FOYER
    high=LEVELS[3]
    h=high-low
    front=z-FORUM_END+FORUM_RUN
    back=z-FORUM_END
    lip=FORUM_LIP
    span=FORUM_RUN
    mid=(front+back)/2
    m.extras['forum_index']=len(m.ramps)
    m.extras['forum_skip']=len(m.ramps)+1
    m.ramps.append([x,low+.007,mid,2*lip,span,h,0.,.811])
    center=FORUM_HALF
    # There are two steps of a walking gait per reading terrace. On the
    # edges there are three conventional stone treads per terrace.
    patterns=[[x,low+.007,mid,2*center,span,h,0.,24,2]]
    for sign in [-1,1]:
        patterns.append([x+sign*(lip+center)/2,low+.007,mid,lip-center,span,h,0.,36,1])
    m.extras['forum_steps']=patterns
    for side in [0,-1,1]:
        n=36 if side else 12
        depth=span/n
        rise=h/n
        width=lip-center if side else center*2
        cx=x+side*(lip+center)/2
        for j in range(1,n+1):
            z1=front-(j-.5)*depth
            z2=max(back,front-(j+.5)*depth)
            y=low+rise*j
            length=z1-z2
            zz=(z1+z2)/2
            if side:
                m.box(cx,y-.125,zz,width,.246,length+.003,9,'777e85')
                m.box(cx,y-.035,zz+.003,width,.07,length+.007,9,'8b9194')
                for dz in (.041,.056):
                    m.box(cx,y+.0002,z1-dz,width-.027,.001,.007,SOLID,'373b3f')
                if j%3==1:
                    m.box(cx+side*(width/2-.273),y-.091,z1+.002,.147,.024,.011,LIGHT,'ffe0a2')
            else:
                # Closed risers and a highlighted bullnose. The little
                # negative reveal under the nosing is modelled, not painted.
                m.box(cx,y-rise/2-.045,zz,width,rise+.087,length,OAK,'bf8954')
                m.box(cx,y-.065,z1+.002,width,.018,.008,SOLID,'63421f')
                m.box(cx,y-.026,zz+.008,width+.014,.052,length+.019,OAK,'e3b278')
                m.pipe((cx-center,y-.014,z1+.014),(cx+center,y-.014,z1+.014),.014,OAK,'f1c489',7)
                for k in [-4.17,-2.78,-1.39,0,1.39,2.78,4.17]:
                    if j<12:seat(m,cx+k,y-.457,z1-.173,0.)
        if not side:continue
        # A continuous pale stringer and a rounded rail. Keep the outer
        # faces connected to the cut in the curved gallery on level 2.
        rail=x+side*(lip-.097)
        m.bar((rail,low+.226,front),(rail,high+.226,back),.205,1.064,6,'f6f2e9')
        m.bar((rail,low+.81,front),(rail,high+.81,back),.22,.049,STONE,'fff6e9')
        for t in seq(.01,.99,.11):
            zz=lin(front,back,t)
            y=lin(low,high,t)
            m.pipe((rail,y+.733,zz),(rail,y+.941,zz),.014,METAL,'736a50',7)
        m.pipe((rail,low+.948,front),(rail,high+.948,back),.036,METAL,'968369',12)
        for j in range(13):
            t=j/12
            obstacle(m,rail,lin(low,high,t)+.249,lin(front,back,t),.176,1.32,span/12+.009)
        curve=z-15.9*cos(5*tau/64)
        m.box(x+side*(lip+.044),high+.258,(back+curve)/2,.11,1.344,curve-back,OAK,'d0a576')
        # Structural columns rise from the wide landings to the slab at 3F.
        xx=x+side*(center-.40)
        zz=front-7*span/12
        foot=low+7*h/12
        m.pipe((xx,foot-.083,zz),(xx,LEVELS[4]-.426,zz),.317,6,'fffcf7',24)
        m.pipe((xx,foot,zz),(xx,foot+.087,zz),.329,METAL,'bda98a',24)
        obstacle(m,xx,(foot+LEVELS[4]-.4)/2,zz,.566,LEVELS[4]-foot-.4,.566)
        light(m,x+side*5.,5.97,mid,8.66,.96,'ffe0af')
    # Finished underside, fascia above the landing, and a light reveal.
    m.bar((x,low-.579,front),(x,high-.579,back),2*lip,.543,6,'dedad1')
    m.bar((x,low-.886,front),(x,high-.886,back),2*center,.034,-19,'e0dbd3')
    m.box(x,high-.22,back-.172,2*lip,.429,.351,6,'efe5ce')
    for side in [-1,1]:
        m.bar((x+side*5.,low-.89,front),(x+side*5.,high-.89,back),.043,.04,LIGHT,'ffdda5')
    # Original brass inlay in the terrazzo. Abstract swifts and contrails.
    y=low+.005
    for i in range(96):
        a=i*tau/96
        length=.184 if i%4==0 else .068
        m.box(x+1.46*sin(a),y,z+1.46*cos(a),.012,.003,length,METAL,'8a6843',a)
    for s in (-1,1):
        for i in range(3):
            pts=[(0.,.74-.26*i),(s*(1.15-i*.29),-.4-.11*i),(0.,.47-.26*i)]
            if s>0:pts.reverse()
            m.face([(x+a,y,z-b) for a,b in pts],METAL,'8f6a39')
    for s in [-1,1]:
        # Rounded atrium benches face the staircase, leaving the centre free.
        cx=x+s*10.47
        cz=z+6.4
        m.pipe((cx,low,cz),(cx,low+.396,cz),1.94,SOLID,'e7dec5',40)
        m.pipe((cx,low+.397,cz),(cx,low+.479,cz),1.98,-21,'e3dbc0',40)
        m.pipe((cx,low+.48,cz),(cx,low+.837,cz),1.405,SOLID,'284d3e',40)
        m.pipe((cx,low+.831,cz),(cx,low+.848,cz),1.273,18,'7a6a51',40)
        obstacle(m,cx,low+.357,cz,3.24,.75,3.24)
        for k in range(10):
            a=k*tau/10
            seat(m,cx+1.796*sin(a),low,cz+1.796*cos(a),a)
        for k in range(3):
            a=k*tau/3
            plant(m,cx+.39*sin(a),low+.844,cz+.39*cos(a),1.46 if k else 2.05)
        light(m,cx,low+4.8,cz,7.,.91,'fff6e8')

def circular_hall(m,x,z,y,r,level):
    start=level==1
    for i in range(64):
        a,b=i*tau/64,(i+1)*tau/64
        def pt(u,r,h):return (x+sin(u)*r,h,z+cos(u)*r)
        mid=(a+b)/2
        gap=start and abs(sin(mid)*r)<FORUM_LIP and cos(mid)<0
        if level==2 and cos(mid)<-cos(pi/4):gap=True
        if not gap:
            m.bar(pt(a,r-.032,y+.272),pt(b,r-.032,y+.272),.094,1.303,FLUTES,'d1a579')
            m.bar(pt(a,r,y+.92),pt(b,r,y+.92),.077,.086,METAL,'554339')
            m.bar(pt(a,r+.22,y-.492),pt(b,r+.22,y-.492),.105,.069,LIGHT,'ffe4ae')
            m.bar(pt(a,r,y+.144),pt(b,r,y+.144),.072,.129,METAL,'564731')
            center=pt(mid,r,y+.436)
            obstacle(m,*center,2*r*sin(pi/64)+.019,.93,.079,mid)
            for dt in [0.,.5]:
                t=a+(b-a)*dt
                m.pipe(pt(t,r,y),pt(t,r,y+.93),.022,METAL,'584733',5)
            low=pt(a,r,y+.172)
            high=pt(b,r,y+.88)
            m.face([low,pt(b,r,y+.172),high,pt(a,r,y+.88)],1,'c1d5d1',kind=4)
        if i%4==2:
            node=pt(a,r+3.47,y)
            m.pipe(node,pt(a,r+3.47,y+5.12),.277,6,.97,12)
            obstacle(m,*pt(a,r+3.47,y+2.36),.48,4.71,.48)
        if i%8 not in [0,7] and not (start and cos(mid)<-.75):
            m.bar(pt(a,r+4.81,y+1.165),pt(b,r+4.81,y+1.165),.23,2.33,11,.86)
            obstacle(m,*pt(mid,r+4.81,y+1.11),2*(r+4.81)*sin(pi/64),2.32,.227,mid)
            if i%8==4:
                shelves(m,*pt(mid,r+4.28,y),1,mid,level%3)
        if i%8==0:
            light(m,*pt(a,r+1.93,y+3.41),9.,1.92)
        if i%16==0:
            q=pt(a,r+2.03,y+3.65)
            m.label(q,str(level+1)+'F   ·   '+NAMES[level+2],.248,a+pi,'ffefbd',True)
            m.box(*pt(a,r+2.15,y+3.65),4.91,.57,.092,METAL,'30474c',yaw=a)
            for s in [-1,1]:
                m.pipe(pt(a+s*.103,r+2.1,y+3.93),pt(a+s*.103,r+2.1,y+4.89),.014,METAL,'444b50',5)
        if i%16==5:plant(m,*pt(a,r+1.16,y),1.21)

def overhang(m,x,z,r,y,plate):
    # The ends of this chord lie exactly on the existing 64-segment ring.
    half=r/sqrt(2)
    lip=z-half
    plate=plate.union(rect(x,(z-r+lip)/2,2*half,r-half))
    m.box(x,y+.259,lip,2*half,1.345,.136,FLUTES,'cfa273')
    m.box(x,y+.958,lip,2*half,.053,.143,METAL,'6c5335')
    m.box(x,y-.461,lip-.13,2*half,.045,.092,LIGHT,'ffe4ad')
    obstacle(m,x,y+.421,lip,2*half,.99,.147)
    for s in [-1,1]:
        for j in [1,2,3]:
            xx=x+s*j*2.8
            m.box(xx,y-.457,lip-2.24,.029,.045,4.,LIGHT,'fff7ed')
    return plate

def interior_walls(m,x,z):
    for k,y in enumerate(LEVELS):
        height=(LEVELS[k+1] if k<7 else 31.43)-y
        if k!=2:
            for side in [-1,1]:
                obstacle(m,x+side*33.32,y+height*.5,z,.44,height,101.8)
                obstacle(m,x,y+height*.5,z+side*50.47,67.,height,.50)
        if k<2:
            m.sides(shell(),y+height+.04,y-.03,0,'ebd9c5' if k==1 else 'b9bac1')
        elif k>2:
            # Inward-facing liners. Keep the north/south ribbon openings and
            # real outward views through the fins of the west facade.
            for side in [-1,1]:
                m.box(x,y+.4,z+side*50.27,67.,.8,.24,11,'ead1a7')
                m.box(x,y+height-.55,z+side*50.27,67.,1.09,.24,0,.99)
                for xx in seq(-31.82,31.82,2.89):
                    m.box(x+xx,y+height*.5,z+side*50.24,.066,height,.15,METAL,'918e81')
                m.box(x+side*33.1,y+.369,z,.23,.74,101.,11,'d1b58f')
                for zz in seq(-49.,49.,3.48):
                    m.box(x+side*33.04,y+height*.5,z+zz,.246,height,.116,METAL,'696859')
                for dy in [.74,3.93]:
                    m.box(x+side*33.04,y+dy,z,.17,.078,101.42,METAL,'766b5a')
    for side in [-1,1]:
        m.box(x+side*33.17,-4.48,z,.3,9.12,100.9,6,.82)
        m.box(x,-4.48,z+side*50.24,66.32,9.12,.32,6,.86)

def galleries(m,x,z):
    # Underground art gallery. An original wall sequence in cut folded paper
    # and lacquer. No photographs or art collection originals are reproduced.
    y=LEVELS[1]
    rng=random.Random(1952)
    for row,xx in enumerate([-19.,0.,19.]):
        for i in range(6):
            zz=-39+i*15
            ad=(.5-.5*row)*.54
            ax=x+xx;az=z+zz
            m.box(ax,y+1.68,az,10.,3.36,.317,0,'e6dfd2',ad)
            obstacle(m,ax,y+1.68,az,10.,3.36,.317,ad)
            for sign in [-1,1]:
                yaw=ad if sign==1 else ad+pi
                m.transform((ax,y,az),yaw)
                for j,u in enumerate([-3.14,0,3.14]):
                    m.box(u,1.716,.218,2.38,1.985,.124,11,'7a5443')
                    m.box(u,1.716,.29,2.24,1.86,.071,0,'e8e1cd')
                    m.box(u,1.71,.336,2.032,1.682,.04,SOLID,rng.choice(['335c6e','21354c','964840','7a8474']))
                    for p in range(4):
                        a=rng.uniform(-.41,.41)+u
                        b=rng.uniform(1.36,1.92)
                        m.face([(a-.39,b-.29,.367),(a+.37,b-.114,.367),(a+.49,b+.41,.367)],SOLID,rng.choice(['f0a770','f5d4a5','87a79d','476562']))
                    m.box(u+.79,.622,.211,.49,.143,.049,0,'c6d1d1')
                m.clear_xf()
            light(m,ax,y+2.99,az+2.45,10.,1.8)
            light(m,ax,y+2.99,az-2.45,10.,1.84)
            if i%2==0:plant(m,ax+6.,y,az,1.14)
    feature(m,x,y,z+8,0,'《三角形里的风》','把一张纸折起两次，平面就有了自己的方向。这一层的实验展里，每幅画都只用四枚三角形。')
    m.label((x,y+3.07,z+6.27),'北 航 艺 术 馆    /    纸 上 的 风',.31,0,'4c4341')
    y=LEVELS[0]
    for side in [-1,1]:
        for j in range(10):
            for section in range(3):
                xx=x+side*(7.+j*2.41)
                zz=z+(section-1)*32.
                if (j>=6 and section==0) or (side==1 and j>=5 and section==1):continue
                k=(j+section)%3
                shelves(m,xx,y,zz,8,pi/2,k)
                if j%4==0:light(m,xx,y+2.89,zz,11.45,1.81)
                m.box(xx,y+3.414,zz,.101,.099,22.17,LIGHT,'d7edff')
    for off in seq(-42,42,7):
        m.box(x,y+3.687,z+off,6.64,.111,.31,LIGHT,'d3eafd')
        light(m,x,y+2.92,z+off,8.,1.68,'e4eeff')
    m.label((x,y+2.56,z-49.),'密 集 书 库    /    记 忆 的 剖 面',.51,0,'264660',True)
    feature(m,x,y,z-45.,0,'馆藏中的花签','书脊上偶尔出现的蓝点是编目员的小秘密。把它们连起来，会从架间看到一条回乡的航线。')

def sky_court(m,x,y,z):
    # A planted outdoor reading terrace between the two enclosed 6F wings.
    for side in [-1,1]:
        for j in range(5):
            if side==1 and j in (3,4):continue
            zz=z-13.+6.4*j
            xx=x+side*21.1
            m.box(xx,y+.316,zz,2.7,.632,5.48,17,1.,hit=False)
            m.box(xx,y+.645,zz,2.59,.047,5.32,13,'afc382')
            obstacle(m,xx,y+.34,zz,2.62,.687,5.42)
            for n in [-1,0,1]:
                plant(m,xx+.31*n,y+.67,zz+n*1.6,1.20+.1*j)
            m.box(xx-side*1.6,y+.463,zz,.54,.128,5.62,11,'ddb888')
            for q in [-1.,1.]:
                seat(m,xx-side*1.63,y,zz+q,-side*pi/2)
            light(m,xx,y+1.13,zz,4.9,.639,'ffc982')
        for zz in [side*20]:
            for xx in [-11.,0.,11.]:
                table(m,x+xx,y,z+zz,'desk')
        for f in [-1,1]:
            for j in range(5):
                m.box(x+side*(23.71+.47*j),y+.023,z+f*4.3,.23,.029,6.9,11,.89)
        m.box(x,y+.11,z+side*27.,45.8,.24,.24,11,1.)
    for i in range(96):
        a,b=tau*i/96,tau*(i+1)/96
        def point(q,h):return x+13.27*sin(q),y+h,z+13.27*cos(q)
        m.bar(point(a,.41),point(b,.41),.31,.91,11,.89)
        m.bar(point(a,.93),point(b,.93),.47,.092,11,1.)
        obstacle(m,*point((a+b)/2,.41),.89,.93,.254,(a+b)/2)
    feature(m,x,y,z+14.9,0,'天空别院','刚才从一层看到的那片天，现在就在你脚边。傍晚站在这里，等书页上最后一片阳光熄灭。')
    m.label((x,y+1.65,z+13.68),'天 空 别 院',.335,.0,'ffefbe',True)


def decorate_level(m,x,z,k,y):
    # Circulation remains continuous through all four quadrants.
    tone=['ffdfb1','ffe9c5','efe9d6','e1ebef','dbe9fe','ffead5'][k-2]
    color=['608c74','688385','628c9b','518195','455c83','495475'][k-2]
    mode=['quiet','lamp','desk','screen','quiet','lamp'][k-2]
    for edge in [-1,1]:
        if k>=3:
            for a in [-1,1]:
                for r in range(2):
                    xx=x+a*(8.77+r*7.26)
                    zz=z+edge*35.4
                    for b in [-1,1]:
                        shelves(m,xx+b*1.64,y,zz,4,pi/2,(k+r)%3)
                for c in range(4):
                    xx=x+a*(4.46+c*6.15)
                    table(m,xx,y,z+edge*46.09,mode)
                    if c==0:light(m,xx,y+3.,z+edge*46.09,10.,1.93,tone)
                for zz in [34.,40.4]:
                    table(m,x+a*25.73,y,z+edge*zz,mode,pi/2)
                plant(m,x+a*29.71,y,z+edge*48.7,1.35)
                light(m,x+a*23,y+3.7,z+edge*39,13.,2.36,tone)
                light(m,x+a*12,y+3.7,z+edge*34,12.,2.56,tone)
                m.box(x+a*15.68,y+.011,z+edge*42.3,28.4,.015,1.11,SOLID,color)
                for xx in [4.12,9.9,14.23,18.21,22.95,28.11]:
                    m.box(x+a*xx,y+4.16,z+edge*37.,.104,.052,20.81,LIGHT,tone)
            m.box(x,y+3.55,z+edge*31,8.87,.86,.152,11,'a07d61')
            title='特色馆藏阅览室' if k==3 and edge<0 else NAMES[k]
            if k==7:title='航空航天学科阅览室  ·  '+('北' if edge<0 else '南')
            m.label((x,y+3.55,z+edge*30.90),TAGS[k]+'     '+title,.33,pi if edge>0 else 0,'fff5d5',True)
            for a in [-1,1]:
                m.box(x+a*3.23,y+4.22,z+edge*31,.041,.81,.035,METAL,'5c636d')
            light(m,x,y+3.18,z+edge*28.78,12.91,2.31,tone)
        if k<7:
            for zz in [-13.,-6.4,.0,6.4,13.,21.6]:
                table(m,x+edge*29.73,y,z+zz,mode,pi/2)
                if zz in (-13.,0.,13.):
                    light(m,x+edge*28.1,y+3.6,z+zz,12.,2.19,tone)
            for zz in [-12.,0.,14.]:
                m.box(x+edge*29.77,y+4.11,z+zz,.13,.106,11.76,LIGHT,tone)
                m.box(x+edge*24.01,y+4.11,z+zz,.121,.106,11.76,LIGHT,tone)
                m.box(x+edge*27.55,y+.009,z+zz,.54,.012,10.89,SOLID,color)
        if 3<=k<=6:
            for zz in [-8.1,-2.3,3.51,10.2]:
                if edge>0 and zz>6.:continue
                shelves(m,x+edge*23.32,y,z+zz,1,pi/2,(k+1)%3)
    if k==3:
        m.label((x-22.43,y+2.82,z-1.3),'北 航 学 者 文 库',.343,pi/2,'f4ce8f',True)
        feature(m,x-21.53,y,z-1.52,pi/2,'学者文库','作者曾坐在你旁边的位置。学者文库收集了北航院士、教师及校友们的著作。')
        for j in range(4):
            xx=x+(-1 if j%2 else 1)*3.7
            zz=z-(32.+j*2.46)
            decorate(m,'cabinet',xx,y,zz,pi/2)
            obstacle(m,xx,y+.59,zz,.826,1.21,1.2)
            feature(m,xx,y,zz,0,'书架的起点','旧刊里，飞行员还叫作飞行家。这里用几代教科书和期刊，讲述飞行从想象成为日常的过程。')
    if k==7:
        feature(m,x,y,z-34.,0,'第六层的窗','两侧阅览室里的航空航天书刊从学科发展史一直排到前沿研究。抬头可以看见沙河主楼。')
    if k==5:
        feature(m,x+28.,y,z+13.1,0,'云端借阅','研讨小组把最后一幅概念图留在了这里。图上的箭头指向夕阳下的航空展坪。')
def fitout(m):
    x,z=X0,Z0
    interior_walls(m,x,z)
    base=shell()
    for k,y in enumerate(LEVELS):
        plate=base
        if k>0:plate=plate.difference(wells())
        if k>=3:
            radius=15.9 if k==3 else (13.26 if k==7 else 14.45)
            plate=plate.difference(circle(x,z,radius))
            if k==3:plate=plate.difference(rect_copy(0,-FORUM_END/2,FORUM_LIP*2,FORUM_END))
            if k==4:plate=overhang(m,x,z,radius,y,plate)
            if k!=7:circular_hall(m,x,z,y,radius,k-2)
        floor_slab(m,plate,y,11 if k==7 else (-21 if k in [4,5,6] else -18),['b9c3c1','e8dfd0','c3c0b8','d0c8ba','a1aaa8','8596a1','8e958a','ead6be'][k],.43 if k>2 else .28)
        if k>=2:decorate_level(m,x,z,k,y)
    forum(m,x,z)
    shafts(m)
    m.extras['step_ramps']=m.extras.pop('forum_steps')+m.ramps[:m.extras.pop('forum_index')]+m.ramps[m.extras.pop('forum_skip'):]
    lifts(m)
    galleries(m,x,z)
    sky_court(m,x,LEVELS[7],z)
    roof=rect_copy(0,0,68.91,103.).difference(rect_copy(0,.0,46.5,54.))
    floor_slab(m,roof,31.53,8,1.,.344)
    m.hit(x,26.27,z,25.02,.13,25.02)
if __name__=='__main__':
    kit()

