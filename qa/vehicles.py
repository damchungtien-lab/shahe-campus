"""Build live keyboard journeys for the stock fleet. Run from project root."""
from pathlib import Path
import json

root=Path(".cache")
root.mkdir(exist_ok=True)
spots=json.loads(Path("game/world/campus.json").read_text(encoding="utf-8"))["rides"]
def write(name,steps):
    (root/(name+".json")).write_text(json.dumps(steps,ensure_ascii=False,indent=1),encoding="utf-8")
    print(name,len(steps))
def row(stage,idx,expect,**args):
    return dict(id=stage+str(idx),expect=expect,**args)
def park(index,reverse=False):
    mode=spots[index][4]
    model=spots[index][5] if mode==2 else ["bike","scooter","bike","scooter_cream","scooter","bike"][index%6]
    # Start each test on foot, on the open end of the rack.
    dz=1.55 if mode==1 else (3.08 if not reverse else -3.08)
    return [
      row('find',index,dict(available='park',mode=0),street=dict(spot=index,offset=[0,0,dz]),ticks=9,keys=[]),
      row('get',index,dict(mode=mode,model=model,ride='stand-'+str(index)),key='F',ticks=18),
      row('roll',index,dict(mode=mode,move=[.36,3.4]),keys=['S' if reverse else 'W'],ticks=42),
      row('off',index,dict(mode=0,ground=True),key='F',ticks=19,keys=[])
    ]
def scan():
    for start in range(0,len(spots),22):
        steps=[]
        for idx in range(start,min(start+22,len(spots))):
            steps.extend(park(idx))
        write("lot"+str(start),steps)


def streets():
    # NPCs continue along their own routes during these jobs. Test in small
    # groups to keep them away from vehicles left behind by earlier checks.
    for start in range(0,25,5):
        steps=[]
        for idx in range(start,start+5):
            bus=idx in [18,19,20,23,24]
            steps.extend([
                row('see',idx,dict(mode=0,available='driver'),street=dict(driver=idx,offset=[2.05,0.,2.97 if bus else 2.45]),keys=['Shift'] if bus else [],ticks=9),
                row('hold',idx,dict(drive=True,ride='road-'+str(idx)),key='F',keys=[],ticks=60),
                row('take',idx,dict(mode=2,ride='road-'+str(idx),door=0.,drive=False),ticks=249),
                row('steer',idx,dict(mode=2,move=[.48,3]),keys=['W'],ticks=43),
                row('park',idx,dict(mode=0,ground=True),key='F',keys=[],ticks=32)
            ])
        write('lane'+str(start),steps)
if __name__=='__main__':
    scan()
    streets()

