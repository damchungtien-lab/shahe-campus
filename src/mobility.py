"""Serviceable traffic interiors, separate doors and small electric vehicles.
One vehicle in world space keeps its plate, wheel angles and paint between
NPC simulation, player control and parking. The side nearest local +X is left.
"""
from transport import *
from pathlib import Path

COLORS={'ev':'4d8b97','pearl':'ebe9e1','coffee':'954c3f','black':'373d4b'}
RUBBER='222930'
TRIM='aeada4'
TINT='4b7082'
def pane(m,points):m.face(points,1,TINT,kind=FLORA)
def sideglass(m,s,shape):
    v=[(s*x,y,z) for x,y,z in shape]
    pane(m,v if s==1 else v[::-1])

def car(carname,color):
    m=Model();door=Model()
    pivot=(.904,0.,.876)
    door.transform(mul(pivot,-1))
    stations=np.array([[-2.16,.66,.34,.821],[-2.06,.847,.227,.88],[-1.79,.925,.207,.939],
        [-1.32,.94,.193,.958],[-.74,.923,.163,.929],[.32,.917,.167,.881],
        [.94,.926,.166,.864],[1.32,.935,.21,.852],[1.82,.90,.215,.766],[2.07,.79,.286,.676],[2.135,.561,.42,.615]])
    start=-.129;end=pivot[2]
    zs=np.unique(np.concatenate([[start,end,-1.09,-.94,.955],stations[:,0],np.linspace(-2.16,2.135,38),*[u+.395*np.sin(np.linspace(-pi/2,pi/2,18)) for u in (-1.33,1.33)]]))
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
    # Keep the arched body skin and split the moving front-left door at seams.
    # Omit the old horizontal skin across the knees and the second row.
    def normal(i,j):
        u=sub(rings[i][(j+1)%18],rings[i][(j-1)%18])
        v=sub(rings[min(i+1,len(zs)-1)][j],rings[max(i-1,0)][j])
        return unit(cross(u,v))
    for i in range(len(zs)-1):
        z=.5*(zs[i]+zs[i+1])
        for j in range(18):
            k=(j+1)%18
            pts=[rings[i][j],rings[i][k],rings[i+1][k],rings[i+1][j]]
            xx=sum(p[0] for p in pts)*.25;yy=sum(p[1] for p in pts)*.25
            if -1.09<z<.955 and abs(xx)<.803 and yy>.76:continue
            target=door if start<z<end and xx>.74 and yy>.224 else m
            ns=[normal(i,j),normal(i,k),normal(i+1,k),normal(i+1,j)]
            target.face(pts,PAINT,color,ns=ns)
    m.face(rings[0][::-1],PAINT,color);m.face(rings[-1],PAINT,color)
    # Curved glazed cabin with real sightlines, interior lining and door seals.
    sections=[(-1.77,.827,.956,.971),(-1.51,.789,.998,1.209),(-1.21,.726,.98,1.396),(-.98,.713,.967,1.461),
              (-.57,.704,.944,1.48),(-.129,.685,.92,1.492),(.31,.682,.911,1.447),(.62,.714,.909,1.286),
              (.876,.768,.893,1.108),(1.163,.83,.871,.903)]
    for i in range(len(sections)-1):
        z,w,b,t=sections[i];z2,w2,b2,t2=sections[i+1]
        for s in [-1,1]:
            section=[(0,t+.049,z),(0,t2+.049,z2),(s*w2,t2+.008,z2),(s*w,t+.008,z)]
            if s<0:section.reverse()
            if i in (0,1,6,7,8):pane(m,section)
            else:
                m.face(section,PAINT,color)
                m.face([(x,y-.049,v) for x,y,v in section[::-1]],16,'978881')
            a=door if s>0 and 5<=i<8 else m
            sideglass(a,s,[(.858,b-.019,z),(w,t-.012,z),(w2,t2-.012,z2),(.858,b2-.019,z2)])
            a.pipe((s*w,t-.018,z),(s*w2,t2-.018,z2),.031,PAINT,color,8)
            a.pipe((s*.86,b+.01,z),(s*.86,b2+.01,z2),.014,METAL,TRIM,6)
    for s in [-1,1]:
        for i in [1,5,8]:
            z,w,b,t=sections[i]
            m.bar((s*.867,b,z),(s*w,t-.018,z),.065 if i==5 else .083,.068,PAINT,RUBBER if i==5 else color)
        route(m,[(s*.864,1.,-1.69),(s*.78,1.28,-1.46),(s*.726,1.42,-1.20)],.067,PAINT,color)
        route(m,[(s*.873,.88,1.08),(s*.75,1.24,.704),(s*.681,1.42,.331)],.04,PAINT,color)
        front=door if s>0 else m
        front.bar((s*.861,.915,-.101),(s*.687,1.46,-.101),.027,.027,PAINT,RUBBER)
        for z in [-.946,.01]:
            obj=front if z>0. else m
            obj.box(s*.937,.80,z,.034,.036,.215,METAL,TRIM)
        for z in [-1.1,-.129,.887]:
            w=fn(z)[0]
            m.bar((s*(w+.008),.369,z),(s*(w-.011),.867,z-.05),.014,.012,SOLID,RUBBER)
        m.box(s*.885,.206,0,.083,.087,1.89,SOLID,RUBBER)
        # Interior side trim and a raised kick plate.
        m.box(s*.838,.547,-.62,.092,.732,.97,PAINT,'343a40')
        front.box(s*.835,.563,.375,.105,.642,.987,PAINT,'31383e')
        front.box(s*.759,.657,.317,.099,.065,.57,16,'625d55')
        front.box(s*.762,.756,.479,.061,.041,.174,METAL,'d0cab8')
        for car_z in [-1.33,1.33]:
            path=[(s*(fn(car_z+.39*sin(a))[0]+.003),.344+.389*cos(a),car_z+.39*sin(a)) for a in np.linspace(-pi*.5,pi*.5,17)]
            route(m,path,.024,SOLID,'282d2e',5)
        front.pipe((s*.83,.99,.692),(s*1.006,1.053,.671),.029,METAL,'2d3438')
        front.ball((s*1.023,1.066,.67),(.126,.057,.082),PAINT,color,12,7)
        front.ball((s*1.023,1.067,.621),(.11,.046,.023),METAL,'758587',12,7)
        route(m,[(s*.312,.666,2.102),(s*.674,.704,2.046),(s*.833,.728,1.898),(s*.899,.754,1.649)],.048,PAINT,'394953')
        route(m,[(s*.308,.675,2.136),(s*.682,.721,2.078),(s*.866,.756,1.912),(s*.914,.783,1.643)],.021,NIGHT,'edf8ff')
        # Two slim ribbons run inside the darker outer lamp casing.
        route(m,[(s*.014,.759,-2.168),(s*.669,.765,-2.15),(s*.839,.806,-2.076),(s*.906,.823,-1.936)],.040,DARKMETAL,'47191b')
        for tier in [.0,.026]:
            route(m,[(s*.026,.749+tier,-2.210),(s*.675,.757+tier,-2.192),(s*.860,.796+tier,-2.103),(s*.933,.815+tier,-1.936)],.009,LIGHT,'ef3224',7)
        route(m,[(s*.281,.642,-2.164),(s*.667,.646,-2.157),(s*.837,.693,-2.07),(s*.92,.757,-1.891)],.012,METAL,'84959a',6)
        route(m,[(s*.64,.573,-2.167),(s*.75,.54,-2.138),(s*.769,.373,-2.132),(s*.672,.344,-2.164)],.011,DARKMETAL,'475757',6)
        rounded(m,s*.596,.307,-2.167,.186,.036,.063,PAINT,'912320',.012)
        m.box(s*.525,.47,-2.164,.156,.018,.013,METAL,'97a2ab')
        # Quarter panel and the lower bumper corners.
        route(m,[(s*.533,.231,-2.149),(s*.783,.246,-2.069),(s*.883,.232,-1.886),(s*.886,.208,-1.776)],.044,DARKMETAL,'242731')
        route(m,[(s*.428,.318,2.144),(s*.645,.349,2.092),(s*.768,.397,2.047),(s*.88,.42,1.842)],.023,DARKMETAL,'34383a',7)
        m.bar((s*.585,.401,2.144),(s*.729,.443,2.079),.018,.014,NIGHT,'f7f1ed')
        m.pipe((s*.207,.54,-2.184),(s*.207,.54,-2.19),.007,METAL,'cccec2',7)
        # Cushions, seat side bolsters and head rests.
        for z in [.012,-.774]:
            u=s*.391
            rounded(m,u,.347,z+.11,.616,.156,.579,16,'484844',.046)
            rounded(m,u,.614,z-.166,.614,.604,.122,16,'524e47',.062)
            rounded(m,u,1.03,z-.177,.322,.23,.131,16,'484747',.051)
            for ss in [-1,1]:
                m.box(u+ss*.245,.681,z-.084,.056,.432,.058,PAINT,'302f31')
                m.box(u+ss*.097,.898,z-.169,.025,.22,.022,METAL,'77878c')
    m.box(0,.218,0.,1.74,.061,2.418,SOLID,'2f3031')
    rounded(m,0,.716,.789,1.67,.307,.43,PAINT,'353c42',.069)
    m.box(.386,.836,.539,.352,.173,.069,PAINT,'10272f')
    m.box(.003,.81,.557,.315,.222,.074,-22,'577c8e')
    rounded(m,0,.432,.136,.218,.287,.76,16,'4a4847',.022)
    m.pipe((.39,.774,.57),(.39,.876,.426),.047,METAL,'454348',8)
    m.ring((.39,.876,.426),(.0,.491,-.87),.171,.019,PAINT,'2b3031',24,6)
    m.box(.39,.868,.43,.299,.05,.04,METAL,'656767')
    m.box(0,.387,2.109,1.28,.158,.059,SOLID,RUBBER)
    rounded(m,0,.274,-2.081,1.46,.149,.199,DARKMETAL,'282d32',.056)
    rounded(m,0,.418,-2.153,.586,.206,.026,DARKMETAL,'333d41',.012)
    rounded(m,0,.217,-2.129,1.273,.036,.106,METAL,'788485',.014)
    rounded(m,0,.588,-2.164,.396,.048,.032,PAINT,'1b2225',.013)
    m.box(0,.571,-2.175,.292,.012,.021,NIGHT,'ffedc4')
    for j in range(-4,5):
        m.box(j*.108,.276,-2.179,.033,.072,.017,SOLID,'161720')
    for s in [-1,1]:
        m.bar((.0,.649,-2.185),(s*.087,.690,-2.173),.022,.013,METAL,'dbd9d1')
        m.bar((.0,.648,-2.185),(s*.036,.692,-2.178),.018,.011,METAL,'dbd9d1')
    # Lip at the rear window, roof accent and short radio fin.
    rounded(m,0,1.46,-1.158,1.464,.057,.193,PAINT,color,.026)
    m.box(0,1.464,-1.247,.636,.022,.037,PAINT,'692c2c')
    m.ball((.0,1.516,-.745),(.048,.052,.14),PAINT,color,10,5)
    for y in [.343,.375,.407,.439]:
        m.box(0,y,2.141,1.232,.012,.027,PAINT,'373c3c')
    m.box(0,.478,-2.172,.465,.154,.025,SOLID,'60a981')
    m.box(0,.480,2.144,.465,.154,.025,SOLID,'60a981')
    m.box(0,.684,2.14,.13,.025,.012,METAL,'bac1be')
    m.save(carname);door.save(carname+'_door')

