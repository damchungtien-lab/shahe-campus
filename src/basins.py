"""Fictional depth and underwater scenery. Shorelines stay on the survey.
The mirror pool deck spans the channel, leaving a passage for the diver.
"""
from mesh import *

POOL_FLOOR=-4.60
LAKE_FLOOR=-6.90

def rock(m,rng,x,z,y,size):
    rings=[]
    az=rng.uniform(.0,tau)
    for j,(height,s) in enumerate([(0.,.82),(.38,1.),(.72,.57),(.849,.12)]):
        ring=[]
        for i in range(7):
            a=tau*i/7+az
            r=size*s*rng.uniform(.83,1.17)
            ring.append((x+r*cos(a),y+size*(height+rng.uniform(-.075,.075)),z+.75*r*sin(a)))
        rings.append(ring)
    col=shade(rng.choice(['787869','989486','5b6259','787765']),rng.uniform(.89,1.33))
    for ra,rb in pair(rings):
        for i in range(7):m.face([ra[i-1],rb[i-1],rb[i],ra[i]],SOLID,shade(col,rng.uniform(.83,1.08)))
    m.face(rings[-1][::-1],SOLID,col)

def reeds(m,rng,x,z,y,k):
    # Twisted, tapered ribbons. Tangled clusters give underwater parallax.
    for j in range(rng.randint(6,11)):
        a=rng.random()*tau
        d=rng.uniform(.06,.38)
        h=k*rng.uniform(.37,1.10)
        span=rng.uniform(.026,.069)
        col=shade(rng.choice(['658d4d','7d9845','307c56','b0b354','588457']),rng.uniform(.86,1.24))
        for i in range(6):
            s=i/5
            r=d+s*s*.32*h
            t=a+s*1.44
            pos=(x+r*cos(a)+.095*sin(s*4.+a),y+h*s,z+r*sin(a)+.15*s)
            v=mul((cos(t),.13*sin(t),sin(t)),span*(1.-.99*s*s))
            q,e=sub(pos,v),add(pos,v)
            if i:
                paircol=shade(col,.28+s*.86)
                for visual in [(l,b,e,q),(l,q,e,b)]:
                    m.face(visual,-16,paircol,uv=[(0,s-.2),(1,s-.2),(1,s),(0,s)])
            l,b=q,e

def mirror(m,pool):
    m.flat(pool,POOL_FLOOR,9,'a9cacf')
    m.sides(pool,.089,POOL_FLOOR-.08,9,'a9c5c3')
    # Ceramic bands, recessed drain channels and inlaid light tracks.
    for x in (-15.3,-7.2,0.,7.2,15.3):
        m.sheet(x,-17,.122,114.8,POOL_FLOOR+.015,-6,'6e7c7a')
        for z in seq(-72,38,6.):
            m.sheet(x,z,.038,1.46,POOL_FLOOR+.019,-4,'87effa')
    for z in (-73.98,40.,-19.78):
        m.sheet(0,z,31.73,.21,POOL_FLOOR+.021,-6,'577e81')
    for s in (-1.,1.):
        m.box(s*15.939,-.77,-17,.043,.092,114.9,-2,'5b7077')
        for z in seq(-71,37,4.):
            m.box(s*15.901,-.77,z,.03,.034,1.44,-4,'ffdda3')
    m.box(0.,-.102,-19.78,32.04,.399,3.0,8,'b2bbbc')
    m.pipe((0,-.305,-19.78),(0,.09,-19.78),4.20,8,'bebfb4',52)
    for x in [-11,11]:
        m.pipe((x,POOL_FLOOR,-19.78),(x,-.25,-19.78),.44,6,1.,14,.40)
        for y in (-.52,-4.15):
            m.ring((x,y,-19.78),Y,.45,.023,LIGHT,'85f3f2',18,5)
    for n,z in enumerate([-65.,-38.,5.,25.]):
        for r in (2.49,2.68):
            m.ring((0.,POOL_FLOOR+.03,z),Y,r,.026,PAINT,'ecbb75',56,4)

def south_lake(m,lake):
    rng=random.Random(9078)
    bottom=LAKE_FLOOR
    m.flat(lake,bottom,14,'cbdabe')
    m.sides(lake,.07,bottom-.1,17,'868574')
    # Shelves ring the edges, leaving the centre free for swimming.
    coast=lake.buffer(-.75).exterior
    m.limit=120
    for i in range(168):
        p=coast.interpolate(i/168.,normalized=True)
        size=rng.uniform(.65,2.8)
        rock(m,rng,p.x,p.y,bottom-.26,size)
        if i%3==1:rock(m,rng,p.x,p.y,bottom+size*.48,size*.59)
    inside=lake.buffer(-1.95)
    for _ in range(348):
        x,z=rng.uniform(-14,60),rng.uniform(76,144)
        if not inside.contains(Point(x,z)):continue
        if rng.random()<.44:
            for _ in range(4):
                rock(m,rng,x+rng.uniform(-1.2,1.2),z+rng.uniform(-1.2,1.2),bottom-.041,rng.uniform(.14,.66))
        else:
            for _ in range(rng.randint(2,6)):
                reeds(m,rng,x+rng.uniform(-.74,.74),z+rng.uniform(-.74,.74),bottom-.012,rng.uniform(.73,1.90))
    m.limit=0

