"""Download the CC0 surface scans, skies and botanical sources used by the art pipeline.
No network at runtime. Source manifests include file hashes, creator and licence URL.
"""
from pathlib import Path
import requests, concurrent.futures as cf, json, hashlib, time, sys, threading
cache=Path('.cache/haven')
cache.mkdir(parents=True,exist_ok=True)
texture_names='asphalt_02 clean_asphalt asphalt_05 grass_ground leafy_grass park_dirt brown_mud_leaves_01 concrete_pavement concrete_pavement_02 concrete_pavers_02 concrete_tiles granite_tile granite_tile_02 granite_wall concrete_tile_facade brick_wall_001 brick_wall_005 brick_wall_09 plaster_grey_04 concrete_panels concrete_wall_004 grey_plaster concrete_floor_02 wood_floor_deck japanese_zelkova_bark bark_willow stone_wall_05'.split()
sky_names='kloofendal_48d_partly_cloudy_puresky kloofendal_overcast_puresky belfast_sunset_puresky qwantani_sunset_puresky qwantani_dusk_2_puresky qwantani_night_puresky kloppenheim_06_puresky'.split()
model_names='tree_small_02 shrub_01 shrub_02 shrub_04 grass_medium_01 grass_bermuda_01 pine_sapling_medium pine_tree_01 fir_tree_01 flower_gazania jacaranda_tree rock_07'.split()
names=texture_names+sky_names+model_names
agent={'User-Agent':'Shahe Campus student game art/1.0 (local offline scenery; public CC0 downloads)'}
def get_file(dest,url,md5=''):
    if dest.is_file() and (not md5 or hashlib.file_digest(dest.open('rb'),'md5').hexdigest()==md5):return dest
    dest.parent.mkdir(parents=True,exist_ok=True)
    for i in range(3):
        try:
            with requests.get(url,headers=agent,timeout=(10,60),stream=True) as r:
                if r.status_code in [404,403]:print('Missing',url,r.status_code);return
                r.raise_for_status()
                d=dest.with_suffix(dest.suffix+'.part')
                with d.open('wb') as file:
                    for data in r.iter_content(262144):file.write(data)
                if md5 and hashlib.file_digest(d.open('rb'),'md5').hexdigest()!=md5: raise IOError('bad md5')
                d.replace(dest)
                print(dest,round(dest.stat().st_size/2**20,2),'MiB')
                return dest
        except Exception as e:print('Retry',dest,str(e)[:160]);time.sleep(2+i)
def task(k):
    root=cache/k
    info=get_file(root/'files.json','https://api.polyhaven.com/files/'+k)
    if not info:return
    file=json.loads(info.read_text(encoding='utf8'))
    def grab(f,key):get_file(root/key,f['url'],f['md5'])
    if k in texture_names:
        for kind in ['Diffuse','nor_gl','arm']:
            item=file.get(kind,{}).get('2k',{})
            if 'jpg' in item:grab(item['jpg'],kind+'.jpg')
    elif k in sky_names:
        if 'hdri' in file:grab(file['hdri']['4k']['hdr'],'sky.hdr')
    else:
        res='2k'
        gl=file.get('gltf',{}).get(res,{}).get('gltf')
        if gl:
            grab(gl,k+'.gltf')
            for path,desc in gl.get('include',{}).items():
                if desc['size']>140000000 or 'arm_' in path:continue
                grab(desc,path)
        for kind in ['Alpha','leaves_alpha','twig_alpha','branch_alpha','leaves_diff','twig_diff','branch_diff']:
            img=file.get(kind,{}).get(res,{})
            if 'png' in img:grab(img['png'],kind+'.png')
def batch(which):
    with cf.ThreadPoolExecutor(5) as pool:
        for r in pool.map(task,which):pass
if __name__=='__main__':batch(sys.argv[1:] or names)
