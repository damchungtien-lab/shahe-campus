"""Architectural families for Shahe. Every district is fitted to its mapped footprint.
Freestanding elevations, courtyards and raised connectors are authored separately.
"""
from architecture import *
from ground import *
from sculpture import calligraphy
from shapely import affinity

# wall surface, wall tint, glass reflectance tint, slab, floor height, mullion bay
STYLES={
    'academy':(6,'f3f0ea','79929e','c4c1b9',4.28,4.15),
    'lab':(7,'ece6e2','85a1a8','b4b8ba',4.15,3.78),
    'old':(7,'f4ebe7','668793','c3cbcf',3.37,3.70),
    'new':(16,'d3d6d6','7999ad','c0c5c8',3.43,3.44),
    'forum':(6,'fffdfa','6e90ae','d6d4c9',4.03,3.4),
    'west':(6,'ecedef','6e8a9a','bbbfc7',4.54,3.96),
    'salon':(16,'dccfb9','7296a3','bab2a3',4.86,4.1),
    'utility':(5,'ccc9c2','889ca8','b2b6b4',4.96,4.5),
    'glass':(5,'f7f4ee','668ca4','aeaba7',4.8,3.22),
}
def plot(m,x,z,w,d,pad=2.5):
    m.extras.setdefault('plots',[]).append([x,z,w,d])
    if pad:m.extras['_approach'].append([x,z,w+2*pad,d+2*pad])
def facade(f,style,floors,base=0.,short=False,blank=False):
    m=f.m;L=f.L
    tex,c,blue,slab,fh,bay=STYLES[style]
    h=fh*floors;small=L<14
    f.panel(0,h/2+base,-.12,L,h,tex,c)
    f.box(0,base+.32,-.1,L+.18,.64,.38,9,'b5b8bb')
    f.box(0,base+h-.13,-.05,L+.18,.28,.53,8,'e4dfd6')
    if blank:
        for j in range(1,floors):f.panel(0,base+j*fh,.05,L,.23,0,.92)
        return
    n=max(2,round((L-1.8)/bay))
    span=(L-1.8)/n
    shift=abs(int(3*f.x+7*f.z))%48
    # Modelled sill, recessed glass, solid spandrel and continuous vertical reveals.
    total_width=L-1.8
    aperture={'academy':.68,'lab':.72,'old':.78,'new':.69,'forum':.61,'utility':.66,'west':.77,'salon':.74,'glass':.96}[style]
    wh=fh*aperture
    for j in range(floors):
        y=base+fh*j+(fh-wh)*.54
        f.window(0,y+wh/2,-.043,total_width,wh,span/2 if style in ['lab','old','academy'] else span,wh,blue,0 if style!='glass' else 1,shift+j*n)
        f.box(0,y-.063,.06,total_width+.17,.13,.44,METAL,slab)
        if style in ['old','new','academy','lab']:
            f.box(0,base+fh*j+.065,.02,L+.16,.145,.35,0,'f2f3f2')
        if style=='glass':
            f.box(0,base+fh*j+.025,.07,L,.24,.32,METAL,'999d9d')
        elif style in ['academy','salon']:
            f.panel(0,y+.52,.012,total_width,.09,METAL,'c8c4bd')
    # Corner returns and varying bays. Add local compressor ledges to residences.
    for k in range(n+1):
        u=-total_width*.5+k*span
        if k in (0,n):
            f.box(u+(.39 if k else -.39),base+h/2,.0,1.03,h,.42,tex if style!='old' else 0,c if style!='old' else '8f979e')
            continue
        if style=='west':
            f.box(u,base+h*.5,.064,.52,h,.72,6,'f1f0ec')
        elif style=='forum':
            f.box(u,base+h/2,-.014,1.06,h,.25,6,c)
        elif style=='glass':
            f.box(u,base+h/2,.048,.15,h,.24,METAL,'e0ddd1')
        elif style=='utility':
            f.panel(u,base+h/2,.017,.55,h,tex,c)
        else:
            width=span*.19 if style!='new' else span*.29
            if style=='academy' and k%4==0:width+=.33
            for j in range(floors):
                f.panel(u,base+fh*(j+.50),.005,width,wh+.07,tex if style!='old' else 16,c)
            if style=='academy' and k%4==0:
                f.box(u,base+h/2,.125,.34,h,.49,8,'ccc9c3')
            if style in ['old','new'] and k%3==1:
                prior=m.limit;m.limit=127
                for j in range(floors):
                    height=base+fh*j+.26
                    f.box(u,height,.40,1.20,.116,.85,0,1.)
                    f.box(u,height+.35,.35,.87,.58,.38,METAL,'ccc9bd')
                    f.panel(u,height+.35,.56,.63,.42,METAL,'707475')
                    for i in [-1,0,1]:f.panel(u,height+.35+i*.107,.58,.69,.035,METAL,'c6c4b9')
                m.limit=prior
    if style=='academy':
        for s in [-1,1]:
            f.box(s*(L/2-1.35),base+h*.5,.09,.22,h,.31,METAL,'b3ad9e')
    for s in [-1,1]:
        f.box(s*(L*.5-.70),base+h*.51,.17,.106,h*.98,.13,METAL,'9e9e96')
    if style in ['old','lab'] and not short and L>29:
        f.box(0,base+h/2,.32,3.08,h,1.10,0,'93999e')
        for i in range(floors):f.window(0,base+fh*(i+.60),.89,2.52,fh*.53,1.27,fh*.53,'739caa',0,i)

