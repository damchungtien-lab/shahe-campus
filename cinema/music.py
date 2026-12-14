"""Score and sound design for Wind Letters. Only source recordings are the
game's own generated sound bank. Run from the repository root. No network.
All cue offsets expressed in 96 BPM quarter notes unless specified.
"""
from pathlib import Path
import sys, math, subprocess, json
from functools import lru_cache
import numpy as np
from scipy import signal, ndimage
import soundfile as sf
from imageio_ffmpeg import get_ffmpeg_exe
from shots import ROOT, BEAT as B, timeline
sys.path.insert(0,str(ROOT/'src'))
import score

DIR=ROOT/'.cache'/'film'
DIR.mkdir(exist_ok=True,parents=True)
SR=48000
R=np.random.default_rng(701952)
TAU=2*np.pi
N=round(144*B*SR)
cut={k:b*B for k,b,n in timeline()}
def stereo():return np.zeros((N,2),'f')
keys=strings=orchestra=bass=drums=fx=air=None

def ts(t):return np.arange(round(t*SR),dtype='f')/SR
def hz(n):return 440.*2**((n-69)/12)
def sine(f,t,p=0):return np.sin(TAU*f*t+p)
def filt(a,f,b='low',o=2):
    return signal.sosfilt(signal.butter(o,f,btype=b,output='sos',fs=SR),a,axis=0).astype('f')
def band(t,lo,hi):
    q=filt(R.standard_normal(len(t),dtype='f'),(lo,hi),'bandpass')
    return q/(q.std()+1e-7)
def fade(t,a,d,tail=.1):
    return -np.expm1(-t/a)*np.exp(-t/d)*np.clip((t[-1]-t)/tail,0,1)
def norm(y):
    y=np.asarray(y,dtype='f')
    return y/(np.abs(y).max()+1e-8)
def curve(n,points):
    return np.interp(np.arange(n),np.array([t for t,v in points])*SR,[v for t,v in points]).astype('f')
def add(buf,sec,y,level=1.,pan=0.):
    i=round(sec*SR)
    if i>=N or i+len(y)<0:return
    v=y[max(0,-i):]
    i=max(i,0)
    v=v[:min(len(v),N-i)]
    if not len(v):return
    if v.ndim==1:
        buf[i:i+len(v),0]+=v*(level*np.sqrt(1.-pan))
        buf[i:i+len(v),1]+=v*(level*np.sqrt(1.+pan))
    else:
        buf[i:i+len(v)]+=v*(level*np.array([1-pan,1+pan],dtype='f'))
def human(b,spread=.012):return B*b+R.uniform(-spread,spread)

@lru_cache(maxsize=100)
def instrument(m,d,timbre):
    buf=score.piano(m,d,timbre)
    return norm(signal.resample_poly(buf,3,2))
def note(beat,midi,weight=1.,length=3.4,kind='felt',pan=None,delay=0):
    x=instrument(midi,length,kind)
    place=pan if pan!=None else np.clip((midi-63)*.015,-.4,.4)
    add(keys,human(beat)+delay,x,.296*weight,place)

