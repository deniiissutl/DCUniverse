"""Genera todo el audio del juego como WAV PCM 16 bits a 44100 Hz con numpy/scipy.

Uso:  python herramientas/generar_audio.py [carpeta_de_horneados]
Salida: assets/audio/*.wav   (efectos cortos: PCM 16 bits, 44100 Hz)
        assets/audio/*.ogg   (bucles largos: música, lluvia, motor y drones en Ogg Vorbis)

Los WAV se cargan como recursos importados (no hay síntesis en tiempo de
ejecución): así funcionan en la exportación Web sin hilos, donde Godot reproduce
el audio como muestras de WebAudio.

carpeta_de_horneados (opcional): WAV a 22050 Hz guardados desde el sintetizador
original del juego (escenario «hornear» de pruebas/runner.gd). Se remuestrean a
44100 Hz y se guardan con el mismo nombre, salvo los que genera este script.
"""
import glob
import os
import subprocess
import sys
import wave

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


GENERATED = set()


def write_wav(path, x):
    """PCM 16 bits, 44100 Hz; x: (n,) mono o (n, 2) estéreo."""
    x = np.clip(x, -1, 1)
    ch = 1 if x.ndim == 1 else x.shape[1]
    data = (x * 32767).astype("<i2").tobytes()
    with wave.open(path, "wb") as w:
        w.setnchannels(ch)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)


def save(name, x, loop=False, peak=0.92):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) + 1e-9
    x = x / m * peak
    if not loop:
        if x.ndim == 1:
            x = fade(x)
        else:
            x = np.stack([fade(x[:, 0]), fade(x[:, 1])], axis=1)
    os.makedirs(OUT, exist_ok=True)
    wav = os.path.join(OUT, name + ".wav")
    write_wav(wav, x)
    GENERATED.add(name)
    ext = ".wav"
    if loop:
        a_ogg(wav)
        ext = ".ogg"
    print("  ", name + ext, "estéreo" if x.ndim == 2 else "mono", round(len(x) / SR, 2), "s")


OGG_IMPORT = """[remap]

importer="oggvorbisstr"
type="AudioStreamOggVorbis"

[params]

loop=true
loop_offset=0.0
bpm=0.0
beat_count=0
bar_beats=4
"""


def a_ogg(wav, calidad=5):
    """Convierte un bucle largo a Ogg Vorbis (pesa ~10 veces menos en index.pck)
    y borra el WAV. Requiere ffmpeg en el PATH. Godot lo importa con loop=true."""
    ogg = os.path.splitext(wav)[0] + ".ogg"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis",
                    "-q:a", str(calidad), "-ar", str(SR), ogg], check=True)
    os.remove(wav)
    if os.path.exists(wav + ".import"):
        os.remove(wav + ".import")
    if not os.path.exists(ogg + ".import"):
        with open(ogg + ".import", "w", encoding="utf-8", newline="\n") as f:
            f.write(OGG_IMPORT)


def seamless(x, n, xf):
    """Bucle sin clic: funde los últimos xf muestras (más allá de n) con el inicio."""
    tail = x[n:n + xf]
    k = np.linspace(0, 1, len(tail))
    if x.ndim == 2:
        k = k[:, None]
    out = x[:n].copy()
    out[:len(tail)] = out[:len(tail)] * k + tail * (1 - k)
    return out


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


def rain_stereo():
    """Lluvia continua estéreo: dos realizaciones independientes (L/R) de 6 s."""
    return np.stack([rain_loop(), rain_loop()], axis=1)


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
    # turbina del morro (Batmóvil 1989): silbido agudo con ciclos exactos en 2 s
    whine = sum(a * np.sin(2 * np.pi * f * t) for f, a in [(1840.0, 0.10), (2760.0, 0.05), (920.0, 0.06)])
    whine *= 0.85 + 0.15 * np.sin(2 * np.pi * 3.0 * t)
    jet = bp(noise(dur), 2500, 6500) * 0.06
    return x + whine + jet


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


