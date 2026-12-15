"""Campus interiors. Each envelope uses its own local coordinate frame and
floor recipe. A compressed record per story is loaded only near that floor.
The outdoor crowd retains coarse footprints, the player uses hollow shells.
"""
from mesh import *
from reading import obstacle,seat,light,decorate,staircase,shelves,plant,lift_face,table,feature
from architecture import Face,faces
from shapely.ops import unary_union
from transport import Model
from types import SimpleNamespace
import io

TITLES={
'class':['共享课堂','理学教室','小组讨论','智慧教室','工科课堂'],
'office':['公共服务厅','教研室','专题资料室','设计研讨','学术办公室','校友交流','视觉工作室','课题组','师生沙龙','城市眺望'],
'lab':['实验陈列','电子测量台','工程实训','交互设计课','学生工坊'],
'studio':['创作空间','创客自习','项目工作室'],
'forum':['公共报告厅','交流室','分享会','社团活动'],
'dorm':['楼下客厅','阅读与宿舍','住区自习','四人间','公共厨房','学习小组','休闲室','晚风寝室','空中客厅','晴空寝室'],
'canteen':['风味档口','家常菜','窗边餐厅'],
'post':['寄取服务'],
'tunnel':['气流展品','空气动力讲堂'],
'design':['研究展览','小型报告厅','设计工作室','工程研讨','学生工作站','数理空间','阅读分享','研修工坊','灵感空间'],
'hotel':['接待大堂','休息室','客房','写作间','花园客房','活动沙龙','西山客房','观景客房'],
'clinic':['导诊与候诊','健康阅览','休息室'],
'site':['建设影像','建筑与光','城市设计','几何空间','材料工坊','结构展览','空中画廊','廊下风景','构想工坊','未来沙河'],
'pool':['室内泳池','看台与热身区'],'track':['室内跑道']}
PALETTES=[
('36586b','dfe6e7','d7cebe','dee5e7','ffe1af'),
('635142','e8ddce','c7c6b2','e2e3e0','f8cb90'),
('345554','d4dfdc','9eafac','d6e2e1','e7f6f1'),
('844333','edd9c8','ded4c7','f7f4e8','ffedbb'),
('324b62','d9e1eb','9ca9b2','eef0eb','deecfe'),
('405756','dcded8','d7ceb8','e7e3db','ffe2b5')]

def world(r,x,y,z,yaw=None):
    X0,Y0,Z0,a=r['pose']
    u=add((X0,Y0,Z0),yrot(a,(x,y,z)))
    return [*u,*([yaw+a] if yaw is not None else [])]
def local(r,x,z):
    cx,_,cz,a=r['pose']
    return xz(yrot(-a,(x-cx,0.,z-cz)))
def setup(r):
    cx,cz,w,d=r['fit']
    orient=0 if w>=d else pi/2
    x,z,a=r['entry']
    dx,dz=xz(yrot(-orient,(x-cx,0.,z-cz)))
    W=max(w,d);D=min(w,d)
    if (abs(dx)>W*.5-.05 and dx>0.) or (abs(dz)>D*.5-.05 and dz<0.):orient+=pi
    y=r['base']+.128
    r['pose']=[cx,y,cz,orient]
    r['size']=[W,D]
    r['portal']=list(local(r,x,z))
    r['front']=(a-orient)%(tau)
    r['roof']=r['base']+r['count']*r['step']+.02
    r['lift_local']=[W*.5-2.943,0.,0.]
    if r['style']=='upper':
        # Lift just inside the public passage underneath the elevated wings.
        r['foyer']=[cx+3.96,.103,cz+3.04,pi/2]
    r['lift']=[r['name'],orient-pi*.5,[]]
    if r.get('foyer'):
        r['lift'][2].append([r['foyer'][0],.19,r['foyer'][2], 'G','架空层入口'])
    r['first']=len(r['lift'][2])
    for k in range(r['count']):
        titles=TITLES[r['use']]
        r['lift'][2].append(world(r,W*.5-2.94,k*r['step']+.096,0.)+[str(k+1)+'F',titles[k%len(titles)]])
    # Rooftop stop at the cutback end, away from the central plant enclosure.
    r['lift'][2].append(world(r,W*.5-2.94,r['roof']-y+.082,.0)+['R','天台 · 城市眺望'])
    r['stairs']=None
    if r['count']>=2 and D>=9.7:
        length=min(2.14*r['step'],W-8.03)
        width=1.79 if D<12 else 1.94
        # Leave through corridors and an unobstructed approach to the door.
        left= -W/2+2.456
        far_z=-D/2+.86
        r['stairs']=[left+length*.5,far_z+width,length,width]
    return r

