"""Takht sound effects and music, synthesised in code (CC0, ours).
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
x_ = t(1.6); boom = lambda f: np.sin(2 * np.pi * np.cumsum(f + f * .8 * np.exp(-x_ * 16)) / SR) * np.exp(-x_ * 4)
save("match", add(.9 * boom(58), .25 * lp(noise(.1), 4) * env(int(SR * .1), .001, 20)), .85)
save("fanfare", add(*[np.concatenate([np.zeros(int(SR * a)), .8 * boom(62)[:int(SR * .9)]]) for a in (0, .22, .44, .9)], *[np.concatenate([np.zeros(int(SR * (.2 + i * .13))), ep(N(m), 1.2, 2)]) for i, m in enumerate((62, 69, 74, 77))]), .85)
# a swipe: a short filtered whoosh
wl = int(SR * 0.22); wx = hp(noise(0.22)) * np.sin(np.linspace(0, np.pi, wl)) ** 2
save("swipe", wx, 0.35)
# a message arriving: a soft double pop
pop = lambda f: add(sine(f, 0.09, 30), 0.4 * sine(f * 2, 0.06, 40))
save("msg", seq([pop(N(84)), pop(N(91))], 0.08), 0.55)

# --- music: raga Kirwani, slow keherwa (8 beats, 66 bpm): tanpura, sitar with sympathetic shimmer, bansuri and pakhawaj. 10 cycles.
from scipy.signal import lfilter
SA = 138.59; KIR = [0, 2, 3, 5, 7, 8, 11]
def sw(d, o=0): return SA * 2 ** ((KIR[d % 7] + 12 * (d // 7 + o)) / 12)
def pluck(f, d, g=.996, bright=.5, seed=0):
    n = int(SR * d); N_ = SR / f; k = int(N_); fr = N_ - k; e = np.zeros(n); r = np.random.default_rng(seed + int(f * 10)); e[:k] = lp(r.uniform(-1, 1, k), 2 if bright > .4 else 5)
    a = np.zeros(k + 2); a[0] = 1; a[k] = -g * (1 - fr); a[k + 1] = -g * fr; y = lfilter([1], a, e); return y * np.minimum(1, (d - t(d)[:n]) / .12).clip(0, 1)
def buzz(x, k=1.6): return np.tanh(x * k) * .7 + .18 * hp(np.abs(x))      # the jawari: a curved bridge that buzzes
def sitar(f, d, bend=0):
    x = buzz(pluck(f, d, .9965, .6, 3), 2.2); sym = sum(pluck(f * m, d, .997, .3, 7) * w for m, w in ((2, .16), (3, .07), (1.5, .08))); x = x + sym
    if bend:    # meend: pulled up into the note
        n = len(x); ph = np.cumsum(np.where(np.arange(n) < SR * .16, 1 - bend * (1 - np.arange(n) / (SR * .16)), 1.)); x = np.interp(ph, np.arange(n), x)
    return x
def flute(f, d):
    x = t(d); v = 1 + .006 * np.sin(2 * np.pi * 4.8 * x) * np.clip(x * 1.4 - .3, 0, 1); ph = 2 * np.pi * np.cumsum(f * v) / SR; a = np.minimum(1, x / .12) * np.minimum(1, (d - x) / .22).clip(0, 1)
    return (np.sin(ph) + .2 * np.sin(2 * ph) + .06 * np.sin(3 * ph) + .05 * lp(noise(d), 3)) * a
def ge(g=1.0): x = t(.55); return np.sin(2 * np.pi * np.cumsum(62 + 46 * np.exp(-x * 13)) / SR) * np.exp(-x * 6.5) * g
def na(): x = t(.28); return (np.sin(2 * np.pi * SA * 2 * x) + .5 * np.sin(2 * np.pi * SA * 4.1 * x)) * np.exp(-x * 17) * .5 + hp(noise(.28)) * np.exp(-x * 70) * .35
def ti(): x = t(.1); return hp(noise(.1)) * np.exp(-x * 60) * .4
beat = 60 / 66; cyc = beat * 8; bars = 10; L = int(SR * cyc * bars); mix = np.zeros(L + SR * 7)
def place(x, at, gain=1.0):
    i = int(at * SR); n = min(len(x), len(mix) - i)
    if n > 0: mix[i:i + n] += x[:n] * gain
tp = [buzz(pluck(f, 5.2, .9985, .5, 1), 1.5) for f in (sw(4, -1), sw(0), sw(0) * 1.002, sw(0, -1))]
for c in range(bars * 2):
    for k in range(4): place(tp[k], c * cyc / 2 + k * beat, .13 if k < 3 else .17)
for c in range(bars):
    t0 = c * cyc
    if c in (0, 5): continue
    for b, s_, g_ in ((0, "g", 1), (.5, "n", .7), (1.5, "t", .6), (2, "n", .9), (3, "t", .5), (3.5, "g", .6), (4, "n", .8), (5, "g", .75), (5.5, "n", .6), (6, "n", .9), (7, "t", .7), (7.5, "t", .5)):
        place({"g": ge, "n": na, "t": ti}[s_](), t0 + b * beat, .17 * g_)
    if c % 4 == 3: [place(na(), t0 + (6 + i / 3) * beat, .1) for i in range(6)]
# (cycle, beat, degree, beats long, bend)
A = [(0, 0, 3, 1), (1, 1, .5, 0), (1.5, 2, 1.5, 0), (3, 4, 1.5, 1), (4.5, 3, .5, 0), (5, 2, 1, 0), (6, 1, 2, 1)]; B = [(0, 4, 1.5, 1), (1.5, 5, .5, 0), (2, 4, 1, 0), (3, 6, 1.5, 1), (4.5, 7, 1.5, 0), (6, 6, .5, 0), (6.5, 5, 1.5, 1)]
Cc = [(0, 7, 2, 1), (2, 8, .5, 0), (2.5, 9, 1.5, 1), (4, 8, 1, 0), (5, 7, 1, 0), (6, 6, 2, 1)]; E_ = [(0, 4, 1, 0), (1, 3, 1, 0), (2, 2, 1, 1), (3, 1, 1, 0), (4, 0, 3.6, 1)]
for c, ph_ in ((0, E_), (1, A), (2, B), (3, E_), (4, Cc), (6, B), (7, Cc), (8, A), (9, E_)):
    for b, d, ln, be in ph_: place(sitar(sw(d, 1), ln * beat + 1.3, .045 if be else 0), c * cyc + b * beat, .24)
    if c in (4, 7): [place(sitar(sw(d, 1), .5), c * cyc + (7 + i * .25) * beat, .13) for i, d in enumerate((6, 5, 4, 3))]
for at, d, ln in ((5 * 8, 4, 3), (5 * 8 + 3, 5, 1), (5 * 8 + 4, 4, 3.6), (7 * 8, 11, 3.5), (7 * 8 + 4, 9, 1.5), (7 * 8 + 5.5, 8, 2.3), (8 * 8, 7, 3.6), (8 * 8 + 4, 6, 1), (8 * 8 + 5, 4, 2.8), (2 * 8 + 4, 7, 3.4)): place(flute(sw(d, 1), ln * beat), at * beat, .07)
d_ = int(SR * .13); wet = np.zeros_like(mix)
for k, g_ in ((1, .24), (2, .16), (3, .11), (5, .06), (7, .04)): wet[d_ * k:] += mix[:-d_ * k] * g_
mix = lp(mix + lp(wet, 5), 2); tail = mix[L:]; mix = mix[:L]; mix[:len(tail)] += tail; mix = np.tanh(mix / np.max(np.abs(mix)) * 1.6)
save("music", mix, .6)
print("ok", L / SR)
