"""Arte 2D de la Tierra para el Capítulo 1 (Pillow + NumPy, sin 3D ni Blender).

Uso:  python herramientas/generar_arte_tierra.py
Salida: assets/art/
  cielo_ocaso.png     cielo del desierto al atardecer (vuelo de pruebas)
  cielo_noche.png     cielo nocturno con estrellas y luna (lugar del impacto)
  desierto_lejos.png  mesetas lejanas en silueta (parallax, repetible)
  desierto_cerca.png  rocas y riscos cercanos (parallax, repetible)
  tierra.png          la Tierra vista desde la órbita (salida hacia Oa)
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "art")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(2007)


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


def fbm(h, w, octaves=6, base=4, seed=0, wrap=False):
    r = np.random.default_rng(seed)
    out = np.zeros((h, w))
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        n = base * 2 ** o
        cols = int(n * w / h) + 2
        g = r.standard_normal((n + 1, cols))
        if wrap:
            g[:, -2:] = g[:, :2]
        z = ndimage.zoom(g, (h / n, w / (g.shape[1] - 2 if wrap else g.shape[1] - 1)), order=3)[:h, :w]
        out += z * amp
        tot += amp
        amp *= 0.55
    out /= tot
    return (out - out.min()) / (out.max() - out.min() + 1e-9)


def stars(H, W, n, seed):
    r = np.random.default_rng(seed)
    s = np.zeros((H, W))
    for count, mag in ((n, 0.4), (n // 6, 0.8), (n // 40, 1.0)):
        ys = r.integers(0, H, count)
        xs = r.integers(0, W, count)
        s[ys, xs] = np.maximum(s[ys, xs], r.uniform(0.3, 1.0, count) * mag)
    big = ndimage.gaussian_filter(s * (s > 0.8), 1.8) * 7
    return np.clip(s + big, 0, 1)


# ------------------------------------------------------------------ cielos

def cielo_ocaso():
    W, H = 2048, 1152
    y = np.linspace(0, 1, H)[:, None]
    # de azul profundo arriba a naranja y rosa en el horizonte
    stops = [(0.0, "#141a3a"), (0.35, "#3b2e5a"), (0.6, "#9a4a5a"), (0.78, "#e0794a"), (0.9, "#f6b45a"), (1.0, "#ffd88a")]
    img = np.zeros((H, W, 3))
    for (a, ca), (b, cb) in zip(stops, stops[1:]):
        m = ((y >= a) & (y <= b)).astype(float)
        t = np.clip((y - a) / (b - a), 0, 1)
        img += m[..., None] * (hexc(ca) * (1 - t[..., None]) + hexc(cb) * t[..., None])
    # nubes alargadas iluminadas desde abajo
    n = fbm(H, W, 6, 3, 31)
    band = np.exp(-((y - 0.62) / 0.12) ** 2)
    cl = np.clip((n - 0.55) * 3.0, 0, 1) * band
    img = img * (1 - cl[..., None] * 0.55) + cl[..., None] * hexc("#ffb27a") * 0.55
    # sol bajo en el horizonte
    yy, xx = np.mgrid[0:H, 0:W]
    d = np.hypot(xx - W * 0.72, yy - H * 0.93) / H
    img += (np.exp(-(d / 0.05) ** 2) * 0.9 + np.exp(-(d / 0.25) ** 2) * 0.35)[..., None] * hexc("#ffe2a0")
    img += (stars(H, W, 900, 5) * np.clip(0.4 - y, 0, 1) * 1.6)[..., None]
    save(tileable(img), "cielo_ocaso.png")


def cielo_noche():
    W, H = 2048, 1152
    y = np.linspace(0, 1, H)[:, None]
    top, mid, bot = hexc("#03050d"), hexc("#0a1226"), hexc("#1c2238")
    t = y[..., None]
    img = np.where(t < 0.7, top * (1 - t / 0.7) + mid * (t / 0.7), mid * (1 - (t - 0.7) / 0.3) + bot * ((t - 0.7) / 0.3))
    img = np.broadcast_to(img, (H, W, 3)).copy()
    # vía láctea tenue en diagonal
    yy, xx = np.mgrid[0:H, 0:W]
    band = np.exp(-(((yy / H) - 0.15 - (xx / W) * 0.45) / 0.12) ** 2)
    n = fbm(H, W, 6, 4, 41)
    img += (band * n * 0.18)[..., None] * hexc("#9fb4ff")
    s = stars(H, W, 6000, 7) * (1 - y * 0.6)
    img = 1 - (1 - img) * (1 - s[..., None] * np.array([0.92, 0.95, 1.0]))
    # luna creciente
    d = np.hypot(xx - W * 0.2, yy - H * 0.2)
    moon = (d < 46).astype(float)
    cut = (np.hypot(xx - W * 0.2 - 20, yy - H * 0.2 + 8) < 44).astype(float)
    m = ndimage.gaussian_filter(np.clip(moon - cut, 0, 1), 1.0)
    img = img * (1 - m[..., None]) + m[..., None] * hexc("#f2efe0")
    img += np.exp(-((d / 140) ** 2))[..., None] * hexc("#3a4a70") * 0.35
    save(tileable(img), "cielo_noche.png")


# ------------------------------------------------------------------ desierto

def _ridge(W, base, amp, seed, plateaus=True):
    """Perfil repetible de mesetas: tramos planos con paredes casi verticales."""
    r = np.random.default_rng(seed)
    x = np.arange(W)
    h = np.full(W, base, float)
    k = 0
    while k < W:
        w = int(r.uniform(140, 420))
        top = base - r.uniform(0.25, 1.0) * amp if r.random() < 0.7 else base - r.uniform(0.0, 0.2) * amp
        h[k:k + w] = top
        k += w + int(r.uniform(60, 260))
    h = ndimage.gaussian_filter1d(h, 10 if plateaus else 40, mode="wrap")
    n = ndimage.gaussian_filter1d(r.standard_normal(W), 3, mode="wrap") * 4.0
    return h + n


def desierto(name, W, H, seed, base, amp, col, rim, strata):
    n = fbm(H, W, 6, 4, seed, wrap=True)
    prof = _ridge(W, base, amp, seed)
    yy = np.arange(H)[:, None]
    inside = (yy >= prof[None, :]).astype(float)
    inside = ndimage.gaussian_filter(inside, 0.8)
    depth = np.clip((yy - prof[None, :]) / 60.0, 0, 1)
    rgb = np.zeros((H, W, 3)) + hexc(col)
    # estratos horizontales de roca
    st = (np.sin(yy / H * strata * math.pi * 2 + n * 3.0) * 0.5 + 0.5)
    rgb *= (0.82 + 0.18 * st)[..., None]
    rgb *= (0.85 + 0.3 * n)[..., None]
    # borde superior iluminado por el cielo
    edge = np.clip(1 - (yy - prof[None, :]) / 10.0, 0, 1) * inside
    rgb = rgb * (1 - edge[..., None] * 0.6) + edge[..., None] * hexc(rim) * 0.6
    rgb *= (1.0 - depth * 0.25)[..., None]
    a = inside
    save(np.dstack([rgb, a]), name)


# ------------------------------------------------------------------ Tierra

def tierra():
    S = 1024
    yy, xx = np.mgrid[0:S, 0:S]
    cx = cy = S / 2
    r = S * 0.46
    dx, dy = (xx - cx) / r, (yy - cy) / r
    rr = dx * dx + dy * dy
    disk = rr <= 1.0
    z = np.sqrt(np.clip(1 - rr, 0, 1))
    n = fbm(S, S, 7, 3, 51)
    land = (n > 0.56).astype(float)
    land = ndimage.gaussian_filter(land, 1.2)
    ocean = hexc("#0d3f7a") * (0.7 + 0.3 * z[..., None])
    ground = hexc("#5a7a3a") * (1 - n[..., None] * 0.3) + hexc("#b49a62") * np.clip((n[..., None] - 0.66) * 3, 0, 1)
    col = ocean * (1 - land[..., None]) + ground * land[..., None]
    c = fbm(S, S, 6, 4, 52)
    clouds = np.clip((c - 0.5) * 2.6, 0, 1) ** 1.2
    col = col * (1 - clouds[..., None] * 0.85) + clouds[..., None] * 0.95
    # luz desde la izquierda arriba y terminador suave
    light = np.clip(-dx * 0.55 - dy * 0.35 + z * 0.75, 0, 1)
    col *= (0.08 + 0.92 * light)[..., None]
    # atmósfera
    rim = np.clip(1 - np.abs(np.sqrt(rr) - 1.0) / 0.05, 0, 1)
    glow = np.exp(-((np.sqrt(rr) - 1.0) / 0.04) ** 2) * (np.sqrt(rr) > 0.9)
    a = disk.astype(float)
    a = ndimage.gaussian_filter(a, 0.8)
    atm = hexc("#7ab8ff") * glow[..., None] * np.clip(light + 0.2, 0, 1)[..., None]
    rgb = col * a[..., None] + atm
    alpha = np.clip(a + glow * 0.8, 0, 1)
    save(np.dstack([rgb, alpha]), "tierra.png", (768, 768))


if __name__ == "__main__":
    print("Arte de la Tierra:")
    cielo_ocaso()
    cielo_noche()
    desierto("desierto_lejos.png", 2400, 520, 61, 300, 230, "#5a3a4a", "#ffb08a", 9)
    desierto("desierto_cerca.png", 2400, 460, 62, 220, 170, "#3a2620", "#ff9a6a", 5)
    tierra()
