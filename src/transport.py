"""Handmade everyday objects and the player vehicles. Axles are separate meshes.
Vehicle and avatar local forward is +Z. All dimensions in metres.
"""
from mesh import *
from scipy.interpolate import PchipInterpolator
DEST=Path('game/world/models')
DEST.mkdir(exist_ok=True,parents=True)
class Model(Mesh):
    def __init__(self):
        super().__init__(0)
    def save(self,name):self.dump(DEST/(name+'.bin'))
def route(m,points,r,mat,col,n=8):
    for a,b in pair(points):m.pipe(a,b,r,mat,col,n,cap=False)
def loft(m,rings,mat,col,smooth=True,flip=False,cap=False,uvstep=1):
    # All cross sections are CCW as viewed from positive sweep axis.
    inv=-1. if flip else 1.
    n=len(rings[0])
    normals=[]
    for j,ring in enumerate(rings):
        nr=[]
        for i in range(n):
            v=sub(ring[(i+1)%n],ring[(i-1)%n])
            d=sub(rings[min(j+1,len(rings)-1)][i],rings[max(0,j-1)][i])
            nr.append(mul(unit(cross(v,d)),inv))
        normals.append(nr)
    for j in range(1,len(rings)):
        a,b=rings[j-1],rings[j]
        for k in range(n):
            q=(k+1)%n
            ps=[a[k],a[q],b[q],b[k]]
            ns=[normals[j-1][k],normals[j-1][q],normals[j][q],normals[j][k]]
            if flip:ps.reverse();ns.reverse()
            m.face(ps,mat,col,ns=ns if smooth else None)
    if cap:
        m.face(list(reversed(rings[0])),mat,col)
        m.face(rings[-1],mat,col)
def oval(center,h,v,z,n=16,expo=1.):
    x,y=center
    def s(a):return copysign(abs(a)**expo,a)
    return [(x+h*s(cos(i*tau/n)),y+v*s(sin(i*tau/n)),z) for i in range(n)]
def rounded(m,x,y,z,w,h,d,tex,col,bevel=.03):
    r=min(w/2.1,h/2.1,d/2.1,bevel)
    rings=[]
    for v,fac in [(-d*.5,1),(-d*.5+.26*r,.32),(-d*.5+r,0),(d*.5-r,0),(d*.5-.26*r,.32),(d*.5,1)]:
        curve=[]
        for i in range(4):
            a=i*pi/2
            dx=1 if i in [0,3] else -1
            dy=1 if i<2 else -1
            for q in range(4):
                t=a+q*pi/6
                curve.append((x+dx*(w*.5-r)+cos(t)*r*(1-.94*fac),y+dy*(h*.5-r)+sin(t)*r*(1-.94*fac),z+v))
        rings.append(curve)
    loft(m,rings,tex,col,cap=True)
