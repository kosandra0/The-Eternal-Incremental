"""Adds a program to the website: python release.py <program.exe> <version> [--keep 3]
Makes the ZIP in archive/ (stays on this computer), cuts it into parts for public/downloads (named .zip, because GitHub Pages compresses unknown files once more) and writes site.json. Only the newest versions stay online."""
import sys,json,zipfile,hashlib,shutil
from pathlib import Path
H=Path(__file__).resolve().parent; exe=Path(sys.argv[1]); ver=sys.argv[2]; keep=int(sys.argv[4]) if len(sys.argv)>4 else 3; PART=90_000_000
S=H/'site.json'; site=json.load(open(S,encoding='utf8')); A=H/'archive'; A.mkdir(exist_ok=True); D=H/'public/downloads'; D.mkdir(parents=True,exist_ok=True)
sha=lambda p:hashlib.file_digest(open(p,'rb'),'sha256').hexdigest()
name=f'TheEternalIncremental-{ver}-windows.zip'; z=A/name
if not z.exists():
    with zipfile.ZipFile(z,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as f: f.writestr(zipfile.ZipInfo('TheEternalIncremental.exe',(2027,1,1,0,0,0)),exe.read_bytes(),zipfile.ZIP_DEFLATED,9)
v=next((x for x in site['versions'] if x['version']==ver),None)
if v is None: v={'version':ver}; site['versions'].insert(0,v)
v.update(file=name,size=z.stat().st_size,sha256=sha(z),exe_size=exe.stat().st_size,exe_sha256=sha(exe))
def cut(v):
    d=D/v['version']; d.mkdir(exist_ok=True); v['parts']=[]; [x.unlink() for x in d.iterdir()]; data=(A/v['file']).read_bytes(); assert hashlib.sha256(data).hexdigest()==v['sha256'],v['file']
    for i in range(0,len(data),PART):
        p=d/f'{Path(v["file"]).stem}.part{i//PART+1}.zip'; p.write_bytes(data[i:i+PART]); v['parts'].append({'url':p.relative_to(H/'public').as_posix(),'size':p.stat().st_size})
for i,x in enumerate(site['versions']):
    if i<keep: cut(x)
    elif x.pop('parts',None): shutil.rmtree(D/x['version'])
json.dump(site,open(S,'w',encoding='utf8',newline='\n'),ensure_ascii=False,indent=1); print(ver,v['size'],v['sha256'],[x['version'] for x in site['versions'] if 'parts' in x])
