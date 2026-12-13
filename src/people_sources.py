"""Public-domain MakeHuman sources used to fit the cast. Build-time only."""
from assets import get_file
from pathlib import Path
import concurrent.futures as cf,zipfile,sys
dest=Path('.cache/people')
base='https://raw.githubusercontent.com/makehumancommunity/makehuman/master/makehuman/data/'
files=['3dobjs/base.obj','rigs/default.mhskel','rigs/default_weights.mhw','animations/walks/walk1.bvh','eyes/low-poly/low-poly.obj','eyes/low-poly/low-poly.mhclo']
def one(n):
    if n in files or '/' in n:return get_file(dest/n,base+n)
    url='https://files.makehumancommunity.org/asset_packs/'+n+'/'+n+'_cc0.zip'
    f=get_file(dest/(n+'.zip'),url)
    if not f:f=get_file(dest/(n+'.zip'),url.replace('files.','files2.'))
    if f:
        with zipfile.ZipFile(f) as z:
            for m in z.namelist():
                if '..' in m or m.startswith(('/', chr(92))):continue
                z.extract(m,dest/n)
if __name__=='__main__':
    with cf.ThreadPoolExecutor(5) as pool:list(pool.map(one,sys.argv[1:] or files+['makehuman_system_assets']))
