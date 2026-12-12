"""Kit de retratos neo-noir (512 x 512) con volumen real.

Cada retrato se construye sobre un mapa de alturas (relieve) en unidades de
CinePortrait (200 x 200): la cara se esculpe sumando volúmenes (cráneo,
arcos superciliares, cuencas, nariz, pómulos, labios, mentón...), se calculan
las normales y se ilumina con una luz principal fría-cálida arriba a la
izquierda, relleno muy bajo (claroscuro de novela negra), dispersión
subsuperficial cálida en el terminador, luz de contorno verde del anillo
#59F08A por la derecha y un hilo verde pálido #C8F5D2 por la izquierda.
Copia del kit de Batman (fuentes/batman-godot/herramientas/retratos_kit.py)
con la paleta de Green Lantern (retratos_lienzo.py).

El pelo, las cejas, el bigote y la piel del cuello del abrigo se dibujan
mechón a mechón; la ropa lleva tejido, pliegues y botones con relieve.
Todo el ruido es determinista (semilla fija): los fotogramas base / habla /
parpadeo solo difieren en ojos y boca, así que se guardan como recortes.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

sys.path.insert(0, os.path.dirname(__file__))
import retratos_lienzo as g  # noqa: E402

STEEL = g.STEEL
GOLD = g.GOLD
hexc = g.hexc
Q = float(os.environ.get("RETRATO_Q", "3"))


def _norm(v):
    v = np.array(v, float)
    return v / np.linalg.norm(v)


LIGHT = _norm([-0.6, -0.62, 0.55])      # x derecha, y abajo, z hacia el espectador
HALF = _norm(LIGHT + np.array([0, 0, 1.0]))


# ------------------------------------------------------------------ lienzo

class Cv(g.Canvas):
    """Lienzo de 200 x 200 unidades con mapa de alturas y ruido determinista."""

    def __init__(self, seed=1):
        super().__init__(200, 200, 0, 0, ppu=2.56 * Q / g.SS)
        self.seed = seed
        self._n = 0
        self.hgt = np.zeros_like(self.a)

    def rng(self):
        self._n += 1
        return np.random.default_rng(self.seed * 1000 + self._n)

    def save512(self, path):
        img = np.dstack([np.clip(self.rgb, 0, 1), np.clip(self.a, 0, 1)])
        im = Image.fromarray((img * 255).astype(np.uint8), "RGBA").resize((512, 512), Image.LANCZOS)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        im.save(path, optimize=True)
        return im


def blur(cv, m, s):
    """Desenfoque gaussiano con sigma en unidades (rápido para sigmas grandes)."""
    sp = s * cv.k
    if sp < 0.4:
        return m
    if sp <= 6.0:
        return ndimage.gaussian_filter(m, sp)
    f = sp / 3.0
    small = ndimage.zoom(m, 1.0 / f, order=1)
    small = ndimage.gaussian_filter(small, 3.0)
    out = ndimage.zoom(small, (m.shape[0] / small.shape[0], m.shape[1] / small.shape[1]), order=1)
    if out.shape != m.shape:
        fix = np.zeros_like(m)
        h, w = min(out.shape[0], m.shape[0]), min(out.shape[1], m.shape[1])
        fix[:h, :w] = out[:h, :w]
        out = fix
    return out


def noise(cv, sigma, amt=1.0):
    n = cv.rng().standard_normal(cv.a.shape)
    n = blur(cv, n, sigma)
    return n / (n.std() + 1e-9) * amt


def smooth(pts, closed=True, n=8):
    """Curva Catmull-Rom por los puntos de control."""
    P = [np.array(p, float) for p in pts]
    out = []
    m = len(P)
    rng_ = range(m) if closed else range(m - 1)
    for i in rng_:
        p0 = P[(i - 1) % m] if closed else P[max(i - 1, 0)]
        p1 = P[i]
        p2 = P[(i + 1) % m] if closed else P[i + 1]
        p3 = P[(i + 2) % m] if closed else P[min(i + 2, m - 1)]
        for j in range(n):
            t = j / n
            t2, t3 = t * t, t * t * t
            q = 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
            out.append((q[0], q[1]))
    if not closed:
        out.append(tuple(P[-1]))
    return out


def mirror(pts, cx=100.0):
    return [(2 * cx - x, y) for x, y in reversed(pts)]


def sym(half, cx=100.0):
    """Contorno simétrico a partir de la mitad derecha (de arriba abajo)."""
    return list(half) + mirror(half, cx)


def poly(cv, pts, curve=True):
    return cv.mask_poly(smooth(pts) if curve else pts)


def ellipse(cv, c, rx, ry, rot=0.0):
    pts = []
    for i in range(48):
        a = 2 * math.pi * i / 48
        x, y = math.cos(a) * rx, math.sin(a) * ry
        cr, sr = math.cos(rot), math.sin(rot)
        pts.append((c[0] + x * cr - y * sr, c[1] + x * sr + y * cr))
    return cv.mask_poly(pts)


def dome(cv, c, rx, ry, rot=0.0):
    """Volumen redondeado (casquete) normalizado a 1 en el centro."""
    dx = cv.ux - c[0]
    dy = cv.uy - c[1]
    cr, sr = math.cos(rot), math.sin(rot)
    x = (dx * cr + dy * sr) / rx
    y = (-dx * sr + dy * cr) / ry
    r2 = x * x + y * y
    return np.exp(-r2 * 1.6)


def line_mask(cv, pts, w, soft=0.0, curve=True):
    m = cv.mask_line(smooth(pts, closed=False) if curve and len(pts) > 2 else pts, w)
    return blur(cv, m, soft) if soft else m


# ------------------------------------------------------------------ iluminación

def shade_h(cv, mask, hgt, albedo, amb=0.2, key=1.0, wrap=0.3, spec=0.0, spec_pow=24.0,
            rim=0.7, gold=0.35, sss=None, alpha=1.0):
    """Ilumina 'albedo' con las normales del mapa de alturas 'hgt' (unidades)."""
    m = np.clip(mask, 0, 1) * alpha
    if m.max() <= 0:
        return
    gy, gx = np.gradient(hgt)
    gx = gx * cv.k
    gy = gy * cv.k
    nz = 1.0 / np.sqrt(gx * gx + gy * gy + 1.0)
    nx = -gx * nz
    ny = -gy * nz
    ndl = nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2]
    diff = np.clip((ndl + wrap) / (1.0 + wrap), 0, 1)
    alb = np.broadcast_to(np.array(albedo, float), cv.rgb.shape) if np.ndim(albedo) == 1 else albedo
    col = alb * (amb + key * diff)[..., None]
    if sss is not None:
        t = np.exp(-((ndl - 0.08) / 0.2) ** 2) * (1 - diff * 0.5)
        col = col + np.array(sss, float) * t[..., None] * 0.35
    if spec > 0:
        ndh = np.clip(nx * HALF[0] + ny * HALF[1] + nz * HALF[2], 0, 1)
        col = col + spec * (ndh ** spec_pow)[..., None] * np.array([1.0, 0.97, 0.92])
    edge = (1.0 - nz) ** 1.4
    if rim > 0:
        r = np.clip(nx * 0.95 - ny * 0.25, 0, 1) * edge
        col = col + rim * (r ** 1.3)[..., None] * STEEL
    if gold > 0:
        r = np.clip(-nx * 0.9 - ny * 0.2, 0, 1) * edge
        col = col + gold * (r ** 2.2)[..., None] * GOLD
    cv.over(np.clip(col, 0, 1), m)


def pillow(cv, mask, bevel, depth):
    return blur(cv, mask, bevel) * depth


def tint(cv, mask, col, alpha):
    cv.over(np.broadcast_to(np.array(col, float), cv.rgb.shape), np.clip(mask, 0, 1) * alpha * (cv.a > 0.01))


def multiply(cv, mask, col, amt=1.0):
    """Oscurece (multiplica) por 'col' donde 'mask'."""
    m = np.clip(mask, 0, 1)[..., None] * amt
    cv.rgb = cv.rgb * (1 - m) + cv.rgb * np.array(col, float) * m


def screen(cv, mask, col, amt=1.0):
    m = np.clip(mask, 0, 1)[..., None] * amt
    c = np.array(col, float)
    cv.rgb = cv.rgb * (1 - m) + (1 - (1 - cv.rgb) * (1 - c)) * m


# ------------------------------------------------------------------ mechones

def strands(cv, guides, n, width, seed, jitter=1.0, length=(0.75, 1.0), taper=True):
    """Dibuja 'n' mechones interpolando entre curvas guía (raíz -> punta).
    Devuelve dos máscaras (claros, oscuros) para modular el color del pelo."""
    rng = np.random.default_rng(seed)
    G = []
    for gd in guides:
        c = np.array(smooth(gd, closed=False, n=6), float)
        # remuestreo a 24 puntos
        d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]
        t = np.linspace(0, d[-1], 24)
        G.append(np.c_[np.interp(t, d, c[:, 0]), np.interp(t, d, c[:, 1])])
    lt = Image.new("L", (cv.W, cv.H), 0)
    dk = Image.new("L", (cv.W, cv.H), 0)
    dl, dd = ImageDraw.Draw(lt), ImageDraw.Draw(dk)
    for _ in range(n):
        u = rng.uniform(0, len(G) - 1)
        i = min(int(u), len(G) - 2)
        f = u - i
        c = G[i] * (1 - f) + G[i + 1] * f
        L = rng.uniform(*length)
        k = min(len(c), max(3, int(len(c) * L)))
        c = c[:k].copy()
        # ondulación perpendicular suave
        tang = np.gradient(c, axis=0)
        nrm = np.c_[-tang[:, 1], tang[:, 0]]
        nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-9
        ph = rng.uniform(0, 6.28)
        amp = rng.normal(0, 0.5) * jitter
        off = amp * np.sin(np.linspace(0, rng.uniform(1.5, 4.0), k) + ph)
        c = c + nrm * off[:, None] + rng.normal(0, 0.25 * jitter, 2)
        pts = [cv.px(p) for p in c]
        w = max(1, int(width * cv.k * rng.uniform(0.6, 1.3)))
        v = rng.uniform()
        if v < 0.5:
            dl.line(pts, fill=int(110 + 140 * rng.uniform()), width=w, joint="curve")
        else:
            dd.line(pts, fill=int(110 + 140 * rng.uniform()), width=w, joint="curve")
    a = np.asarray(lt, float) / 255.0
    b = np.asarray(dk, float) / 255.0
    return a, b


def hair_mass(cv, mask, base, guides, n, seed, width=0.45, depth=5.0, bevel=3.0, sheen=0.35, extra_h=None,
              amb=0.18, rim=0.8, gold=0.4, contrast=0.5, flyaway=0.0, soft_edge=0.0):
    """Masa de pelo con volumen, mechones y brillo anisótropo."""
    lt, dk = strands(cv, guides, n, width, seed)
    hgt = pillow(cv, mask, bevel, depth) + (lt - dk) * 0.5
    if extra_h is not None:
        hgt = hgt + extra_h
    tex = 1.0 + contrast * (blur(cv, lt, 0.1) * 0.9 - blur(cv, dk, 0.1) * 1.0)
    alb = np.array(base, float)[None, None, :] * tex[..., None]
    soft_mask = np.clip(blur(cv, mask, soft_edge) * 1.25, 0, 1) * np.clip(mask * 4, 0, 1) if soft_edge else mask
    shade_h(cv, soft_mask, hgt, alb, amb=amb, key=0.95, wrap=0.2, spec=sheen, spec_pow=12, rim=rim, gold=gold)
    if flyaway > 0:
        fa, _ = strands(cv, guides, int(n * 0.08), width * 0.6, seed + 7, jitter=2.5, length=(0.9, 1.08))
        tint(cv, fa * (1 - mask) * flyaway, np.array(base) * 1.2, 0.6)


def stroke_hairs(cv, mask, col, count, ang, ln, w, seed, spread=0.35, alpha=0.8):
    """Pelillos cortos (cejas, barba, piel) dentro de 'mask' con un ángulo dado."""
    rng = np.random.default_rng(seed)
    ys, xs = np.nonzero(mask > 0.5)
    if len(xs) == 0:
        return
    im = Image.new("L", (cv.W, cv.H), 0)
    dr = ImageDraw.Draw(im)
    idx = rng.integers(0, len(xs), count)
    for j in idx:
        x0, y0 = xs[j], ys[j]
        a = (ang(x0 / cv.k, y0 / cv.k) if callable(ang) else ang) + rng.normal(0, spread)
        L = ln * cv.k * rng.uniform(0.6, 1.2)
        dr.line([(x0, y0), (x0 + math.cos(a) * L, y0 + math.sin(a) * L)], fill=int(140 + 115 * rng.uniform()), width=max(1, int(w * cv.k)))
    m = np.asarray(im, float) / 255.0
    tint(cv, m, col, alpha)


# ------------------------------------------------------------------ rasgos

DEFAULT_FACE = dict(
    cx=100.0, top=36.0, head_rx=32.0, cran_cy=74.0, cran_ry=38.0,
    temple_w=31.5, cheek_w=31.0, cheek_y=97.0, jaw_w=26.0, jaw_y=120.0, chin_w=10.0, chin_y=138.0,
    eye_y=85.0, eye_dx=14.0, eye_rx=6.2, eye_ry=3.0, eye_slant=0.0, iris=hexc("#3b4a56"), iris_r=2.6,
    brow_y=76.0, brow_w=2.4, brow_col=hexc("#2a2018"), brow_arch=1.6, brow_len=15.0,
    nose_top=84.0, nose_y=104.0, nose_w=6.4, nose_tip=4.0, nose_bridge=3.0, nose_hook=0.0, nose_h=4.6,
    mouth_y=117.0, mouth_w=9.6, lip_up=2.0, lip_low=2.8, lip_col=hexc("#9a5e52"),
    skin=hexc("#c99a7e"), sss=hexc("#b8442a"),
    age=0.0, jowl=0.0, stubble=0.0, stubble_col=hexc("#1c1e24"), hollow=0.0, bags=0.0,
    cheekbone=1.0, chin_h=1.0, neck_w=16.0, ears=True, ear_y=90.0, brow_ridge=1.0,
    skin_rough=0.014, lashes=1.0, sclera=np.array([0.80, 0.77, 0.73]),
)

NEUTRAL = dict(bl_in=0.0, bl_out=0.0, br_in=0.0, br_out=0.0, lid=0.0, lid_l=None, lid_r=None, low_lid=0.0,
               eye_open=1.0, gaze=(0.4, 0.2), curve=0.0, curve_l=None, curve_r=None, open=0.0, teeth=0.6,
               snarl=0.0, wide=0.0, sneer=0.0, squint=0.0, frown_lines=0.0, tears=False, iris_glow=None)


def head_outline(F):
    cx = F["cx"]
    half = []
    for i in range(7):
        a = -math.pi / 2 + (math.pi / 2) * i / 6.0     # de arriba (−90°) a la derecha (0°)
        half.append((cx + math.cos(a) * F["head_rx"], F["cran_cy"] + math.sin(a) * F["cran_ry"]))
    half[-1] = (cx + F["temple_w"], F["cran_cy"])
    half += [(cx + F["cheek_w"], F["cheek_y"]), (cx + (F["cheek_w"] + F["jaw_w"]) / 2 + 0.5, (F["cheek_y"] + F["jaw_y"]) / 2),
             (cx + F["jaw_w"], F["jaw_y"]), (cx + (F["jaw_w"] + F["chin_w"]) / 2 + 2, (F["jaw_y"] + F["chin_y"]) / 2 + 3),
             (cx + F["chin_w"], F["chin_y"] - 2.0)]
    full = half + [(cx, F["chin_y"])] + mirror(half[1:], cx)
    return full


def eye_curves(F, E, s, frame):
    """Curvas superior e inferior del ojo s (-1 izquierdo en pantalla, +1 derecho)."""
    cx = F["cx"]
    ex = cx + s * F["eye_dx"]
    ey = F["eye_y"]
    rx = F["eye_rx"] * (1 + 0.08 * E["wide"])
    ry = F["eye_ry"] * E["eye_open"] * (1 + 0.35 * E["wide"]) * (1 - 0.35 * E["squint"])
    inner = (ex - s * rx, ey + 0.4)
    outer = (ex + s * rx, ey - F["eye_slant"])
    lid = E["lid_l"] if (s < 0 and E["lid_l"] is not None) else (E["lid_r"] if (s > 0 and E["lid_r"] is not None) else E["lid"])
    if frame == "blink":
        lid = 1.0
    top_y = ey - ry * (1.25 - 1.1 * lid)
    bot_y = ey + ry * (0.85 - 0.3 * E["squint"]) - E["low_lid"] * 0.8

    def bez(a, c, b, n=14):
        return [((1 - t) ** 2 * a[0] + 2 * (1 - t) * t * c[0] + t * t * b[0],
                 (1 - t) ** 2 * a[1] + 2 * (1 - t) * t * c[1] + t * t * b[1]) for t in np.linspace(0, 1, n)]
    upper = bez(inner, (ex + s * 0.15 * rx, top_y - (top_y - ey) * 0.25 - ry * 0.35), outer)
    lower = bez(inner, (ex + s * 0.1 * rx, bot_y + ry * 0.3), outer)
    upper_open = bez(inner, (ex + s * 0.15 * rx, ey - ry * 1.6), outer)
    return ex, ey, rx, ry, upper, lower, upper_open, lid


def face_height(cv, F, E):
    """Mapa de alturas de la cara (sin ojos ni boca abierta)."""
    cx = F["cx"]
    head = poly(cv, head_outline(F))
    # cráneo y cara como un elipsoide (la luz gira de verdad hacia la penumbra)
    ecy = (F["top"] + F["chin_y"]) / 2 + 4
    erx = F["cheek_w"] * 1.12
    ery = (F["chin_y"] - F["top"]) / 2 * 1.12
    r2 = ((cv.ux - cx) / erx) ** 2 + ((cv.uy - ecy) / ery) ** 2
    R = 15.0
    d = np.clip(ndimage.distance_transform_edt(head > 0.5) / cv.k / R, 0, 1)
    rounded = np.sqrt(1 - (1 - d) ** 2) * R
    h = blur(cv, rounded, 0.8) + np.sqrt(np.clip(1 - r2, 0, 1)) * F["cheek_w"] * 0.22 * head + pillow(cv, head, 1.6, 1.0)
    sock = 0.0
    for s in (-1, 1):
        ex = cx + s * F["eye_dx"]
        # cuenca, globo ocular, arco superciliar, pómulo, mejilla
        sock = sock + dome(cv, (ex, F["eye_y"] - 0.5), 9.5, 6.5) * (3.6 + 1.2 * F["age"] + 1.0 * F["hollow"])
        h += dome(cv, (ex, F["eye_y"]), F["eye_rx"] * 0.95, F["eye_ry"] * 1.5) * 1.6
        h += dome(cv, (ex + s * 1.5, F["brow_y"] - 1.5), 10.5, 3.6, rot=s * 0.12) * 2.6 * F["brow_ridge"]
        h += dome(cv, (cx + s * 20.5, F["cheek_y"] - 1), 9.5, 6.0, rot=-s * 0.35) * 2.6 * F["cheekbone"]
        h -= dome(cv, (cx + s * 20, F["cheek_y"] + 13), 7.0, 7.5) * (0.8 + 2.0 * F["hollow"])
        h += dome(cv, (cx + s * 21, F["jaw_y"] + 2), 7.5, 6.0) * 3.2 * F["jowl"]
        # surco nasolabial
        h -= line_mask(cv, [(cx + s * 6.5, F["nose_y"] - 2), (cx + s * 10.5, F["mouth_y"] - 4), (cx + s * 11.5, F["mouth_y"] + 2)],
                       1.2, 1.1) * (1.2 + 2.2 * F["age"] + 0.8 * F["jowl"])
        # comisura
        h -= dome(cv, (cx + s * (F["mouth_w"] + 1.2), F["mouth_y"] + 0.5), 1.8, 1.6) * 1.2
    h -= sock
    # entrecejo y frente
    h += dome(cv, (cx, F["brow_y"] - 12), 24, 12) * 2.5
    h -= dome(cv, (cx, F["brow_y"] + 1), 3.0, 4.0) * 0.8
    # nariz: tabique, punta, aletas y columela
    nt, ny_ = F["nose_top"], F["nose_y"]
    hook = F["nose_hook"]
    bridge = line_mask(cv, [(cx, nt - 2), (cx + hook * 0.4, (nt + ny_) / 2), (cx + hook * 0.2, ny_ - 2)], F["nose_bridge"] * 2, 1.6)
    h += bridge * F["nose_h"] * 0.9
    h += dome(cv, (cx + hook * 0.1, ny_ - 1.5 + hook * 0.5), F["nose_tip"], F["nose_tip"] * 0.95) * F["nose_h"] * 1.15
    for s in (-1, 1):
        h += dome(cv, (cx + s * F["nose_w"] * 0.62, ny_ - 0.2), 2.6, 2.4) * F["nose_h"] * 0.55
    # boca: labios, filtrum, surco mentolabial, mentón
    mw, my = F["mouth_w"], F["mouth_y"]
    h += dome(cv, (cx, my - 1.6), mw * 0.95, F["lip_up"] * 1.1) * 1.6
    h += dome(cv, (cx, my + 1.9 + E["open"] * 2.2), mw * 0.8, F["lip_low"] * 1.0) * 2.1
    h += dome(cv, (cx, my - 4.5), mw * 1.25, 4.0) * 1.0
    h -= line_mask(cv, [(cx, ny_ + 2.5), (cx, my - 2.5)], 1.2, 0.7) * 0.5
    h -= dome(cv, (cx, my + 6.2), mw * 0.6, 1.6) * 1.0
    h += dome(cv, (cx, F["chin_y"] - 7), 9.5, 6.0) * 3.0 * F["chin_h"]
    # expresión: entrecejo fruncido y arrugas
    if E["frown_lines"] > 0:
        for s in (-1, 1):
            h -= line_mask(cv, [(cx + s * 2.0, F["brow_y"] - 6), (cx + s * 2.8, F["brow_y"] + 3)], 0.8, 0.5) * 1.2 * E["frown_lines"]
    if E["snarl"] > 0:
        for s in (-1, 1):
            h += dome(cv, (cx + s * 9, F["nose_y"] + 1), 5.0, 3.0) * 1.6 * E["snarl"]
    return head, h


def draw_ears(cv, F):
    if not F["ears"]:
        return
    cx = F["cx"]
    for s in (-1, 1):
        ex = cx + s * (F["temple_w"] - 0.5)
        ey = F["ear_y"]
        pts = [(ex, ey - 10), (ex + s * 4.2, ey - 9), (ex + s * 5.2, ey - 3), (ex + s * 4.4, ey + 5), (ex + s * 2.0, ey + 10.5), (ex - s * 1.0, ey + 9)]
        m = poly(cv, pts)
        hgt = pillow(cv, m, 1.6, 3.0) - line_mask(cv, [(ex + s * 2.8, ey - 6), (ex + s * 3.4, ey), (ex + s * 2.2, ey + 5)], 1.2, 0.6) * 1.4
        shade_h(cv, m, hgt, F["skin"] * np.array([1.02, 0.92, 0.88]), amb=0.16, key=0.9, sss=F["sss"], rim=0.9, gold=0.5)


def draw_neck(cv, F, shadow=0.85, bottom=160.0):
    cx = F["cx"]
    w = F["neck_w"]
    pts = [(cx - w, F["jaw_y"] - 6), (cx + w, F["jaw_y"] - 6), (cx + w + 2.5, 150), (cx + w + 6, bottom), (cx - w - 6, bottom), (cx - w - 2.5, 150)]
    m = poly(cv, pts)
    hgt = pillow(cv, m, 6.0, 6.0)
    for s in (-1, 1):
        hgt += line_mask(cv, [(cx + s * 4, F["jaw_y"] + 4), (cx + s * 11, 150)], 3.0, 2.0) * 1.6    # esternocleidomastoideo
    shade_h(cv, m, hgt, F["skin"] * 0.86, amb=0.12, key=0.75, sss=F["sss"], rim=0.5, gold=0.3)
    # sombra que proyecta la mandíbula
    sh = poly(cv, [(cx - w - 4, F["jaw_y"] - 8), (cx + w + 4, F["jaw_y"] - 8), (cx + w + 2, F["chin_y"] + 6), (cx, F["chin_y"] + 9), (cx - w - 2, F["chin_y"] + 6)])
    multiply(cv, blur(cv, sh, 2.6) * m, (0.18, 0.12, 0.12), shadow)


def draw_face(cv, F, E, frame, beard_mask_fn=None):
    """Cráneo y cara iluminados (sin pelo). Devuelve la máscara de la cabeza."""
    cx = F["cx"]
    E = dict(NEUTRAL, **E)
    if frame == "talk":
        E["open"] = max(E["open"], 0.5)
    head, h = face_height(cv, F, E)
    cv.hgt = h
    # albedo: rojeces en nariz, mejillas y orejas; ojeras; sombra de barba
    alb = np.broadcast_to(F["skin"], cv.rgb.shape).copy()
    warm = dome(cv, (cx, F["nose_y"] - 2), 5, 5) * 0.6 + sum(dome(cv, (cx + s * 19, F["cheek_y"] + 4), 9, 7) for s in (-1, 1)) * 0.45
    alb = alb * (1 - 0.12 * warm[..., None]) + np.array([0.75, 0.32, 0.26]) * 0.12 * warm[..., None]
    for s in (-1, 1):
        dk = dome(cv, (cx + s * F["eye_dx"], F["eye_y"] + 1), 9.5, 6.5) * (0.25 + 0.4 * F["bags"] + 0.2 * F["age"])
        alb = alb * (1 - dk[..., None] * np.array([0.35, 0.42, 0.38]))
    if F.get("blush", 0) > 0:
        bl = sum(dome(cv, (cx + s * 19, F["cheek_y"] + 3), 8, 6) for s in (-1, 1)) * F["blush"]
        alb = alb * (1 - 0.2 * bl[..., None]) + np.array([0.8, 0.36, 0.36]) * 0.2 * bl[..., None]
    if F["stubble"] > 0:
        bm = beard_mask(cv, F)
        alb = alb * (1 - bm[..., None] * F["stubble"] * 0.32) + F["stubble_col"] * (bm * F["stubble"] * 0.32)[..., None]
    alb = alb * (1 + noise(cv, 0.1, F["skin_rough"]) + noise(cv, 2.0, F["skin_rough"] * 1.2))[..., None]
    draw_ears(cv, F)
    shade_h(cv, head, h, alb, amb=0.17, key=1.05, wrap=0.35, spec=0.16, spec_pow=18, rim=0.75, gold=0.38, sss=F["sss"])
    # claroscuro: el lado derecho cae en penumbra
    shadow = poly(cv, [(cx + 6, F["top"] - 5), (cx + 50, F["top"] - 5), (cx + 50, F["chin_y"] + 10), (cx + 4, F["chin_y"] + 10),
                       (cx + 7, F["mouth_y"]), (cx + 9, F["nose_y"] + 2), (cx + 4, F["eye_y"])])
    multiply(cv, blur(cv, shadow, 4.5) * head, (0.24, 0.22, 0.3), 0.62)
    # sombra de la nariz sobre el labio (luz arriba-izquierda)
    ns = ellipse(cv, (cx + 3.5, F["nose_y"] + 3.8), F["nose_w"] * 0.75, 2.2, 0.25)
    multiply(cv, blur(cv, ns, 1.3) * head, (0.35, 0.22, 0.2), 0.6)
    # cavidades (oclusión ambiental a partir del relieve)
    cav = np.clip(blur(cv, h, 2.5) - h, 0, None)
    multiply(cv, np.clip(cav * 0.55, 0, 1) * head, (0.2, 0.12, 0.11), 0.85)
    if F["stubble"] > 0:
        bm = beard_mask(cv, F)
        dots = np.clip(noise(cv, 0.12) - 0.9, 0, 1)
        tint(cv, bm * dots * head, F["stubble_col"] * 0.6, 0.6 * F["stubble"])
    draw_wrinkles(cv, F, E, head)
    draw_nose_detail(cv, F, head)
    draw_mouth(cv, F, E, head)
    for s in (-1, 1):
        draw_eye(cv, F, E, s, frame, head)
        draw_brow(cv, F, E, s)
    return head, E


def beard_mask(cv, F):
    cx = F["cx"]
    pts = [(cx - F["cheek_w"] + 2, F["cheek_y"] + 6), (cx - 9, F["nose_y"] + 3), (cx, F["nose_y"] + 4), (cx + 9, F["nose_y"] + 3),
           (cx + F["cheek_w"] - 2, F["cheek_y"] + 6), (cx + F["jaw_w"] + 1, F["jaw_y"] + 1), (cx + F["chin_w"] + 2, F["chin_y"]),
           (cx, F["chin_y"] + 1), (cx - F["chin_w"] - 2, F["chin_y"]), (cx - F["jaw_w"] - 1, F["jaw_y"] + 1)]
    m = blur(cv, poly(cv, pts), 1.8)
    lips = ellipse(cv, (cx, F["mouth_y"] + 0.4), F["mouth_w"] + 0.5, 3.6)
    return np.clip(m - blur(cv, lips, 0.8), 0, 1)


def draw_wrinkles(cv, F, E, head):
    cx = F["cx"]
    a = F["age"]
    if a > 0:
        for i in range(3):
            y = F["brow_y"] - 10 - i * 5.0
            w = 15 - i * 1.5
            pts = [(cx - w, y + 1.4), (cx - w * 0.4, y - 0.3), (cx + w * 0.4, y - 0.3), (cx + w, y + 1.4)]
            tint(cv, line_mask(cv, pts, 0.9, 0.35) * head, F["skin"] * 0.45, 0.35 * a)
            tint(cv, line_mask(cv, [(x, yy + 1.1) for x, yy in pts], 0.7, 0.35) * head, F["skin"] * 1.25, 0.18 * a)
        for s in (-1, 1):
            ex = cx + s * (F["eye_dx"] + F["eye_rx"] + 1.5)
            for k in (-1, 0, 1):
                tint(cv, line_mask(cv, [(ex, F["eye_y"] + k * 1.8), (ex + s * 4.0, F["eye_y"] + k * 3.0)], 0.6, 0.3) * head, F["skin"] * 0.5, 0.35 * a)
    if F["bags"] > 0:
        for s in (-1, 1):
            ex = cx + s * F["eye_dx"]
            pts = [(ex - s * 5.5, F["eye_y"] + 4.2), (ex, F["eye_y"] + 6.4), (ex + s * 6.5, F["eye_y"] + 4.0)]
            tint(cv, line_mask(cv, pts, 0.8, 0.45) * head, F["skin"] * 0.42, 0.45 * F["bags"])
            tint(cv, line_mask(cv, [(x, y + 1.3) for x, y in pts], 0.8, 0.5) * head, F["skin"] * 1.2, 0.2 * F["bags"])
    if E["frown_lines"] > 0:
        for s in (-1, 1):
            tint(cv, line_mask(cv, [(cx + s * 2.0, F["brow_y"] - 6), (cx + s * 2.8, F["brow_y"] + 3)], 0.6, 0.3) * head, F["skin"] * 0.4, 0.45 * E["frown_lines"])


def draw_nose_detail(cv, F, head):
    cx = F["cx"]
    ny_ = F["nose_y"]
    hk = F["nose_hook"] * 0.1
    for s in (-1, 1):
        nost = ellipse(cv, (cx + s * F["nose_w"] * 0.38 + hk, ny_ + 1.3), 1.7, 0.95, s * 0.35)
        multiply(cv, blur(cv, nost, 0.35) * head, (0.12, 0.06, 0.05), 0.9)
        wing = [(cx + s * F["nose_w"] * 0.55, ny_ - 3.2), (cx + s * F["nose_w"] * 0.85, ny_ - 0.8), (cx + s * F["nose_w"] * 0.6, ny_ + 1.8)]
        tint(cv, line_mask(cv, wing, 0.6, 0.35) * head, F["skin"] * 0.42, 0.55 if s > 0 else 0.4)
    # brillo de la punta y del tabique
    g.glow(cv, (cx - 1.0 + hk, ny_ - 2.6), 1.6, (1.0, 0.92, 0.85), 0.28)
    tint(cv, line_mask(cv, [(cx - 1.2, F["nose_top"] + 2), (cx - 1.4 + F["nose_hook"] * 0.25, ny_ - 5)], 0.9, 0.6) * head, (1.0, 0.92, 0.84), 0.14)


def draw_mouth(cv, F, E, head):
    cx = F["cx"]
    my = F["mouth_y"]
    mw = F["mouth_w"]
    cl = E["curve_l"] if E["curve_l"] is not None else E["curve"]
    cr = E["curve_r"] if E["curve_r"] is not None else E["curve"]
    op = E["open"]
    sn = E["sneer"]
    # línea de unión de los labios (comisuras arriba = sonrisa con curve < 0)
    left = (cx - mw, my + cl)
    right = (cx + mw, my + cr - sn * 1.5)
    mid_up = (cx, my - 0.4 - sn * 0.5)
    upper_lip = [left, (cx - mw * 0.5, my - 0.3 + cl * 0.35), (cx - 1.5, my - 0.9), (cx + 1.5, my - 0.9 - sn), (cx + mw * 0.5, my - 0.3 + cr * 0.35 - sn), right]
    # labio superior (más oscuro) y arco de Cupido
    ul = poly(cv, [left, (cx - mw * 0.55, my - F["lip_up"] * 0.9), (cx - 1.8, my - F["lip_up"] - 0.2), (cx, my - F["lip_up"] + 0.5),
                   (cx + 1.8, my - F["lip_up"] - 0.2 - sn), (cx + mw * 0.55, my - F["lip_up"] * 0.9 - sn), right,
                   (cx + mw * 0.5, my + 0.2 + cr * 0.35), (cx, my + 0.2), (cx - mw * 0.5, my + 0.2 + cl * 0.35)])
    lip_a = F.get("lipstick", 0.0)
    tint(cv, blur(cv, ul, 0.35) * head, F["lip_col"] * 0.72, 0.55 + 0.3 * lip_a)
    lo_y = my + 0.6 + op * 6.8
    ll = poly(cv, [(cx - mw * 0.9, my + 0.6 + cl * 0.8), (cx - mw * 0.45, lo_y + F["lip_low"] * 0.9), (cx, lo_y + F["lip_low"] + 0.2),
                   (cx + mw * 0.45, lo_y + F["lip_low"] * 0.9), (cx + mw * 0.9, my + 0.6 + cr * 0.8), (cx, lo_y)])
    tint(cv, blur(cv, ll, 0.4) * head, F["lip_col"], 0.45 + 0.35 * lip_a)
    if op > 0.05:
        inner = poly(cv, [left, (cx - mw * 0.5, my - 0.3 + cl * 0.35), (cx, my - 0.6 - sn * 0.6), (cx + mw * 0.5, my - 0.3 + cr * 0.35 - sn), right,
                          (cx + mw * 0.72, my + (lo_y - my) * 0.62 + cr * 0.3), (cx + mw * 0.32, lo_y), (cx, lo_y + 0.3),
                          (cx - mw * 0.32, lo_y), (cx - mw * 0.72, my + (lo_y - my) * 0.62 + cl * 0.3)])
        cv.fill(inner * head, (0.08, 0.025, 0.025), 1.0)
        if E["teeth"] > 0:
            tw = mw * (0.72 + 0.2 * E["snarl"])
            th = 1.0 + 0.9 * E["teeth"]
            teeth = poly(cv, [(cx - tw, my - 0.3 + cl * 0.3), (cx, my - 0.7), (cx + tw, my - 0.3 + cr * 0.3 - sn),
                              (cx + tw * 0.85, my + th * 0.8), (cx, my + th), (cx - tw * 0.85, my + th * 0.8)])
            tcol = np.array([0.8, 0.76, 0.64]) * (0.95 if F["age"] < 0.5 else 0.78)
            # dientes: luz desde arriba a la izquierda, separaciones y encía en sombra
            tshade = 0.55 + 0.45 * np.clip(1 - (cv.ux - (cx - tw)) / (2 * tw), 0, 1)
            cv.over(np.clip(tcol[None, None, :] * tshade[..., None], 0, 1), teeth * inner * head * 0.95)
            for k in range(-3, 4):
                tint(cv, line_mask(cv, [(cx + k * tw / 3.6, my - 0.4), (cx + k * tw / 3.4, my + th * 0.9)], 0.25, 0.1) * teeth * inner, (0.25, 0.18, 0.14), 0.5)
            multiply(cv, np.clip((cv.uy - (my + th * 0.4)) / th, 0, 1) * teeth * inner, (0.5, 0.42, 0.36), 0.6)
            if E["snarl"] > 0.3:
                low_t = poly(cv, [(cx - tw * 0.7, lo_y - th * 0.8), (cx, lo_y - th * 0.9), (cx + tw * 0.7, lo_y - th * 0.8), (cx + tw * 0.6, lo_y + 0.2), (cx - tw * 0.6, lo_y + 0.2)])
                cv.over(np.clip(tcol[None, None, :] * 0.7 * tshade[..., None], 0, 1), low_t * inner * head * 0.85)
            # lengua en penumbra
            tongue = ellipse(cv, (cx, lo_y + 0.2), mw * 0.45, 1.6)
            tint(cv, tongue * inner * head, (0.32, 0.1, 0.1), 0.6)
    else:
        tint(cv, line_mask(cv, upper_lip, 0.75, 0.18) * head, (0.12, 0.05, 0.04), 0.9)
    # comisuras
    for s, c in ((-1, cl), (1, cr - sn * 1.5)):
        tint(cv, line_mask(cv, [(cx + s * mw, my + c), (cx + s * (mw + 1.4), my + c + 0.6 - (0.9 if c < -0.6 else 0))], 0.6, 0.3) * head, (0.18, 0.08, 0.06), 0.6)
    # brillo del labio inferior
    g.glow(cv, (cx - 2.5, lo_y + F["lip_low"] * 0.45), 2.0, (1.0, 0.88, 0.82), 0.16)


def draw_eye(cv, F, E, s, frame, head):
    ex, ey, rx, ry, upper, lower, upper_open, lid = eye_curves(F, E, s, frame)
    # máscara del ojo abierto (la piel del párpado cubrirá la parte cerrada)
    eye = cv.mask_poly(upper_open + list(reversed(lower)))
    vis = cv.mask_poly(upper + list(reversed(lower)))
    # globo ocular: esclerótica sombreada arriba por el párpado
    shade_y = np.clip((cv.uy - (ey - ry * 1.4)) / (ry * 2.4), 0, 1)
    scl = F["sclera"] * (0.55 + 0.45 * shade_y)[..., None]
    cv.over(scl, vis * 0.97)
    gx, gy = E["gaze"]
    ic = (ex + gx, ey + gy)
    ir = F["iris_r"]
    d = np.sqrt((cv.ux - ic[0]) ** 2 + (cv.uy - ic[1]) ** 2)
    irm = np.clip((ir - d) * cv.k * 0.5, 0, 1)
    iris_col = np.array(F["iris"], float)
    ang = np.arctan2(cv.uy - ic[1], cv.ux - ic[0])
    streak = 1.0 + 0.18 * np.sin(ang * 23.0) * np.clip(d / ir, 0, 1)
    radial = (0.65 + 0.55 * np.clip(d / ir, 0, 1) ** 0.6) * np.where(d > ir * 0.82, 0.55, 1.0)
    icol = iris_col[None, None, :] * (radial * streak)[..., None]
    if E["iris_glow"] is not None:
        icol = np.array(E["iris_glow"], float)[None, None, :] * (1.15 - 0.4 * np.clip(d / ir, 0, 1))[..., None]
    cv.over(np.clip(icol, 0, 1), irm * vis)
    pup = np.clip((ir * 0.4 - d) * cv.k * 0.6, 0, 1)
    cv.fill(pup * vis, (0.02, 0.02, 0.025) if E["iris_glow"] is None else (0.6, 1.0, 0.75), 1.0)
    # sombra del párpado superior sobre el iris
    multiply(cv, np.clip((ey - ry * 0.1 - cv.uy) / (ry * 1.2), 0, 1) * vis, (0.45, 0.4, 0.42), 0.55)
    # reflejo de la luz principal (arriba a la izquierda)
    if lid < 0.85:
        g.glow(cv, (ic[0] - ir * 0.38, ic[1] - ir * 0.4), 0.55, (1, 1, 1), 0.85)
        g.glow(cv, (ic[0] + ir * 0.45, ic[1] + ir * 0.35), 0.35, (0.7, 0.85, 0.95), 0.35)
    if E["iris_glow"] is not None:
        g.glow(cv, ic, ir * 3.0, np.array(E["iris_glow"]), 0.35)
    # párpado: piel que cubre la parte cerrada
    if lid > 0.02:
        cover = np.clip(eye - vis, 0, 1)
        lid_alb = F["skin"] * 0.82
        cv.fill(cover, lid_alb * 0.95, 1.0)
        multiply(cv, blur(cv, cover, 0.6) * np.clip((cv.uy - (ey - ry)) / (ry * 2), 0, 1), (0.6, 0.5, 0.48), 0.5)
    # línea de pestañas superior (más gruesa hacia el exterior) y pliegue
    lash_w = 0.95 * F["lashes"]
    tint(cv, line_mask(cv, upper, lash_w, 0.12), (0.05, 0.03, 0.03), 0.95)
    outer_half = upper[len(upper) // 2:]
    tint(cv, line_mask(cv, outer_half, lash_w * 1.4, 0.15), (0.03, 0.02, 0.02), 0.6)
    crease = [(x, y - 2.4 - 1.2 * (1 - lid)) for x, y in upper_open[2:-2]]
    tint(cv, line_mask(cv, crease, 0.8, 0.35) * head, F["skin"] * 0.38, 0.55)
    # párpado inferior
    tint(cv, line_mask(cv, lower[1:-1], 0.5, 0.2), F["skin"] * 0.5, 0.55)
    tint(cv, line_mask(cv, [(x, y + 0.7) for x, y in lower[2:-2]], 0.5, 0.25), F["skin"] * 1.15, 0.25)
    # lagrimal
    g.glow(cv, (ex - s * rx * 0.92, ey + 0.4), 0.7, (0.75, 0.42, 0.4), 0.45)
    if E["tears"]:
        tint(cv, line_mask(cv, [(ex - s * 2, ey + ry + 0.8), (ex - s * 2.6, ey + 9), (ex - s * 3.6, ey + 17)], 1.0, 0.3), (0.75, 0.85, 0.95), 0.5)
        g.glow(cv, (ex - s * 3.6, ey + 17), 1.0, (0.9, 0.95, 1.0), 0.6)


def brow_points(F, E, s):
    cx = F["cx"]
    ex = cx + s * F["eye_dx"]
    by = F["brow_y"]
    bin_ = E["bl_in"] if s < 0 else E["br_in"]
    bout = E["bl_out"] if s < 0 else E["br_out"]
    L = F["brow_len"]
    inner = (ex - s * L * 0.48, by + 0.6 + bin_)
    peak = (ex + s * L * 0.22, by - F["brow_arch"] + (bin_ + bout) * 0.45)
    outer = (ex + s * L * 0.55, by + 1.6 + bout)
    return inner, peak, outer


def draw_brow(cv, F, E, s):
    inner, peak, outer = brow_points(F, E, s)
    w = F["brow_w"]
    top = [inner, peak, outer]
    pts = [(inner[0], inner[1] - w * 0.55), (peak[0], peak[1] - w * 0.5), outer, (peak[0], peak[1] + w * 0.5), (inner[0], inner[1] + w * 0.6)]
    m = poly(cv, pts)
    tint(cv, blur(cv, m, 0.35), F["brow_col"], 0.6)
    ang_out = math.atan2(outer[1] - inner[1], outer[0] - inner[0])
    stroke_hairs(cv, blur(cv, m, 0.2), F["brow_col"] * 0.7, 140, ang_out - s * 0.25, 1.8, 0.22, int(abs(inner[0]) * 10 + s * 3), 0.3, 0.8)
    stroke_hairs(cv, blur(cv, m, 0.2), F["brow_col"] * 1.6 + 0.05, 30, ang_out - s * 0.2, 1.5, 0.18, int(abs(inner[0]) * 10 + s * 5), 0.3, 0.35)
    _ = top


# ------------------------------------------------------------------ ropa

def garment(cv, pts, col, bevel=7.0, depth=6.0, tex=None, folds=(), spec=0.04, rim=0.6, gold=0.3, amb=0.16, curve=True, key=0.9, extra=None):
    m = poly(cv, pts, curve)
    h = pillow(cv, m, bevel, depth)
    for f in folds:
        fp, fw, fd = f
        h += line_mask(cv, fp, fw, fw * 0.6) * fd
    if extra is not None:
        h = h + extra
    alb = np.broadcast_to(np.array(col, float), cv.rgb.shape)
    if tex is not None:
        alb = alb * tex[..., None]
    shade_h(cv, m, h, alb, amb=amb, key=key, spec=spec, spec_pow=10, rim=rim, gold=gold)
    return m


def cloth(cv, scale=1.0, amt=0.05):
    return g.weave(cv, 0.9 * scale, amt * 0.6) * (1 + noise(cv, 0.15, amt * 0.5))


def button(cv, c, r, col, spec=0.6):
    m = ellipse(cv, c, r, r)
    shade_h(cv, m, pillow(cv, m, r * 0.5, r * 0.9), col, amb=0.25, key=0.9, spec=spec, spec_pow=30, rim=0.4, gold=0.2)


def fur(cv, region, col, seed, n=1600, ln=3.2, ang=None, rim=0.6):
    """Piel (cuello del abrigo): borde deshilachado, mechones y mechas."""
    base = poly(cv, region)
    edge = noise(cv, 0.8, 1.0)
    m = np.clip(blur(cv, base, 1.2) * 1.6 - 0.3 + edge * 0.12, 0, 1)
    m = np.clip((m - 0.35) * 4, 0, 1)
    clumps = noise(cv, 1.4, 1.0)
    h = pillow(cv, m, 3.5, 5.0) + clumps * 1.2
    alb = np.array(col, float)[None, None, :] * (1 + 0.22 * clumps)[..., None]
    shade_h(cv, m, h, alb, amb=0.2, key=0.9, wrap=0.5, spec=0.08, rim=rim, gold=0.3)
    cy = np.mean([p[1] for p in region])
    cxm = np.mean([p[0] for p in region])
    a = ang if ang is not None else (lambda x, y: math.atan2(y - cy, x - cxm))
    stroke_hairs(cv, m, np.array(col) * 1.7 + 0.04, n, a, ln, 0.22, seed, 0.6, 0.45)
    stroke_hairs(cv, m, np.array(col) * 0.45, n, a, ln, 0.25, seed + 1, 0.6, 0.55)
    return m


def glasses(cv, F, style="round", col=hexc("#8f969c"), top_col=None, tint_col=(0.75, 0.85, 0.95), rim_w=1.0, scale=1.0,
            tint_amt=0.07, refl_col=(0.85, 0.92, 1.0), refl_amt=0.35):
    """Gafas sobre los ojos: lentes con reflejo y montura con brillo."""
    cx = F["cx"]
    ey = F["eye_y"]
    for s in (-1, 1):
        ex = cx + s * F["eye_dx"]
        if style == "round":
            lens = ellipse(cv, (ex + s * 0.5, ey + 0.5), 8.6, 7.4)
            rimpts = [(ex + s * 0.5 + math.cos(a) * 8.6, ey + 0.5 + math.sin(a) * 7.4) for a in np.linspace(0, 2 * math.pi, 40)]
        else:
            x0, x1 = ex - s * 8.4 * scale, ex + s * 10.6 * scale
            yt, yb = ey - 6.0 * scale, ey + 6.2 * scale
            box = [(x0, yt + 0.5), (x1, yt - 0.4), (x1 + s * 0.4, yb - 2.5), (x1 - s * 1.6, yb), (x0 + s * 1.2, yb + 0.4), (x0 - s * 0.2, yt + 2.5)]
            lens = poly(cv, box)
            rimpts = smooth(box)
            rimpts.append(rimpts[0])
        tint(cv, lens, tint_col, tint_amt)
        # reflejo diagonal de la luz en el cristal
        refl = lens * np.clip(1 - np.abs((cv.ux - ex) + (cv.uy - ey) * 0.9 + 2.5) / 1.6, 0, 1)
        screen(cv, refl, refl_col, refl_amt)
        refl2 = lens * np.clip(1 - np.abs((cv.ux - ex) + (cv.uy - ey) * 0.9 - 2.0) / 0.6, 0, 1)
        screen(cv, refl2, refl_col, refl_amt * 0.57)
        if style == "browline":
            tint(cv, line_mask(cv, rimpts, 0.55, 0.1, curve=False), col * 0.75, 0.9)
            top = [(ex - s * 8.6, ey - 4.4), (ex + s * 1.0, ey - 6.0), (ex + s * 10.9, ey - 4.6)]
            m = line_mask(cv, top, 3.4, 0.12)
            shade_h(cv, m, pillow(cv, m, 0.9, 0.9), top_col if top_col is not None else hexc("#1a1410"), amb=0.35, key=0.8, spec=0.55, spec_pow=40, rim=0.25, gold=0.1)
            tint(cv, line_mask(cv, [(x, y - 0.75) for x, y in top], 0.35, 0.1), (0.62, 0.55, 0.48), 0.55)
            K_rivet = (ex + s * 9.2, ey - 4.8)
            g.glow(cv, K_rivet, 0.55, (0.85, 0.85, 0.82), 0.9)
        else:
            m = line_mask(cv, rimpts, rim_w, 0.1, curve=False)
            shade_h(cv, m, pillow(cv, m, 0.5, 0.6), col, amb=0.3, key=0.9, spec=0.8, spec_pow=40, rim=0.3, gold=0.1)
        # patilla hacia la oreja
        tint(cv, line_mask(cv, [(ex + s * 10.6, ey - 4.0), (cx + s * (F["temple_w"] - 0.3), ey - 2.6)], 1.0, 0.1), (top_col if (style == "browline" and top_col is not None) else col * 0.8), 0.9)
    bridge = line_mask(cv, [(cx - 5.8, ey - 3.2), (cx, ey - 4.6), (cx + 5.8, ey - 3.2)], 1.0, 0.1)
    shade_h(cv, bridge, pillow(cv, bridge, 0.4, 0.8), col, amb=0.3, key=0.9, spec=0.8, spec_pow=40, rim=0.6)


# ------------------------------------------------------------------ acabado

def finish(cv, grain_seed=3, rim_strength=1.0):
    """Contornos de silueta (verde del anillo a la derecha, verde pálido a la
    izquierda), sombras verdosas y grano de película."""
    a = cv.a
    shift = max(1, int(0.9 * cv.k))
    right = np.clip(a - np.roll(a, -shift, axis=1), 0, 1)
    left = np.clip(a - np.roll(a, shift, axis=1), 0, 1)
    top = np.clip(a - np.roll(a, shift, axis=0), 0, 1)
    rr = blur(cv, right + top * 0.4 * (cv.ux > 100), 0.5)
    ll = blur(cv, left + top * 0.25 * (cv.ux < 100), 0.5)
    screen(cv, np.clip(rr * 1.6, 0, 1) * rim_strength, STEEL, 0.75)
    screen(cv, np.clip(ll * 1.6, 0, 1) * rim_strength, GOLD, 0.4)
    lum = cv.rgb @ np.array([0.3, 0.59, 0.11])
    cv.rgb = cv.rgb * 0.82 + lum[..., None] * 0.18
    sh = np.clip(0.32 - lum, 0, 1)[..., None]
    cv.rgb = cv.rgb + (g.SHADOW - cv.rgb) * sh * 0.5
    rng = np.random.default_rng(grain_seed)
    n = ndimage.gaussian_filter(rng.standard_normal(a.shape), 0.25 * cv.k)
    n = n / (n.std() + 1e-9)
    cv.rgb = np.clip(cv.rgb * (1 + 0.03 * n)[..., None], 0, 1)


# ------------------------------------------------------------------ peinados

def _hairline_y(F, t, hairline, recede):
    """Altura de la línea del pelo en la posición t (-1 sien izquierda, 1 derecha)."""
    return hairline + recede * abs(t) ** 1.6 + 3.5 * t * t


def hair_back(cv, F, col, hairline=50.0, recede=0.0, volume=2.5, n=2600, seed=1, gray=None, gray_amt=0.0, sheen=0.35,
              side_len=86.0, flyaway=0.4, contrast=0.75, width=0.45, crown_only=False, fringe=None):
    """Pelo peinado hacia atrás (o con flequillo si fringe=y): contorno con volumen
    sobre el cráneo, línea del pelo suave, mechones y canas opcionales."""
    cx, tw = F["cx"], F["temple_w"]
    rx = F["head_rx"] + volume
    ry = F["cran_ry"] + volume
    cy = F["cran_cy"]
    outer = [(cx + math.cos(a) * rx, cy + math.sin(a) * ry) for a in np.linspace(math.pi * 1.04, math.pi * 1.96, 15)]
    pts = [(cx - tw - 1.0, side_len)] + outer + [(cx + tw + 1.0, side_len)]
    ts = np.linspace(1, -1, 9)
    hl_y = fringe if fringe is not None else None
    inner = [(cx + tw - 1.2, side_len - 3), (cx + tw - 2.2, 70)]
    if hl_y is not None:
        for i, t in enumerate(np.linspace(0.92, -0.92, 17)):
            inner.append((cx + t * (tw - 4.0), hl_y + 2.5 * t * t + (2.6 if i % 2 else -0.6) + 1.2 * math.sin(i * 2.3)))
    for t in (ts[1:-1] if hl_y is None else []):
        y = _hairline_y(F, t, hairline, recede)
        inner.append((cx + t * (tw - 4.0), y))
    inner += [(cx - tw + 2.2, 70), (cx - tw + 1.2, side_len - 3)]
    m = poly(cv, pts + inner)
    guides = []
    for t in np.linspace(-1, 1, 9):
        y0 = (hl_y + 2.5 * t * t) if hl_y is not None else _hairline_y(F, t, hairline, recede)
        x0 = cx + t * (tw - 4.0)
        if hl_y is not None:
            # flequillo: de la coronilla hacia la frente
            guides.append([(cx + t * tw * 0.5, cy - ry + 3), (cx + t * (tw - 1.0), (y0 + cy - ry) / 2), (x0 + t * 1.5, y0 + 1.5)])
        else:
            guides.append([(x0, y0 + 1.5), (cx + t * (tw + volume * 0.6), (y0 + cy - ry) / 2), (cx + t * tw * 0.75, cy - ry + 1.5)])
    for s in (-1, 1):
        guides.insert(0 if s < 0 else len(guides), [(cx + s * (tw - 0.5), side_len - 1), (cx + s * (tw + volume * 0.7), 72), (cx + s * (tw - 3), 52)])
    hair_mass(cv, m, col, guides, n, seed, width=width, depth=1.6, bevel=3.5, sheen=sheen, contrast=contrast, flyaway=flyaway,
              extra_h=cv.hgt * 1.0, soft_edge=1.2)
    band = np.clip(blur(cv, m, 1.1) * 1.6 - m * 1.6, 0, 1) * (cv.uy > F["top"] + 6) * (cv.uy < side_len)
    stroke_hairs(cv, band, np.array(col) * 1.1, 500, (math.pi / 2 if hl_y is not None else -math.pi / 2), 1.6, 0.16, seed + 33, 0.35, 0.45)
    if gray is not None:
        for s in (-1, 1):
            tm = ellipse(cv, (cx + s * (tw - 1), 72), 5.0, 12) * m
            stroke_hairs(cv, tm, gray, int(380 * gray_amt), -math.pi / 2 + s * 0.35, 2.6, 0.2, seed + 50 + s, 0.25, 0.6)
        if gray_amt > 0.6:
            stroke_hairs(cv, m, gray, int(900 * (gray_amt - 0.5)), lambda x, y: -math.pi / 2 + (x - cx) / 60, 2.8, 0.2, seed + 60, 0.3, 0.45)
    return m


def hair_sides(cv, F, col, seed, top_y=58.0, bottom=100.0, width_out=4.0, sparse_top=0.0, sheen=0.45):
    """Calvicie: pelo solo en sienes y nuca (Alfred, Cobblepot)."""
    cx, tw = F["cx"], F["temple_w"]
    for s in (-1, 1):
        side = [(cx + s * (tw - 7), top_y), (cx + s * (tw - 0.5), top_y + 4), (cx + s * (tw + width_out), top_y + 14),
                (cx + s * (tw + width_out + 0.4), (top_y + bottom) / 2 + 6), (cx + s * (tw + 2.0), bottom), (cx + s * (tw - 0.6), bottom + 1),
                (cx + s * (tw + 0.2), (top_y + bottom) / 2 + 2), (cx + s * (tw - 2.5), top_y + 12), (cx + s * (tw - 5), top_y + 5)]
        hm = poly(cv, side)
        gds = [[(cx + s * (tw - 0.5), bottom - 1), (cx + s * (tw + 1.0), (top_y + bottom) / 2), (cx + s * (tw - 3.5), top_y + 6), (cx + s * (tw - 8), top_y + 1)],
               [(cx + s * (tw + 2.5), bottom - 1), (cx + s * (tw + width_out), (top_y + bottom) / 2), (cx + s * (tw - 0.5), top_y + 8), (cx + s * (tw - 5), top_y + 2)]]
        hair_mass(cv, hm, col, gds, 900, seed + s, width=0.32, depth=1.6, bevel=1.2, sheen=sheen, contrast=0.8, rim=0.7,
                  extra_h=cv.hgt * 0.8, soft_edge=0.9)
    if sparse_top > 0:
        top = ellipse(cv, (cx, F["top"] + 14), F["head_rx"] * 0.75, 13) * blur(cv, poly(cv, head_outline(F)), 1.0)
        stroke_hairs(cv, top, col, int(500 * sparse_top), lambda x, y: -math.pi / 2 + (x - cx) / 40, 4.0, 0.16, seed + 9, 0.2, 0.35)


def hair_buzz(cv, F, col, seed, hairline=48.0, recede=6.0):
    """Pelo rapado muy corto (Lucius Fox)."""
    cx, tw = F["cx"], F["temple_w"]
    rx, ry, cy = F["head_rx"] + 0.6, F["cran_ry"] + 0.6, F["cran_cy"]
    outer = [(cx + math.cos(a) * rx, cy + math.sin(a) * ry) for a in np.linspace(math.pi * 1.04, math.pi * 1.96, 15)]
    inner = [(cx + tw - 1.0, 82), (cx + tw - 2.5, 66)] + [(cx + t * (tw - 5), _hairline_y(F, t, hairline, recede)) for t in np.linspace(0.8, -0.8, 7)] + \
            [(cx - tw + 2.5, 66), (cx - tw + 1.0, 82)]
    m = poly(cv, [(cx - tw - 0.6, 84)] + outer + [(cx + tw + 0.6, 84)] + inner)
    m = np.clip(blur(cv, m, 0.8) * 1.3, 0, 1) * m
    hgt = cv.hgt + pillow(cv, m, 1.0, 0.6)
    dots = np.clip(noise(cv, 0.06) * 0.5 + 0.5, 0, 1)
    alb = np.array(col, float)[None, None, :] * (0.75 + 0.5 * dots)[..., None]
    shade_h(cv, m * 0.92, hgt, alb, amb=0.2, key=0.9, spec=0.12, rim=0.8, gold=0.4)
    stroke_hairs(cv, m, np.array(col) * 1.2, 2200, lambda x, y: -math.pi / 2 + (x - cx) / 30, 0.9, 0.16, seed, 0.4, 0.55)
    return m


def mustache(cv, F, col, seed, style="full", gray=None, y_off=0.0):
    cx = F["cx"]
    ny_, my = F["nose_y"], F["mouth_y"]
    t = ny_ + 3.2 + y_off
    if style == "full":       # espeso (Gordon, Thomas)
        pts = [(cx - 13, my + 1.5), (cx - 11, t + 3.4), (cx - 4.6, t), (cx, t + 0.8), (cx + 4.6, t), (cx + 11, t + 3.4), (cx + 13, my + 1.5),
               (cx + 8.5, my - 0.4), (cx, my - 1.2), (cx - 8.5, my - 0.4)]
    elif style == "thin":     # fino y recortado a lo ancho del labio
        b = my - 1.6
        pts = [(cx - 12.5, b + 1.6), (cx - 10, b - 2.2), (cx - 4, b - 3.4), (cx - 1, b - 2.6), (cx, b - 2.0), (cx + 1, b - 2.6), (cx + 4, b - 3.4),
               (cx + 10, b - 2.2), (cx + 12.5, b + 1.6), (cx + 8, b + 0.4), (cx, b + 0.1), (cx - 8, b + 0.4)]
    else:                     # Ducard: bigote fino que cae hacia la perilla
        pts = [(cx - 11.5, my + 4.0), (cx - 9.5, t + 3.0), (cx - 3.5, t + 1.2), (cx, t + 2.0), (cx + 3.5, t + 1.2), (cx + 9.5, t + 3.0), (cx + 11.5, my + 4.0),
               (cx + 9.8, my + 0.8), (cx + 6, my - 1.4), (cx, my - 1.8), (cx - 6, my - 1.4), (cx - 9.8, my + 0.8)]
    mm = poly(cv, pts)
    for sd in (-1, 1):
        gds = [[(cx + sd * 1, t + 0.6), (cx + sd * 6, t + 3.0), (cx + sd * 11, my + 0.5)], [(cx + sd * 2, my - 1.4), (cx + sd * 7, my - 0.4), (cx + sd * 12, my + 1.8)]]
        half = mm * ((cv.ux < cx) if sd < 0 else (cv.ux >= cx))
        hair_mass(cv, half, col, gds, 300, seed + sd, width=0.3, depth=2.0, bevel=0.9, sheen=0.2, contrast=0.75, rim=0.6, soft_edge=0.4)
    if gray is not None:
        stroke_hairs(cv, mm, gray, 70, lambda x, y: math.pi / 2 + (0.5 if x < cx else -0.5), 2.2, 0.2, seed + 7, 0.3, 0.5)
    return mm


def goatee(cv, F, col, seed, pointed=False, gray=None):
    cx, my, cy = F["cx"], F["mouth_y"], F["chin_y"]
    tip = cy + (7 if pointed else 1)
    pts = [(cx - 6.5, my + 4.2), (cx, my + 3.4), (cx + 6.5, my + 4.2), (cx + 7.5, cy - 4), (cx + 3, tip - 1), (cx, tip), (cx - 3, tip - 1), (cx - 7.5, cy - 4)]
    m = poly(cv, pts)
    gds = [[(cx + t * 6, my + 4), (cx + t * 6.5, (my + cy) / 2 + 2), (cx + t * 2.5, tip)] for t in np.linspace(-1, 1, 5)]
    hair_mass(cv, m, col, gds, 420, seed, width=0.3, depth=1.8, bevel=1.0, sheen=0.2, contrast=0.75, rim=0.6, extra_h=cv.hgt, soft_edge=0.5)
    if gray is not None:
        stroke_hairs(cv, m, gray, 120, math.pi / 2, 2.4, 0.2, seed + 3, 0.3, 0.5)
    return m


# ------------------------------------------------------------------ ropa genérica

SHOULDERS = [(0, 200), (2, 178), (14, 160), (44, 147), (78, 141), (100, 146), (122, 141), (156, 147), (186, 160), (198, 178), (200, 200)]


def suit(cv, F, jacket, shirt, tie=None, vest=None, lapel_col=None, bowtie=False, tex_scale=1.0, overcoat=False, buttons=True, collar_shirt=True,
         sweater=None, pocket=None):
    """Busto con traje: chaqueta, camisa, corbata, chaleco y solapas."""
    cx = F["cx"]
    garment(cv, SHOULDERS, jacket, bevel=9, depth=8, tex=cloth(cv, tex_scale, 0.06),
            folds=[([(30, 172), (24, 200)], 2.0, -1.6), ([(170, 172), (176, 200)], 2.0, -1.6)], rim=0.7, gold=0.4)
    if sweater is not None:
        garment(cv, [(cx - 30, 200), (cx - 20, 150), (cx, 146), (cx + 20, 150), (cx + 30, 200)], sweater, bevel=4, depth=3, tex=g.weave(cv, 1.6, 0.08), rim=0.4)
        garment(cv, [(cx - 17, 150), (cx - 15, 134), (cx, 131), (cx + 15, 134), (cx + 17, 150), (cx, 154)], sweater * 1.05, bevel=2.5, depth=3.0,
                tex=1 + 0.12 * np.sin(cv.ux * 5.5), rim=0.5)
    else:
        garment(cv, [(cx - 20, 200), (cx - 14, 150), (cx, 145), (cx + 14, 150), (cx + 20, 200)], shirt, bevel=4, depth=3, tex=cloth(cv, 2.2, 0.03), rim=0.3,
                folds=[([(cx - 9, 170), (cx - 10, 200)], 0.8, -0.5)])
        if vest is not None:
            for s in (-1, 1):
                garment(cv, [(cx + s * 6, 168), (cx + s * 26, 150), (cx + s * 34, 200), (cx + s * 8, 200)], vest, bevel=3, depth=3, tex=cloth(cv, 2.0, 0.05), rim=0.45)
            for y in (178, 189, 199):
                button(cv, (cx - 5 if y < 0 else cx + 6.5, y), 1.1, vest * 0.6)
        if collar_shirt:
            for s in (-1, 1):
                garment(cv, [(cx + s * 1, 154), (cx + s * 15, 140), (cx + s * 17, 148), (cx + s * 7, 160)], shirt * 1.04, bevel=1.4, depth=1.8, rim=0.4)
        if tie is not None:
            garment(cv, [(cx - 3.6, 160), (cx + 3.6, 160), (cx + 6.5, 200), (cx - 6.5, 200)], tie, bevel=2, depth=2.4, tex=g.weave(cv, 1.8, 0.06), spec=0.15, rim=0.4)
            garment(cv, [(cx - 5, 152), (cx + 5, 152), (cx + 3.6, 161), (cx - 3.6, 161)], tie * 1.1, bevel=1.4, depth=2.2, spec=0.18, rim=0.4)
        if bowtie:
            for s in (-1, 1):
                garment(cv, [(cx, 154), (cx + s * 9, 149), (cx + s * 10, 159)], hexc("#0f0f12"), bevel=1.2, depth=1.8, spec=0.35, rim=0.5)
            button(cv, (cx, 154), 1.8, hexc("#0f0f12"), spec=0.4)
    lc = lapel_col if lapel_col is not None else jacket * 1.05
    for s in (-1, 1):
        if overcoat:
            lap = [(cx + s * 15, 148), (cx + s * 32, 140), (cx + s * 40, 146), (cx + s * 34, 157), (cx + s * 44, 161), (cx + s * 28, 200), (cx + s * 22, 200), (cx + s * 18, 176)]
        else:
            lap = [(cx + s * 13, 150), (cx + s * 26, 142), (cx + s * 33, 147), (cx + s * 28, 157), (cx + s * 36, 160), (cx + s * 22, 200), (cx + s * 18, 200), (cx + s * 12, 176)]
        garment(cv, lap, lc, bevel=2.2, depth=3.0, tex=cloth(cv, tex_scale, 0.06), rim=0.8, gold=0.5,
                folds=[([(cx + s * 27, 143), (cx + s * 16, 196)], 0.8, 0.7)])
    if pocket is not None:
        sq = [(cx + 44, 172), (cx + 54, 170), (cx + 53, 174), (cx + 45, 175)]
        garment(cv, sq, pocket, bevel=0.8, depth=1.2, rim=0.4)
    if buttons and not overcoat:
        button(cv, (cx + 17, 196), 1.8, jacket * 0.6)


def collar_up(cv, col, cx=100.0, height=112.0):
    """Cuello alzado de abrigo detrás del cuello (con forro oscuro)."""
    for s in (-1, 1):
        pts = [(cx + s * 15, 152), (cx + s * 18, 128), (cx + s * 22, height), (cx + s * 36, height + 5), (cx + s * 41, 138), (cx + s * 38, 154)]
        garment(cv, pts, col * 0.85, bevel=2.2, depth=3.0, tex=cloth(cv, 1.2, 0.07), rim=0.9, gold=0.5,
                folds=[([(cx + s * 24, height + 4), (cx + s * 30, 150)], 0.8, -0.8)])
        lining = [(cx + s * 15, 152), (cx + s * 18, 128), (cx + s * 22, height + 1), (cx + s * 26, height + 10), (cx + s * 24, 150)]
        garment(cv, lining, col * 0.42, bevel=1.5, depth=1.5, rim=0.2, gold=0.1)
