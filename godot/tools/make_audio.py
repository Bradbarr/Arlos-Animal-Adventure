"""Renders every sound, music loop and ambience for the game into assets/audio.
Soft, warm and calm on purpose: no harsh square waves, gentle attacks, a little reverb.
Run:  python3 tools/make_audio.py
"""
import os, subprocess
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
from scipy.io import wavfile

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio')
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)

def t_(d): return np.arange(int(d * SR)) / SR
def lp(x, f, o=2): return sosfilt(butter(o, f, 'low', fs=SR, output='sos'), x)
def hp(x, f, o=2): return sosfilt(butter(o, f, 'high', fs=SR, output='sos'), x)
def bp(x, a, b, o=2): return sosfilt(butter(o, [a, b], 'band', fs=SR, output='sos'), x)
def note(n): return 440.0 * 2 ** ((n - 69) / 12)   # MIDI number -> Hz

def env(n, a=0.005, r=0.05):
    e = np.ones(n); A = max(1, int(a * SR)); R = max(1, int(r * SR))
    e[:A] = np.linspace(0, 1, A) ** 2
    if R < n: e[-R:] *= np.linspace(1, 0, R) ** 2
    return e

def kalimba(f, d=1.6, v=1.0):
    t = t_(d)
    x = (np.sin(2 * np.pi * f * t) * np.exp(-t / 0.75)
         + 0.22 * np.sin(2 * np.pi * f * 2.0 * t) * np.exp(-t / 0.25)
         + 0.06 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t / 0.05))
    return x * env(len(t), 0.003, 0.2) * v

def bell(f, d=2.2, v=1.0):
    t = t_(d)
    x = (np.sin(2 * np.pi * f * t) * np.exp(-t / 1.1)
         + 0.35 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t / 0.45)
         + 0.12 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t / 0.18))
    return x * env(len(t), 0.004, 0.3) * v

def pad(freqs, d, v=1.0, cut=1400):
    t = t_(d); x = np.zeros(len(t))
    for f in freqs:
        for det in (-0.12, 0.0, 0.13):
            ph = rng.random()
            x += 2 * (((f * (1 + det / 100)) * t + ph) % 1.0) - 1   # soft saw, filtered below
    x = lp(x / (3 * len(freqs)), cut, 2)
    x *= 1 + 0.06 * np.sin(2 * np.pi * 0.2 * t)
    return x * env(len(t), min(1.6, d * 0.35), min(2.0, d * 0.4)) * v

def noise(d): return rng.standard_normal(int(d * SR))

def mix(*parts):
    n = max(len(p[1]) + int(p[0] * SR) for p in parts)
    out = np.zeros(n)
    for off, x in parts:
        i = int(off * SR); out[i:i + len(x)] += x
    return out

_IR = {}
def reverb(x, wet=0.22, size=1.8):
    key = size
    if key not in _IR:
        t = t_(size)
        L = lp(rng.standard_normal(len(t)), 5000) * np.exp(-t / (size / 5))
        R = lp(rng.standard_normal(len(t)), 5000) * np.exp(-t / (size / 5))
        _IR[key] = (L / np.abs(L).sum() * 30, R / np.abs(R).sum() * 30)
    L, R = _IR[key]
    pad_ = np.concatenate([x, np.zeros(len(L))])
    wl = fftconvolve(pad_, L)[:len(pad_)]; wr = fftconvolve(pad_, R)[:len(pad_)]
    st = np.stack([pad_ + wet * wl, pad_ + wet * wr], 1)
    # trim silent tail
    a = np.abs(st).max(1); idx = np.nonzero(a > a.max() * 0.004)[0]
    return st[:idx[-1] + 1] if len(idx) else st

def norm(x, peak):
    m = np.abs(x).max()
    return x * (peak / m) if m > 0 else x

def save_wav(name, x, peak=0.5):
    if x.ndim == 1: x = np.stack([x, x], 1)
    x = norm(x, peak)
    wavfile.write(os.path.join(OUT, name + '.wav'), SR, (x * 32767).astype(np.int16))

def save_ogg(name, x, peak=0.6):
    if x.ndim == 1: x = np.stack([x, x], 1)
    x = norm(x, peak)
    tmp = os.path.join('/tmp', name + '.wav')
    wavfile.write(tmp, SR, (x * 32767).astype(np.int16))
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', tmp, '-c:a', 'libvorbis', '-q:a', '4',
                    os.path.join(OUT, name + '.ogg')], check=True)

