"""Decode the whole feature, check stream clocks and collect visual QC proofs."""
import json, re, sys, subprocess, hashlib
from pathlib import Path
import cv2
import numpy as np
from edit import OUT, FF, CACHE
from shots import timeline, BEAT

def check_movie(file,w,h,fps):
    result={'file':file.name,'mb':round(file.stat().st_size/1e6,3)}
    with file.open('rb') as f:
        result['sha256']=hashlib.file_digest(f,'sha256').hexdigest()
    cmd=[FF,'-nostdin','-xerror','-hide_banner','-loglevel','info','-nostats','-i',str(file),
        '-af','loudnorm=I=-15:LRA=10:TP=-1.3:print_format=json',
        '-vf','blackdetect=d=0.44:pix_th=0.05:pic_th=0.989,freezedetect=n=-52dB:d=0.44',
        '-f','null','-']
    p=subprocess.run(cmd,capture_output=True)
    s=p.stderr.decode('utf8',errors='ignore')
    if p.returncode:raise RuntimeError(s[-1800:])
    (CACHE/'film'/(file.stem+'.log')).write_text(s,encoding='utf8')
    info=json.loads(s[s.rindex('{'):s.rindex('}')+1])
    header=s.split('Stream mapping')[0]
    result.update({'duration':re.search(r'Duration: ([\d.:]+)',header).group(1),
        'video':next(line.strip() for line in header.splitlines() if 'Video: ' in line),
        'audio':next(line.strip() for line in header.splitlines() if 'Audio: ' in line),
        'loudness_lufs':float(info['input_i']),'peak_dbtp':float(info['input_tp']),'lra':float(info['input_lra'])})
    result['warnings']=[line for line in s.splitlines() if 'black_start:' in line or 'freeze_' in line]
    assert result['duration']=='00:01:30.00' and '48000 Hz' in result['audio'] and 'stereo' in result['audio']
    assert -16.5<=result['loudness_lufs']<=-13.3 and result['peak_dbtp']<0.
    assert f'{w}x{h}' in result['video'] and f'{fps} fps' in result['video']
    assert 'h264' in result['video'] and 'aac' in result['audio']
    result['frames']=int(re.findall(r'frame=\s*(\d+)',s)[-1])
    assert result['frames']==fps*90
    print(json.dumps(result,ensure_ascii=False,indent=1))
    return result

def proofs(file):
    cap=cv2.VideoCapture(str(file))
    shots=list(timeline())
    tiles=[]
    if not cap.isOpened():raise RuntimeError('Unable to decode')
    fps=int(cap.get(cv2.CAP_PROP_FPS))
    for k,b,n in shots:
        start=round((b+.5*n)*BEAT*fps)
        cap.set(cv2.CAP_PROP_POS_FRAMES,start)
        ok,img=cap.read()
        if not ok:raise IOError(start)
        if img.shape[1]==1920:img=img[134:944]
        thumb=cv2.resize(img,(368,155),interpolation=cv2.INTER_AREA)
        tiles.append(thumb)
    cap.release()
    table=np.concatenate([np.concatenate(tiles[i:i+5],axis=1) for i in range(0,len(tiles),5)],axis=0)
    cv2.imencode('.jpg',table,[cv2.IMWRITE_JPEG_QUALITY,95])[1].tofile(CACHE/'film'/('decoded-'+file.stem+'.jpg'))

if __name__=='__main__':
    files=['WindLetters-Trailer.mp4','WindLetters-Trailer-1080p.mp4']
    checks=[]
    for i,f in enumerate(files):
        if '--first' in sys.argv and i:break
        item=check_movie(OUT/f,1920 if i else 2560,1080,24 if i else 48)
        checks.append(item)
        proofs(OUT/f)
    (CACHE/'film'/'qc.json').write_text(json.dumps(checks,indent=2,ensure_ascii=False),encoding='utf8')
    if len(checks)==2:
        (OUT/'SHA256SUMS.txt').write_text(''.join(q['sha256']+'  '+q['file']+'\n' for q in checks),encoding='ascii')
        if any(q['warnings'] for q in checks):raise ValueError('Review freeze/black intervals above.')

