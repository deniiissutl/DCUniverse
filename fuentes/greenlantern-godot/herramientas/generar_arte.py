"""Arte 2D de GREEN LANTERN (2012) con Pillow + NumPy (sin 3D ni Blender).

Uso:  python herramientas/generar_arte.py
Salida: assets/art/
  emblema.png      símbolo del Cuerpo (anillo con barras), blanco y verde
  glow.png         halo radial suave para brillos aditivos
  espacio.png      fondo del Sector 2814: estrellas y nebulosa verde-turquesa
  oa_lejos.png     siluetas monumentales de Oa con la Batería Central
  oa_ciudad.png    las mismas siluetas sin la Batería (Capítulo 2)
  oa_cerca.png     torres cercanas con ventanales verdes (parallax)
  planeta.png      luna/planeta lejano para el circuito de vuelo
Todo se pinta con supermuestreo x3 y se reduce con LANCZOS.
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "art")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(2814)
SS = 3


def tileable(arr, band=320):
    """Funde el borde derecho con el izquierdo para que la imagen se repita sin costura."""
    import numpy as _np
    a = arr.astype(_np.float32)
    w = a.shape[1]
    out = a.copy()
    for i in range(band):
        t = (i + 1) / band
        t = t * t * (3 - 2 * t)
        out[:, w - band + i] = a[:, w - band + i] * (1 - t) + a[:, band - 1 - i] * t
    return out.clip(0, 255).astype(arr.dtype)


def save(arr, name, size=None):
    arr = np.clip(arr, 0, 1)
    im = Image.fromarray((arr * 255).astype(np.uint8), "RGBA" if arr.shape[2] == 4 else "RGB")
    if size:
        im = im.resize(size, Image.LANCZOS)
    im.save(os.path.join(OUT, name), optimize=True)
    print("  ", name, im.size)


def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0


def fbm(h, w, octaves=6, base=4, seed=0):
    r = np.random.default_rng(seed)
    out = np.zeros((h, w))
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        n = base * 2 ** o
        g = r.standard_normal((n + 1, int(n * w / h) + 2))
        z = ndimage.zoom(g, (h / n, w / (g.shape[1] - 1)), order=3)[:h, :w]
        out += z * amp
        tot += amp
        amp *= 0.55
    out /= tot
    return (out - out.min()) / (out.max() - out.min() + 1e-9)


# ------------------------------------------------------------------ emblema

def emblema():
    S = 512 * SS
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = S / 2
    R = S * 0.46
    d.ellipse([c - R, c - R, c + R, c + R], fill=(245, 255, 247, 255))
    g = (24, 170, 74, 255)
    # anillo central
    r1, r2 = S * 0.2, S * 0.11
    d.ellipse([c - r1, c - r1, c + r1, c + r1], fill=g)
    d.ellipse([c - r2, c - r2, c + r2, c + r2], fill=(245, 255, 247, 255))
    # barras superior e inferior
    bw, bh, off = S * 0.62, S * 0.075, S * 0.27
    for s in (-1, 1):
        y = c + s * off
        d.rectangle([c - bw / 2, y - bh / 2, c + bw / 2, y + bh / 2], fill=g)
        # columnas que unen barra y anillo
        d.rectangle([c - S * 0.1, min(y, c + s * r1 * 0.6), c - S * 0.055, max(y, c + s * r1 * 0.6)], fill=g)
        d.rectangle([c + S * 0.055, min(y, c + s * r1 * 0.6), c + S * 0.1, max(y, c + s * r1 * 0.6)], fill=g)
    d.ellipse([c - r2, c - r2, c + r2, c + r2], fill=(245, 255, 247, 255))
    im = im.resize((512, 512), Image.LANCZOS)
    im.save(os.path.join(OUT, "emblema.png"), optimize=True)
    print("   emblema.png", im.size)
    # versión solo-símbolo (verde sobre transparente) para iconos
    a = np.asarray(im).astype(float) / 255
    green = (a[..., 1] > 0.5) & (a[..., 0] < 0.4)
    sym = np.zeros_like(a)
    sym[..., :3] = 1.0
    sym[..., 3] = green * a[..., 3]
    save(sym, "simbolo.png")


def glow():
    S = 256
    yy, xx = np.mgrid[0:S, 0:S]
    r = np.hypot(xx - S / 2 + 0.5, yy - S / 2 + 0.5) / (S / 2)
    a = np.clip(1 - r, 0, 1) ** 2.2
    arr = np.dstack([np.ones((S, S)), np.ones((S, S)), np.ones((S, S)), a])
    save(arr, "glow.png")


# ------------------------------------------------------------------ espacio

def espacio():
    W, H = 2048, 1152
    n1 = fbm(H, W, 7, 3, 11)
    n2 = fbm(H, W, 6, 2, 12)
    n3 = fbm(H, W, 5, 5, 13)
    base = np.zeros((H, W, 3))
    deep = hexc("#020a08")
    base[:] = deep
    yy = np.linspace(0, 1, H)[:, None]
    # nebulosa: verde Oa y turquesa con filamentos violáceos tenues
    neb = np.clip((n1 - 0.45) * 2.4, 0, 1) ** 1.6
    neb2 = np.clip((n2 - 0.5) * 2.6, 0, 1) ** 1.8
    fil = np.clip((n3 - 0.62) * 4, 0, 1)
    base += neb[..., None] * hexc("#0f6b45") * 0.9
    base += neb2[..., None] * hexc("#0b4f63") * 0.8
    base += (neb * fil)[..., None] * hexc("#8fffc0") * 0.35
    base += (neb2 * (1 - n1))[..., None] * hexc("#3a1f5c") * 0.35
    base *= (0.75 + 0.25 * (1 - yy))[..., None]
    # estrellas
    stars = np.zeros((H, W))
    for count, mag in ((5200, 0.35), (900, 0.7), (140, 1.0)):
        ys = rng.integers(0, H, count)
        xs = rng.integers(0, W, count)
        stars[ys, xs] = np.maximum(stars[ys, xs], rng.uniform(0.3, 1.0, count) * mag)
    big = ndimage.gaussian_filter(stars * (stars > 0.8), 2.2) * 9
    stars = np.clip(stars + big, 0, 1)
    tint = np.dstack([stars * 0.9, stars, stars * 0.95])
    base = 1 - (1 - base) * (1 - tint)
    save(tileable(base), "espacio.png")


# ------------------------------------------------------------------ Oa

def _tower_shapes(d, W, H, x, w, h, k, col, lights, rng_):
    """Torre monumental de Oa: tramos escalonados, aguja y anillos flotantes."""
    P = lambda pts: [(p[0] * k, p[1] * k) for p in pts]
    top = H - h
    # zócalo ancho
    bh = h * rng_.uniform(0.18, 0.28)
    d.polygon(P([(x - w * 0.75, H), (x - w * 0.62, H - bh), (x + w * 0.62, H - bh), (x + w * 0.75, H)]), fill=col)
    # fuste con dos retranqueos
    t1 = H - bh - (h - bh) * 0.45
    d.polygon(P([(x - w * 0.42, H - bh), (x - w * 0.36, t1), (x + w * 0.36, t1), (x + w * 0.42, H - bh)]), fill=col)
    t2 = t1 - (h - bh) * 0.32
    d.polygon(P([(x - w * 0.27, t1), (x - w * 0.22, t2), (x + w * 0.22, t2), (x + w * 0.27, t1)]), fill=col)
    # aguja
    d.polygon(P([(x - w * 0.14, t2), (x, top), (x + w * 0.14, t2)]), fill=col)
    # anillo flotante alrededor del fuste
    if rng_.random() < 0.6:
        ry = w * 0.12
        yy = t1 + (H - bh - t1) * rng_.uniform(0.2, 0.6)
        d.ellipse(P([(x - w * 0.62, yy - ry), (x + w * 0.62, yy + ry)]), outline=col, width=max(2, int(w * 0.06 * k)))
    if lights is not None:
        for i in range(int((H - bh - t2) / 22)):
            y = t2 + 14 + i * 22
            if y > H - bh - 8:
                break
            half = (w * 0.22) if y < t1 else (w * 0.36)
            if rng_.random() < 0.5:
                ww = half * rng_.uniform(0.25, 0.7)
                lights.append((x - ww, y, x + ww, y + 4))


def oa(name, W, H, seed, n, hmin, hmax, col, light_alpha, battery=False):
    r = np.random.default_rng(seed)
    k = SS
    im = Image.new("RGBA", (W * k, H * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    lights = []
    xs = np.sort(r.uniform(0, W, n))
    for x in xs:
        h = r.uniform(hmin, hmax)
        w = h * r.uniform(0.18, 0.32)
        _tower_shapes(d, W, H, x, w, h, k, col, lights, r)
        # copia desplazada para que el mosaico enlace en los bordes
        if x < w:
            _tower_shapes(d, W, H, x + W, w, h, k, col, [], r)
        if x > W - w:
            _tower_shapes(d, W, H, x - W, w, h, k, col, [], r)
    # base continua (plataforma de la ciudad)
    d.rectangle([0, (H - 30) * k, W * k, H * k], fill=col)
    if battery:
        # Batería Central: el farol clásico del Cuerpo, mismo perfil que la
        # clase Battery de cap02.gd. Zócalo escalonado, pedestal, cuerpo redondo
        # con una gran lente, asas, cuello con bandas y el emblema arriba.
        cx = W * 0.5
        b0 = H - 30
        bs = 0.84  # escala del perfil para que el emblema quepa en la imagen
        P = lambda pts: [((cx + p[0] * bs) * k, (b0 + p[1] * bs) * k) for p in pts]
        E = lambda x, y, r: [(cx + (x - r) * bs) * k, (b0 + (y - r) * bs) * k, (cx + (x + r) * bs) * k, (b0 + (y + r) * bs) * k]
        tp = lambda y0, y1, w0, w1: d.polygon(P([(-w1, y1), (-w0, y0), (w0, y0), (w1, y1)]), fill=col)
        tp(-40, 0, 300, 330)
        tp(-80, -40, 250, 275)
        tp(-115, -80, 200, 215)
        tp(-165, -115, 140, 190)
        tp(-215, -165, 110, 110)
        tp(-245, -215, 150, 150)
        cy, rb = -385, 150
        d.ellipse(E(0, cy, rb), fill=col)
        for s_ in (-1, 1):
            d.line(P([(s_ * 100, cy - 100), (s_ * 200, cy - 100), (s_ * 200, cy + 80), (s_ * 100, cy + 80)]), fill=col, width=int(20 * bs * k), joint="curve")
        tp(cy - rb - 10, cy - rb + 20, 150, 150)
        tp(cy - rb - 60, cy - rb - 10, 105, 105)
        tp(cy - rb - 78, cy - rb - 60, 125, 125)
        top = cy - rb - 78
        tp(top - 36, top, 70, 118)
        tp(top - 52, top - 36, 22, 22)
        tp(top - 70, top - 52, 82, 82)
        ey = top - 70 - 48
        tp(ey - 66, ey - 48, 82, 82)
        d.ellipse(E(0, ey, 52), outline=col, width=int(16 * bs * k))
        # lente: disco luminoso en el centro del cuerpo
        d.ellipse(E(0, cy, 112), fill=(20, 120, 70, 255))
    arr = np.asarray(im).astype(float) / 255
    a = arr[..., 3].copy()
    rgb = arr[..., :3].copy()
    # degradado vertical: base más oscura, cimas con bruma verde
    yy = np.linspace(0, 1, H * k)[:, None]
    rgb = rgb * (0.65 + 0.55 * (1 - yy))[..., None]
    rgb += (hexc("#1d8a55") * 0.22) * (1 - yy)[..., None] ** 2
    # luz de contorno verde en los bordes superiores (de la Batería)
    edge = a - ndimage.shift(a, (6, 0), order=0)
    edge = np.clip(edge, 0, 1)
    rgb += edge[..., None] * hexc("#5dffa0") * 0.55
    # ventanales
    L = Image.new("L", (W * k, H * k), 0)
    dl = ImageDraw.Draw(L)
    for (x0, y0, x1, y1) in lights:
        dl.rectangle([x0 * k, y0 * k, x1 * k, y1 * k], fill=255)
    lm = np.asarray(L).astype(float) / 255 * a
    lg = ndimage.gaussian_filter(lm, 4 * k)
    rgb += lm[..., None] * hexc("#9dffc4") * light_alpha + lg[..., None] * hexc("#2cff7a") * light_alpha * 2.2
    if battery:
        cx, cy = W * 0.5 * k, (H - 30 - 385 * 0.84) * k
        yy2, xx2 = np.mgrid[0:H * k, 0:W * k]
        rr = np.hypot((xx2 - cx) / (94 * k), (yy2 - cy) / (94 * k))
        core = np.clip(1.2 - rr, 0, 1) ** 1.4
        rgb += core[..., None] * hexc("#c9ffd9") * 1.2
        halo = np.exp(-(rr / 1.6) ** 2)
        rgb += halo[..., None] * hexc("#2bff83") * 0.45
        a = np.maximum(a, np.clip(halo * 0.5, 0, 1))
    out = np.dstack([rgb, a])
    out = np.clip(out, 0, 1)
    im2 = Image.fromarray((out * 255).astype(np.uint8), "RGBA").resize((W, H), Image.LANCZOS)
    im2.save(os.path.join(OUT, name), optimize=True)
    print("  ", name, im2.size)


def planeta():
    S = 512 * 2
    yy, xx = np.mgrid[0:S, 0:S]
    c = S / 2
    r = np.hypot(xx - c, yy - c) / (S * 0.46)
    a = np.clip((1 - r) * 60, 0, 1)
    n = fbm(S, S, 6, 4, 31)
    bands = 0.5 + 0.5 * np.sin((yy / S) * 18 + n * 6)
    col = hexc("#1b5e5a") * (0.5 + 0.5 * bands)[..., None] + hexc("#7fd6b0") * (n ** 3)[..., None] * 0.6
    # sombreado esférico: luz desde arriba-izquierda
    nz = np.sqrt(np.clip(1 - r ** 2, 0, 1))
    lx, ly = (xx - c) / (S * 0.46), (yy - c) / (S * 0.46)
    lam = np.clip(-0.55 * lx - 0.5 * ly + 0.65 * nz, 0, 1)
    col = col * (0.12 + 0.95 * lam)[..., None]
    atm = np.clip(1 - np.abs(r - 0.985) * 25, 0, 1)
    col += atm[..., None] * hexc("#7dffc8") * 0.6
    a = np.maximum(a, atm * 0.8)
    save(np.dstack([col, a]), "planeta.png", (512, 512))


if __name__ == "__main__":
    print("Arte en", os.path.abspath(OUT))
    emblema()
    glow()
    espacio()
    oa("oa_lejos.png", 2400, 760, 1, 26, 260, 640, (8, 34, 26, 255), 0.2, battery=True)
    # mismo horizonte sin la Batería (Capítulo 2: allí es un objeto del nivel)
    oa("oa_ciudad.png", 2400, 760, 1, 26, 260, 640, (8, 34, 26, 255), 0.2)
    oa("oa_cerca.png", 2400, 620, 2, 12, 300, 560, (4, 16, 12, 255), 0.75)
    planeta()