def gunshot38():
    """Disparo de revólver del .38: chasquido seco, estampido grave y eco de callejón."""
    dur = 1.6
    t = t_axis(dur)
    crack = bp(noise(dur), 900, 9000) * np.exp(-t * 55)
    blast = lp(noise(dur), 1400) * np.exp(-t * 14) * 0.9
    body = sweep(160, 55, 0.4, 14) * env(0.4, 0.0005, 11) * 0.9
    click = bp(noise(0.01), 3000, 9000) * 0.4
    x = mix(click, delay(np.tanh((crack + blast) * 2.2) + pad(body, dur), 0.004))
    echo = mix(delay(lp(x, 2500) * 0.25, 0.19), delay(lp(x, 1800) * 0.12, 0.41))
    return reverb(mix(x, echo), 0.9, 0.35)


# ---------------------------------------------------------------- combate contra Cobblepot (Cap. 4)

def umbrella_block():
    """Bloqueo del paraguas blindado: golpe metálico con resonancia inarmónica."""
    dur = 0.7
    t = t_axis(dur)
    ring = sum(np.sin(2 * np.pi * f * t) * a * np.exp(-t * d)
               for f, a, d in [(830, 1.0, 9), (1370, 0.7, 11), (2215, 0.5, 14), (3080, 0.35, 18), (4410, 0.2, 24)])
    hit = hp(noise(dur), 2500) * np.exp(-t * 70) * 1.2
    thump = lp(noise(dur), 400) * np.exp(-t * 30) * 0.8
    return reverb(np.tanh(mix(ring * 0.6, hit, thump) * 1.6), 0.3, 0.2)


def shotgun():
    """Disparo disperso del paraguas: estampido ancho y traqueteo de perdigones."""
    dur = 1.2
    t = t_axis(dur)
    blast = lp(noise(dur), 2200) * np.exp(-t * 11) * 1.1
    crack = bp(noise(dur), 1200, 8000) * np.exp(-t * 45)
    body = sweep(130, 42, 0.5, 10) * env(0.5, 0.0005, 8) * 1.0
    rattle = np.zeros(int(dur * SR))
    for k in range(9):
        p0 = int((0.03 + rng.random() * 0.12) * SR)
        click = bp(noise(0.012), 2500, 9000) * 0.25
        rattle[p0:p0 + len(click)] += click
    x = mix(np.tanh((blast + crack) * 2.4) + pad(body, dur), rattle)
    return reverb(x, 0.8, 0.3)


def zap():
    """Cortocircuito del generador: zumbido eléctrico con chasquidos."""
    dur = 0.9
    t = t_axis(dur)
    buzz = np.sign(np.sin(2 * np.pi * 120 * t)) * 0.4 + _saw(240, t) * 0.3
    gate = (rng.random(len(t)) > 0.45).astype(float)
    gate = lp(gate, 60)
    crackle = hp(noise(dur), 3000) * (rng.random(len(t)) > 0.985) * 3.0
    x = (bp(buzz, 100, 5000) * gate + crackle) * np.exp(-t * 3.2)
    pop = hp(noise(0.05), 1500) * np.exp(-t_axis(0.05) * 60) * 1.5
    return np.tanh(mix(pop, x) * 1.8)


def flame():
    """Lanzallamas del paraguas: encendido seco y rugido de fuego."""
    dur = 1.3
    t = t_axis(dur)
    roar = bp(noise(dur), 180, 2600)
    flicker = 0.7 + 0.3 * lp(rng.standard_normal(len(t)), 18) * 8
    shape = np.clip(t / 0.06, 0, 1) * np.clip((dur - t) / 0.35, 0, 1)
    hiss = hp(noise(dur), 4000) * 0.25
    ign = bp(noise(0.08), 300, 3000) * np.exp(-t_axis(0.08) * 40) * 1.4
    return np.tanh(mix(ign, (roar * flicker + hiss) * shape) * 1.5)