def wing(m,x,z,w,d,n,style='academy',label='',entrance=0,base=0.,blank=(),skip=(),pad=2.2,ac=2):
    h=STYLES[style][4]*n
    if base<.22:
        plot(m,x,z,w,d,pad)
    m.hit(x,base+h*.5,z,w,h,d)
    room=openings.register(m,x,z,w,d,n,STYLES[style][4],style,label,entrance,base)
    # A roof and an underside allow open galleries and vehicle underpasses.
    m.quad((x-w/2,base,z-d/2),(w,0,0),(0,0,d),6,.83)
    fs=faces(m,x,z,w,d)
    for k,f in enumerate(fs):
        if k in skip:continue
        entry=openings.open_face(f,k,room)
        facade(f,style,n,base,f.L<18,k in blank)
        if entry:
            openings.front(f,room)
            if base<.1:
                u,v=xz(f.at(0,0,2.22))
                m.extras['_approach'].append([u,v,11 if k%2==0 else 6,6 if k%2==0 else 11])
            if f.L>28 and n>=4 and label:
                f.box(f.L*.5-2.46,base+h-3.8,.34,2.91,5.46,.43,8,'b7b9b7')
                f.label(label.split('·')[0].strip()[:4],f.L*.5-2.46,base+h-3.8,.58,.62,'124778')
    roof(m,x,z,w,d,h+base,True,ac if w>19 and d>13 else 0)
    return h+base

def bridge(m,x,z,w,d,n=3,fh=4.28,base=4.28,open_rail=False):
    # The survey footprints meet at overlaps. Clip each deck, rail and post
    # at the outer skin so a bridge never cuts through a furnished room.
    b=rect(x,z,w,d)
    wings=[rect(*v['box']) for v in getattr(m,'plans',[]) if v['base']<base+.08 and rect(*v['box']).intersects(b.buffer(.31))]
    room=join(wings)
    free=b.difference(room)
    panels=[]
    for area in poly_iter(free):
        if area.is_empty:continue
        xs=sorted(set(p[0] for p in area.exterior.coords))
        for x0,x1 in zip(xs,xs[1:]):
            if x1-x0<.023:continue
            for piece in poly_iter(area.intersection(box(x0,z-d,x1,z+d))):
                a,c,e,g=piece.bounds
                if g-c>.024 and piece.area>=(g-c)*(e-a)-.001:panels.append(((a+e)*.5,(c+g)*.5,e-a,g-c))
    rails=[]
    for f in faces(m,x,z,w,d):
        if f.L+.2<max(w,d):continue
        edge=LineString([xz(f.at(u,0.,-.192)) for u in [-f.L*.5,f.L*.5]])
        for part in shp.get_parts(edge.difference(room.buffer(.042))):
            if part.length<.14:continue
            p=part.interpolate(.5,normalized=True)
            rails.append(Face(m,p.x+f.n[0]*.192,p.y+f.n[2]*.192,f.yaw,part.length))
    for j in range(n):
        y=base+j*fh
        for px,pz,ww,dd in panels:
            m.box(px,y,pz,ww,.39,dd,6,.95,hit=True)
            m.sheet(px,pz,ww,dd,y+.196,9,'c7c1b0')
        for f in rails:
            f.box(0,y+1.13,-.17,f.L,.084,.11,METAL,'69706e')
            f.box(0,y+.45,-.18,f.L,.47,.16,6,.86)
            for u in seq(-f.L*.5,f.L*.5,2.55):f.box(u,y+.74,-.18,.075,.83,.085,METAL,'4d5255')
            if not open_rail:
                f.window(0,y+fh*.52,-.25,f.L,fh*.87,1.65,fh*.87,'677f89',1,j*5)
                f.hit(0,y+fh*.5,-.207,f.L,fh-.258,.147)
            else:f.hit(0,y+.667,-.17,f.L,.993,.128)
    for px,pz,ww,dd in panels:m.box(px,base+fh*n,pz,ww,.32,dd,6,.95,hit=True)
    for s in [-1,1]:
        if w>d:
            for u in seq(x-w/2+1,x+w/2-1,8.5):
                if not room.intersects(rect(u,z+s*(d/2-.47),.42,.49)):
                    m.box(u,(base+n*fh)/2,z+s*(d/2-.47),.42,base+n*fh,.49,6,1.,hit=True)
        else:
            for v in seq(z-d/2+1,z+d/2-1,8.5):
                if not room.intersects(rect(x+s*(w/2-.47),v,.49,.42)):
                    m.box(x+s*(w/2-.47),(base+n*fh)/2,v,.49,base+n*fh,.42,6,1.,hit=True)