def shuttle():
    m=Model();door=Model();leaf=Model()
    shell='e9e7e1';accent='145075';ink='20292c';lamp='f5ebd1'
    door.transform((-1.107,0.,-2.485))
    rounded(m,0,.343,0,2.19,.318,5.72,PAINT,shell,.117)
    m.box(0,.501,0,2.178,.069,5.67,-21,'414746')
    rounded(m,0,2.445,0,2.194,.235,5.742,PAINT,shell,.12)
    rounded(m,0,2.56,-.21,2.11,.147,5.11,METAL,'bec4c2',.078)
    rounded(m,0,2.71,-.69,1.58,.193,2.82,PAINT,'cccec8',.05)
    for x in (-.49,0,.49):m.pipe((x,2.79,-.51),(x,2.828,-.51),.223,METAL,'5e6b6b',11)
    for s in [-1,1]:
        for t in range(5):
            z=(t-2)*1.05
            if s<0 and t in [1,4]:
                # Leave real gaps for the independently sliding curb doors.
                m.box(-1.082,.48,z,.13,.061,1.05,METAL,'82909c')
                m.box(-1.12,.48,z,.047,.042,1.047,PAINT,'e6b142')
                for sz in (-1,1):
                    m.box(-1.121,1.421,z+sz*.519,.073,1.882,.043,PAINT,ink)
                continue
            a=door if s==1 and t==4 else m
            a.box(s*1.082,.813,z,.091,.742,1.047,PAINT,shell)
            a.box(s*1.131,.651,z,.025,.532,1.049,PAINT,accent)
            a.box(s*1.139,.972,z,.027,.073,1.049,PAINT,'49afbc')
            a.box(s*1.108,1.79,z-.51,.062,1.274,.074,METAL,ink)
            a.box(s*1.111,1.223,z,.059,.108,1.046,METAL,ink)
            a.box(s*1.116,2.02,z,.046,.055,1.051,METAL,'142c38')
            a.box(s*1.119,1.289,z+.375,.015,.35,.054,METAL,'516b77')
            sideglass(a,s,[(1.106,1.205,z-.51),(1.106,2.389,z-.51),(1.106,2.389,z+.523),(1.106,1.205,z+.523)])
            if s>0 and t==4:
                a.box(1.15,1.129,1.78,.061,.06,.21,METAL,'afb8b5')
        for e in [-1,1]:
            m.box(s*1.046,1.412,e*2.722,.181,2.058,.319,PAINT,shell)
        if s<0:
            for u in [-.237,.237]:
                leaf.box(0,1.385,u,.045,1.891,.041,METAL,ink)
            for y in [.48,1.16,2.316]:
                leaf.box(.0,y,0,.045,.081,.49,METAL,ink)
            leaf.box(.0,.818,.0,.027,.629,.44,PAINT,accent)
            leaf.box(-.027,.958,.0,.013,.061,.438,PAINT,'49afbc')
            leaf.box(-.026,1.177,.0,.024,.023,.385,METAL,'dcb642')
            sideglass(leaf,-1,[(0,1.18,-.22),(0,2.312,-.22),(0,2.312,.22),(0,1.18,.22)])
            for v in [-1.05,2.1]:
                m.box(-1.145,.324,v,.323,.056,1.028,METAL,'5a6b73')
                m.box(-1.302,.335,v,.018,.039,.985,PAINT,'f4bc41')
                m.box(-1.148,2.325,v,.15,.121,1.11,PAINT,ink)
                m.box(-1.231,2.327,v,.026,.05,.76,LIGHT,'ffde8c')
        obj=door if s>0 else m
        m.bar((s*.987,2.17,2.52),(s*1.31,2.24,2.67),.062,.083,METAL,ink)
        m.box(s*1.3,2.,2.67,.153,.437,.2,PAINT,ink)
        for z in [-1.66,1.66]:
            m.pipe((s*1.089,.373,z),(s*1.147,.373,z),.41,SOLID,'1a1d22',16)
        m.box(0,.747,s*2.798,2.152,.814,.163,PAINT,shell)
        pane(m,[(-1.,1.1,s*2.867),(1.,1.1,s*2.867),(1.,2.357,s*2.867),(-1.,2.357,s*2.867)])
        m.box(0,2.27,s*2.922,1.81,.29,.066,SOLID,'17242d')
        m.box(0,.539,s*2.862,1.894,.39,.101,PAINT,accent)
        m.box(0,.514,s*2.919,.55,.206,.033,SOLID,'62a573')
        for si in [-1,1]:
            m.box(si*.802,.85,s*2.881,.31,.17,.063,LIGHT,lamp if s>0 else 'df412d')
            m.box(si*.802,.753,s*2.887,.27,.04,.06,PAINT,'ce8739')
        for j in range(5):
            u=s*.631;v=1.82-j*.957
            if s<0 and j in [0,3]:continue
            m.box(u,.741,v,.129,.477,.438,METAL,'46565c')
            m.box(u,.856,v,.61,.126,.553,16,'356a7f')
            m.box(u,1.121,v-.232,.61,.62,.107,16,'366d89')
            m.box(u,1.43,v-.226,.657,.091,.118,PAINT,'c2c8ae')
            if j%2==1:m.pipe((s*.277,.53,v-.21),(s*.277,2.38,v-.21),.022,PAINT,'d7ae40',8)
        m.box(s*.597,2.293,0.,.061,.032,5.39,LIGHT,'ffe7a5')
    for j in [-1,1]:m.bar((j*.33,1.19,2.933),(j*.33+.38,1.29,2.933),.032,.017,METAL,ink)
    m.box(.504,1.061,2.61,1.07,.401,.226,PAINT,'3c464c')
    # Rotating steering rim, thumb pads, switches and backlit dash binnacle.
    wheel=Model()
    wheel.ring((0,0,0),Z,.209,.019,PAINT,'202729',66,10)
    wheel.ring((0.,0.,-.003),Z,.199,.005,METAL,'84908d',52,6)
    wheel.box(0,.204,-.019,.029,.024,.005,PAINT,'a58453')
    for s in [-1,1]:
        wheel.bar((s*.058,.0,.005),(s*.205,.019,.0),.053,.028,PAINT,'252c31')
        wheel.bar((s*.036,-.021,.005),(s*.07,-.189,.0),.032,.023,METAL,'9aa5a8')
        for n in range(3):
            wheel.box(s*(.109+.019*n),.006,-.012,.015,.029,.005,PAINT,'121720')
            wheel.box(s*(.109+.019*n),.009,-.015,.007,.003,.002,LIGHT,'b0c2bb')
    wheel.ball((0,0,-.012),(.107,.071,.045),PAINT,'343b40',24,14)
    wheel.ring((0,0,-.055),Z,.028,.0021,METAL,'d7e1dc',26,5)
    wheel.bar((-.015,-.005,-.058),(.015,.005,-.058),.0039,.004,METAL,'d7e1dc')
    wheel.save('shuttle_steer')
    m.box(.61,1.336,2.648,.648,.184,.195,PAINT,'1d252b')
    m.box(.61,1.341,2.543,.598,.153,.021,SOLID,'12252e')
    for j in [-1,1]:
        x=.61+j*.193
        for n in range(17):
            a=n*pi/12.-pi/6
            m.bar((x+.051*cos(a),1.33+.051*sin(a),2.531),
                (x+.061*cos(a),1.33+.061*sin(a),2.531),.002,.0027,LIGHT,'f5bc76' if n<3 else 'afcfca')
        m.bar((x,1.33,2.529),(x-.029*j,1.37,2.529),.004,.004,LIGHT,'e76a55')
    m.box(.148,1.416,2.531,.216,.148,.037,PAINT,'202930')
    m.box(.148,1.418,2.509,.188,.121,.008,SOLID,'143643')
    for n in range(4):
        m.pipe((.087+n*.038,1.418,2.501),(.087+n*.038,1.418,2.503),.009,LIGHT,'8bdbc6',10)
    m.bar((.086,1.417,2.503),(.204,1.417,2.503),.004,.004,LIGHT,'8bdbc6')
    for dx in [-1,1]:
        for n in range(7):m.box(.611+.376*dx,1.142+n*.014,2.488,.115,.006,.036,PAINT,'141c1d')
    m.pipe((.616,1.146,2.57),(.616,1.368,2.338),.052,METAL,ink)
    # Standee rail and loops. The right aisle is clear at both doors.
    m.pipe((.07,2.215,-2.09),(.07,2.215,1.866),.019,METAL,'d8ba77',9)
    for j in range(6):
        v=-1.644+j*.612
        m.pipe((.07,2.211,v),(.07,2.063,v),.012,PAINT,'272c2a',6)
        m.ring((.07,2.,v),X,.058,.009,PAINT,'ffba51',13,5)
    for j in range(4):
        m.box(.45+j*.1,1.266,2.536,.066,.023,.121,LIGHT,'70b2aa')
    m.save('shuttle');door.save('shuttle_door');leaf.save('shuttle_leaf')


