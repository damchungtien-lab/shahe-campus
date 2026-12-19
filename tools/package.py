"""Pack only the redistributable files. Omit user profiles, local settings and logs."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import argparse, hashlib, re
def package(version):
    if not re.fullmatch(r'[0-9]+\.[0-9]+\.[0-9]+',version):raise ValueError(version)
    folder=Path("build")/("WindLetters-"+version)
    label=(folder/"VERSION.txt").read_text(encoding="utf8").splitlines()
    if label[0]!="v"+version:raise ValueError(label[0])
    out=Path("build")/("Shahe-v"+version+"-win64.zip")
    with ZipFile(out,"w",ZIP_DEFLATED,compresslevel=6) as archive:
        for f in ["Shahe.exe","Shahe.pck","README.txt","VERSION.txt","LICENSE","THIRD-PARTY-NOTICES.md",
                  "Low.cmd","运行说明.txt","Guide/校园服务.md","Guide/日常体验.md","Guide/此刻沙河.md",
                  "Guide/物品与训练区.md","Guide/动作与碰撞.md","Licenses/WenKai-OFL.txt",
                  "Licenses/Barlow-OFL.txt","Licenses/MaShanZheng-OFL.txt","Licenses/Godot.txt"]:
            archive.write(folder/f,f)
    with ZipFile(out) as archive:
        bad=archive.testzip()
        if bad:raise RuntimeError("ZIP verification failed for "+bad)
    with out.open("rb") as stream:
        checksum=hashlib.file_digest(stream,"sha256").hexdigest()
    (out.parent/("SHA256SUMS-"+version+".txt")).write_text(checksum+"  "+out.name+"\n",encoding="ascii")
    print(checksum,out.stat().st_size)
if __name__=="__main__":
    args=argparse.ArgumentParser()
    args.add_argument("version")
    package(args.parse_args().version)

