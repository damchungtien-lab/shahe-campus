"""Prepare scanned physically based material layers and linear sky panoramas for the game."""
from pathlib import Path
import cv2, numpy as np, json, concurrent.futures as cf, shutil
from assets import cache
out=Path('.cache/maps')
out.mkdir(exist_ok=True)
art=Path('game/art')
art.mkdir(parents=True,exist_ok=True)
# Shader layer order, metres per scan and target median sRGB reflectance. Rebalance
# the local palette while retaining the captured pore, dirt and joint variation.
LAYERS=[
('grey_plaster',3,(205,203,198)),('grass_ground',3.6,(102,121,59)),
('asphalt_02',5.5,(78,79,80)),('concrete_pavement',3.8,(178,174,165)),
('concrete_pavement_02',3.4,(164,159,151)),('concrete_tile_facade',5,(202,194,178)),
('concrete_wall_004',4,(213,203,186)),('brick_wall_09',2.7,(151,97,81)),
('concrete_floor_02',3,(151,148,143)),('granite_tile',3.25,(125,122,117)),
('japanese_zelkova_bark',2,(116,100,84)),('wood_floor_deck',2.5,(149,102,69)),
('clean_asphalt',2,(128,120,114)),('leafy_grass',2.4,(86,112,54)),
('park_dirt',3.2,(144,126,92)),('concrete_pavers_02',2.0,(156,145,129)),
('plaster_grey_04',3.0,(214,211,205)),('stone_wall_05',2.5,(113,108,102)),
('brown_mud_leaves_01',3.0,(105,85,62)),('bark_willow',2.0,(93,78,63))]
SKIES={'day':('kloofendal_48d_partly_cloudy_puresky',.95),'evening':('qwantani_sunset_puresky',.87),'blue':('qwantani_dusk_2_puresky',.64),'cloud':('kloofendal_overcast_puresky',.9),'night':('qwantani_night_puresky',.85)}
def prep(i):
    name,size,color=LAYERS[i]
    def img(k):
        x=cv2.imread(str(cache/name/(k+'.jpg')))
        if x is None:raise FileNotFoundError((name,k))
        return cv2.resize(x[:,:,::-1],(1024,1024),interpolation=cv2.INTER_AREA).astype(np.float32)
    al=img('Diffuse')
    bias=al.mean((0,1))
    al=(al-bias)*np.minimum(1.4,np.array(color)/bias)+color
    nor=img('nor_gl')
    orm=img('arm')
    # Packed shaded surface, followed by tangent normals + roughness. Opaque BC3.
    alb=np.concatenate([al,orm[:,:,0:1]],axis=2)
    norm=np.concatenate([nor[:,:,0:2],orm[:,:,1:2],np.zeros_like(orm[:,:,1:2])+255],axis=2)
    for k,mat in [('albedo',alb),('surface',norm)]:
        cv2.imwrite(str(out/('%s_%02d.png'%(k,i))),np.clip(mat[:,:,[2,1,0,3]],0,255).astype(np.uint8),[cv2.IMWRITE_PNG_COMPRESSION,2])
    return name
def sky(k):
    name,exposure=SKIES[k];x=cv2.imread(str(cache/name/'sky.hdr'),-1)
    # Suppress captured sun disc (dynamic sun drives shadows). Keep HDR cloud peaks.
    im=np.minimum(x*exposure,10.0)
    if k in ['night','cloud','blue']:im=cv2.resize(im,(2048,1024),interpolation=cv2.INTER_AREA)
    cv2.imwrite(str(art/(k+'.hdr')),im.astype('float32'))
if __name__=='__main__':
    with cf.ThreadPoolExecutor(4) as pool:
        for n in pool.map(prep,range(len(LAYERS))):print(n)
        for n in pool.map(sky,SKIES):pass
    (out/'sizes.json').write_text(json.dumps([l[1] for l in LAYERS]))

