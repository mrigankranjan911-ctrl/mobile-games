import numpy as np, wave, sys, os
SR = 22050
out = sys.argv[1]
rng = np.random.default_rng(7)
def save(name, x):
    x = np.clip(x, -1, 1)
    with wave.open(os.path.join(out, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32000).astype(np.int16).tobytes())
def t(d): return np.arange(int(SR * d)) / SR
def env(n, a=0.005, r=None):
    e = np.ones(n); na = max(1, int(SR * a)); e[:na] = np.linspace(0, 1, na)
    e *= np.exp(-np.linspace(0, 1, n) * (r or 6)); return e
def tone(f, d, shape="sine", decay=6, a=0.005):
    x = t(d)
    if shape == "sine": s = np.sin(2*np.pi*f*x)
    elif shape == "tri": s = 2*np.abs(2*((f*x) % 1)-1)-1
    elif shape == "square": s = np.sign(np.sin(2*np.pi*f*x))*0.5
    elif shape == "saw": s = 2*((f*x) % 1)-1
    return s * env(len(x), a, decay)
def bell(f, d, decay=5): return 0.6*tone(f, d, "sine", decay) + 0.25*tone(f*2.01, d, "sine", decay*1.6) + 0.1*tone(f*3.02, d, "sine", decay*2.2)
def add(*xs):
    n = max(len(x) for x in xs); o = np.zeros(n)
    for x in xs: o[:len(x)] += x
    return o
def seq(parts, gap):
    n = int(SR*gap); total = n*(len(parts)-1) + max(len(p) for p in parts)
    o = np.zeros(total)
    for i, p in enumerate(parts): o[i*n:i*n+len(p)] += p
    return o
def lp(x, k=8): return np.convolve(x, np.ones(k)/k, mode="same")
N = lambda m: 440 * 2 ** ((m - 69) / 12)

save("tap", add(0.5*tone(1400, 0.04, "tri", 30), 0.2*lp(rng.uniform(-1,1,int(SR*0.04)),3)*env(int(SR*0.04),0.001,40)))
save("deny", 0.35*tone(160, 0.14, "square", 8) )
save("good", 0.5*seq([bell(N(84),0.35), bell(N(88),0.45)], 0.09))
save("bad", 0.45*seq([tone(N(62),0.25,"tri",6), tone(N(57),0.4,"tri",5)], 0.14))
save("love", 0.45*seq([bell(N(76),0.6,4), bell(N(80),0.6,4), bell(N(83),0.8,3)], 0.12))
nz = rng.uniform(-1, 1, int(SR*0.18))
save("hit", add(0.8*lp(nz, 10)*env(len(nz),0.001,14), 0.5*tone(90,0.18,"sine",12)))
nz2 = rng.uniform(-1, 1, int(SR*0.12))
save("strike", add(0.5*lp(nz2,3)*env(len(nz2),0.02,10), 0.3*tone(700,0.06,"tri",25)))
brass = lambda f, d: lp(add(0.5*tone(f, d, "saw", 2.5, 0.02), 0.3*tone(f*2, d, "saw", 3, 0.02)), 6)
save("fanfare", 0.5*seq([brass(N(67),0.25), brass(N(72),0.25), brass(N(76),0.25), brass(N(79),0.9)], 0.16))

# --- music: plucked lute (Karplus-Strong) over a soft drone, Am F C G in 6/8, 70 bpm-ish
def pluck(f, d, damp=0.996):
    n = int(SR*d); p = max(2, int(SR/f))
    buf = rng.uniform(-1, 1, p); o = np.zeros(n)
    for i in range(n):
        o[i] = buf[i % p]
        buf[i % p] = damp * 0.5 * (buf[i % p] + buf[(i+1) % p])
    return o * env(n, 0.002, 2.5)
eighth = 0.24
bar = eighth * 6
chords = [(57,60,64), (53,57,60), (48,52,55), (55,59,62)]  # Am F C G
melody = [76,74,72,71,72,74, 72,69,72,77,76,72, 72,74,76,79,76,74, 74,71,74,76,74,71,
          76,77,76,74,72,71, 72,69,72,74,72,69, 67,69,72,76,74,72, 71,74,71,67,69,71]
bars = 16
L = int(SR*bar*bars) + SR*2
mix = np.zeros(L)
for b in range(bars):
    c = chords[b % 4]; base = int(SR*bar*b)
    pattern = [c[0]-12, c[1], c[2], c[0]+12, c[2], c[1]]
    for k, m in enumerate(pattern):
        s = pluck(N(m), 1.2) * 0.28
        i = base + int(SR*eighth*k); mix[i:i+len(s)] += s
    d = tone(N(c[0]-12), bar+0.3, "sine", 1.2, 0.2) * 0.12
    mix[base:base+len(d)] += d
    for k in range(6):
        m = melody[(b*6 + k) % len(melody)] - (12 if (b >= 8 and k % 3 == 1) else 0) + (2 if (b >= 12 and k == 0) else 0)
        if (b + k) % 5 == 4: continue
        s = pluck(N(m), 0.9, 0.994) * 0.22
        i = base + int(SR*eighth*k) + 80; mix[i:i+len(s)] += s
loop_len = int(SR*bar*bars)
tail = mix[loop_len:]; mix = mix[:loop_len]; mix[:len(tail)] += tail   # wrap tails for seamless loop
mix = lp(mix, 2); mix /= np.max(np.abs(mix)) * 1.25
save("music", mix)
print("ok", loop_len / SR, "s loop")
