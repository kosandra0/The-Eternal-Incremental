"""Synthesises every sound of the game from scratch with numpy. No samples are used.
Run: python tools/audio/synth.py [sfx|music|packs|all]   (needs ffmpeg for OGG)"""
import os, sys, subprocess, wave
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio")
rng = np.random.default_rng(7)


def t(d): return np.arange(int(SR * d)) / SR
def env(n, a=0.005, d=0.2, curve=4.0):
    x = np.arange(n) / SR
    e = np.exp(-x * curve / max(d, 1e-3))
    k = max(1, int(a * SR))
    e[:k] *= np.linspace(0, 1, k)
    r = min(n, int(0.006 * SR))
    e[-r:] *= np.linspace(1, 0, r)
    return e
def sine(f, x, ph=0.0): return np.sin(2 * np.pi * f * x + ph)
def sweep(f0, f1, d, k=1.0):
    x = t(d); f = f0 * (f1 / f0) ** ((x / d) ** k)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)
def lp(x, fc):
    """Gentle low-pass in the frequency domain."""
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X / (1 + (f / fc) ** 4), len(x))
def bp(x, lo, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR) + 1e-6
    return np.fft.irfft(X / ((1 + (f / hi) ** 4) * (1 + (lo / f) ** 4)), len(x))
def noise(d): return rng.standard_normal(int(SR * d))
def mix(*parts):
    n = max(int(o * SR) + len(s) for o, s in parts); y = np.zeros(n)
    for o, s in parts:
        i = int(o * SR); y[i:i + len(s)] += s
    return y
def bell(f, d=1.0, bright=1.0):
    x = t(d)
    return sum(a * sine(f * m, x) * env(len(x), 0.002, d * k) for m, a, k in
               [(1, 1, 1), (2.0, .5 * bright, .7), (2.76, .28 * bright, .45), (5.4, .12 * bright, .22)])
def pluck(f, d=0.8, bright=0.5):
    """Karplus-Strong string, vectorised one period at a time."""
    p = max(2, int(SR / f)); n = int(SR * d); buf = lp(rng.uniform(-1, 1, p), 2200 + 5200 * bright)
    buf -= buf.mean(); out = np.empty(n + p); i = 0; dec = 0.996 ** (220 / f)
    while i < n:
        out[i:i + p] = buf; i += p
        buf = dec * (0.5 * buf + 0.5 * np.roll(buf, 1))
    y = out[:n]; y[-400:] *= np.linspace(1, 0, 400)
    return y / (np.abs(y).max() + 1e-9)
def reverb(x, d=1.4, wet=0.22):
    h = noise(d) * np.exp(-t(d) * 4.5 / d); h = lp(h, 3800); h /= np.sqrt((h ** 2).sum())
    n = len(x) + len(h); N = 1 << (n - 1).bit_length()
    y = np.fft.irfft(np.fft.rfft(x, N) * np.fft.rfft(h, N), N)[:n]
    out = y * wet; out[:len(x)] += x
    return out
def norm(x, peak=0.8): return x / (np.abs(x).max() + 1e-9) * peak


def save(path, x, q=4):
    path = os.path.join(OUT, path); os.makedirs(os.path.dirname(path), exist_ok=True)
    x = np.atleast_2d(x); x = x if x.shape[0] <= 2 else x.T
    pcm = (np.clip(x, -1, 1).T * 32767).astype("<i2")
    with wave.open(path + ".wav", "wb") as w:
        w.setnchannels(x.shape[0]); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path + ".wav", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", str(q), path + ".ogg"], check=True)
    os.remove(path + ".wav")


