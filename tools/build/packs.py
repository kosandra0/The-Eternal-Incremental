"""Builds the six expansion files. python tools/build/packs.py
packs/<id>/ -> build/packs/eternal_<id>.pcz (a ZIP; Godot opens only .zip and .pcz, with fixed dates, so the same content always gives the same file), then writes size and
SHA-256 into data/packs/packs.json. Run it before the game is exported: the game opens only files with these checksums."""
import os, json, zipfile, hashlib, sys
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
S = "data/packs/packs.json"
d = json.load(open(S, encoding="utf-8")); os.makedirs("build/packs", exist_ok=True); bad = 0
for p in d["packs"]:
    src = "packs/" + p["id"]; out = "build/packs/" + p["file"]; names = []
    for r, _, fs in os.walk(src): names += [os.path.join(r, f).replace("\\", "/") for f in fs if f.endswith((".json", ".res", ".ogg", ".png"))]
    need = {"pack.json": 1, ".res": 6, ".ogg": 1, ".png": 7}
    for k, n in need.items():
        if sum(x.endswith(k) for x in names) < n: bad += 1; print("MISSING", p["id"], k)
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for n in sorted(names):
            i = zipfile.ZipInfo(n, (2027, 1, 1, 0, 0, 0)); i.external_attr = 0o644 << 16
            i.compress_type = zipfile.ZIP_STORED if n.endswith((".ogg", ".png")) else zipfile.ZIP_DEFLATED
            z.writestr(i, open(n, "rb").read())
    b = open(out, "rb").read(); p["size"] = len(b); p["sha256"] = hashlib.sha256(b).hexdigest()
    if len(b) >= d["limit"]: bad += 1; print("TOO BIG", p["id"])
    print(f"{p['file']:24} {len(b):>11,} bytes  {p['sha256']}")
json.dump(d, open(S, "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=1)
sys.exit(1 if bad else 0)
