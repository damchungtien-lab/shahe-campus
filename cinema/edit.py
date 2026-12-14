"""Edit the real-time game captures into the official 90s in-game trailer.

The director records at 48 fps with no cross-frame blending. The crop is
2560x1080 inside each 2560x1440 negative, retaining the centre of the lens.
No frame interpolation or separate landscape assets are required.
"""
from pathlib import Path
from collections import deque
from functools import lru_cache
from concurrent.futures import ThreadPoolExecutor
import argparse, math, sys, json, time, subprocess
import cv2
import numpy as np
from imageio_ffmpeg import get_ffmpeg_exe
from shots import A,B,CUT,PICKUPS,clips,ROOT,timeline,BEAT
import titles
from titles import W,H,ease

CACHE=ROOT/'.cache'
SCORE=CACHE/'film'/'score.wav'
OUT=ROOT/'build'/'Film'
OUT.mkdir(parents=True,exist_ok=True)
FF=get_ffmpeg_exe()
cv2.setNumThreads(1)
FPS=48
TAKES={k:CACHE/('angles' if k in PICKUPS else ('negativeA' if k in A else 'negativeB'))/k for k in CUT}
# Grades are calibrated against the campus render. Lift night exposures and
# preserve the dusk highlight shoulder. Avoid crossfades between different days.
WARM={'threshold','horizon','wheels','glare','slip','sunrun','flyby','brew','letter','newday'}
COOL={'storm','nightcar','evening','snow','depth','shower','piano'}
LIFT={'nightwalk':1.24,'nightcar':1.178,'storm':1.164,'evening':1.119,
      'snow':1.031,'depth':1.13,'brew':1.064,'shower':1.058,'piano':1.24,
      'hand':1.054,'seasons':1.104,'cat':1.04,'newday':1.03,'ink':1.05,
      'horizon':.972,'flyby':.955,'sunrun':.963}
SAT={'flyby':1.23,'sunrun':1.21,'horizon':1.186,'storm':1.091,'depth':.95,
     'rush':.956,'evening':.97,'shower':.917,'snow':.95,'skyroom':.929}
CROP_Y={'snow':150,'hand':172,'ink':174,'ring':168,'track':184,
        'wheels':180,'glare':147,'exhibit':153,'piano':205,'depth':208}

@lru_cache(None)
def grade(key):
    # Lift, gamma and gain in sRGB. A soft toe leaves detail in clothing at dusk.
    q=np.arange(256,dtype='f')/255
    low=key in {'nightwalk','piano','storm','nightcar','evening','seasons'}
    q=np.clip(q*LIFT.get(key,1.),0,1.15)
    y=q.copy()
    y=y*(1.+.12*np.sin(np.pi*(q-.5))*np.minimum(1.,(1.12-q)*4.))
    if not low:y=q+.071*np.sin(np.pi*2*(q-.5))*.76
    y=np.maximum(y,0.)
    y=.015+.986*y
    high=np.maximum(.0,y-.79)
    y=np.minimum(.79,y)+.211*(1.-np.exp(-high/.211))
    dark=np.clip(1.-q/.41,0,1)**1.7
    bright=np.clip((q-.19)/.775,0,1)**1.7
    warm=key in WARM
    curve=np.stack([
        y+dark*(.044 if not low else .032)-bright*(.031 if warm else .006),
        y+dark*.021+bright*.002,
        y+dark*.007+bright*(.027 if warm else .009)
    ],axis=-1)
    if key in COOL:curve[:,0]+=.009
    lut=np.rint(np.clip(curve*255,0,255)).astype('uint8').reshape(1,256,3)
    sat=SAT.get(key,1.068)
    matrix=(np.eye(3)*sat+np.array([.0722,.7152,.2126])[None,:]*(1.-sat)).astype('f')
    return lut,matrix
