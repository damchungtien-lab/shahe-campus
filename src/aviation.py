"""Sculpted civil transports and student gliders on the eastern exhibition lawn.
Artistic profiles, not engineering models. The museum collection is curated for the game.
"""
from transport import *
from sculpture import relief,calligraphy
from ground import *
def airfoil(m,stations,side,color,thin=1.):
    f=[]
    for x,y,z,c in stations:
        f.append([(x*side,y+c*(.135*thin*sin(k*tau/18)+.021)*(.87+.1*cos(k*tau/18)),z+c*cos(k*tau/18)) for k in range(18)])
    for i in range(1,len(f)):
        loft(m,f[i-1:i+1],PAINT,color[i-1] if isinstance(color,list) else color,flip=side>0)
    m.face(f[-1][::-1] if side>0 else f[-1],PAINT,color[-1] if isinstance(color,list) else color)
def prop(m,x,y,z,r,blade=3):
    m.pipe((x,y,z-.12),(x,y,z+.28*r),.185*r,METAL,'b6b7b1',13,.047*r)
    for i in range(blade):
        angle=i*tau/blade+.69
        a=(cos(angle),sin(angle),0)
        b=(-sin(angle),cos(angle),0)
        rings=[]
        for v,f,w in [(.13,.032,.0),(.42,.087,.03),(.84,.076,.06),(.98,.049,.11),(1.,.03,.12)]:
            c=add((x,y,z),mul(a,v*r))
            rings.append([add(c,add(mul(b,r*(f*cos(t*tau/8)+w)),(0,0,r*(.016*sin(t*tau/8)+.028*cos(t*tau/8))))) for t in range(8)])
        loft(m,rings[:3],PAINT,'303743',cap=True)
        loft(m,rings[2:],PAINT,'e8b957',cap=True)
def landing(m,x,z,ht,s=1.):
    r=.42*s
    m.pipe((x,r,z),(x,ht,z+.21),.093*s,METAL,'9eadae',8)
    m.pipe((x,r,z),(x,ht,z-.61*s),.046*s,METAL,'82989c',7)
    for px in [-.167,.167]:
        c=(x+px*s,r+.08,z)
        m.ring(c,X,.294*s,.126*s,SOLID,'222325',20,7)
        m.pipe(add(c,(-.103*s,0,0)),add(c,(.103*s,0,0)),.184*s,METAL,'747e7d',13)
    m.hit(x,ht/2,z,.55*s,ht,r*1.96)
def paintstripe(m,stations,side,y0,band,col,offset=.009):
    prev=None
    for z,y,w,h in stations:
        pts=[]
        for yy in [y0,y0+band]:
            dy=min(.954,max(-.954,(yy-y)/h))
            pts.append(((sqrt(1-dy*dy)*w+offset)*side,y+dy*h,z))
        if prev:
            q=[*prev,*pts[::-1]]
            m.face(q if side>0 else q[::-1],PAINT,col)
        prev=pts
