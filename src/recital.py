"""Extra piano strings for the theatre. Preserve the original nine recordings.
Do not re-render the radio, existing cues or the strings used for the film.
"""
from pathlib import Path
import struct
import score

ORIGINAL=[60,62,64,65,67,69,71,72,74]
def run():
    work=Path('.cache/strings')
    work.mkdir(parents=True,exist_ok=True)
    score.out=work
    with Path('game/sound/strings.bin').open('wb') as bank:
        bank.write(b'KEYS')
        for n in range(21,109):
            if n in ORIGINAL:continue
            name=str(n)
            duration=max(1.46,min(5.84,3.8-.074*max(0,n-74)+.052*max(0,56-n)))
            note=score.piano(n,duration)
            score.save(name,score.space(note,2.15,.37),.83)
            data=(work/(name+'.ogg')).read_bytes()
            bank.write(struct.pack('<II',n,len(data)))
            bank.write(data)
if __name__=='__main__':run()