def scooter(id_,paint='f3cca2',basket=True):
    m=Model();gray='54686e';trim='cccfca';seat='3d4143'
    # Step-through battery frame, deck and saddle. Seat and bar coordinates
    # are the same contact targets as Person's scooter rig.
    rounded(m,0,.233,.0,.386,.146,.753,PAINT,paint,.062)
    rounded(m,0,.309,.012,.365,.032,.591,SOLID,'464748',.011)
    for i in [-3,-2,-1,0,1,2,3]:m.box(i*.044,.329,.023,.014,.013,.47,METAL,'6c7370')
    rounded(m,0,.491,-.351,.398,.551,.436,PAINT,paint,.111)
    rounded(m,0,.638,-.511,.384,.209,.463,PAINT,paint,.099)
    rounded(m,.0,.789,-.372,.371,.143,.647,SOLID,seat,.063)
    rounded(m,.0,.749,-.374,.38,.031,.649,METAL,trim,.013)
    m.box(0,.625,-.757,.241,.067,.044,LIGHT,'eb4b33')
    m.box(0,.523,-.749,.173,.105,.036,PAINT,'5ab29c')
    for s in [-1.,1.]:
        m.pipe((s*.099,.268,-.546),(s*.093,.334,-.205),.037,METAL,gray,9)
        m.pipe((s*.105,.442,-.526),(s*.102,.722,-.412),.031,METAL,trim,9)
        m.pipe((s*.109,.282,.567),(s*.099,.71,.39),.033,METAL,trim,10)
        m.pipe((s*.116,.26,.569),(s*.104,.517,.461),.047,METAL,gray,10)
        m.box(s*.198,.561,-.364,.035,.089,.316,PAINT,gray)
        for j in range(3):m.box(s*.219,.581,-.43+j*.065,.018,.032,.036,LIGHT,'88e4d8')
        m.ball((s*.184,.606,-.68),(.063,.047,.066),PAINT,'d5753d',8,5)
        route(m,[(s*.161,.679,-.61),(s*.161,.854,-.754),(.0,.86,-.766)],.015,METAL,gray,6)
    # Painted front shield and steering column.
    route(m,[(0,.251,.265),(0,.389,.477),(0,.857,.346),(0,1.08,.34)],.072,METAL,gray,9)
    rounded(m,0,.595,.383,.396,.543,.167,PAINT,paint,.068)
    rounded(m,0,1.023,.397,.354,.211,.205,PAINT,paint,.083)
    m.pipe((0,1.03,.478),(0,1.03,.525),.089,METAL,trim,16)
    m.pipe((0,1.03,.528),(0,1.03,.545),.073,NIGHT,'fbffe1',16)
    for s in [-1.,1.]:
        route(m,[(0,1.049,.343),(s*.176,1.061,.344),(s*.227,1.061,.302),(s*.353,1.057,.266)],.021,METAL,trim,9)
        m.pipe((s*.226,1.062,.303),(s*.365,1.057,.265),.028,SOLID,seat,9)
        route(m,[(s*.167,1.103,.389),(s*.223,1.207,.369),(s*.302,1.254,.327)],.009,METAL,gray,6)
        m.ball((s*.313,1.268,.329),(.073,.043,.024),METAL,'303a43',10,6)
        m.ball((s*.313,1.268,.31),(.069,.041,.014),METAL,'a4bec8',10,6)
    if basket:
        m.box(0,.692,.624,.424,.041,.331,METAL,gray)
        for j in range(5):
            ht=.718+j*.058
            for s in [-1,1]:
                m.pipe((s*.212,ht,.472),(s*.212,ht,.797),.008,METAL,gray,5)
                m.pipe((-.212,ht,.633+s*.164),(.212,ht,.633+s*.164),.008,METAL,gray,5)
        for j in [-2,-1,0,1,2]:
            m.pipe((j*.106,.694,.799),(j*.106,.951,.799),.008,METAL,gray,5)
            for s in [-1,1]:m.pipe((s*.213,.694,.634+j*.081),(s*.213,.951,.634+j*.081),.008,METAL,gray,5)
    for z in [-.542,.566]:
        for k in range(15):
            def arc(j):return (.0,.269+.298*cos((j-7)*.14),z+.297*sin((j-7)*.14))
            m.bar(arc(k),arc(k+1),.143,.026,PAINT,paint)
    m.save(id_)
def wheels():
    m=Model()
    m.ring((0,0,0),X,.215,.057,SOLID,'232425',32,8)
    m.ring((0,0,0),X,.175,.033,METAL,'b4b7ba',28,7)
    m.pipe((-.082,0,0),(.082,0,0),.073,METAL,'899092',13)
    for x in [-.049,.049]:
        m.pipe((x-.011,0.,0.),(x+.011,0.,0.),.079,METAL,'495155',14)
        for i in range(6):
            a=i*tau/6
            m.bar((x*.56,.071*cos(a),.071*sin(a)),(x*.56,.174*cos(a+.15),.174*sin(a+.15)),.026,.037,METAL,'696f71')
    m.save('scoot_wheel')
def kit():
    for name,color in COLORS.items():car(name,color)
    shuttle()
    scooter('scooter','86bfb6')
    scooter('scooter_cream','f1dfb7',False)
    wheels()
if __name__=='__main__':
    import sys,transport
    if '--preview' in sys.argv:
        transport.DEST=Path('.cache/newvehicles')
        transport.DEST.mkdir(exist_ok=True)
    kit()