def loop_fold(x, L):
    """Make a seamless loop of length L samples: fold the tail past L back onto the start."""
    out = x[:L].copy()
    tail = x[L:]
    k = 0
    while len(tail):
        n = min(len(tail), L); out[:n] += tail[:n]; tail = tail[n:]; k += 1
    return out

# ---------------------------------------------------------------- sound effects
def sfx():
    # jump: a soft breathy "fwip"
    t = t_(0.13); f = 330 + 260 * (t / t[-1]) ** 0.7
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.05) * 0.6
    x += bp(noise(0.13), 900, 3000) * np.exp(-t / 0.03) * 0.15
    save_wav('jump', reverb(x * env(len(t), 0.004, 0.04), 0.12), 0.32)
    # land: a gentle soft thud
    t = t_(0.12)
    x = lp(noise(0.12), 500) * np.exp(-t / 0.025) * 1.2 + np.sin(2 * np.pi * 85 * t) * np.exp(-t / 0.04) * 0.5
    save_wav('land', x * env(len(t), 0.002, 0.03), 0.32)
    # step: a whisper of grass
    t = t_(0.06)
    save_wav('step', bp(noise(0.06), 1800, 5000) * np.exp(-t / 0.015) * env(len(t), 0.003, 0.02), 0.14)
    # gem: two glassy kalimba notes
    x = mix((0, kalimba(note(88), 0.9)), (0.07, kalimba(note(95), 1.1, 0.8)))
    save_wav('gem', reverb(x, 0.3), 0.36)
    # rustle: searching through leaves
    t = t_(0.55)
    am = np.clip(np.sin(2 * np.pi * 9 * t) * 0.5 + 0.6, 0, 1) * np.sin(np.pi * t / t[-1])
    save_wav('rustle', reverb(bp(noise(0.55), 1200, 6000) * am, 0.15), 0.3)
    # pop: a soft wooden bloop
    t = t_(0.14); f = 420 + 380 * (t / t[-1])
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.04)
    save_wav('pop', reverb(x * env(len(t), 0.003, 0.03), 0.2), 0.34)
    # click: a tiny wood tick for menus
    t = t_(0.05)
    x = np.sin(2 * np.pi * 1300 * t) * np.exp(-t / 0.008) + 0.3 * bp(noise(0.05), 2000, 6000) * np.exp(-t / 0.004)
    save_wav('click', x, 0.22)
    # nope: a gentle "hmm-mm", two soft low notes going down
    x = mix((0, kalimba(note(67), 0.5, 0.8)), (0.16, kalimba(note(62), 0.8, 0.8)))
    save_wav('nope', reverb(lp(x, 1800), 0.25), 0.28)
    # right: a bright little three-note chime
    x = mix((0, kalimba(note(84), 1.0)), (0.09, kalimba(note(88), 1.0)), (0.18, kalimba(note(91), 1.4)))
    save_wav('right', reverb(x, 0.3), 0.4)
    # found: warm rising arpeggio with a soft pad underneath
    seq = [72, 76, 79, 84, 88]
    parts = [(i * 0.11, kalimba(note(n), 1.6, 0.9)) for i, n in enumerate(seq)]
    parts.append((0, pad([note(60), note(64), note(67)], 2.2, 0.35)))
    save_wav('found', reverb(mix(*parts), 0.35, 2.2), 0.42)
    # safe: the calm, soothing end-of-level sound. Slow, soft, low.
    seq = [72, 76, 79, 83, 86]
    parts = [(0.25 + i * 0.32, bell(note(n), 2.6, 0.55)) for i, n in enumerate(seq)]
    parts.append((0, pad([note(48), note(55), note(64), note(71)], 4.2, 0.6, 900)))
    save_wav('safe', reverb(mix(*parts), 0.45, 2.6), 0.34)
    # star: one soft bell (pitched up per star in the game)
    save_wav('star', reverb(bell(note(84), 1.6, 0.8), 0.35), 0.32)
    # cry: a small, sweet baby-animal "mew"
    def mew(d, f0, f1):
        t = t_(d); f = f0 + (f1 - f0) * np.sin(np.pi * t / d) + 12 * np.sin(2 * np.pi * 7 * t)
        ph = np.cumsum(f) / SR
        x = np.sin(2 * np.pi * ph) + 0.35 * np.sin(4 * np.pi * ph) + 0.12 * np.sin(6 * np.pi * ph)
        return lp(x, 2500) * env(len(t), 0.04, 0.08) * np.sin(np.pi * t / d) ** 0.5
    save_wav('cry', reverb(mix((0, mew(0.26, 620, 820)), (0.32, mew(0.34, 600, 760))), 0.3), 0.3)
    # sparkle: a few wind-chime glints
    pent = [84, 86, 88, 91, 93, 96]
    parts = [(i * 0.06 + rng.random() * 0.02, bell(note(pent[rng.integers(len(pent))]), 0.9, 0.5)) for i in range(4)]
    save_wav('sparkle', reverb(mix(*parts), 0.35), 0.3)
    # gate: a low wooden marimba pair and a chime
    x = mix((0, kalimba(note(55), 1.2)), (0.18, kalimba(note(62), 1.2)), (0.36, bell(note(79), 1.6, 0.5)))
    save_wav('gate', reverb(lp(x, 3000), 0.3), 0.3)
    # hint: a soft single bell with shimmer
    save_wav('hint', reverb(mix((0, bell(note(81), 1.4, 0.7)), (0.08, bell(note(88), 1.2, 0.4))), 0.35), 0.3)
    # whoosh: a quiet air swish for cards appearing
    t = t_(0.5); a = np.sin(np.pi * t / t[-1]) ** 2
    save_wav('whoosh', bp(noise(0.5), 400, 2400) * a, 0.16)


