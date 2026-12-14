"""Original music for Wind Letters, played on modal piano, plucked strings and
slow oscillating pads. The soundscape and all foley are synthesized offline.
All notes, impulse responses and noise are generated here; no sample packs.
"""
from pathlib import Path
from scipy.signal import butter,sosfilt,fftconvolve
from functools import lru_cache
import numpy as np, subprocess
try:
    from imageio_ffmpeg import get_ffmpeg_exe
    FFMPEG=get_ffmpeg_exe()
except ImportError:FFMPEG='ffmpeg'
S=32000
out=Path('game/sound')
out.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(19521025)
twopi=np.pi*2
def sec(n):return np.arange(round(n*S),dtype='float32')/S
def filter_(a,freq,kind='lowpass',p=3):return sosfilt(butter(p,freq,btype=kind,fs=S,output='sos'),a,axis=0).astype(np.float32)
def noise(n):return rng.normal(0,1,n).astype(np.float32)
def band(n,lo,hi):
    q=filter_(noise(n),[lo,hi],'bandpass')
    return q/(q.std()+1e-12)
def tone(f,t,phase=0.):return np.sin(twopi*f*t+phase)
def envelope(t,a=.012,d=.85,r=.24):
    return (1.-np.exp(-t/a))*np.exp(-t/d)*np.clip((t[-1]-t)/r,0,1)
def piano(n,hold=2.8,kind='felt'):
    return key(n,round(hold,2),kind)
@lru_cache(maxsize=128)
def key(n,hold,kind):
    freq=440*2.**((n-69)/12)
    t=sec(hold)
    amp=0.
    if kind=='pad':
        for i,v in enumerate([1.,.33,.14,.068,.031]):
            for k in [-1,1]:
                f=(i+1)*freq*(1.+.00232*k)
                amp+=tone(f,t,k*.19*np.sin(3.*t)+1.21*i)*v
        a=.7
        return amp*envelope(t,a,hold*1.15,min(1.21,hold*.39))*.4
    if kind=='glass':
        for a,r in zip([1.,.32,.22,.14,.1],[1.,2.008,3.023,5.02,7.41]):
            amp+=tone(freq*r,t,r*.82)*a*envelope(t,.028,2.71/r**.7,min(.64,hold/3))
        return amp*.75
    if kind=='bass':
        return (tone(freq,t)+.31*tone(2*freq,t)+.19*tone(3*freq,t))*envelope(t,.014,1.4,.19)
    if kind=='guitar':
        for j,v in enumerate([.96,.66,.31,.19,.108,.11,.043,.037,.028,.015]):
            k=j+1
            amp+=tone(freq*k*(1+.000016*k*k),t,k*.337+np.sin(25.*t)*.024*k)*v*envelope(t,.003,1.28/k**.68,.18)
        amp+=band(len(t),1060,3500)*.05*envelope(t,.0008,.015,.17)
        return amp
    for j,v in enumerate([.93,.64,.31,.146,.093,.058,.069,.032,.042,.023,.011,.012]):
        k=j+1
        f=freq*k*(1+.000074*k*k)
        if f>14500:break
        g=1+.11*np.sin(t*3.24+k)
        amp+=g*(tone(f,t,j*.66)+.48*tone(f*1.00128,t,j*.61))*v*envelope(t,.005,1.99/k**.71,min(.35,hold/3))
    amp+=band(len(t),432,3700)*.041*envelope(t,.00087,.027,.13)
    return amp*.69
def put(buf,signal,at,gain=1.,pan=0.,wrap=False):
    a=round(at*S)
    if wrap:a%=len(buf)
    if a>=len(buf):return
    offset=max(0,-a);a=max(0,a)
    sign=signal[offset:]
    if buf.ndim==2 and sign.ndim==1:sign=np.stack((sign*(1-pan*.76),sign*(1+pan*.76)),axis=-1)
    mx=min(len(sign),len(buf)-a)
    if mx<=0:return
    buf[a:a+mx]+=gain*sign[:mx]
    if wrap and mx<len(sign):buf[:len(sign)-mx]+=gain*sign[mx:]