def spotlight():
    """Foco de la pasarela: chasquido del interruptor, golpe grave y zumbido."""
    dur = 0.9
    t = t_axis(dur)
    clunk = lp(noise(dur), 600) * np.exp(-t * 25) * 1.2
    click = hp(noise(0.01), 3000) * 0.6
    hum = (np.sin(2 * np.pi * 60 * t) + 0.4 * np.sin(2 * np.pi * 120 * t)) * np.clip(t / 0.1, 0, 1) * np.exp(-t * 2.5) * 0.3
    return reverb(mix(click, clunk, hum), 0.4, 0.25)


def combate_cobblepot():
    save("umbrella_block", umbrella_block(), peak=0.85)
    save("shotgun", shotgun(), peak=0.95)
    save("zap", zap(), peak=0.8)
    save("flame", flame(), peak=0.8)
    save("spotlight", spotlight(), peak=0.7)


def _saw(f, t, detune=0.0):
    ph = (f * (1 + detune) * t) % 1.0
    return 2 * ph - 1


def music_explore():
    """Música ambiental oscura de Gotham (32 s, estéreo, bucle): colchón de
    cuerdas graves en re menor, pulso sub, viento metálico y campana lejana."""
    dur, xf = 32.0, 2.0
    t = t_axis(dur + xf)
    chords = [[73.42, 110.0, 174.61], [65.41, 98.0, 155.56], [58.27, 87.31, 146.83], [65.41, 98.0, 164.81]]  # Dm, Cm, Bb, C
    seg = dur / len(chords)
    L = np.zeros_like(t)
    R = np.zeros_like(t)
    for i, ch in enumerate(chords + [chords[0]]):
        t0 = i * seg
        w = np.clip(1 - np.abs((t - t0 - seg * 0.5) / (seg * 0.75)), 0, 1) ** 0.8
        for f in ch:
            L += w * (_saw(f, t, -0.004) + _saw(f * 2, t, 0.003) * 0.35)
            R += w * (_saw(f, t, 0.005) + _saw(f * 2, t, -0.002) * 0.35)
    lfo = 0.5 + 0.5 * np.sin(2 * np.pi * t / 8.0)
    L = lp(L, 520) * (0.7 + 0.3 * lfo)
    R = lp(R, 560) * (0.7 + 0.3 * (1 - lfo))
    sub = np.sin(2 * np.pi * 36.71 * t) * (0.5 + 0.5 * np.sin(2 * np.pi * t / 4.0) ** 8) * 0.6
    wind_l = bp(noise(dur + xf), 300, 1200) * (0.5 + 0.5 * np.sin(2 * np.pi * t / 16.0)) * 0.18
    wind_r = bp(noise(dur + xf), 300, 1200) * (0.5 + 0.5 * np.cos(2 * np.pi * t / 16.0)) * 0.18
    bell = np.zeros_like(t)
    for tb in (6.0, 22.0):
        i = int(tb * SR)
        n = int(5.0 * SR)
        tt = t_axis(5.0)
        b = sum(a * np.sin(2 * np.pi * f * tt) for f, a in [(587.3, 1), (1174.6, 0.4), (1623.0, 0.25), (2349.0, 0.12)]) * np.exp(-tt * 0.9)
        bell[i:i + n] += b[: len(bell) - i] * 0.12
    st = np.stack([L * 0.5 + sub + wind_l + bell * 0.8, R * 0.5 + sub + wind_r + bell], axis=1)
    st[:, 0] = reverb(st[:, 0], 1.2, 0.25)[: len(t)]
    st[:, 1] = reverb(st[:, 1], 1.3, 0.25)[: len(t)]
    return seamless(st, int(dur * SR), int(xf * SR))


