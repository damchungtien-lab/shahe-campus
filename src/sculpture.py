"""Bespoke bronze for the south promenade. The relief is newly lettered, not a photo."""
from mesh import *
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import cv2
BRONZE='514d44'
FONT=Path('game/art/fonts/LXGWWenKai-Medium.ttf')
@lru_cache(120)
def ideograph(text):
    im=Image.new('L',(288,288))
    font=ImageFont.truetype(str(FONT),243)
    ImageDraw.Draw(im).text((144,144),text,fill=255,font=font,anchor='mm',stroke_width=2)
    contours,hierarchy=cv2.findContours(np.asarray(im),cv2.RETR_CCOMP,cv2.CHAIN_APPROX_SIMPLE)
    result=Polygon()
    for c in contours:
        a=cv2.approxPolyDP(c,1.55,True).reshape(-1,2)
        if len(a)<3:continue
        shape=Polygon([(x/240.-.60,.6-y/240.) for x,y in a]).buffer(0)
        result=result.symmetric_difference(shape)
    return result.buffer(0)
def relief(m,shape,lo,hi,col,wrap=None,tex=DARKMETAL):
    def p(u,y,v):return (u,y,v) if wrap is None else wrap(u,y,v)
    for poly in poly_iter(shape):
        poly=orient(poly,sign=1.)
        for tri in shp.constrained_delaunay_triangles(poly).geoms:
            a=list(tri.exterior.coords)[:3]
            if not tri.exterior.is_ccw:a.reverse()
            m.face([p(x,y,hi) for x,y in a],tex,col)
            m.face([p(x,y,lo) for x,y in reversed(a)],tex,shade(col,.83))
        for line in [poly.exterior,*poly.interiors]:
            for a,b in pair(list(line.coords)):
                m.face([p(*a,lo),p(*b,lo),p(*b,hi),p(*a,hi)],tex,shade(col,.86))
def calligraphy(m,x,y,z,text,size,depth,col,tex=DARKMETAL):
    for j,ch in enumerate(text):
        if ch.isspace():continue
        def fx(u,v,w):return x+(j-(len(text)-1)*.5+u)*size,y+v*size,z+w
        relief(m,ideograph(ch),0,depth,col,fx,tex)
