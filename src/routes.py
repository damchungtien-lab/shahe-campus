"""Prepare walk routes, detailed minimap and lane centre lines.
Run after build_world. Uses the campus footprints including the sports area,
pools, lamps, benches, parked vehicles, tree trunks, stairways and gates.
"""
from mesh import *
from ground import campus_edge,mroad,join,circle,line
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
from shapely import affinity
import cv2,sys
BASE=Path('game/world')
HALF=544
ART=Path('game/art')
cache=Path('.cache/travel')
cache.mkdir(exist_ok=True,parents=True)
def plan(g):
    for key in ['plaza','paths','garden','road','water','grass']:
        (cache/(key+'.wkb')).write_bytes(shp.to_wkb(g[key]))
def geom(key):return shp.from_wkb((cache/(key+'.wkb')).read_bytes())
def screen(poly,scale=1):
    return np.rint((np.asarray(poly)+HALF)*scale).astype(np.int32)
def fill(dest,geom,col,edgecol=None,width=1):
    s=dest.shape[0]/(HALF*2)
    for pg in poly_iter(geom):
        rings=[screen(q.coords,s) for q in [pg.exterior,*pg.interiors]]
        cv2.fillPoly(dest,rings,col,lineType=cv2.LINE_8)
        if edgecol:cv2.polylines(dest,rings,True,edgecol,width,cv2.LINE_AA)
def rr(x,z,w,d,yaw):
    return affinity.rotate(rect(x,z,w,d),-yaw,origin=(x,z),use_radians=True)
def grade_map(data):
    n=HALF*4
    p=np.zeros((n,n),dtype=np.uint8)
    for k,level in [('paths',105),('plaza',105),('garden',72),('road',32),('water',69)]:
        fill(p,geom(k),level)
    fill(p,rect(0,-19.78,32.5,3.0),135)
    fill(p,circle(0,-19.78,4.21),180)
    for r in [(-66,-291,72,61),(277,189.5,81,92),(355.4,171.,72.,54.),(435.2,163.4,85.,42.),(348,218,56,32),(327,125.2,183.2,9.6)]:
        fill(p,rect(*r),132)
    for x,z,w,d in [(118,-18,66,100),(272,315,55,82),(272,292,54,36),(272,282.2,32,9)]:fill(p,rect(x,z,w,d),144)
    t=LineString(data['track']+data['track'][:1]).buffer(10.9)
    fill(p,Polygon(t.exterior.coords),127)
    fill(p,Polygon(t.interiors[0].coords).buffer(10.04),142)
    fill(p,rect(10.,452.,70.,49.),127)
    fill(p,rect(185.,110.,11.58,12.44),127)
    for x,z,a,_,_ in data['gates']:fill(p,rr(x,z,16,18,a),117)
    cv2.imwrite(str(ART/'grades.png'),p)
    mask=np.zeros_like(p)
    for x,y,z,w,h,d,a in sorted(data['hit'],key=lambda t:t[1]+.5*t[4]):
        if w>565 or min(w,d)<1.16 or y+h*.5<2.14:continue
        corners=cv2.boxPoints((((x+HALF)*2.,(z+HALF)*2.),(2*w,2*d),-degrees(a)))
        cv2.fillConvexPoly(mask,np.int32(np.rint(corners)),min(254,round((y+h/2)*2.5)))
    # Roof silhouette around the actual open sixth-floor terrace.
    fill(mask,rect(118.,-18.,70.,104.),79)
    fill(mask,rect(118.,-18.,46.,53.7),65)
    for q in range(8):
        fill(mask,circle(118.,-18.,12.98*sqrt(1.-(q/8.)**2)),65+round(q*1.264))
    cv2.imwrite(str(ART/'roof.png'),mask)
