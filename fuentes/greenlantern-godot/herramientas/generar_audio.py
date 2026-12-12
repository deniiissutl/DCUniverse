"""Efectos y música sintetizados para GREEN LANTERN (2012).

Uso:  python herramientas/generar_audio.py
Salida: assets/audio/*.wav (efectos cortos) y *.ogg (bucles largos, con ffmpeg).
Todo es síntesis propia (osciladores, ruido filtrado y envolventes).
"""
import os
import shutil
import subprocess
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(2814)


def t(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=0.005, r=0.2, curve=3.0):
    x = np.arange(n) / SR
    e = np.minimum(1, x / max(a, 1e-4))
    tail = np.clip(1 - (x - a) / max(r, 1e-4), 0, 1) ** curve
    return e * np.where(x > a, tail, 1)


def noise(d):
    return rng.standard_normal(int(SR * d))


def lp(x, cut):
    """Filtro paso bajo de un polo (cut en Hz, puede ser array)."""
    cut = np.broadcast_to(np.asarray(cut, float), x.shape)
    a = 1 - np.exp(-2 * np.pi * cut / SR)
    y = np.zeros_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a[i] * (x[i] - acc)
        y[i] = acc
    return y


def hp(x, cut):
    return x - lp(x, cut)


def sweep(f0, f1, d, shape="sin"):
    f = np.geomspace(f0, f1, int(SR * d))
    ph = np.cumsum(2 * np.pi * f / SR)
    if shape == "saw":
        return 2 * ((ph / (2 * np.pi)) % 1) - 1
    if shape == "sq":
        return np.sign(np.sin(ph))
    return np.sin(ph)


def norm(x, peak=0.9):
    m = np.max(np.abs(x)) + 1e-9
    return x / m * peak


