"""Building census and entrance planning. Authored elevations are kept intact
above the ground floor. Doors are actual holes in their mesh and collision.
This is game space; small sub-wings and their uses are fictional.
"""
from mesh import *
from shapely import STRtree
from shapely.affinity import rotate
import itertools

class Measure(Mesh):
    def __init__(self):
        super().__init__()
        self.extras['_approach']=[]
        self.blocks=[]
    def face(self,*a,**kw):pass
    def label(self,*a,**kw):pass

def name_for(x,z,label,style):
    alt={
    (128,-135):'主楼 A 区 · 东翼',(-227,-46):'主楼 F 区 · 北翼',(-135,-46):'主楼 D 区 · 北翼',
    (58,187):'教学区 · 共享报告厅',(146,191):'教学区 · 创意教室',(146,258):'教学区 · 自习中心',(102,291):'教学区 · 社团教室',
    (-72,275):'基础实验中心',(-226,349):'工程实践 · 北工坊',(-205,397):'工程实践 · 南工坊',(-319,353):'工程实践 · 模型工坊',
    (478,-149):'东区食堂 · 长廊',(455,-305):'东区生活服务站',
    (-205,-352):'沙河唯实 · 东楼',(-129,-392):'北区 · 观景室',(-103,-349):'北区 · 研习室',(-116,-306):'北区 · 活动室',
    (-412,209):'西部组团 · 交流中心',(-194,-122):'风洞实验室 · 东厅',(-231,-146):'风洞实验室 · 西廊',
    (-164,-146):'风洞实验室 · 东廊',(-197,-159):'风洞实验室 · 北厅'}
    if label:return ('西部组团 · ' if style=='west' else '')+label
    if style=='old':
        k=(2 if x<339 else 1) if z>-62 else (3 if x<339 else 4)
        center={1:(379,-12),2:(285,-11),3:(277,-128),4:(384,-137)}[k]
        side=('南翼' if z>center[1] else '北翼') if abs(z-center[1])>18 else ('东翼' if x>center[0] else '西翼')
        return f'学生 {k} 公寓 · '+side
    if style=='new':
        if z>-180:k=10
        elif z<-305:k=5 if x<-409 else 6
        else:k=7 if x<-409 else 8
        return f'学生 {k} 公寓 · '+('西翼' if x<-407 else '东翼')
    return alt.get((round(x),round(z)),'校园共享空间')
def category(title,style):
    if '公寓' in title:return 'dorm'
    if '食堂' in title:return 'canteen'
    if '快递' in title:return 'post'
    if '风洞' in title:return 'tunnel'
    if '门诊' in title:return 'clinic'
    if '游泳' in title:return 'pool'
    if '跑廊' in title:return 'track'
    if '唯实' in title:return 'hotel'
    if '实验' in title or '工坊' in title or style=='lab':return 'lab'
    if style=='west':return 'design'
    if style=='academy':return 'class'
    if style=='frame':return 'site'
    if style=='salon' or style=='glass':return 'forum'
    if style in ('main','upper'):return 'office'
    return 'studio'

def register(m,x,z,w,d,n,step,style,label='',side=0,base=0.):
    """Called immediately following the whole-building navigation footprint."""
    if hasattr(m,"blocks"):
        title=name_for(x,z,label,style)
        entry=dict(id=len(m.blocks),name=title,style=style,use=category(title,style),box=[x,z,w,d],count=n,step=round(step,5),base=base,side=side)
        m.blocks.append(entry)
        return None
    if not hasattr(m,'plans'):return None
    registry=m.extras.setdefault('houses',[])
    row=m.plans[len(registry)]
    assert row['box']==[x,z,w,d],(row['box'],[x,z,w,d])
    row['collider']=len(m.colliders)-1
    registry.append(row)
    if style!='upper':
        g=row['entry']
        a=g[2]
        m.extras['_approach'].append([g[0]+sin(a)*2.4,g[1]+cos(a)*2.4,7.6,7.6])
    for wx,wz,side,story,*_ in row.get('windows',[]):
        if story==0:m.extras['_approach'].append([wx,wz,6.1,6.1])
    return row

def side_xy(b,k,u=0.,v=0.):
    x,z,w,d=b
    a=k*pi/2
    t=(w if k%2 else d)*.5+v
    return (round(x+cos(a)*u+sin(a)*t,5),round(z+cos(a)*t-sin(a)*u,5))

