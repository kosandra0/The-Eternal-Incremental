"""The hand of the guide: a soft glove in three poses, drawn by marching rays through rounded shapes.
python tools/bake/hand.py [contact sheet.png]   writes assets/icons/hand_point.png, hand_wave.png, hand_good.png"""
import os, sys
import numpy as np
from PIL import Image, ImageFilter
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "icons")
W, H, SS = 192, 256, 2
def cap(p, a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float); ba = b-a; pa = p-a
    h = np.clip((pa@ba)/(ba@ba), 0, 1); return np.linalg.norm(pa-h[..., None]*ba, axis=-1)-(ra+(rb-ra)*h)
def rbox(p, c, half, r, turn=0.0):
    q = p-np.array(c, float); s, k = np.sin(turn), np.cos(turn); q = np.stack([q[..., 0]*k+q[..., 1]*s, -q[..., 0]*s+q[..., 1]*k, q[..., 2]], -1)
    d = np.abs(q)-np.array(half, float); return np.linalg.norm(np.maximum(d, 0), axis=-1)+np.minimum(d.max(-1), 0)-r
def smin(a, b, k): h = np.clip(.5+.5*(b-a)/k, 0, 1); return b*(1-h)+a*h-k*h*(1-h)
def chain(p, pts, r0, r1):
    n = len(pts)-1; d = None
    for i in range(n):
        x = cap(p, pts[i], pts[i+1], r0+(r1-r0)*i/n, r0+(r1-r0)*(i+1)/n); d = x if d is None else np.minimum(d, x)
    return d
def palm(p): return smin(rbox(p, (.02, .02, 0), (.3, .3, .05), .17), cap(p, (0, -.1, 0), (0, -.75, 0), .29, .25), .16)
def sleeve(p): return np.minimum(cap(p, (0, -.9, 0), (0, -1.16, 0), .36, .4), 9), np.minimum(rbox(p, (0, -.8, 0), (.33, .05, .33), .08), 9)
def point(p):
    d = palm(p); d = smin(d, chain(p, [(-.24, .3, 0), (-.27, .78, .02), (-.28, 1.2, 0)], .165, .142), .07)
    for x, top, r in [(.05, .56, .158), (.3, .5, .15), (.51, .38, .132)]: d = np.minimum(d, smin(d, chain(p, [(x, .22, .0), (x, top, .13), (x-.01, top-.24, .33)], r, r*.95), .035))
    return np.minimum(d, smin(d, chain(p, [(-.34, -.22, .1), (-.36, .1, .33), (-.06, .24, .47)], .175, .145), .05))
def wave(p):
    d = palm(p)
    for a, b, r in [((-.27, .3, 0), (-.47, .98, .03), .145), ((-.07, .36, 0), (-.13, 1.14, .03), .15), ((.14, .36, 0), (.2, 1.1, .03), .146), ((.35, .28, 0), (.53, .88, .03), .13)]: d = smin(d, cap(p, a, b, r+.014, r), .06)
    return smin(d, chain(p, [(-.3, -.2, .04), (-.62, .08, .1), (-.84, .36, .1)], .18, .142), .09)
def good(p):
    d = smin(rbox(p, (.02, .0, 0), (.3, .32, .08), .18), cap(p, (0, -.1, 0), (0, -.75, 0), .29, .25), .16)
    for y, r in [(.27, .155), (.03, .158), (-.2, .15), (-.4, .132)]: d = np.minimum(d, smin(d, chain(p, [(.34, y, .06), (.3, y, .34), (-.1, y, .4)], r, r*.95), .035))
    return smin(d, chain(p, [(-.3, .12, .1), (-.38, .6, .1), (-.3, 1.12, .06)], .2, .155), .07)
def draw(pose, dx=0.0):
    w, h = W*SS, H*SS; u = 2.74/h
    x = (np.arange(w)-w/2+.5)*u-dx; y = -(np.arange(h)-h/2+.5)*u+.08; X, Y = np.meshgrid(x, y); t = np.full(X.shape, 1.2)
    f = lambda q: np.minimum(pose(q), np.minimum(*sleeve(q)))
    on = np.ones(X.shape, bool)
    for _ in range(46):
        q = np.stack([X, Y, t], -1); d = np.full(X.shape, 0.0); d[on] = f(q[on]); t = t-np.where(on, d*.9, 0); on &= (d > .002) & (t > -1.2)
    hit = t > -1.15; q = np.stack([X, Y, t], -1)[hit]; e = .006
    n = np.stack([f(q+np.array(v)*e)-f(q-np.array(v)*e) for v in [(1, 0, 0), (0, 1, 0), (0, 0, 1)]], -1); n /= np.linalg.norm(n, axis=1, keepdims=True)
    L = np.array([-.45, .72, .62]); L /= np.linalg.norm(L); dif = np.clip(n@L, 0, 1); up = .5+.5*n[:, 1]
    occ = np.clip(sum((f(q+n*s)/s) for s in (.05, .12, .24))/3, 0, 1)
    s1, s2 = sleeve(q); gl = pose(q); m = np.argmin(np.stack([gl, s1, s2]), 0)
    base = np.array([[1.0, .965, .9], [.80, .27, .16], [.95, .72, .25]])[m]
    k = (.60+.24*up+.42*dif)*(.5+.5*occ); cold = np.array([.80, .74, .86]); col = base*(k[:, None]*(1-.0)+0)*(cold+(1-cold)*np.clip(k, 0, 1)[:, None])
    spec = np.clip(n@((L+np.array([0, 0, 1]))/np.linalg.norm(L+np.array([0, 0, 1]))), 0, 1)**28; col += spec[:, None]*.16
    im = np.zeros((h, w, 4)); im[hit, :3] = np.clip(col, 0, 1); im[hit, 3] = 1
    pad = Image.fromarray((im[..., 3]*255).astype("uint8")); rim = np.asarray(pad.filter(ImageFilter.MaxFilter(13)).filter(ImageFilter.GaussianBlur(1.5)), float)/255
    drop = np.roll(rim, 9, 0); drop[:9] = 0
    sh = np.asarray(Image.fromarray((drop*255).astype("uint8")).filter(ImageFilter.GaussianBlur(9)), float)/255*.34
    a = im[..., 3:4]; ink = np.array([.24, .14, .09]); c = im[..., :3]*a+ink*(1-a); ra = np.maximum(rim, im[..., 3]); fa = ra+sh*(1-ra); z = np.where(fa > 0, ra/np.maximum(fa, 1e-6), 0)[..., None]
    return Image.fromarray((np.clip(np.dstack([c*z+.08*(1-z), fa]), 0, 1)*255).astype("uint8"), "RGBA").resize((W, H), Image.LANCZOS)
pics = {k: draw(v, .13 if k == 'wave' else (.04 if k == 'point' else 0)) for k, v in {"point": point, "wave": wave, "good": good}.items()}
for k, v in pics.items(): v.save(f"{R}/hand_{k}.png", optimize=True)
if len(sys.argv) > 1:
    s = Image.new("RGBA", (W*3, H), "#8fb860"); [s.alpha_composite(v, (W*i, 0)) for i, v in enumerate(pics.values())]; s.convert("RGB").save(sys.argv[1])
