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
    from mobility import shuttle
    shuttle();wheels()
    for params in [('umber','a37b56','d8ad82'),('teal','277b8c','387285'),('slate','383e54','4a4b5d'),('red','be3848','d35659')]:parasol(*params)
    gear()