def shell(m,r):
    # This skin is always present, also when the inhabitant is on a glider.
    x,z,w,d=r['box'];top=r['roof']
    X,Z,W,D=r['fit']
    height=top-r['base']
    for k,f in enumerate(faces(m,X,Z,W,D)):
        if k==r['side'] and r['style']!='upper':
            v=dot(sub((r['entry'][0],0,r['entry'][1]),f.at(0,0,0)),f.r)
            f.gap=(v,r['clear'],r['base']+r['height'])
        for wx,wz,side,story,sill,head,wide in r['windows']:
            if side!=k:continue
            u=dot(sub((wx,0.,wz),f.at(0,0,0)),f.r)
            f.holes.append((u,sill,wide,head))
            sash=Face(m,wx,wz,f.yaw,wide)
            deep=.91 if r['style'] in ('old','lab') and abs(u)<2.54 else .39
            tone='995f3f' if r['style'] in ('old','academy','new') else '384b51'
            for s in [-1.,1.]:
                j=s*(wide*.5+.037)
                sash.box(j,(head+sill)*.5,(deep-.72)*.5,.114,head-sill+.14,deep+.72,METAL,tone)
                sash.box(j,(head+sill)*.5,deep+.021,.142,head-sill+.22,.046,METAL,'e4d6bb')
                sash.box(j,sill+.22,deep+.053,.05,.363,.033,PAINT,'e5a237')
                sash.box(j,sill+.22,-.736,.05,.363,.033,PAINT,'efae48')
            sash.box(0,sill-.069,(deep-.755)*.5,wide+.32,.144,deep+.755,11,'c18e5d')
            sash.box(0,head+.059,(deep-.72)*.5,wide+.28,.142,deep+.72,METAL,tone)
            # A raised transom, with a slim edge visible from both sides.
            sash.box(0,head+.112,deep+.112,wide+.34,.117,.24,METAL,'63797d')
            sash.box(0,sill-.031,deep+.024,wide*.71,.038,.044,METAL,'ebbf7b')
            m.extras.setdefault('window_bays',[]).append([wx,round(sill-.849,4),wz,f.yaw,sill,head,wide,r['id'],story])
        for u,v,span,h in f.parts(0.,r['base']+height*.5,f.L+.013,height):
            obstacle(m,*f.at(u,v,-.22),span,h,.46,f.yaw)
    # In a group of interlocking wings some facade segments fall outside
    # the room rectangle. Only the exposed skin blocks movement. Filling
    # the whole overlap with a box used to catch players in open pockets.
    if w-W>.05 or d-D>.05:
        covered=unary_union([rect(X,Z,W,D).buffer(.021)]+[
            rect(*q['box']).buffer(.018) for q in m.extras['houses']
            if q['id']!=r['id'] and q['base']<=r['base']+.11 and q['roof']>=top-.01])
        for f in faces(m,x,z,w,d):
            path=LineString([xz(f.at(t,0.,0.)) for t in [-f.L*.5,f.L*.5]])
            for part in shp.get_parts(path.difference(covered)):
                if part.length<.035:continue
                mid=part.interpolate(.5,normalized=True)
                c=-.39 if r['style']=='frame' else -.16
                obstacle(m,mid.x+c*f.n[0],top-height*.5,mid.y+c*f.n[2],part.length+.025,height,.49 if r['style']=='frame' else .327,f.yaw)
    # The existing raised lobby is an underpass; keep its footpath open.
    if 'foyer' in r:
        a,b,c,_=r['foyer']
        zstep=c-2.02
        lift_face(m,a,.106,zstep,0.,floor='G')
        obstacle(m,a,1.927,zstep-.29,3.87,3.67,1.16)
        m.label((a,4.283,zstep+.13),r['name'],.41,0.,'f1d5ab',True)
    # Rooftop, perimeter and existing plant boxes.
    obstacle(m,x,top-.14,z,w+.19,.28,d+.19)
    ex,ey,ez,yaw=world(r,r['size'][0]*.5-1.25,top-r['pose'][1],0.,-pi/2)
    lift_face(m,ex,top+.02,ez,yaw,floor='R')
    obstacle(m,*add((ex,top+1.88,ez),yrot(yaw,(0.,0.,-.37))),3.87,3.71,1.022,yaw)
    if r['style']!='frame':
        for f in faces(m,x,z,w-.2,d-.2):obstacle(m,*f.at(0.,top+.341,.0),f.L,.706,.211,f.yaw)
        if r['style']!='upper' and r['id'] not in [5,6,7]:
            obstacle(m,x+w*.12,top+1.14,z,min(w*.34,13.)+.12,2.28,min(d*.35,8.)+.12)
    # Optional close-up room signs are part of the streamed fit-out.

