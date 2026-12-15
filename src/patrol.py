"""Original campus patrol team uniform."""
from transport import *
BLUE="124456";GOLD="ebb061"
def patrol():
    m=Model()
    # Unarmed fictional stewards in two-tone jackets and peaked caps.
    m.ball((0,.035,0),(.126,.082,.121),16,'183d56',16,9)
    m.pipe((0,.008,0),(0,.044,0),.128,16,BLUE,18,.124)
    m.pipe((0,.021,0),(0,.03,0),.129,PAINT,'97d8ce',18)
    m.ball((0,.008,.088),(.119,.011,.114),PAINT,'174763',16,5)
    m.box(0,.038,.125,.036,.024,.01,PAINT,GOLD)
    m.save('steward_cap')
    m=Model()
    for s in [-1,1]:
        m.bar((s*.14,.112,.1),(s*.088,-.206,.12),.047,.02,PAINT,'e6bd5b')
        m.bar((s*.14,.106,-.092),(s*.11,-.21,-.119),.045,.02,PAINT,'e6bd5b')
        m.box(s*.121,.116,.0,.056,.034,.203,PAINT,'e6bd5b')
    rounded(m,.0,-.012,-.134,.31,.142,.03,PAINT,BLUE,.012)
    m.box(.0,-.019,-.153,.24,.021,.014,LIGHT,'95ece5')
    m.box(.0,-.137,.134,.28,.034,.043,PAINT,'62d5cc')
    m.save('steward_bands')
if __name__=='__main__':
    patrol()

