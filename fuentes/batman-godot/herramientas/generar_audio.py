"""Genera los efectos de sonido del juego (WAV -> OGG Vorbis) con numpy/scipy.

Uso:  python herramientas/generar_audio.py
Salida: assets/audio/*.ogg  (AudioManager los carga y sustituye a los sintetizados)
Requiere: numpy, scipy y ffmpeg en el PATH.
"""
import os
import subprocess
import tempfile

import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
rng = np.random.default_rng(2012)


def t_axis(dur):
    return np.arange(int(dur * SR)) / SR


def env(dur, attack=0.002, decay=8.0):
    t = t_axis(dur)
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    return a * np.exp(-t * decay)


def noise(dur):
    return rng.standard_normal(int(dur * SR))


def lp(x, hz, order=2):
    b, a = signal.butter(order, min(hz / (SR / 2), 0.99), "low")
    return signal.lfilter(b, a, x)


def hp(x, hz, order=2):
    b, a = signal.butter(order, min(hz / (SR / 2), 0.99), "high")
    return signal.lfilter(b, a, x)


def bp(x, lo, hi, order=2):
    b, a = signal.butter(order, [lo / (SR / 2), min(hi / (SR / 2), 0.99)], "band")
    return signal.lfilter(b, a, x)


def sweep(f0, f1, dur, curve=4.0):
    t = t_axis(dur)
    f = f1 + (f0 - f1) * np.exp(-t * curve)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def pad(x, dur):
    n = int(dur * SR)
    if len(x) >= n:
        return x[:n]
    return np.concatenate([x, np.zeros(n - len(x))])


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: len(p)] += p
    return out


def delay(x, secs):
    return np.concatenate([np.zeros(int(secs * SR)), x])


def reverb(x, size=0.25, wet=0.18):
    """Reverberación barata: ráfaga de ecos con ruido decreciente."""
    ir_len = int(size * SR)
    ir = rng.standard_normal(ir_len) * np.exp(-np.linspace(0, 6, ir_len))
    ir = lp(ir, 4500)
    ir /= np.abs(ir).sum() / 6
    w = signal.fftconvolve(x, ir)[: len(x) + ir_len]
    return mix(x, w * wet)


def norm(x, peak=0.92):
    m = np.max(np.abs(x)) + 1e-9
    return x / m * peak


def fade(x, ms_in=2, ms_out=30):
    x = x.copy()
    a, b = int(ms_in * SR / 1000), int(ms_out * SR / 1000)
    if a:
        x[:a] *= np.linspace(0, 1, a)
    if b:
        x[-b:] *= np.linspace(1, 0, b)
    return x


