"""Original court transients. Variable playback rate follows contact speed."""
import numpy as np
from scipy.signal import butter,sosfilt
from pathlib import Path
import soundfile as sf
rng=np.random.default_rng(97)
hz=44100
t=np.arange(int(hz*.86))/hz
sine=lambda x:np.sin(np.pi*2*x)
def click(lo,hi,tail):
    bp=butter(2,[lo,hi],fs=hz,btype='bandpass',output='sos')
    n=sosfilt(bp,rng.normal(0.,1.,len(t)))
    return n/np.std(n)*np.exp(-t/tail)*(1-np.exp(-t/.00048))
def shell(f,d,slope=0,seed=.0):
    return sine(t*f+.019*slope*(1-np.exp(-t/.019))+seed)*(1-np.exp(-t/.00079))*np.exp(-t/d)
def save(name,x,send=.0):
    # First reflections from the surface and the far fence.
    for ms,g in [(11.2,.147),(17.5,.116),(51.7,.079),(73.,.036),(119.,.032)]:
        n=int(ms*hz*.001)
        x[n:]+=x[:-n]*g*(1+send)
    x=np.tanh(x/(np.quantile(abs(x),.999)+1e-9)*1.18)*.88
    x=x[:max(12288,np.flatnonzero(abs(x)>.00045)[-1]+1200)]
    sf.write(Path('game/sound')/('court_'+name+'.ogg'),x,hz,subtype='VORBIS')
save('basket',shell(165,.068,44)+.71*shell(74,.043,13)+.4*shell(413,.023,-39)+.72*click(740,5500,.011)+.23*click(115,642,.041),.32)
save('board',.66*shell(125,.052,51)+shell(228,.059)+.41*shell(540,.033)+.88*click(253,6600,.016),.38)
save('rim',shell(981,.132)+.45*shell(1738,.174)+.45*shell(291,.062)+.35*shell(2107,.104)+1.12*click(913,7300,.021))
save('kick',shell(84,.041,92)+.73*shell(178,.047,-34)+.66*click(611,5000,.021)+.46*click(61,243,.046))
save('tennis',shell(598,.039,74)+.61*shell(812,.042)+.21*shell(1203,.039)+.82*click(873,6600,.014)+.53*shell(205,.024))
save('volley',.97*click(501,5791,.021)+.66*shell(240,.034,59)+.31*shell(138,.065,43)+.33*click(190,460,.038))
save('net',click(3560,14122,.123)*np.exp(-((t-.063)/.08)**2)*(.74+.26*sine(44*t))+.47*click(470,2304,.117))
save('step',.31*click(2330,8505,.047)+.52*shell(1486,.056,321)+.24*shell(1941,.038,-166))
save('turf',click(109,921,.036)+.4*shell(120,.061,3)+.24*click(2400,5600,.021))

