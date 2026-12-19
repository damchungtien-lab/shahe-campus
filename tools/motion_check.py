"""Analyse actual rendered walking and running shots captured by pilot.gd.

python tools/playtest.py --name motion --fps 30 --film gait_capture
python tools/motion_check.py .cache/motion/gait_capture.json.frames.json
"""
import argparse
import json
import math
import statistics
from pathlib import Path

def analyse(rows):
    summary={}
    for label,target in [('walk',2.09),('run',6.7)]:
        frames=[row for row in rows if row[7]=='walk' and abs(row[4]-target)<.035]
        if len(frames)<25:
            raise ValueError(f'{label}: too few frames at steady speed')
        contacts=[]
        for foot in range(2):
            live=[]
            for row in frames:
                x,z,h,plant=row[9][foot]
                if not plant or h>.038 or (live and live[-1][0]+1!=row[0]):
                    if len(live)>1:contacts.append(live)
                    live=[]
                if plant and h<=.038:live.append((row[0],x,z,h))
            if len(live)>1:contacts.append(live)
        drift=[max(math.dist(a[1:3],b[1:3]) for a in step for b in step) for step in contacts]
        lowest=[min(foot[2] for foot in row[9]) for row in frames]
        summary[label]=dict(
            samples=len(frames),stances=len(contacts),
            lowest_mm=round(1000*min(lowest),2),
            median_low_mm=round(1000*statistics.median(lowest),2),
            highest_mm=round(1000*max(lowest),2),
            median_plant_drift_mm=round(1000*statistics.median(drift),2) if drift else None,
            max_plant_drift_mm=round(1000*max(drift),2) if drift else None,
            airborne_frames=sum(1 for y in lowest if y>.038))
    return summary

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('path',type=Path)
    rows=json.loads(parser.parse_args().path.read_text(encoding='utf8'))
    print(json.dumps(analyse(rows),indent=2))