def transport(m,x,z,angle,sc=1.,small=False,accent='245181',body='dedfdb',legend='北京航空航天大学'):
    m.transform((x,.02,z),angle,sc)
    profile=[(-15,4.63,.081,.27),(-13.8,4.56,.44,.5),(-11,4.26,.77,.79),(-7,3.77,1.326,1.325),(-4,3.65,1.72,1.61),(-2.6,3.63,1.76,1.67),(2.3,3.63,1.76,1.67),(7.45,3.63,1.76,1.67),(9.56,3.58,1.73,1.61),(10.72,3.42,1.65,1.51),(11.94,3.29,1.39,1.19),(12.72,3.23,.89,.84),(13.16,3.25,.53,.54),(13.35,3.26,.12,.13)]
    if small:
        profile=[(-14,4.51,.081,.38),(-12.8,4.52,.46,.61),(-8.,4.16,.91,.91),(-4.9,3.83,1.51,1.48),(-1,3.63,1.82,1.72),(4.8,3.64,1.86,1.86),(7.7,3.69,1.83,1.8),(8.9,3.58,1.72,1.62),(10.28,3.17,1.61,1.27),(11.46,3.04,1.27,.85),(12.38,3.1,.77,.61),(12.86,3.12,.18,.2)]
    cross_sections=[oval((0,y),w,h,z,28,.75 if small else 1.) for z,y,w,h in profile]
    loft(m,cross_sections,PAINT,body,cap=True)
    # Follow the taper and raised tail. A full-length bounding box used
    # to stop walkers in the open air below the aft fuselage.
    for (z0,y0,w0,h0),(z1,y1,w1,h1) in zip(profile,profile[1:]):
        w=(w0+w1)*.5
        h=(h0+h1)*.5
        y=(y0+y1)*.5
        for portion,rise in [(.96,.65),(.59,.95)]:
            m.hit(.0,y,(z0+z1)*.5,w*2*portion,h*2*rise,z1-z0)
    for s in [-1,1]:
        wing=[(0,4.77,1.07,2.47),(6.21,4.87,1.21,2.38),(11.36,4.96,1.06,1.73),(17.45,5.08,.39,.98),(18.33,5.12,.29,.83),(18.75,5.11,.29,.42)]
        airfoil(m,wing,s,[body,body,body,accent,accent])
        airfoil(m,[(0,4.82,-11.46,1.56),(3.24,5.24,-12.1,1.28),(6.37,5.89,-13.29,.67),(6.71,5.95,-13.49,.47)],s,[body,body,accent])
        m.ball((s*18.58,5.11,.53),(.061,.064,.158),LIGHT,'ff4a29' if s<0 else '25db71')
        for xx in ([5.21] if small else [5.21,10.36]):
            stations=[(-1.61,.18,.25),(-.4,.68,.63),(1.6,.87,.81),(3.65,.85,.8),(4.72,.76,.74),(4.94,.59,.63)]
            center=s*xx
            loft(m,[oval((center,4.27),w,h,k,18) for k,w,h in stations],PAINT,body,cap=True)
            m.pipe((center,4.27,4.85),(center,4.27,5.11),.66,METAL,'3c4a55',20,.58)
            prop(m,center,4.27,5.22,2.09 if small else 2.19,3 if small else 4)
        paintstripe(m,profile,s,3.39,.32,accent,.017)
        paintstripe(m,profile,s,3.19,.053,accent,.014)
        m.label((s*1.812,4.35,5.4),legend,.51,s*pi/2,'ae211f')
        for k in np.linspace(-3.5,7.36,9):
            if small:
                m.box(s*1.853,3.79,k,.088,.74,.87,PAINT,'354650')
            else:
                m.pipe((s*1.696,3.82,k),(s*1.789,3.82,k),.193,METAL,'a3a5a2',16)
                m.pipe((s*1.788,3.82,k),(s*1.80,3.82,k),.155,PAINT,'293b46',16)
        # Segmented flight-deck glazing conforms to a lofted fuselage.
        for j in range(len(profile)-1):
            if profile[j][0]<(7.6 if small else 9.5):continue
            if profile[j][0]>=(10.3 if small else 11.94):break
            a=profile[j];b=profile[j+1]
            for t in range(4):
                panel=[]
                for row,u in [(a,t+.06),(a,t+.96),(b,t+.96),(b,t+.06)]:
                    v,y,w,h=row
                    theta=.151+u*.277
                    exp=.75 if small else 1.
                    panel.append((s*(w+.035)*cos(theta)**exp,y+(h+.035)*sin(theta)**exp,v))
                m.face(panel if s>0 else panel[::-1],PAINT,'263847')
        if small:
            m.pipe((s*1.4,2.01,1),(s*9.18,4.84,1.22),.089,PAINT,body,8)
            m.pipe((s*1.4,2.01,2.4),(s*9.18,4.84,1.22),.073,PAINT,body,8)
        landing(m,s*3.14,-.88,2.85,1.49)
        m.pipe((s*1.28,3.3,-.86),(s*3.14,1.22,-.88),.149,METAL,'647469')
        m.box(s*3.14,1.,-1.03,1.23,1.87,2.29,16,'417060')
    landing(m,0,9.37,2.68,.91)
    fin=Polygon([(-14.65,4.59),(-15.08,10.77),(-13.61,10.77),(-12.82,10.5),(-9.13,5.69),(-7.,4.7)])
    relief(m,fin,-.123,.123,body,lambda a,b,c:(-c,b,a),PAINT)
    for j in [0,1]:
        poly=fin.intersection(box(-16,8.69+j*.66,-6,9.14+j*.66))
        relief(m,poly,-.139,.139,accent,lambda a,b,c:(-c,b,a),PAINT)
    m.clear_xf()
    m.extras.setdefault('plots',[]).append([x,z,33*sc,31*sc])
    m.extras['_approach'].append([x,z,4,4])
def exhibit(m,x,z,a,title,tag):
    m.transform((x,0,z),a)
    m.box(0,.122,0,1.64,.18,.72,8,'dadad4')
    for s in [-1,1]:m.bar((s*.59,.14,0),(s*.59,1.35,-.2),.058,.063,METAL,'798a90')
    m.box(0,1.03,0,1.39,.84,.1,PAINT,'e4e6e2',hit=True)
    m.box(0,1.38,.056,1.38,.17,.04,PAINT,'165586')
    m.label((0,1.38,.082),'沙河   /   航空展坪',.103,0,'e8edf2')
    m.label((0,1.12,.064),title,.161,0,'294559')
    m.label((0,.86,.064),tag,.082,0,'36505a')
    m.clear_xf()


