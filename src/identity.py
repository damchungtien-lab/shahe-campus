"""Wind Letters desktop mark and loading screen, constructed with the same
four folded edges, ink, paper and gilding used by the in-game journal."""
from pathlib import Path
from math import cos, pi,sin
from PIL import Image,ImageDraw,ImageFont
import numpy as np
out=Path('game/art')
fonts=out/'fonts'
gold='#ffd597'
paper='#fff3d5'
jade='#83e2d3'
ink='#0a2030'
def fold(draw,x,y,w):
    def p(a,b):return round(x+w*(a-50)*.01),round(y+w*(b-50)*.01)
    a,b,c,d,e,f=p(3,44),p(100,7),p(61,88),p(42,65),p(29,87),p(27,56)
    draw.polygon([a,b,f],paper)
    draw.polygon([f,b,d,e],'#a85e39')
    draw.polygon([e,d,p(48,71)],'#f19e5f')
    draw.polygon([d,b,c],gold)
    draw.polygon([b,p(50,70),d],'#ffdfac')
def icon():
    w=2048
    pic=Image.new('RGBA',(w,w),(0,0,0,0))
    s=ImageDraw.Draw(pic)
    s.rounded_rectangle((48,48,w-48,w-48),radius=457,fill=ink,outline='#3d6372',width=30)
    s.arc((247,226,1810,1789),346,292,fill=jade,width=62)
    s.arc((377,356,1680,1659),105,243,fill='#3c888d',width=17)
    s.ellipse((273,1570,415,1712),fill=gold)
    fold(s,1024,1010,1456)
    pic=pic.resize((512,512),Image.Resampling.LANCZOS)
    pic.save(out/'fold.png')
    pic.save(out/'fold.ico',sizes=[(q,q) for q in [16,24,32,48,64,128,256]])
def splash():
    k=2
    w,h=1600*k,900*k
    x,y=np.meshgrid(np.arange(w,dtype='f')/k,np.arange(h,dtype='f')/k)
    alpha=np.exp(-.000008*((x-888)**2*.25+(y-419)**2))
    v=np.stack([9+9*alpha,28+35*alpha,42+34*alpha],2)
    img=Image.fromarray(v.astype('uint8'))
    s=ImageDraw.Draw(img)
    def text(x,y,a,d,f,c):
        font=ImageFont.truetype(str(fonts/(f+'.ttf')),d*k)
        s.text((k*x,k*y),a,font=font,anchor="mm",fill=c)
    def box(x,y,u,v,c):
        s.rectangle((k*x,k*y,k*u,k*v),fill=c)
    def path(pts,c,d):
        s.line([(int(k*x),int(k*y)) for x,y in pts],fill=c,width=round(k*d))
    for i in range(11):
        r=136+i*16
        s.arc(tuple(k*e for e in (844-r*1.9,370-r,844+r*1.9,370+r)),185+i,339-i*3,fill='#184153',width=2)
    for sign in [-1,1]:
        for i in range(47):
            x=800+sign*(28+i*8.28)
            y=680+abs(i-18)*.2
            box(x,y,x+3.5,767,'#193c4e')
        for y in [676,680,760,767]:
            path([(800+sign*26,y),(800+sign*419,y)],'#224858',1.)
        path([(800+sign*127,764),(800+sign*243,846)],'#284d5b',1.)
    for i in range(42):
        sky='#214656' if i%2 else '#20414f'
        x=416+np.sin(i*.91)*43+i*7.2
        y=778+(i%19)*4.19
        path([(x,y),(x+193.,y)],sky,.93)
        path([(1561-x,y),(1282-x,y)],sky,.72)
    s.ellipse((737*k,178*k,863*k,304*k),outline='#578282',width=2)
    fold(s,800*k,244*k,107*k)
    text(789,413,'沙河',155,'MaShanZheng-Regular',paper)
    box(948,396,982,452,'#c7563d')
    for n,letter in enumerate('风信'):text(964,411+27*n,letter,23,'MaShanZheng-Regular',paper)
    path([(601,548),(656,548)],gold,1.1)
    path([(944,548),(999,548)],gold,1.1)
    text(800,545,'风  的  来  信',35,'LXGWWenKai-Medium',gold)
    text(801,610,'S H A H E      /      W I N D    L E T T E R S',18,'BarlowCondensed-SemiBold','#91bfbe')
    img.resize((1600,900),Image.Resampling.LANCZOS).save(out/'boarding.png',optimize=True)
if __name__=="__main__":icon();splash()