def save(name, x, loop=False, peak=0.92):
    x = norm(x, peak)
    if not loop:
        x = fade(x)
    os.makedirs(OUT, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, name + ".wav")
        wavfile.write(wav, SR, (x * 32767).astype(np.int16))
        ogg = os.path.join(OUT, name + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", ogg], check=True)
    print("  ", name + ".ogg", round(len(x) / SR, 2), "s")


# ------------------------------------------------------------------ efectos

def punch(heavy):
    """Golpe contundente: cuerpo grave con barrido, chasquido de cuero y crujido."""
    dur = 0.55 if heavy else 0.3
    body = sweep(150 if heavy else 210, 42 if heavy else 70, dur, 9 if heavy else 14) * env(dur, 0.001, 9 if heavy else 16)
    body = np.tanh(body * (3.2 if heavy else 2.2))
    slap = hp(noise(0.06), 1800) * env(0.06, 0.0005, 70)
    crunch = bp(noise(0.18), 300, 2400) * env(0.18, 0.001, 26 if heavy else 40)
    sub = np.sin(2 * np.pi * 48 * t_axis(dur)) * env(dur, 0.002, 7) if heavy else np.zeros(1)
    return reverb(mix(body * 1.0, slap * 0.55, crunch * (0.7 if heavy else 0.45), sub * 0.6), 0.22, 0.12)


def block():
    """Bloqueo metálico: parciales inarmónicos de placa de Kevlar/carbono."""
    dur = 0.7
    t = t_axis(dur)
    parts = [(612, 1.0, 9), (1497, 0.6, 12), (2283, 0.45, 15), (3521, 0.3, 20), (4870, 0.2, 26)]
    ring = sum(a * np.sin(2 * np.pi * f * t + rng.random() * 6) * np.exp(-t * d) for f, a, d in parts)
    clank = hp(noise(0.05), 2500) * env(0.05, 0.0003, 90)
    thud = sweep(180, 80, 0.2, 18) * env(0.2, 0.001, 22)
    return reverb(mix(ring * 0.5, clank * 0.8, thud * 0.6), 0.3, 0.2)


def step():
    """Paso con bota táctica sobre suelo mojado."""
    heel = lp(noise(0.12), 900) * env(0.12, 0.001, 45)
    splash = bp(noise(0.16), 1500, 7000) * env(0.16, 0.004, 30)
    return mix(heel * 1.0, delay(splash * 0.35, 0.01))


def batarang():
    """Batarang girando: zumbido modulado con efecto Doppler."""
    dur = 0.5
    t = t_axis(dur)
    whirr = bp(noise(dur), 700, 4200) * (0.55 + 0.45 * np.sin(2 * np.pi * (34 - 10 * t) * t))
    tone = sweep(1350, 900, dur, 3) * 0.12
    e = np.clip(t / 0.03, 0, 1) * np.exp(-t * 4.0)
    return mix(whirr, tone) * e


def grapple():
    """Batgarra: disparo neumático, silbido del cable y trinquete del cabrestante."""
    pop = mix(lp(noise(0.08), 2500) * env(0.08, 0.0005, 50), sweep(260, 90, 0.12, 25) * env(0.12, 0.001, 30))
    whine = sweep(500, 2300, 0.45, 5) * env(0.45, 0.01, 6) * 0.25
    cable = bp(noise(0.45), 2000, 8000) * env(0.45, 0.01, 7) * 0.3
    clicks = np.zeros(int(0.7 * SR))
    for k in range(9):
        c = hp(noise(0.012), 3000) * env(0.012, 0.0002, 300)
        i = int((0.38 + k * 0.035) * SR)
        clicks[i: i + len(c)] += c * 0.5
    return mix(pop, delay(mix(whine, cable), 0.03), clicks)


def smoke():
    dur = 1.4
    hiss = bp(noise(dur), 1500, 9000) * env(dur, 0.02, 2.4)
    pop = sweep(220, 70, 0.1, 30) * env(0.1, 0.001, 40)
    return mix(pop * 0.8, hiss * 0.7)


def rain_loop():
    """Lluvia en bucle (6 s, sin corte): lluvia de fondo + gotas sueltas."""
    dur = 6.0
    n = int(dur * SR)
    base = lp(hp(noise(dur + 1), 400), 6000)[: n + SR]
    drops = np.zeros(n + SR)
    for _ in range(900):
        i = rng.integers(0, n)
        d = bp(noise(0.02), 2500, 9000) * env(0.02, 0.0003, 220) * rng.uniform(0.2, 1.0)
        drops[i: i + len(d)] += d
    x = base * 0.35 + drops * 0.5
    # fundido cruzado del último segundo con el principio para un bucle perfecto
    tail = x[n:]
    head = x[: len(tail)]
    k = np.linspace(0, 1, len(tail))
    x = x[:n].copy()
    x[: len(tail)] = head * k + tail * (1 - k)
    return x


def engine_loop():
    """Motor del Batmóvil al ralentí-medio: 2 s exactos, armónicos del encendido."""
    dur = 2.0
    t = t_axis(dur)
    f = 36.0  # 72 ciclos exactos en 2 s -> bucle sin clic
    x = np.zeros_like(t)
    for h, a in [(1, 1.0), (2, 0.7), (3, 0.45), (4, 0.3), (6, 0.18), (8, 0.1)]:
        x += a * np.sin(2 * np.pi * f * h * t + h)
    x = np.tanh(x * 1.6)
    rumble = lp(noise(dur), 220)
    loop_rumble = rumble * np.sin(np.pi * t / dur) ** 0.3
    x = x * 0.8 + loop_rumble * 0.35 + bp(noise(dur), 900, 3000) * 0.05
    return x


def boost():
    """Propulsor: rugido de turbina que crece y explota."""
    dur = 1.6
    t = t_axis(dur)
    roar = lp(noise(dur), 1800) * np.clip(t / 0.15, 0, 1) * np.exp(-t * 1.2)
    jet = bp(noise(dur), 2000, 7000) * np.clip(t / 0.3, 0, 1) * np.exp(-t * 1.6) * 0.4
    thump = sweep(120, 40, 0.5, 8) * env(0.5, 0.001, 6)
    return mix(thump * 0.9, roar, jet)


def armor():
    """Blindaje reactivo: descarga eléctrica, tono ascendente y cierre de placas."""
    dur = 0.9
    t = t_axis(dur)
    crackle = hp(noise(dur), 2000) * (rng.random(len(t)) > 0.93) * env(dur, 0.002, 5)
    rise = sweep(220, 880, dur, -2.5) * np.clip(t / 0.05, 0, 1) * np.exp(-t * 3) * 0.3
    clank = delay(block()[: int(0.4 * SR)] * 0.7, 0.05)
    return mix(crackle * 0.6, rise, clank)


def crash():
    """Choque del Batmóvil: impacto masivo, chapa y escombros."""
    big = punch(True) * 1.0
    metal = bp(noise(0.8), 400, 5000) * env(0.8, 0.002, 6)
    debris_ = debris()
    return reverb(mix(big, metal * 0.6, delay(debris_ * 0.6, 0.08)), 0.5, 0.25)


def debris():
    dur = 1.3
    x = np.zeros(int(dur * SR))
    for _ in range(60):
        i = rng.integers(0, int(dur * 0.8 * SR))
        g = bp(noise(0.05), rng.uniform(200, 800), rng.uniform(1500, 4000)) * env(0.05, 0.0005, 60) * rng.uniform(0.2, 1)
        x[i: i + len(g)] += g
    rumble = lp(noise(dur), 160) * env(dur, 0.01, 3) * 1.5
    return mix(x, rumble)


def ding():
    """Campanilla del ascensor de la Torre Wayne."""
    t = t_axis(1.6)
    a = np.sin(2 * np.pi * 1318.5 * t) * np.exp(-t * 3) + 0.3 * np.sin(2 * np.pi * 2637 * t) * np.exp(-t * 5)
    b = delay(np.sin(2 * np.pi * 1046.5 * t) * np.exp(-t * 2.5) + 0.3 * np.sin(2 * np.pi * 2093 * t) * np.exp(-t * 5), 0.35)
    return reverb(mix(a, b) * 0.6, 0.6, 0.3)


def keys():
    """Tecleo rápido de terminal (contabilidad fantasma)."""
    x = np.zeros(int(0.12 * SR))
    c = hp(noise(0.015), 2500) * env(0.015, 0.0003, 260)
    x[: len(c)] += c
    th = lp(noise(0.03), 700) * env(0.03, 0.001, 120)
    x[: len(th)] += th * 0.5
    return x


def alarm():
    t = t_axis(0.8)
    sq = signal.square(2 * np.pi * 740 * t) * (t < 0.35) + signal.square(2 * np.pi * 560 * t) * (t >= 0.4)
    return lp(sq, 3000) * 0.4 * np.exp(-t * 1.5)


def drone_hum():
    """Zumbido de dron de pruebas WayneTech (bucle 1 s)."""
    t = t_axis(1.0)
    x = sum(a * np.sin(2 * np.pi * f * t) for f, a in [(180, 1), (360, 0.5), (540, 0.3), (1260, 0.12)])
    x += bp(noise(1.0), 1500, 4000) * 0.15
    return x * (0.85 + 0.15 * np.sin(2 * np.pi * 12 * t))


def bats():
    """Colonia de murciélagos alzando el vuelo: aleteo denso y chillidos agudos."""
    dur = 4.0
    t = t_axis(dur)
    swell = np.clip(t / 0.6, 0, 1) * np.exp(-np.clip(t - 2.2, 0, None) * 1.6)
    flutter = bp(noise(dur), 300, 2500) * (0.55 + 0.45 * np.sign(np.sin(2 * np.pi * 21 * t + 3 * np.sin(2 * np.pi * 1.3 * t))))
    flutter += bp(noise(dur), 150, 900) * (0.5 + 0.5 * np.sin(2 * np.pi * 17 * t)) * 0.6
    x = flutter * swell * 0.7
    for _ in range(26):
        t0 = rng.uniform(0.1, 3.2)
        d = rng.uniform(0.03, 0.07)
        f0 = rng.uniform(5200, 8200)
        tt = t_axis(d)
        chirp = np.sin(2 * np.pi * (f0 * tt - 0.5 * rng.uniform(15000, 40000) * tt * tt)) * np.hanning(len(tt))
        i = int(t0 * SR)
        x[i:i + len(chirp)] += chirp[: len(x) - i] * rng.uniform(0.08, 0.2)
    return reverb(x, 0.4, 0.3)


def main():
    print("Generando audio en", os.path.abspath(OUT))
    save("hit_light", punch(False))
    save("hit_heavy", punch(True))
    save("block", block())
    save("step", step(), peak=0.6)
    save("throw", batarang(), peak=0.8)
    save("grapple", grapple())
    save("smoke", smoke(), peak=0.75)
    save("rain", rain_loop(), loop=True, peak=0.7)
    save("engine", engine_loop(), loop=True, peak=0.8)
    save("boost", boost())
    save("armor", armor())
    save("crash", crash())
    save("debris", debris(), peak=0.8)
    save("elevator", ding(), peak=0.7)
    save("keys", keys(), peak=0.6)
    save("alarm", alarm(), peak=0.6)
    save("drone", drone_hum(), loop=True, peak=0.5)
    save("bats", bats(), peak=0.75)


if __name__ == "__main__":
    main()
