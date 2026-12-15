"""Hand-authored landmark facades. Coordinates match the campus-aligned survey sketch.
Facade frames define local horizontal (u), elevation (y), positive outward depth (v).
"""
from mesh import *
import openings
from ground import survey_poly,pts,join,rect,circle
import random
class Face:
    def __init__(self,m,x,z,angle,L):
        self.m=m;self.x=x;self.z=z;self.yaw=angle;self.L=L
        self.gap=None
        self.holes=[]
        self.n=(sin(angle),0,cos(angle));self.r=(cos(angle),0,-sin(angle))
    def at(self,u,y,v):
        return (self.x+self.r[0]*u+self.n[0]*v,y,self.z+self.r[2]*u+self.n[2]*v)
    def parts(self,x,y,w,h):
        # Elevation panels, returned side faces and static collision share
        # the same set of openings. Clip to each rectangle in facade space.
        if not self.gap and not self.holes:
            yield (x,y,w,h)
            return
        holes=self.holes
        if self.gap:
            u,l,head=self.gap
            holes=[(u,-100.,l,head),*holes]
        rects=[(x-w*.5,x+w*.5,y-h*.5,y+h*.5)]
        for cx,bottom,width,top in holes:
            left,right=cx-width*.5,cx+width*.5
            if x+w*.5<=left or x-w*.5>=right or y+h*.5<=bottom or y-h*.5>=top:continue
            keep=[]
            for a,b,c,d in rects:
                if b<=left or a>=right or d<=bottom or c>=top:
                    keep.append((a,b,c,d))
                    continue
                if left-a>1e-4:keep.append((a,left,c,d))
                if b-right>1e-4:keep.append((right,b,c,d))
                if bottom-c>1e-4:keep.append((max(a,left),min(b,right),c,bottom))
                if d-top>1e-4:keep.append((max(a,left),min(b,right),top,d))
            rects=keep
        for a,b,c,d in rects:
            if b-a>1e-4 and d-c>1e-4:yield ((a+b)*.5,(c+d)*.5,b-a,d-c)
    def box(self,x,y,v,w,h,d,tex=STONE,c=1,**kw):
        for px,py,pw,ph in self.parts(x,y,w,h):
            self.m.box(*self.at(px,py,v),pw,ph,d,tex,c,self.yaw,**kw)
    def panel(self,x,y,v,w,h,tex=STONE,c=1,**kw):
        uv=kw.pop('uv',None)
        for px,py,pw,ph in self.parts(x,y,w,h):
            patch=uv
            if uv and (pw!=w or ph!=h):
                u1,v1=uv[0];u2,v2=uv[2]
                patch=[(lin(u1,u2,.5+(px-x+s*pw*.5)/w),lin(v1,v2,.5+(py-y+t*ph*.5)/h)) for s,t in [(-1,-1),(1,-1),(1,1),(-1,1)]]
            self.m.quad(self.at(px-pw/2,py-ph/2,v),mul(self.r,pw),mul(Y,ph),tex,c,uv=patch,**kw)
    def window(self,x,y,v,w,h,step=1.75,high=3.65,c='7396a5',style=0,seed=0):
        u=w/step;t=h/high
        self.panel(x,y,v,w,h,style,c,uv=[(seed,t),(seed+u,t),(seed+u,0),(seed,0)],param=high,kind=GLASS)
    def label(self,text,x,y,v,size=.4,c='f4eddc',lit=False):self.m.label(self.at(x,y,v),text,size,self.yaw,c,lit)
    def hit(self,x,y,v,w,h,d):self.m.hit(*self.at(x,y,v),w,h,d,self.yaw)

def faces(m,x,z,w,d):
    return [Face(m,x,z+d/2,0,w),Face(m,x+w/2,z,pi/2,d),Face(m,x,z-d/2,pi,w),Face(m,x-w/2,z,-pi/2,d)]
