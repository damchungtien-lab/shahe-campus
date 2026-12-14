"""Bespoke equipment and furniture for the open building set.
All objects are built here in local metres. +Z is the front of the item.
"""
from transport import Model,rounded,route,loft
from mesh import *
from reading import kit as reading_kit
import contextlib, io

def case(m,w=2.,d=.61,h=1.1,c='e3ded3',doors=3):
    m.box(0,h/2,0,w,h,d,16,c)
    m.box(0,h,.0,w+.071,.057,d+.1,-18,'e7e0cc')
    m.box(0,.056,0,w+.018,.092,d+.019,METAL,'4e5757')
    for j in range(doors):
        t=(j+.5)*w/doors-w/2
        m.box(t,h*.51,d*.5,w/doors-.017,h-.158,.031,11,'e4bea5')
        m.box(t+.04,h-.135,d*.5+.027,.184,.035,.036,METAL,'bebbb4')

def chair(m,x=0.,z=0.,color='58666d'):
    for a in [-1,1]:
        for b in [-1,1]:
            m.pipe((x+a*.207,.024,z+b*.209),(x+a*.181,.433,z+b*.18),.017,METAL,'51585e',6)
        m.pipe((x+a*.197,.42,z-.21),(x+a*.197,.821,z-.252),.019,METAL,'41464c',6)
    rounded(m,x,.434,z,.487,.061,.472,PAINT,color,.025)
    for k in range(2):rounded(m,x,.684+k*.11,z-.243,.476,.092,.039,PAINT,color,.014)

def classroom():
    m=Model()
    for n in [-1,1]:
        x=n*.696
        m.box(x,.052,0,.078,.074,.557,METAL,'50585a')
        m.box(x,.413,0,.077,.703,.077,METAL,'65716e')
        m.box(x,.72,0,.059,.052,.574,METAL,'515850')
    m.box(0,.548,.222,1.42,.282,.036,16,'c7c3a6')
    rounded(m,0,.776,0,1.62,.062,.584,11,'ffdeb1',.019)
    for k in [-1,1]:
        m.box(k*.388,.814,.0,.302,.018,.211,-18,'f9faf1',k*.18)
        for i in range(6):m.box(k*.388,.824,.017*i-.025,.214-i*.016,.001,.004,0,'756a6c')
        m.box(k*.61,.819,-.019,.018,.014,.15,PAINT,'39668c',.26)
        chair(m,k*.404,-.563,'a4a994')
    m.save('lesson')
    m=Model()
    m.box(0,1.476,0,4.85,1.81,.13,METAL,'949d95')
    for i in [-1,1]:
        m.box(i*1.21,1.47,.074,2.365,1.735,.054,SOLID,'21443d')
    # A sine curve and a rotated ellipse in chalk.
    for j in range(6):
        v=1.99-j*.201
        for k in range(5):
            x=-2.11+k*.292
            col=['f9ebdb','fae98e','baeae9'][j%3]
            m.box(x,v,.112,.128+.057*cos(k),.012,.006,SOLID,col)
            if k in (2,4):m.box(x,v,.112,.012,.104,.006,SOLID,col)
    for i in range(2):
        path=[]
        for j in range(49):
            t=j/48
            x=.29+t*1.78 if not i else 1.18+cos(t*tau)*.52
            v=1.42+sin(t*tau)*.46 if not i else 1.42+.28*sin(t*tau+.55)
            path.append((x,v,.112))
        route(m,path,.009,SOLID,'e3d19c' if i else 'faf3de',4)
    m.box(1.17,1.43,.108,1.99,.014,.01,SOLID,'d9e8dd')
    m.box(1.17,1.43,.108,.014,1.38,.01,SOLID,'d9e8dd')
    m.box(0,.56,.19,4.96,.046,.24,METAL,'969c93')
    for i in [-1,1]:m.box(i*1.65,.613,.19,.212,.06,.113,11,'c3b590')
    m.save('board')
    m=Model()
    m.box(0,.495,0,1.333,.916,.779,16,'b3afa5')
    for s in [-1,1]:m.box(.65*s,.541,0,.084,1.072,.799,11,'bf8d62')
    m.box(0,1.041,0,1.49,.056,.88,11,'d9aa7c')
    m.box(0,.68,.398,.545,.291,.031,METAL,'324957')
    route(m,[(-.4,1.07,0),(-.4,1.36,0),(-.4,1.49,-.16)],.013,METAL,'272832')
    m.pipe((-.4,1.49,-.16),(-.4,1.54,-.19),.024,PAINT,'252525',8)
    m.save('lectern')

