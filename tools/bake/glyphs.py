"""Draws the flat white control glyphs, the application icon and icon contact sheet. python tools/bake/glyphs.py"""
import os, sys, math
from PIL import Image, ImageDraw, ImageFilter
R = os.path.join(os.path.dirname(__file__), "..", "..", "assets"); S = 8; N = 48
def new(): im = Image.new("RGBA", (N*S, N*S), (255, 255, 255, 0)); return im, ImageDraw.Draw(im)
W = (255, 255, 255, 255)
def P(d, pts): d.polygon([(x*S, y*S) for x, y in pts], fill=W)
def L(d, pts, w): d.line([(x*S, y*S) for x, y in pts], fill=W, width=int(w*S), joint="curve"); [d.ellipse([(x-w/2)*S, (y-w/2)*S, (x+w/2)*S, (y+w/2)*S], fill=W) for x, y in pts]
def B(d, a, b, c, e, r=2): d.rounded_rectangle([a*S, b*S, c*S, e*S], r*S, fill=W)
def star(r, q, cx=24, cy=25): return [(cx + (r if i % 2 == 0 else q)*math.sin(math.pi*i/5), cy - (r if i % 2 == 0 else q)*math.cos(math.pi*i/5)) for i in range(10)]
G = {}
def g(name):
    def w(f): G[name] = f; return f
    return w
@g("play")
def _(d): P(d, [(15, 9), (39, 24), (15, 39)])
@g("pause")
def _(d): B(d, 12, 10, 20, 38); B(d, 28, 10, 36, 38)
@g("next")
def _(d): P(d, [(9, 10), (29, 24), (9, 38)]); B(d, 31, 10, 38, 38)
@g("auto")
def _(d): d.arc([9*S, 9*S, 39*S, 39*S], 35, 325, fill=W, width=5*S); P(d, [(29, 18), (45, 18), (37, 5)][::-1])
@g("lock")
def _(d): B(d, 11, 21, 37, 41, 4); d.arc([15*S, 6*S, 33*S, 32*S], 180, 360, fill=W, width=5*S)
@g("star")
def _(d): P(d, star(19, 8.2))
@g("close")
def _(d): L(d, [(12, 12), (36, 36)], 6); L(d, [(36, 12), (12, 36)], 6)
@g("check")
def _(d): L(d, [(10, 25), (20, 35), (38, 13)], 6)
@g("warn")
def _(d): d.polygon([(24*S, 6*S), (44*S, 41*S), (4*S, 41*S)], fill=W); d.rectangle([22*S, 18*S, 26*S, 30*S], fill=(0, 0, 0, 0)); d.ellipse([21.5*S, 32.5*S, 26.5*S, 37.5*S], fill=(0, 0, 0, 0))
@g("plus")
def _(d): B(d, 20.5, 9, 27.5, 39); B(d, 9, 20.5, 39, 27.5)
@g("minus")
def _(d): B(d, 9, 20.5, 39, 27.5)
@g("up")
def _(d): P(d, [(24, 7), (41, 26), (30, 26), (30, 41), (18, 41), (18, 26), (7, 26)])
@g("down")
def _(d): P(d, [(24, 41), (41, 22), (30, 22), (30, 7), (18, 7), (18, 22), (7, 22)])
@g("info")
def _(d): d.ellipse([20*S, 7*S, 28*S, 15*S], fill=W); B(d, 20.5, 19, 27.5, 41)
@g("menu")
def _(d): [B(d, 8, y, 40, y+6) for y in (10, 21, 32)]
@g("back")
def _(d): L(d, [(30, 10), (15, 24), (30, 38)], 6)
@g("target")
def _(d): d.ellipse([8*S, 8*S, 40*S, 40*S], outline=W, width=4*S); d.ellipse([19*S, 19*S, 29*S, 29*S], fill=W); [B(d, *x) for x in [(22, 3, 26, 13), (22, 35, 26, 45), (3, 22, 13, 26), (35, 22, 45, 26)]]
@g("heart")
def _(d): d.ellipse([6*S, 9*S, 25*S, 28*S], fill=W); d.ellipse([23*S, 9*S, 42*S, 28*S], fill=W); P(d, [(8, 23), (40, 23), (24, 42)])
@g("sword")
def _(d): P(d, [(38, 6), (42, 10), (21, 33), (15, 27)]); L(d, [(11, 24), (24, 37)], 5); L(d, [(15, 33), (8, 40)], 6)
@g("clock")
def _(d): d.ellipse([7*S, 7*S, 41*S, 41*S], outline=W, width=5*S); L(d, [(24, 14), (24, 25), (31, 29)], 4)
@g("shield")
def _(d): P(d, [(24, 5), (40, 11), (38, 28), (24, 43), (10, 28), (8, 11)])
@g("bell")
def _(d): d.pieslice([12*S, 7*S, 36*S, 33*S], 180, 360, fill=W); P(d, [(12, 19), (36, 19), (41, 35), (7, 35)]); d.ellipse([20*S, 34*S, 28*S, 42*S], fill=W)
def lid(d, off):
    c = 24; f = lambda kx, ky: [(c + (4 + 40*t - c)*kx, c - 13*ky*math.sin(math.pi*t)) for t in [k/40 for k in range(41)]] + [(c + (44 - 40*t - c)*kx, c + 13*ky*math.sin(math.pi*t)) for t in [k/40 for k in range(41)]]
    P(d, f(1, 1)); d.polygon([(x*S, y*S) for x, y in f(.8, .7)], fill=(0, 0, 0, 0)); d.ellipse([16.8*S, 16.8*S, 31.2*S, 31.2*S], fill=W); d.ellipse([24.5*S, 19.5*S, 28*S, 23*S], fill=(0, 0, 0, 0))
    if off: d.line([(9*S, 40*S), (39*S, 8*S)], fill=(0, 0, 0, 0), width=9*S); d.line([(8*S, 41*S), (40*S, 7*S)], fill=W, width=4*S)