def roof(m,x,z,w,d,h,cap=True,ac=0):
    m.sheet(x,z,w,d,h,8,.82)
    for f in faces(m,x,z,w-.2,d-.2):
        f.box(0,h+.32,0,f.L+.22,.68,.21,6,.91)
        f.box(0,h+.69,0,f.L+.3,.11,.27,METAL,'8b9292')
    if cap:
        m.box(x+w*.12,h+1.1,z, min(w*.34,13.),2.2,min(d*.35,8.),6,.90)
        m.box(x+w*.12,h+2.28,z,min(w*.34,13.)+.32,.16,min(d*.35,8.)+.32,8,.85)
    l=m.limit;m.limit=360
    for i in range(ac):
        cx=x-w*.32+i*2.6
        m.box(cx,h+.7,z-d*.21,2.15,1.35,1.62,METAL,'c0bfba')
        m.pipe((cx,h+1.36,z-d*.21),(cx,h+1.42,z-d*.21),.68,METAL,'4d5254',12)
        m.box(cx,h+.76,z-d*.21+.83,1.92,.75,.03,METAL,'555a5a')
    m.limit=l

def door(f,x=0,y=0,w=6,h=3.4,sign='',canopy=True,c='36414c'):
    f.box(x,y+h/2,.15,w+.4,h+.22,.36,8,.86)
    f.window(x,y+h/2,.343,w,h,w/4,h,'537681',1)
    for u in seq(-w/2,w/2,w/4):
        f.box(x+u,y+h/2,.395,.085,h,.105,METAL,c)
    f.box(x,y+h*.76,.4,w,.09,.11,METAL,c)
    for a in [-.2,.2]:f.box(x+a,y+1.26,.485,.04,.69,.105,METAL,'cfcdc2')
    if canopy:
        f.box(x,y+h+.32,1.45,w+1.5,.22,3.4,METAL,'535d60')
        f.box(x,y+h+.26,3,w+1.4,.045,.09,LIGHT,'f4d3a8')
        for a in [-1,1]:
            f.box(x+a*(w/2+.38),y+h/2,2.72,.14,h+.35,.14,METAL,'667174')
    if sign:
        f.box(x,y+h+.64,.24,w+.2,.95,.16,METAL,'334353')
        f.label(sign,x,y+h+.64,.342,.47,'f7efe1',True)

def tower(m,x,z,w,d,h=60,tag='A',entrance=0):
    # Buff stone pilasters split ten floors of continuous glass. Low two-storey base.
    height=13.2 if h>55 else 11.2
    m.hit(x,h/2,z,w,h,d)
    room=openings.register(m,x,z,w,d,10,h*.1,'main','主楼 '+tag+' 区',entrance)
    for k,f in enumerate(faces(m,x,z,w,d)):
        entry=openings.open_face(f,k,room)
        L=f.L;count=max(4,round((L-1.2)/3.15)); span=(L-1.2)/count
        f.panel(0,h/2,-.22,L,h,6,.94)
        f.box(0,h-.43,-.02,L+.14,.86,.5,6,1)
        f.box(0,height,.04,L+.12,.62,.56,6,.93)
        f.box(0,.50,.01,L+.1,1,.5,9,.9)
        H=h-height-1.02
        f.window(0,height+H/2+.18,.028,L-1.2,H,span,H/8,'789ba9',2,k*37)
        for a in range(count+1):
            u=-L/2+.6+span*a
            f.box(u,height+H/2,.18,1.27 if a in (0,count) else .99,H+.45,.98,6,shade('fbf3eb',1-.04*(a%3)/3))
        for j in range(1,8):
            y=height+H*j/8
            f.panel(0,y,.058,L-1.2,.46,METAL,'535c61')
            f.panel(0,y+.31,.067,L-1.2,.085,METAL,'a3a4a0')
        # Symmetric paired, deeply recessed ground windows.
        f.window(0,(height+.6)/2,-.035,L-.5,height-1,2.1,(height-1)/2,'4a6971',2,k*21)
        n=max(2,round(L/7.6))
        for j in range(n+1):
            u=-L/2+L/n*j;pw=(L/n)*.43
            if j in [0,n]:u+=(pw/4)*(1 if j==0 else -1);pw/=2
            f.box(u,height/2,.02,pw,height,.63,6,1.)
        if entry:
            openings.front(f,room,False)
            f.box(0,5.5,2,12,.34,4.6,6,.87)
            f.box(0,5.35,3,10,.08,.48,NIGHT,'ffe6ba')
            f.label(tag,8.8,7.8,.38,2.65,'525c61')
    roof(m,x,z,w,d,h,True,4)
    m.extras['_approach'].append([x,z,w+6,d+6])