def music_combat():
    """Música de combate industrial (8 s a 120 ppm, estéreo, bucle): bombo,
    golpes metálicos, caja de ruido y bajo ostinato en re."""
    dur, xf = 8.0, 0.25
    n = int(dur * SR)
    t = t_axis(dur + xf)
    L = np.zeros_like(t)
    R = np.zeros_like(t)
    beat = 0.5
    kick = sweep(140, 42, 0.35, 18) * env(0.35, 0.001, 9)
    snare = mix(bp(noise(0.25), 900, 6000) * env(0.25, 0.001, 18), sweep(220, 160, 0.12, 20) * env(0.12, 0.001, 30) * 0.5)
    metal = sum(a * np.sin(2 * np.pi * f * t_axis(0.4)) for f, a in [(523, 1), (1187, 0.6), (1913, 0.4), (2771, 0.3)]) * env(0.4, 0.0005, 14)
    hat = hp(noise(0.06), 7000) * env(0.06, 0.0005, 70)

    def put(buf, x, at, g=1.0):
        i = int(at * SR)
        j = min(len(buf), i + len(x))
        buf[i:j] += x[: j - i] * g

    for b in range(16):
        tb = b * beat
        if b % 4 in (0, 2) or b in (7, 15):
            put(L, kick, tb)
            put(R, kick, tb)
        if b % 4 in (1, 3):
            put(L, snare, tb, 0.7)
            put(R, snare, tb, 0.8)
        if b in (3, 11):
            put(L, metal, tb + 0.25, 0.35)
        if b in (6, 14):
            put(R, metal, tb + 0.25, 0.35)
        for h in range(2):
            put(L if h == 0 else R, hat, tb + h * 0.25, 0.25)
    bass = np.zeros_like(t)
    notes = [36.71, 36.71, 43.65, 36.71, 32.70, 36.71, 38.89, 34.65]
    for k in range(32):
        f = notes[(k // 2) % len(notes)]
        tt = t_axis(0.24)
        put(bass, lp(_saw(f, tt) + _saw(f * 2, tt) * 0.4, 380) * env(0.24, 0.005, 6), k * 0.25)
    L += bass * 0.55
    R += bass * 0.55
    st = np.stack([np.tanh(L * 1.3), np.tanh(R * 1.3)], axis=1)
    return seamless(st, n, int(xf * SR))


def convertir_horneados(carpeta):
    """Remuestrea a 44100 Hz (mono, PCM 16) los WAV horneados del sintetizador original."""
    for f in sorted(glob.glob(os.path.join(carpeta, "*.wav"))):
        name = os.path.splitext(os.path.basename(f))[0]
        if name in GENERATED:
            continue
        sr, x = wavfile.read(f)
        x = x.astype(np.float64)
        if x.ndim == 2:
            x = x.mean(axis=1)
        x /= 32768.0 if np.max(np.abs(x)) > 2 else 1.0
        if sr != SR:
            x = signal.resample_poly(x, SR, sr)
        write_wav(os.path.join(OUT, name + ".wav"), np.clip(x, -1, 1))
        print("   (horneado)", name + ".wav", round(len(x) / SR, 2), "s")


def main():
    print("Generando audio en", os.path.abspath(OUT))
    save("hit_light", punch(False))
    save("hit_heavy", punch(True))
    save("block", block())
    save("step", step(), peak=0.6)
    save("throw", batarang(), peak=0.8)
    save("grapple", grapple())
    save("smoke", smoke(), peak=0.75)
    save("rain", rain_stereo(), loop=True, peak=0.7)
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
    save("gunshot", gunshot38(), peak=0.95)
    save("music_explore", music_explore(), loop=True, peak=0.8)
    save("music_combat", music_combat(), loop=True, peak=0.85)
    combate_cobblepot()
    if len(sys.argv) > 1:
        convertir_horneados(sys.argv[1])


if __name__ == "__main__":
    if sys.argv[1:] == ["--cobblepot"]:
        combate_cobblepot()   # solo los sonidos nuevos del combate (no toca el resto)
    else:
        main()
