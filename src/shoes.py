"""Build the small, deterministic PCM shoe library from Nox Sound's CC0 takes.
Original source indices and lossless trims live under data/foley. The room
tails use early reflections only, so long fast runs never build up a drone.
"""
from pathlib import Path
import struct
import soundfile as sf
import numpy as np
from scipy import signal
from functools import lru_cache
RATE=32000
FILES=Path("data/foley")
OUT=Path("game/sound/shoes.bin")
@lru_cache(None)
def source(name,k):
    p=FILES/f"{name}_{k:02d}.flac"
    x,s=sf.read(p)
    assert s==48000,p
    return x
def filter_(x,hz,kind,order=2):
    return signal.sosfilt(signal.butter(order,hz,kind,fs=RATE,output='sos'),x)
def loud(x):
    # Equalise short transients rather than matching the peak of each file.
    return np.sqrt(np.sum((filter_(x,240.,'highpass')+.48*x)**2)/(.18*RATE))
@lru_cache(None)
def take(key,n=1):
    x=signal.resample_poly(source(key,n),2,3)
    x=filter_(x,58.,'highpass')
    env=signal.fftconvolve(abs(x),np.ones(96)/96,'same')
    start=np.argmax(env>.085*env.max())
    x=x[max(0,start-245):]
    x[:67]*=np.linspace(0,1,67)
    return x/max(.00001,loud(x))
def put(x,src,gain,delay=0.):
    begin=round(delay*RATE)
    n=min(len(src),len(x)-begin)
    x[begin:begin+n]+=src[:n]*gain
def render(kind,pose,i):
    k=i+1
    run=pose==1
    land=pose==2
    label=['Walk','Run','Jump_Land'][pose]
    def shoe(surface):
        if land:return take(surface+'_'+label,1+i%(2 if surface=='Wood' else 3))
        if surface=='Tile' and run:return take('Tile_Run',1+i%6)
        if surface=='Grass' and not run:return take("Walk_Grass_Mono",k)
        return take(surface+'_'+label,k)
    x=np.zeros(int(RATE*(.54 if land else .372 if run else .428)))
    delay=.013+(i%3)*.005
    if kind=='grass':
        put(x,shoe('Grass'),.89)
        put(x,shoe('DirtyGround'),.38,delay)
    if kind=='earth':
        put(x,shoe('DirtyGround'),1.)
    if kind=='road':
        put(x,shoe('Rock'),.7)
        put(x,shoe('Tile'),.45,delay)
    if kind=='rubber':
        put(x,shoe('Tile'),.72)
        put(x,shoe('Wood'),.23,delay)
    if kind=='stone':
        put(x,shoe('Tile'),.81)
        put(x,shoe('Rock'),.24,delay*.68)
    if kind=='wood':
        put(x,shoe('Wood'),.83)
        put(x,shoe('Tile'),.38,delay)
    if kind=='hall':
        put(x,shoe('Tile'),.89)
        put(x,shoe('Wood'),.17,.021)
    if kind=='snow':
        put(x,shoe('Snow'),1.)
        put(x,shoe('DirtyGround'),.18,delay)
    if kind=='wet':
        put(x,shoe('Rock'),.76)
        put(x,shoe('Tile'),.39,.009)
        put(x,filter_(take('WaterV1_Walk',k),670.,'highpass'),.24,delay)
    if kind in ('hall','wood'):
        dry=x.copy()
        for t,g in [(.013,.113),(.029,-.076),(.046,.096),(.058,-.064),(.084,.062),(.103,-.03),(.144,.019)]:
            put(x,dry,g,t)
    # Reduce the near-mic low end and de-emphasise little sole clicks.
    x=filter_(x,86.,'highpass')
    x=filter_(x,5450. if kind in ('wood','grass') else 7330.,'lowpass')
    if kind=='rubber':x=filter_(x,2950.,'lowpass')
    x[-1880:]*=np.linspace(1.,0.,1880)**2
    x=np.tanh(x*.109/max(.00001,loud(x)))
    x=x[:1+np.nonzero(abs(x)>.00005)[0][-1]]
    return np.rint(x*32760).astype('<i2')
KINDS=['grass','earth','road','rubber','stone','wood','hall','snow','wet']
def build():
    test=[]
    samples=0
    with OUT.open('wb') as f:
        f.write(struct.pack('<4sII',b'SHO1',RATE,len(KINDS)))
        for kind in KINDS:
            f.write(struct.pack('<I',len(kind)))
            f.write(kind.encode())
            for pose in [0,1,2]:
                n=3 if pose==2 else 8
                f.write(struct.pack('<I',n))
                for i in range(n):
                    pcm=render(kind,pose,i)
                    f.write(struct.pack('<I',len(pcm)))
                    f.write(pcm.tobytes())
                    samples+=1
                if pose==0:
                    clip=np.zeros(int(RATE*1.7))
                    for j in range(4):
                        put(clip,render(kind,pose,(j*3)%8)/32768,.88,j*.34)
                    test.append(clip)
    print(OUT,samples,OUT.stat().st_size)
    Path('.cache').mkdir(exist_ok=True)
    sf.write('.cache/shoe_mix.wav',np.concatenate(test),RATE)
if __name__=='__main__':build()