def main_complex(m):
    tower(m,-64,-149,95,27,60,'B')
    tower(m,62,-149,94,27,60,'A')
    tower(m,-227,2,85,31,54,'F')
    tower(m,-122,-1.5,76,30,54,'D')
    tower(m,-97.5,-47.5,27,62,54,'C',1)
    low_wing(m,128,-135,47,51,13.25)
    low_wing(m,-227,-46,84,65,12.)
    low_wing(m,-135,-46,47,65,11.9)
    # Elevated link over the open, sheltered main entrance.
    for x,z,w,d,y,h,name in [(-.72,-145,31.52,20,13.2,23,'主楼'),(-172.25,1,24.55,27,11.2,31,'E')]:
        m.box(x,y-.4,z,w,.8,d,6,1.,hit=True)
        m.hit(x,y+h/2,z,w,h,d)
        room=openings.register(m,x,z,w,d,5,h/5,'upper','主楼中央连廊' if name=='主楼' else '主楼 E 区',0,y)
        for f in faces(m,x,z,w,d):
            f.window(0,y+h/2,0,f.L,h,2.1,h/5,'afcede',1)
            for j in range(6):
                f.box(0,y+j*h/5,.06,f.L,.135,.14,METAL,'c2ccce')
            for j in seq(-f.L/2,f.L/2,2.2):f.box(j,y+h/2,.04,.055,h,.07,METAL,'adbbbe')
        for side in [-1,1]:
            m.box(x+side*(w/2-2.7),y/2,z+1,4.8,y,d,6,1.,hit=True)
        for i in range(-4,5):
            m.box(x+i*2,y-.82,z,.09,.05,d*.88,NIGHT,'ffefda')
        roof(m,x,z,w,d,y+h,False)
    # Portico below the middle link and its stone retaining walls.
    m.box(0,12.36,-127,49,.95,17,6,1.,hit=True)
    for s in [-1,1]:
        m.box(s*16.5,6.15,-127,14,12.3,13,6,.99,hit=True)
        m.box(s*8.4,6.1,-124,1.2,12.2,1.4,6,1.,hit=True)
    m.label((0,12.32,-118.41),'北 京 航 空 航 天 大 学',.67,0,'8c7457',True)

def low_wing(m,x,z,w,d,h):
    m.hit(x,h/2,z,w,h,d)
    room=openings.register(m,x,z,w,d,3,h/3,'main','',1 if x>0 or x<-160 else 2)
    for k,f in enumerate(faces(m,x,z,w,d)):
        valid=openings.open_face(f,k,room)
        f.panel(0,h/2,0.,f.L,h,6,1.)
        n=max(1,round(f.L/9))
        for j in range(n):f.window((j+.5)*f.L/n-f.L/2,h*.47,.05,f.L/n*.48,h*.82,2.05,h*.41,'59767f',1,j)
        if valid:openings.front(f,room)
    roof(m,x,z,w,d,h,False)

