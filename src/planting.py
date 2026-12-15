"""Campus planting plan and offline soft occlusion field."""
from mesh import *
from ground import mroad,join
import cv2
def planting(m,g):
    from airsport import on_course
    rnd=random.Random(199310)
    R=rnd.uniform
    rows=[]
    taken={}
    open_space=g['grass']
    region=rect(0,4,962,886)
    buildings=[]
    for row in m.colliders:
        x,y,z,w,h,d,a=row
        if w>620 or h<2.12 or y+h*.5<2.1 or a!=0:continue
        buildings.append(rect(x,z,w,d))
    for x,z,w,d in m.extras.get('plots',[]):buildings.append(rect(x,z,w,d))
    for p,x,h,z,a,s in m.extras.get('props',[]):
        if p in ['bench','notice','bins','bouquet','park_lamp','avenue']:buildings.append(rect(x,z,1.4,1.4))
    buildings.extend([rect(x,z,2.1,2.1) for x,y,z,_,_,_ in m.extras.get('rides',[])])
    # Reserve the track and courts, the site of the clock and the main gate.
    avoid=join(buildings+[rect(362,259,257,257),rect(8,253,25,25),
        rect(6,433,101,33),rect(454,7,56,43),rect(326,84,19,19)])
    plantable=open_space.intersection(region).difference(avoid.buffer(1.2,quad_segs=2))
    beds=plantable.buffer(-.50,quad_segs=2);shp.prepare(beds);shp.prepare(plantable)
    def put(x,z,kind=0,sc=1.0,d=4,force=False,tint=0.0):
        if not force and not shp.contains_xy(beds,x,z):return
        i=int(x//5);j=int(z//5)
        for a in range(i-1,i+2):
            for b in range(j-1,j+2):
                for q,r in taken.get((a,b),[]):
                    if (x-q)**2+(z-r)**2<d*d:return
        taken.setdefault((i,j),[]).append((x,z))
        scale=R(.91,1.1)*sc
        rows.append([round(x,2),round(z,2),kind*2+rnd.randrange(2),round(scale,3),round(R(-pi,pi),3),round(R(.08,.90) if tint==0 else tint,2)])
        # Filter after random draws so established groves keep their layout.
        if (on_course(x,z) or abs(z-(480.96-.01144*x))<15.1 or abs(z-(-470.47-.00285*x))<15.1
          or abs(x-(530.89+.00437*z))<17.4 or abs(x-(-497.68+.03925*z))<15.1):
            rows.pop()
            return
        if abs(x)>426 or abs(z)>410:
            for cx,cz,yaw,wide,label in m.extras['gates']:
                u=(x-cx)*cos(yaw)-(z-cz)*sin(yaw)
                v=(x-cx)*sin(yaw)+(z-cz)*cos(yaw)
                if -4.<v<70. and abs(u)<(17. if label=='南门' else min(9.,wide*.43)):
                    rows.pop()
                    return
        w=[.45,.36,.33,.47,.39,.31][kind]*scale
        m.hit(x,1.5,z,w,3.3,w)
    # Fountain and bell axes. Retain unobstructed views to the glass link.
    for s in [-1,1]:
        for u,breed,scale in [(24,2,.94),(35,1,1.05),(48,2,1.05),(59,0,.92)]:
            for v in [-69,-61,-53,-46,-34,-27,-22,-10,-3,4,17,26,34]:
                put(s*u+R(-.33,.33),v+R(-.51,.51),breed,scale,4,False,.93 if breed==2 else 0)
        for v in seq(-66,33,7.7):put(s*62.4,v,4,.79,4.2)
        for v in seq(167,313,8.6):
            put(6+s*23.5,v,0,1.17,4,True,R(.31,.94))
            put(6+s*30.2,v+.65,2,.99,4,True,R(.4,1.0))
        for v in seq(333,414,8.6):
            put(10+s*31,v,0,1.14,4,True)
            put(10+s*37,v,1,1.13,4,True)
    for x,z in [(-19,110),(-13,94),(11,76),(36,80),(59,103),(52,128),(42,145),(-17,135)]:
        put(x,z,3,1,5,True)
    put(-41.52,116.16,0,1.45,4,True,.85)
    # Avenue rows on both sides of the long through road, outside crosswalks.
    for x in seq(-424,475,8.3):
        if min(abs(x-u) for u in [-315,-170,-73,0,74,164,220,332,426])<10:continue
        for s in [-1,1]:
            put(x+R(-.19,.19),mroad(x)+s*11.62+R(-.19,.19),0 if s>0 else 2,1.10,5)
    for v in seq(-411,403,8.7):
        for x in [207.6,232.0,-181.7,157.3]:
            put(x+R(-.25,.25),v,0 if x>205 else 2,1.,4.6)
    for p,w in g.get('roads',m.extras['roads']):
        path=LineString(p)
        for k in np.arange(3,path.length-2,9.4):
            v=path.interpolate(k);after=path.interpolate(k+.4)
            dx=after.x-v.x;dz=after.y-v.y
            for side in [-1,1]:
                t=side*(w*.5+4.66)/.4
                if R(0,1)<.87:put(v.x-dz*t,v.y+dx*t,rnd.choice([0,0,1,2]),R(.81,1.13),5.0)
    # Botanical walks, residential courtyards and lakeside groves.
    for x0,z0,x1,z1,n in [(-317,81,-167,303,380),(-67,70,163,166,166),(171,58,210,310,148),(-183,-238,158,-175,198),(-440,420,480,460,450),(-15,-410,153,-255,121),(238,-418,485,-226,145),(-478,-418,-340,-185,115),(238,-202,440,36,120),(-540,-480,494,478,1045)]:
        for i in range(n):
            x=R(x0,x1);z=R(z0,z1)
            if x0==-540 and -68<x<68 and -110<z<47:continue
            if x>223 and 40<z<140:continue
            put(x,z,rnd.choice([0,0,0,1,2,2,4,4,4,5,5]),R(.58,1.15),R(4.3,7.1))
    # The scenery outside campus is a silhouette, not a street map.
    for sign in [-1,1]:
        for i in range(187):
            pos=sign*R(495,553)
            put(pos,R(-485,485),rnd.choice([0,1,4]),R(.68,1.46),5,True)
            put(R(-495,495),sign*R(471,519),rnd.choice([0,1,2]),R(.72,1.39),5,True)
    detail=[]
    def bush(x,z,size=1.,t=0):
        if shp.contains_xy(plantable,x,z) and not on_course(x,z,1.43):
            detail.append([round(x,2),round(z,2),t,round(size*R(.86,1.13),2),round(R(-pi,pi),2)])
    for s in [-1,1]:
        for x in [21.84,31.92,63.1]:
            for z in np.arange(-71,38,.75):bush(s*x+R(-.16,.16),z,.72)
        for z in np.arange(165,307,.9):bush(6+s*20.4+R(-.16,.16),z,.57)
        for z in np.arange(78,300,1.15):bush(219+s*10.1,z,.66)
    for x,z,kind,sc,t,v in rows:
        if abs(x)>480 or abs(z)>445:continue
        if rnd.random()<.44:
            for i in range(rnd.randrange(2,6)):bush(x+R(-1.27,1.27),z+R(-1.27,1.27),R(.5,1.36))
        if rnd.random()<.78:
            for i in range(8):bush(x+R(-1.6,1.6),z+R(-1.6,1.6),R(.5,1.06),1 if rnd.random()<.84 else 2)
    for _ in range(4500):
        x,z=R(-68,175),R(-78,340)
        bush(x,z,R(.26,.73),1 if rnd.random()<.93 else 2)
    print('trees',len(rows),'understory',len(detail))
    m.extras['trees']=rows
    m.extras['undergrowth']=detail
    bake_footprints(m,rows,detail)
def bake_footprints(m,trees,bushes):
    n=2048;mask=np.full((n,n),255,dtype=np.uint8)
    def at(x,z):return (round(x*2+1024),round(z*2+1024))
    for x,y,z,w,h,d,angle in m.colliders:
        if w>600 or y-h*.5>1.51 or min(w,d)<.85:continue
        val=40 if h>5 else 112
        ps=cv2.boxPoints((at(x,z),(w*2+1,d*2+1),-degrees(angle)))
        cv2.fillPoly(mask,[np.int32(ps)],val)
    soft=cv2.GaussianBlur(cv2.erode(mask,np.ones((9,9),np.uint8)),(0,0),8.)
    near=cv2.GaussianBlur(mask,(0,0),1.78)
    trees_ao=np.full_like(mask,255)
    for x,z,k,s,t,v in trees:
        cv2.circle(trees_ao,at(x,z),int(6.5*s),156,-1)
    for x,z,k,s,t in bushes:
        if k==0:cv2.circle(trees_ao,at(x,z),max(1,round(1.55*s)),97,-1)
    tree_mask=cv2.GaussianBlur(trees_ao,(0,0),2.8)
    for x,z,k,s,t,v in trees:cv2.circle(trees_ao,at(x,z),1,30,-1)
    a=cv2.addWeighted(near,.56,soft,.44,0)
    b=cv2.addWeighted(tree_mask,.81,cv2.GaussianBlur(trees_ao,(3,3),.8),.19,0)
    baked=cv2.multiply(a,b,scale=1/255.)
    cv2.imwrite('game/art/occlusion.png',baked)

