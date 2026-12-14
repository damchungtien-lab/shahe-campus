"""Black-box navigation via game input using the authored doors and landings.
The driver may move the starting position between independent buildings.
Crossing the threshold, walking the stairs & the lift UI use game controls.
"""
from pathlib import Path
import json, math
R=Path('game/world')
out=Path('.cache')
houses=json.loads((R/'campus.json').read_text(encoding='utf8'))['houses']
def rotate(x,z,a):
    return [math.cos(a)*x+math.sin(a)*z,math.cos(a)*z-math.sin(a)*x]
def place(h,x,z):
    X,y,Z,a=h['pose']
    u,v=rotate(x,z,a)
    return [round(X+u,4),round(Z+v,4)]
def stage(id_,k,desc,need,capture=False,ticks=10,**opts):
    return {'id':f'h{id_:02}_{k+1:02}_{desc}','ticks':ticks,'skip':not capture,**opts,'expect':need}
def enter(h,capture=False):
    ix=h['id']
    x,z,a=h['entry']
    if 'foyer' in h:
        g=h['foyer']
        return [stage(ix,-1,'foyer',{'action':'lift','ground':True},capture,24,pos=[g[0],.24,g[2]+1.08],heading=180),
        stage(ix,-1,'board',{'screen':'lift'},False,6,key='E'),
        stage(ix,0,'door',{'wing':ix,'tier':0,'ground':True},capture,39,keylist=['S','Enter'])]
    n=rotate(0,1,a)
    O=[x+n[0]*3.34,.27,z+n[1]*3.34]
    gate=[[x-n[0]*2.53,z-n[1]*2.53]]
    return [stage(ix,0,'front',{'ground':True},capture,24,pos=O,heading=math.degrees(a)+180),
            stage(ix,0,'door',{'wing':ix,'tier':0,'ground':True,'reached':True},capture,12,walkto=gate,hurry=True)]
def lift(h,k=0,capture=False,each=False):
    ix=h['id']
    f=h['first']
    g=h['lift'][2]
    to=lambda j:g[j+f]
    a=to(k)
    steps=[stage(ix,k,'panel',{'action':'lift','tier':k,'wing':ix,'ground':True},capture,19,pos=a[:3],heading=math.degrees(h['pose'][3]+math.pi*.5))]
    last=k
    for j in (list(range(1,h['count']+1))+[0] if each else list(dict.fromkeys([h['count']-1,h['count'],0]))):
        if j==last:continue
        steps.append(stage(ix,last,'browse',{'screen':'lift','choice':last+f},False,6,key='E'))
        steps.append(stage(ix,j,'arrive',{'tier':j,'wing':ix,'ground':True,'action':'lift','screen':'play'},capture,32 if capture else 17,keylist=[('S' if j>last else 'W')]*abs(last-j)+['Enter']))
        last=j
    return steps
def steps(h,capture=False,full=True):
    s=h['stairs']
    if not s:return []
    x,z,L,B=s;ix=h['id']
    count=h['count'] if full else min(3,h['count'])
    def end(k,side):
        xx=x+(-1 if k%2==0 else 1)*(L*.5+1.067)
        zz=z+side*B*.5
        return place(h,xx,zz)
    x0,z0=end(0,-1)
    task=[stage(ix,0,'stairs',{'tier':0,'wing':ix,'ground':True},capture,21,
        pos=[x0,h['pose'][1]+.12,z0],heading=math.degrees(h['pose'][3])+90)]
    for k in range(1,count):
        side=1 if k%2==0 else -1
        goals=[end(k,side)]
        if k+1<count:goals.append(end(k,-side))
        task.append(stage(ix,k,'up',{'tier':k,'wing':ix,'ground':True,'reached':True},capture,10,walkto=goals,hurry=True))
    for k in range(count-2,-1,-1):
        side=-1 if k%2==0 else 1
        goals=[end(k,side)]
        if k>0:goals.append(end(k,-side))
        task.append(stage(ix,k,'down',{'tier':k,'wing':ix,'ground':True,'reached':True},capture,10,walkto=goals,hurry=True))
    return task
def hall(h,capture=False):
    idx=h['id']
    X,D=h['size'];dx,dz=h['portal']
    if 'foyer' in h:return []
    tour=[place(h,dx,0.)] if abs(dx)<X*.5-.12 else [place(h,-X*.5+3.,0.)]
    if h['use']=='pool':
        tour.extend(place(h,x,z) for x,z in [(-16.675,.0),(-16.675,-6.313),(10.65,-6.313),(10.65,0.)])
    tour.append(place(h,X*.5-2.92,.0))
    return [stage(idx,0,'lobby',{'tier':0,'wing':idx,'action':'lift','ground':True,'reached':True},capture,18,walkto=tour,hurry=True)]
def write(label,rows):
    path=out/(label+'.json')
    for r in rows:
        if 'id' in r and not r.get('skip'):r['path']=(Path('qa/raw')/(r['id']+'.png')).resolve().as_posix()
    path.write_text(json.dumps(rows,ensure_ascii=False,indent=1),encoding='utf8')
if __name__=='__main__':
    for name,callback in [('enter',enter),('panel',lift),('steps',lambda h:steps(h,False,False)),('hall',lambda h:enter(h)+hall(h))]:
        result=[r for h in houses for r in callback(h)]
        write('check_'+name,result)
    for start in range(0,len(houses),10):
        floors=[]
        lanes=[]
        for h in houses[start:start+10]:
            floors+=lift(h,0,False,True)
            lanes+=steps(h)
        write(f'check_tier{start}',floors)
        write(f'check_walk{start}',lanes)
    write('check_demo',[r for i in [10,11,12,19,33,53,48,58,79,1,8,9,88] for r in enter(houses[i],True)+hall(houses[i],True)])

