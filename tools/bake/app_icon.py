"""The icon of the program, made from the logo with the three fighters and the great tree.
Usage: python tools/bake/app_icon.py <logo.png> [preview.png]
Small sizes show the picture without the name board: letters cannot be read there."""
import os, struct, sys, io
import numpy as np
from PIL import Image, ImageFilter
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "icons")


def clean(im):
    """Thin, half transparent specks with wrong colours surround the picture: keep the solid shape and give its rim the colour beside it."""
    a = np.asarray(im.convert("RGBA")).astype(np.float32)
    solid = Image.fromarray(((a[..., 3] > 200) * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(5)).filter(ImageFilter.MaxFilter(5))
    m = np.asarray(solid) > 127
    def box(x):
        p = np.pad(x, 3, mode="edge"); return sum(np.roll(np.roll(p, i, 0), j, 1) for i in range(-3, 4) for j in range(-3, 4))[3:-3, 3:-3] / 49.0
    w = m.astype(np.float32); ww = np.maximum(box(w), 1e-4)
    fill = np.stack([box(a[..., k] * w) / ww for k in range(3)], -1)
    out = np.where(m[..., None], a[..., :3], fill)
    alpha = np.asarray(solid.filter(ImageFilter.GaussianBlur(1.0)))
    return Image.fromarray(np.dstack([np.clip(out, 0, 255), alpha]).astype(np.uint8), "RGBA")


def small(im, n):
    f = im.convert("RGBa").resize((n, n), Image.LANCZOS).convert("RGBA")
    return f.filter(ImageFilter.UnsharpMask(0.6, 70, 0)) if n <= 64 else f


def square(im):
    im = im.crop(im.getbbox()); n = max(im.size); s = Image.new("RGBA", (n, n), (0, 0, 0, 0)); s.paste(im, ((n - im.width) // 2, (n - im.height) // 2)); return s


def ico(path, pics):
    data = []
    for p in pics:
        b = io.BytesIO(); p.save(b, "PNG"); data.append(b.getvalue())
    off = 6 + 16 * len(pics); head = struct.pack("<HHH", 0, 1, len(pics))
    for p, d in zip(pics, data):
        head += struct.pack("<BBBBHHII", p.width % 256, p.height % 256, 0, 0, 1, 32, len(d), off); off += len(d)
    open(path, "wb").write(head + b"".join(data))


if __name__ == "__main__":
    logo = clean(Image.open(sys.argv[1]))
    full = square(logo); part = square(logo.crop((90, 0, 940, 640)))
    pics = [small(part if n < 40 else full, n) for n in (16, 20, 24, 32, 40, 48, 64, 96, 128, 256)]
    ico(os.path.join(R, "app_icon.ico"), pics)
    pics[-1].save(os.path.join(R, "app_icon.png"), optimize=True)
    if len(sys.argv) > 2:
        sh = Image.new("RGB", (900, 560), "#2b2f3a"); sh.paste("#e8e8e8", (0, 280, 900, 560))
        for y in (10, 290):
            x = 8
            for p in pics: sh.paste(p, (x, y), p); x += p.width + 10
            z = pics[3].resize((128, 128), Image.NEAREST); sh.paste(z, (760, y), z)
        sh.save(sys.argv[2])
