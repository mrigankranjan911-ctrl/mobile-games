"""Generates every sound and music loop for Advantage (procedural, no external assets).
Run: python3 tools/make_audio.py   (writes audio/*.wav)"""
import os
import wave
import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "audio")
rng = np.random.default_rng(11)


def save(name, x, peak=0.9):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) or 1.0
    x = x / m * peak
    data = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def t(d):
    return np.arange(int(SR * d)) / SR


def decay(d, k, a=0.002):
    tt = t(d)
    att = np.clip(tt / a, 0, 1)
    return att * np.exp(-tt * k)


def noise(d):
    return rng.uniform(-1, 1, int(SR * d))


def lp(x, k):
    return np.convolve(x, np.ones(k) / k, mode="same")


def hp(x, k):
    return x - lp(x, k)


def pad_to(x, n):
    return np.pad(x, (0, max(0, n - len(x))))[:n]


def hit(strength=1.0, low=1.0):
    d = 0.22
    tt = t(d)
    body = (np.sin(2 * np.pi * 480 * low * tt) * 0.8 + np.sin(2 * np.pi * 820 * low * tt) * 0.5) * decay(d, 45)
    ping = np.sin(2 * np.pi * 1550 * tt) * decay(d, 70) * 0.35
    crack = hp(noise(d), 3) * decay(d, 160) * 0.9 * strength
    thump = np.sin(2 * np.pi * 140 * tt) * decay(d, 30) * 0.6 * strength
    return body + ping + crack + thump


def bounce():
    d = 0.16
    tt = t(d)
    return np.sin(2 * np.pi * (170 - 60 * tt / d) * tt) * decay(d, 38) + lp(noise(d), 6) * decay(d, 90) * 0.5


def net():
    d = 0.45
    tt = t(d)
    thud = np.sin(2 * np.pi * 110 * tt) * decay(d, 18)
    rattle = lp(noise(d), 4) * decay(d, 9) * (0.6 + 0.4 * np.sin(2 * np.pi * 37 * tt))
    return thud + rattle * 0.7


def swish():
    d = 0.22
    tt = t(d)
    n = noise(d)
    env = np.sin(np.pi * np.clip(tt / d, 0, 1)) ** 2
    return hp(lp(n, 3), 12) * env * 0.6


def toss():
    d = 0.18
    tt = t(d)
    return lp(noise(d), 10) * np.sin(np.pi * tt / d) * 0.5


def clap():
    d = 0.05
    return hp(noise(d), 4) * decay(d, 110) * rng.uniform(0.4, 1.0)


def applause(d=2.6):
    n = int(SR * d)
    out = np.zeros(n)
    tt = t(d)
    density = np.clip(tt / 0.25, 0, 1) * np.exp(-np.clip(tt - 0.8, 0, None) * 1.6)
    for i in range(int(900 * d)):
        pos = rng.uniform(0, d)
        if rng.uniform() > density[int(pos * SR) - 1]:
            continue
        c = clap()
        s = int(pos * SR)
        e = min(n, s + len(c))
        out[s:e] += c[: e - s]
    return lp(out, 2) + lp(noise(d), 30) * density * 0.25


def click():
    d = 0.06
    tt = t(d)
    return np.sin(2 * np.pi * 1700 * tt) * decay(d, 90) + np.sin(2 * np.pi * 2550 * tt) * decay(d, 140) * 0.4


def note(f, d, k=4.0, harm=(1.0, 0.35, 0.15)):
    tt = t(d)
    s = sum(a * np.sin(2 * np.pi * f * (i + 1) * tt) for i, a in enumerate(harm))
    return s * decay(d, k, 0.01)


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def jingle(notes, step=0.12, d=0.9):
    total = int(SR * (step * len(notes) + d))
    out = np.zeros(total)
    for i, n in enumerate(notes):
        x = note(midi(n), d, 5.0)
        s = int(i * step * SR)
        out[s:s + len(x)] += x
    return out


def music_menu():
    bpm = 96
    beat = 60 / bpm
    bars = 8
    total = int(SR * beat * 4 * bars)
    out = np.zeros(total)
    prog = [[60, 64, 67, 71], [57, 60, 64, 67], [53, 57, 60, 64], [55, 59, 62, 66],
            [60, 64, 67, 71], [57, 60, 64, 67], [53, 57, 60, 64], [55, 59, 62, 67]]
    bass = [36, 33, 29, 31, 36, 33, 29, 31]
    melody = [[72, None, 74, 76], [76, 74, 72, None], [69, None, 72, 74], [74, None, 71, None],
              [72, 76, 79, 76], [77, 76, 74, 72], [69, 72, 74, 72], [71, None, None, None]]
    for b in range(bars):
        start = int(b * 4 * beat * SR)
        # pad
        for n in prog[b]:
            x = note(midi(n), beat * 4, 0.6, (1.0, 0.2, 0.05)) * 0.18
            out[start:start + len(x)] += x[: total - start]
        # bass on beats 1 and 3
        for q in (0, 2):
            s = start + int(q * beat * SR)
            x = note(midi(bass[b]), beat * 1.8, 2.5, (1.0, 0.5, 0.2)) * 0.5
            out[s:s + len(x)] += x[: total - s]
        # pluck melody
        for q, n in enumerate(melody[b]):
            if n is None:
                continue
            s = start + int(q * beat * SR)
            x = note(midi(n), beat * 1.2, 5.5, (1.0, 0.45, 0.2, 0.1)) * 0.32
            out[s:s + len(x)] += x[: total - s]
        # light percussion: hats on 8ths, soft kick on 1 and 3
        for q in range(8):
            s = start + int(q * beat / 2 * SR)
            h = hp(noise(0.05), 2) * decay(0.05, 120) * (0.12 if q % 2 else 0.07)
            out[s:s + len(h)] += h[: total - s]
        for q in (0, 2):
            s = start + int(q * beat * SR)
            kt = t(0.2)
            k = np.sin(2 * np.pi * (90 - 50 * kt / 0.2) * kt) * decay(0.2, 18) * 0.45
            out[s:s + len(k)] += k[: total - s]
    return lp(out, 2)


def crowd_loop(d=8.0):
    n = int(SR * d)
    brown = np.cumsum(rng.uniform(-1, 1, n + SR))
    brown = hp(brown, 400)
    murmur = lp(brown, 20)
    tt = np.arange(len(murmur)) / SR
    mod = 0.75 + 0.25 * np.sin(2 * np.pi * 0.31 * tt) * np.sin(2 * np.pi * 0.07 * tt + 1)
    x = murmur * mod
    # seamless loop: crossfade the extra second into the start
    fade = np.linspace(0, 1, SR)
    head = x[:SR] * fade + x[n:n + SR] * (1 - fade)
    return np.concatenate([head, x[SR:n]])


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    save("hit", hit())
    save("smash", hit(1.6, 0.8))
    save("bounce", bounce(), 0.8)
    save("net", net())
    save("swish", swish(), 0.6)
    save("toss", toss(), 0.5)
    save("applause", applause(), 0.8)
    save("click", click(), 0.6)
    save("win", jingle([72, 76, 79, 84, 79, 84]))
    save("lose", jingle([67, 63, 60, 55], 0.18, 1.2), 0.7)
    save("music_menu", music_menu(), 0.75)
    save("crowd_loop", crowd_loop(), 0.5)
    print("audio written to", os.path.abspath(OUT))
