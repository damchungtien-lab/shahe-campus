"""Make the luminous formations seen over the game's reflecting pool.
Every position is expressed in local Godot stage units inside the game.
This module builds a GPU point-animation asset, with no external input.
"""
from pathlib import Path
import json
from PIL import Image,ImageDraw,ImageFont
from scipy.optimize import linear_sum_assignment
from scipy.spatial.distance import cdist
import numpy as np

ROOT=Path(__file__).resolve().parents[1]
R=np.random.default_rng(1952)
N=576
def text_shape(text,width,height,font="LXGWWenKai-Medium.ttf"):
    f=ImageFont.truetype(str(ROOT/'game/art/fonts'/font),231)
    im=Image.new('L',(1300,320))
    d=ImageDraw.Draw(im)
    d.text((15,3),text,font=f,fill=255,stroke_width=3)
    im=im.crop(im.getbbox())
    im.thumbnail((390,150),Image.Resampling.LANCZOS)
    y,x=np.where(np.asarray(im)>110)
    p=np.array([width*(x/im.width-.5),height*(.5-y/im.height)]).T
    # Equal-coverage sampling avoids hard clusters at character boundaries.
    i=0
    min_dist=np.full(len(p),1.e9)
    idx=[]
    for _ in range(N):
        idx.append(i)
        min_dist=np.minimum(min_dist,np.square(p[:,0]-p[i,0])+np.square(p[:,1]-p[i,1]))
        i=np.argmax(min_dist)
    return place(p[idx])
def place(xy,z=None):
    xyz=np.zeros((N,3))
    xyz[:,:2]=xy
    xyz[:,2]=.00195*xyz[:,0]**2+R.normal(0,.36,N) if z is None else z
    return xyz
def wings():
    # Symmetrical top-view of a glider with two wingtip trails.
    p=[]
    for s in [-1,1]:
        for curve,k in [
            ([(0,11),(.77,9.43),(1.35,4.12),(30.1,.74),(32.12,2.35),(31.,-.42),(29.,-1.1),(1.12,-.27),(.57,-8.04),(7.12,-9.13),(7.8,-10.19),(.28,-9.83),(0.,-11.)],161),
            ([(2.56,1.65),(28.3,.14)],41),
            ([(.03,8.1),(.17,1.67),(.0,-5.61)],24),
            ([(32.16,1.56),(33.6,-.1),(36.9,-4.1),(38.24,-7.)],18)]:
            a=np.array(curve)
            knots=np.cumsum(np.r_[0,np.linalg.norm(np.diff(a,axis=0),axis=1)])
            t=np.linspace(0,knots[-1],k,endpoint=False)
            p.extend(zip(s*np.interp(t,knots,a[:,0]),np.interp(t,knots,a[:,1])))
        t=np.linspace(.03,1.48,44)
        p.extend(zip(s*(3.+33*np.cos(t)),1.+9.6*np.sin(t)))
    return place(np.array(p))
def spiral(phase=0.):
    k=np.arange(N)
    a=(k//6)*.068+(k%6)*np.pi/3+phase
    r=np.sqrt((1+k//6)/96.)
    return place(np.stack([35.*r*np.cos(a),12.4*r*np.sin(a)],axis=1),7.*np.cos(a)*r+2.5*np.sin(k*.079))
def wave():
    k=np.arange(N)
    x=k//8/71.*74.-37.
    y0=np.sin(x*.12+k%8*.43)*5.37+1.38*(k%8-3.5)
    return place(np.stack([x,y0],axis=1),3.7*np.cos(x*.14)+(k%8)*.42)
def halo():
    t=np.arange(N)*2*np.pi/144.
    r=1.-(np.arange(N)//144%2)*.085
    x=17*r*np.sin(t)
    y=10*r*np.cos(t)
    s=1.-2*(np.arange(N)//288)
    return place(np.stack([x+s*12.,y*np.cos(.41)+x*.38*s],axis=1),y*.37*s)

def generate():
    shapes={'wave':wave(),'shahe':text_shape('沙 河',49,21.5),
        'rings':halo(),'year':text_shape('1952',49,17,'BarlowCondensed-SemiBold.ttf'),
        'cloud':spiral(),'wing':wings(),'buaa':text_shape('北 航',49,21.5),
        'wind':spiral(1.4),'ending':wings()}
    prev=None
    data={}
    for label,places in shapes.items():
        if prev is not None:
            _,order=linear_sum_assignment(cdist(prev,places,metric='sqeuclidean'))
            places=places[order]
        # Tilt the plane about 25 degrees to face the audience.
        tilt=places[:,1]*.38
        placed=places[:,[0,2,1]].copy()
        placed[:,2]=places[:,2]+tilt
        placed[:,1]=places[:,1]*.985+.63*places[:,2]
        data[label]=np.round(placed,3).tolist()
        prev=places
    dest=ROOT/'game'/'world'/'skyletters.json'
    dest.write_text(json.dumps(data,separators=(',',':')),encoding='utf8')
    print(dest,len(shapes),N)
if __name__=='__main__':generate()

