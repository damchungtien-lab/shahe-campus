"""Acquire the redistributable CC BY 4.0 animations. No network at runtime.
The authors' credit and license URL travel with each GLB as well as notices.
"""
from pathlib import Path
import hashlib,struct,json
from concurrent.futures import ThreadPoolExecutor
from assets import get_file
ASSETS=['cats/orange-tabby','cats/calico','cats/tuxedo','birds/pigeon','birds/mallard-duck','birds/house-sparrow']
ROOT=Path('game/art/animals')
MANIFEST=Path('data/animals.json')

def fetch(asset):
    url='https://vinish-models.pages.dev/'+asset+'.glb'
    dest=ROOT/(asset.split('/')[-1]+'.glb')
    get_file(dest,url)
    data=dest.read_bytes()
    assert data[:4]==b'glTF'
    gltf=json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
    meta=gltf['asset']['extras']
    assert meta['license']=='CC BY 4.0' and meta['author']=='vinish.dev'
    a=gltf['accessors'][gltf['meshes'][0]['primitives'][0]['attributes']['POSITION']]
    print(asset,a.get('count'),a.get('min'),a.get('max'),[x.get('name') for x in gltf.get('animations',[])])
    entry=dict(asset=asset,url=url,source='https://vinish.dev/free-3d-models/'+asset.split('/')[0],credit=meta['credit'],license=meta['licenseUrl'],sha256=hashlib.sha256(data).hexdigest())
    return entry

if __name__=='__main__':
    ROOT.mkdir(exist_ok=True,parents=True)
    with ThreadPoolExecutor(4) as pool:
        data=list(pool.map(fetch,ASSETS))
    if MANIFEST.exists():
        known={e['asset']:e['sha256'] for e in json.loads(MANIFEST.read_text('utf8'))}
        for row in data:
            if row['asset'] in known:assert known[row['asset']]==row['sha256'],'upstream file has changed'
    MANIFEST.write_text(json.dumps(data,indent=2,ensure_ascii=False)+'\n','utf8')

