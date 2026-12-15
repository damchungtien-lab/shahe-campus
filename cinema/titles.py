"""Typesetting for the in-game trailer. Draw the Chinese calligraphy,
the seal and flight trace with the same three fonts bundled in the game.
All entries are optically anchored in 2560 x 1080 picture coordinates.
"""
import math
from functools import lru_cache
from PIL import Image, ImageFont, ImageDraw
import cv2
import numpy as np
from shots import ROOT
FONTS=ROOT/'game'/'art'/'fonts'
FACES=['LXGWWenKai-Medium.ttf','MaShanZheng-Regular.ttf','BarlowCondensed-SemiBold.ttf']
W,H=2560,1080
S=2
PAPER='#fff9e9'
GOLD='#f5cd97'
SLATE='#98b8bf'
RED='#b4432e'
def ease(x,a=0.,b=1.):
    u=max(0,min(1,(x-a)/(b-a)))
    return u*u*(3-2*u)
def val(v):return int(round(S*v))

@lru_cache(maxsize=32)
def font(n,size):return ImageFont.truetype(str(FONTS/FACES[n]),val(size))
def label(d,cx,cy,s,fs,face=0,space=0.,fill=PAPER):
    f=font(face,fs)
    length=sum(f.getlength(i) for i in s)+val(space)*(len(s)-1)
    x=cx*S-length/2
    l,t,r,b=f.getbbox(s)
    y=cy*S-(b+t)/2
    for i in s:
        d.text((round(x),round(y)),i,font=f,fill=fill)
        x+=f.getlength(i)+val(space)

def stroke(d,xy,color,width):
    d.line([(val(x),val(y)) for x,y in xy],fill=color,width=val(width),joint='curve')

def plane(d,x,y,r,col=GOLD,angle=0.):
    ca=math.cos(angle);sa=math.sin(angle)
    def coord(pts):
        return [(val(x+(u*ca-v*sa)*r),val(y+(v*ca+u*sa)*r)) for u,v in pts]
    d.polygon(coord([(1.,-.84),(-1.21,.012),(-.31,.152)]),fill=col)
    d.polygon(coord([(1.,-.84),(-.167,.218),(.1,.73)]),fill='#e5ad69')
    d.line(coord([(-.22,.27),(-.73,.75)]),fill=col,width=val(1.7))
    d.line(coord([(-.45,.22),(-1.12,.72)]),fill=col,width=val(1.35))

def paint(kind):
    im=Image.new('RGBA',(W*S,H*S))
    d=ImageDraw.Draw(im)
    if kind=='imprint':
        label(d,1262,428,'沙河',324,1,4)
        d.rounded_rectangle((val(1606),val(425),val(1665),val(535)),radius=val(5),fill=RED)
        d.rounded_rectangle((val(1610),val(429),val(1661),val(531)),radius=val(4),outline='#fbb38d',width=val(1.))
        for i,c in enumerate('风信'):label(d,1635,455+48*i,c,43,1,.0)
        label(d,1280,687,'风的来信',88,0,36,GOLD)
        for s in [-1,1]:
            stroke(d,[(1280+s*282,688),(1280+s*454,688)],GOLD,1.35)
            d.ellipse(tuple(val(q) for q in (1277+s*281,685,1283+s*281,691)),fill=GOLD)
        label(d,1283,802,'SHAHE    /    WIND LETTERS',32,2,8.5,PAPER)
    if kind=='caption':
        label(d,1280,967,'北京航空航天大学沙河校区    ·    非官方原创游戏',31,0,4.25,'#d2ddd8')
    if kind=='take':
        plane(d,130,989,17.5,PAPER)
        label(d,265,990,'游戏实机画面',27,0,3.1)
        label(d,532,989,'IN-GAME FOOTAGE',26,2,4.2)
        stroke(d,[(382,978),(382,1002)],PAPER,1.4)
    if kind=='line':
        label(d,1280,887,'再回沙河，你会先去哪儿？',57,0,7.7)
    if kind=='where':
        label(d,363,860,'北京 · 沙河',67,0,10.6)
        label(d,364,940,'SHAHE     /     BEIJING',25,2,7.0,GOLD)
        stroke(d,[(119,822),(119,964)],GOLD,3.)
    return im
