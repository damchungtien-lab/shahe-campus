"""Small repeated objects. Godot uses instancing and a shared PBR material."""
from transport import Model,rounded,route
from mesh import *

def lamps():
    gold='bf8b3b'
    metal='d2d4cf'
    m=Model()
    m.pipe((0,0,0),(0,.26,0),.304,METAL,'69645b',12,.242)
    m.pipe((0,.24,0),(0,1.1,0),.225,METAL,gold,12,.137)
    m.pipe((0,1.,0),(0,5.89,0),.13,PAINT,metal,12,.096)
    for y,r,h in [(.26,.227,.047),(.76,.207,.075),(.85,.185,.05),(1.03,.148,.11),(5.28,.125,.12),(5.87,.16,.13),(6.64,.19,.28),(6.89,.15,.13),(7.51,.11,.06)]:
        m.pipe((0,y,0),(0,y+h,0),r,METAL,gold,12)
    m.pipe((0,5.88,0),(0,7.85,0),.121,METAL,gold,12,.06)
    for i in range(9):
        t=i*tau/8
        x,z=sin(t),cos(t)
        r,h=(1.12,7.21) if i%2 else (.729,7.59)
        if i==8:r,h=0,8.14
        for q in range(0 if i==8 else 1):
            ctl=[(0,6.77,0),(r*x*.34,6.77-.035,r*z*.34),(r*x*.73,6.79+.17*(h-7.2),r*z*.73),(x*r,6.95+.37*(h-7.2),z*r),(x*r,h-.12,z*r)]
            route(m,ctl,.035,METAL,gold,6)
        m.pipe((x*r,h-.14,z*r),(x*r,h-.051,z*r),.055,METAL,gold,7,.12)
        m.ball((x*r,h+.106,z*r),(.161,.162,.161),NIGHT,'fff4d1',9,6)
    m.save('bouquet')
    m=Model()
    m.pipe((0,0,0),(0,.52,0),.184,METAL,'51616b',9,.144)
    m.pipe((0,.51,0),(0,7.94,0),.124,METAL,'939d9e',9,.069)
    m.bar((0,7.54,0),(0,8.08,1.86),.093,.11,PAINT,'999e9d')
    m.bar((0,7.19,0),(0,7.87,1.23),.073,.079,METAL,'707577')
    rounded(m,0,8.049,1.94,.51,.14,1.24,METAL,'8f9693',.06)
    m.box(0,7.97,2.,.43,.032,1.,NIGHT,'fff2da')
    m.box(0,7.97,-.086,.12,.12,.18,METAL,'73828d')
    m.save('avenue')
    m=Model()
    m.pipe((0,0,0),(0,.35,0),.151,METAL,'454646',10,.126)
    m.pipe((0,.35,0),(0,3.89,0),.084,PAINT,'434749',10,.091)
    m.pipe((0,3.79,0),(0,4.07,0),.104,NIGHT,'ffdfa8',10,.39)
    m.pipe((0,4.07,0),(0,4.18,0),.426,PAINT,'373f45',14,.174)
    m.save('park_lamp')
    m=Model()
    m.pipe((0,0,0),(0,.7,0),.09,PAINT,'414647',10)
    m.pipe((0,.7,0),(0,.84,0),.085,NIGHT,'ffc580',10)
    m.pipe((0,.84,0),(0,.89,0),.102,PAINT,'364141',10)
    m.save('bollard')
def bench(m,metal='374349',wood='b17d4a'):
    # A seat faces local positive Z, with ground at y=0.
    for s in [-1,1]:
        x=s*.791
        m.bar((x,.032,.27),(x,.44,.19),.069,.086,METAL,metal)
        m.bar((x,.036,-.26),(x,.43,-.21),.079,.083,METAL,metal)
        m.bar((x,.41,.244),(x,.41,-.24),.078,.08,METAL,metal)
        m.bar((x,.42,-.207),(x,.947,-.305),.076,.061,METAL,metal)
        for z in [-.26,.27]:m.box(x,.022,z,.108,.044,.126,METAL,metal)
        m.pipe((x,.44,.198),(x,.675,.137),.027,METAL,metal,8)
        m.pipe((x,.67,.15),(x,.67,-.22),.032,METAL,metal,8)
    for j in range(6):
        u=j*.091-.226
        c=shade(wood,.86+.04*(j%3))
        m.box(0,.47,u,1.98,.052,.079,11,shade('fff7ed',.94+j*.01))
        m.box(0,.542+j*.081,-.19-j*.017,1.98,.068,.052,11,shade('ffeedc',.96+j*.007))
        for s in [-1,1]:
            m.pipe((s*.79,.49,u),(s*.79,.503,u),.009,METAL,'8f8a7a',6)
    m.save('bench')