LIB_X=118; LIB_Z=-18
def library(m):
    x,z=LIB_X,LIB_Z;w=70;d=104;h=32
    # Open ground-floor entrances on three sides. West gallery is recessed 3.7 m.
    fs=faces(m,x,z,w,d)
    for k,f in enumerate(fs):
        L=f.L;inset=-3.65 if k==3 else 0
        ground_offset=-4.8 if k in (0,2) else inset
        aperture=11 if k!=1 else 0
        # West curtain wall behind 35 deeply extruded stone fins.
        if k==3:
            f.window(0,18.8,-.55,L-12,24.8,2.35,4.96,'83a6b0',2,18)
            for a in seq(-L/2+6,L/2-6,2.35):
                f.box(a,18.4,.12,.35,25.8,1.42,6,1.)
            for j in range(5):
                f.box(0,6.52+j*4.93,-.48,L-12,.24,.18,METAL,'647478')
            for s in [-1,1]:f.box(s*(L/2-3),16,0,6,32,1.8,6,1.,hit=True)
            f.box(0,5.87,.06,L,.95,1.68,6,1.)
            for a in seq(-L/2+6,L/2-6,3.45):
                if abs(a)>8:f.box(a,2.86,.07,.76,5.72,1.65,6,.98,hit=True)
        elif k==1:
            f.panel(0,h/2,0,L,h,6,.97)
            for a in seq(-L/2+5,L/2-5,3.8):
                f.window(a,18.7,.04,2.14,24.6,2.14,4.92,'748c94',2)
                f.box(a+1.16,18.6,.15,.16,25,.4,6,.86)
        else:
            f.panel(0,18.8,-.4,L,26.4,8,.83)
            for j in range(5):
                f.window(0,7.65+j*5.13,-.24,L-5.8,3.0,1.5,3.0,'7b98ac',1,j*4)
                f.box(0,10.07+j*5.13,0,L,1.98,1.,6,.99)
                f.box(0,9.19+j*5.13,.4,L,.13,.44,METAL,'abb1af')
            for a in [-1,1]:f.box(a*(L/2-1.4),18.65,0,2.8,26.65,1.0,6,1.)
            for a in seq(-L/2+1,L/2-1,7.6):
                if abs(a)>6:f.box(a,2.86,0,1.14,5.72,1.18,6,1.,hit=True)
            for u in range(-26,28,4): f.box(u,5.4,-2.4,.062,.05,4.5,NIGHT,'ffebc8')
            f.label('图 书 馆',0,5.76,.72,.78,'957853',True)
        f.box(0,31.76,.12,L+.6,1.26,1.55,6,1.)
        f.box(0,5.74,-2.45,L,.55,6.2,6,1.)
        # Backing at slab edges and narrow corner returns.
        # Inward-facing faces are modelled separately to keep the glazing clear.
        if k==1:f.box(0,2.75,-.22,L,5.5,.2,11,.88)
        if k in (1,3):
            for s in [-1,1]: f.box(s*(L/2-2.4),2.8,ground_offset,5.,5.6,1.,6,1.,hit=True)
        if k!=1:
            length=(L-aperture)*.5
            for s in [-1,1]:
                u=s*(L-length)/2
                f.box(u,2.75,ground_offset-.12,length,5.5,.25,6,1.,hit=True)
                f.window(u,2.82,ground_offset+.07,length-.2,4.95,1.54,4.95,'537782',1)
                f.box(s*aperture/2,2.7,ground_offset,.42,5.4,.74,METAL,'6e6c68')
                # Indoor aspect of the wall.
                f.box(u,2.3,ground_offset-.28,length,4.0,.18,11,.84)
            f.box(0,4.85,ground_offset,aperture,1.21,.4,6,.94,hit=True)
            f.box(0,4.29,ground_offset+.36,aperture,.08,.16,LIGHT,'fce6b8')
            f.label('北 航 图 书 馆     /     L I B R A R Y',0,4.85,ground_offset+.22,.37,'48423b')
        else:f.hit(0,2.75,0,L,5.5,.36)
    import reading
    reading.fitout(m)
    dome(m,x,z)
    for sign in [-1,1]:
        for j in range(4):
            for e in [-1,1]:
                m.box(x+sign*(11.8+j*5.2),4.8,z+e*29,.09,.045,32,LIGHT,'ffe7c4')
    # Paired reading areas and service counters in view from the axial doors.
    for s in [-1,1]:
        for u in [-1,1]:
            for j in range(4):
                xx=x+s*(12+j*4.35)
                m.box(xx,1.37,z+u*36,.73,2.6,11,11,.8,hit=True)
                for l in range(6):m.box(xx,.29+l*.46,z+u*36,.84,.065,11,11,1.)
                prev=m.limit;m.limit=55
                for l in range(5):
                    for q in range(22):
                        m.box(xx,.49+l*.46,z+u*36-5.13+q*.485,.798,.36-.025*(q%3),.44,SOLID,['a18169','787054','705349','ded0b8','414c58','8e4c40'][(l*3+j+q*q)%6])
                m.limit=prev
            for j in range(3):
                desk(m,x+s*(8+j*5.7),z+u*22)
    for s in [-1,1]:
        for xx in [-13,13]:
            m.pipe((x+xx,.1,z+s*13),(x+xx,5.64,z+s*13),.52,6,1.,16)
            m.hit(x+xx,2.7,z+s*13,.97,5.4,.97)
        m.lights.append([x,4.3,z+s*26,11,1.22,'ffdcad','inside'])
    m.lights.append([x,7.8,z,23,2.7,'ffe7c7','inside'])
    # Roof terraces, photovoltaic strips, service screens.
    for s in [-1,1]:
        for j in [0,1]:
            m.box(x+s*26.7,31.9,z+(j*2-1)*26,6,.32,32,METAL,'35455c')
            for a in range(12):
                m.box(x+s*26.7,32.07,z+(j*2-1)*26-15+a*2.7,6,.038,.07,METAL,'a8aeb2')
        for i in range(8):m.box(x+s*30.72,32.7,z-12+i*3,3.2,2.3,2.4,6,.83)