@lru_cache(maxsize=8)
def card(kind):
    im=paint(kind)
    a=np.asarray(im.resize((W,H),Image.Resampling.LANCZOS))
    mask=a[:,:,3].astype('f')/255.
    color=a[:,:,2::-1].copy()
    if kind=='imprint':
        # Warm reflected light at the lower edge of the paper grain.
        f=np.linspace(0,1,H)[:,None]
        grad=np.clip((f-.28)*2.73,0,1)[:,:,None]
        tint=np.array([-38,-25,-5],dtype='f')
        rng=np.random.default_rng(8711)
        motion=rng.normal(0,3,(H,W,1)).astype('f')
        color=np.clip(color.astype('f')+grad*tint+motion,0,255).astype('uint8')
    shadow=cv2.GaussianBlur(mask,(0,0),6.)
    return color,mask,shadow
def overlay(img,kind,weight,motion=0.):
    if weight<=0.:return img
    color,mask,shadow=card(kind)
    # Use the alpha support of the whole title to avoid processing empty space.
    x0,x1,y0,y1={'take':(34,790,879,1080),'line':(615,1945,771,1006),
                'imprint':(661,1900,151,897),'caption':(477,2083,907,1059),'where':(44,804,731,1056)}[kind]
    cut=np.s_[y0:y1,x0:x1]
    m=mask[cut]
    a=color[cut]
    glow=shadow[cut]
    if kind=='imprint':
        h,w=m.shape
        ratio=1.+.059*(1.-ease(motion,0.,4.69))
        pivot=(w*.5,h*.5)
        t=cv2.getRotationMatrix2D(pivot,0,ratio)
        t[1,2]+=10*(1-ease(motion,0.,2.3))
        a=cv2.warpAffine(a,t,(w,h),flags=cv2.INTER_LINEAR)
        m=cv2.warpAffine(m,t,(w,h))
        glow=cv2.warpAffine(glow,t,(w,h))
        shine=np.exp(-((np.arange(w,dtype='f')/w-motion*.38+.31)/.121)**2)
        a=(a.astype('f')+shine[None,:,None]*np.array([34.,22.,9.],dtype='f')).clip(0,255)
    alpha=m*weight
    shaded=img[cut]*(1.-.69*glow[:,:,None]*weight)
    img[cut]=np.clip(shaded*(1-alpha[:,:,None])+a*alpha[:,:,None]+.5,0,255).astype('uint8')
    return img

def trace(img,sec):
    if sec<0 or sec>=4.8:return img
    crop=Image.new('RGBA',(W*S,342*S))
    d=ImageDraw.Draw(crop)
    def rail(t):
        x=298+1602*t
        y=263+58*math.sin(5.6*t-.29)-117*t
        return x,y
    u=ease(sec,0.,2.36)
    trail=max(.0,u-.59+.59*ease(sec,1.7,2.98))
    if trail<u:
        points=[rail(k) for k in np.linspace(trail,u,121)]
        for i in range(120):
            c=(255,207,142,int(171*(i/119)**1.14))
            stroke(d,points[i:i+2],c,1.33)
    x,y=rail(u)
    plane(d,x,y,25.+8*ease(sec,.02,2.72),GOLD,.17+.39*(1-u))
    a=np.asarray(crop.resize((W,342),Image.Resampling.LANCZOS))
    mask=a[:,:,3:4].astype('f')/255*ease(sec,0.,.16)*(1-ease(sec,3.73,4.69))
    img[:342]=(img[:342]*(1-mask)+a[:,:,2::-1]*mask).astype('uint8')
    return img

def title(img,seconds):
    if .71<seconds<4.87:
        overlay(img,'take',.93*ease(seconds,.71,1.29)*(1-ease(seconds,4.37,4.87)))
    if 7.64<seconds<11.17:
        overlay(img,'where',ease(seconds,7.64,8.27)*(1-ease(seconds,10.57,11.17)))
    if 76.61<seconds<81.29:
        overlay(img,'line',ease(seconds,76.61,77.35)*(1-ease(seconds,80.32,81.29)))
    if seconds>=84.6:
        x=seconds-85.
        overlay(img,'imprint',ease(x,-.03,.66),x)
        overlay(img,'caption',ease(x,.76,1.46)*.924)
        trace(img,x-.17)
    return img

