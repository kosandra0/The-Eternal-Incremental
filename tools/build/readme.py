"""Writes the version and the news of every version into README.md: python tools/build/readme.py"""
import json,re
from pathlib import Path
R=Path(__file__).resolve().parents[2]; f=R/'README.md'; t=f.read_text(encoding='utf8')
E=json.load(open(R/'data/patch_notes/patch_notes.json',encoding='utf8'))['entries']
out=[]
for i,v in enumerate(E):
    out.append(f"### {v['version']} ({v['date']})\n\n{v['summary']}\n")
    if i<3: out.append('\n'.join('- '+x for s in v['sections'] for x in s['items'])+'\n')
new=re.sub(r'(<!-- versions -->\n).*?(<!-- /versions -->)',lambda m:m[1]+'\n'+'\n'.join(out)+'\n'+m[2],t,flags=re.S)
new=re.sub(r'(Current version: \*\*)[\d.]+',lambda m:m[1]+E[0]['version'],new)
assert len(re.findall(r'https?://|\]\(',new))<=2,'README.md links only to the website'
f.write_text(new,encoding='utf8',newline='\n'); print('README.md',E[0]['version'],len(E),'versions')
