"""Left on Read sound effects and music, synthesised in code (CC0, ours).
Usage: python3 tools/make_audio.py audio"""
import numpy as np, wave, sys, os
SR = 22050
out = sys.argv[1] if len(sys.argv) > 1 else "audio"
rng = np.random.default_rng(23)

def save(name, x, peak=0.9):
    m = np.max(np.abs(x)) or 1
    x = x / m * peak
    with wave.open(os.path.join(out, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32000).astype(np.int16).tobytes())

def t(d): return np.arange(int(SR * d)) / SR
def env(n, a=0.005, decay=6):
    e = np.ones(n); na = max(1, int(SR * a)); e[:na] = np.linspace(0, 1, na)
    return e * np.exp(-np.linspace(0, 1, n) * decay)
def sine(f, d, decay=6, a=0.004): x = t(d); return np.sin(2 * np.pi * f * x) * env(len(x), a, decay)
def ep(f, d, decay=3.5):
    """electric-piano-ish: FM sine with a bell partial"""
    x = t(d)
    mod = np.sin(2 * np.pi * f * 1.0 * x) * 1.6 * np.exp(-x * 6)
    s = np.sin(2 * np.pi * f * x + mod) * 0.7 + 0.18 * np.sin(2 * np.pi * f * 4.0 * x) * np.exp(-x * 9)
    return s * env(len(x), 0.004, decay)
def noise(d): return rng.uniform(-1, 1, int(SR * d))
def lp(x, k=8): return np.convolve(x, np.ones(k) / k, mode="same")
def hp(x): return x - lp(x, 24)
def add(*xs):
    n = max(len(x) for x in xs); o = np.zeros(n)
    for x in xs: o[:len(x)] += x
    return o
def seq(parts, gap):
    n = int(SR * gap); total = n * (len(parts) - 1) + max(len(p) for p in parts)
    o = np.zeros(total)
    for i, p in enumerate(parts): o[i * n:i * n + len(p)] += p
    return o
N = lambda m: 440 * 2 ** ((m - 69) / 12)

# --- effects
save("tap", add(0.6 * sine(2100, 0.035, 40), 0.3 * hp(noise(0.02)) * env(int(SR * 0.02), 0.001, 30)), 0.55)
save("deny", add(0.5 * sine(220, 0.12, 10), 0.4 * sine(196, 0.16, 9)), 0.5)
save("good", seq([ep(N(79), 0.5), ep(N(86), 0.7)], 0.08), 0.7)
save("bad", seq([ep(N(64), 0.5, 4), ep(N(58), 0.8, 3)], 0.14), 0.7)
coin = lambda f: add(sine(f, 0.25, 14), 0.5 * sine(f * 1.5, 0.25, 16))
save("cash", add(0.4 * lp(noise(0.06), 3) * env(int(SR * 0.06), 0.001, 25), seq([coin(N(88)), coin(N(93))], 0.07)), 0.75)
save("deal", seq([ep(N(72), 0.4), ep(N(76), 0.4), ep(N(79), 0.4), ep(N(84), 1.1, 2.5)], 0.11), 0.8)
save("fanfare", add(seq([ep(N(67), 0.4), ep(N(72), 0.4), ep(N(76), 0.4), ep(N(79), 1.2, 2)], 0.13),
                    0.5 * seq([ep(N(55), 1.6, 1.5)], 0.1)), 0.8)
save("love", seq([ep(N(76), 0.6, 3), ep(N(80), 0.6, 3), ep(N(83), 0.9, 2.5)], 0.13), 0.7)
save("notify", seq([sine(N(88), 0.18, 12), sine(N(84), 0.3, 10)], 0.09), 0.5)
# a new match: a bright rising sparkle
save("match", add(seq([ep(N(79), 0.35, 5), ep(N(83), 0.35, 5), ep(N(86), 0.35, 5), ep(N(91), 1.0, 2.5)], 0.07),
                  0.25 * seq([sine(N(98), 0.2, 12), sine(N(103), 0.3, 10)], 0.12)), 0.8)
# a swipe: a short filtered whoosh
wl = int(SR * 0.22); wx = hp(noise(0.22)) * np.sin(np.linspace(0, np.pi, wl)) ** 2
save("swipe", wx, 0.35)
# a message arriving: a soft double pop
pop = lambda f: add(sine(f, 0.09, 30), 0.4 * sine(f * 2, 0.06, 40))
save("msg", seq([pop(N(84)), pop(N(91))], 0.08), 0.55)

# --- music: late-night R&B loop, 92 bpm, Fmaj9 Em7 Dm9 Cmaj7, 16 bars
bpm = 92; beat = 60 / bpm; bar = beat * 4; bars = 16
L = int(SR * bar * bars)
mix = np.zeros(L + SR * 3)
chords = [(41, 57, 60, 64, 67), (40, 55, 59, 62, 66), (38, 53, 57, 60, 64), (36, 55, 59, 62, 64)]
def place(x, at, gain=1.0):
    i = int(at * SR); n = min(len(x), len(mix) - i)
    mix[i:i + n] += x[:n] * gain
for b in range(bars):
    ch = chords[b % 4]; t0 = b * bar
    place(sine(N(ch[0] - 12), bar * 0.95, 1.2, 0.02), t0, 0.32)              # bass
    for k, m in enumerate(ch[1:]):                                            # comp: chord on 1, stab on the and-of-2
        place(ep(N(m), beat * 2.2, 2.2), t0 + k * 0.012, 0.12)
        place(ep(N(m), beat * 1.2, 4), t0 + beat * 1.5 + k * 0.01, 0.07)
    for q in range(4):                                                        # kick, snare, hats
        if q in (0, 2):
            k_ = t(0.25); kick = np.sin(2 * np.pi * (55 + 90 * np.exp(-k_ * 30)) * k_) * env(len(k_), 0.002, 9)
            place(kick, t0 + q * beat, 0.42)
        if q in (1, 3):
            place(lp(noise(0.18), 4) * env(int(SR * 0.18), 0.002, 14), t0 + q * beat, 0.16)
        for e in (0, 0.5):
            place(hp(noise(0.05)) * env(int(SR * 0.05), 0.001, 30), t0 + (q + e + 0.04 * (e > 0)) * beat, 0.05)
# a sparse melody every other 2 bars
mel = [(0, 72), (1, 74), (1.5, 76), (4, 79), (5.5, 76), (8, 74), (9, 72), (10.5, 71), (12, 69), (13, 72)]
for rep in range(2):
    for at, m in mel:
        place(ep(N(m), beat * 1.6, 3), rep * bar * 8 + at * beat, 0.09)
# vinyl hiss and a soft low-pass
mix += lp(noise(len(mix) / SR), 6) * 0.006
mix = lp(mix, 3)
# fold the tail into the start so it loops cleanly
tail = mix[L:L + SR * 3]; mix = mix[:L]; mix[:len(tail)] += tail
save("music", mix, 0.6)
print("ok")
