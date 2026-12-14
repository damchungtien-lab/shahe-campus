"""Download the CC0 edition from Quaternius' official Godot Store listing.
Only the locomotion files are used by the offline retargeter.
"""
from assets import get_file
from pathlib import Path
from zipfile import ZipFile
import hashlib
folder=Path('.cache/ual')
url='https://store.godotengine.org/asset/quaternius/universal-animation-library/download/44/'
if __name__=='__main__':
    path=get_file(folder/'universal.zip',url)
    with path.open('rb') as data:
        if hashlib.file_digest(data,'sha256').hexdigest()!='18ff1a7215f4852b320203e8aaf02a1578b5c8eef9027fbaedfcedc7b85a3ac2':
            raise ValueError("Unexpected Quaternius archive version")
    with ZipFile(path) as pack:
        print('\n'.join(pack.namelist()[:35]))
        for entry in pack.infolist():
            src=Path(entry.filename)
            if src.is_absolute() or '..' in src.parts or entry.is_dir():continue
            if src.suffix.lower() in ('.txt','.glb','.gltf','.bin','.res','.tres','.md','.fbx','.tscn'):
                pack.extract(entry,folder)

