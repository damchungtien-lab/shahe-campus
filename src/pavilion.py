"""Fictional volunteer coffee pavilion on the green strip by the east courts.
West entry, framed windows. Built in absolute campus metres.
"""
from transport import *
from architecture import Face
PANE=4
FRAME='25413d';OAK='dfb17c';BLACK='202522';WHITE='fff0d8';CREAM='f4e2bd'
def glass(m,x,y,z,w,h,rot):
    axis=(cos(rot)*w,0,-sin(rot)*w)
    m.quad(sub((x,y-h*.5,z),mul(axis,.5)),axis,(0,h,0),SOLID,'96b4ac',kind=PANE)
def mug(m,x,y,z,color='f0daa8',size=.065,hot=False):
    m.pipe((x,y+.006,z),(x,y+.022,z),size*1.47,PAINT,color,16,1.67*size)
    m.pipe((x,y+.021,z),(x,y+.119,z),size*.71,PAINT,color,18,size)
    m.pipe((x,y+.12,z),(x,y+.121,z),size*.915,SOLID,'653b21',16)
    m.ring((x,y+.122,z),Y,size*.89,.002,PAINT,'f3bb7d',22,5)
    m.ring((x+.079,y+.075,z),Z,.034,.008,PAINT,color,14,5)
    if hot:m.extras.setdefault('coffee',[]).append([x,y+.118,z])
def volume(m,x,y,z,w,h,d,color):
    m.box(x,y+h/2,z,w,h,d,PAINT,color)
    m.box(x,y+h/2,z,d*.93,h*.87,w*.99,SOLID,'e6d7b8',pi/2)
    m.box(x-w*.475,y+h/2,z,w*.08,h,d*1.01,PAINT,color)
    for a in [.73,.79]:m.box(x-w*.52,y+h*a,z,.006,.007,d*.79,PAINT,'dec492')
def pendant(m,x,z,top=3.46,y=2.41):
    m.pipe((x,top,z),(x,y,z),.007,METAL,BLACK,6)
    m.pipe((x,y,z),(x,y-.09,z),.039,METAL,'926543',12,.064)
    m.pipe((x,y-.065,z),(x,y-.196,z),.066,METAL,'9a6746',20,.163)
    m.pipe((x,y-.195,z),(x,y-.213,z),.166,METAL,'dca962',20,.166)
    m.ball((x,y-.206,z),(.135,.046,.135),LIGHT,'ffe6b0',15,6)
def chair(m,x,z,angle):
    local=lambda u,y,v:(x+u*cos(angle)+v*sin(angle),y,z+v*cos(angle)-u*sin(angle))
    m.pipe(local(0,.554,0),local(0,.597,0),.221,11,1.2,18)
    for a in [-1,1]:
        for b in [-1,1]:
            m.pipe(local(.168*a,.14,.166*b),local(.112*a,.554,.114*b),.021,METAL,FRAME,7,.018)
        m.pipe(local(.143*a,.43,-.14),local(.164*a,.95,-.191),.016,METAL,FRAME,7)
    m.box(*local(0,.916,-.187),.364,.186,.046,11,1.17,angle)
    m.hit(x,.5,z,.38,.71,.4,angle)
    m.extras['seats'].append([x,.141,z,angle])
def pot(m,x,y,z,scale=1.):
    m.pipe((x,y,z),(x,y+.29*scale,z),.129*scale,PAINT,'ae684c',16,.182*scale)
    m.pipe((x,y+.265*scale,z),(x,y+.3*scale,z),.19*scale,PAINT,'dc975d',16,.19*scale)
    m.pipe((x,y+.3*scale,z),(x,y+.302*scale,z),.17*scale,SOLID,'413325',16)
    for j in range(15):
        th=j*2.4;h=.52+.33*sin(j*1.28)**2;r=.21+.14*cos(j*1.78)
        far=lambda u,v,w:(x+scale*(cos(th)*u-sin(th)*v),y+w*scale,z+scale*(sin(th)*u+cos(th)*v))
        col=['498144','38673a','779453','66994c','72925a'][j%5]
        m.pipe(far(0,0,.3),far(r*.39,0,h),.004*scale,SOLID,'537036',4)
        for side in [-1,1]:
            for step in range(6):
                def leaf(a,b):
                    cut=.071*pow(max(.006,sin(pi*a)),.74)
                    return far(r*(.27+a),cut*b*side,h-.038+.126*sin(a*pi)-.041*a-.023*b)
                a=step/6
                p=[leaf(a,0),leaf(a,1),leaf(a+1/6,1),leaf(a+1/6,0)]
                m.face(p,SOLID,col)
                m.face(p[::-1],SOLID,col)