def bell(m):
    X0=6.92;Z0=253.52
    m.transform((X0,.105,Z0))
    # Granite plinth, offset apron on each of the four sides.
    for j in range(3):
        w=7.74-j*.51;d=6.1-j*.52
        m.box(0,.07+.14*j,0,w,.145,d,9,1.)
        m.box(0,.138+.14*j,0,w+.02,.028,d+.02,6,.83)
    m.hit(0,3.97,0,5.4,7.87,3.8)
    m.hit(0,.11,0,7.24,.29,5.64)
    m.pipe((0,.41,0),(0,.55,0),1.72,DARKMETAL,'323636',48)
    profile=[(.5,1.57),(.59,1.6),(1.33,1.51),(1.39,1.45),(4.70,1.24),(4.92,1.18),(5.11,1.03),(5.32,.81),(5.48,.37),(5.51,.07)]
    for j,((y,r),(y2,r2)) in enumerate(pair(profile)):
        m.pipe((0,y,0),(0,y2,0),r,DARKMETAL,'474844' if j in [1,3,4,5] else '363936',64,r2,False)
    for r,y in [(1.57,.59),(1.5,1.35),(1.26,4.65)]:m.ring((0,y,0),Y,r,.032,METAL,'646050',48,5)
    m.limit=100
    for s,columns in [(1,['求真拓新','尚德务实']),(-1,['知行合一','德才兼备'])]:
        for i,text in enumerate(columns):
            for j,ch in enumerate(text):
                def project(a,b,dep):
                    h=4.23-j*.78+b*.71
                    radius=(1.45+(h-1.39)*(-.21/3.31))+dep
                    ang=((i-.5)*.83+.72*a)/1.36
                    return (sin(ang)*radius*s,h,cos(ang)*radius*s)
                relief(m,ideograph(ch),-.006,.052,'777467',project)
    # Continuous fretwork band and studs.
    for i in range(32):
        a=i*tau/32
        for k in range(2):
            y=.76+k*.31
            length=.145
            for j in range(3):
                dx=length-.022*j
                u=a+(.018*j)
                p=(sin(u)*1.602,y+j*.057,cos(u)*1.602)
                q=(sin(u+dx)*1.602,y+j*.057,cos(u+dx)*1.602)
                m.bar(p,q,.038,.032,DARKMETAL,'5b584e')
        if i in (6,7,8,24,25,26):
            for h in [1.76,2.47,3.18,3.89]:
                r=1.45-(h-1.39)*.064
                m.ball((r*sin(a),h,r*cos(a)),(.14,.14,.14),DARKMETAL,'736d5e',9,6)
    m.limit=0
    # Cursive side strokes. The vertical bronze forms are solid sweeps.
    a=Polygon([(-.42,5.42),(-.1,5.48),(-.22,5.87),(-1.4,5.69),(-1.92,5.46),(-2.18,4.82),(-2.40,1.28),(-2.62,1.04),(-3.1,.92),(-3.21,.51),(-1.95,.53),(-1.76,4.08),(-1.57,4.57),(-1.27,4.99),(-.93,5.16),(-.61,5.17)])
    b=Polygon([(.08,5.68),(1.19,5.66),(1.66,5.48),(1.92,5.07),(2.49,1.28),(2.81,1.24),(2.85,1.61),(3.07,1.61),(3.22,.83),(3.08,.51),(1.78,.52),(1.51,4.18),(1.21,4.86),(.67,5.22)])
    for p in [a,b]:
        relief(m,p.buffer(.074,quad_segs=3).buffer(-.065),-.86,.93,BRONZE)
    stroke=[(-1.41,.53),(-1.41,4.04),(-1.11,4.08),(-.6,4.35),(-.27,4.63),(-.09,4.93),(-.06,5.36),(.23,5.48),(.29,5.05),(.22,4.75),(-.1,4.35),(-.51,3.99),(-.97,3.74),(-.97,.54)]
    relief(m,Polygon(stroke),.44,1.13,'565147')
    # Open interlocking cloud crown and crossbar, both sides visible.
    arc1=LineString([(-.04,6.61),(-.94,6.61),(-1.16,6.70),(-1.29,6.89),(-1.29,7.10),(-1.21,7.32),(-1.06,7.46),(-.74,7.53),(.99,7.53),(1.17,7.40),(1.31,7.19),(1.32,6.92),(1.17,6.68),(.97,6.59),(.68,6.55),(-.73,6.55),(-1.01,6.46),(-1.23,6.24),(-1.23,6.01),(-1.11,5.82),(-.91,5.73),(.04,5.73),(.14,5.83),(.14,6.27)])
    arc2=LineString([(-.41,6.53),(1.09,6.52),(1.39,6.43),(1.53,6.15),(1.53,5.89),(1.31,5.48)])
    relief(m,arc1.buffer(.158,quad_segs=4,cap_style=2),-.64,.71,'554f42')
    relief(m,arc2.buffer(.183,quad_segs=4,cap_style=2),-.55,.53,'555147')
    m.box(-.1,7.72,0,3.72,.3,1.32,DARKMETAL,'474638')
    for y in [6.19,6.91]:
        m.box(-1.58,y,0,.7,.27,.61,DARKMETAL,BRONZE)
        m.box(-1.95,y,0,.38,.47,.74,DARKMETAL,'49463e')
    for s in [-1,1]:
        for k in [-1,1]:
            x=s*3.91;z=k*2.86
            m.box(x,.12,z,.38,.24,.33,METAL,'444443')
            m.box(x,.26,z,.325,.035,.295,NIGHT,'ffdb94')
            m.lights.append([X0+x*.83,1.12,Z0+z,5.25,1.08,'ffc170','night'])
    m.clear_xf()