# ---------------------------------------------------------------- sanctuary sounds (kept apart so the other sounds never change)
def sfx2():
    # chop: a soft, woody tok
    t = t_(0.16)
    x = np.sin(2 * np.pi * np.cumsum(230 - 90 * (t / t[-1])) / SR) * np.exp(-t / 0.05) * 0.8
    x += lp(noise(0.16), 1400) * np.exp(-t / 0.02) * 0.9
    save_wav('chop', reverb(x * env(len(t), 0.002, 0.04), 0.1), 0.34)
    # dig: two quiet earthy scrunches
    t = t_(0.22)
    a = lp(noise(0.22), 2200) * np.exp(-t / 0.05) * env(len(t), 0.004, 0.05)
    b = np.zeros_like(a); k = int(0.09 * SR); b[k:] = a[:-k] * 0.7
    save_wav('dig', a + b, 0.3)
    # place: a gentle wooden tap with a tiny chime
    t = t_(0.2)
    x = np.sin(2 * np.pi * 440 * t) * np.exp(-t / 0.035) * 0.8 + lp(noise(0.2), 900) * np.exp(-t / 0.012) * 0.6
    x = mix((0, x), (0.03, kalimba(note(84), 0.7, 0.35)))
    save_wav('place', reverb(x, 0.2), 0.32)
    # splash: soft water, a swelling shush
    t = t_(0.5)
    x = bp(noise(0.5), 500, 3200) * np.sin(np.pi * np.clip(t / 0.5, 0, 1)) ** 1.5 * np.exp(-t / 0.3)
    x += bp(noise(0.5), 2500, 6000) * np.exp(-t / 0.05) * 0.25
    save_wav('splash', reverb(x, 0.15), 0.3)
    # grow: three rising soft chimes
    x = mix((0, kalimba(note(79), 1.4, 0.8)), (0.14, kalimba(note(84), 1.4, 0.8)), (0.28, kalimba(note(88), 1.8, 0.9)))
    save_wav('grow', reverb(x, 0.35), 0.34)