def bike():
    m=Model();gold='e9b447';navy='254555';dark='292a2b';rim='a8b1b6'
    # frame and forks
    a=(0,.33,.53);b=(0,.33,-.54);c=(0,.335,-.054);d=(0,.866,-.224);e=(0,.877,.36)
    m.pipe(c,d,.024,PAINT,navy)
    m.pipe(c,(0,.745,.393),.033,PAINT,gold,10,.043)
    m.pipe(d,e,.024,PAINT,gold)
    m.pipe((0,.718,.401),(0,.929,.351),.03,PAINT,navy)
    m.pipe(d,(0,.936,-.239),.017,METAL,rim)
    for s in [-1,1]:
        xa=.064*s
        route(m,[(xa,.33,-.54),(xa,.335,-.054)],.014,PAINT,navy)
        route(m,[(xa,.33,-.54),(.061*s,.627,-.358),d],.012,PAINT,navy)
        route(m,[(xa,.33,.53),(s*.052,.532,.44),(s*.052,.738,.377)],.016,PAINT,gold)
        m.pipe((s*.056,.72,.395),e,.021,PAINT,gold)
        m.pipe((s*.082,.33,-.54),(s*.09,.737,-.637),.007,METAL,dark)
        m.bar((s*.088,.732,-.71),(s*.088,.734,-.356),.024,.014,METAL,dark)
        for az in [1.,1.83,2.45]:
            m.pipe((s*.046,.33,-.54),(s*.032,.33+.361*sin(az),-.54+.36*cos(az)),.004,METAL,rim,5)
    # Carrier, fenders, chain and cranks
    for z in seq(-.71,-.36,.08):m.pipe((-.09,.733,z),(.09,.733,z),.006,METAL,dark,6)
    for z,s1,s2 in [(-.54,.29,3.03),(.53,-.89,1.83)]:
        for k in range(26):
            t0=s1+(s2-s1)*k/26;t1=t0+(s2-s1)/26
            m.bar((0,.332+.355*cos(t0),z-.355*sin(t0)),(0,.332+.355*cos(t1),z-.355*sin(t1)),.068,.011,METAL,navy)
    m.ball((0,.932,-.266),(.108,.049,.128),SOLID,'413c35',16,8)
    m.ball((0,.931,-.154),(.053,.032,.115),SOLID,dark,12,8)
    m.pipe((-.091,.328,-.054),(.091,.328,-.054),.043,METAL,dark,12)
    m.ring((-.054,.328,-.054),X,.088,.011,METAL,navy,28,5)
    for s in [-1,1]:
        m.bar((-.065,.33+s*.032,-.54),(-.065,.33+s*.09,-.055),.01,.009,METAL,dark)
    # Bell and handlebars. Cable loops, brake levers, front lamp, reflector.
    route(m,[e,(0,1.085,.311),(0,1.122,.405)],.017,METAL,'68767b')
    for s in [-1,1]:
        route(m,[(0,1.122,.405),(s*.139,1.122,.405),(s*.235,1.139,.354),(s*.319,1.139,.331)],.013,METAL,rim)
        m.pipe((s*.209,1.139,.362),(s*.323,1.139,.33),.021,SOLID,dark)
        m.pipe((s*.2,1.127,.364),(s*.29,1.10,.38),.007,METAL,dark,5)
        route(m,[(s*.167,1.12,.39),(s*.15,.995,.51),(s*.045,.95,.501),(s*.019,.805,.412)],.003,METAL,dark,5)
    m.ball((.169,1.146,.376),(.028,.026,.028),METAL,'a1a098')
    m.pipe((0,.744,.414),(0,.744,.496),.043,PAINT,dark)
    m.pipe((0,.744,.496),(0,.744,.502),.036,NIGHT,'fff4ce')
    m.box(0,.695,-.731,.065,.046,.025,LIGHT,'c83e26')
    m.save('bike')
    for lod in [0,1]:
        m=Model()
        m.ring((0,0,0),X,.307,.026,SOLID,'222323',42 if not lod else 20,8 if not lod else 5)
        m.ring((0,0,0),X,.281,.011,METAL,'939da1',36 if not lod else 16,5)
        m.pipe((-.079,0,0),(.079,0,0),.026,METAL,dark,10)
        for i in range(24 if not lod else 10):
            a=i*tau/(24 if not lod else 10)
            m.pipe(((-1)**i*.029,0,0),(0,.281*cos(a),.281*sin(a)),.00165,METAL,'95989b',3,cap=False)
        m.save('bike_wheel' if not lod else 'bike_wheel_low')
    m=Model()
    for s in [-1,1]:
        m.bar((s*.088,0,0),(s*.096,0,s*.17),.02,.021,METAL,dark)
        m.box(s*.151,0,s*.17,.112,.025,.081,SOLID,dark)
        m.box(s*.207,0,s*.17,.008,.011,.054,LIGHT,gold)
    m.save('pedals')

def backpack():
    m=Model()
    ochre='bb6935';trim='342f2a';leather='814b31'
    rounded(m,0,.115,-.206,.351,.473,.173,SOLID,'193343',.057)
    rounded(m,0,.091,-.277,.328,.392,.128,SOLID,'244155',.055)
    rounded(m,0,.221,-.32,.341,.16,.072,SOLID,ochre,.035)
    rounded(m,0,-.036,-.338,.274,.142,.068,SOLID,'334959',.036)
    for side in [-1,1]:
        x=side*.115
        route(m,[(x,.24,-.215),(x,.273,-.052),(x,.249,.047),(x,.225,.107),(x,.165,.134),(x,.04,.148),(side*.139,-.048,.086),(side*.148,-.079,-.052),(x,-.048,-.171)],.017,SOLID,'283444',7)
        m.box(x,.157,-.361,.024,.205,.012,SOLID,leather)
        m.box(x,.124,-.371,.036,.037,.009,METAL,'cfaa69')
        m.box(x,.124,-.376,.026,.020,.006,SOLID,trim)
        m.box(side*.171,-.017,-.225,.042,.16,.116,SOLID,'455968')
    route(m,[(-.054,.331,-.196),(-.041,.379,-.198),(.041,.379,-.198),(.054,.331,-.196)],.011,SOLID,leather)
    m.pipe((.168,.021,-.231),(.168,.159,-.231),.036,METAL,'6f807b',12)
    m.pipe((.168,.159,-.231),(.168,.179,-.231),.026,METAL,'dad7c8',12)
    m.box(0,.238,-.359,.125,.052,.009,SOLID,'e7dac0')
    m.box(0,.237,-.364,.041,.035,.007,SOLID,'b86435')
    # Stitched paper glider insignia
    m.face([(-.054,-.021,-.374),(.058,-.008,-.374),(.013,-.043,-.374)],SOLID,'f4d399')
    m.face([(-.054,-.021,-.374),(.013,-.043,-.374),(.002,-.072,-.374)],SOLID,'d8ad65')
    m.save('pack')

