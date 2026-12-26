"""Replay QA recipes under a fresh profile, without accessing a player's save."""
from pathlib import Path
import argparse,json,os,subprocess,sys,time

root=Path(__file__).resolve().parents[1]
recipes=root/'qa/tests'

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('jobs',nargs='*')
    ap.add_argument('--build',help='Windows executable, defaults to Godot from .tools')
    ap.add_argument('--headless',action='store_true',help='For geometry or route checks only')
    ap.add_argument('--width',type=int,default=1024)
    ap.add_argument('--fps',type=int,default=15)
    ap.add_argument('--screenshots',action='store_true')
    ap.add_argument('--film',action='store_true',help='Capture lens shots, shoe contacts and joint positions')
    ap.add_argument('--live',action='store_true',help='Run at wall clock speed without a simulation frame cap')
    ap.add_argument('--audio',action='store_true',help='Monitor the in-game mix for sound checks')
    ap.add_argument('--batch',type=Path,help='Use a folder of additional local recipes')
    ap.add_argument('--name',default='qa-'+str(int(time.time())))
    o=ap.parse_args()
    if not o.name.replace('-','').replace('_','').isalnum():raise ValueError('Use letters or digits for the run name')
    out=root/'.cache'/o.name
    out.mkdir(parents=True,exist_ok=True)
    home=out/'profile'
    home.mkdir(exist_ok=True)
    env={**os.environ,'APPDATA':str(home),'LOCALAPPDATA':str(home)}
    if o.build:
        base=[str(Path(o.build).resolve())]
    else:
        base=[str(root/'.tools/Godot_v4.8-stable_win64_console.exe'),'--path',str(root/'game')]
    report={}
    for name in o.jobs or sorted(p.stem for p in recipes.glob('*.json')):
        recipe=(o.batch or recipes)/(name+'.json')
        if not recipe.exists() and not o.batch:recipe=root/'qa'/(name+'.json')
        steps=json.loads(recipe.read_text(encoding='utf-8-sig'))
        survey=isinstance(steps,dict) and steps.get('check_windows')
        fast=o.headless or survey
        if not survey:
            for i,step in enumerate(steps):
                step.pop('path',None)
                if not fast and o.screenshots and step.get('id') and not step.get('skip'):
                    step['path']=(out/(name+'-'+str(i).zfill(3)+'-'+step['id']+'.png')).as_posix()
        fixture=out/(name+'.json')
        fixture.write_text(json.dumps(steps,ensure_ascii=False),encoding='utf8')
        log=out/(name+'.log')
        results=Path(str(fixture)+'.result.json')
        args=base+(['--headless','--disable-render-loop'] if fast else ['--resolution',f'{o.width}x{o.width*9//16}'])
        earlier={'field_remaining':'field_partial','field_reload':'field_pickup','armory_reload':'armory_save','backpack_reload':'backpack','restore':'connected','day_reload':'water_stops','tour_reload':'postcard_trip','patrol_reload':'patrol_memory','shot_reload':'shootaround','flight_reload':'flight_landing'}
        profile=earlier.get(name,name)
        args+=['--disable-vsync']
        if not o.live or fast:args+=['--fixed-fps',str(60 if fast else o.fps)]
        args+=['--quit-after','90000','--audio-driver','Dummy','--','--profile',profile,'--playtest',fixture.as_posix()]
        if name in earlier:args.append('--resume')
        if name in {'services','connected'}:args.append('--menu')
        if o.audio:args.append('--monitor-audio')
        if o.film and not fast:args.append('--film')
        start=time.time()
        with log.open('wb') as file:
            proc=subprocess.run(args,cwd=root,env=env,stdout=file,stderr=subprocess.STDOUT,
                creationflags=getattr(subprocess,'CREATE_NO_WINDOW',0))
        raw=log.read_text(encoding='utf8',errors='replace')
        errors=[q for q in raw.splitlines() if ('ERROR:' in q and 'certificate store' not in q) or 'were leaked' in q]
        missing=not results.exists() or results.stat().st_mtime < start-.5
        rows=json.loads(results.read_text(encoding='utf8')) if not missing else []
        if survey and rows:
            count=rows['paths']
            fail=rows['problems']
        else:
            count=len(rows)
            fail=[v.get('id',i) for i,v in enumerate(rows) if not v['ok']]
            if not survey and count!=len(steps):fail.append('incomplete')
        ok=not (missing or fail or errors or proc.returncode)
        report[name]=dict(ok=ok,count=count,fail=fail,exit=proc.returncode,errors=errors[:4],elapsed=round(time.time()-start,2))
        print(name,report[name],flush=True)
        (out/'summary.json').write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding='utf8')
    return int(any(not r['ok'] for r in report.values()))

if __name__=='__main__':sys.exit(main())