def carve(b,polys):
    """Largest axis-aligned inscribed rectangle after neighbouring intrusions.
    Small jamb seams, where two footprints meet exactly, don't crop a room."""
    base=rect(*b)
    xmin,zmin,xmax,zmax=base.bounds
    overlap=[g.intersection(base) for g in polys if g.intersects(base) and g.intersection(base).area>.20]
    if not overlap:return b
    choices=[(xmin,zmin,xmax,zmax)]
    for poly in overlap:
        a,c,d,e=poly.bounds
        fresh=[]
        for x1,z1,x2,z2 in choices:
            if x1>=d or z1>=e or x2<=a or z2<=c:
                fresh.append((x1,z1,x2,z2))
            else:
                for X,Z,U,V in [(d,z1,x2,z2),(x1,z1,a,z2),(x1,e,x2,z2),(x1,z1,x2,c)]:
                    if U-X>=5.58 and V-Z>=5.58:fresh.append((X,Z,U,V))
        if fresh:choices=fresh
    x,z,X1,Z1=max(choices,key=lambda q:(q[2]-q[0])*(q[3]-q[1]))
    return [round(t,4) for t in ((x+X1)*.5,(z+Z1)*.5,X1-x,Z1-z)]

def prepare():
    from architecture import main_complex
    from districts import districts
    from sports import complex_hall
    m=Measure()
    main_complex(m)
    districts(m)
    complex_hall(m)
    blocks=m.blocks
    excludes=[rect(118,-18,70,104),rect(272,315,55,82)]
    occupied=[rect(*r['box']) for r in blocks]
    posts=[]
    for x,h,z,w,y,d,a in m.colliders:
        if h-y*.5>2.3 or h+y*.5<.41:continue
        if min(w,d)<3.01 or (x in [-16.5,16.5] and z==-127) or (w==12 and d==5.):posts.append(rect(x,z,w,d))
    for spec in blocks:
        b=spec['box']
        others=[p for i,p in enumerate(occupied) if i!=spec['id']]+excludes
        floor=carve(b,others)
        spec['fit']=floor
        hold=rect(*floor).buffer(.09)
        best=[]
        test=STRtree(others+posts)
        for k in range(4):
            l=b[2+k%2]
            if min(floor[2:])>=9. and l<8.:continue
            if spec['style']=='upper' and k!=0:continue
            half=max(0.,l*.5-3.21)
            for u in [0.]+[sign*1.25*j for j in range(1,int(half/1.25)+1) for sign in (-1,1)]:
                x,z=side_xy(b,k,u,0)
                if not hold.contains(Point(x,z)):continue
                if any(not hold.contains(Point(*side_xy(b,k,u+s*2.38,-2.8))) for s in [-1,1]):continue
                path=LineString([side_xy(b,k,u,-2.51),side_xy(b,k,u,4.65)])
                front=path.buffer(1.67,cap_style=2)
                if len(test.query(front,predicate='intersects')):continue
                c=side_xy(b,k,u,3.8)
                if abs(c[0])>487 or abs(c[1])>431:continue
                score=(40 if spec['side']==k else 0)+12*max(0.,1-abs(u)/l*2.)-abs(u)*.71+min(9.,l*.29)
                if k%2==(1 if b[3]>b[2] else 0):score+=8
                if not len(test.query(path.buffer(3.1),predicate='intersects')):score+=5
                best.append((score,k,u,x,z))
        if not best:raise RuntimeError('No valid entry '+str(spec))
        _,k,u,x,z=max(best)
        spec['side']=k
        spec['u']=u
        spec['entry']=[x,z,k*pi*.5]
        spec['height']=round(min(3.01,spec['step']-.54),3)
        spec['clear']=round(min(3.32,(b[2+k%2]-.9)*.51),3)
    # The shell and streamed floor records must agree on every open bay.
    from wings import setup,world
    for row in blocks:
        setup(row)
        row['windows']=[]
        if row['style'] in ('upper','frame') or row['use']=='pool':continue
        X,Z=[v*.5 for v in row['size']]
        others=[p for i,p in enumerate(occupied) if i!=row['id']]+excludes+posts
        test=STRtree(others)
        # One end of the axial corridor and two strips next to the lift.
        # The interior generator leaves these paths clear on every level.
        bays=[(-X,.0,-pi/2)]
        if X>=5.65 and Z>=4.46:
            bays += [(X-2.94,Z,0.),(X-2.94,-Z,pi)]
        for x,z,a in bays:
            px,_,pz,angle=world(row,x,0,z,a)
            k=round(angle*2/pi)%4
            b=row['box']
            u=round((px-b[0])*cos(angle)-(pz-b[1])*sin(angle),4)
            point=side_xy(b,k,u)
            if hypot(point[0]-px,point[1]-pz)>.06:continue
            if abs(u)>b[2+k%2]*.5-1.58:continue
            if row['side']==k and abs(row['u']-u)<5.55:continue
            path=LineString([side_xy(b,k,u,-.08),side_xy(b,k,u,3.42)]).buffer(1.02,cap_style=2)
            if len(test.query(path,predicate='intersects')):continue
            for story in range(row['count']):
                floor=round(row['pose'][1]+story*row['step'],4)
                if row['id'] in [0,1,2,3,4] and k==row['side'] and abs(u)<7 and story==1:continue
                sill=floor+.849
                head=floor+min(3.07,row['step']-.45)
                if head-sill<1.49:continue
                # A high crossing at the wind tunnel has a soffit across
                # this bay. Keep the ordinary closed glass on that level.
                if any(h-.5*t<head and h+.5*t>sill-.18 and t<.51 and min(w,d)>2.
                       and path.intersects(rect(X,Z,w,d)) for X,h,Z,w,t,d,a in m.colliders if h>2.8):continue
                row['windows'].append([*point,k,story,round(sill,4),round(head,4),1.79])
    return blocks