@lru_cache(maxsize=2)
def lens():
    x=(np.arange(W,dtype='f')-W*.5)/(W*.5)
    y=(np.arange(H,dtype='f')-H*.5)/(H*.5)
    d=(x*x)[None,:]+(.734*y*y)[:,None]
    v=1.-.126*d**1.67/1.74
    return np.repeat(v[:,:,None],3,axis=2)
@lru_cache(maxsize=2)
def noise():
    rng=np.random.default_rng(19521025)
    return np.repeat(rng.normal(0,.695,(H+153,W+191,1)).astype('f'),3,axis=2)

def read(key,i):
    f=TAKES[key]/('%05d.jpg'%i)
    a=cv2.imdecode(np.fromfile(str(f),np.uint8),cv2.IMREAD_COLOR)
    if a is None or a.shape!=(1440,2560,3):raise RuntimeError(f'Invalid negative {f}')
    top=CROP_Y.get(key,180)
    return a[top:top+H]
def render(data):
    key,local,idx=data
    return finish(read(key,local),key,idx)
def finish(inter,key,idx):
    t=idx/FPS
    lut,matrix=grade(key)
    source=cv2.transform(cv2.LUT(inter,lut),matrix)
    # Small optical bloom only above white, computed at quarter resolution.
    small=cv2.resize(source,(W//4,H//4),interpolation=cv2.INTER_AREA)
    small=cv2.subtract(small,(190.,190.,190.,0.))
    bloom=cv2.resize(cv2.GaussianBlur(small,(0,0),6.65),(W,H))
    source=cv2.addWeighted(source,1.,bloom,.135,0)
    grain=noise()
    dy,dx=(idx*71)%153,(idx*139)%191
    img=cv2.multiply(source,lens(),dtype=cv2.CV_32F)
    cv2.add(img,grain[dy:dy+H,dx:dx+W],img)
    img=cv2.convertScaleAbs(img)
    if t>=84.42:
        shade=.28*ease(t,84.42,85.)+.615*ease(t,84.99,87.44)
        img=cv2.addWeighted(img,1.-shade,img,0.,0)
        if t>=85.:
            blur=cv2.resize(img,(640,270),interpolation=cv2.INTER_AREA)
            blur=cv2.GaussianBlur(blur,(0,0),1.65)
            alpha=.97*ease(t,85.,86.56)
            img=cv2.addWeighted(img,1.-alpha,cv2.resize(blur,(W,H)),alpha,0.)
    img=titles.title(img,t)
    fade=ease(t,0.,.957)*(1-ease(t,89.18,89.95))
    if fade<1.:img=cv2.addWeighted(img,fade,img,0.,0)
    return img

def story():
    for k,b,n in timeline():
        for i in range(n*30):
            yield k,i,b*30+i
def check():
    for k,b,n in timeline():
        folder=TAKES[k]
        m=json.loads((folder/'take.json').read_text(encoding='utf8'))
        count=int(n*30)
        if m['written']!=count:raise ValueError((k,m['written'],count))
        expected=1 if k=='wheels' else 2 if k in ('hand','go','rush','storm','nightcar') else 3 if k in ('bank','slip','sunrun') else 0
        if m['data'][-1][7]!=expected:raise ValueError((k,"actor",expected))
        if any(not (folder/('%05d.jpg'%j)).exists() for j in range(count)):raise ValueError('missing frame '+k)
    if not SCORE.exists():raise ValueError('render music.py first')
def pictures():
    check()
    frames=list(story())
    for t in [1.56,4.1,6.88,9.,13.,20.8,29.41,34.3,41.25,44.7,46.74,53.49,57.05,64.43,69.34,71.8,74.5,77.89,80.0,84.,85.66,86.52,87.48,88.86]:
        img=render(frames[round(FPS*t)])
        path=CACHE/'film'/('still%04d.jpg'%round(t*10))
        cv2.imencode('.jpg',img,[cv2.IMWRITE_JPEG_QUALITY,96])[1].tofile(path)
    print('proofs ready')
def encode():
    check()
    location=OUT/'WindLetters-Trailer.mp4'
    out=OUT/'WindLetters-Trailer.tmp.mp4'
    cmd=[FF,'-nostdin','-y','-hide_banner','-loglevel','error','-f','rawvideo','-pix_fmt','bgr24',
        '-s:v',f'{W}x{H}','-r','48','-i','pipe:0','-i',str(SCORE),'-map','0:v:0','-map','1:a:0',
        '-vf','scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p',
        '-c:v','libx264','-profile:v','high','-preset','slow','-crf','15.0','-threads','10',
        '-g','96','-maxrate','58M','-bufsize','96M','-colorspace','bt709','-color_primaries','bt709',
        '-color_trc','bt709','-c:a','aac','-b:a','320k','-ar','48000','-movflags','+faststart',
        '-metadata','title=沙河 · 风的来信 | 实机预告片','-metadata','artist=Wind Letters',
        '-metadata','comment=Original unofficial campus game | 35 in-engine shots',str(out)]
    timer=time.perf_counter()
    with subprocess.Popen(cmd,stdin=subprocess.PIPE) as proc, ThreadPoolExecutor(max_workers=4) as workers:
        entries=iter(story())
        queue=deque()
        def more():
            data=next(entries,None)
            if data:queue.append((data,workers.submit(render,data)))
        for i in range(8):more()
        total=0
        while queue:
            (key,frame,index),task=queue.popleft()
            result=task.result()
            more()
            if frame==0:print('%3.2fs %s  frame %d  render %.2fs'%(index/FPS,key,index,time.perf_counter()-timer),flush=True)
            if index!=total:raise RuntimeError('timeline discontinuity')
            proc.stdin.write(memoryview(result))
            total+=1
        proc.stdin.close()
        if proc.wait()!=0:raise RuntimeError('encoder failed')
        if total!=4320:raise ValueError(total)
    out.replace(location)
    print(location,round((time.perf_counter()-timer),2),'s')
def hd():
    src=OUT/'WindLetters-Trailer.mp4'
    dest=OUT/'WindLetters-Trailer-1080p.mp4'
    subprocess.run([FF,'-nostdin','-y','-hide_banner','-loglevel','error','-i',str(src),
        '-vf','fps=24,scale=1920:810:flags=lanczos,pad=1920:1080:0:134:black,setsar=1',
        '-c:v','libx264','-preset','slow','-crf','17','-threads','12','-level:v','4.1',
        '-profile:v','high','-g','72','-maxrate','15M','-bufsize','30M','-c:a','copy',
        '-movflags','+faststart',str(dest)],check=True)
    print(dest)
def credit():
    artist='Animal models adapted from vinish.dev/free-3d-models (CC BY 4.0, creativecommons.org/licenses/by/4.0/). Map data © OpenStreetMap contributors, openstreetmap.org/copyright.'
    for f in (OUT/'WindLetters-Trailer.mp4',OUT/'WindLetters-Trailer-1080p.mp4'):
        p=f.with_suffix('.temp.mp4')
        subprocess.run([FF,'-y','-nostdin','-hide_banner','-loglevel','error','-i',str(f),
            '-map','0','-c','copy','-metadata','comment=Original unofficial campus game | 35 in-engine shots. '+artist,
            '-metadata','copyright=Wind Letters | '+artist,'-bsf:v','h264_metadata=colour_primaries=1:transfer_characteristics=1:matrix_coefficients=1',
            '-movflags','+faststart',str(p)],check=True)
        p.replace(f)
    import shutil
    shutil.copyfile(ROOT/'cinema'/'CREDITS.txt',OUT/'CREDITS.txt')
if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--proof',action='store_true')
    p.add_argument('--hd-only',action='store_true')
    args=p.parse_args()
    if args.proof:pictures()
    else:
        if not args.hd_only:encode()
        hd()
        credit()