def pavilion(m):
    x=186.58;z=110.
    m.extras['plots'].append([x,z,8.,12.])
    m.extras['brew']=[189.04,.14,110.9]
    m.box(185.,.028,z,11.57,.198,12.44,11,'cdaa90')
    m.box(x,3.56,z,8.34,.23,12.32,11,'ae967a',hit=True)
    m.box(x,3.797,z,8.64,.254,12.62,METAL,FRAME)
    m.box(x,3.972,z,8.77,.107,12.74,METAL,'374942')
    m.box(x,4.017,z,8.56,.037,12.53,8,'929996')
    for px in seq(182.6,190.56,.7):m.box(px,3.353,z,.106,.21,12.22,11,.973)
    for zz in (104,116):
        m.box(x,3.26,zz,8.07,.43,.18,11,'ccac8c')
        m.box(x,.347,zz,8.07,.435,.18,11,'ccb39c')
        for px in seq(182.62,190.54,1.31):m.box(px,1.75,zz,.082,3.33,.091,PAINT,FRAME)
        m.hit(x,1.723,zz,8.,3.23,.131)
        glass(m,x,1.86,zz,7.98,2.99,0)
        for hh in [.56,2.9]:m.box(x,hh,zz,8.01,.07,.116,METAL,FRAME)
    m.box(190.5,1.756,z,.196,3.36,12,7,'f6daca',hit=True)
    for u in [104.02,105.61,107.15,108.7,111.9,113.17,114.65,115.99]:
        m.box(182.61,1.78,u,.175,3.43,.144,11,1.08,hit=True)
        m.box(182.511,1.53,u,.064,3.22,.068,METAL,FRAME)
    for zz,span in [(106.36,4.68),(113.95,4.06)]:
        m.box(182.61,.311,zz,.192,.38,span,11,1.,hit=True)
        m.hit(182.61,1.76,zz,.12,3.31,span)
        glass(m,182.61,1.85,zz,span,2.83,pi/2)
        for yy in [.54,2.71]:
            m.box(182.61,yy,zz,.174,.067,span,METAL,FRAME)
    m.box(182.51,3.24,z,.27,.51,12.18,11,1.12)
    m.box(182.31,3.13,z,.17,.179,12.39,METAL,FRAME)
    # Cantilever, opening, canopies and enamel sign.
    m.box(181.83,2.924,110.31,1.76,.139,4.33,11,1.2)
    m.box(180.966,2.933,110.31,.082,.171,4.41,METAL,FRAME)
    m.box(180.882,3.33,110.31,.123,.594,4.41,PAINT,FRAME)
    m.label((180.80,3.342,110.31),'树  影  咖  啡',.392,-pi/2,'ffe9b5',True)
    m.box(x,3.347,116.07,4.76,.61,.17,PAINT,FRAME)
    m.label((x,3.36,116.162),'SHADE   •   COFFEE',.32,0,'ffe8bd',True)
    for zz in (106.36,114.):
        for i in range(13):
            v=zz+(i-6)*.30
            c='d4b987' if i%2==0 else 'fbefd3'
            m.bar((182.53,3.,v),(181.62,2.579,v),.303,.058,PAINT,c)
            m.box(181.62,2.51,v,.052,.15,.303,PAINT,c)
    # Long walnut counter, fluted staves, chalk menus and the back bar.
    m.box(187.83,.595,110.6,.82,.93,5.4,11,.74,hit=True)
    for i in range(72):
        palette=['b2784e','a8693e','ba8052','ad764e','ab6e45']
        m.box(187.41,.584,107.94+i*.075,.043,.851,.051,SOLID,palette[i%len(palette)])
    m.box(187.81,1.116,110.6,1.07,.12,5.6,5,'fbedd4')
    m.box(187.33,1.041,110.62,.06,.021,5.39,LIGHT,'ffd293')
    m.box(190.05,.61,110.,.67,.953,10.91,PAINT,FRAME,hit=True)
    m.box(190.,1.115,110.,.789,.113,11.17,9,'ddc8a6')
    for zn in [105.52,108.16,111.48,114.35]:
        m.box(190.302,2.666,zn,.127,1.084,2.25,11,1.13)
        m.box(190.227,2.666,zn,.041,.987,2.151,PAINT,'153c33')
        if zn==108.16:rows=['手冲    18','花香   /   浅烘焙','榛果   /   中烘焙']
        elif zn==111.48:rows=['秋日限定','桂花拿铁    16','南湖红茶    12']
        elif zn==105.52:rows=['树影咖啡','07:30  —  21:30','一杯秋天']
        else:rows=['甜品','肉桂卷    10','苹果派    12']
        for j,title in enumerate(rows):m.label((190.195,2.94-.276*j,zn),title,.182 if j==0 else .129,-pi/2,'faedd7',True)
    # Small props can fade much closer than the structure.
    m.limit=82
    for row in range(2):
        for anchor in (105.61,110.22,114.3):
            y=1.46+row*.384
            m.box(190.15,y,anchor,.414,.054,2.62,11,1.)
            for j in range(9):
                zz=anchor+(j-4)*.244
                if row==0:
                    m.pipe((190.09,y+.03,zz),(190.09,y+.264,zz),.086,PAINT,['432e23','765344','bd8552','b57a3f'][j%4],10)
                    m.pipe((190.09,y+.26,zz),(190.09,y+.29,zz),.092,METAL,'bd9069',10)
                    m.box(190.0,y+.14,zz,.008,.074,.115,PAINT,'fbedd9')
                else:
                    m.pipe((190.092,y+.035,zz),(190.092,y+.196,zz),.059,PAINT,'e9dfbb',10,.077)
                    m.pipe((190.092,y+.191,zz),(190.092,y+.204,zz),.082,PAINT,'ffead1',10)
    rounded(m,187.855,1.42,109.13,.545,.437,1.085,METAL,'7e8178',.048)
    m.box(187.574,1.43,109.13,.028,.28,.92,PAINT,'983e2a')
    m.label((187.554,1.43,109.13),'SH   1952',.096,-pi/2,'ffecad',True)
    m.box(188.255,1.23,109.13,.46,.074,1.1,METAL,'565b53')
    for v in [-.285,0.,.285]:
        m.pipe((188.21,1.48,109.13+v),(188.51,1.48,109.13+v),.023,PAINT,BLACK)
        m.pipe((188.2,1.55,109.13+v),(188.2,1.432,109.13+v),.076,METAL,'9e8f7c',16)
        m.pipe((188.2,1.444,109.13+v),(188.2,1.366,109.13+v),.009,METAL,'d8c294',6)
        for k in [0,1]:mug(m,187.716,1.636+k*.106,109.13+v,'e8dac2',.055)
    m.pipe((187.82,1.17,108.29),(187.82,1.53,108.29),.108,METAL,FRAME,14)
    m.pipe((187.82,1.53,108.29),(187.82,1.735,108.29),.053,PAINT,'604737',14,.141)
    m.pipe((187.82,1.736,108.29),(187.82,1.76,108.29),.15,PAINT,BLACK,14)
    mug(m,187.49,1.18,110.531,'d46a39',.078,True)
    mug(m,187.61,1.18,110.92,'ebe1c6',.075,True)
    m.box(187.823,1.265,111.82,.125,.202,.21,PAINT,BLACK)
    m.box(187.823,1.411,111.82,.052,.247,.432,METAL,'43443e')
    m.box(187.782,1.411,111.82,.022,.216,.398,PAINT,'1a262c')
    m.label((187.759,1.413,111.82),'点  单',.089,-pi/2,'ffe5cc',True)
    # Pastry cabinet with clear panels.
    for y in [1.203,1.49,1.78]:
        m.box(187.73,y,112.74,.638,.04,.843,11,.97)
        if y>1.54:break
        for j in range(3):
            for u in range(2):
                loc=(187.61+u*.244,y+.075,112.46+j*.275)
                m.ball(loc,(.083,.058,.086),PAINT,'d89246',10,6)
                m.ring((loc[0],loc[1]+.044,loc[2]),Y,.042,.009,PAINT,'96583b',14,4)
    glass(m,187.43,1.488,112.74,.846,.58,pi/2)
    for q in [-1,1]:
        glass(m,187.73,1.49,112.74+q*.422,.638,.581,0.)
        m.box(187.42,1.49,112.74+q*.423,.019,.576,.021,PAINT,FRAME)
    for zz in (108.4,110.55,112.78):pendant(m,187.38,zz,3.5,2.59)
    # Two indoor reading tables and one under an outdoor awning.
    for ix,(xx,zz) in enumerate([(184.99,105.93),(185.01,114.34),(181.32,114.37)]):
        m.pipe((xx,.126,zz),(xx,.204,zz),.261,METAL,FRAME,18)
        m.pipe((xx,.142,zz),(xx,.883,zz),.046,METAL,FRAME,14)
        m.pipe((xx,.866,zz),(xx,.929,zz),.55,11,1.11,32)
        m.hit(xx,.578,zz,.89,.75,.885)
        chair(m,xx,zz-.81,0.)
        chair(m,xx,zz+.81,pi)
        mug(m,xx+.19,.932,zz-.18,'c47745' if ix==2 else 'dedeb8',.061,ix==0)
        volume(m,xx-.17,.933,zz+.211,.204,.035,.26,'357269')
        if ix<2:pendant(m,xx,zz)
    for zz in (104.55,107.95,112.35,115.64):pot(m,182.06,.126,zz,1.32)
    for zz in (104.82,115.25):pot(m,189.01,.126,zz,1.87)
    for zz in (106.93,113.44,110.):
        m.lights.append([186.2,2.82,zz,5.8,1.3,'ffcd95','inside'])
    m.lights.append([188.78,2.93,110.4,4.9,1.41,'ffdead','inside'])
    m.lights.append([181.64,2.56,110.4,6.5,2.,'ffdfae','night'])
    m.limit=0

