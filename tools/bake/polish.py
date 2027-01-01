"""Finishes rendered icons: richer colour, light from above, a bright upper edge, a dark outline and a soft shadow.
python tools/bake/polish.py   (after portraits.tscn --part=icons; reads and removes assets/icons/_raw)"""
import os, glob
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "icons"); N = 144
def a_of(im): return np.asarray(im.split()[3], float) / 255
def grow(a, r): return np.asarray(Image.fromarray((a*255).astype("uint8")).resize((N*3, N*3), Image.LANCZOS).filter(ImageFilter.MaxFilter(r)).filter(ImageFilter.GaussianBlur(1.6)).resize((N, N), Image.LANCZOS), float)/255
def shift(a, dx, dy): return np.roll(np.roll(a, dy, 0), dx, 1)
def polish(im, span=None):
    a = a_of(im); rgb = ImageEnhance.Contrast(ImageEnhance.Color(im.convert("RGB")).enhance(1.28)).enhance(1.06); c = np.asarray(rgb, float)/255
    ys = np.where(a.max(1) > .1)[0]; y0, y1 = span or (ys[0], ys[-1]); t = np.clip((np.arange(N)-y0)/max(1, y1-y0), 0, 1)[:, None, None]
    c = c*(1.1-.2*t) + .05*(1-t)
    soft = lambda x: np.asarray(Image.fromarray((np.clip(x, 0, 1)*255).astype("uint8")).filter(ImageFilter.GaussianBlur(1.3)), float)/255
    hi = soft(np.clip(a-shift(a, 3, 4), 0, 1))*a; lo = soft(np.clip(a-shift(a, -3, -4), 0, 1))*a
    c = c + (1-c)*hi[..., None]*.55; c = c*(1-.34*lo[..., None])
    rim = np.clip(grow(a, 17), 0, 1); ink = np.array([62, 36, 22])/255.
    out_a = np.maximum(a, rim); col = (c*a[..., None] + ink*(1-a)[..., None])
    sh = np.asarray(Image.fromarray((shift(out_a, 0, 4)*255).astype("uint8")).filter(ImageFilter.GaussianBlur(3)), float)/255*.34
    fa = out_a + sh*(1-out_a); m = np.where(fa > 0, out_a/np.maximum(fa, 1e-6), 0)[..., None]
    col = col*m + np.array([30, 18, 10])/255.*(1-m)
    return Image.fromarray((np.clip(np.dstack([col, fa]), 0, 1)*255).round().astype("uint8"), "RGBA")
if __name__ == "__main__":
    n = 0
    films = sorted({os.path.basename(p)[5:-7] for p in glob.glob(R + "/_raw/live_*.png")}); os.makedirs(R + "/live", exist_ok=True)
    for f in films:	  # 24 pictures of 96 pixels, six in a row
        ps = sorted(glob.glob(R + "/_raw/live_" + f + "_??.png")); ims = [Image.open(p).convert("RGBA") for p in ps]; ys = np.where(a_of(ims[0]).max(1) > .1)[0]
        sh = Image.new("RGBA", (6*96, 4*96))
        for k, im in enumerate(ims): sh.paste(polish(im, (ys[0], ys[-1])).resize((96, 96), Image.LANCZOS), (k % 6*96, k//6*96))
        sh.save(R + "/live/" + f + ".png", optimize=True); [os.remove(p) for p in ps]; n += 1
    for p in glob.glob(R + "/_raw/*.png"):
        polish(Image.open(p).convert("RGBA")).save(os.path.join(R, os.path.basename(p)), optimize=True); os.remove(p); n += 1
    if os.path.isdir(R + "/_raw") and not os.listdir(R + "/_raw"): os.rmdir(R + "/_raw")
    print("finished", n)
