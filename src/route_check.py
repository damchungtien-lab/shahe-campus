"""Find road or path conflicts from the actual exported mesh colliders."""
from routes import *
from shapely.strtree import STRtree
data=json.loads((BASE/'campus.json').read_text(encoding='utf8'))
routes=json.loads((BASE/'routes.json').read_text(encoding='utf8'))
obs=[];locations=[]
for x,y,z,w,h,d,a in data['hit']:
    if w>500 or y+h/2<.33 or y-h/2>2.29:continue
    obs.append(rr(x,z,w,d,a));locations.append((round(x,1),round(z,1),round(w,1),round(d,1)))
tree=STRtree(obs)
for i,entry in enumerate(routes['drives']):
    a=np.asarray(entry['curve']).reshape(-1,2)
    line1=LineString(np.vstack((a,a[0])))
    width=1.32 if i in (6,8) else 1.03
    hits=tree.query(line1,predicate='dwithin',distance=width)
    if len(hits):print('vehicle',i,len(hits),[locations[j] for j in hits[:9]])
    print('route',i,'length',round(line1.length),'stops',entry['stops'])
count=0;all_hits=set()
for k,v in routes['links'].items():
    p=np.array(v).reshape(-1,2)
    if len(p)<2:continue
    hits=tree.query(LineString(p),predicate='dwithin',distance=.28)
    if len(hits):count+=1;all_hits.update(hits.tolist())
print('Walking routes with clearance < 0.28 m',count,'at',len(all_hits),'objects', [locations[j] for j in list(all_hits)[:6]])
for x,y,z,a,t,src in data['rides']:
    geom=rr(x,z,1.94 if t==2 else .58,4.44 if t==2 else 1.9,a)
    hit=tree.query(geom,predicate='intersects')
    if len(hit):print('parking blocked',t,round(x,2),round(z,2),locations[hit[0]])