class Floor:
    def __init__(self,r,k):
        self.r=r;self.k=k
        self.m=m=Model()
        self.use=r['use']
        self.width,self.depth=r['size']
        self.X=self.width*.5
        self.Z=self.depth*.5
        self.door_x,self.door_z=r['portal']
        self.fh=r['step']
        self.h=self.fh-.253
        self.first=k==0
        self.last=k+1==r['count']
        self.y=k*r['step']
        self.theme=(r['id']*5+k//2+int(self.use in ['lab','studio']))%len(PALETTES)
        self.dark,self.pale,self.ground,self.wall,self.warm=PALETTES[self.theme]
        self.room_title=r['lift'][2][k+r['first']][4]
        self.rng=random.Random(591+r['id']*954+k*11)
        self.stair=None
        self.east_west=abs(self.door_x)>self.X-.125
        self.voids=[]
        self.include=self.use=='pool' and self.first

    def foundation(self):
        m=self.m
        r=self.r
        W,D=self.width,self.depth
        slab=rect(0.,0.,W-.32,D-.32)
        if r['stairs']:
            x,z,L,B=r['stairs']
            self.stair=rect(x,z,L+.18,B*2+.08)
        def holes(p):
            if self.stair is not None:p=p.difference(self.stair)
            return p
        base=slab if self.first else holes(slab)
        ceiling=slab if self.last else holes(slab)
        if self.include:
            self.basin=rect(-3.,1.,25.,12.5)
            base=base.difference(self.basin)
        soft=self.use in ['hotel','office','dorm','studio','design','forum'] and not self.first
        m.flat(base,.001,-21 if soft else -18,self.ground if soft else 'c8c2b8')
        m.flat(ceiling,self.h,-19,'eee9db',reverse=True)
        if not self.first:
            for g in poly_iter(base):
                for face in shp.constrained_delaunay_triangles(g).geoms:
                    v=list(face.exterior.coords)[:3]
                    if not face.exterior.is_ccw:v.reverse()
                    m.extras.setdefault('slabs',[]).append([.0,*[round(vv,4) for pt in v for vv in pt]])
        elif r['style']=='upper':
            obstacle(m,0.,-.139,0.,W,.28,D)
        # Real culling through the back of the exterior glass. Add interior
        # sills, blind mullions, wall panels, ceiling coves and radiators.
        for k,f in enumerate(faces(m,0.,0.,W-.72,D-.72)):
            if self.first and r['style']!='upper' and abs(cos(f.yaw-r['front'])-1.)<.015:
                v=dot(sub((self.door_x,0.,self.door_z),f.at(0,0,0)),f.r)
                f.gap=(v,r['clear']+.01,r['height']+.12)
            for wx,wz,side,story,sill,head,wide in r['windows']:
                if story!=self.k or cos(side*pi/2-f.yaw-r['pose'][3])<.999:continue
                xx,zz=local(r,wx,wz)
                u=dot(sub((xx,0.,zz),f.at(0,0,0)),f.r)
                f.holes.append((u,.772,wide+.13,head-r['pose'][1]-self.y+.078))
            f.box(0.,.393,-.062,f.L,.786,.13,16,self.wall)
            f.box(0.,.789,-.102,f.L,.067,.29,11,'d9bb94')
            f.box(0.,.08,-.152,f.L,.159,.062,METAL,self.dark)
            f.box(0.,self.h-.344,-.063,f.L,.705,.135,-19,self.wall)
            f.box(0.,self.h-.707,-.129,f.L,.091,.129,16,'e8e8df')
            for u in seq(-f.L*.5+.09,f.L*.5-.09,2.68):
                f.box(u,self.h*.5,.028,.119,self.h,.17,METAL,'667075')
            # No false view through a shared party wall.
            X,Y,Z=world(r,*f.at(0.,0.,0.))
            x0,z0,w,d=r['box']
            if abs(X-x0)<w*.5-.46 and abs(Z-z0)<d*.5-.46:
                f.box(0,self.h*.5,-.09,f.L,self.h,.116,16,self.pale)
        if r['stairs']:self.stairwell()
        xe=self.X-1.25
        lift_face(m,xe,0.,0.,-pi/2,floor=str(self.k+1)+'F')
        obstacle(m,xe+.27,1.553,.0,1.286,3.11,3.878)
        mat_x=min(3.7,self.X*.38)
        m.box(xe-1.638,.011,0.,2.38,.015,3.12,-21,'527677')
        light(m,xe-1.2,self.h-.35,.0,7.,1.41,'ffe5c4')
        for s in [-1,1]:
            m.box(xe-1.573,self.h-.095,s*1.31,2.08,.082,.113,LIGHT,'ffeed5')
        # The indoor directory is above eye level in every lobby.
        y=min(self.h-.286,2.81)
        for a in [-1,1]:
            m.label((xe-3.91+a*.063,y,.0),str(self.k+1)+'F   /   '+self.room_title,.211,a*pi/2,'f7e5bb',True)
        m.box(xe-3.91,y,.0,.101,.463,3.745,METAL,self.dark)
        for s in [-1,1]:m.box(xe-3.91,(self.h+y+.209)/2,s*1.313,.025,max(.04,self.h-y-.206),.025,METAL,'677577')
        for g in seq(-self.X+2.8,self.X-4.396,5.45):
            m.box(g,self.h-.068,.0,2.36,.116,.418,16,'b1b9b7')
            m.box(g,self.h-.135,.0,2.235,.025,.309,LIGHT,'fff3cf')
            light(m,g,min(self.h-.26,3.67),.0,8.6,1.63,'ffdfb8')
        # Continuous colour band makes the path to the lift legible.
        if self.include:
            from swim_hall import furnish
            furnish(m,self.h)
        else:m.box(-1.64,.013,.0,W-5.11,.018,.21,16,self.dark)
        for q in seq(-self.X+2.23,self.X-4.7,4.82):
            if self.include and -16.<q<10.:continue
            for s in [-1,1]:m.box(q,.024,.074*s,.191,.012,.042,PAINT,'d8cfad',.78*s)
        if self.first and r['style']!='upper':
            a=r['front']
            inward=mul((sin(a),0.,cos(a)),-1.)
            p=(self.door_x,0.,self.door_z)
            m.box(*add(p,add(mul(inward,1.847),(0,.009,0))),r['clear']+.29,.013,2.42,-21,'3b5760',a)
            m.label(add(p,add(mul(inward,.94),(0,r['height']-.23,0))),'出 口   /   EXIT',.174,a+pi,'adebd7',True)
            light(m,*add(p,add(mul(inward,2.11),(0,2.81,0))),6.41,1.81)
        if self.use=='track':
            for s in [-1,1]:
                m.box(.0,.006,1.34*s,W-1.,.008,1.47,16,'a05d50')
                m.box(.0,.012,1.88*s,W-1.,.014,.074,16,'ebddce')

    def stairwell(self):
        r=self.r;m=self.m
        x,z,L,B=r['stairs']
        for s in [-1,1]:
            m.box(x,-.149,z+s*B,L,.302,.121,16,'c7c8be')
            m.box(x,.43,z+s*B,L,.86,.081,16,self.pale)
            m.box(x,.899,z+s*B,L+.13,.079,.13,11,'c2935d')
            obstacle(m,x,.43,z+s*B,L,.914,.092)
        if not self.last:
            sign=1 if self.k%2==0 else -1
            staircase(m,x,z-B*.5*sign,.0,self.fh,L,B-.034,-sign*pi/2.,False)
            for s in [-1,1]:
                u=x+s*(L/2+.741)
                if self.Z>6.04:
                    m.box(u,1.05,z-B+.017,.836,2.08,.179,11,'bba583')
                    m.label((u,1.731,z-B+.141),str(self.k+1)+'F',.304,0.,'fdf5de',True)
                    m.label((u,1.218,z-B+.14),'楼 梯',.219,0.,'fdf5de',True)
            light(m,x,self.fh*.91,z,8.1,1.94,'ffe2af')
        else:
            # Last storey needs a guard over the unused half-flight.
            side=1 if self.k%2==0 else -1
            m.box(x,.432,z-side*B*.5,L,.863,B,16,self.pale)
            m.box(x,.881,z-side*B*.5,L,.058,B,11,'c5b598')
            obstacle(m,x,.44,z-side*B*.5,L,.894,B)
        if not self.first:
            m.box(x,-.14,z,.0+L,.28,.064,16,self.pale)


    def prop(self,id_,x,z,yaw=0.,w=0.,d=0.,h=1.,y=0.,s=1.,radius=42):
        m=self.m
        decorate(m,id_,x,y,z,yaw,s,radius)
        if w and d:obstacle(m,x,y+h*.5,z,w,h,d,yaw)
    def sofa(self,x,z,yaw):
        self.prop('study_sofa',x,z,yaw,2.3,.76,.714)
        for u in [-.609,.609]:seat(self.m,*add((x,.008,z),yrot(yaw,(u,0,.082))),yaw)
    def classroom(self,x,z,width,depth,sign,category):
        m=self.m
        a=0. if sign<0 else pi
        if category in ['class','forum','track']:
            if width>5.:self.prop('board',x,z+sign*(depth/2-.24),a,4.89,.19,2.49)
            if width>4.76 and depth>4.86:self.prop('lectern',x-width*.273,z+sign*(depth/2-1.39),a,1.47,.85,1.021)
            cols=max(1,int((width-1.39)//2.43))
            rows=max(1,int((depth-1.78)//1.74))
            for j in range(rows):
                zz=z+sign*(depth/2-2.15-j*1.74)
                if not -depth*.5+.9<=zz-z<=depth*.5-.9:continue
                for i in range(cols):
                    xx=x+(i-(cols-1)*.5)*2.43
                    if abs(xx-x)<.82 and cols>2:continue
                    self.prop('lesson',xx,zz,a+pi,1.62,.61,.82)
                    from reading import chair_contact
                    for dx in [-.404,.404]:
                        seat(m,xx+dx,0.,zz-sign*.563,a+pi)
                        chair_contact(m,xx+dx,0.,zz-sign*.563,a+pi)
        elif category in ['dorm','hotel','clinic']:
            single=category=='hotel'
            clinic=category=='clinic'
            if single:self.prop('room_bed',x,z+sign*(depth*.5-1.23),a,1.55,2.09,.61)
            for side in [-1,1]:
                xx=x+(width*.5-.87)*side
                if not single:
                    self.prop('daybed' if clinic else 'loft_bed',xx,z+sign*(depth*.5-1.304),a,1.11,2.19,.59 if clinic else 2.12)
                    if width>5. and depth>5.13 and category=='dorm':
                        self.prop('loft_bed',xx,z-sign*(depth*.5-1.45),a+pi,1.09,2.1,2.13)
                    elif depth>5. and width>6.13:shelves(m,xx,0.,z-sign*(depth*.5-1.51),1,side*pi/2,self.k%3)
                else:
                    plant(m,xx,0.,z+sign*(depth*.5-.79),.94)
                    if depth>4.6:self.sofa(xx,z-sign*.71,-side*pi*.5)
            if depth>6.6 and width>6.61:table(m,x,0.,z+.302*sign,'desk',pi/2)
        elif category in ['lab','tunnel','design']:
            if category=='tunnel' and width>5.88:
                self.prop('turbine',x,z+sign*(depth*.5-1.73),a,4.92,1.7,2.)
                if depth<5.:return
            else:
                for j in [-1,1] if width>6.4 else [0]:
                    self.prop('electronics',x+j*1.633,z+sign*(depth*.5-1.09),a,2.7,1.22,1.59)
            for j in range(int((depth-2.3)//3.65)):
                zz=z+sign*(depth*.5-4.19-j*3.65)
                for dx in ([-1.,1.] if width>10.4 else [.0]):
                    table(m,x+dx*2.52,0.,zz,'screen' if self.k%2==0 else 'lamp')
        elif category in ['post','canteen']:
            for j in [-1.,1.] if width>6.98 else [0.]:
                if category=='canteen':self.prop('food_bar',x+j*1.63,z+sign*(depth*.5-.852),a,3.,1.021,1.99)
                else:self.prop('parcels',x+j*1.531,z+sign*(depth*.5-.731),a,2.53,.77,2.1)
            for j in range(int((depth-1.16)//3.28)):
                zz=z+sign*(depth*.5-3.3-j*3.28)
                for q in [-1.,1.] if width>6.7 else [0.]:
                    xx=x+q*1.51
                    if category=='canteen':
                        self.prop('lunch',xx,zz,0.,1.92,1.062,.768)
                        for v in [-1,1]:
                            obstacle(m,xx,.251,zz+.86*v,1.827,.509,.388)
                            for u in [-1,1]:seat(m,xx+u*.427,.023,zz+v*.86,pi if v>0 else 0.)
                    else:self.prop('parcels',xx,zz,0.,2.56,.781,2.)
        elif category in ['site','gallery','pool']:
            self.prop('cabinet',x,z,0.,1.211,.802,1.22)
            for dx in [-1,1]:
                plant(m,x+dx*width*.331,0.,z+sign*(depth*.5-.76),1.39)
            m.box(x,1.801,z+sign*(depth*.5-.203),width*.579,1.74,.097,11,'cea35a')
            m.box(x,1.8,z+sign*(depth*.5-.261),width*.579-.184,1.591,.036,PAINT,self.dark)
            for j in range(10):
                xx=x+(j-4.5)*width*.047
                ht=.61+.53*sin(j*1.03+self.k)
                m.box(xx,1.16+ht/2,z+sign*(depth*.5-.307),width*.036,ht,.052,METAL,'c7cfae')
                m.box(xx,1.208+ht,z+sign*(depth*.5-.33),width*.029,.042,.042,LIGHT,'fcd288')
        elif category=='lounge':
            self.sofa(x,z+sign*(depth*.5-1.02),a)
            plant(m,x+width*.346,0.,z+sign*(depth*.5-.721),1.36)
            if depth>4.6:
                self.prop('reception',x,z-sign*(depth*.5-1.034),a,2.31,.79,1.066)
            if depth>6.7:
                for s in [-1,1]:self.sofa(x+s*(width*.5-.821),z,-s*pi/2)
        else:
            bins=max(1,int((width-.688)//2.76))
            shelves(m,x,0.,z+sign*(depth*.5-.72),bins,a,self.k%3)
            for j in range(int((depth-.5)//3.8)):
                zz=z+sign*(depth*.5-3.02-j*3.8)
                opts=['quiet','desk','lamp','screen']
                for dx in ([-1.,1.] if width>10.04 else [.0]):
                    table(m,x+dx*2.57,0.,zz,opts[(j+self.k+self.r['id'])%4])
            if depth<4.31 and width>3.39:
                self.sofa(x,z-.48*sign,a)
        if width>6.9 and depth>3.:plant(m,x-width*.412,0.,z+.284*sign,.845)
    def partition(self,x,z,width,depth,sign,index,category):
        m=self.m
        a=0. if sign<0 else pi
        door=min(2.237,width*.68)
        wall=16
        if category in ['lounge','canteen','gallery','post','site','pool']:return
        edge=z-depth*.5*sign
        for u in [-1,1]:
            xx=x+u*(width+door)*.25
            w=(width-door)*.5
            m.box(xx,self.h/2,edge,w,self.h,.142,wall,self.pale)
            m.box(xx,.281,edge,w,.562,.176,11,'d6b489')
            m.box(xx,1.133,edge,w,.073,.191,METAL,self.dark)
            m.box(x+u*(door+.042)*.5,1.235,edge,.112,2.473,.226,METAL,self.dark)
            obstacle(m,xx,self.h*.5,edge,w,self.h,.19)
            if u<0 or index<1:
                xx=x+u*width*.5
                m.box(xx,self.h/2,z,.13,self.h,depth,wall,self.wall)
                m.box(xx,.146,z,.188,.282,depth,11,'d4b797')
                obstacle(m,xx,self.h/2,z,.148,self.h,depth)
        m.box(x,self.h*.5+1.21,edge,door+.13,self.h-2.417,.181,16,self.pale)
        m.box(x,2.414,edge,door+.147,.092,.23,METAL,self.dark)
        m.box(x,2.679,edge,1.39,.435,.261,METAL,self.dark)
        text=str(self.k+1)+str(index+1+(10 if sign>0 else 0)).zfill(2)
        m.label((x,2.681,edge-.147*sign),text,.234,a,'f4e0bf',True)
        m.box(x,2.372,edge,door*.83,.024,.145,LIGHT,'ffe4bd')

    def bays(self):
        W,D=self.width,self.depth
        m=self.m
        # An axial corridor reaches the elevator. The entire entrance aisle
        # and both ends of each stair landing remain free of obstructions.
        if self.use=='track':
            for g in seq(-self.X+4,self.X-6,14.2):
                m.label((g,1.81,-self.Z+.59),'跑 道    /    '+str(int(g+self.X))+' m',.291,0.,'e4dfaf',True)
            return
        for sign in [-1,1]:
            usable=self.Z-2.369
            front=1.917
            if usable<2.97:
                for x in seq(-self.X+5.,self.X-7.,8.6):
                    if x<self.X-5.1 and (self.east_west or abs(self.door_x-x)>4.11):self.sofa(x,sign*(self.Z-.99),0. if sign<0 else pi)
                continue
            spans=[(-self.X+.691,self.X-4.18)]
            def exclude(start,end):
                return [(x,y) for a,b in spans for x,y in [(a,min(b,start)),(max(end,a),b)] if y-x>3.86]
            if sign<0 and self.stair is not None:spans=exclude(self.stair.bounds[0]-2.33,self.stair.bounds[2]+2.47)
            if self.first and not self.east_west and sign>0:spans=exclude(self.door_x-2.42,self.door_x+2.42)
            if self.first and self.east_west and abs(self.door_z)>1.:spans=exclude(-self.X,-self.X+4.67)
            if self.include:spans=exclude(-17.23,11.01)
            index=0
            for aa,bb in spans:
                n=max(1,round((bb-aa)/(8.74 if self.use!='dorm' else 6.36)))
                length=(bb-aa)/n
                for i in range(n):
                    x=aa+length*(i+.5)
                    z=(front+usable*.5)*sign
                    category=self.use
                    if category=='dorm':
                        if self.first and (i%2==0 or n==1):category='lounge'
                        elif self.k in (2,5,8) and i%3==1:category='studio'
                        elif self.k==4 and i%2==0:category='canteen'
                    if category=='hotel' and self.k<2:category='lounge' if not self.k else 'studio'
                    if category=='clinic' and self.k<2:category='lounge' if not self.k else 'office'
                    if category=='office' and self.first:category='lounge' if i%2 else 'gallery'
                    if category in ['design','lab'] and self.k%3==1 and i%2:category='class'
                    if category=='class' and self.k in (2,3) and i%2:category='office'
                    if length<5.17 and category in ('class','dorm','lab','tunnel'):category='lounge'
                    self.partition(x,z,length,usable,sign,i,category)
                    self.classroom(x,z,length,usable,sign,category)
                    for pos in seq(-usable*.28,usable*.28,max(4.1,usable*.48)):
                        m.box(x,self.h-.119,z+pos,min(length*.68,5.04),.099,.237,LIGHT,self.warm)
                    light(m,x,min(self.h-.32,3.73),z,max(7.,usable*.87),1.86,self.warm)
                    index+=1
        if self.Z>5.4:
            for s in [-1,1]:plant(m,self.X-1.22,0.,2.94*s,1.31)
        # One interactive exhibit per story and a desk with a local activity.
        q=self.X-5.026
        height=min(self.h-.701,2.64)
        m.box(q,1.103,1.39,.48,2.17,.189,METAL,self.dark)
        m.box(q,1.524,1.278,.35,.491,.055,-22,'9bafb9')
        m.box(q,.416,1.279,.164,.583,.062,11,'e9cd94')
        m.box(q,1.106,1.279,.231,.036,.053,LIGHT,'fcd594')
        m.label((q,1.99,1.284),'E',.18,pi,'f9dda0',True)
        obstacle(m,q,1.03,1.39,.5,2.,.194)
        m.extras['point']=[q,.031,1.,self.room_title]
    def build(self):
        self.foundation()
        self.bays()
        return self.m


def dump_record(m,file):
    buf=io.BytesIO()
    soup=m.extras.get('slabs',[])
    raw=dict(ramps=m.ramps,hit=m.colliders+m.extras.pop('indoor_hits',[]),signs=m.signs,**m.extras)
    stats=json.dumps(raw,ensure_ascii=False,separators=(',',':'),default=float).encode('utf8')
    buf.write(struct.pack('<I',len(stats)))
    buf.write(stats)
    buf.write(struct.pack('<I',len(m.groups)))
    for (kind,limit,cx,cz),group in m.groups.items():
        buf.write(struct.pack('<I',kind))
        group.dump(buf)
    binary=buf.getvalue()
    data=zlib.compress(binary,3)
    pos=file.tell()
    file.write(data)
    return [pos,len(data),len(binary)]

def build(m):
    root=Path('game/world/wings.bin')
    temp=root.with_suffix('.bin.part')
    nc=0
    with temp.open('wb') as file:
        file.write(b'WW04')
        for r in m.extras['houses']:
            setup(r)
            shell(m,r)
            r['streams']=[]
            for k in range(r['count']):
                floor=Floor(r,k)
                interior=floor.build()
                r['streams'].append(dump_record(interior,file))
                nc+=1
    publish(temp,root)
    print(nc,'stories',len(m.extras['houses']),'building parts. Streamed indoor geometry',round(root.stat().st_size/2**20,1),'MiB')

if __name__=='__main__':
    import openings
    m=Mesh()
    m.extras['houses']=openings.prepare()
    build(m)
    Path('.cache/wingfit.json').write_text(json.dumps(m.extras['houses'],ensure_ascii=False),encoding='utf8')