@g("eye")
def _(d): lid(d, False)
@g("eye_off")
def _(d): lid(d, True)
@g("palette")
def _(d):
    d.ellipse([4*S, 6*S, 44*S, 42*S], fill=W); d.ellipse([27*S, 27*S, 41*S, 41*S], fill=(0, 0, 0, 0)); d.rectangle([33*S, 33*S, 46*S, 46*S], fill=(0, 0, 0, 0))
    for x, y in [(13, 19), (21, 12.5), (31, 14), (12, 29)]: d.ellipse([(x-3)*S, (y-3)*S, (x+3)*S, (y+3)*S], fill=(0, 0, 0, 0))
@g("flame")
def _(d): P(d, [(24, 3), (31, 13), (38, 22), (39, 31), (34, 40), (24, 45), (14, 40), (9, 31), (11, 22), (17, 25), (17, 14)]); d.polygon([(x*S, y*S) for x, y in [(24, 24), (30, 32), (29, 38), (24, 41), (19, 38), (18, 32)]], fill=(0, 0, 0, 0))
@g("moon")
def _(d): d.ellipse([6*S, 5*S, 44*S, 43*S], fill=W); d.ellipse([18*S, 0*S, 50*S, 32*S], fill=(0, 0, 0, 0)); P(d, star(6, 2.6, 35, 15))
@g("puzzle")
def _(d): B(d, 6, 17, 32, 43, 3); d.ellipse([13*S, 8*S, 25*S, 20*S], fill=W); d.ellipse([29*S, 24*S, 41*S, 36*S], fill=W); d.ellipse([1*S, 24*S, 13*S, 36*S], fill=(0, 0, 0, 0))
@g("pack")
def _(d): B(d, 8, 21, 40, 43, 3); B(d, 5, 13, 43, 21, 2); d.rectangle([21.5*S, 13*S, 26.5*S, 43*S], fill=(0, 0, 0, 0)); d.ellipse([12*S, 3*S, 25*S, 14*S], outline=W, width=4*S); d.ellipse([23*S, 3*S, 36*S, 14*S], outline=W, width=4*S)
os.makedirs(R + "/icons", exist_ok=True)
for k, f in G.items():
    im, d = new(); f(d); im.resize((N, N), Image.LANCZOS).save(f"{R}/icons/g_{k}.png", optimize=True)
raw = R + "/icons/_app_raw.png"
if os.path.exists(raw):
    n = 1024; im = Image.new("RGBA", (n, n), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rounded_rectangle([20, 20, n-20, n-20], 220, fill="#5a4030"); d.rounded_rectangle([56, 56, n-56, n-56], 190, fill="#f6ecd6")
    bg = Image.new("RGBA", (n, n), (0, 0, 0, 0)); b = ImageDraw.Draw(bg)
    b.ellipse([150, 130, 874, 854], fill="#a9d3dc"); b.pieslice([150, 130, 874, 854], 20, 160, fill="#8fb860"); im.alpha_composite(bg)
    a = Image.open(raw).convert("RGBA").resize((760, 760), Image.LANCZOS); im.alpha_composite(a, (132, 120))
    b = ImageDraw.Draw(im); b.polygon([(x*7.2+590, y*7.2+70) for x, y in star(19, 8.2)], fill="#e2ad3c", outline="#5a4030", width=10)
    out = im.resize((256, 256), Image.LANCZOS); out.save(R + "/icons/app_icon.png")
    im.resize((256, 256), Image.LANCZOS).save(R + "/icons/app_icon.ico", sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    os.remove(raw)
if len(sys.argv) > 1:
    names = [x for x in sorted(os.listdir(R + "/icons")) if x.endswith(".png")]; c = 14; sh = Image.new("RGBA", (c*100, (len(names)+c-1)//c*100), "#d9c8a4")
    for i, x in enumerate(names):
        a = Image.open(f"{R}/icons/{x}").convert("RGBA"); a.thumbnail((92, 92)); sh.alpha_composite(a, (i % c*100+4, i//c*100+4))
    sh.convert("RGB").save(sys.argv[1])
    names = [x for x in sorted(os.listdir(R + "/portraits")) if x.endswith("_0.png") or not x.startswith("FTR") and x.endswith(".png")]; c = 14; sh = Image.new("RGBA", (c*100, (len(names)+c-1)//c*100), "#efe2c4")
    for i, x in enumerate(names):
        a = Image.open(f"{R}/portraits/{x}").convert("RGBA"); a.thumbnail((96, 96)); sh.alpha_composite(a, (i % c*100+2, i//c*100+2))
    sh.convert("RGB").save(sys.argv[1].replace(".png", "_p.png"))