def sfx():
    S = {}
    # interface: soft wood and paper
    S["click"] = mix((0, sine(620, t(.06)) * env(int(.06 * SR), .001, .03)), (0, bp(noise(.04), 900, 3500) * env(int(.04 * SR), .001, .012) * .5))
    S["hover"] = sine(900, t(.03)) * env(int(.03 * SR), .002, .015) * .4
    S["open"] = bp(noise(.22), 500, 3200) * env(int(.22 * SR), .05, .12) * .5
    S["close"] = bp(noise(.16), 350, 2000) * env(int(.16 * SR), .02, .08) * .5
    S["deny"] = mix((0, sine(196, t(.12)) * env(int(.12 * SR), .003, .08)), (.08, sine(165, t(.16)) * env(int(.16 * SR), .003, .1)))
    S["buy"] = mix((0, bell(880, .25)), (.05, bell(1318, .35)), (0, bp(noise(.05), 2000, 7000) * env(int(.05 * SR), .001, .02) * .3))
    S["level"] = mix((0, pluck(523, .4)), (.06, pluck(659, .4)), (.12, pluck(784, .6)))
    S["recruit"] = reverb(mix(*[(i * .09, pluck(f, .9)) for i, f in enumerate([392, 494, 587, 784])]), .9)
    S["evolve"] = reverb(mix(*[(i * .08, bell(f, 1.2) * .7) for i, f in enumerate([392, 523, 659, 784, 1047])], (0, sweep(200, 900, .5) * env(int(.5 * SR), .1, .4) * .3)), 1.2)
    S["unlock"] = reverb(mix((0, bell(659, .9)), (.12, bell(988, 1.2))), 1.0)
    S["achievement"] = reverb(mix((0, bell(523, .8)), (.1, bell(659, .8)), (.2, bell(784, .8)), (.32, bell(1047, 1.4))), 1.2)
    S["claim"] = mix(*[(i * .045, bell(1200 + 180 * i, .22) * .7) for i in range(5)])
    # battle
    S["pop"] = mix((0, sweep(420, 140, .11) * env(int(.11 * SR), .002, .06)), (0, bp(noise(.09), 500, 2600) * env(int(.09 * SR), .001, .03) * .6))
    S["hit_soft"] = mix((0, sweep(230, 110, .09) * env(int(.09 * SR), .001, .04)), (0, bp(noise(.06), 700, 3000) * env(int(.06 * SR), .001, .02) * .8))
    S["impact"] = mix((0, sweep(120, 42, .5) * env(int(.5 * SR), .002, .25)), (0, lp(noise(.4), 900) * env(int(.4 * SR), .002, .12) * 1.6))
    S["gate_hit"] = mix((0, sweep(170, 80, .22) * env(int(.22 * SR), .001, .1)), (0, bp(noise(.14), 300, 1400) * env(int(.14 * SR), .001, .05)))
    S["shot_arrow"] = bp(noise(.13), 1400, 5200) * env(int(.13 * SR), .012, .05)
    S["shot_heavy"] = mix((0, sweep(190, 60, .25) * env(int(.25 * SR), .001, .1)), (0, lp(noise(.2), 1800) * env(int(.2 * SR), .001, .06)))
    S["shot_magic"] = mix((0, sweep(700, 1250, .2) * env(int(.2 * SR), .01, .1)), (.02, sweep(1050, 1900, .16) * env(int(.16 * SR), .01, .07) * .5))
    S["shot_fire"] = bp(noise(.26), 250, 1900) * env(int(.26 * SR), .03, .12)
    S["shot_ice"] = mix((0, bell(1760, .22, .6)), (.02, bell(2350, .18, .5) * .6))
    S["shot_leaf"] = mix((0, bp(noise(.12), 900, 3000) * env(int(.12 * SR), .02, .05)), (0, pluck(660, .2) * .5))
    S["shot_note"] = pluck(784, .4, .8)
    S["zap"] = np.sign(sine(90, t(.14))) * bp(noise(.14), 1500, 7000) * env(int(.14 * SR), .001, .05)
    S["ability"] = reverb(mix((0, bell(740, .5) * .7), (.05, sweep(500, 1100, .25) * env(int(.25 * SR), .03, .12) * .5)), .5)
    S["heal"] = reverb(mix((0, pluck(659, .5)), (.07, pluck(880, .6))), .7)
    S["star"] = reverb(mix((0, sweep(1800, 260, .55, .7) * env(int(.55 * SR), .05, .6) * .5), (.5, sweep(130, 38, .7) * env(int(.7 * SR), .002, .3)), (.5, lp(noise(.5), 1300) * env(int(.5 * SR), .002, .15) * 1.5), (.5, bell(880, 1.0) * .3)), 1.0)
    S["rally"] = reverb(mix(*[(o, (sine(f, t(d)) + .5 * sine(2 * f, t(d)) + .3 * sine(3 * f, t(d))) * env(int(d * SR), .04, d * 1.6)) for o, f, d in [(0, 294, .25), (.2, 392, .25), (.4, 587, .6)]]), .9)
    S["fighter_down"] = mix((0, sweep(330, 130, .4) * env(int(.4 * SR), .01, .25)), (.1, pluck(147, .5)))
    S["mark"] = mix((0, bell(1047, .16)), (.06, bell(1397, .22)))
    S["tell"] = mix((0, sine(220, t(.35)) * env(int(.35 * SR), .08, .4)), (0, sine(233, t(.35)) * env(int(.35 * SR), .08, .4) * .7))
    S["boss_in"] = reverb(mix((0, bell(98, 2.2, 1.4)), (0, sweep(70, 40, 1.0) * env(int(1.0 * SR), .02, .8)), (.5, bell(147, 1.8) * .5)), 1.8, .3)
    S["phase"] = reverb(mix((0, bell(233, 1.0)), (.15, bell(311, 1.1))), 1.2, .3)
    S["boss_down"] = reverb(mix((0, sweep(150, 36, .9) * env(int(.9 * SR), .002, .5)), (0, lp(noise(.7), 1000) * env(int(.7 * SR), .002, .25)), *[(.25 + i * .1, bell(f, 1.3) * .6) for i, f in enumerate([523, 659, 784, 1047])]), 1.4)
    S["wave_clear"] = reverb(mix((0, pluck(523, .6)), (.1, pluck(784, .8))), .8)
    S["wave_fail"] = reverb(mix((0, pluck(330, .7)), (.16, pluck(277, .7)), (.32, pluck(220, 1.0))), 1.0)
    S["rebirth"] = reverb(mix(*[(i * .13, bell(f, 2.0) * .6) for i, f in enumerate([262, 330, 392, 523, 659, 784, 1047])], (0, sweep(130, 1050, 1.3) * env(int(1.3 * SR), .5, 2) * .2)), 2.2, .35)
    for k, v in S.items(): save("sfx/" + k, norm(v, .7))
    print("sfx", len(S))