def auto(carname='ev',color='446b79'):
    m=Model()
    # Smooth longitudinal body profiles with cut-away wheel arches.
    stations=np.array([[-2.16,.66,.34,.821],[-2.06,.847,.227,.88],[-1.79,.925,.207,.939],
        [-1.32,.94,.193,.958],[-.74,.923,.163,.929],[.32,.917,.167,.881],
        [.94,.926,.166,.864],[1.32,.935,.21,.852],[1.82,.90,.215,.766],[2.07,.79,.286,.676],[2.135,.561,.42,.615]])
    zs=np.unique(np.concatenate([stations[:,0],np.linspace(-2.16,2.135,38),*[u+.395*np.sin(np.linspace(-pi/2,pi/2,18)) for u in (-1.33,1.33)]]))
    fn=PchipInterpolator(stations[:,0],stations[:,1:],axis=0)
    rings=[]
    for z in zs:
        w,bot,top=fn(z)
        v=abs(abs(z)-1.33)
        arch=0 if v>.395 else sqrt(max(0,.395**2-v*v))+.344
        bot=max(arch,bot);h=top-bot
        crosssec=[(0,top+.058),(w*.69,top+.036),(w*.91,top),(w*.981,top-.035),(w,bot+.55*h),(w*.992,bot+.19*h),(w*.955,bot),(w*.869,bot+.005),(w*.85,.222),(0,.19)]
        a=[(x,y,z) for x,y in crosssec]
        rings.append(list(reversed(a+[(-x,y,z) for x,y,z in a[1:-1][::-1]])))
    loft(m,rings,PAINT,color,cap=True)
    # Continuous tinted cabin, painted roof panel, A/B/C pillars and brightwork.
    glass='213844';rubber='1c2529';accent='a7b3b6'
    sections=[(-1.77,.80,.955,.956),(-1.51,.789,1.00,1.21),(-1.21,.726,.98,1.398),(-.98,.713,.96,1.454),
              (-.57,.704,.944,1.48),(-.13,.685,.92,1.492),(.31,.682,.911,1.447),(.62,.714,.909,1.286),
              (.92,.768,.893,1.085),(1.163,.83,.871,.887)]
    panels=[]
    for z,w,b,t in sections:
        p=[(0.,t+.038,z),(w*.71,t+.027,z),(w*.965,t,z),(w,t-.036,z),(.859,b,z),(.784,b-.045,z),(0,b-.056,z)]
        panels.append(list(reversed(p+[(-x,y,z) for x,y,z in p[-2:0:-1]])))
    loft(m,panels,PAINT,glass,cap=True)
    for s in [-1,1]:
        route(m,[(s*w,t-.024,z) for z,w,b,t in sections],.039,PAINT,color,9)
        route(m,[(s*.861,b+.013,z) for z,w,b,t in sections],.017,METAL,accent,6)
        for i in [1,4,5,8]:
            z,w,b,t=sections[i]
            if i==4:continue
            m.bar((s*.863,b,z),(s*w,t-.018,z),.057 if i==5 else .083,.071,PAINT,rubber if i==5 else color)
        route(m,[(s*.864,1.,-1.69),(s*.78,1.28,-1.46),(s*.726,1.42,-1.20)],.067,PAINT,color)
        route(m,[(s*.873,.88,1.08),(s*.75,1.24,.704),(s*.681,1.42,.331)],.045,PAINT,color)
        for z in [-.946,.01]:
            m.box(s*.937,.80,z,.034,.036,.215,METAL,accent)
        for z in [-1.1,-.083,1.02]:
            w=fn(z)[0]
            m.bar((s*(w+.008),.369,z),(s*(w-.011),.867,z-.05),.014,.012,SOLID,rubber)
        m.box(s*.885,.206,0,.083,.087,1.89,SOLID,rubber)
        for car_z in [-1.33,1.33]:
            path=[(s*(fn(car_z+.39*sin(a))[0]+.003),.344+.389*cos(a),car_z+.39*sin(a)) for a in np.linspace(-pi*.5,pi*.5,17)]
            route(m,path,.024,SOLID,'282d2e',5)
        m.pipe((s*.83,.99,.692),(s*1.006,1.053,.671),.029,METAL,'2d3438')
        m.ball((s*1.023,1.066,.67),(.126,.057,.082),PAINT,color,12,7)
        m.ball((s*1.023,1.067,.621),(.11,.046,.023),METAL,'758587',12,7)
        route(m,[(s*.312,.666,2.102),(s*.674,.704,2.046),(s*.833,.728,1.898),(s*.899,.754,1.649)],.048,PAINT,'394953')
        route(m,[(s*.308,.675,2.136),(s*.682,.721,2.078),(s*.866,.756,1.912),(s*.914,.783,1.643)],.021,NIGHT,'edf8ff')
        route(m,[(s*.051,.763,-2.174),(s*.675,.769,-2.146),(s*.839,.806,-2.065),(s*.901,.823,-1.936)],.038,LIGHT,'e32619')
    for i in range(2,6):
        z,w,b,t=sections[i];z2,w2,b2,t2=sections[i+1]
        for side in [-1,1]:
            vals=[(0,t+.046,z),(0,t2+.046,z2),(side*w2,t2+.008,z2),(side*w,t+.008,z)]
            if side<0:vals.reverse()
            m.face(vals,PAINT,color)
    m.box(0,.387,2.109,1.28,.158,.059,SOLID,rubber)
    m.box(0,.28,-2.076,1.49,.119,.147,SOLID,rubber)
    m.box(0,.478,-2.172,.465,.154,.025,SOLID,'60a981')
    m.box(0,.480,2.144,.465,.154,.025,SOLID,'60a981')
    m.box(0,.684,2.14,.13,.025,.012,METAL,'bac1be')
    m.save(carname)