@lru_cache(maxsize=50)
def sample(name):
    src,rate=sf.read(ROOT/'game/sound'/(name+'.ogg'),dtype='float32')
    if rate!=SR:
        gcd=math.gcd(rate,SR)
        src=signal.resample_poly(src,SR//gcd,rate//gcd,axis=0)
    return norm(src)

def cue(name,sec,lev=.18,pan=0.,speed=1.,duration=None,ramp=.012,tail=.086):
    y=sample(name)
    if abs(speed-1)>.0001:
        y=signal.resample_poly(y,100,round(speed*100),axis=0)
    if duration is not None:
        n=round(duration*SR)
        q,extra=divmod(n,len(y))
        y=np.concatenate([y]*q+[y[:extra]])
    e=curve(len(y),[(0.,0.),(ramp,1),(len(y)/SR-tail,1),(len(y)/SR,.0)])
    add(fx,sec,y*e if y.ndim==1 else y*e[:,None],lev,pan)

def room(source,decay,wet,low=180,high=6400):
    # Widely spaced early reflections plus a diffuse, decorrelated tail.
    out=source.copy()
    t=ts(decay)
    for j in range(2):
        ir=band(t,low,high)*np.clip((t-.023)*41,0,1)*np.exp(-t*6.9/decay)
        ir/=np.linalg.norm(ir)
        for delay,gain in ((.031,.27),(.067,.34),(.109,-.18),(.161,.24),(.299,.113)):
            ir[round((delay+R.uniform(-.005,.005))*SR)]+=gain
        out[:,j]+=wet*signal.fftconvolve(source[:,j]*.76+source[:,1-j]*.24,ir)[:len(source)]
    return out

# The string desk combines three players with independent bow lengths, pitch
# offsets, bow changes, vibrato, noisy attack, and upper body resonances.
def bowed(beat,midi,beats,level,side=0.,register="string",attack=.28):
    length=beats*B+.23
    t=ts(length)
    y=np.zeros(len(t),'f')
    n=4 if register!="short" else 2
    h=hz(midi)
    for i in range(n):
        spread=(i/(n-1)-.5)
        frequency=h*(1+spread*.007+R.uniform(-.0011,.0011))
        w=R.uniform(4.72,5.56)
        phi=R.uniform(-3.14,3.14)
        # Integrate vibrato as phase modulation. Slightly increasing width.
        phase=TAU*frequency*t+phi-.0039*frequency/w*np.sin(TAU*w*t+phi)*np.clip(t*4,0,1)
        phase+=.0024*frequency*np.sin(t*.97+phi)*.27
        q=np.zeros_like(t)
        for k in range(1,min(14,round(8200/frequency))):
            f=frequency*k
            a=(1./k**1.19)*(.78+.29*np.cos(k*.83+phi))
            if register=='horn':
                a=[0.,.73,1.,.61,.33,.21,.106,.05,.039,.025,.017,.013,.006,.004][k]
            else:
                a*=1.11+.7*math.exp(-((f-415)/114)**2)+.89*math.exp(-((f-1840)/690)**2)
            if register=='short':a*=1.2
            q+=a*np.sin(k*phase+i*.24*k**1.35)
        gain=(1.+.089*np.sin(5*t+phi)+.075*np.sin(8*t+2*phi))
        y+=q*gain
    gate=np.sin(np.clip(t/attack,0.,1.)*np.pi/2)**1.36
    gate*=np.clip((length-t)/min(.4,.31*length),0,1)**1.5
    if register=='short':
        gate*=np.exp(-t/.135)
        y+=.25*band(t,340,3800)*np.exp(-t*69)
    else:
        gate*=(.75-.247*np.cos(t*4.39/length))
        y+=.071*band(t,810,3930)
    y=filt(y*gate,2800. if register=='horn' else 4550.)
    add(orchestra if register=='horn' else strings,human(beat,.024),norm(y),level,side)

def string_chord(beat,mids,n,gain,attack=.36):
    for j,k in enumerate(mids):
        pan=[-.09,.37,-.48,.57,-.22][j%5]
        bowed(beat-.17+.05*j,k,n+.24,gain*[1.26,.92,.87,.73,.49][j%5],pan,'string',attack)
def foundations(beat,root,n,level=.15):
    t=ts(n*B+.18)
    f=hz(root)
    a=(.87*sine(f,t)+.34*sine(2*f,t)+.167*sine(3*f,t)+.045*sine(4.007*f,t))
    gate=(-np.expm1(-t/.047))*np.clip((t[-1]-t)/.29,0,1)
    gate*=.77+.21*np.exp(-t*2.7)+.052*np.sin(t*4)
    add(bass,beat*B,a*gate,level)


def timpani(beat,level=1.,pitch=52.,side=.0):
    t=ts(2.53)
    body=np.zeros(len(t),'f')
    for k,g in [(1.,1.),(1.48,.45),(2.13,.282),(3.1,.191),(4.4,.11),(7.93,.058),(12.17,.034)]:
        # Falling modes of a slack membrane struck away from the centre.
        p=TAU*pitch*k*(t+.012*(-np.expm1(-t*30))+.0021*(-np.expm1(-t*230)))
        body+=g*np.sin(p+.44*k)*fade(t,.004,.492/k**.41)
    body+=band(t,55,357)*fade(t,.003,.246)*.31+band(t,870,4260)*fade(t,.001,.047)*.11
    add(drums,human(beat,.006),norm(body),level*.637,side)

def percussion(beat,voice='kick',weight=1.,pan=0.):
    t=ts(1.04)
    if voice=='kick':
        y=np.sin(TAU*(47*t+5*(-np.expm1(-t*19))+1.4*(-np.expm1(-t*92))))*fade(t,.001,.21)
        y+=.083*band(t,120,4400)*fade(t,.0004,.011)
        y=np.tanh(y*1.62)
    elif voice=='rim':
        y=band(t,720,8300)*fade(t,.001,.081)*.38+band(t,115,1240)*fade(t,.001,.114)*.36
        y+=.94*sine(182,t,.087*np.sin(t*62))*fade(t,.001,.143)
        for s in [.008,.014,.022,.039]:
            y+=np.roll(band(t,420,5110)*fade(t,.0007,.027),round(SR*s))*.273
    else:
        y=band(t,4400,11240)*fade(t,.002,.057 if voice=='ride' else .027)
        y+=.57*sine(3145,t)*fade(t,.002,.018)
    add(drums,human(beat,.006),norm(y),weight*.556,pan)

def riser(to,duration=1.8,lev=.24,reverse=False):
    t=ts(duration)
    e=np.sin(t*np.pi*.5/duration)**3*np.clip((duration-t)*35,0,1)
    for s in [-1,1]:
        y=band(t,64,742)+band(t,602,5120)*.42+band(t,4700,11400)*.147
        sweep=sine(73.41,t+.146*t*t/duration)*1.28
        a=norm((y+sweep)*e)
        add(air,to if reverse else to-duration,a[::-1] if reverse else a,lev,.61*s)
def spark(beat,level=1.):
    timpani(beat,level,46.)
    riser(beat*B,2.62,level*.29,True)
    t=ts(3.856)
    y=band(t,5400,13830)*fade(t,.007,.756)+.51*band(t,1776,8600)*fade(t,.014,.642)
    for m in [965,1454,2021,2469,3089,4271,5795,7143,9721]:
        y+=sine(m,t,.87*np.sin(t*m*.011))*fade(t,.003,.62)*.14
    add(air,beat*B,norm(y),.226*level,.24)
def wind(beat,n,gain,frequency=1600.):
    t=ts(n*B)
    for j in [-1,1]:
        k=band(t,112,frequency)+.42*band(t,332,7560)
        a=(.15+np.sin(np.pi*t/t[-1])**5)*np.clip(np.minimum(t,t[-1]-t)/.17,0,1)
        add(air,beat*B,norm(k*a),gain,.66*j)
def pulse(b,m,gain,hold=.41,side=.0):
    t=ts(hold)
    f=hz(m)
    r=.479*sine(f*.499,t)+sine(f,t)
    for j in range(2,6):r+=sine(f*j,t,j*.229+np.sin(TAU*1.6*t)*j*.037)*(.65/j)*np.exp(-t*13*j*.34)
    q=np.tanh(r*1.94)*fade(t,.004,.223,.06)
    add(bass,human(b,.004),q,.331*gain,side)
def chime(m,beat,w):
    note(beat,m,w*1.15,4.2)
    note(beat,m+12,w*.43,2.8,'glass',.41,.041)
    note(beat+.75,m+12,w*.23,2.1,'glass',-.52,.04)

def compose():
    # Five notes shared with the playable concert hall. Open fifths leave
    # enough space for the detuned partials of the university bell.
    foundations(.12,33,7.8,.074)
    string_chord(0,[50,57,64],8,.046,1.32)
    string_chord(7,[43,50,59,64],5,.071,.62)
    for n,j,v in [(62,2.,.89),(64,3.,.68),(67,4.,.85),(69,6.,.78),(74,8.,1.0),(71,10.5,.62),(69,11,.55)]:
        chime(n,j,v)
    note(4,38,.68,4.2)
    note(4.04,50,.72)
    note(8,43,.77)
    # Sunrise. Full harmonic arrival, then a more intimate arpeggiated figure.
    riser(7.5,2.21,.237)
    spark(12,.98)
    for b,root,pitches in [
        (12,31,[43,50,59,62,69]),(16,26,[45,50,57,62,66]),
        (20,28,[40,47,55,59,66]),(24,24,[43,48,55,62,64]),
        (28,31,[43,50,57,59]),(32,26,[45,50,55,62])]:
        foundations(b,root,4,.161 if b<22 else .101)
        string_chord(b,pitches,4,.084 if b<22 else .062,.447)
        note(b,root+12,.81)
        for j,k in enumerate([pitches[1],pitches[2],pitches[-1],pitches[2],pitches[1],pitches[2],pitches[3],pitches[2]]):
            note(b+j*.5,k+12,.28 if j%2 else .35,2.1,'guitar',-.36+.12*(j%3))
        if b<32:timpani(b,.47,61.)
    for b,m,w in [(12,79,1.),(14,78,.46),(15,76,.54),(16,74,.87),(17.5,69,.59),(18,71,.59),(20,67,.82),(22,71,.41),(23,74,.54),(24,76,.85),(25.5,71,.53),(26,69,.67),(28,67,.72),(29,62,.49),(32,69,.49),(34,74,.41)]:
        note(b,m,w,3.7)
    # The library dome. Four rising voices answer the piano.
    for b,root,chord in [
        (36,28,[40,47,55,59,66]),(40,24,[43,48,55,62,64]),(44,31,[43,50,59,62,69]),
        (48,26,[45,50,54,62,69]),(52,24,[43,48,52,59,64]),(56,28,[40,47,55,59,66]),(60,26,[45,50,57,62,67])]:
        string_chord(b,chord,4,.084+(b-36)*.0028,.263)
        foundations(b,root,4,.164)
        note(b,root+24,.81)
        for j,k in enumerate([chord[1],chord[2],chord[3],chord[2],chord[4],chord[2],chord[3],chord[2]]):
            note(b+j*.5,k+12,.31 if j%2 else .52,2.1,'guitar',.4 if j%2 else -.44)
        if b in [36,44,56]:spark(b,.71)
        elif b>=40:timpani(b,.64,73.)
        for step in [0,1.5,3,3.5]:
            if b>=40:bowed(b+step,root+24 if step!=3 else root+31,.45,.119,-.3,"short",.016)
        if b>=48:
            for j in [0,1,1.5,2.5,3,3.5]:percussion(b+j,'hat',.055+.008*(b-48),(-1)**int(j*2)*.361)
        if b>=52:
            for j in [0,1.5,2,3.5]:percussion(b+j,'kick',.67 if j==0 else .42)
            percussion(b+3,'rim',.316,.14)
    for b,m,n in [(36,64,2.),(38,67,2.),(40,69,2.),(42,71,2.),(44,74,3.),(47,71,1.),(48,69,3.5),(52,67,1.),(53,69,1.),(54,71,2.),(56,74,2.),(58,79,1.),(59,78,1.),(60,74,4.)]:
        note(b,m,.71)
        bowed(b-.09,m,n+.1,.085 if b<52 else .126,-.27,"string",.18)
    riser(40.17,2.71,.317)
    # A single submerged resonance. The street section starts on the latch.
    foundations(64.1,26,4.95,.137)
    for i,m in enumerate([57,62,67,69,74]):
        note(65+i*.66,m,.267,3.15,'glass',-.3+i*.184)
    for j in [70.5,71.5,72.,73.]:
        pulse(j,40,.39,.329)
    for b,root,chord in [
        (72,28,[40,47,55,59]),(76,28,[40,47,54,59]),(80,24,[43,48,55,64]),
        (84,31,[43,50,57,59]),(88,26,[45,50,54,62]),(92,23,[42,47,54,62]),
        (96,24,[43,48,52,62,67]),(100,28,[40,47,55,62,66]),(104,26,[45,50,54,62,69]),
        (108,24,[43,48,55,62,64]),(112,31,[43,50,59,62,69]),(116,26,[45,50,57,62,66])]:
        last=b==116
        n=1.9 if last else 4
        flight=b>=96
        amount=.58 if b<76 else .83 if b<80 else 1.
        string_chord(b,chord,n,(.156 if flight else .111)*amount,.246)
        foundations(b,root,n,.223*amount)
        note(b,root+12,1.14*amount)
        if flight:note(b,root+24,.895)
        if b in [80,96,108,112]:spark(b,.91)
        for j in range(16 if not last else 6):
            if b<76 and j%4:continue
            k=b+.25*j
            if j%2==0 or j in [3,11,15]:
                pulse(k,root+(19 if j in (3,10,11) else 12),(.83 if j%4==0 else .49)*amount,.276)
            if b>=76:
                pitch=chord[[1,2,3,2,1,3,2,1][j%8]]+(24 if flight else 12)
                note(k,pitch,(.37 if j%3==0 else .232)*amount,1.03,"guitar",.46 if j%2 else -.41)
                if j%2==0 or j in [3,11,15]:percussion(k,"hat",amount*(.133 if j%2==0 else .092),.45 if j%2 else -.26)
        if b>=76:
            for j in ([0,1.] if last else [0,1.5,2.5,3.5]):
                percussion(b+j,'kick',.93 if j==0 else .61)
            if not last:
                for j in [1.,3.]:percussion(b+j,'rim',.5 if b>=80 else .32,.091)
                timpani(b+2.5,.515,63.1,.19)
                if b%8==4 and b<108:
                    for j,p,g in [(3,105,.45),(3.5,86,.48),(3.75,71,.53)]:
                        timpani(b+j,g,p,-.57+(j-3)*1.1)
            for j in ([0,1.] if last else [0,1.,1.5,2.5,3.5]):
                bowed(b+j,chord[0]+(7 if j==1.5 else 0),.365,.154,-.277,"short",.017)
    for b,m,n in [(80,59,1.6),(82,62,1.9),(84,62,2.1),(86,67,1.7),(88,66,2.6),(91,62,.9),(92,59,3.6),
                  (96,64,2.),(98,67,2.),(100,71,3.),(103,69,1.),(104,69,1.45),(105.5,66,1.37),(107,62,1.),
                  (108,64,1.),(109,67,1.),(110,69,1.),(111,71,1.),(112,74,3.),(115,71,1.),(116,69,1.7)]:
        bowed(b-.09,m-12,n,.163,.217,'horn',.163)
        bowed(b-.13,m,n,.139,-.35,'string',.21)
        note(b,m+12,.69 if b<96 else 1.02)
        if b>=96:bowed(b,m+7 if b in [96,98,100,112] else m+12,n,.081,.573,'string',.41)
    # The hands hit the five actual concert-hall keys at the shot's cues.
    for i,k in enumerate([1,2,4,5,8]):
        cue('note'+str(k),cut['piano']+.44*i+.034,.403,-.23+i*.108)
    for b,root,ch in [(122,24,[43,48,55,62,64]),(126,28,[40,47,55,59,62]),(130,26,[45,50,57,62,66]),(132,24,[43,48,52,55,62]),(136,31,[43,50,57,59,62])]:
        count={130:2,136:5.6}.get(b,4)
        string_chord(b,ch,count,.067 if b<132 else .123,.653)
        foundations(b,root,count,.084 if b<132 else .16)
        note(b,root+12,.712)
    for b,m in [(122,71),(123,69),(124,67),(126,62),(127,64),(128,67),(130,69),(132,74),(134,76),(136,79),(137.5,74),(138.5,71),(139.5,67)]:
        chime(m,b,.631 if b<136 else .73)
    spark(132,.75)
    spark(136,.87)
    for i in (43.99,76.02,79.96,95.93,99.0,107.92,111.94,131.99,135.94):
        riser(i*B,1.43 if i<107 else 2.4,.207 if i<99 else .286)


def effects():
    cue('wind',.0,.062,.0,1.,11.,.22,1.)
    cue('birds',1.05,.047,.43,.94,5.43,.43,1.)
    cue('century',.267,.461,-.06,1.03)
    cue('step1',3.09,.099,-.57,1.16)
    cue('cycle',3.69,.112,.34,1.03)
    cue('wings',7.4,.143,-.38,.95)
    wind(11.5,5.9,.136)
    cue('courtyard',10.73,.033,.0,1.,5.39,.7,.6)
    cue('step0',11.84,.061,-.28,.91)
    cue('engine',13.66,.112,.17,1.36,2.39,.073,.45)
    cue('cycle',14.43,.093,-.25,.918)
    cue('rain',15.86,.164,-.06,1.,2.36,.433,.193)
    cue('water',16.47,.081,.43,.89)
    cue('ding',18.25,.074,.51,.6)
    cue('meow',20.442,.096,-.1,1.04)
    cue('birds',19.83,.021,.331,1.,2.57,.41,.71)
    cue('mail',22.386,.085,.147,.73)
    for j in range(5):
        cue('step'+str(j%4),25.11+j*.473,.161,.135*(-1)**j,R.uniform(.82,.99))
    wind(43,7.63,.16)
    cue('fountain',32.019,.134,.12,.91,3.18,.44,.52)
    for j in range(20):
        cue('step'+str(j%4),35.019+j*.233,.173,.183*(-1)**j,R.uniform(.78,1.14))
    cue('jump',39.229,.139,.12,1.06)
    cue('splash',40.06,.298,-.04,.84)
    cue('drift',40.21,.109,-.08,.81,3.04,.13,.59)
    cue('water',41.33,.196,.07,.61)
    cue('wade',42.799,.074,.19,1.14)
    cue('duck',43.369,.064,-.121,.84,1.127,.01,.17)
    cue('birds',43.08,.026,.57,.819,2.22,.291,.61)
    cue('tires',44.701,.144,.0,.88,1.32,.408,.21)
    cue('skid',45.012,.156,-.17,.824)
    cue('latch',46.151,.478,.0,.96)
    cue('bump',46.97,.138,.035,1.08)
    cue('shut',48.661,.591,.0,.87)
    riser(49.349,.58,.29)
    cue('engine',49.04,.159,.0,1.,1.64,.103,.47)
    cue('tires',49.09,.153,.12,1.,4.61,.18,.47)
    t=ts(4.93)
    # Electric drive whine through the camera pass.
    sweep=t+1.721*(t*t/4.93)
    p=(sine(81,sweep)+.22*sine(162,sweep)+.049*sine(653,sweep)+.38*band(t,94,780))
    add(fx,49.18,p*np.clip(t/.81,0,1)*np.clip((4.93-t)/.48,0,1),.063,-.19)
    wind(82.7,2.74,.246)
    for j in range(8):
        cue('step'+str(j%4),54.1+j*.258,.193,.14*(-1)**j,R.uniform(.811,1.17))
    cue('rain',55.85,.21,.12,1.,4.31,.43,.48)
    cue('tires',56.143,.216,-.04,.928,3.94,.14,.32)
    cue('skid',57.87,.135,-.36,.973)
    wind(92.5,4.49,.188)
    cue('wings',59.81,.196,-.47,.733)
    cue('wind',60.66,.165,.0,.84,13.08,.92,1.16)
    for j,m in [(98,1.58),(101,1.77),(104,1.58),(107.3,2.1),(112,2.3)]:
        wind(j,m,.264)
    riser(73.42,3.17,.283)
    for j in range(5):
        cue('click',cut['piano']+.44*j,.045,-.15+j*.072,.72)
    cue('quiet',73.612,.067,.0,1.,5.37,.66,.81)
    for j in range(5):cue('step'+str(j%4),76.37+j*.49,.061,(-1)**j*.11,.879)
    cue('wind',76.069,.094,.0,1.,3.61,.57,1.35)
    cue('courtyard',78.43,.023,.07,1.,2.23,.23,.41)
    cue('insects',80.13,.053,.19,1.,7.92,.87,1.92)
    cue('fountain',82.14,.138,.0,.913,3.08,.38,.82)
    cue('century',84.992,.352,-.082,1.035)
    cue('wind',85.445,.084,.0,.95,4.48,.41,1.61)

def stem(name,b):
    sf.write(DIR/(name+'.wav'),b,SR,subtype="FLOAT")
    print(name,round(np.max(np.abs(b)),2),round(20*np.log10(np.std(b)),1))
def render_score():
    global keys,strings,orchestra,bass,drums,fx,air
    keys,strings,orchestra,bass,drums,fx,air=[stereo() for i in range(7)]
    compose()
    effects()
    stem('felt',room(keys,3.41,.27,213,5420))
    stem('bows',room(strings+orchestra,3.03,.37,140,4332))
    stem('bottom',filt(bass,28,'high',3))
    stem('kit',room(drums,1.86,.23,127,6940))
    stem('air',room(air,2.82,.26,162,6333))
    stem('wild',room(fx,1.32,.159,132,5650))

def loud(file):
    cmd=[get_ffmpeg_exe(),'-nostdin','-hide_banner','-loglevel','info','-i',str(file),'-af','loudnorm=I=-15:TP=-1.5:LRA=10:print_format=json','-f','null','-']
    s=subprocess.run(cmd,capture_output=True,check=True).stderr.decode('utf8',errors='ignore')
    data=json.loads(s[s.rindex('{'):s.rindex('}')+1])
    print('LUFS-I',data['input_i'],'dBTP',data['input_tp'],'LRA',data['input_lra'])
    return [float(data[k]) for k in ('input_i','input_tp')]
def mix():
    bed=stereo()
    for stem_id,gain in [('felt',.96),('bows',.89),('bottom',1.15),('kit',1.11),('air',.91)]:
        x=sf.read(DIR/(stem_id+'.wav'),dtype='float32')[0]
        bed+=x*gain
    weight=curve(N,[(0,1.),(7.,.99),(12.,1.01),(18.,1.),(19.97,.86),(22.5,.88),(25.,1.),(35.,.936),(39.966,.9),(40.192,.53),(42.9,.38),(43.12,.73),(45.,.6),(46.26,.54),(48.59,.54),(49.3,.98),(56.,.97),(60.,1.),(68.,1.),(73.071,1.1),(73.65,.29),(73.88,.028),(75.28,.1),(76.31,.97),(82.5,1.1),(85.,1.),(87.7,.866),(90.,.0)])
    bed*=weight[:,None]
    y=sf.read(DIR/'wild.wav',dtype='float32')[0]
    q=filt(bed+y*1.262,26.,'high')
    # Soften the air band underwater and clear the reverb before the keys.
    l=curve(N,[(0,0),(40.19,0),(40.603,.9),(42.82,.851),(43.169,.0)])
    q=q*(1-l[:,None])+filt(q,763.)*l[:,None]
    # Preserve transient detail with a slow RMS compressor and stereo-linked lookahead.
    e=ndimage.uniform_filter1d(np.mean(q*q,axis=1),round(.37*SR))
    rms=np.sqrt(np.clip(e,1.e-10,None))
    ratio=np.minimum(1.,(.167/rms)**.447)
    q*=ndimage.uniform_filter1d(ratio,round(.13*SR))[:,None]
    q*=curve(N,[(0,.0),(.135,1.),(88.67,1.),(89.96,0.)])[:,None]
    out=DIR/'score.wav'
    sf.write(out,q,SR,subtype='FLOAT')
    loudness,peak=loud(out)
    q*=10**((-14.7-loudness)/20)
    near=ndimage.maximum_filter1d(np.max(abs(q),axis=1),round(.064*SR))
    duck=np.minimum(1.,.854/np.maximum(near,.0001))
    duck=ndimage.uniform_filter1d(duck,round(.041*SR))
    q*=duck[:,None]
    assert np.isfinite(q).all()
    sf.write(out,q,SR,subtype='PCM_24')
    loudness,peak=loud(out)
    correction=min(-14.9-loudness,-1.28-peak)
    if abs(correction)>.12:
        sf.write(out,q*10**(correction/20),SR,subtype='PCM_24')
        loud(out)
    print(out)

if __name__=='__main__':
    if '--remix' not in sys.argv:render_score()
    mix()