def bed(single=False,clinic=False):
    m=Model()
    W=1.46 if single else 1.04
    hue='7f9998' if clinic else '858b86'
    if not single and not clinic:
        for s in [-1,1]:
            for e in [-1,1]:m.box(s*.48,.92,e*.988,.061,1.84,.061,METAL,hue)
        m.box(-.411,.907,-.35,.81,1.81,.78,11,'e3cca4')
        m.box(.013,.997,-.35,.058,1.531,.745,16,'e2e4df')
        m.box(.063,1.01,-.211,.042,.182,.037,METAL,'5d686d')
        m.box(0,.786,.529,1.01,.048,.792,11,'e9ccaf')
        m.box(0,.844,.459,.368,.05,.26,16,.81)
        m.box(-.17,.957,.687,.42,.294,.041,METAL,'2f363e')
        for z in [-.69,-.30]:
            m.pipe((.595,.036,z),(.48,1.77,z),.024,METAL,'82929e',7)
        for i in range(6):
            m.pipe((.584-i*.019,.215+i*.26,-.68),(.584-i*.019,.215+i*.26,-.298),.021,METAL,hue,6)
    top=.50 if single or clinic else 1.729
    if single or clinic:
        m.box(0,.233,0,W-.08,.43,1.88,METAL if clinic else 11,'928e82')
        m.box(0,.556,-1.01,W,1.108,.081,11,'a1856c')
    m.box(0,top-.034,0,W,.091,2.05,11,'b9a78e')
    rounded(m,0,top+.106,0,W-.03,.194,1.984,16,'ebe8dd',.087)
    rounded(m,0,top+.22,.19,W+.01,.17,1.59,16,'e3eff1' if clinic or single else '8ea4b8',.083)
    rounded(m,0,top+.289,-.636,W*.72,.186,.415,16,'fae8d0',.073)
    rounded(m,0,top+.282,.609,W+.015,.071,.435,16,'9acfd2' if clinic else ('ad7148' if single else '516889'),.034)
    if not single:
        for s in [-1,1]:
            m.pipe((s*.505,top+.42,-.091),(s*.505,top+.42,.95),.024,METAL,hue,6)
            for z in [-.08,.44,.92]:m.pipe((s*.505,top,z),(s*.505,top+.42,z),.018,METAL,hue,6)
    m.save('daybed' if clinic else 'room_bed' if single else 'loft_bed')

def food():
    m=Model()
    case(m,3.,.99,.97,'d7dcdb',5)
    for s in [-1,1]:
        m.box(s*1.435,1.76,-.38,.084,1.539,.084,METAL,'2f444b')
        m.box(s*1.44,1.279,.423,.044,.58,.05,METAL,'536269')
    m.box(.0,2.223,-.38,2.93,.534,.156,PAINT,'263c41')
    m.box(.0,2.49,-.38,3.03,.069,.39,11,'dbc8a3')
    m.box(.0,1.62,.091,3.04,.088,.931,METAL,'887962')
    m.box(.0,1.557,.177,2.85,.03,.112,LIGHT,'ffdbae')
    rng=random.Random(1311)
    for k in range(5):
        x=(k-2)*.55
        m.box(x,2.233,-.294,.478,.326,.023,LIGHT,'fce0aa')
        for j in range(3):m.box(x,2.32-j*.073,-.278,.29-.04*j,.041,.021,SOLID,'677065')
        m.box(x,1.057,.092,.497,.095,.64,METAL,'b6ae95')
        for j in range(16):
            a,b=rng.uniform(-.15,.15),rng.uniform(-.20,.20)
            c=['ad5844','678643','dda14f','d7caab','7e613b'][k]
            m.box(x+a,1.122+rng.uniform(0,.033),.081+b,.136,.089,.18,PAINT,shade(c,rng.uniform(.82,1.16)),rng.random()*3.)
    m.save('food_bar')
    m=Model()
    for s in [-1,1]:
        for j in [-1,1]:
            m.box(s*.72,.399,j*.263,.071,.72,.071,METAL,'4b5357')
        m.box(.0,.46,s*.862,1.85,.111,.39,11,'e4bc7a')
        for i in [-1,1]:m.box(i*.66,.226,s*.862,.073,.446,.311,METAL,'4a5c61')
    m.box(.0,.773,.0,1.923,.073,1.059,11,'f3d8a8')
    for k in [-1,1]:
        m.box(k*.36,.824,k*.244,.534,.031,.355,METAL,'728b8f')
        m.pipe((k*.31,.85,k*.27),(k*.31,.942,k*.27),.069,PAINT,'eff6f7',12,.106)
        m.pipe((k*.31,.928,k*.27),(k*.31,.954,k*.27),.078,SOLID,'f9f1df',12)
        m.pipe((k*.54,.842,k*.25),(k*.54,1.,k*.25),.053,PAINT,'d5673b',10)
    m.save('lunch')

