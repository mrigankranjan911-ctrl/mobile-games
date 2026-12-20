"""The Gentleman sound effects and music, synthesised in code (CC0, ours).
Usage: python3 tools/make_audio.py audio"""
import numpy as np, wave, sys, os
SR = 22050
out = sys.argv[1] if len(sys.argv) > 1 else "audio"
rng = np.random.default_rng(66)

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
# a scene opens: one low bell and a breath
save("match", add(0.8 * ep(N(43), 2.2, 2.6), 0.5 * ep(N(50), 2.0, 3), 0.25 * sine(N(74), 1.6, 4), 0.12 * lp(noise(1.2), 10) * np.sin(np.linspace(0, np.pi, int(SR * 1.2)))), 0.8)
# a swipe: a short filtered whoosh
wl = int(SR * 0.22); wx = hp(noise(0.22)) * np.sin(np.linspace(0, np.pi, wl)) ** 2
save("swipe", wx, 0.35)
# a message arriving: a soft double pop
pop = lambda f: add(sine(f, 0.09, 30), 0.4 * sine(f * 2, 0.06, 40))
save("msg", seq([pop(N(84)), pop(N(91))], 0.08), 0.55)

# --- music: a slow noir waltz, 84 bpm, D minor: walking bass, brushes, a vibraphone and a muted horn. 24 bars.
bpm = 84; beat = 60 / bpm; bar = beat * 3; bars = 24
L = int(SR * bar * bars); mix = np.zeros(L + SR * 4)
def place(x, at, gain=1.0):
    i = int(at * SR); n = min(len(x), len(mix) - i)
    if n > 0: mix[i:i + n] += x[:n] * gain
def vibe(f, d):
    x = t(d); trem = 1 + 0.22 * np.sin(2 * np.pi * 5.2 * x)
    return (np.sin(2 * np.pi * f * x) + 0.22 * np.sin(2 * np.pi * f * 4 * x) * np.exp(-x * 9)) * trem * env(len(x), 0.004, 3.2)
def bass(f, d):
    x = t(d); return (np.sin(2 * np.pi * f * x) + 0.45 * np.sin(4 * np.pi * f * x) * np.exp(-x * 5) + 0.15 * np.sin(6 * np.pi * f * x) * np.exp(-x * 9)) * env(len(x), 0.008, 3.4)
def horn(f, d):
    x = t(d); vib = 1 + 0.006 * np.sin(2 * np.pi * 5 * x) * np.clip(x * 2, 0, 1); ph = 2 * np.pi * np.cumsum(f * vib) / SR
    s_ = sum(np.sin(ph * k) / k ** 1.5 for k in range(1, 7)); a = np.minimum(1, x / 0.07) * np.minimum(1, (d - x) / 0.16).clip(0, 1)
    return lp(s_, 4) * a
# Dm9 Gm9 Bb maj7 A7b9 | Dm Dm/C Bb7 A7 | Gm C7 F maj7 Bb | Em7b5 A7 Dm A7
ch = [(38, [53, 57, 60, 64]), (43, [53, 58, 62, 69]), (46, [53, 57, 62, 65]), (45, [55, 58, 61, 64]), (38, [53, 57, 62, 65]), (36, [53, 57, 62, 65]), (46, [53, 56, 62, 65]), (45, [55, 61, 64, 67]),
      (43, [53, 58, 62, 65]), (36, [52, 58, 62, 64]), (41, [52, 57, 60, 64]), (46, [53, 57, 62, 65]), (40, [50, 55, 58, 62]), (45, [49, 55, 58, 61]), (38, [53, 57, 60, 64]), (45, [49, 55, 61, 64])]
seqc = ch + ch[:4] + ch[12:16]
for b in range(bars):
    root, v = seqc[b]; nxt = seqc[(b + 1) % bars][0]; t0 = b * bar
    for q, m in enumerate((root, v[1] - 12 if v[1] - 12 > root else root + 7, nxt + (1 if nxt < root else -1))): place(bass(N(m - 12 if m > 47 else m), beat * 1.05), t0 + q * beat, 0.34)
    for k, m in enumerate(v): place(vibe(N(m + 12), beat * 2.6), t0 + beat + k * 0.014, 0.05)
    if b % 2: 
        for k, m in enumerate(v): place(vibe(N(m + 12), beat * 1.4), t0 + beat * 2.5 + k * 0.01, 0.03)
    for q in range(3):
        n_ = int(SR * beat * 0.9); sw = hp(noise(beat * 0.9))[:n_] * np.sin(np.linspace(0, np.pi, n_)) ** 2
        place(lp(sw, 2), t0 + q * beat, 0.05 if q else 0.03); place(hp(noise(0.05)) * env(int(SR * 0.05), 0.001, 22), t0 + (q + 0.66) * beat, 0.03)
mel = [(0, 69, 2), (2, 72, 1), (3, 70, 2.6), (6, 69, 1), (7, 65, 1), (8, 67, 1), (9, 64, 2.6), (12, 62, 1.5), (13.5, 65, 1.5), (15, 69, 2.5), (18, 68, 2), (20, 65, 1), (21, 67, 2.6),
       (24, 70, 1.5), (25.5, 69, 1.5), (27, 67, 2.5), (30, 69, 1), (31, 67, 1), (32, 64, 1), (33, 65, 2.6), (36, 67, 2), (38, 65, 1), (39, 61, 2.5), (42, 62, 4.5)]
for at, m, d in mel: place(horn(N(m), beat * d * 0.96), at * beat, 0.075)
for at, m in ((50, 81), (51, 77), (53, 76), (56, 74), (57, 73), (60, 77), (62, 76), (63, 73), (66, 74), (68, 69)): place(vibe(N(m), beat * 2), at * beat, 0.07)
mix += lp(noise(len(mix) / SR), 8)[:len(mix)] * 0.004
d_ = int(SR * 0.11); wet = np.zeros_like(mix)
for k, g_ in ((1, 0.22), (2, 0.14), (3, 0.09), (5, 0.05)): wet[d_ * k:] += mix[:-d_ * k] * g_
mix = lp(mix + lp(wet, 4), 2)
tail = mix[L:]; mix = mix[:L]; mix[:len(tail)] += tail
save("music", mix, 0.62)
print("ok")
