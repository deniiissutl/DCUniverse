"""Efectos y música sintetizados para GREEN LANTERN (2012).

Uso:  python herramientas/generar_audio.py           (todo)
      python herramientas/generar_audio.py capas     (solo música por capas y ambientes)
      python herramientas/generar_audio.py aerodromo (solo el ambiente de Ferris Aircraft)
Salida: assets/audio/*.wav (efectos cortos) y *.ogg (bucles largos, con ffmpeg).
        assets/musica/provisional/<tema>_<sección>_<capa>.ogg (capas sincronizadas
        de la banda sonora, ver docs/BANDA_SONORA.md) y amb_<nombre>.ogg (ambientes).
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


def to_ogg(wav_path, calidad=4, rate=None):
    ff = shutil.which("ffmpeg")
    if not ff:
        print("   (sin ffmpeg: se deja el .wav)")
        return
    ogg = wav_path[:-4] + ".ogg"
    extra = ["-ar", str(rate)] if rate else []
    subprocess.run([ff, "-y", "-loglevel", "error", "-i", wav_path, *extra, "-c:a", "libvorbis", "-q:a", str(calidad), ogg], check=True)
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


# ------------------------------------------------------- banda sonora por capas
# Placeholders de la banda sonora (docs/BANDA_SONORA.md). Cada tema se compone por
# secciones y cada sección se exporta en capas (stems) de la misma duración, que el
# juego suena juntas con AudioStreamSynchronized y sube o baja según la intensidad.
# Todo se suma de forma circular (notas, reverberación) para que el bucle no tenga
# costura: el final enlaza con el principio sin fundidos.

PROV = os.path.join(os.path.dirname(__file__), "..", "assets", "musica", "provisional")
NOTA = {"D": 146.83, "Eb": 155.56, "F": 174.61, "G": 98.0, "A": 110.0, "Bb": 116.54, "C": 130.81}


def _acordes(cifrado):
    """'Dm Bb F C' -> [(raíz Hz, 'm' o '')]."""
    out = []
    for c in cifrado.split():
        menor = c.endswith("m")
        out.append((NOTA[c[:-1] if menor else c], "m" if menor else ""))
    return out


def _sumar(buf, i0, sig, gl, gr):
    """Suma una nota estéreo con vuelta al principio si pasa del final del bucle."""
    n = len(buf)
    i0 %= n
    m = min(len(sig), n - i0)
    buf[i0:i0 + m, 0] += sig[:m] * gl
    buf[i0:i0 + m, 1] += sig[:m] * gr
    if m < len(sig):
        _sumar(buf, 0, sig[m:], gl, gr)


def _voz(f, d, a=0.06, r=None):
    """Voz solista (metal/cuerdas sintéticas): armónicos que decaen y vibrato suave."""
    tt = t(d)
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * tt) * np.minimum(1, tt / 0.4)
    ph = 2 * np.pi * f * np.cumsum(vib) / SR
    x = sum(np.sin(k * ph) / k ** 1.3 for k in range(1, 7))
    return x * env(len(tt), a, r if r is not None else d, 1.6)


def _paso_bajo(x, corte):
    fr = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1 / np.sqrt(1 + (fr / corte) ** 4)
    return np.stack([np.fft.irfft(np.fft.rfft(x[:, i]) * g, len(x)) for i in range(2)], 1)


def componer(bpm, cifrado, drums=True, intensity=1.0, motivo=None, arp_div=3):
    """Una sección en capas: base (pad), pulso (bajo), ritmo (percusión), brillo
    (arpegio) y melodia (motivo del tema). Devuelve {capa: array (n, 2)}."""
    prog = _acordes(cifrado)
    beat = 60 / bpm
    bars = len(prog)
    n = int(round(SR * bars * 4 * beat))
    st = {k: np.zeros((n, 2)) for k in ("base", "pulso", "ritmo", "brillo", "melodia")}
    kick = sweep(120, 40, 0.35) * env(int(SR * 0.35), 0.001, 0.3, 2.5)
    for b, (root, quality) in enumerate(prog):
        third = root * (2 ** (3 / 12) if quality == "m" else 2 ** (4 / 12))
        fifth = root * 2 ** (7 / 12)
        s0 = int(round(SR * b * beat * 4))
        # el pad de cada compás se solapa con el siguiente (legato): sin el hueco de
        # volumen en cada barra que hacía sonar entrecortado el lecho armónico
        solape = 0.8
        seg = t(beat * 4 + solape)
        e = np.minimum(1, seg / 0.35) * np.clip((seg[-1] - seg) / (solape + 0.35), 0, 1) ** 0.7
        pad = 0
        for f, det in ((root * 2, 0.6), (third * 2, -0.5), (fifth * 2, 0.4), (root * 4, -0.3)):
            pad = pad + np.sin(2 * np.pi * (f + det) * seg + 0.3 * np.sin(2 * np.pi * 0.3 * seg))
            pad = pad + 0.35 * np.sin(2 * np.pi * (f * 2 + det) * seg)
        _sumar(st["base"], s0, pad * e, 0.06, 0.054)
        for k in range(8):
            # bajo ligado: ataque suave y caída corta, sin chasquido entre corcheas
            ln = int(SR * beat / 2)
            qt = np.arange(ln) / SR
            f = root / 2 if k % 4 != 3 else fifth / 2
            v = (2 * ((f * qt) % 1) - 1) * env(ln, 0.012, beat / 2, 1.2)
            _sumar(st["pulso"], s0 + int(SR * k * beat / 2), v, 0.08 * intensity, 0.08 * intensity)
        arp = [root * 4, third * 4, fifth * 4, root * 8, fifth * 4, third * 4]
        for k in range(4 * arp_div):
            ln = int(SR * beat / arp_div)
            v = np.sin(2 * np.pi * arp[k % len(arp)] * np.arange(ln) / SR) * env(ln, 0.003, beat / arp_div, 3)
            pan = 0.5 + 0.4 * np.sin(k)
            _sumar(st["brillo"], s0 + int(SR * k * beat / arp_div), v, 0.035 * (1 - pan) * intensity, 0.035 * pan * intensity)
        if drums:
            for k in range(4):
                q0 = s0 + int(SR * k * beat)
                if k in (0, 2):
                    _sumar(st["ritmo"], q0, kick, 0.32 * intensity, 0.32 * intensity)
                else:
                    ln = int(SR * 0.25)
                    sn = hp(noise(0.25), 1500) * env(ln, 0.001, 0.18, 3) + sweep(220, 160, 0.25) * env(ln, 0.001, 0.1, 3) * 0.5
                    _sumar(st["ritmo"], q0, sn, 0.12 * intensity, 0.12 * intensity)
                for h in range(2):
                    ln = int(SR * 0.05)
                    hh = hp(noise(0.05), 7000) * env(ln, 0.001, 0.04, 3)
                    _sumar(st["ritmo"], q0 + int(SR * h * beat / 2), hh, 0.04, 0.05)
        if motivo:
            grado = {"r": root * 2, "3": third * 2, "5": fifth * 2, "8": root * 4}
            for off, dur, g in motivo:
                v = _voz(grado[g], dur * beat * 0.95)
                _sumar(st["melodia"], s0 + int(SR * off * beat), v, 0.045, 0.05)
    # bajo y pad más cálidos (paso bajo por FFT: circular, no rompe el bucle)
    st["pulso"] = _paso_bajo(st["pulso"], 1100)
    st["base"] = _paso_bajo(st["base"], 5000)
    # reverberación sencilla (ecos cruzados), circular para no romper el bucle
    for x in st.values():
        for dl, g in ((0.11, 0.25), (0.23, 0.18), (0.37, 0.12)):
            k = int(SR * dl)
            x[:, 0] += np.roll(x[:, 1], k) * g
            x[:, 1] += np.roll(x[:, 0], k) * g
    return st


def exportar_tema(tema, secciones, capas):
    """secciones = {nombre: dict de componer()}; misma ganancia para todo el tema
    para que las capas y las secciones conserven su equilibrio."""
    os.makedirs(PROV, exist_ok=True)
    pico = max(np.abs(sum(st[c] for c in capas)).max() for st in secciones.values())
    for sec, st in secciones.items():
        for c in capas:
            x = np.clip(st[c] / pico * 0.8, -1, 1)
            path = os.path.join(PROV, "%s_%s_%s.wav" % (tema, sec, c))
            with wave.open(path, "wb") as w:
                w.setnchannels(2)
                w.setsampwidth(2)
                w.setframerate(SR)
                w.writeframes((x * 32767).astype(np.int16).tobytes())
            print("  ", os.path.basename(path))
            to_ogg(path, 1, 32000)  # las capas suenan juntas: calidad baja basta y la web pesa menos


def _ruido_banda(d, f0, f1, canales=2):
    """Ruido filtrado en frecuencia (FFT): es periódico, así que enlaza sin costura."""
    n = int(SR * d)
    out = []
    for _ in range(canales):
        spec = np.fft.rfft(rng.standard_normal(n))
        fr = np.fft.rfftfreq(n, 1 / SR)
        spec *= ((fr >= f0) & (fr <= f1)).astype(float)
        out.append(np.fft.irfft(spec, n))
    return np.stack(out, 1)


def _seno(f, d):
    """Seno con un número entero de ciclos en d segundos (bucle exacto)."""
    f = round(f * d) / d
    return np.sin(2 * np.pi * f * t(d))


def ambiente(nombre, d=24.0):
    tt = t(d)
    if nombre == "oa":      # zumbido de la Batería, aire de catedral y destellos
        x = _ruido_banda(d, 180, 900) * 0.25
        hum = (_seno(55, d) + 0.5 * _seno(110, d) + 0.25 * _seno(165, d)) * (0.8 + 0.2 * _seno(1 / 6, d))
        x += np.stack([hum, hum], 1) * 0.35
        for k in range(6):
            i0 = int(rng.uniform(0, len(tt)))
            ln = int(SR * 2.5)
            f = [1318.5, 1567.98, 1975.53, 2349.3][k % 4]
            v = np.sin(2 * np.pi * f * np.arange(ln) / SR) * env(ln, 0.01, 2.4, 2) * 0.12
            buf = np.zeros((len(tt), 2))
            _sumar(buf, i0, v, 0.4 + 0.1 * k % 3, 0.6 - 0.1 * k % 3)
            x += buf
    elif nombre == "espacio":   # dron grave que respira
        x = _ruido_banda(d, 30, 260) * 0.5
        dr = (_seno(41.25, d) + 0.6 * _seno(61.875, d)) * (0.6 + 0.4 * _seno(1 / 8, d))
        x += np.stack([dr, dr * 0.95], 1) * 0.5
    else:                        # korugar: viento seco y la ciudad vigilada de fondo
        x = _ruido_banda(d, 300, 1600) * np.stack([0.6 + 0.4 * _seno(1 / 12, d), 0.6 + 0.4 * _seno(1 / 8, d)], 1)
        city = _seno(60, d) * 0.3 + _seno(120, d) * 0.12
        x += np.stack([city, city], 1)
        sir = _seno(440, d) * (0.5 + 0.5 * _seno(1 / 3, d)) * np.maximum(0, _seno(1 / 12, d)) ** 3 * 0.05
        x += np.stack([sir * 0.5, sir], 1)
    x = x / (np.abs(x).max() + 1e-9) * 0.6
    os.makedirs(PROV, exist_ok=True)
    path = os.path.join(PROV, "amb_%s_principal_base.wav" % nombre)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    print("  ", os.path.basename(path))
    to_ogg(path, 1, 32000)


def _en_bucle(buf, i0, sig, gl, gr):
    """Suma un sonido corto; lo que pasa del final entra por el principio (bucle sin costura)."""
    idx = (i0 + np.arange(len(sig))) % len(buf)
    buf[idx, 0] += sig * gl
    buf[idx, 1] += sig * gr


def ambiente_aerodromo(d=36.0):
    """Ferris Aircraft en tres capas sincronizadas: viento (base), motores lejanos (pulso) y
    taller con la radio de fondo (brillo). Generador propio: no altera el azar de lo demás."""
    r = np.random.default_rng(707)
    n = len(t(d))

    def banda(f0, f1):
        fr = np.fft.rfftfreq(n, 1 / SR)
        # bordes suaves: con un corte recto el viento silba
        g = np.exp(-(np.clip(f0 - fr, 0, None) / (f0 * 0.35)) ** 2) * np.exp(-(np.clip(fr - f1, 0, None) / (f1 * 0.4)) ** 2)
        return np.stack([np.fft.irfft(np.fft.rfft(r.standard_normal(n)) * g, n) for _ in range(2)], 1)

    def uno(x):
        return x / (np.abs(x).max() + 1e-9)

    col = lambda x: x[:, None]
    # viento: dos bandas con rachas que no coinciden
    viento = uno(banda(90, 420)) * col(0.55 + 0.3 * _seno(1 / 12, d) + 0.15 * _seno(1 / 7.2, d))
    viento += uno(banda(500, 1500)) * col(np.clip(0.25 + 0.4 * _seno(1 / 9, d) * _seno(1 / 18, d), 0, 1)) * 0.5
    # motores: ralentí de turbina con batido y un avión que pasa una vez por bucle
    grave = sum(a * _seno(f, d) for f, a in ((62, 0.5), (63.1, 0.4), (124, 0.22), (187, 0.1)))
    motores = uno(banda(60, 300)) * 0.5 + col(grave * (0.75 + 0.25 * _seno(1 / 6, d))) * 0.35
    motores += uno(banda(1500, 2600)) * col(0.05 + 0.03 * _seno(1 / 4.5, d))
    paso = np.exp(-(((np.arange(n) / SR) - d * 0.55) / 4.2) ** 2)
    motores += uno(banda(110, 900)) * col(paso) * 0.8
    # taller: golpes de llave, compresor y ráfagas de radio ilegibles
    taller = uno(banda(120, 260)) * col(np.clip(_seno(1 / 18, d), 0, 1)) * 0.12
    for _ in range(9):
        i0 = int(r.uniform(0, n))
        ln = int(SR * 0.9)
        x = np.arange(ln) / SR
        f = r.choice([410.0, 620.0, 880.0])
        s = sum(np.sin(2 * np.pi * f * k * x) * a for k, a in ((1, 1.0), (2.76, 0.5), (5.4, 0.25))) * np.exp(-x * 9)
        for eco in range(3):
            _en_bucle(taller, i0 + int(eco * SR * 0.16), s * 0.4 ** eco, 0.16 + 0.05 * (eco % 2), 0.2 - 0.05 * (eco % 2))
    for i in range(5):
        i0 = int((i + r.uniform(0.1, 0.7)) * n / 5)
        ln = int(SR * r.uniform(1.0, 2.0))
        x = np.arange(ln) / SR
        # voz de radio sin palabras: portadora en dientes de sierra con sílabas al azar
        sil = np.interp(x, np.arange(0, x[-1] + 0.2, 0.13), r.uniform(0, 1, len(np.arange(0, x[-1] + 0.2, 0.13)))) ** 2
        voz = np.sign(np.sin(2 * np.pi * np.cumsum(105 + 25 * sil) / SR)) * sil + r.standard_normal(ln) * 0.35
        esp = np.fft.rfft(voz)
        fr = np.fft.rfftfreq(ln, 1 / SR)
        voz = np.fft.irfft(esp * ((fr > 450) & (fr < 2300)), ln)
        voz *= np.minimum(1, np.minimum(x, x[-1] - x) / 0.04) / (np.abs(voz).max() + 1e-9)
        _en_bucle(taller, i0, voz, 0.11, 0.07)
    os.makedirs(PROV, exist_ok=True)
    for capa, x, pico in (("base", viento, 0.42), ("pulso", motores, 0.5), ("brillo", taller, 0.42)):
        x = uno(x) * pico
        path = os.path.join(PROV, "amb_aerodromo_principal_%s.wav" % capa)
        with wave.open(path, "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes((x * 32767).astype(np.int16).tobytes())
        print("  ", os.path.basename(path), "costura", round(float(np.abs(x[0] - x[-1]).max()), 4))
        to_ogg(path, 1, 32000)


# Motivo del anillo: quinta ascendente y vuelta a la raíz (base de todos los temas).
MOTIVO_A = [(0, 2, "r"), (2, 1, "5"), (3, 1, "8")]
MOTIVO_B = [(0, 3, "3"), (3, 1, "5")]
MOTIVO_LENTO = [(0, 4, "5")]


def banda_sonora():
    print("Banda sonora por capas en", os.path.abspath(PROV))
    todas = ["base", "pulso", "ritmo", "brillo", "melodia"]
    sin_ritmo = ["base", "pulso", "brillo", "melodia"]
    exportar_tema("exploracion", {
        "a": componer(80, "F Am Bb C F Am Bb C", drums=False, intensity=0.6, motivo=MOTIVO_LENTO),
        "b": componer(80, "Dm Bb F C Gm Bb C C", drums=False, intensity=0.6, motivo=MOTIVO_B, arp_div=2),
    }, sin_ritmo)
    exportar_tema("entrenamiento", {
        "a": componer(112, "Bb F C Dm Bb F C C", motivo=MOTIVO_A),
        "b": componer(112, "Gm Eb Bb F Gm Eb F F", motivo=MOTIVO_B, arp_div=2),
    }, todas)
    exportar_tema("tension", {
        "principal": componer(92, "Dm Eb Dm C Dm Eb Bb A", intensity=0.6, motivo=MOTIVO_LENTO, arp_div=2),
    }, todas)
    exportar_tema("combate", {
        "a": componer(128, "Dm Bb F C Dm Bb Gm A", motivo=MOTIVO_A),
        "b": componer(128, "Gm Eb Bb F Gm Eb A A", motivo=MOTIVO_B),
    }, todas)
    exportar_tema("crisis", {
        "principal": componer(140, "Dm Dm Bb A Gm Bb A A", intensity=1.2, motivo=MOTIVO_A),
    }, todas)
    exportar_tema("cierre", {
        "principal": componer(72, "Bb F Gm Eb Bb F Eb F", drums=False, intensity=0.5, motivo=MOTIVO_LENTO, arp_div=2),
    }, sin_ritmo)
    for amb in ("oa", "espacio", "korugar"):
        ambiente(amb)
    ambiente_aerodromo()


if __name__ == "__main__":
    import sys
    if len(sys.argv) > 1 and sys.argv[1] == "aerodromo":
        ambiente_aerodromo()
        sys.exit()
    solo_capas = len(sys.argv) > 1 and sys.argv[1] == "capas"
    D, Bb, F, C, A, G = 146.83, 116.54, 174.61, 130.81, 110.0, 98.0
    if not solo_capas:
        print("Audio en", os.path.abspath(OUT))
        for fn in (construct, punch, hammer, slash, shield, block, shot, blast, enemy_shot, hurt, explode, whoosh,
                   ui_move, ui_ok, ring_pick, alarm, stomp, beam, adapt, win):
            fn()
        # D menor heroico / épico (Dm - Bb - F - C)
        music("musica_menu", 84, 8 * 4 * 60 / 84, [(D, "m"), (Bb, ""), (F, ""), (C, "")], drums=False, intensity=0.6)
        music("musica_combate", 128, 16 * 4 * 60 / 128, [(D, "m"), (Bb, ""), (F, ""), (C, ""), (D, "m"), (Bb, ""), (G, "m"), (A, "")])
        music("musica_jefe", 140, 16 * 4 * 60 / 140, [(D, "m"), (D, "m"), (Bb, ""), (A, ""), (G, "m"), (Bb, ""), (A, ""), (A, "")], intensity=1.2)
    banda_sonora()