def dome(m,x,z):
    m.transform((0,-5.45,0))
    m.pipe((x,30.6,z),(x,31.61,z),13.48,METAL,'958269',64,cap=False)
    for j in range(7):
        r=12.62*sqrt(1-(j/7)**2);y=31.52+j*3.9/7
        m.ring((x,y,z),Y,r,.083,METAL,'6c645b',56,5)
    for i in range(32):
        a=i*tau/32
        def q(j):return (x+sin(a)*12.62*cos(j*pi/16),31.52+3.9*sin(j*pi/16),z+cos(a)*12.62*cos(j*pi/16))
        for j in range(8):m.bar(q(j),q(j+1),.10,.14,METAL,'867a65')
    m.ring((x,31.45,z),Y,12.8,.22,LIGHT,'f3e2c6',64,6)

    m.clear_xf()

def desk(m,x,z):
    m.box(x,.92,z,3.85,.10,1.4,11,1.,hit=True)
    for i in [-1,1]:
        m.box(x+i*1.42,.51,z,.12,.78,1.32,11,.77)
        for j in [-1,1]:
            m.box(x+i*.92,.54,z+j*.94,.6,.095,.52,11,1.)
            m.box(x+i*.92,.81,z+j*1.2,.60,.51,.07,11,1.)
            m.box(x+i*.92,.32,z+j*.94,.082,.5,.08,METAL,'5d5a53')
            m.box(x+i*.92,.16,z+j*.94,.5,.05,.43,METAL,'4c4745')
            m.box(x+i*.85,.985,z+j*.35,.47,.03,.32,SOLID,'d9d1be')
    m.box(x,1.41,z,3.26,.043,.12,LIGHT,'ffedc9')
    m.box(x,1.14,z,.056,.51,.08,METAL,'6e675c')