def map_art(data):
    n=HALF*8
    p=np.full((n,n,3),(21,36,45),dtype=np.uint8)
    fill(p,campus_edge(),(41,67,67),(99,129,122),4)
    for k,c in [('paths',(77,99,95)),('plaza',(74,90,97)),('garden',(62,134,145)),('road',(137,152,157)),('water',(40,105,139))]:
        fill(p,geom(k),c,(92,148,164) if k=='water' else None,2)
    for x,z,idx,scale,*rest in data['trees']:
        if abs(x)<520 and abs(z)<463:
            cv2.circle(p,tuple(screen([x,z],4)),int(7.7*scale),(56,94,75) if idx!=4 else (99,108,74),-1,cv2.LINE_AA)
    for x,z,w,d in [(277,189.5,81,92),(355,171,72,54),(435.2,163.4,85,42),(-66,-291,72,61)]:
        fill(p,rect(x,z,w,d),(51,115,116),(90,146,138),3)
        for s in [-1,1]:fill(p,rect(x+s*w*.21,z,w*.33,d*.81),(58,124,127),(129,164,156),2)
    t=LineString(data['track']+data['track'][:1]).buffer(7.3)
    fill(p,Polygon(t.exterior.coords),(168,99,75),(199,147,116),3)
    fill(p,Polygon(t.interiors[0].coords).buffer(6.5),(61,120,87),(218,163,130),2)
    buildings=[rect(186.58,110.,8.,12.)]
    for x,y,z,w,h,d,yaw in data['hit']:
        if min(w,d)<1.75 or w>550 or y-h*.5>16 or h<3.3 or y<1.:continue
        buildings.append(rr(x,z,w,d,yaw))
    for r in [(118,-18,69,103),(272,315,55,82),(288,373,70,31),(-395,-5,115,106)]:buildings.append(rect(*r))
    roofs=join(buildings).buffer(.59,quad_segs=2).buffer(-.36,quad_segs=2)
    fill(p,affinity.translate(roofs,xoff=2.2,yoff=3.4),(28,48,57))
    fill(p,roofs,(143,167,177),(184,193,190),3)
    fill(p,roofs.buffer(-1.05,quad_segs=2),(152,172,176))
    for x,z,rot,w,title in data['gates']:
        fill(p,rr(x,z,w*.9,5,rot),(204,176,121))
    fill(p,circle(6.9,253,4.),(189,144,88))
    cv2.imwrite(str(ART/'plan.png'),cv2.resize(p[:,:,::-1],(n//2,n//2),interpolation=cv2.INTER_AREA))
def walk_cost(data):
    n=HALF*2
    field=np.full((n,n),255,np.uint8)
    fill(field,campus_edge().buffer(-2.),50)
    for k,weight in [('plaza',13),('paths',11),('garden',11),('road',61)]:
        fill(field,geom(k),weight)
    for x in [-315,-170,-73,0,73,165,220,330,425]:
        fill(field,rr(x,mroad(x),4.5,14.95,.049),14)
    for z in [-365,-211,-97,-58,48,138,238,317,412]:
        fill(field,rect(219,z,15.,5.),16)
    for z in [162,226,294,357,412]:
        fill(field,rect(168,z,10.,4.),17)
    # Walking on the accessible central causeway is valid, but not in water.
    fill(field,geom('water').difference(rect(0,-19.78,35,3.)),255)
    static=np.zeros_like(field)
    for x,y,z,w,h,d,angle in data['hit']:
        if w>600 or y-h/2>1.84 or y+h/2<.32:continue
        corners=cv2.boxPoints(((x+HALF,z+HALF),(w+1.33,d+1.33),-degrees(angle)))
        cv2.fillConvexPoly(static,np.int32(np.rint(corners)),255)
    for x,y,z,a,kind,name in data['rides']:
        corners=cv2.boxPoints(((x+HALF,z+HALF),(3.33 if kind==2 else 1.41,5.91 if kind==2 else 3.31),-degrees(a)))
        cv2.fillConvexPoly(static,np.int32(np.rint(corners)),255)
    # The default library and gym routes remain downstairs.
    for x,y,z,w,l,h,angle,*_ in data['ramps']:fill(static,rr(x,z,w+1.,l+1.,angle),255)
    for x,z,w,d in [(119,-17,61,90),(277,313,43,66),(380,285,23,97)]:
        fill(field,rect(x,z,w,d),22)
    for x,z,w,d in [(272,290,53,29),(119,-31,14,16),(328,222,50,27)]:
        fill(static,rect(x,z,w,d),255)
    field[static>0]=255
    near=cv2.distanceTransform(np.uint8(field!=255),cv2.DIST_L2,3)
    w=field.astype(float)
    w[(near>0)&(near<1.5)]+=17
    w[(near>1.5)&(near<2.5)]+=5
    w[field==255]=np.inf
    return w,field
# Campus anchors have human-readable descriptions for itineraries and the journal.
ANCHORS=[
('bell','世纪之钟',10,265),('north_walk','大钟广场北端',7,165),('south','南门',4,418),('teaching1','一号教学楼',41,288),('teaching2','二号教学楼',40,224),('teaching3','三号教学楼',120,140),('teaching4','四号教学楼',164,223),('teaching5','五号教学楼',134,310),
('lab1','一号实验楼',-104,315),('lab3','三号实验楼',-102,236),('lab7','七号实验楼',-106,99),('lab8','八号实验楼',-236,379),('lab9','九号实验楼',-348,361),
('lake','南湖',-17,140),('tree','校训树',-41,113),('pool','天空之镜',16,40),('prism','镜池北岸',-16,-77),('gatehouse','主楼连廊',0,-111),
('A','主楼 A 区',62,-128),('B','主楼 B 区',-64,-128),('C','主楼 C 区',-79,-49),('F','主楼 F 区',-227,24),('library','图书馆西门',80,-17),('read','图书馆中庭',116,-8),
('mail','钟畔公告栏',23,250),('green','实验区蓝道',-245,208),('conference','学术会议中心',-198,-294),('westhall','西区食堂',-262,-280),('west9','学生九公寓',-401,-180),('west6','学生六公寓',-387,-351),('west11','学生十一公寓',-281,-300),
('east1','学生一公寓',414,-6),('east2','学生二公寓',277,-3),('east3','学生三公寓',243,-130),('east4','学生四公寓',423,-136),('eastfood','东区食堂',434,-130),('shop','生活服务区',-300,-163),('express','快递服务中心',462,-230),
('east','东门',472,38),('plane','航空展坪',325,85),('school','老校机',444,9),('gym','综合体育馆',238,315),('arts','咏曼剧场',257,310),('track','田径场',377,340),('court','东篮球场',276,141),('north','北门',-154,-418),('west','西门',-427,81),('wind','风洞实验室',-265,-104),('west1','一号楼',-348,141),('resort','北区花园',22,-201),('cafe','树影咖啡',181,110),('corridor','沙航中路',-56,71)]
def matrix(w):
    n=w.shape[0]
    offsets=[(1,0),(0,1),(-1,1),(1,1)]
    node=np.arange(n*n,dtype=np.int32).reshape(n,n)
    rows=[];cols=[];weights=[]
    for dx,dz in offsets:
        a=node[:n-dz,max(0,-dx):n-max(0,dx)]
        b=node[dz:,max(0,dx):n-max(0,-dx)]
        cost=(w.flat[a]+w.flat[b])*(.5*hypot(dx,dz))
        good=np.isfinite(cost)
        rows.append(a[good]);cols.append(b[good]);weights.append(cost[good].astype(np.float32))
    row,col,wt=map(np.concatenate,(rows,cols,weights))
    f=coo_matrix((wt,(row,col)),shape=(n*n,)*2).tocsr()
    return f+f.T
def network(data):
    w,field=walk_cost(data)
    n=w.shape[0]
    # Limit memory use: one sparse shortest-path query per origin, not a dense
    # N by N matrix. Simplify only inside the pedestrian clearance margin.
    centres=[]
    node=[]
    grid=matrix(w)
    _,comp=__import__('scipy').sparse.csgraph.connected_components(grid,directed=False)
    biggest=np.bincount(comp).argmax()
    public=(comp.reshape(n,n)==biggest)
    for key,title,x,z in ANCHORS:
        cx,cz=x+HALF,z+HALF
        west=max(0,cx-24);north=max(0,cz-24)
        valid=public[north:cz+25,west:cx+25]
        zz,xx=np.where(valid)
        zz+=north;xx+=west
        if len(xx)==0:raise RuntimeError(key)
        idx=np.argmin((xx-cx)**2+(zz-cz)**2+np.minimum(w[zz,xx],99)*.52)
        px,pz=int(xx[idx]),int(zz[idx])
        if hypot(px-cx,pz-cz)>3:print('moved',key,(px-HALF,pz-HALF))
        node.append(pz*n+px)
        centres.append([key,title,px-HALF,pz-HALF])
    links={}
    inside=[]
    roofs=join([rect(118,-18,70.3,104.5),rect(272,315,55.5,82.5),rect(186.58,110.,8.,12.)])
    for i,index in enumerate(node[:-1]):
        ds,parent=dijkstra(grid,indices=index,return_predecessors=True)
        for j in range(i+1,len(node)):
            p=node[j];q=[]
            while p>=0:
                q.append((p%n,p//n))
                if p==index:break
                p=int(parent[p])
            if p<0:raise ValueError((i,j))
            xy=cv2.approxPolyDP(np.array(q[::-1],dtype=np.float32),.69,False)[:,0,:]
            # Denser curves retain road turns without visible 45-degree steps.
            points=np.asarray(xy-HALF,np.int32)
            key=str(i)+'_'+str(j)
            links[key]=points.reshape(-1).tolist()
            if len(points)>1 and LineString(points).intersects(roofs):inside.append(key)
        if i%10==0:print('paths',i,len(links))
    cv2.imwrite(str(cache/'weights.png'),field)
    cv2.imwrite(str(ART/'walking.png'),np.uint8(public)*255)
    return {'anchors':centres,'links':links,'indoors':inside}


def lane(nodes,offset=2.2):
    v=np.array(nodes,dtype=float)
    keep=np.linalg.norm(v-np.roll(v,1,axis=0),axis=1)>.23
    v=v[keep]
    normalize=lambda a:a/np.maximum(.0001,np.linalg.norm(a,axis=-1,keepdims=True))
    next1=np.roll(v,-1,axis=0)
    along=normalize(next1-v)
    across=np.stack([-along[:,1],along[:,0]],axis=1)
    normals=normalize(across+np.roll(across,1,axis=0))
    v+=normals*np.minimum(3.8,offset/np.maximum(.51,np.sum(across*normals,axis=1,keepdims=True)))
    out=[]
    for i,P in enumerate(v):
        a=v[i-1]-P;b=v[(i+1)%len(v)]-P
        t=min(9.3,np.linalg.norm(a)*.44,np.linalg.norm(b)*.44)
        A=P+normalize(a)*t;B=P+normalize(b)*t
        for u in np.linspace(0,1,9):
            out.append(A*(1-u)**2+P*2*u*(1-u)+B*u*u)
    line1=LineString(out+out[:1])
    coords=[line1.interpolate(u,normalized=True).coords[0] for u in np.linspace(0,1,round(line1.length/1.8),endpoint=False)]
    return np.asarray(coords).round(3)
def roads(data):
    paths=[p[0] for p in data['roads']]
    R=paths[2]
    loop=R[:39]+[[219,-97],[220.1,47.6],[219.,138.],[219.,238.]]
    # The through road bends at the inner ring and then runs under the class bridges.
    south=[[-315.3,76.],[-172.9,69.],[-73.2,64.],[0.,60.1],[73.2,56.3],[168.17,50.4],[220.,47.5],[219.,138.],[218.72,237.8]]+R[:19]
    library=[[219.,-97.],[220.,47.5],[168.2,50.2],[73.,56.1],[0.,60.1],[-73.,64.],[-172.9,69.],[-315.,76.]]+R[20:24]+[[-278.,-99.],[-172.,-99.],[-73.,-98.],[72.,-96.8],[160.,-96.2]]
    residence=[[219.,-211.],[338.,-213.],[425.5,-215.],[426.,-61.],[426.,-6.],[425.6,39.4],[332.,43.9],[220.1,47.6],[219.,-58.3]]
    shuttle=[[425.6,39.4],[332.,43.9],[220.1,47.6],[168.2,50.2],[73.,56.1],[0.,60.1],[-73.,64.],[-172.9,69.],[-169.5,135.],[-166.1,226.3],[-166.5,324.1],[-131.5,329.],[-20.,325.], [32.,323.5],[168.,321.1],[218.3,320.2],[219.,238.],[219.6,137.8],[426.6,136.54]]
    east=[[-132.,329.],[30,323.],[168,321.],[218.5,320.],[218.5,412.1],[-10,413.7],[-130,416.]]
    runs=[]
    for k,(nodes,spacing,rate) in enumerate([(south,2.48,8.1),(south[::-1],2.51,7.7),(library,1.68,6.9),(library[::-1],1.62,7.1),(loop,2.3,8.35),(residence,1.54,6.15),(shuttle,1.64,6.5),(east,1.45,6.8),(shuttle[::-1],1.54,6.35)]):
        pts=lane(nodes,spacing)
        stops=[]
        for i,(x,y,z,ang,name) in enumerate(data['stops']):
            dist=np.linalg.norm(pts-[x,z],axis=1)
            if dist.min()<15.4:stops.append([int(dist.argmin()),i])
        runs.append({'curve':pts.reshape(-1).tolist(),'speed':rate,'stops':stops})
    return runs
def build():
    data=json.loads((BASE/'campus.json').read_text(encoding='utf8'))
    if '--drives' in sys.argv:
        db=json.loads((BASE/'routes.json').read_text(encoding='utf8'))
    else:
        map_art(data)
        grade_map(data)
        db=network(data)
    db['drives']=roads(data)
    (BASE/'routes.json').write_text(json.dumps(db,ensure_ascii=False,separators=(',',':')),encoding='utf8')
    print(len(db['anchors']),'anchors',len(db['links']),'walking routes',len(db['drives']),'drives')
if __name__=='__main__':build()