def wheel():
    m=Model()
    for c,r in [(0,.268),(-.049,.249),(.049,.249)]:
        m.ring((c,0,0),X,r,.085,SOLID,'1c1c1f',32,9)
    m.pipe((-.106,0,0),(.106,0,0),.244,DARKMETAL,'444b50',32)
    for s in [-1,1]:
        m.ring((s*.11,0,0),X,.232,.012,METAL,'bfc2c6',32,6)
        m.pipe((s*.106,0,0),(s*.133,0,0),.067,METAL,'929698',13)
        for i in range(10):
            a=tau*i/10
            m.bar((s*.114,0,0),(s*.117,.23*cos(a),.23*sin(a)),.024,.037,METAL,'c5cbcb')
    m.save('wheel')

def glider():
    m=Model()
    white='f7edda';red='e64c2b';dark='295375'
    tip=[(-1.56,.045,.035),(-1.43,.064,.052),(-1.05,.076,.062),(-.52,.104,.098),(-.15,.149,.16),(.25,.192,.196),(.61,.16,.174),(.88,.095,.116),(1.,.02,.025)]
    loft(m,[oval((0,.008-z*.023),w,h,z,20) for z,w,h in tip],PAINT,white,cap=True)
    lamp=[(-.1,.06,.105),(.06,.127,.147),(.37,.151,.15),(.53,.117,.131),(.647,.048,.073)]
    loft(m,[oval((0,.127),w,h,z,16) for z,w,h in lamp],PAINT,'214767',cap=True)
    for sign in [-1,1]:
        # Airfoil stations with washout, slight dihedral and curved tip fences.
        f=[]
        stations=[(0,.303,.10,0.),(.86,.248,.06,.045),(1.68,.173,.014,.113),(2.08,.105,-.052,.172),(2.22,.065,-.094,.23),(2.27,.038,-.126,.32)]
        for u,c,z,y in stations:
            f.append([(u*sign,y+c*(.081*sin(k*tau/14)+.022),z+c*cos(k*tau/14)) for k in range(14)])
        for j in range(5):
            loft(m,f[j:j+2],PAINT,[white,white,red,white,dark][j],flip=sign>0)
        for x,z in [(.96,.065),(1.42,.026)]:
            m.bar((sign*x,.067+(x-.65)*.086,z+.13),(sign*(x+.12),.078+(x-.65)*.086,z-.16),.023,.006,PAINT,dark)
        m.box(sign*.33,.121,-1.414,.65,.044,.208,PAINT,white,yaw=-sign*.15)
        m.box(sign*.609,.128,-1.461,.118,.05,.18,PAINT,red,yaw=-sign*.15)
        m.pipe((sign*.14,0,.445),(sign*.154,-.011,-.51),.021,PAINT,red)
    fin=Polygon([(-1.54,.03),(-1.611,.481),(-1.395,.481),(-1.06,.033)])
    from sculpture import relief
    relief(m,fin,-.025,.025,red,lambda a,b,c:(-c,b,a),PAINT)
    m.box(0,.372,-1.48,.056,.081,.195,PAINT,white)
    m.save('glider')

if __name__=='__main__':
    bike();backpack();wheel()
    for k,c in [('ev','4d8b97'),('pearl','ebe9e1'),('coffee','954c3f'),('black','373d4b')]:auto(k,c)
    glider()

