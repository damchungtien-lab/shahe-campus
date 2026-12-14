"""Small rising bubble chirps, water impact and submerged ambience."""
from score import *
def bubbles(mix,at,n,rate,body,gain=1.):
    for _ in range(n):
        onset=at+rng.exponential(1/rate)
        base=np.exp(rng.normal(np.log(body),.63))
        base=np.clip(base,130,7800)
        t=sec(.245)
        phase=twopi*base*(t+t*t*rng.uniform(.3,3.))
        wave=np.sin(phase)*envelope(t,.00037,rng.uniform(.006,.033),.104)
        put(mix,wave,onset,rng.uniform(.012,.064)*gain,rng.uniform(-.88,.88))
def surface():
    for name,full in [('wade',False),('splash',True)]:
        t=sec(2.3 if full else 1.1)
        buf=np.zeros((len(t),2),'f')
        for ch in range(2):
            for i in range(9):
                a=.05 if i==0 else rng.uniform(.0,.37)
                body=band(len(t),55+i*140,330+i*565)
                q=np.maximum(0,t-a)
                wave=body*envelope(q,.007+.002*i,.059+i*.028,.25)
                buf[:,ch]+=wave*(.077/(1+i*.24)) if full else wave*.018
            buf[:,ch]+=.075*band(len(t),76,201)*envelope(t,.013,.21,.22)
            buf[:,ch]+=.037*band(len(t),1310,6330)*envelope(t,.162,.29,.41)
        bubbles(buf,.024,135 if full else 58,3.1,817)
        bubbles(buf,.204,319 if full else 115,2.8,1733,.63)
        bubbles(buf,.015,148 if full else 50,7.,484,.87)
        save(name,space(buf,1.22,.17))
    t=sec(16.)
    q=np.column_stack([band(len(t),48,123)*.026+band(len(t),69,366)*.012 for _ in range(2)])
    q*=np.clip(.61+.25*np.sin(t*1.46)+.19*np.cos(t*3.94),.28,1.)[:,None]
    for k in range(26):bubbles(q,rng.uniform(.0,15.),rng.integers(18,67),2.33,rng.uniform(308,1643),.38)
    save('drift',filter_(space(q,2.93,.55),1942),.76,1.26)
    p=np.zeros((len(sec(2.35)),2))
    for i,k in enumerate([62,69,74,78,81]):
        put(p,piano(k,1.78,'glass'),i*.081,.28-i*.018,(-1)**i*.49)
    save('star',space(p,2.67,.39))
if __name__=="__main__":surface()