# ---------------------------------------------------------------- music
def music(name, chords, seed, bpm=68, bars=16):
    r = np.random.default_rng(seed)
    beat = 60 / bpm; bar = beat * 4; L = int(bars * bar * SR)
    out = np.zeros(L + 6 * SR)
    def put(off, x):
        i = int(off * SR); out[i:i + len(x)] += x[:len(out) - i]
    for b in range(bars):
        root, tones = chords[(b // 2) % len(chords)]
        if b % 2 == 0:
            put(b * bar, pad([note(n) for n in tones], bar * 2 + 1.2, 0.5, 1100))
            put(b * bar, np.sin(2 * np.pi * note(root - 12) * t_(3.0)) * np.exp(-t_(3.0) / 1.2) * env(int(3.0 * SR), 0.02, 0.3) * 0.45)
        # sparse melody on a pentatonic scale, mostly chord tones
        scale = [72, 74, 76, 79, 81, 84]
        for s in range(8):
            if r.random() < (0.55 if s % 2 == 0 else 0.22):
                n = scale[r.integers(len(scale))]
                if r.random() < 0.5: n = min(tones, key=lambda q: abs((q + 12) - n)) + 12
                put(b * bar + s * beat / 2 + r.random() * 0.012, kalimba(note(n), 2.0, 0.42 + r.random() * 0.15))
    x = reverb(out, 0.4, 2.8)
    st = np.stack([loop_fold(x[:, 0], L), loop_fold(x[:, 1], L)], 1)
    save_ogg(name, st, 0.55)

# ---------------------------------------------------------------- ambience
def ambience():
    D = 24.0; L = int(D * SR)
    def pink(d):
        w = rng.standard_normal(int(d * SR)); return lp(w, 900, 1) + 0.3 * lp(w, 3000, 1)
    def chirp(f0, f1, d):
        t = t_(d); f = np.linspace(f0, f1, len(t)) + 120 * np.sin(2 * np.pi * 30 * t)
        return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / d) ** 2
    def bird():
        base = rng.uniform(2400, 3800); n = rng.integers(2, 5)
        return mix(*[(i * rng.uniform(0.09, 0.15), chirp(base * rng.uniform(0.9, 1.15), base * rng.uniform(1.05, 1.35), rng.uniform(0.05, 0.1))) for i in range(n)])
    def scatter(x, make, count, vol):
        for _ in range(count):
            s = make() * vol * rng.uniform(0.5, 1.0); i = rng.integers(0, len(x) - len(s))
            x[i:i + len(s)] += s
    breeze = lambda v: lp(pink(D + 2), 700) * v * (1 + 0.4 * np.sin(2 * np.pi * t_(D + 2) / (D / 2)))
    # jungle: leaves, insects and birds
    x = breeze(0.5)
    x += bp(rng.standard_normal(len(x)), 5200, 6400) * 0.05 * (1 + np.sin(2 * np.pi * 11 * t_(D + 2)))
    scatter(x, bird, 16, 0.25)
    scatter(x, lambda: lp(chirp(500, 420, 0.4), 900), 3, 0.25)
    save_ogg('amb_jungle', loop_fold(x, L), 0.35)
    # quiet: soft breeze and the odd songbird
    x = breeze(0.6); scatter(x, bird, 5, 0.2)
    save_ogg('amb_quiet', loop_fold(x, L), 0.3)
    # wind: cold airy wind with slow swells
    t = t_(D + 2)
    x = bp(rng.standard_normal(len(t)), 250, 1100) * (0.6 + 0.4 * np.sin(2 * np.pi * t / 8.0) * np.sin(2 * np.pi * t / 6.0))
    save_ogg('amb_wind', loop_fold(x, L), 0.3)
    # sea: slow waves on sand
    w = np.clip(np.sin(2 * np.pi * t / 6.0), 0, 1) ** 1.5
    x = lp(rng.standard_normal(len(t)), 900) * (0.25 + w) + bp(rng.standard_normal(len(t)), 2500, 7000) * 0.15 * np.roll(w, int(0.7 * SR))
    scatter(x, bird, 3, 0.12)
    save_ogg('amb_sea', loop_fold(x, L), 0.32)
    # night: crickets and a soft breeze
    x = breeze(0.35)
    cr = np.sin(2 * np.pi * 4300 * t) * (np.sin(2 * np.pi * 28 * t) > 0.3) * (np.sin(2 * np.pi * 0.9 * t) > 0)
    x += lp(cr, 6000) * 0.08
    save_ogg('amb_night', loop_fold(x, L), 0.3)
    # fire: low rumble and gentle crackle
    x = lp(rng.standard_normal(len(t)), 160) * 2.0
    scatter(x, lambda: bp(noise(0.02), 1500, 6000) * np.exp(-t_(0.02) / 0.004), 80, 0.5)
    save_ogg('amb_fire', loop_fold(x, L), 0.3)

if __name__ == '__main__':
    sfx()
    music('music_level', [(60, [60, 64, 67, 71]), (57, [57, 60, 64, 67]), (53, [53, 57, 60, 64]), (55, [55, 59, 62, 69])], 11)
    music('music_title', [(53, [53, 57, 60, 64]), (60, [52, 55, 60, 67]), (50, [50, 53, 57, 60]), (55, [55, 59, 62, 67])], 23, 64)
    ambience()
    sfx2()
    music('music_sanct', [(60, [60, 64, 67, 72]), (57, [57, 60, 64, 69]), (53, [53, 57, 60, 65]), (55, [55, 59, 62, 67])], 31, 58)
    print(sorted(os.listdir(OUT)))