def open_face(f,k,row):
    if row:
        for x,z,side,_,sill,head,w in row.get('windows',[]):
            if side!=k:continue
            u=dot(sub((x,0.,z),f.at(0,0,0)),f.r)
            f.holes.append((u,sill-.064,w+.109,head+.058))
    if row and row['side']==k and row['style']!='upper':
        f.gap=(row['u'],row['clear']+.16,row['height']+.14)
        return True
    return False

def front(f,row,canopy=True):
    x=row['u']
    h=row['height']
    w=row['clear']
    title=row['name']
    f.gap=None
    frame='33434c' if row['style'] not in ['new','academy','west'] else '594f41'
    v=1.06 if row['style'] in ('old','lab') else .54
    # Deep returns hide the cut sill and carry downlights in the soffit.
    for sign in [-1.,1.]:
        f.box(x+sign*(w*.5+.071),h*.5,(v-.85)*.5,.17,h+.17,v+.85,METAL,frame)
        f.box(x+sign*(w*.5+.11),h*.5,v+.034,.17,h+.17,.074,8,'d0cab9')
        f.box(x+sign*(w*.5+.19),1.39,v+.092,.273,.66,.06,METAL,frame)
        f.box(x+sign*(w*.5+.19),1.56,v+.134,.13,.041,.034,LIGHT,'8afcd2')
    f.box(x,h+.085,(v-.85)*.5,w+.42,.24,v+.85,METAL,frame)
    f.box(x,h-.033,v*.55,w-.24,.027,.094,LIGHT,'ffdaa1')
    f.box(x,.113,0.,w,.024,2.7,9,'e5e0d7')
    if canopy:
        f.box(x,h+.22,1.46,w+2.29,.21,3.79,METAL,frame)
        f.box(x,h+.089,1.94,w+.43,.038,1.94,11,'e2cd9c')
        for s in [-1.,0.,1.]:f.box(x+s*.94,h+.062,2.64,.43,.024,.128,LIGHT,'ffedd4')
    sign_width=min(f.L-.3, max(w+1.65,min(8.73,len(title)*.448+1.05)))
    f.box(x,h+.72,v+.1,sign_width,.86,.29,METAL,frame)
    f.label(title,x,h+.72,v+.267,min(.413,(sign_width-.38)/max(1,len(title))),'ffefc4',True)
    f.box(x,h+.373,v+.256,sign_width-.13,.017,.03,METAL,'bda171')
    m=f.m
    m.label(f.at(x,h-.10,-.912),'出 口     EXIT',.193,f.yaw+pi,'62eca3',True)

if __name__=='__main__':
    blocks=prepare()
    print(len(blocks),'structures',sum(b['count'] for b in blocks),'stories')
    for r in blocks:
        print(r['id'],r['name'],r['fit'],r['side'],r['entry'][:2])