def write(name, x, stereo=False):
    x = np.clip(x, -1, 1)
    data = (x * 32767).astype(np.int16)
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(2 if stereo else 1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print("  ", name)
    return path


def to_ogg(wav_path):
    ff = shutil.which("ffmpeg")
    if not ff:
        print("   (sin ffmpeg: se deja el .wav)")
        return
    ogg = wav_path[:-4] + ".ogg"
    subprocess.run([ff, "-y", "-loglevel", "error", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "4", ogg], check=True)
    os.remove(wav_path)
    print("   ->", os.path.basename(ogg))


# ------------------------------------------------------------------ efectos

def construct():
    """Construcción del anillo: brillo cristalino ascendente."""
    d = 0.42
    x = sweep(420, 1400, d) * 0.5 + sweep(840, 2800, d) * 0.25 + sweep(1260, 4200, d) * 0.12
    x *= env(len(x), 0.01, d, 2.0)
    sh = lp(noise(d), 6000) * env(len(x), 0.002, 0.25, 4) * 0.25
    write("construct.wav", norm(x + sh, 0.6))


def punch():
    d = 0.22
    n = lp(noise(d), np.geomspace(3500, 300, int(SR * d))) * env(int(SR * d), 0.001, 0.12, 3)
    b = sweep(160, 50, d) * env(int(SR * d), 0.001, 0.18, 2.5)
    g = sweep(900, 600, d) * env(int(SR * d), 0.001, 0.08, 4) * 0.25
    write("punch.wav", norm(n * 0.8 + b + g, 0.85))


def hammer():
    d = 0.6
    n = lp(noise(d), np.geomspace(2500, 120, int(SR * d))) * env(int(SR * d), 0.001, 0.4, 2.2)
    b = sweep(110, 32, d) * env(int(SR * d), 0.001, 0.55, 2.0)
    ring = (sweep(520, 470, d) + 0.5 * sweep(1040, 940, d)) * env(int(SR * d), 0.002, 0.5, 2.5) * 0.25
    write("hammer.wav", norm(n * 0.9 + b * 1.2 + ring, 0.95))


def slash():
    d = 0.24
    n = noise(d)
    bp = hp(lp(n, np.geomspace(9000, 2500, int(SR * d))), 1200)
    x = bp * env(int(SR * d), 0.03, 0.2, 2.0)
    tone = sweep(2400, 1200, d) * env(int(SR * d), 0.01, 0.18, 3) * 0.2
    write("slash.wav", norm(x + tone, 0.7))


def shield():
    d = 0.5
    x = (np.sin(2 * np.pi * 330 * t(d)) + 0.6 * np.sin(2 * np.pi * 495 * t(d)) + 0.3 * np.sin(2 * np.pi * 990 * t(d)))
    x *= (1 + 0.3 * np.sin(2 * np.pi * 18 * t(d))) * env(len(x), 0.02, 0.45, 2)
    write("shield.wav", norm(x, 0.55))


def block():
    d = 0.25
    x = (sweep(1800, 1500, d) + 0.6 * sweep(2700, 2300, d)) * env(int(SR * d), 0.001, 0.2, 3)
    n = hp(noise(d), 3000) * env(int(SR * d), 0.001, 0.05, 3) * 0.5
    write("block.wav", norm(x + n, 0.6))


def shot():
    d = 0.2
    x = sweep(1800, 300, d, "sq") * 0.3 + sweep(1200, 200, d) * 0.7
    x = lp(x, 5000) * env(len(x), 0.001, 0.18, 2.5)
    write("shot.wav", norm(x, 0.55))


def blast():
    d = 0.9
    n = lp(noise(d), np.geomspace(5000, 200, int(SR * d))) * env(int(SR * d), 0.001, 0.7, 2.2)
    b = sweep(220, 40, d) * env(int(SR * d), 0.003, 0.8, 1.8)
    z = sweep(600, 2000, 0.15)
    z = np.concatenate([z * env(len(z), 0.1, 0.05, 1) * 0.3, np.zeros(int(SR * d) - len(z))])
    write("blast.wav", norm(n + b * 1.1 + z, 0.95))


def enemy_shot():
    d = 0.22
    x = sweep(900, 500, d, "saw") * env(int(SR * d), 0.002, 0.18, 2)
    write("enemy_shot.wav", norm(lp(x, 3500), 0.45))


def hurt():
    d = 0.32
    n = lp(noise(d), 1800) * env(int(SR * d), 0.001, 0.25, 2)
    b = sweep(220, 90, d, "saw") * env(int(SR * d), 0.001, 0.3, 2) * 0.5
    write("hurt.wav", norm(n + lp(b, 1500), 0.75))


def explode():
    d = 1.3
    n = noise(d)
    x = lp(n, np.geomspace(4000, 90, int(SR * d))) * env(int(SR * d), 0.001, 1.2, 1.6)
    b = sweep(90, 28, d) * env(int(SR * d), 0.002, 1.1, 1.5)
    crack = hp(noise(d), 2000) * env(int(SR * d), 0.001, 0.08, 3) * 0.6
    write("explode.wav", norm(x + b * 1.3 + crack, 0.95))


def whoosh():
    d = 0.4
    n = noise(d)
    cut = 400 + 3500 * np.sin(np.pi * np.arange(len(n)) / len(n)) ** 2
    x = lp(n, cut) * np.sin(np.pi * np.arange(len(n)) / len(n)) ** 1.5
    write("whoosh.wav", norm(x, 0.6))


def ui_move():
    d = 0.06
    x = np.sin(2 * np.pi * 1400 * t(d)) * env(int(SR * d), 0.001, 0.05, 3)
    write("ui_move.wav", norm(x, 0.35))


def ui_ok():
    d = 0.28
    a = np.sin(2 * np.pi * 880 * t(d)) * env(int(SR * d), 0.002, 0.12, 3)
    b = np.sin(2 * np.pi * 1320 * t(d))
    b[: int(SR * 0.07)] = 0
    b *= env(int(SR * d), 0.08, 0.2, 3)
    write("ui_ok.wav", norm(a + b, 0.45))


def ring_pick():
    d = 0.5
    x = sum(np.sin(2 * np.pi * f * t(d)) * env(int(SR * d), 0.002 + i * 0.05, 0.35, 3) for i, f in enumerate((1047, 1319, 1568, 2093)))
    write("ring.wav", norm(x, 0.45))


def alarm():
    d = 0.9
    f = np.where((t(d) * 4) % 1 < 0.5, 740, 560)
    ph = np.cumsum(2 * np.pi * f / SR)
    x = np.sign(np.sin(ph)) * 0.4 + np.sin(ph)
    write("alarm.wav", norm(lp(x, 2500) * env(len(x), 0.01, 0.85, 1.2), 0.4))


def stomp():
    d = 1.0
    b = sweep(70, 25, d) * env(int(SR * d), 0.002, 0.9, 1.6)
    n = lp(noise(d), np.geomspace(1500, 60, int(SR * d))) * env(int(SR * d), 0.001, 0.8, 2)
    metal = (sweep(310, 280, d) + sweep(470, 430, d)) * env(int(SR * d), 0.001, 0.6, 3) * 0.2
    write("stomp.wav", norm(b * 1.4 + n + metal, 0.95))


def beam():
    d = 1.6
    x = sweep(60, 240, d, "saw") * 0.6 + sweep(120, 480, d, "sq") * 0.2
    x = lp(x, 2500) * (0.4 + 0.6 * np.linspace(0, 1, len(x))) * env(len(x), 0.05, d, 0.5)
    hum = np.sin(2 * np.pi * 55 * t(d)) * 0.5 * env(len(x), 0.3, d, 0.5)
    write("beam.wav", norm(x + hum, 0.7))


def adapt():
    d = 0.8
    x = np.zeros(int(SR * d))
    for k in range(6):
        s0 = int(SR * k * 0.11)
        seg = sweep(300 + k * 120, 300 + k * 120, 0.08, "sq") * env(int(SR * 0.08), 0.002, 0.07, 2)
        x[s0:s0 + len(seg)] += seg
    write("adapt.wav", norm(lp(x, 3000), 0.45))


def win():
    d = 2.2
    x = np.zeros(int(SR * d))
    notes = [(0.0, 523), (0.18, 659), (0.36, 784), (0.6, 1047)]
    for st, f in notes:
        s0 = int(SR * st)
        n = int(SR * (d - st))
        tt = np.arange(n) / SR
        x[s0:] += (np.sin(2 * np.pi * f * tt) + 0.3 * np.sin(2 * np.pi * 2 * f * tt)) * env(n, 0.01, d - st, 2)
    write("win.wav", norm(x, 0.55))


# ------------------------------------------------------------------ música

def music(name, bpm, dur, prog, drums=True, intensity=1.0):
    """Bucle orquestal-sintético: pad con acordes, bajo en corcheas, arpegio
    brillante y percusión. prog = lista de acordes (frecuencias raíz)."""
    beat = 60 / bpm
    n = int(SR * dur)
    L = np.zeros(n)
    R = np.zeros(n)
    bars = int(dur / (beat * 4))
    tt = np.arange(n) / SR
    for b in range(bars):
        root, quality = prog[b % len(prog)]
        third = root * (2 ** (3 / 12) if quality == "m" else 2 ** (4 / 12))
        fifth = root * 2 ** (7 / 12)
        s0 = int(SR * b * beat * 4)
        s1 = min(n, int(SR * (b + 1) * beat * 4))
        seg = np.arange(s1 - s0) / SR
        e = np.minimum(1, seg / 0.4) * np.minimum(1, (seg[-1] - seg + 1e-3) / 0.3)
        pad = 0
        for f, det in ((root * 2, 0.6), (third * 2, -0.5), (fifth * 2, 0.4), (root * 4, -0.3)):
            pad = pad + np.sin(2 * np.pi * (f + det) * seg + 0.3 * np.sin(2 * np.pi * 0.3 * seg))
            pad = pad + 0.35 * np.sin(2 * np.pi * (f * 2 + det) * seg)
        L[s0:s1] += pad * e * 0.06
        R[s0:s1] += pad * e * 0.06 * 0.9
        # bajo en corcheas
        for k in range(8):
            q0 = s0 + int(SR * k * beat / 2)
            ln = int(SR * beat / 2 * 0.9)
            if q0 + ln > n:
                break
            qt = np.arange(ln) / SR
            f = root / 2 if k % 4 != 3 else fifth / 2
            v = (2 * ((f * qt) % 1) - 1) * env(ln, 0.005, beat / 2, 2)
            v = lp(v, 900) if False else v
            L[q0:q0 + ln] += v * 0.08 * intensity
            R[q0:q0 + ln] += v * 0.08 * intensity
        # arpegio
        arp = [root * 4, third * 4, fifth * 4, root * 8, fifth * 4, third * 4]
        for k in range(12):
            q0 = s0 + int(SR * k * beat / 3)
            ln = int(SR * beat / 3)
            if q0 + ln > n:
                break
            qt = np.arange(ln) / SR
            f = arp[k % len(arp)]
            v = np.sin(2 * np.pi * f * qt) * env(ln, 0.003, beat / 3, 3)
            pan = 0.5 + 0.4 * np.sin(k)
            L[q0:q0 + ln] += v * 0.035 * (1 - pan) * intensity
            R[q0:q0 + ln] += v * 0.035 * pan * intensity
        if drums:
            for k in range(4):
                q0 = s0 + int(SR * k * beat)
                if k in (0, 2):
                    ln = int(SR * 0.35)
                    if q0 + ln <= n:
                        kk = sweep(120, 40, 0.35) * env(ln, 0.001, 0.3, 2.5)
                        L[q0:q0 + ln] += kk * 0.32 * intensity
                        R[q0:q0 + ln] += kk * 0.32 * intensity
                else:
                    ln = int(SR * 0.25)
                    if q0 + ln <= n:
                        sn = hp(noise(0.25), 1500) * env(ln, 0.001, 0.18, 3) + sweep(220, 160, 0.25) * env(ln, 0.001, 0.1, 3) * 0.5
                        L[q0:q0 + ln] += sn * 0.12 * intensity
                        R[q0:q0 + ln] += sn * 0.12 * intensity
                for h in range(2):
                    h0 = q0 + int(SR * h * beat / 2)
                    ln = int(SR * 0.05)
                    if h0 + ln <= n:
                        hh = hp(noise(0.05), 7000) * env(ln, 0.001, 0.04, 3)
                        L[h0:h0 + ln] += hh * 0.04
                        R[h0:h0 + ln] += hh * 0.05
    # reverberación sencilla (ecos cruzados)
    for dl, g in ((0.11, 0.25), (0.23, 0.18), (0.37, 0.12)):
        k = int(SR * dl)
        L[k:] += R[:-k] * g
        R[k:] += L[:-k] * g
    m = max(np.abs(L).max(), np.abs(R).max())
    st = np.stack([L, R], 1) / m * 0.8
    # fundido corto en los extremos para que el bucle no haga clic
    f = int(SR * 0.02)
    st[:f] *= np.linspace(0, 1, f)[:, None]
    st[-f:] *= np.linspace(1, 0, f)[:, None]
    p = write(name + ".wav", st, stereo=True)
    to_ogg(p)


if __name__ == "__main__":
    print("Audio en", os.path.abspath(OUT))
    for fn in (construct, punch, hammer, slash, shield, block, shot, blast, enemy_shot, hurt, explode, whoosh,
               ui_move, ui_ok, ring_pick, alarm, stomp, beam, adapt, win):
        fn()
    # D menor heroico / épico (Dm - Bb - F - C)
    D, Bb, F, C, A, G = 146.83, 116.54, 174.61, 130.81, 110.0, 98.0
    music("musica_menu", 84, 8 * 4 * 60 / 84, [(D, "m"), (Bb, ""), (F, ""), (C, "")], drums=False, intensity=0.6)
    music("musica_combate", 128, 16 * 4 * 60 / 128, [(D, "m"), (Bb, ""), (F, ""), (C, ""), (D, "m"), (Bb, ""), (G, "m"), (A, "")])
    music("musica_jefe", 140, 16 * 4 * 60 / 140, [(D, "m"), (D, "m"), (Bb, ""), (A, ""), (G, "m"), (Bb, ""), (A, ""), (A, "")], intensity=1.2)
