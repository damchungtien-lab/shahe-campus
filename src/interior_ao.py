"""Local occlusion and diffuse light reach inside the 8-floor library.
One tile per story, metre aligned. Rasterize the contacts of furniture,
column bases and fittings. Also store a blurred window/atrium aperture.
"""
from pathlib import Path
import cv2
import numpy as np
from math import degrees
from reading import LEVELS,X0,Z0
def bake(m):
    tile_w,tile_h=640,896
    atlas=np.zeros((tile_h*2,tile_w*4,3),np.uint8)
    for i,y in enumerate(LEVELS):
        ink=np.zeros((tile_h,tile_w),np.uint8)
        def center(x,z):return round((x-X0)*8+tile_w/2),round((z-Z0)*8+tile_h/2)
        def shape(x,z,w,d,yaw,col):
            c=center(x,z)
            if not (-200<c[0]<tile_w+200 and -200<c[1]<tile_h+200):return
            points=cv2.boxPoints((c,(max(1.5,w*8),max(1.5,d*8)),-degrees(yaw)))
            cv2.fillConvexPoly(ink,np.int32(np.rint(points)),col)
        for key,x,sy,z,a,s,dist in m.extras['decor']:
            if abs(sy-y)<.72 and key in ('reader_chair','ficus','cabinet'):
                shape(x,z,.62*s,.66*s,a,202)
        for x,h,z,w,ht,d,a in m.colliders+m.extras['indoor_hits']:
            if h+ht*.5<y+.14 or h-ht*.5>y+1.11 or w>200:continue
            shape(x,z,w,d,a,255 if ht>1.21 else 180)
        if i in (2,3):
            shape(118.,-28.18,10.91,11.9,0.,230)
        def blur(a,s):return cv2.GaussianBlur(a.astype('float32'),(0,0),s)
        shadow=.32*blur(ink,1.34)+.29*blur(ink,4.42)+.255*blur(ink,12.)+.183*blur(ink,24.)
        z,x=np.mgrid[-56:56:1/8,-40:40:1/8].astype(np.float32)
        sun=np.zeros_like(x)
        if i>=2:
            r=np.hypot(x,z)
            sun+=.82*np.exp(-np.maximum(0,r-11)**2/112.)*min(1.,.48+.12*(i-2))
            sun+=.69*np.exp(-np.maximum(0,32.8-np.abs(x))*.188)
            sun+=.69*np.exp(-np.maximum(0,50.1-np.abs(z))*.17)
        l,top=(i%4)*tile_w,(i//4)*tile_h
        atlas[top:top+tile_h,l:l+tile_w,:]=np.clip(np.dstack([255.-blur(ink,15.),sun*255,255.-shadow]),0,255).astype(np.uint8)
    cv2.imwrite('game/art/library_ao.png',atlas)
if __name__=='__main__':
    import json
    from types import SimpleNamespace
    w=json.loads(Path('game/world/campus.json').read_text(encoding='utf8'))
    bake(SimpleNamespace(extras=w,colliders=w['hit']))