def teaching(m):
    # Main teaching rows, five connected blocks east of the bell.
    for i,x,z,w,d,n,key,side in [
     (1,68.5,287.5,44.8,30.2,5,'一号教学楼',3),(2,67.5,223,44.9,30.5,5,'二号教学楼',3),
     (3,120.7,159.8,73.8,31.1,5,'三号教学楼',2),(4,134.6,224,48.2,30,5,'四号教学楼',1),
     (5,137,285.8,43,35.3,5,'五号教学楼',0)]:
        wing(m,x,z,w,d,n,'academy',key,side)
    for u in [97.5,120.,143.]:
        m.box(u,11.1,141.9,12,22.2,5.,6,1.,hit=True)
        f=Face(m,u,139.36,pi,12)
        f.window(0,11.,0,10.,18.5,1.45,3.7,'7496a5',1)
        for t in seq(-5,5,1.45):f.box(t,11,.12,.17,19,.36,METAL,'b5ad9c')
    for x,z,w,d in [(57.7,187.4,21,18),(145.5,191,23,24),(146.0,257.7,22.5,18.6),(101.8,290.6,19.,20.5)]:
        wing(m,x,z,w,d,2,'salon',ac=0)
    for x,z,w,d in [(101,282,21,6.8),(98.5,271,38.5,5.7),(79.5,255,7,33),(120.5,254,7,29),
                    (84,191,6,33),(120,192,7,33),(100.2,202.7,40,5.0)]:
        bridge(m,x,z,w,d,4,open_rail=True)
    # West lab courtyards and connections, maintaining passage to the lake.
    for x,z,w,d,n,lab,side in [
        (-104,299,43,17,5,'1 号实验楼',0),(-140,274,20,54,5,'2 号实验楼',3),
        (-100,252,110,19,5,'3 号实验楼',2),(-122,202,81,21.5,5,'4 号实验楼',0),
        (-106,160,49,23,5,'5 号实验楼',1),(-143,138,24,66,5,'6 号实验楼',3),
        (-103,116,48,21,5,'7 号实验楼',2)]:
        wing(m,x,z,w,d,n,'lab',lab,side)
    wing(m,-72,274.8,22,25.5,5,'lab',ac=1)
    bridge(m,-118,228,5,31,3,4.15,4.15,True)
    bridge(m,-89,182,7,21,4,4.15,4.15)
    bridge(m,-126,160,10,6,3,4.15,4.15)
    # Southern engineering laboratories. Perimeter workshops with roof lanterns.
    for x,z,w,d,k in [(-261,375,29,77,'8 号实验楼'),(-226,349,76,16,''),(-205,397,83,18,''),
                       (-348,383,67,29,'9 号实验楼'),(-319,353,18,43,''),(-397,354,28,93,'10 号实验楼')]:
        wing(m,x,z,w,d,3,'utility',k,1 if w<d else 2)
        for i in [-1,1]:
            m.box(x+i*w*.22,15.5,z,w*.14,1,d*.73,METAL,'abb1b5')
    bridge(m,-211,373,8,37,2,4.96,4.96)
    # Peach garden's two small pavilions
    for z in [157,252]:
        m.box(195,3.65,z,10,.46,9,11,.87)
        for s in [-1,1]:
            for u in [-1,1]:m.box(195+s*3.8,1.84,z+u*3.24,.3,3.65,.3,11,.77,hit=True)

