"""Fetch OFL type for screens, signage and sculpture reliefs."""
from assets import get_file
from pathlib import Path
import requests,hashlib
dest=Path("game/art/fonts")
dest.mkdir(exist_ok=True,parents=True)
prefix='https://github.com/lxgw/LxgwWenKai/releases/download/v1.530/'
filename='LXGWWenKai-Medium.ttf'
if __name__=='__main__':
    r=requests.get('https://api.github.com/repos/lxgw/LxgwWenKai/releases/tags/v1.530',timeout=20)
    asset=next(a for a in r.json()['assets'] if a['name']==filename)
    p=get_file(dest/filename,asset['browser_download_url'])
    if asset.get('digest'):assert 'sha256:'+hashlib.file_digest(p.open('rb'),'sha256').hexdigest()==asset['digest']
    get_file(dest/'WenKai-OFL.txt','https://raw.githubusercontent.com/lxgw/LxgwWenKai/main/OFL.txt')
    get_file(dest/'BarlowCondensed-SemiBold.ttf','https://raw.githubusercontent.com/google/fonts/main/ofl/barlowcondensed/BarlowCondensed-SemiBold.ttf')
    get_file(dest/'Barlow-OFL.txt','https://raw.githubusercontent.com/google/fonts/main/ofl/barlowcondensed/OFL.txt')
    get_file(dest/'MaShanZheng-Regular.ttf','https://raw.githubusercontent.com/google/fonts/main/ofl/mashanzheng/MaShanZheng-Regular.ttf')
    get_file(dest/'MaShanZheng-OFL.txt','https://raw.githubusercontent.com/google/fonts/main/ofl/mashanzheng/OFL.txt')
