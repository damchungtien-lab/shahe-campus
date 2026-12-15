"""Offline, independent pitch & MIDI verification. Requires numpy, scipy, soundfile."""
from pathlib import Path
import io,struct,sys,json
import numpy as np
import soundfile as sf
from scipy.signal import periodogram

def check_notes():
    streams={}
    for i,n in enumerate([60,62,64,65,67,69,71,72,74]):
        streams[n]=Path(f'game/sound/note{i}.ogg').read_bytes()
    with Path('game/sound/strings.bin').open('rb') as f:
        assert f.read(4)==b'KEYS'
        while header:=f.read(8):
            n,num=struct.unpack('<II',header)
            assert n not in streams
            streams[n]=f.read(num)
    assert set(streams)==set(range(21,109))
    errors=[]
    for n in sorted(streams):
        x,rate=sf.read(io.BytesIO(streams[n]))
        if x.ndim>1:x=np.mean(x,axis=1)
        freq=440*2**((n-69)/12)
        f,amplitude=periodogram(x,fs=rate,window='hann',nfft=max(2**18,len(x)))
        # For some strings the second partial carries more energy than the
        # fundamental. Require a prominent local peak in the correct octave.
        nearby=np.where((f>freq*.81)&(f<freq*1.19))[0]
        idx=nearby[amplitude[nearby].argmax()]
        assert amplitude[idx]>.077*amplitude.max(),(n,amplitude[idx]/amplitude.max())
        peak=f[idx]
        cents=1200*np.log2(peak/freq)
        errors.append(abs(cents))
        assert abs(cents)<9,(n,peak,freq,cents)
    print('Piano fundamentals within %.2f cents for all 88 keys'%max(errors))
def check_midi(path):
    data=io.BytesIO(path.read_bytes())
    assert data.read(4)==b'MThd'
    assert struct.unpack('>IHHH',data.read(10))==(6,0,1,500)
    assert data.read(4)==b'MTrk'
    assert struct.unpack('>I',data.read(4))[0]==len(data.getbuffer())-22
    assert data.read(10)==bytes([0,255,81,3,7,161,32,0,192,0])
    t=0
    result=[]
    active=set()
    while True:
        dt=0
        while True:
            n=data.read(1)[0]
            dt=dt*128+(n&127)
            if n<128:break
        t+=dt
        cmd,num,val=data.read(3)
        if cmd==255:
            assert num==47 and val==0
            break
        if cmd==176:
            assert num==64
            result.append([t,num,val])
            continue
        if cmd==144 and val:active.add(num)
        else:
            assert cmd==128 and num in active
            active.remove(num)
        result.append([t,cmd,num])
    assert not active
    assert data.read()==b''
    expected=json.loads((path.parent.parent/('recital-'+path.name.split('-')[1]+'.json')).read_text(encoding='utf8'))
    assert result==expected
    print('MIDI file matches the real-time performance log:',len(result),'events in',t,'ms')
if __name__=='__main__':
    check_notes()
    if len(sys.argv)>1:check_midi(Path(sys.argv[1]))