def residences(m):
    # Older eastern courts have masonry infill, cool grey returns and white bands.
    for x,z,w,d,name,side in [
        (285,-36,76,14,'',0),(285,14,76,14,'',0),(285,-11,14,36,'学生 2 公寓',3),
        (379,-37,78,14,'',0),(379,13,78,14,'',0),(409,-12,17,36,'学生 1 公寓',1),
        (368,-12,11,36,'',0),(289,-177,80,14,'',0),(274,-81,54,15,'',0),
        (257,-129,16,82,'学生 3 公寓',3),(293,-129,14,82,'',0),(383,-184,67,15,'',0),
        (385,-89,64,15,'',0),(410,-137,15,81,'学生 4 公寓',1),(367,-137,12,81,'',0)]:
        wing(m,x,z,w,d,6,'old',name,side,blank=(1,3) if w>d else (0,2),ac=0)
    for x,z,w,d in [(275,-128,22,4),(387,-133,32,5),(387,-10,30,4),(404,-31,7,8),(341,-180,23,6)]:
        bridge(m,x,z,w,d,3,3.37,3.37,True)
    # Canteen at the eastern edge and the clinic by the campus gate.
    wing(m,457,-129,36,117,3,'salon','东区食堂',3)
    wing(m,478,-149,6,67,2,'utility',ac=0)
    wing(m,460,-34,35,36,3,'academy','沙河门诊部',3)
    wing(m,462,-251,65,25,1,'utility','快递服务中心',0)
    wing(m,455,-305,43,20,2,'utility')
    # Newer 5–10 dormitories, wrapped around outdoor courtyards with escape galleries.
    for k,z in enumerate([-376,-272]):
        a=5+k*2
        for x,v,w,d,s,n,where in [(-422,z-25,76,13,9,'学生 '+str(a)+' 公寓',0),
            (-454,z+6.5,14,51,9,'',0),(-388,z+26,79,13,9,'学生 '+str(a+1)+' 公寓',2),
            (-353,z-6,14,52,9,'',0)]:
            wing(m,x,v,w,d,s,'new',n,where,ac=2)
    wing(m,-400,-194,108,16.5,9,'new','学生 9 公寓',0)
    wing(m,-402,-141,95,15,10,'new','学生 10 公寓',2)
    for x in [-443,-362]:wing(m,x,-116,14,34,10,'new',ac=0)
    wing(m,-303,-161,38,17,4,'forum','八号楼  ·  校区服务中心',2)
    wing(m,-262,-263,85,47,3,'glass','西区食堂',2)
    for j in [-1,1]:
        m.box(-262,5.4,-263+j*24,86,.41,3.2,6,.95)
    m.box(-262,15.02,-263,87,.42,48.3,6,1.)
    wing(m,-280,-313,61,17,8,'forum','学生 11 公寓',0)
    wing(m,-304,-377,18,60,8,'forum','沙河唯实  ·  西楼',1)
    wing(m,-238,-396,95,20,8,'forum','沙河唯实  ·  北楼',0)
    wing(m,-205,-352,18,52,5,'forum',ac=1)
    wing(m,-202,-319,48,29,4,'glass','学术会议中心',0)
    # V-shaped canopy columns.
    for side in [-1,1]:
        m.bar((-268,.14,-347),(-268+side*6,7.65,-347),.51,.54,6,1.)
    m.box(-268,7.65,-347,15,.36,9,6,1.)
    m.extras['_approach'].append([-263,-343,68,44])
    for x,z,w,d in [(-129,-392,14,40),(-103,-349,43,14),(-116,-306,32,17)]:wing(m,x,z,w,d,2,'utility')