def litter_bins():
    m=Model()
    for i in [-1,1]:
        x=i*.266
        rounded(m,x,.476,0,.47,.862,.48,METAL,'566060',.04)
        m.box(x,.73,.242,.427,.191,.01,SOLID,'161e23')
        m.box(x,.497,.245,.373,.211,.017,PAINT,'156889' if i<0 else '5c806a')
        for j in range(3):
            a0=j*tau/3+.3;a1=a0+tau/3-.19
            m.bar((x+.091*sin(a0),.49+.086*cos(a0),.258),(x+.091*sin(a1),.49+.086*cos(a1),.258),.012,.012,PAINT,'e4edde')
    for k in [-1,0,1]:m.box(k*.53,.546,0,.062,1.067,.49,METAL,'343d42')
    m.box(0,1.079,0,1.22,.083,.62,METAL,'464e57')
    m.box(0,.075,0,1.13,.123,.53,8,'abb7b6')
    m.save('bins')
    m=Model()
    for k in (-1,1):
        m.box(k*1.49,1.1,0,.077,2.19,.101,METAL,'526472')
        m.box(k*1.49,.2,0,.21,.374,.21,9,.98)
    m.box(0,1.548,0,3.06,1.39,.122,METAL,'2b516c')
    m.box(0,2.287,0,3.36,.091,.64,METAL,'213644')
    m.box(0,2.21,.24,2.9,.034,.051,NIGHT,'ffe7be')
    for j in range(4):
        x=-1.02+j*.68
        m.box(x,1.47,.066,.636,1.02,.014,6,'fffcef')
        m.box(x,1.77,.079,.561,.341,.01,SOLID,['a4282c','1d4967','89684b','28697f'][j])
        m.box(x+.12,1.36,.075,.211,.23,.013,SOLID,['d4a877','aabaa3','788b8a','67809d'][j])
        for k in range(8):
            w=.237 if k<4 else .492
            m.box(x-.254+w*.5,1.483-k*.06,.082,w,.014,.008,SOLID,'515b65')
    m.save('notice')
def details():
    m=Model()
    m.box(0,.065,0,.54,.087,.37,METAL,'444a4b')
    for i in range(8):m.box((i-3.5)*.063,.111,0,.033,.015,.29,SOLID,'1f2425')
    m.save('grate')
    m=Model()
    m.pipe((0,.013,0),(0,.032,0),.34,METAL,'4b4f52',24)
    for r in [.16,.31]:m.ring((0,.036,0),Y,r,.01,METAL,'595c5e',22,4)
    for i in range(14):
        a0=tau*i/14
        m.box(.23*cos(a0),.038,.23*sin(a0),.082,.012,.014,METAL,'5e6767',yaw=-a0)
    m.save('round_cover')
    m=Model()
    for i in [-1,1]:
        m.box(i*.177,.58,0,.048,1.116,.045,PAINT,'bc9251')
    for j in range(3):
        m.box(0,.62+j*.29,0,.93,.24,.043,11,'d2beb1')
    m.save('pathsign')
    m=Model()
    m.box(0,.12,0,1.38,.15,.17,SOLID,'2b3036')
    for x in [-.56,0.,.56]:m.box(x,.126,0,.164,.153,.176,PAINT,'c69a32')
    m.save('tirestop')
    m=Model()
    m.pipe((0,0,0),(0,.35,0),.127,METAL,'595758',10,.078)
    m.pipe((0,.24,0),(0,2.8,0),.061,METAL,'626c72',8)
    m.pipe((0,2.57,.034),(0,2.57,.149),.61,PAINT,'dc833c',26)
    m.ball((0,2.57,.151),(.517,.515,.111),METAL,'857d70',24,10)
    m.save('convex')
def models():
    lamps()
    bench(Model())
    litter_bins()
    details()
if __name__=='__main__':models()

