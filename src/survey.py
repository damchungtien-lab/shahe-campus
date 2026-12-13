"""Parse OSM vectors into a campus-aligned, local metric sketch.
All positions are local (east along Sha Hang Zhong Lu, south along the central axis).
OpenStreetMap data © OpenStreetMap contributors, ODbL 1.0.
"""
from pathlib import Path
import xml.etree.ElementTree as ET
import numpy as np
import math, json
from shapely.geometry import Point, Polygon, LineString
survey=Path('data/shahe.osm')
sout=Path('data')
def xy(lon,lat):
    a=math.radians(17.58)
    x=(float(lon)-116.2643)*85205
    z=(40.1524-float(lat))*111038
    return round(math.cos(a)*x-math.sin(a)*z+16.2,2),round(math.sin(a)*x+math.cos(a)*z,2)
def read():
    xml=ET.parse(survey)
    def tags(n):return {k.get('k'):k.get('v') for k in n.findall('tag')}
    nodes={n.get('id'):xy(n.get('lon'),n.get('lat')) for n in xml.findall('node')}
    ways={int(m.get('id')):([nodes[n.get('ref')] for n in m.findall('nd')],tags(m)) for m in xml.findall('way')}
    bound=Polygon(ways[353022942][0])
    entries=[]
    for id,(points,t) in ways.items():
        if not t or len(points)<2:continue
        if not LineString(points).intersects(bound.buffer(17)):continue
        entries.append(dict(id=id,pts=points,name=t.get('name',''),kind=next((k for k in ['building','highway','leisure','natural','landuse','amenity','barrier','area'] if k in t),'misc'),tags=t))
    pois={tags(n)['name']:nodes[n.get('id')] for n in xml.findall('node') if 'name' in tags(n) and bound.buffer(3).contains(Point(nodes[n.get('id')]))}
    return entries,pois
def draw(entries,pois):
    from PIL import Image,ImageDraw,ImageFont
    im=Image.new('RGB',(1700,1630),'#fafaf7');d=ImageDraw.Draw(im)
    font=ImageFont.truetype('msyh.ttc',15)
    def p(x,z):return (845+1.5*x,860+1.5*z)
    for x in range(-550,560,50):
        d.line([p(x,-550),p(x,500)],'#c3d6e7')
        d.text(p(x,-12),str(x),'#333',font,anchor='mm');d.text(p(x,-535),str(x),'#333',font,anchor='mm')
    for y in range(-550,501,50):
        d.line([p(-550,y),p(550,y)],'#c3d6e7')
        for x in [-520,6,520]:d.text(p(x,y),str(y),'#333',font,anchor='lm')
    for e in entries:
        pts=[p(*q) for q in e['pts']]
        mode=e['kind']
        if mode=='highway':d.line(pts,'#8a8a8a' if e['tags']['highway'] not in ['footway','cycleway','steps','path'] else '#dfac89',3)
        elif mode=='building' or mode=='natural' or mode=='leisure':d.polygon(pts,{'building':'#eed8bf','natural':'#9cdee7','leisure':'#b6d6b9'}[mode],outline='#856455')
        else:d.line(pts,'#7382c0',2)
    for i,e in enumerate(entries):
        if e['kind'] not in ['building','natural','leisure','landuse','amenity']:continue
        pts=e['pts'];x,z=np.mean(pts[:-1],axis=0)
        d.text(p(x,z),str(i)+e['name'][:6],'#431e21',font,anchor='mm')
    for name,pt in pois.items():
        x,y=p(*pt);d.ellipse([x-4,y-4,x+4,y+4],'red');d.text((x,y),name,'#c93f35',font,anchor='lm')
    im.save('.cache/survey.png')
if __name__=='__main__':
    entries,pois=read()
    Path('data/survey.json').write_text(json.dumps({'ways':entries,'places':pois},ensure_ascii=False,indent=1),encoding='utf8')
    draw(entries,pois)
    print('places',pois)
    for i,e in enumerate(entries):
        a=np.array(e['pts'])
        if e['kind']=='highway':continue
        print(i,e['id'],e['kind'],e['name'],np.round(a.min(0)).astype(int),np.round(a.max(0)).astype(int),e['tags'].get(e['kind'],''))