def western(m):
    # Clockwise pinwheel of the four 2024 research blocks.
    for x,z,w,d,n,label,side in [
       (-352,123,43,34,9,'一号楼',0),(-414,148,36,59,9,'二号楼',1),
       (-394,263,54,44,9,'三号楼',2),(-335,237,39,50,9,'四号楼',1)]:
        h=wing(m,x,z,w,d,n,'west',label,side)
        for a in [-1,1]:
            side_yaw=pi/2 if a>0 else -pi/2
            return_wall=Face(m,x+a*w/2,z,side_yaw,d+.8)
            if hasattr(m,'plans'):openings.open_face(return_wall,1 if a>0 else 3,m.extras['houses'][-1])
            return_wall.box(0,h/2,-.46,d+.8,h,.98,6,1.)
    wing(m,-412,209,26,64,5,'west',ac=0)
    bridge(m,-383.5,132,26,7,3,4.54,4.54)
    bridge(m,-361,243,21,8,3,4.54,4.54)
    # Clear ground by F block and wind-tunnel laboratory.
    wing(m,-251,-123,37,17,2,'utility','风洞实验室',0)
    wing(m,-194,-122,78,17,2,'utility',ac=2)
    for x in [-231,-164]:wing(m,x,-146,11,23,2,'utility',ac=0)
    wing(m,-197,-159,77,10,2,'utility',ac=0)
    bridge(m,-161,-102,9,49,1,5,6.8)
    # 5–7 are represented as a fictional public exhibition within the frames.
    for x,z,w,d,j in [(-421,1,29,60,6),(-361,25,44,29,5),(-404,-29,57,35,7)]:
        plot(m,x,z,w,d)
        m.hit(x,20.8,z,w,41.6,d)
        room=openings.register(m,x,z,w,d,10,4.16,'frame',f'未来展厅 · {j} 号楼',0 if j!=7 else 2)
        for floor in range(10):
            y=floor*4.16
            if floor==9:m.sheet(x,z,w,d,41.6,8,.91)
            for k,f in enumerate(faces(m,x,z,w,d)):
                entry=floor==0 and openings.open_face(f,k,room)
                f.panel(0,y+2,-.59,f.L,4.2,8,'746d65')
                f.box(0,y+.04,-.08,f.L,.27,.36,8,'bdc0c2')
                for u in seq(-f.L/2+.37,f.L/2-.37,6.6):f.box(u,y+2,-.33,.72,4.2,.72,8,.81)
                if entry:openings.front(f,room)
                if floor>6:
                    f.panel(0,y+1.01,.07,f.L,1.47,0,'40796e')
                    f.box(0,y+1.81,.07,f.L,.07,.13,METAL,'dfb751')
    for f in faces(m,-393,-3,118,110):
        f.gap=(0.,9.0,3.5)
        f.box(0,1.32,0,f.L,2.62,.2,METAL,'386885',hit=True)
        for u in seq(-f.L/2,f.L/2,7):f.box(u,1.35,.10,.11,2.7,.16,METAL,'b9d4da')
        f.gap=None
        f.label('五 至 七 号 楼    ·    建 设 中',20,1.37,.16,.71,'f2ece3')
        f.box(0,3.66,0.,9.16,.97,.3,6,.96)
        f.label('未 来 展 厅    /    游 戏 畅 想',0,3.66,.178,.39,'174265',True)
    m.extras['plots'].append([-393,-3,118,110])
    crane(m,-388,4,53,1.12)
    crane(m,-350,-18,46,-1.01)

def crane(m,x,z,h,yaw):
    m.transform((x,0,z),yaw)
    c='dda23c'
    for i in [-1,1]:
        for j in [-1,1]:m.box(i,h*.5,j,.19,h,.19,METAL,c)
    for a,b in pair(seq(0,h,2.6)):
        for s in [-1,1]:
            m.bar((-1,a,s),(1,b,s),.13,.12,METAL,c)
            m.bar((s,b,-1),(s,a,1),.13,.12,METAL,c)
            m.bar((s,b,-1),(s,b,1),.14,.13,METAL,c)
            m.bar((-1,a,s),(1,a,s),.14,.13,METAL,c)
    m.box(0,h+1,0,3,2,3,METAL,c)
    m.box(1.2,h+2,1.96,1.3,2.1,1.4,METAL,'ebdfbb')
    for i in range(2):
        m.box(13,h+2+i*1.3,0,54,.19,1.15,METAL,c)
    for a,b in pair(seq(-14,40,2.3)):
        for s in [-1,1]:m.bar((a,h+2,.46*s),(b,h+3.3,.46*s),.16,.15,METAL,c)
    m.box(-12,h+2.,0,3.5,4,1.4,8,.93)
    tip=(0,h+9,0)
    for u in [-13,26,37]:m.bar(tip,(u,h+3.3,0),.073,.07,METAL,'5d5753')
    for u in [-1,1]:m.bar(tip,(u,h+3.3,0),.22,.22,METAL,c)
    m.bar((33,h+2,0),(33,h-9,0),.046,.046,METAL,'4d4b46')
    m.clear_xf()
def districts(m):
    teaching(m)
    residences(m)
    western(m)