def sailplane(m,x,z,angle,scale,accent):
    m.transform((x,1.57,z),angle,scale)
    shape=[(-5.3,.086,.14),(-5,.11,.12),(-2,.17,.19),(-1,.22,.3),(.21,.365,.394),(1.04,.396,.422),(2.39,.34,.33),(2.89,.18,.21),(3.08,.023,.041)]
    loft(m,[oval((0,-z0*.046),w,h,z0,16) for z0,w,h in shape],PAINT,'ebe9db',cap=True)
    loft(m,[oval((0,.22),w,h,z0,16) for z0,w,h in [(.2,.14,.13),(.95,.327,.31),(1.76,.31,.319),(2.45,.18,.11)]],PAINT,'235879',cap=True)
    for s in [-1,1]:
        airfoil(m,[(0,.136,.32,.81),(4.6,.36,.2,.56),(7.6,.56,-.12,.43),(8.58,.63,-.37,.21),(8.89,.88,-.58,.1)],s,['ebe9db','ebe9db',accent,accent])
        airfoil(m,[(0,1.61,-5.05,.49),(1.5,1.69,-5.26,.27),(1.84,1.71,-5.37,.13)],s,['ebe9db',accent])
        m.pipe((s*.29,0.,1.76),(s*.322,.074,-.68),.035,PAINT,accent,7)
    fin=Polygon([(-5.5,.21),(-5.47,1.63),(-4.92,1.63),(-4.41,.2)])
    relief(m,fin,-.074,.074,accent,lambda a,b,c:(-c,b,a),PAINT)
    m.clear_xf()
    m.pipe((x,.071,z),(x,1.45,z),.33,9,'b6b8b8',16,.11)
    m.hit(x,.94,z,.81,1.92,6.32*scale,angle)
    m.extras['plots'].append([x,z,17*scale,14*scale])
def aviation(m):
    # Period school planes alongside two original student projects.
    transport(m,395.4,79.5,-1.97,1.,False,'153661')
    transport(m,455.84,7.30,-1.42,.49,True,'2a7e89',legend='北 航')
    transport(m,292.2,57.8,-.24,.61,True,'b36d36','ced0c8',legend='追 风')
    transport(m,278.1,103.56,.78,.63,True,'285d78','8db0a9',legend='晨 曦')
    for x,z,s in [(395.4,79.5,18.74),(455.84,7.3,10.72)]:
        m.flat(circle(x,z,s)-circle(x,z,s-1.87),.125,4,.94)
        m.flat(circle(x,z,s+.29)-circle(x,z,s),.132,9,.81)
        for j in range(9):
            t=j*tau/9
            u=x+sin(t)*(s-2.42);v=z+cos(t)*(s-2.42)
            m.pipe((u,.0,v),(u,.46,v),.092,METAL,'3e4548')
            m.pipe((u,.441,v),(u,.51,v),.097,NIGHT,'fff0cd')
            if j%2==0:m.lights.append([u,1.1,v,8.2,1.12,'ffc880','night'])
    for x,z,t,sc,c in [(246.,88.,1.12,.9,'bb342d'),(342.63,103.7,-.693,1.04,'c55b2c'),(350.86,57.6,.64,.88,'1f6285')]:sailplane(m,x,z,t,sc,c)
    for x,z,a,name,tag in [(380.3,76.,-1.69,'云端来信','四桨运输机  ·  静态展陈'),(447.2,8.8,-1.27,'老校机','沙河校区   /   东门'),(302.,61.,1.31,'追风','双桨运输机    习作'),(285.,100.,2.17,'晨曦','通航运输机    习作'),(334.,104.8,-1.32,'乘风','学生滑翔机    习作'),(251.,88.,1.2,'纸鸢','学生滑翔机    习作')]:
        exhibit(m,x,z,a,name,tag)
    # Low sculpted inscription stone at the point where the paths converge.
    m.transform((326.11,.09,56.92),-.026)
    m.box(0,.18,0,6.35,.36,1.73,9,'bab0a6')
    rings=[]
    for zi,fac in [(-.82,.66),(-.67,.94),(.16,1.),(.69,.92),(.76,.76)]:
        rings.append([(x*fac,(y-.3)*fac+.3,zi) for x,y in [(3.07,.32),(2.8,1.7),(2.2,2.),(.1,2.13),(-1.7,2.29),(-2.79,1.9),(-3.32,.28)]])
    loft(m,rings,17,'c2b5a4',cap=True)
    calligraphy(m,0,1.17,.77,'德才兼备知行合一',.547,.025,'9e2e25',PAINT)
    m.hit(0,1.,0,5.97,2.,1.61)
    m.clear_xf()
    # Marker on the south approach to the teaching cluster.
    x,z=82.3,138.51
    m.pipe((x,0,z),(x,.67,z),1.04,9,'dfdfd9',24,.93)
    m.label((x,.38,z+1.04),'向  往',.19,0,'f5d994')
    for s in [-1,1]:
        m.pipe((x+.141*s,.66,z+.14*s),(x+.126*s,1.61,z),.093,DARKMETAL,'84664b',8,.142)
        m.pipe((x+.14*s,2.14,z),(x+.77*s,2.41,z-.09),.089,DARKMETAL,'967754',8,.048)
        m.bar((x+.46*s,2.29,z),(x+1.23*s,2.32,z-.21),.29,.067,DARKMETAL,'9e835f')
    m.pipe((x,1.42,z),(x,2.24,z),.267,DARKMETAL,'8a664a',12,.23)
    m.ball((x,2.4,z),(.144,.19,.168),DARKMETAL,'84664b')
    m.hit(x,.83,z,1.64,1.67,1.67)