NOTE = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}
def hz(n): return 440 * 2 ** ((n - 69) / 12)
def chord(name, octv=4):
    root = NOTE[name.rstrip("m7M")]; third = 3 if "m" in name else 4
    c = [root, root + third, root + 7]
    if name.endswith("7"): c.append(root + 10)
    if name.endswith("M"): c.append(root + 11)
    return [12 * (octv + 1) + x for x in c]


def pad(freqs, d):
    x = t(d); y = np.zeros(len(x))
    for f in freqs:
        for det in (-.0025, 0, .0025):
            y += sine(f * (1 + det), x, rng.uniform(0, 6)) + .25 * sine(2 * f * (1 + det), x, rng.uniform(0, 6))
    a = int(min(.9, d / 3) * SR); e = np.ones(len(x)); e[:a] = np.linspace(0, 1, a) ** 1.5; e[-a:] = np.linspace(1, 0, a) ** 1.5
    return y * e * (1 + .06 * sine(4.6, x))
def flute(f, d):
    x = t(d); vib = 1 + .004 * sine(5.1, x) * np.minimum(1, x / .35)
    ph = 2 * np.pi * np.cumsum(f * vib) / SR
    y = np.sin(ph) + .22 * np.sin(2 * ph) + .08 * np.sin(3 * ph) + bp(noise(d), f * .9, f * 3) * .05
    a = int(.05 * SR); r = int(min(.16, d / 3) * SR); e = np.ones(len(x)); e[:a] = np.linspace(0, 1, a); e[-r:] = np.linspace(1, 0, r)
    return y * e