def space(q,t60=2.1,wet=.31,wrap=False):
    n=len(q)
    def rev(a):
        t=sec(t60)
        ir=band(len(t),330,5600)*np.exp(-6.95*t/t60)
        ir*=np.clip((t-.018)*33,0,1)
        ir/=np.sqrt(np.sum(ir**2))
        ir[round(.058*S)]+=.47;ir[round(.134*S)]+=.32;ir[round(.278*S)]+=.18
        r=fftconvolve(a,ir)
        if wrap:r[:len(r)-n]+=r[n:]
        return r[:n]
    if q.ndim==1:return q+rev(q)*wet
    return np.stack([q[:,i]+rev(q[:,i])*wet for i in range(2)],axis=1).astype(np.float32)
def save(name,buf,vol=.85,bridge=0.,fade=.005):
    q=np.asarray(buf,dtype=np.float32)
    if bridge:
        n=round(bridge*S);a=np.linspace(0,np.pi/2,n)
        if q.ndim==2:a=a[:,None]
        q[:n]=np.cos(a)*q[-n:]+np.sin(a)*q[:n]
        q=q[:-n]
    elif fade>0.:
        n=min(round(fade*S),len(q)//3)
        if n:
            f=np.linspace(0,1,n)
            if q.ndim>1:f=f[:,None]
            q[:n]*=f;q[-n:]*=f[::-1]
    q=q-np.mean(q,axis=0)
    normalize=np.max(np.abs(q))+.000001
    q=np.tanh(q*(1.53/normalize))*vol
    if not np.isfinite(q).all():raise ValueError('Non-finite sample '+name)
    proc=subprocess.run([FFMPEG,'-nostdin','-hide_banner','-loglevel','error','-f','f32le','-ac',str(q.shape[1] if q.ndim>1 else 1),'-ar',str(S),'-i','pipe:0','-c:a','libvorbis','-q:a','5','-y',str(out/(name+'.ogg'))],input=q.astype('<f4').tobytes(),check=True)
    print(name,round(len(q)/S,2),'s')
def bells():
    t=sec(12.)
    q=np.zeros((len(t),2),np.float32)
    mode=[.49,1.,1.187,1.498,2.01,2.602,2.981,3.772,4.15,4.52,5.822,7.412,8.32,9.41,11.02]
    for i,(r,a) in enumerate(zip(mode,[.72,1.,.54,.29,.65,.26,.12,.19,.11,.18,.04,.074,.04,.018,.03])):
        f=212.74*r
        body=0.
        for b in [1.,.9993]:
            body+=tone(f*b,t,1.28*i)*envelope(t,.005+.002/r,3.2/(.6+r*.22),1.8)
        put(q,body,0,a*.5,rng.uniform(-.43,.43))
    put(q,band(len(t),80,1400)*np.exp(-t*41.),0,.25)
    save('century',space(q,3.7,.425),.88)
    for name,f,ratios in [('cycle',1620,[1,1.36,2.42]),('ding',783.99,[1,1.51,2.01]),('click',520,[1,2.01])]:
        t=sec(2.1 if name!='click' else .197)
        q=0.
        for j,r in enumerate(ratios):
            q+=tone(f*r,t)*(.51**j)*envelope(t,.002,.36 if name!='click' else .046,.123)
        if name=='cycle':q+=np.roll(q,4821)*.7
        save(name,q)
    for n in range(9):save('note'+str(n),space(piano(60+[0,2,4,5,7,9,11,12,14][n],3.8),2.15,.37),.83)
    for name,seq in [('photo_success',[74,81,83,86]),('start',[64,67,71,78]),('mail',[71,76,78,83,86,90]),('achievement',[62,69,74,78,79,81,86,90]),('purr_note',[72,76,79]),('ring',[83,90])]:
        b=np.zeros((round(S*(2.3+.158*len(seq))),2),dtype=np.float32)
        for i,n in enumerate(seq):put(b,piano(n,2.1,'glass'),i*.146,.9-i*.047,rng.uniform(-.56,.56))
        save(name,space(b,1.64,.41))
def foley():
    for n in range(4):
        t=sec(.42)
        foot=band(len(t),71,143)*envelope(t,.002,.054)
        foot+=band(len(t),280,9450-n*1160)*envelope(t,.0016,.026)*.24
        foot+=np.roll(band(len(t),95,640)*envelope(t,.0008,.043),round((.062+.012*n)*S))*.54
        save('step'+str(n),foot)
    for name,tone_,roll in [('grass',5210,.126),('water',2360,.165),('skid',1950,.31)]:
        t=sec(.79)
        s=band(len(t),280,tone_)*envelope(t,.016,roll)
        s+=band(len(t),68,169)*envelope(t,.003,.052)*.63
        save(name,s,.72)
    t=sec(.44)
    snip=band(len(t),700,4100)*envelope(t,.0005,.02,.04)+.48*tone(316,t)*envelope(t,.001,.04,.08)
    save('shutter',snip+np.roll(snip,round(.085*S))*.81+np.roll(snip,round(.121*S))*.3)
    t=sec(1.14)
    save('jump',band(len(t),125,1100)*envelope(t,.084,.12))
    save('bump',space(band(len(t),33,222)*envelope(t,.004,.136)+band(len(t),260,2400)*envelope(t,.004,.043)*.4,.63,.22))
    save('horn',(tone(380,t)+.8*tone(475,t)+.67*tone(760,t))*(1-np.exp(-t*67))*np.clip((.411-t)/.14,0,1))
    save('meow',(tone(539,t+(.047/2.28)*np.sin(2.28*twopi*t))+.19*tone(1078,t+(.05/2.34)*np.sin(2.34*twopi*t))+.14*band(len(t),560,1200))*envelope(t,.118,.27)*np.clip((.684-t)*6,0,1))
    t=sec(2.83)
    for name,f,rate in [('tires',178,9.),('rotor',172,4.),('engine',139,6.),('bus',81,7.)]:
        wind=band(len(t),44,322)*.28+band(len(t),135,2361)*.154
        if name=='tires':
            wind+=np.maximum(0,tone(rate,t))**21*band(len(t),1215,4456)*.24
        else:
            wind+=sum([tone(f*k,t,.01*np.sin(22.*k*t))*.51**k for k in range(1,6)])
            wind+=.213*tone(f*.5,t)
            wind+=(.3 if name=='rotor' else .08)*tone(rate*8,t)
        save(name,wind,.79,.53)
    s=sec(2.4)
    q=0.
    for i in range(4):
        u=sec(.455)
        short=(tone(391,u+.001*np.sin(42*u))+.71*tone(641,u)+.37*band(len(u),380,2110))*envelope(u,.012,.074)
        if not isinstance(q,np.ndarray):q=np.zeros(len(s))
        put(q,short,.27*i,.8)
    save('duck',q,.78)
def wings():
    # Rustle / pressure pulses, separated in time like a small flock.
    t=sec(1.71)
    buf=np.zeros(len(t),np.float32)
    for j in range(5):
        for i in range(6):
            u=t-(j*.085+i*.155)+.047
            pulse=np.exp(-((u-.052)/.036)**2)
            buf+=pulse*band(len(t),180+j*31,680+i*139)*np.exp(-i/3)
            buf+=band(len(t),1750,5410)*.19*np.exp(-((u-.07)/.024)**2)*np.exp(-i/5)
    save('wings',buf,.68)
def ambient():
    for name in ['wind','insects','rain','fountain','birds','courtyard','quiet']:
        t=sec(29.3)
        bg=np.zeros((len(t),2),np.float32)
        for k in range(2):
            noise1=band(len(t),60,1160)
            slow=filter_(noise(len(t)),.62)
            slow/=slow.std()
            gain=np.clip((.59+.145*slow),.19,1.)
            if name=='wind':
                bg[:,k]=(.56*band(len(t),86,420)+.15*band(len(t),580,3690))*gain+.17*band(len(t),42,156)
            if name=='insects':
                bg[:,k]=noise1*.065
                for i in range(17):
                    rate=rng.uniform(.47,1.23)
                    sweep=tone(rate*4.01,t)**6
                    bg[:,k]+=tone(rng.uniform(2581,5072),t)*sweep*np.maximum(0.,tone(rate*.29,t,rng.uniform(0.,6.)))**3*rng.uniform(.11,.31)
            if name in ['rain','fountain']:
                bg[:,k]=(.41*band(len(t),62,329)+.26*band(len(t),343,7850)+.12*noise(len(t)))*gain
            if name=='quiet':bg[:,k]=.35*band(len(t),40,215)*gain+.11*band(len(t),634,2810)
            if name=='courtyard':bg[:,k]=band(len(t),240,1100)*gain*.127+band(len(t),53,162)*.06
        if name=='birds':
            bg+=np.stack([band(len(t),680,4500)*.018 for _ in range(2)],axis=1)
            for i in range(17):
                at=rng.uniform(0,len(t)/S-.81);pan=rng.uniform(-1.,1.)
                f=rng.uniform(1740.,3650.)
                for n in range(rng.integers(1,6)):
                    dur=rng.uniform(.045,.19)
                    u=sec(dur)
                    freq=f*(.88+.14*np.sin(u*2*np.pi/dur+rng.random()*3.))*(1.+rng.uniform(-.17,.37)*u/dur)
                    chirp=np.sin(twopi*np.cumsum(freq)/S)*np.sin(np.pi*u/dur)**2
                    put(bg,chirp,at,rng.uniform(.07,.41),pan)
                    at+=dur+rng.uniform(.04,.165)
        if name=='courtyard':
            for i in range(248):
                n=rng.uniform(.14,.77)
                u=sec(n);base=rng.uniform(102,289)
                f=base*(1.+.071*np.sin(u*17.+i)+.072*np.sin(u*6.9))
                phase=twopi*np.cumsum(f)/S
                hum=sum([np.sin(phase*k)*rng.uniform(.21,.76)/k for k in range(1,6)])*np.sin(np.pi*u/n)**1.18
                put(bg,hum,rng.uniform(0.,29.),rng.uniform(.037,.166),rng.uniform(-.88,.88))
        if name in ['rain','fountain']:
            for n in range(1952 if name=='rain' else 361):
                u=sec(.11);f=rng.uniform(672,3753)
                r=tone(f,u*(1.+2.*u))*envelope(u,.00051,.011,.04)
                put(bg,r,rng.uniform(0.,29.),rng.uniform(.096,.48),rng.uniform(-.99,.99))
        save(name,bg,.79,1.64)


def compose(section):
    # D major, suspended seconds and open fifths. The five notes played on the
    # piano in the theatre are woven into the melody of the school song.
    bpm=[81,100,68][section];beat=60./bpm
    measures=[40,40,32][section]
    length=round(measures*4*beat*S)
    mix=np.zeros((length,2),dtype=np.float32)
    chords=[[50,57,61,64,66,69],[45,52,55,59,62,64],[47,54,57,62,66,69],[43,50,54,59,62,69],
            [42,49,54,57,61,64],[43,50,55,59,62,66],[40,47,52,57,59,66],[45,52,57,59,62,64],
            [47,54,57,62,64,66],[45,52,57,61,64,69],[43,50,54,59,62,66],[50,57,62,64,66,69],
            [40,47,55,59,62,67],[42,49,54,57,61,64],[43,50,55,59,62,69],[45,52,55,59,62,64]]
    # Position within bar, MIDI pitch, relative duration.
    phrases=[
        [(0,62,1.35),(1.5,64,.41),(2,67,.75),(3,69,.82)],
        [(0.,74,2.31),(2.5,71,.46),(3.,69,.82)],
        [(.5,66,1.12),(2,64,.54),(2.75,62,1.03)],
        [(.25,59,1.8),(2.,62,1.65)],
        [(0.,57,.86),(1.,61,.62),(1.75,64,1.15),(3.,66,.7)],
        [(0.,67,1.45),(1.66,66,.36),(2.,64,1.52)],
        [(.5,59,.92),(1.5,62,.54),(2.,64,1.71)],
        [(0.,62,1.27),(1.5,61,1.3),(3.47,57,.47)],
        [(0.,71,1.57),(1.83,69,.53),(2.58,66,1.26)],
        [(.0,64,1.61),(2.01,69,.43),(2.52,73,1.22)],
        [(.0,74,1.43),(2.02,71,.71),(3.,67,.93)],
        [(0.,66,2.51),(2.71,69,.37),(3.22,74,.58)],
        [(.0,76,1.91),(2.,74,.83),(3.,71,1.01)],
        [(.5,69,1.04),(2.,66,.55),(2.77,64,1.07)],
        [(0.,62,1.31),(1.65,59,.66),(2.49,62,1.25)],
        [(0.,64,2.01),(2.5,61,.54),(3.,57,.65)]]
    kick_t=sec(.5)
    kick=tone(55,kick_t,1.-10*np.exp(-kick_t*41))*envelope(kick_t,.002,.106)
    hat_t=sec(.182)
    hat=filter_(noise(len(hat_t)),5941,'highpass')*envelope(hat_t,.001,.034,.052)
    tip=band(len(hat_t),499,3669)*envelope(hat_t,.0008,.041,.06)
    def hit(note,when,gain=1,hold=1.9,instrument='felt',pan=0.):
        put(mix,piano(note,hold,instrument),when*beat,gain,pan,True)
    for bar in range(measures):
        phrase=(bar+(0 if section==0 else (8 if section==1 else 4)))%16
        start=bar*4
        chord=chords[phrase]
        octave=-12 if section==2 else 0
        energy=.56+.44*np.sin(np.pi*(bar+.43)/8.)**2
        for j in range(1,5):
            hit(chord[j]+octave,start+.052*j,.081*energy,5.5,'pad',(-1)**j*.68)
        hit(chord[0]-12,start,.54,2.67,'bass',.005)
        seq=[[0,1,3,4,2,4,5,3],[0,3,2,4,1,4,2,5],[0,1,4,2,4,5,4,2]][section]
        for i,j in enumerate(seq):
            if section==2 and i in (1,3,5) or (bar in [7,15,31,39] and i>3):continue
            if bar<4 and i%2 and section==0:continue
            hit(chord[j],start+i*.5+rng.uniform(-.016,.019),.227*energy*(.79 if i%2 else 1.),1.71,'guitar' if section==1 else 'felt',.41 if i%2 else -.37)
        if section!=2 and bar>=4 and bar<measures-4:
            hit(chord[1]-12,start+2.56,.31,1.25,'bass')
            if section==1 or bar>=16 and bar<32:
                for k in range(8):
                    put(mix,hat,beat*(start+k*.5+.027),.035 if k%2 else .018,-.32,True)
                for k in [0,2.54]:put(mix,kick,(start+k)*beat,.35,0.,True)
                for k in [1,3]:put(mix,tip,(start+k+.009)*beat,.079,.32,True)
        if bar not in [0,1,2,3] or section==1:
            for i,(offset,n,d) in enumerate(phrases[phrase]):
                if section==2 and i%2==1:continue
                voice='felt' if section==0 else ('guitar' if section==1 else 'glass')
                if section==0 and bar>=24 and bar<32:voice='glass'
                hit(n+(12 if section==1 and bar>=16 else 0),start+offset+.029,.47 if section==0 else .41,min(4.,d*beat+.68),voice,-.11)
                if bar>=20 and bar<32:hit(n+12,start+offset+.052,.12,d*beat+1.,'glass',.32)
        if bar in [3,7,11,15,19,23,27,31,39]:
            for k,j in enumerate([2,4,3,5]):hit(chord[j]+12,start+2.44+k*.36,.133,2.7,'glass',.45)
    mixed=space(mix,2.68 if section!=2 else 3.9,.31 if section==0 else (.241 if section==1 else .48),True)
    mixed=filter_(mixed,34,'highpass')
    mixed=filter_(mixed,11700.)
    save(['letters','airport','nocturne'][section],mixed,.877,0.,0.)
def attention():
    t=sec(1.06)
    y=np.zeros_like(t)
    for start,f in [(0.,440.),(.153,523.251),(.304,659.255)]:
        q=np.maximum(t-start,0.)
        y+=(1.-np.exp(-q*173.))*np.exp(-q*7.14)*(tone(f,q)+.29*tone(f*2.001,q)+.13*tone(f*.5,q))
    save("alert",y,.81)
def doors():
    # Two detents on the handle, then a rubber-seal air transient, the panel
    # resonances and a much lighter metallic return from the latch.
    for shut in (False,True):
        t=sec(.57 if shut else .43)
        y=np.zeros_like(t)
        for start,rate,level in ([(.018,1.,1.),(.042,1.45,.43),(.082,2.8,.13)] if shut else [(.017,1.7,.54),(.086,1.17,.95),(.128,3.31,.13)]):
            f=t-start;q=np.maximum(f,0)
            a=(1.-np.exp(-1302*q))*np.exp(-q*rate*(22 if shut else 43))
            panel=sum(tone(h*rate,q)*g*np.exp(-q*h*.05) for h,g in [(72,.98),(126,.57),(232,.36),(421,.18),(956,.133),(2105,.11)])
            click=band(len(t),1380,6980)*np.exp(-q*116)
            y+=a*level*(panel*(.86 if shut else .34)+.28*band(len(t),109,836)+.37*click)
        y+=np.exp(-((t-(.037 if shut else .16))*(22. if shut else 8.5))**2)*band(len(t),141,1140)*(.15 if shut else .047)
        save("shut" if shut else "latch",y,.91)
if __name__=='__main__':
    import sys
    if '--music' not in sys.argv:
        bells();foley();ambient();wings();doors();attention()
    if '--fx' not in sys.argv:
        for i in range(3):compose(i)

