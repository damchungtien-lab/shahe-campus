"""Original meshes for four open pitch games. Dimensions are in metres."""
from transport import Model, route, loft
from mesh import *
from scipy.spatial import ConvexHull

ZERO=(0.,0.,0.)
def basket():
    m=Model()
    r=.1195
    m.ball(ZERO,(r,)*3,PAINT,'dc642b',44,28)
    for axis in [Y,Z]:m.ring(ZERO,axis,r-.00053,.0025,PAINT,'38272a',72,6)
    for s in [-1,1]:
        pts=[]
        for t in np.linspace(0,tau,94):
            a=cos(t)**2*.44+.201
            pts.append(mul((s*a,sqrt(1-a*a)*sin(t),sqrt(1-a*a)*cos(t)),r-.00073))
        route(m,pts,.00256,PAINT,'2f2525',6)
    # Valve and two small recessed arrow inlays.
    m.pipe((.115,.018,0),(.119,.018,0),.00261,PAINT,'341e15',10)
    for y in [-.014,-.002]:
        route(m,[(sqrt(r*r-.016**2-y*y),y,-.016),(r,y+.007,0.),(sqrt(r*r-.016**2-y*y),y,.016)],.00191,PAINT,'55362a')
    m.save("ball_basket")

def round_panel(m,center,outer,color):
    # Curved triangular sectors cropped to the inset of each stitched panel.
    def unitv(p):return p/np.linalg.norm(p)
    center=unitv(center)
    r=.1104
    for a,b in pair(outer+outer[:1]):
        def at(i,j):
            q=unitv((center*(4-i-j)+i*a+j*b))
            return q*(r-.00068 if i+j==4 else r)
        for i in range(4):
            for j in range(4-i):
                v=[at(i,j),at(i+1,j),at(i,j+1)]
                if i+j<3:v.insert(2,at(i+1,j+1))
                if np.dot(np.cross(v[1]-v[0],v[2]-v[0]),center)<0:v.reverse()
                m.face(v,PAINT,color,ns=[unitv(q) for q in v])

def soccer():
    m=Model()
    m.ball(ZERO,(.10961,)*3,PAINT,'565863',48,28)
    phi=(1+sqrt(5))/2
    shell=np.array([np.roll([0.,float(s),t*phi],j) for j in range(3) for s in [-1,1] for t in [-1,1]])
    facets=ConvexHull(shell).simplices
    def point(i,j):
        v=shell[i]*2+shell[j]
        return v/np.linalg.norm(v)
    def panel(corners,color):
        center=sum(corners)/len(corners)
        n=center/np.linalg.norm(center)
        u=corners[0]-center
        v=np.cross(n,u)
        corners.sort(key=lambda q:atan2(q@v,q@u))
        round_panel(m,center,[center+(p-center)*.981 for p in corners],color)
    for a,b,c in facets:
        panel([point(i,j) for i in [a,b,c] for j in [a,b,c] if j!=i],'f8f5eb')
    for i in range(12):
        adjacent=[j for j in range(12) if abs(np.linalg.norm(shell[j]-shell[i])-2)<.01]
        panel([point(i,j) for j in adjacent],'17253a')
    m.save('ball_soccer')

def tennis():
    m=Model()
    r=.03345
    m.ball(ZERO,(r,)*3,PAINT,'d3e84b',32,23)
    def seam(t):
        q=.589*cos(t*2)
        return mul((sin(t)*cos(q),sin(q),cos(t)*cos(q)),r-.00027)
    route(m,[seam(t) for t in np.linspace(0,tau,81)],.00116,PAINT,'fffbe2',6)
    m.save('ball_tennis')
    m=Model()
    # Y axis runs along the grip. The racquet face looks along +Z.
    m.pipe((0,-.091,0),(0,.111,0),.016,PAINT,'343f48',10)
    for t in np.linspace(-.088,.083,15):
        m.ring((0,t,0),(.087,1.,.09),.0159,.0014,PAINT,'ddd4be',10,4)
    m.pipe((0,-.096,0),(0,-.087,0),.018,PAINT,'8e3528',10)
    for s in [-1,1]:route(m,[(0,.101,0),(.039*s,.201,.0),(.085*s,.261,.0)],.009,PAINT,'134660',9)
    def hoop(t):return (.134*cos(t),.386+.18*sin(t),0.)
    for j in range(72):
        m.pipe(hoop(j*tau/72),hoop((j+1)*tau/72),.00813,PAINT,'175477' if j//12 not in [1,4] else 'da572d',9,cap=False)
    for j in range(-8,9):
        dx=j/9.
        half=sqrt(1.-dx*dx)*.18
        m.bar((.134*dx,.386-half,.0),(.134*dx,.386+half,.0),.00131,.00127,PAINT,'f1efb6')
    for j in range(-10,11):
        dy=j/11.
        half=sqrt(1.-dy*dy)*.134
        m.bar((-half,.386+.18*dy,.001),(half,.386+.18*dy,.001),.0013,.0013,PAINT,'fcf8d9')
    m.save('racquet')

def volleyball():
    m=Model()
    r=.1059
    # Six stitched faces divided into three alternating swatches each.
    m.ball(ZERO,(r-.00065,)*3,PAINT,'777a83',42,24)
    for axis in range(3):
        for sign in [-1,1]:
            def sample(a,b):
                a+=.128*(1-a*a)*sin(b*1.65)*sign
                v=np.roll([a,b,sign],axis)
                return v/np.linalg.norm(v)
            for stripe in range(3):
                col=[['f5cc44','fffcf0','1b5782'],['fdf7e1','23578a','ffde5c']][int(sign<0)][(stripe+axis)%3]
                us=np.linspace(-.993+stripe*2/3,-1.+(stripe+1)*2/3-.007,7)
                vs=np.linspace(-.993,.993,16)
                for a,b in pair(us):
                    for c,d in pair(vs):
                        ns=[sample(a,c),sample(b,c),sample(b,d),sample(a,d)]
                        if sign<0:ns.reverse()
                        m.face([p*r for p in ns],PAINT,col,ns=ns)
    m.save('ball_volley')
if __name__=='__main__':
    basket()
    soccer()
    tennis()
    volleyball()

