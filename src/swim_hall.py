"""Recreational indoor swimming pool and surrounding deck.
Measurements refer only to the gameplay design. This basin is fictional.
"""
from mesh import *
from reading import decorate,obstacle,seat,light
def furnish(m,ceiling):
    x,z=-3.,1.
    W,D=25.,12.5
    # The floor's local origin is 128 mm above outdoor grade, and the water
    # shares the planar reflection height of the outdoor bodies of water.
    wet=-.048
    bottom=-3.39
    for side in [-1,1]:
        m.box(x+side*(W*.5+.07),bottom*.5,z,.14,-bottom,D+.33,-24,'c5eeee')
        m.box(x,bottom*.5,z+side*(D*.5+.071),W,-bottom,.142,-24,'b6ddf0')
        for edge in [4.5,10.2,15.,20.]:
            m.box(x+side*edge,ceiling-.083,z,.18,.165,22.,16,'87a7aa')
            for dz in [-8.,-4.,0.,4.,8.]:
                m.box(x+side*edge,ceiling-.183,z+dz,.127,.043,3.66,LIGHT,'f6fff3')
        for axis in [0,1]:
            w,d=(W+1.,.335) if not axis else (.335,D+.734)
            xx=x if not axis else x+side*(W*.5+.183)
            zz=z+side*(D*.5+.183) if not axis else z
            m.box(xx,.031,zz,w,.056,d,-18,'e8dfc5')
            if not axis:
                m.box(x,.014,z+side*(D*.5+.503),W+.93,.029,.265,METAL,'929796')
                for q in seq(-W*.5,W*.5,.124):m.box(x+q,.035,z+side*(D*.5+.503),.069,.024,.27,16,'d4dddd')
        # Stainless ladder with curved grips and several submerged rungs.
        for i in [-1.,1.]:
            u=x+side*9.43
            s=z+i*(D*.5-.282)
            for t in [-1.,1.]:
                xx=u+t*.341
                path=[(xx,-1.43,s),(xx,.667,s)]
                for j in range(1,13):
                    a=pi*j/12
                    path.append((xx,.667+.423*sin(a),s+i*.423*(1-cos(a))))
                path.append((xx,.0,s+i*.846))
                for a,b in pair(path):m.pipe(a,b,.031,METAL,'cccac4',8,cap=False)
            for j in range(6):
                m.box(u,.011-j*.269,s,.702,.037,.143,METAL,'9ea6aa')
    m.sheet(x,z,W,D,bottom,-24,'a1e1e8')
    for lane in range(5):
        zz=z+(lane-2)*2.5
        m.box(x,bottom+.009,zz,W-2.73,.016,.214,-24,'1e4c6a')
        for side in [-1,1]:
            edge=x+side*W/2
            m.box(edge-side*1.34,bottom+.013,zz,.185,.018,1.112,-24,'214464')
            m.box(edge-side*.029,bottom*.51,zz,.053,2.39,.179,-24,'20466a')
            m.box(edge-side*.039,-1.28,zz,.051,.154,.946,-24,'20466a')
            pad=edge+side*.87
            m.box(pad,.203,zz,.329,.417,.36,METAL,'aebec3')
            m.box(pad,.452,zz,.651,.106,.659,16,'e5e3d1')
            m.box(pad,.52,zz,.647,.033,.65,PAINT,'3279ac')
            m.label((pad+side*.186,.269,zz),str(1+lane),.228,side*pi/2,'24424e')
    for lane in range(4):
        zz=z+(lane-1.5)*2.5
        m.pipe((x-12.5,wet,zz),(x+12.5,wet,zz),.018,METAL,'4b5c65',6)
        for j in range(100):
            xx=x-12.5+j*.25
            hue='d34437' if j<12 or j>=88 or 47<j<52 else ('eaad3d' if lane in [1,2] else '2382c6')
            if j%6 in [0,1]:hue='f6f5e7'
            m.pipe((xx+.016,wet+.011,zz),(xx+.228,wet+.011,zz),.057,PAINT,hue,8)
    m.sheet(x,z,W+.036,D+.036,wet,0,'5ebdd9',kind=WATER)
    for dx in [-9.,0.,9.]:
        for dz in [-3.8,3.8]:
            light(m,x+dx,3.49,z+dz,13.4,1.96,'c8f4fe')
            light(m,x+dx,-1.78,z+dz,6.49,.821,'a2dfed')
    for s in [-1,1]:
        for q in [-1.,1.]:
            u=x+q*6.61
            for j in range(3):
                m.box(u,.391+j*.368,z+s*(8.32+j*1.062),9.73,.736,.964,-18,'c3cbcd')
                m.box(u,.76+j*.368,z+s*(8.32+j*1.062),9.67,.166,.721,PAINT,'518d9c' if j%2 else '40718a')
                for k in range(9):
                    if j==0:seat(m,u+k-4,.355,z+s*(8.27+j*1.062),pi if s>0 else .0)
            obstacle(m,u,.626,z+s*9.41,9.78,1.269,3.021)
    for u in [-8.,8.]:
        m.box(x+u,2.45,14.721,10.554,2.11,.268,METAL,'19465c')
        m.label((x+u,2.82,14.561),'自 由 泳 道    /    S H A H E',.392,pi,'b4eeee',True)
        m.label((x+u,2.08,14.56),'2 5   m        ⇄        5 0   m',.397,pi,'f4b978',True)