def technical():
    m=Model()
    case(m,2.72,1.184,.90,'e3dfd2',4)
    for x in [-.87,-.14,.7]:
        m.box(x,1.125,0,.693,.381,.614,16,'79878e')
        m.box(x,1.137,.312,.64,.311,.045,METAL,'c3bdaf')
        m.box(x-.066,1.141,.34,.419,.231,.027,PAINT,'102d37')
        for k in range(19):
            m.box(x-.236+.019*k,1.14+.062*cos(k*.735),.356,.018,.019,.01,LIGHT,'7aeac4')
        for z in [-.07,.06]:
            m.pipe((x+.218,1.14+z,.329),(x+.218,1.14+z,.37),.041,PAINT,'303a43',8)
        for i in range(7):m.box(x,1.319,i*.048-.2,.39,.013,.022,DARKMETAL,'414445')
    for s in [-1,1]:
        m.box(s*1.287,1.487,-.42,.062,1.07,.066,METAL,'435962')
    m.box(0,2.,-.423,2.66,.062,.55,11,'c8c2ad')
    m.box(0,1.942,-.341,2.53,.043,.157,LIGHT,'efe8d1')
    m.save('electronics')
    m=Model()
    for x in [-1.47,1.47]:
        m.box(x,.437,0,.284,.874,.91,METAL,'556068')
        m.box(x,.873,0,.44,.074,1.14,PAINT,'d39851')
    def ring(x,r):return [(x,1.447+r*cos(a*tau/18),r*sin(a*tau/18)) for a in range(18)]
    loft(m,[ring(x,r) for x,r in [(-2.44,1.06),(-2.35,1.1),(-1.38,.634),(-.64,.46),(.74,.46),(2.23,.84),(2.414,.834)]],PAINT,'7b9dab',True)
    loft(m,[ring(x,r) for x,r in [(-2.44,1.05),(-1.38,.59),(.74,.43),(2.414,.83)]],DARKMETAL,'485963',True,True)
    for x,r in [(-2.44,1.07),(-1.43,.68),(-.47,.51),(.62,.51),(2.4,.875)]:
        m.ring((x,1.447,.0),X,r,.055,METAL,'f4dd95',26,7)
    for j in range(8):
        a=j*tau/8
        m.bar((2.31,1.447,.0),(2.31,1.447+.779*cos(a),.779*sin(a)),.117,.149,16,'cac2aa')
    m.pipe((2.22,1.447,0),(2.43,1.447,0),.154,METAL,'ded7ad',12)
    m.save('turbine')
    m=Model()
    rng=random.Random(4316)
    for x in [-1.247,1.247]:m.box(x,1.018,0,.049,2.04,.739,METAL,'2e4c5f')
    for j in range(5):
        m.box(0,.07+j*.476,0.,2.574,.056,.76,11,'ddbfa0')
        if j==4:break
        for i in range(6):
            if rng.random()<.14:continue
            x=-1.+i*.408
            h=rng.uniform(.18,.381)
            c=rng.choice(['cea365','976439','d6b689','dcc39f'])
            m.box(x,.097+j*.476+h*.5,.021,.351,h,.517,16,c)
            m.box(x,.103+j*.476+h*.5,.016,.062,h+.006,.54,SOLID,'e9cf9a')
            m.box(x+.057,.115+j*.476+h*.52,.292,.128,.081,.009,SOLID,'f3ebdb')
    m.save('parcels')

def lounge():
    m=Model()
    for s in [-1,1]:
        for b in [-1,1]:m.box(s*.981,.113,b*.318,.06,.226,.061,METAL,'33393c')
    rounded(m,0,.281,0,2.34,.243,.826,16,'5d867f',.08)
    rounded(m,0,.577,-.353,2.34,.663,.242,16,'5d867f',.089)
    for s in [-1,1]:rounded(m,s*1.071,.446,.022,.189,.449,.831,16,'5d867f',.085)
    for j in [-1,0,1]:
        rounded(m,j*.619,.426,.08,.605,.126,.587,16,'6f9288',.048)
        rounded(m,j*.619,.672,-.223,.603,.37,.158,16,'72988b',.051)
    m.save('study_sofa')
    m=Model()
    case(m,2.36,.803,1.03,'c3bcad')
    m.box(.55,1.207,.021,.481,.271,.121,PAINT,'4c595c')
    m.box(.55,1.207,.09,.424,.221,.028,-22,'5c8ba4')
    for i in range(4):m.box(-.38,1.087+i*.048,.152,.41,.036,.26,16,'e6dcc9',i*.13)
    m.save('reception')
def run():
    with contextlib.redirect_stdout(io.StringIO()):
        classroom()
        bed()
        bed(single=True)
        bed(clinic=True)
        food()
        technical()
        lounge()
    print('Class, engineering, canteen, dormitory, office, clinic and logistics kits ready')
if __name__=='__main__':run()

