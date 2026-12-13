"""Campus shuttle, low-detail traffic, umbrella and everyday hand props."""
from transport import *
def wheels():
    m=Model()
    m.pipe((-.124,0,0),(.124,0,0),.347,SOLID,'23252a',16)
    for s in [-1,1]:
        m.pipe((s*.124,0,0),(s*.134,0,0),.22,METAL,'959b9e',12)
        for i in range(5):
            a=tau*i/5
            m.bar((s*.139,.069*cos(a),.069*sin(a)),(s*.139,.195*cos(a),.195*sin(a)),.015,.059,METAL,'434a51')
    m.save('wheel_low')
def shuttle():
    m=Model()
    shell='e5e5df';accent='145075';ink='20292c';glass='2c4353';lamp='f5ebd1'
    rounded(m,0,1.38,0,2.19,2.29,5.72,PAINT,shell,.213)
    rounded(m,0,2.56,-.21,2.11,.147,5.11,METAL,'bec4c2',.078)
    rounded(m,0,2.71,-.69,1.58,.193,2.82,PAINT,'cccec8',.05)
    for x in (-.49,0,.49):m.pipe((x,2.79,-.51),(x,2.828,-.51),.223,METAL,'5e6b6b',11)
    for s in [-1,1]:
        m.box(s*1.098,1.78,0,.018,1.246,5.37,PAINT,ink)
        m.box(s*1.098,.64,0,.037,.56,5.28,PAINT,accent)
        m.box(s*1.098,.972,0,.033,.067,5.24,PAINT,'49afbc')
        for t in range(5):
            z=(t-2)*1.03
            m.box(s*1.117,1.798,z,.021,1.02,.949,PAINT,glass)
            m.box(s*1.134,2.,z,.021,.052,.95,METAL,'142c38')
            m.box(s*1.119,1.289,z+.375,.015,.35,.054,METAL,'516b77')
        if s<0:
            for v in [-1.31,1.89]:
                for z in [v-.297,v+.297]:
                    m.box(s*1.157,1.24,z,.071,2.13,.562,PAINT,ink)
                    m.box(s*1.205,1.37,z,.027,1.74,.438,PAINT,glass)
                    m.box(s*1.239,1.179,z,.034,.047,.37,METAL,'bb9154')
        m.bar((s*.987,2.17,2.52),(s*1.31,2.24,2.67),.062,.083,METAL,ink)
        m.box(s*1.3,2.,2.67,.153,.437,.2,PAINT,ink)
        for z in [-1.66,1.66]:
            m.pipe((s*1.089,.373,z),(s*1.147,.373,z),.41,SOLID,'1a1d22',16)
        rounded(m,0,1.788,s*2.866,1.987,1.31,.091,PAINT,glass,.031)
        m.box(0,2.27,s*2.922,1.81,.29,.066,SOLID,'17242d')
        m.box(0,.539,s*2.862,1.894,.39,.101,PAINT,accent)
        m.box(0,.514,s*2.919,.55,.206,.033,SOLID,'62a573')
        for si in [-1,1]:
            m.box(si*.802,.85,s*2.881,.31,.17,.063,LIGHT,lamp if s>0 else 'df412d')
            m.box(si*.802,.753,s*2.887,.27,.04,.06,PAINT,'ce8739')
    for j in [-1,1]:m.bar((j*.33,1.19,2.933),(j*.33+.38,1.29,2.933),.032,.017,SOLID,ink)
    m.save('shuttle')
def parasol(name,c,c2):
    m=Model()
    m.pipe((0,0,0),(0,.94,0),.008,METAL,'444347',7)
    m.pipe((0,-.13,0),(0,.08,0),.019,PAINT,'463630',8)
    def p(a0,t):
        a=tau*a0/32
        k=sin(4*a)**2
        r=t*(.684-.018*k)
        return (r*cos(a),.899-.285*t*t-.029*k*t,r*sin(a))
    for j in range(32):
        ring=[p(j,t) for t in [0.,.51,.83,1.]]
        next_=[p(j+1,t) for t in [0.,.51,.83,1.]]
        for k in range(3):
            poly=[ring[k],next_[k+1],ring[k+1]] if not k else [ring[k],next_[k],next_[k+1],ring[k+1]]
            m.face(poly,16,c if (j//4)%2==1 else c2)
            m.face(poly[::-1],16,'777675')
        if j%4==0:
            route(m,ring,.008,METAL,'30313a',5)
            m.pipe((0,.49,0),ring[1],.009,METAL,'454249',5)
    m.save(name)
def gear():
    m=Model()
    rounded(m,0,0,0,.081,.162,.012,PAINT,'0f1316',.007)
    m.box(0,.002,-.008,.073,.15,.003,LIGHT,'87b8ce')
    m.save('phone')
    m=Model()
    m.box(0,0,0,.181,.034,.26,6,'ebe2ce')
    for s in [-1,1]:m.box(0,.02*s,0,.191,.004,.265,16,'22516e')
    m.box(.091,0,0,.006,.041,.264,16,'2b567f')
    m.box(.026,.024,0,.111,.004,.157,16,'ead0a0')
    m.save('book')
    m=Model()
    rounded(m,0,0,0,.162,.097,.052,METAL,'292a30',.023)
    m.pipe((0,0,.02),(0,0,.098),.039,METAL,'1b1d22',18)
    m.pipe((0,0,.097),(0,0,.101),.031,PAINT,'254973',16)
    m.save('camera')
    m=Model()
    m.pipe((0,-.07,0),(0,.064,0),.034,16,'e9dcc3',14,.048)
    m.pipe((0,.062,0),(0,.073,0),.052,PAINT,'3a3130',14,.05)
    m.pipe((0,-.04,0),(0,.025,0),.041,16,'c18c60',14,.046)
    m.save('latte')
if __name__=='__main__':
    shuttle();wheels()
    for params in [('umber','a37b56','d8ad82'),('teal','277b8c','387285'),('slate','383e54','4a4b5d'),('red','be3848','d35659')]:parasol(*params)
    gear()

