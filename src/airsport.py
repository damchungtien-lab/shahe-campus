"""Removable campus festival tracks. These are fictional play installations."""
from mesh import *

# Local +Z is the driving direction, origin at the first incline.
# x, z, yaw, width, length, rise, runway, landing, display title
TRACKS=[
    (324.,-286.,pi/2,7.12,14.7,3.55,70.,89.,'东区 · 迎风道'),
    (357.,-373.,-pi/2,6.43,10.8,2.57,75.,86.,'北场 · 斜阳弯'),
    (113.,367.,pi/2,4.91,6.83,1.38,48.,70.,'南场 · 小飞坡')]

def on_course(x,z,margin=3.3):
    for cx,cz,a,width,length,rise,before,after,title in TRACKS:
        u=(x-cx)*cos(a)-(z-cz)*sin(a)
        v=(x-cx)*sin(a)+(z-cz)*cos(a)
        if abs(u)<width*.5+margin and -before-6<v<after+length+4:return True
    return False

def tracks(m):
    m.extras['jumps']=[]
    for i,row in enumerate(TRACKS):
        cx,cz,yaw,w,L,H,start,run,title=row
        m.transform((cx,.116,cz),yaw)
        n=11
        col=['e59641','c95639','2e8f9a'][i]
        edge='e9e4cf'
        def y(t):return H*t*(.27+.73*t)
        def road(x,z,d,width,tex,color,level=.004):
            m.sheet(x,z,width,d,level,tex,color)
        road(0,(L+run-start)*.5,L+run+start,w+2.46,ROAD,.97,.0)
        road(0,-start+5.,.58,w+.17,PAINT,edge)
        road(0,-start+3.,3.32,w,12,col,.003)
        for s in [-1.,1.]:
            x=s*(w*.5+.18)
            road(x,(L+run-start)*.5,L+run+start,.127,PAINT,edge)
            road(x+s*.31,(L+run-start)*.5,L+run+start,.077,PAINT,col)
            for t in np.arange(0,run-4.,5.):
                road(x*.82,L+t,.11,.83 if t%10==0. else .45,PAINT,edge)
                if t>0 and t%10==0:
                    pos=(s*(w*.5+1.32),.295,L+t)
                    m.box(*pos,.836,.472,.071,METAL,'213342')
                    m.box(pos[0],.526,pos[2],.831,.043,.074,PAINT,col)
                    m.label((pos[0],.293,pos[2]-.047),str(int(t)),.295,pi,edge)
                    m.hit(*pos,.832,.536,.116)
            for t in np.arange(-start+3,L+run,9.6):
                if .0<=t<=L:continue
                p=(s*(w*.5+.693),.091,t)
                m.box(*p,.18,.179,.461,METAL,'3e4f53')
                m.box(p[0],.18,p[2],.163,.034,.413,LIGHT,'f3b360' if i<2 else '78d9ed')
        # Rising deck, bolted steel fascia, triangular support webs and
        # unbroken lane paint. The profile knots also build convex contacts.
        points=[]
        for j in range(n+1):
            t=j/n
            z=L*t
            h=y(t)
            points.append([z,h])
            if j==0:continue
            a,b=points[-2]
            def strip(x0,x1,level,tex,c):
                m.quad((x0,h+level,z),(x1-x0,0.,0.),(0.,b-h,a-z),tex,c)
            strip(-w*.5,w*.5,.0,9,'465059' if j%2 else '50575a')
            m.bar((-w*.5,h+.002,z),(w*.5,h+.002,z),.018,.008,METAL,'1e292b')
            for side in [-1.,1.]:
                u=side*w*.5
                x=side*(w*.5-.229)
                strip(x-.169,x+.169,.011,PAINT,col if j%2 else edge)
                strip(x-.023,x+.023,.015,LIGHT,'f4cd85' if i<2 else '95ece7')
                m.bar((u,b-.032,a),(u,h-.032,z),.123,.091,METAL,'253438')
                if b>.12:
                    m.box(u,b*.49,a,.127,b,.112,METAL,'364857')
                    m.bar((u,.03,a),(u,h-.087,z),.083,.084,METAL,col)
                    m.bar((u,.017,a),(u,.017,z),.13,.091,METAL,'39464e')
                m.box(u,h-.062,z,.179,.127,.128,METAL,'8a8982')
            if j in [4,7,10]:
                for s in [-1,1]:
                    m.bar((s*w*.242,b+.023,a),(0,h+.022,z),.257,.023,PAINT,edge)
        for side in [-1.,1.]:
            u=side*(w*.5+1.33)
            for at in [-start+6.,L+1.5]:
                m.pipe((u,0.,at),(u,4.714,at),.044,METAL,'5a6161',8)
                m.hit(u,2.35,at,.091,4.7,.091)
                m.box(u+side*.462,3.04,at,.884,3.33,.047,PAINT,col)
                m.label((u+side*.462,3.721,at-.029),'0'+str(i+1),.492,pi,'f9f4df')
                m.label((u+side*.462,2.318,at-.029),'W I N D',.134,pi,'fbefda')
            for t in np.arange(-start+10.,-1.,5.14):
                road(side*w*.31,t,2.42,.062,PAINT,'d6cead')
        m.box(0,H-.146,L-.038,w,.29,.113,METAL,'2d3c41')
        m.label((.0,H-.142,L+.03),'沙 河     /     '+title,.19,0,'f2f0d2')
        m.extras['jumps'].append([cx,.116,cz,yaw,w,L,H,start,run,title,points])
        m.clear_xf()

