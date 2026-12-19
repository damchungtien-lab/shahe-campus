"""Export the tracked game and creation pipeline at a precise local revision.

The zip contains playable world data, not a 134-byte Git LFS placeholder.
Requires Git LFS locally when campus.bin is stored through that filter.
"""
import argparse
from pathlib import Path
import hashlib
import re
import subprocess
from zipfile import ZipFile

ROOT=Path(__file__).resolve().parents[1]

def git(*args):
    return subprocess.check_output(["git",*args],cwd=ROOT)

def build(ref):
    sha=git("rev-parse","--verify",ref+"^{commit}").decode("ascii").strip()
    project=git("show",sha+":game/project.godot").decode("utf8")
    ver=re.search(r'^config/version="(\d+\.\d+\.\d+)"',project,re.M).group(1)
    folder=ROOT/"build"
    folder.mkdir(exist_ok=True)
    label="Shahe-v"+ver+"-source"
    path=folder/(label+".zip")
    temp=path.with_suffix(".pending")
    git("archive","--format=zip","--prefix="+label+"/","-o",str(temp),sha)
    with ZipFile(temp) as archive:
        members={p.filename.removeprefix(label+"/") for p in archive.infolist() if not p.is_dir()}
        expected=set(git("ls-tree","-r","--name-only","-z",sha).decode("utf8").rstrip("\x00").split("\x00"))
        if members!=expected:raise RuntimeError("Archive missing tracked data "+str(sorted(expected-members)[:20]))
        bad=archive.testzip()
        if bad:raise RuntimeError("ZIP integrity check failed on "+bad)
        for rel in ["game/world/campus.bin","game/cast/captured.dat"]:
            item=archive.getinfo(label+"/"+rel)
            if item.file_size<100000:raise RuntimeError("Incomplete asset "+rel+"; run git lfs pull")
            if int(git("cat-file","-s",sha+":"+rel))<512:
                pointer=git("show",sha+":"+rel)
                digest=re.search(rb'oid sha256:([a-f0-9]{64})',pointer).group(1).decode("ascii")
                with archive.open(item) as fp:
                    if hashlib.file_digest(fp,"sha256").hexdigest()!=digest:raise RuntimeError("LFS checksum failure")
    temp.replace(path)
    with path.open("rb") as fp:checksum=hashlib.file_digest(fp,"sha256").hexdigest()
    (folder/(label+".sha256")).write_text(checksum+"  "+path.name+"\n",encoding="ascii")
    print(sha,len(members),"files",path.stat().st_size,"bytes",checksum)

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("ref",nargs="?",default="HEAD")
    build(parser.parse_args().ref)
