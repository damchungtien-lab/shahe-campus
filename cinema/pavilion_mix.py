"""Music-only mix from the trailer score for the optional in-game show.
The game plays the nearby fountain, water, wind and passers-by spatially.
"""
import numpy as np
import soundfile as sf
from music import DIR,SR,ROOT,stereo,curve,B,add,sample,filt,room,subprocess,get_ffmpeg_exe
def concert():
    mix=stereo()
    for stem_id,gain in [('felt',1.),('bows',1.01),('bottom',.89),('kit',.84),('air',.85)]:
        mix+=sf.read(DIR/(stem_id+'.wav'),dtype='float32')[0]*gain
    n=len(mix)
    mix*=curve(n,[(0,.0),(1.,1.),(39.8,1.),(40.31,.54),(43.,.48),(45.,1.),(73.37,1.),(73.91,.03),(75.95,.04),(76.62,1.),(87.68,1.),(90.,0.)])[:,None]
    details=stereo()
    add(details,.23,sample('century'),.437)
    for i,num in enumerate([1,2,4,5,8]):
        add(details,73.784+.44*i,sample('note'+str(num)),.497,-.178+.09*i)
    add(details,84.918,sample('century'),.423)
    for b,k in [(40.48,0),(41.1,1),(41.83,4),(43.12,7),(44.1,5)]:
        add(details,b,sample('note'+str(k)),.221)
    mix=np.tanh(.989*filt(mix+room(details,2.5,.28),29,'high'))*.883
    mix*=curve(n,[(0,.0),(.11,1.),(88.09,1.),(89.82,.0)])[:,None]
    target=ROOT/'game/sound/lakeside.ogg'
    subprocess.run([get_ffmpeg_exe(),'-nostdin','-hide_banner','-loglevel','error','-f','f32le','-ac','2','-ar',str(SR),'-i','pipe:0','-c:a','libvorbis','-q:a','6','-y',str(target)],input=mix.astype('<f4').tobytes(),check=True)
    print(sf.info(target))
if __name__=='__main__':concert()

