"""Fetch the verified x64 editor + release template. All tools stay project-local."""
import hashlib, pathlib, requests, zipfile, time, concurrent.futures
base='https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_'
out=pathlib.Path('.tools')
out.mkdir(exist_ok=True)
def fetch(pair):
    name,digest=pair
    file=out/name
    if file.exists() and hashlib.file_digest(file.open('rb'),'sha256').hexdigest()==digest:
        pass
    else:
        dest=file.with_suffix('.part')
        for i in range(5):
            try:
                alt='https://downloads.godotengine.org/?version=4.8&flavor=stable&slug='+name+'&platform=windows.64'
                with requests.get(base+name if i%2==0 else alt,stream=True,timeout=(18,70)) as r:
                    r.raise_for_status()
                    print(name,r.status_code,r.headers.get('content-length'),flush=True)
                    with dest.open('wb') as f:
                        for chunk in r.iter_content(1024*512): f.write(chunk)
                if hashlib.file_digest(dest.open('rb'),'sha256').hexdigest()!=digest:raise ValueError('hash failed')
                dest.replace(file)
                break
            except Exception as ex:
                print(name,str(ex)[:160],flush=True);time.sleep(1)
    with zipfile.ZipFile(file) as z:
        for n in z.namelist():
            if n.endswith('.exe') and ('win64' in n or 'windows_release_x86_64.' in n) or 'windows_x86_64' in n:
                print(n,flush=True); z.extract(n,out)
if __name__=='__main__':
    files=[('win64.exe.zip','a7e86c1dcbf8a1846f5f26c3d35a2bdd222459b5fc74c52f13f4422941e38001'),('export_templates.tpz','b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78')]
    with concurrent.futures.ThreadPoolExecutor(2) as pool: list(pool.map(fetch,files))