def song(name, bpm, prog, scale, seed, bars, style):
    """A looping piece: pads, plucked arpeggio, bass, light percussion and a phrase-based melody. The tail wraps to the start."""
    global rng
    rng = np.random.default_rng(seed); beat = 60 / bpm; bar = 4 * beat; total = bars * bar; n = int(total * SR)
    L = np.zeros(n); R = np.zeros(n)
    def add(at, s, g=1.0, pan=0.0):
        i = np.arange(int(at * SR), int(at * SR) + len(s)) % n
        np.add.at(L, i, s * g * (1 - max(0, pan))); np.add.at(R, i, s * g * (1 + min(0, pan)))
    motif = []; deg = 4
    for b in range(4):                       # a four-bar theme, answered and varied later
        for (o, d) in [[(0, 1.5), (1.5, .5), (2, 2)], [(0, 1), (1, 1), (2, 1), (3, 1)], [(0, 1.5), (1.5, 1.5), (3, 1)], [(0, 3)]][b]:
            deg = int(np.clip(deg + rng.choice([-2, -1, -1, 1, 1, 2]), 0, 9)); motif.append((b * 4 + o, d, deg))
    for b in range(bars):
        c = prog[b % len(prog)]; notes = chord(c, 4); at = b * bar; part = b / bars
        add(at, pad([hz(x - 12) for x in notes], bar + .9), .030)
        add(at, sine(hz(notes[0] - 24), t(bar * .9)) * env(int(bar * .9 * SR), .02, bar), .20)
        if style == "boss": 
            for q in range(8): add(at + q * beat / 2, pluck(hz(notes[0] - 24 + (12 if q % 4 == 3 else 0)), .45, .3), .20)
        arp = notes + [notes[0] + 12, notes[1] + 12]; order = [0, 2, 3, 1, 4, 2, 3, 1]
        if style != "calm" or b % 8 >= 2:
            for q in range(8):
                if rng.random() < (.92 if style != "calm" else .62):
                    add(at + q * beat / 2 + rng.uniform(0, .012), pluck(hz(arp[order[q] % len(arp)]), 1.1, .45), .105 * rng.uniform(.75, 1), .5 * np.sin(q * 1.3))
        if style != "calm":
            for q in range(4):
                if style == "boss" or q in (0, 2): add(at + q * beat, sweep(110, 48, .22) * env(int(.22 * SR), .001, .09), .28 if q % 2 == 0 else .18)
                add(at + (q + .5) * beat, bp(noise(.05), 4000, 9000) * env(int(.05 * SR), .001, .02), .022, .3)
                if style == "boss" and q % 2: add(at + q * beat, bp(noise(.14), 500, 3000) * env(int(.14 * SR), .001, .05), .06, -.2)
        sect = (b // 4) % 4
        if sect in (1, 2, 3) and b % 4 == 0 and not (style == "calm" and sect == 2):
            for (o, d, dg) in motif:
                dg2 = dg + (0 if sect == 1 else rng.choice([0, 0, 1, -1])); m = 72 + scale[dg2 % len(scale)] + 12 * (dg2 // len(scale)) + (NOTE[prog[0].rstrip("m7M")] - (12 if NOTE[prog[0].rstrip("m7M")] > 5 else 0)) - (0 if style != "boss" else 12)
                s = flute(hz(m), d * beat * .96) if sect != 3 else bell(hz(m), min(2.0, d * beat * 1.4)) * .8
                add(at + o * beat, s, .060 if style != "boss" else .075, .15 if sect != 3 else -.3)
    out = []
    for ch in (L, R):
        h = noise(2.2) * np.exp(-t(2.2) * 2.4); h = lp(h, 3200); h /= np.sqrt((h ** 2).sum()); H = np.zeros(n); H[:len(h)] = h
        out.append(ch + .26 * np.fft.irfft(np.fft.rfft(ch) * np.fft.rfft(H), n))     # circular, so the loop is seamless
    y = np.array(out); y = np.tanh(y / np.abs(y).max() * 1.15) * .72
    save("music/" + name, y, 4); print(name, round(total, 1), "s")


def ambience():
    global rng
    def loop(name, f, d=24):
        x = f(d + 2); k = 2 * SR; y = x[:, :d * SR].copy(); w = np.linspace(0, 1, k); y[:, :k] = y[:, :k] * w + x[:, d * SR:d * SR + k] * (1 - w)
        save("ambience/" + name, norm(y, .5), 2)
    def wind(d, lo, hi, depth=.5):
        o = []
        for c in range(2):
            x = t(d); o.append(bp(noise(d), lo, hi) * (1 - depth + depth * (.5 + .5 * sine(.11, x, c) * sine(.047, x, 2 + c))))
        y = np.array(o); return y / np.abs(y).max()
    def chirps(d, n, lo, hi):
        y = np.zeros((2, int(SR * d)))
        for _ in range(n):
            at = rng.uniform(0, d - 1); f = rng.uniform(lo, hi); p = rng.uniform(.2, .8)
            for j in range(rng.integers(2, 6)):
                s = sweep(f, f * rng.uniform(1.1, 1.5), .07) * env(int(.07 * SR), .01, .06); i = int((at + j * .11) * SR); y[0, i:i + len(s)] += s * p; y[1, i:i + len(s)] += s * (1 - p)
        return y
    def drops(d, n, fs):
        y = np.zeros((2, int(SR * d)))
        for _ in range(n):
            s = bell(rng.choice(fs), 1.6, .4); i = int(rng.uniform(0, d - 1.7) * SR); p = rng.uniform(.2, .8); y[0, i:i + len(s)] += s * p; y[1, i:i + len(s)] += s * (1 - p)
        return y
    rng = np.random.default_rng(21)
    loop("meadow", lambda d: wind(d, 200, 1100) * .35 + chirps(d, 22, 2200, 3600) * .22)
    loop("wood", lambda d: wind(d, 150, 800) * .45 + chirps(d, 9, 1200, 2100) * .2)
    loop("coast", lambda d: wind(d, 120, 1500, .85) * .8 + chirps(d, 5, 1500, 2200) * .12)
    loop("highlands", lambda d: wind(d, 300, 900, .8) * .7 + drops(d, 7, [1568, 1760, 2093]) * .06)
    loop("emberfen", lambda d: wind(d, 60, 420, .4) * .7 + (np.abs(bp(noise(d), 1500, 6000)) > 2.6) * .25)
    loop("mystic", lambda d: wind(d, 200, 700, .6) * .35 + drops(d, 16, [523, 659, 784, 988, 1175]) * .14)
    print("ambience")


if __name__ == "__main__":
    w = sys.argv[1] if len(sys.argv) > 1 else "all"
    if w in ("sfx", "all"): sfx()
    if w in ("music", "all"):
        song("meadow", 92, ["C", "G", "Am", "F", "C", "Em", "F", "G"], [0, 2, 4, 7, 9], 11, 32, "field")
        song("deep", 84, ["Am", "F", "C", "G", "Dm", "Am", "F", "Em"], [0, 3, 5, 7, 10], 29, 32, "field")
        song("boss", 124, ["Dm", "Dm", "A#", "C", "Dm", "Gm", "A#", "A"], [0, 2, 3, 5, 7, 8, 10], 43, 32, "boss")
        song("menu", 72, ["F", "C", "Dm", "A#", "F", "Am", "A#", "C"], [0, 2, 4, 7, 9], 5, 24, "calm")
        ambience()
    if w == "packs":		# python tools/audio/synth.py packs deep clockwork: the track of expansion packs
        import json
        root = os.path.join(os.path.dirname(__file__), "..", "..", "packs")
        for p in sys.argv[2:]:
            d = json.load(open(os.path.join(root, p, "pack.json"), encoding="utf-8"))["track"]
            song("../../../packs/%s/audio/music" % p, d["bpm"], d["prog"], d["scale"], d["seed"], 32 if d["bpm"] > 80 else 24, d["style"])
