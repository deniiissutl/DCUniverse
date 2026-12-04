"""Genera los sprites y retratos neo-noir del juego con Pillow + numpy.

Uso:  python herramientas/generar_sprites.py
Salida: assets/sprites/...
  batman/*.png   piezas recortables del traje de Kevlar y fibra de carbono
                 (HeroRig las coloca sobre el esqueleto; la capa usa cape.png)
  droid/*.png    maniquí táctico WayneTech (DroidRig)
  portraits/*.png retratos de novela gráfica (base / habla / parpadeo)
  props/*.png    Batmóvil de grado militar, ruedas, dron de pruebas, skyline

Cada pieza se pinta con supermuestreo x3, se sombrea con relieve (normales a
partir del mapa de distancia al borde), luz principal cálida arriba-delante,
luz de contorno acero (#8FB3C4) y textura de tela, Kevlar o carbono.
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites")
SS = 3            # supermuestreo
PPU = 6           # píxeles finales por unidad de juego
rng = np.random.default_rng(7)

STEEL = np.array([0x8F, 0xB3, 0xC4]) / 255.0
GOLD = np.array([0xC9, 0xA2, 0x4B]) / 255.0
KEY = np.array([0.38, -0.925])   # luz principal: arriba y hacia delante (+x)


def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0


# ------------------------------------------------------------------ lienzo

class Canvas:
    """Lienzo RGBA en coma flotante con coordenadas en unidades de juego.
    (ox, oy) = posición en unidades del píxel (0,0); y crece hacia abajo."""

    def __init__(self, w_units, h_units, ox, oy, ppu=PPU):
        self.k = ppu * SS
        self.W = int(round(w_units * self.k))
        self.H = int(round(h_units * self.k))
        self.ox, self.oy = ox, oy
        self.rgb = np.zeros((self.H, self.W, 3))
        self.a = np.zeros((self.H, self.W))
        yy, xx = np.mgrid[0:self.H, 0:self.W]
        self.ux = xx / self.k + ox
        self.uy = yy / self.k + oy

    def px(self, p):
        return ((p[0] - self.ox) * self.k, (p[1] - self.oy) * self.k)

    def mask_poly(self, pts):
        im = Image.new("L", (self.W, self.H), 0)
        ImageDraw.Draw(im).polygon([self.px(p) for p in pts], fill=255)
        return np.asarray(im, dtype=np.float64) / 255.0

    def mask_ellipse(self, c, rx, ry):
        im = Image.new("L", (self.W, self.H), 0)
        x0, y0 = self.px((c[0] - rx, c[1] - ry))
        x1, y1 = self.px((c[0] + rx, c[1] + ry))
        ImageDraw.Draw(im).ellipse([x0, y0, x1, y1], fill=255)
        return np.asarray(im, dtype=np.float64) / 255.0

    def mask_capsule(self, a, b, ra, rb, n=24):
        """Cápsula cónica de a (radio ra) a b (radio rb)."""
        a, b = np.array(a, float), np.array(b, float)
        d = b - a
        L = np.linalg.norm(d)
        u = d / L
        nrm = np.array([-u[1], u[0]])
        ang = math.atan2(u[1], u[0])
        pts = []
        for i in range(n + 1):
            t = ang + math.pi / 2 + math.pi * i / n
            pts.append(a + np.array([math.cos(t), math.sin(t)]) * ra)
        for i in range(n + 1):
            t = ang - math.pi / 2 + math.pi * i / n
            pts.append(b + np.array([math.cos(t), math.sin(t)]) * rb)
        return self.mask_poly([tuple(p) for p in pts])

    def mask_line(self, pts, width):
        im = Image.new("L", (self.W, self.H), 0)
        ImageDraw.Draw(im).line([self.px(p) for p in pts], fill=255, width=max(1, int(width * self.k)), joint="curve")
        return np.asarray(im, dtype=np.float64) / 255.0

    def over(self, rgb, alpha):
        """Compone (rgb, alpha) encima."""
        alpha = np.clip(alpha, 0, 1)
        out_a = alpha + self.a * (1 - alpha)
        num = rgb * alpha[..., None] + self.rgb * (self.a * (1 - alpha))[..., None]
        self.rgb = np.where(out_a[..., None] > 1e-6, num / np.maximum(out_a, 1e-6)[..., None], 0)
        self.a = out_a

    def fill(self, mask, col, alpha=1.0):
        rgb = np.broadcast_to(np.array(col, float), self.rgb.shape)
        self.over(rgb, mask * alpha)

    def save(self, path, final_size=None):
        img = np.dstack([np.clip(self.rgb, 0, 1), np.clip(self.a, 0, 1)])
        im = Image.fromarray((img * 255).astype(np.uint8), "RGBA")
        size = final_size or (self.W // SS, self.H // SS)
        im = im.resize(size, Image.LANCZOS)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        im.save(path, optimize=True)
        print("  ", os.path.relpath(path, ROOT), im.size)


# ------------------------------------------------------------------ materiales

def weave(cv, scale=1.6, amt=0.08):
    """Tejido de Kevlar: trama cruzada fina."""
    x, y = cv.ux * scale * 2 * math.pi, cv.uy * scale * 2 * math.pi
    return 1.0 + amt * (np.sin(x) * np.sin(y)) + amt * 0.5 * np.sign(np.sin(x * 0.5) * np.sin(y * 0.5))


def carbon(cv, scale=0.9, amt=0.1):
    """Fibra de carbono: sarga diagonal 2x2."""
    a = np.floor((cv.ux + cv.uy) * scale)
    b = np.floor((cv.ux - cv.uy) * scale)
    return 1.0 + amt * (((a + b) % 2) * 2 - 1) * 0.6 + amt * 0.4 * np.sin((cv.ux + cv.uy) * scale * 6)


def grain(cv, amt=0.05, blur=0.6):
    n = rng.standard_normal(cv.a.shape)
    n = ndimage.gaussian_filter(n, blur * SS)
    return 1.0 + amt * n / (n.std() + 1e-9)


def shade(cv, mask, base, bevel=3.0, spec=0.0, spec_pow=18, rim=0.55, tex=None, gloss_dir=KEY, ao=0.35, top_light=0.18):
    """Pinta 'mask' con volumen: relieve a partir de la distancia al borde,
    lambert + especular con la luz principal, luz de contorno acero en el
    borde opuesto y oclusión ambiental en los bordes."""
    m = np.clip(mask, 0, 1)
    if m.max() <= 0:
        return
    h = ndimage.gaussian_filter(m, bevel * cv.k * 0.5)
    gy, gx = np.gradient(h)
    gx *= cv.k * bevel
    gy *= cv.k * bevel
    # normal en pantalla (apunta hacia fuera del volumen)
    nx, ny = -gx, -gy
    slope = np.sqrt(nx * nx + ny * ny)
    lam = nx * gloss_dir[0] + ny * gloss_dir[1]
    light = 1.0 + 0.85 * lam
    # degradado vertical suave (luz cenital)
    yspan = (cv.uy - cv.uy[m > 0.5].min()) / max(1e-6, (cv.uy[m > 0.5].max() - cv.uy[m > 0.5].min())) if (m > 0.5).any() else 0
    light = light * (1.0 + top_light * (0.5 - yspan))
    col = np.array(base, float)[None, None, :] * light[..., None]
    if tex is not None:
        col = col * tex[..., None]
    if spec > 0:
        s = np.clip(lam, 0, None) ** 1.0 * np.clip(slope, 0, 1)
        s = s ** (spec_pow / 10.0)
        col = col + spec * s[..., None] * np.array([0.85, 0.92, 1.0])
    if rim > 0:
        r = np.clip(-lam, 0, None) * np.clip(slope * 1.4, 0, 1)
        col = col + rim * (r ** 2)[..., None] * STEEL
    if ao > 0:
        col = col * (1.0 - ao * (1.0 - np.clip(h * 1.6, 0, 1)))[..., None]
    cv.over(np.clip(col, 0, 1), m)


def line_stroke(cv, pts, width, col, alpha=1.0, blur=0.0):
    m = cv.mask_line(pts, width)
    if blur:
        m = ndimage.gaussian_filter(m, blur * cv.k)
    cv.fill(m, col, alpha)


def glow(cv, center, r, col, amt=0.8):
    d = np.sqrt((cv.ux - center[0]) ** 2 + (cv.uy - center[1]) ** 2)
    g = np.exp(-(d / r) ** 2) * amt
    cv.over(np.broadcast_to(np.array(col, float), cv.rgb.shape), g * (cv.a > 0.01))


# ------------------------------------------------------------------ paletas

BAT = dict(suit=hexc("#161d2b"), suit_dark=hexc("#0b0f17"), plate=hexc("#232d40"), plate_hi=hexc("#4a5f80"),
           boot=hexc("#0a0d13"), cowl=hexc("#101622"), skin=hexc("#7a5f50"), cape=hexc("#0e131c"))
DROID = dict(suit=hexc("#9aa3ad"), suit_dark=hexc("#3a4048"), plate=hexc("#c9d0d8"), plate_hi=hexc("#eef3f8"),
             boot=hexc("#2b3036"), cowl=hexc("#c9d0d8"), led=hexc("#5fd0ff"))


# ------------------------------------------------------------------ piezas del cuerpo
# Convención de las extremidades: la articulación superior está en (0, 0) y la
# inferior en (0, L); el PNG cubre x∈[-w/2, w/2], y∈[-pad, L+pad]. +x = delante.

def limb_canvas(w, L, pad):
    return Canvas(w, L + 2 * pad, -w / 2, -pad)


def upper_arm(P, L, droid=False):
    w, pad = 26, 11
    cv = limb_canvas(w, L, pad)
    m = cv.mask_capsule((0, 0), (0, L), 11.5, 9.0)
    shade(cv, m, P["suit"], bevel=4, tex=(grain(cv, 0.04) if droid else weave(cv) * grain(cv, 0.04)), spec=0.12 if droid else 0.05)
    if droid:
        line_stroke(cv, [(-6, L * 0.5), (6, L * 0.5)], 1.2, P["led"], 0.9)
    else:
        # placa del bíceps (carbono)
        pm = cv.mask_poly([(-2, 4), (8.5, 6), (9, L * 0.7), (0, L * 0.78)])
        shade(cv, pm, P["plate"], bevel=1.6, spec=0.35, tex=carbon(cv), rim=0.4)
        line_stroke(cv, [(1, 7), (7.5, 8)], 0.6, P["plate_hi"], 0.8)
    return cv


def forearm(P, L, droid=False):
    w, pad = 30, 13
    cv = limb_canvas(w, L, pad)
    m = cv.mask_capsule((0, 0), (0, L - 2), 9.5, 10.5)
    shade(cv, m, P["plate"], bevel=3.2, spec=0.45 if not droid else 0.3, tex=(carbon(cv) if not droid else grain(cv, 0.03)), rim=0.5)
    if not droid:
        # tres aletas del guantelete en la cara exterior (atrás, -x)
        for k in range(3):
            y = 8 + k * 8
            fin = cv.mask_poly([(-8.5, y), (-15.5, y + 2.5), (-8.5, y + 6)])
            shade(cv, fin, P["plate"], bevel=0.8, spec=0.5, rim=0.7)
        for y in (6, 13, 20):
            line_stroke(cv, [(-8, y), (8, y + 1)], 0.5, P["plate_hi"], 0.55)
    else:
        line_stroke(cv, [(-7, L * 0.4), (7, L * 0.4)], 1.0, P["led"], 0.9)
    # puño enguantado
    fist = cv.mask_ellipse((0.8, L + 1.5), 9.2, 8.8)
    shade(cv, fist, P["suit_dark"] if not droid else P["suit"], bevel=2.5, spec=0.25, rim=0.5)
    for k in range(3):
        line_stroke(cv, [(5.5, L - 3 + k * 2.6), (9, L - 2.5 + k * 2.6)], 0.45, (0, 0, 0), 0.5)
    return cv


def thigh(P, L, droid=False):
    w, pad = 32, 13
    cv = limb_canvas(w, L, pad)
    m = cv.mask_capsule((0, 0), (0, L), 14.0, 10.5)
    shade(cv, m, P["suit"], bevel=4.5, tex=(weave(cv) * grain(cv, 0.04) if not droid else grain(cv, 0.03)), spec=0.06 if not droid else 0.2)
    if not droid:
        pm = cv.mask_poly([(2, 6), (12, 9), (10.5, L * 0.72), (1, L * 0.8)])
        shade(cv, pm, P["plate"], bevel=1.8, spec=0.3, tex=carbon(cv), rim=0.4)
        line_stroke(cv, [(-9, L * 0.3), (-7, L * 0.8)], 0.5, (0, 0, 0), 0.4)
    else:
        line_stroke(cv, [(-8, L * 0.55), (8, L * 0.55)], 1.2, P["led"], 0.9)
    return cv


def shin(P, L, droid=False):
    w, pad = 28, 10
    cv = limb_canvas(w, L, pad)
    m = cv.mask_capsule((0, 0), (0, L), 10.5, 9.0)
    shade(cv, m, P["plate"], bevel=3.2, spec=0.4 if not droid else 0.25, tex=(carbon(cv) if not droid else grain(cv, 0.03)), rim=0.5)
    knee = cv.mask_ellipse((1.5, 0.5), 9.5, 8.5)
    shade(cv, knee, P["plate"], bevel=2.0, spec=0.55, rim=0.6)
    if not droid:
        for y in (L * 0.35, L * 0.55):
            line_stroke(cv, [(-7, y), (8, y - 1)], 0.5, P["plate_hi"], 0.5)
    return cv


def boot(P, droid=False):
    cv = Canvas(40, 28, -14, -24)
    m = cv.mask_poly([(-10, -20), (4, -21), (11, -15), (24, -5), (25, 1), (-11, 1.5)])
    shade(cv, m, P["boot"], bevel=2.4, spec=0.3, rim=0.5)
    line_stroke(cv, [(-11, 1), (25, 1)], 1.4, (0.02, 0.02, 0.03), 1.0)
    if not droid:
        line_stroke(cv, [(-8, -12), (8, -14)], 0.6, P["plate_hi"], 0.35)
    return cv


def torso(P, droid=False):
    # pelvis en (0,0), pecho a -62 (arriba = -y). +x = delante.
    cv = Canvas(64, 96, -30, -84)
    body = cv.mask_poly([(-16, 4), (16, 4), (19, -20), (26, -50), (24, -64), (15, -72), (-17, -72), (-24, -60), (-21, -34), (-18, -18)])
    shade(cv, body, P["suit"], bevel=6, tex=(weave(cv) * grain(cv, 0.04) if not droid else grain(cv, 0.03)), spec=0.07 if not droid else 0.25)
    if not droid:
        # coraza pectoral de fibra de carbono
        plate = cv.mask_poly([(-17, -40), (-12, -66), (14, -68), (24, -60), (25, -46), (19, -36), (0, -34)])
        shade(cv, plate, P["plate"], bevel=3, spec=0.5, tex=carbon(cv), rim=0.6)
        # emblema del murciélago (perfil 3/4, comprimido)
        bat = [(0, 0), (3, -3), (5, -1), (7, -5), (9, 0), (11, -5), (13, -1), (15, -3), (18, 0), (13, 2), (9, 5), (5, 2)]
        cx, cy = 3.5, -56
        emb = cv.mask_poly([(cx + x * 1.0, cy + y * 1.25) for x, y in bat])
        shade(cv, emb, hexc("#05070b"), bevel=0.6, spec=0.2, rim=0.2, ao=0)
        # abdominales segmentados
        for k in range(3):
            y = -12 - k * 8
            seg = cv.mask_poly([(-12, y), (16, y - 0.5), (17, y - 6.5), (-11, y - 6)])
            shade(cv, seg, P["plate"] * 0.8, bevel=1.4, spec=0.3, tex=carbon(cv), rim=0.3)
        # cinturón táctico con bolsillos y hebilla dorada
        belt = cv.mask_poly([(-17, 6), (18, 6), (18, -3), (-17, -3)])
        shade(cv, belt, hexc("#232b38"), bevel=1.2, spec=0.35, rim=0.4)
        for k in range(4):
            x = -14 + k * 7.5
            pouch = cv.mask_poly([(x, 7.5), (x + 6, 7.5), (x + 6, -3.5), (x, -3.5)])
            shade(cv, pouch, hexc("#2e3849"), bevel=0.9, spec=0.4, rim=0.4)
        buckle = cv.mask_ellipse((16, 1.5), 3.6, 3.6)
        shade(cv, buckle, GOLD, bevel=1.0, spec=0.9, rim=0.2, ao=0.1)
        # costuras y luz de ciudad en la espalda
        line_stroke(cv, [(-20, -30), (-22, -58)], 0.7, STEEL, 0.25, blur=0.4)
    else:
        chest = cv.mask_poly([(-15, -40), (-11, -66), (14, -68), (23, -58), (22, -42), (0, -36)])
        shade(cv, chest, P["plate"], bevel=3, spec=0.6, rim=0.5)
        line_stroke(cv, [(-6, -52), (18, -52)], 1.6, P["led"], 0.95)
        glow(cv, (14, -52), 6, P["led"], 0.5)
        for k in range(3):
            line_stroke(cv, [(-12, -12 - k * 8), (16, -12.5 - k * 8)], 0.6, P["suit_dark"], 0.6)
        line_stroke(cv, [(-16, 2), (18, 2)], 3.0, P["suit_dark"], 1.0)
    return cv


def cowl(P, droid=False):
    """Cabeza centrada en (0,0) con radio 16; +x = delante; arriba = -y."""
    r = 16.0
    cv = Canvas(52, 70, -24, -42)
    F = lambda x, y: (x * r, -y * r)   # mismo sistema que HEAD_PROFILE (y hacia arriba)
    if droid:
        head = cv.mask_ellipse((1.5, -1), r * 1.02, r * 1.18)
        shade(cv, head, P["cowl"], bevel=5, spec=0.7, rim=0.5)
        visor = cv.mask_poly([F(0.1, 0.35), F(1.05, 0.32), F(1.0, 0.0), F(0.15, 0.02)])
        shade(cv, visor, hexc("#0b1a24"), bevel=1, spec=0.8, rim=0.2, ao=0)
        line_stroke(cv, [F(0.3, 0.17), F(0.95, 0.16)], 1.6, P["led"], 1.0)
        glow(cv, F(0.8, 0.17), 7, P["led"], 0.6)
        line_stroke(cv, [F(-0.8, -0.2), F(0.6, -0.75)], 0.6, P["suit_dark"], 0.5)
        return cv
    skin = cv.mask_poly([F(*p) for p in HEAD_PROFILE])
    shade(cv, skin, P["skin"], bevel=4, spec=0.1, rim=0.5)
    # sombra de barba incipiente en mandíbula
    stub = cv.mask_poly([F(0.1, -0.3), F(0.85, -0.5), F(0.9, -0.85), F(0.4, -0.95), F(-0.1, -0.7)])
    cv.fill(ndimage.gaussian_filter(stub, 1.2 * cv.k), (0.08, 0.06, 0.06), 0.35)
    line_stroke(cv, [F(0.86, -0.47), F(1.0, -0.46)], 0.8, (0.18, 0.12, 0.1), 0.9)
    # capucha blindada con orejas
    mask_pts = [(-1.02, -0.7), (-1.06, 0.5), (-0.64, 0.98), (-0.1, 1.12), (0.46, 1.04), (0.84, 0.76), (0.98, 0.44),
                (1.02, 0.2), (1.1, 0.08), (1.26, -0.15), (1.12, -0.24), (0.7, -0.22), (0.34, -0.3), (0.14, -0.62),
                (-0.18, -0.92), (-0.7, -0.98), (-1.1, -1.25)]
    cm = cv.mask_poly([F(x, y) for x, y in mask_pts])
    ear_f = cv.mask_poly([F(0.15, 0.6), F(0.6, 0.85), F(0.42, 1.85)])
    ear_b = cv.mask_poly([F(-0.6, 0.6), F(-0.12, 0.85), F(-0.32, 1.78)])
    shade(cv, ear_b, P["cowl"] * 0.7, bevel=1.2, spec=0.2, rim=0.5)
    shade(cv, np.clip(cm + ear_f, 0, 1), P["cowl"], bevel=4, spec=0.45, tex=carbon(cv, 1.2, 0.05), rim=0.75)
    # borde de la máscara sobre la mejilla
    line_stroke(cv, [F(1.12, -0.24), F(0.7, -0.22), F(0.34, -0.3), F(0.14, -0.62)], 0.7, (0, 0, 0), 0.6, blur=0.2)
    # lentes blancas
    lens = cv.mask_poly([F(0.42, 0.3), F(0.92, 0.25), F(0.87, 0.12), F(0.46, 0.16)])
    cv.fill(lens, (0.93, 0.96, 1.0), 1.0)
    glow(cv, F(0.7, 0.21), 4.5, (0.75, 0.85, 1.0), 0.35)
    # placa frontal y contorno de ciudad
    line_stroke(cv, [F(-0.6, 0.95), F(-0.1, 1.1), F(0.46, 1.02), F(0.84, 0.74)], 0.6, STEEL, 0.4, blur=0.2)
    line_stroke(cv, [F(0.6, 0.85), F(0.42, 1.85)], 0.5, STEEL, 0.55, blur=0.15)
    return cv


HEAD_PROFILE = [(-0.94, 0.08), (-0.9, 0.48), (-0.6, 0.86), (-0.12, 1.02), (0.38, 0.95), (0.74, 0.7), (0.9, 0.42), (0.93, 0.2),
                (1.02, 0.1), (1.2, -0.16), (1.17, -0.24), (1.0, -0.29), (1.05, -0.39), (1.0, -0.47), (1.03, -0.56), (0.98, -0.72),
                (0.84, -0.86), (0.55, -0.92), (0.18, -0.84), (-0.12, -0.6), (-0.48, -0.5), (-0.82, -0.26)]


def cape_texture():
    """Tela de la capa: u = ancho (0..1), v = largo. Pliegues verticales,
    trama de nailon balístico y borde superior más oscuro bajo el manto."""
    W, H = 256, 512
    x = np.linspace(0, 1, W)[None, :]
    y = np.linspace(0, 1, H)[:, None]
    folds = 0.5 + 0.5 * np.sin(x * math.pi * 7 + np.sin(y * 3.0) * 1.2) * (0.35 + 0.65 * y)
    folds2 = 0.5 + 0.5 * np.sin(x * math.pi * 17 + 1.3) * 0.4
    n = ndimage.gaussian_filter(rng.standard_normal((H, W)), 1.0)
    weave_ = 1 + 0.06 * np.sin(np.arange(W)[None, :] * 1.7) * np.sin(np.arange(H)[:, None] * 1.7)
    light = 0.55 + 0.5 * folds * 0.8 + 0.15 * folds2 + 0.03 * n
    light = light * weave_ * (0.75 + 0.25 * (1 - y))
    base = hexc("#121a27")
    rgb = np.clip(base[None, None, :] * light[..., None] * 1.25, 0, 1)
    # luz de contorno en el borde exterior (u = 1)
    rim = np.clip((x - 0.88) / 0.12, 0, 1) ** 2
    rgb = rgb + rim[..., None] * STEEL * 0.35 * np.ones_like(y)[..., None]
    a = np.ones((H, W))
    out = np.dstack([np.clip(rgb, 0, 1), a])
    im = Image.fromarray((out * 255).astype(np.uint8), "RGBA")
    p = os.path.join(ROOT, "batman", "cape.png")
    im.save(p, optimize=True)
    print("   batman/cape.png", im.size)


def body_set(folder, P, dims, droid=False):
    ua, fa, th, sh = dims
    upper_arm(P, ua, droid).save(os.path.join(ROOT, folder, "upper_arm.png"))
    forearm(P, fa, droid).save(os.path.join(ROOT, folder, "forearm.png"))
    thigh(P, th, droid).save(os.path.join(ROOT, folder, "thigh.png"))
    shin(P, sh, droid).save(os.path.join(ROOT, folder, "shin.png"))
    boot(P, droid).save(os.path.join(ROOT, folder, "boot.png"))
    torso(P, droid).save(os.path.join(ROOT, folder, "torso.png"))
    cowl(P, droid).save(os.path.join(ROOT, folder, "head.png"))


# ------------------------------------------------------------------ retratos

def portrait_canvas():
    # 200 x 200 unidades (como CinePortrait) a 2,56 px/unidad -> 512 px
    return Canvas(200, 200, 0, 0, ppu=2.56)


def p_suit_bust(cv, coat, shirt=None, tie=None, lapel=True):
    bust = cv.mask_poly([(10, 200), (22, 160), (55, 142), (100, 136), (148, 142), (180, 162), (192, 200)])
    shade(cv, bust, coat, bevel=10, tex=weave(cv, 0.6, 0.04) * grain(cv, 0.05), spec=0.05, rim=0.6)
    if shirt is not None:
        sm = cv.mask_poly([(84, 200), (82, 150), (100, 140), (120, 150), (118, 200)])
        shade(cv, sm, shirt, bevel=4, spec=0.05, rim=0.2)
        col = cv.mask_poly([(80, 152), (100, 166), (98, 140)]) + cv.mask_poly([(122, 152), (102, 166), (104, 140)])
        shade(cv, np.clip(col, 0, 1), shirt * 1.05, bevel=1.5, spec=0.1, rim=0.3)
    if tie is not None:
        tm = cv.mask_poly([(96, 164), (106, 164), (110, 200), (92, 200)])
        shade(cv, tm, tie, bevel=2, spec=0.25, rim=0.3, tex=weave(cv, 1.2, 0.05))
        knot = cv.mask_poly([(95, 156), (107, 156), (105, 166), (97, 166)])
        shade(cv, knot, tie, bevel=1.5, spec=0.3)
    if lapel:
        l1 = cv.mask_poly([(80, 150), (96, 200), (68, 200), (58, 158)])
        l2 = cv.mask_poly([(122, 150), (108, 200), (136, 200), (146, 158)])
        shade(cv, l1, coat * 0.8, bevel=3, spec=0.15, rim=0.5)
        shade(cv, l2, coat * 0.8, bevel=3, spec=0.15, rim=0.5)


def lucius(frame):
    """Lucius Fox, 54 años: elegancia implacable. Pelo gris muy corto,
    bigote y perilla grises, gafas de montura fina, traje marengo de tres piezas."""
    cv = portrait_canvas()
    skin = hexc("#5b3f2f")
    p_suit_bust(cv, hexc("#2c2f36"), shirt=hexc("#dcdfe3"), tie=hexc("#4a1c24"))
    # chaleco
    vest = cv.mask_poly([(82, 160), (90, 200), (114, 200), (122, 160), (112, 168), (101, 186), (92, 168)])
    shade(cv, vest, hexc("#24262b"), bevel=2, rim=0.3)
    # cuello
    neck = cv.mask_poly([(86, 120), (118, 120), (120, 152), (101, 160), (84, 152)])
    shade(cv, neck, skin * 0.8, bevel=5, rim=0.4)
    # cabeza (3/4 mirando a la derecha)
    head = cv.mask_poly([(70, 70), (78, 44), (100, 32), (124, 36), (138, 56), (140, 82), (136, 104), (126, 122), (108, 134), (92, 130), (80, 116), (72, 96)])
    shade(cv, head, skin, bevel=12, spec=0.18, spec_pow=12, rim=0.7, tex=grain(cv, 0.04, 0.8), gloss_dir=np.array([-0.55, -0.83]))
    # sombra noir en el lado derecho de la cara (luz principal desde la izquierda)
    side = cv.mask_poly([(118, 40), (140, 60), (140, 90), (130, 120), (112, 132), (122, 100), (126, 70)])
    cv.fill(ndimage.gaussian_filter(side, 4 * cv.k) * head, (0.05, 0.03, 0.03), 0.45)
    # oreja izquierda
    ear = cv.mask_ellipse((73, 86), 6, 11)
    shade(cv, ear, skin * 0.9, bevel=2, rim=0.3)
    # pelo gris muy corto, frente despejada
    hair = cv.mask_poly([(70, 72), (74, 50), (90, 36), (112, 32), (130, 40), (137, 54), (126, 46), (104, 44), (86, 52), (78, 66)])
    shade(cv, hair, hexc("#9c9a96"), bevel=2, tex=grain(cv, 0.18, 0.25), spec=0.1, rim=0.3)
    # cejas grises
    for (a, b) in [((86, 70), (100, 67)), ((110, 67), (124, 70))]:
        line_stroke(cv, [a, b], 2.6, hexc("#8d8a86"), 0.95)
    # ojos (cansados, analíticos)
    for cx in (94, 117):
        if frame == "blink":
            line_stroke(cv, [(cx - 6, 79), (cx + 6, 79)], 1.4, (0.12, 0.08, 0.07), 1.0)
        else:
            cv.fill(cv.mask_ellipse((cx, 78.5), 6, 3.2), (0.88, 0.85, 0.8), 1.0)
            cv.fill(cv.mask_ellipse((cx + 0.8, 78.5), 2.8, 2.8), (0.12, 0.07, 0.05), 1.0)
            cv.fill(cv.mask_ellipse((cx + 1.8, 77.4), 0.9, 0.9), (1, 1, 1), 0.8)
            line_stroke(cv, [(cx - 6.5, 76), (cx + 6, 75.5)], 1.1, (0.1, 0.06, 0.05), 0.9)
        line_stroke(cv, [(cx - 5, 84), (cx + 5, 84.5)], 0.6, (0.15, 0.1, 0.08), 0.4)   # ojeras
    # gafas de montura fina
    for cx in (94, 117):
        line_stroke(cv, [(cx - 9, 72), (cx + 9, 72), (cx + 9, 85), (cx - 9, 85), (cx - 9, 72)], 0.9, hexc("#b8b2a4"), 0.9)
        glow(cv, (cx - 4, 75), 3, (1, 1, 1), 0.18)
    line_stroke(cv, [(103, 76), (108, 76)], 0.9, hexc("#b8b2a4"), 0.9)
    line_stroke(cv, [(85, 76), (74, 80)], 0.9, hexc("#b8b2a4"), 0.8)
    # nariz
    nose = cv.mask_poly([(104, 82), (110, 98), (114, 102), (106, 104), (100, 102)])
    shade(cv, nose, skin * 1.05, bevel=3, rim=0.2, spec=0.15, gloss_dir=np.array([-0.55, -0.83]))
    line_stroke(cv, [(101, 103), (106, 104.5), (111, 103)], 0.8, (0.12, 0.07, 0.05), 0.7)
    # pliegues nasolabiales
    line_stroke(cv, [(97, 98), (92, 112)], 0.7, (0.15, 0.09, 0.07), 0.5)
    line_stroke(cv, [(116, 98), (120, 111)], 0.7, (0.1, 0.06, 0.05), 0.5)
    # bigote y perilla grises
    mus = cv.mask_poly([(94, 107), (106, 104), (119, 107), (117, 111), (106, 109), (96, 111)])
    shade(cv, mus, hexc("#a6a39e"), bevel=1, tex=grain(cv, 0.2, 0.2), rim=0.2)
    if frame == "talk":
        cv.fill(cv.mask_ellipse((106.5, 114), 6.5, 3.6), (0.12, 0.04, 0.04), 1.0)
        cv.fill(cv.mask_ellipse((106.5, 112), 5, 1.2), (0.85, 0.82, 0.78), 0.7)
    else:
        line_stroke(cv, [(99, 114), (107, 115), (114, 113.5)], 1.0, (0.18, 0.08, 0.07), 0.9)
    goatee = cv.mask_poly([(100, 118), (113, 118), (112, 128), (106, 131), (101, 128)])
    shade(cv, goatee, hexc("#9a9792"), bevel=1, tex=grain(cv, 0.22, 0.2), rim=0.25)
    # luz de contorno acero por la derecha (ventanales de la Torre Wayne)
    line_stroke(cv, [(130, 42), (139, 60), (140, 86), (134, 108)], 1.0, STEEL, 0.35, blur=0.6)
    return cv


def batman_portrait(frame):
    cv = portrait_canvas()
    P = BAT
    # manto y hombros blindados
    bust = cv.mask_poly([(4, 200), (14, 158), (48, 136), (100, 128), (152, 136), (186, 158), (196, 200)])
    shade(cv, bust, P["cape"], bevel=12, tex=weave(cv, 0.5, 0.05), rim=0.7)
    chest = cv.mask_poly([(52, 200), (60, 152), (100, 144), (140, 152), (148, 200)])
    shade(cv, chest, P["plate"], bevel=8, spec=0.4, tex=carbon(cv, 0.35, 0.08), rim=0.5)
    bat = [(-26, 0), (-17, -6), (-12, -2), (-7, -9), (-3, -3), (0, -6), (3, -3), (7, -9), (12, -2), (17, -6), (26, 0), (14, 3), (6, 9), (0, 5), (-6, 9), (-14, 3)]
    emb = cv.mask_poly([(100 + x * 1.1, 178 + y * 1.1) for x, y in bat])
    shade(cv, emb, hexc("#04060a"), bevel=1, spec=0.3, rim=0.3, ao=0)
    # cuello
    neck = cv.mask_poly([(80, 112), (122, 112), (126, 146), (100, 152), (76, 146)])
    shade(cv, neck, P["cowl"], bevel=5, rim=0.5)
    # mandíbula y boca
    jaw = cv.mask_poly([(76, 96), (128, 94), (130, 112), (118, 130), (100, 136), (84, 130), (74, 112)])
    shade(cv, jaw, BAT["skin"], bevel=8, spec=0.15, rim=0.5, tex=grain(cv, 0.05))
    stub = cv.mask_poly([(78, 108), (126, 106), (118, 128), (100, 134), (84, 128)])
    cv.fill(ndimage.gaussian_filter(stub, 3 * cv.k), (0.06, 0.05, 0.05), 0.4)
    if frame == "talk":
        cv.fill(cv.mask_ellipse((102, 117), 9, 3.2), (0.1, 0.03, 0.03), 1.0)
    else:
        line_stroke(cv, [(92, 117), (102, 118), (112, 116.5)], 1.2, (0.12, 0.06, 0.05), 0.95)
    # capucha con orejas
    cowl_m = cv.mask_poly([(66, 110), (62, 70), (68, 44), (84, 32), (100, 30), (118, 32), (134, 44), (140, 70), (136, 110),
                           (128, 96), (116, 92), (104, 96), (100, 104), (96, 96), (84, 92), (74, 96)])
    ears = cv.mask_poly([(72, 46), (76, 4), (88, 34)]) + cv.mask_poly([(130, 46), (126, 4), (114, 34)])
    shade(cv, np.clip(cowl_m + ears, 0, 1), P["cowl"], bevel=10, spec=0.55, tex=carbon(cv, 0.6, 0.05), rim=0.85,
          gloss_dir=np.array([-0.5, -0.86]))
    # nariz de la capucha
    line_stroke(cv, [(100, 60), (100, 92)], 1.0, STEEL, 0.25, blur=0.5)
    # lentes blancas (rasgadas, gesto duro)
    for side in (-1, 1):
        lens = cv.mask_poly([(100 + side * 6, 72), (100 + side * 25, 66), (100 + side * 23, 74), (100 + side * 8, 77)])
        cv.fill(lens, (0.94, 0.97, 1.0), 1.0)
        glow(cv, (100 + side * 15, 71), 9, (0.7, 0.82, 1.0), 0.3)
    # luz de contorno de la ciudad
    line_stroke(cv, [(130, 46), (126, 6)], 0.8, STEEL, 0.6, blur=0.3)
    line_stroke(cv, [(136, 70), (136, 108)], 1.0, STEEL, 0.4, blur=0.5)
    return cv


# ------------------------------------------------------------------ props

def batmobile():
    """Batmóvil de grado militar (vista lateral, frente a la derecha).
    Chasis pesado, placas angulares de blindaje, cabina tintada, ariete
    frontal, turbina trasera. Ruedas aparte (wheel.png)."""
    cv = Canvas(640, 230, -320, -215, ppu=2.0)
    P = BAT
    # sombra bajo el vehículo
    sh = cv.mask_ellipse((0, 2), 300, 10)
    cv.fill(ndimage.gaussian_filter(sh, 4 * cv.k), (0, 0, 0), 0.6)
    hull = cv.mask_poly([(-300, -40), (-306, -96), (-270, -128), (-150, -140), (-70, -170), (40, -176), (130, -150),
                         (230, -128), (296, -104), (312, -70), (300, -40), (240, -30), (-240, -30)])
    shade(cv, hull, hexc("#1b2230"), bevel=10, spec=0.35, tex=carbon(cv, 0.12, 0.05) * grain(cv, 0.03), rim=0.7)
    # placas de blindaje superpuestas
    plates = [
        [(-290, -96), (-262, -124), (-160, -134), (-150, -104), (-280, -86)],
        [(-140, -132), (-66, -162), (-40, -150), (-60, -108), (-146, -104)],
        [(150, -146), (232, -124), (290, -102), (300, -76), (200, -84), (160, -114)],
        [(-250, -70), (-40, -78), (40, -78), (250, -66), (260, -46), (-260, -50)],
    ]
    for pl in plates:
        m = cv.mask_poly(pl)
        shade(cv, m, hexc("#253045"), bevel=4, spec=0.6, tex=carbon(cv, 0.15, 0.06), rim=0.8)
    # cabina tintada
    canopy = cv.mask_poly([(-50, -148), (36, -170), (120, -146), (100, -118), (-40, -112)])
    shade(cv, canopy, hexc("#081019"), bevel=5, spec=1.0, rim=0.6, ao=0.1)
    line_stroke(cv, [(-30, -146), (40, -164), (100, -146)], 1.2, (0.6, 0.75, 0.9), 0.35, blur=0.3)
    glow(cv, (40, -140), 40, hexc("#3f7fb0"), 0.18)
    # ariete frontal y faros
    ram = cv.mask_poly([(270, -70), (330, -64), (324, -40), (270, -36)])
    shade(cv, ram, hexc("#2a3446"), bevel=3, spec=0.7, rim=0.7)
    for y in (-92, -80):
        cv.fill(cv.mask_poly([(286, y), (306, y + 2), (304, y + 6), (284, y + 5)]), (0.95, 0.9, 0.75), 1.0)
        glow(cv, (300, y + 3), 14, (1.0, 0.9, 0.7), 0.5)
    # turbina trasera
    tub = cv.mask_ellipse((-306, -84), 18, 30)
    shade(cv, tub, hexc("#2f3a4e"), bevel=4, spec=0.7, rim=0.6)
    cv.fill(cv.mask_ellipse((-308, -84), 10, 20), (0.05, 0.04, 0.04), 1.0)
    # pasos de rueda
    for x, r in ((-200, 66), (200, 56)):
        arch = cv.mask_ellipse((x, -30), r + 14, r + 10)
        cv.fill(arch * (cv.uy < -30 + 4), (0.01, 0.015, 0.02), 1.0)
    # remaches y líneas de panel
    for x in range(-260, 280, 40):
        cv.fill(cv.mask_ellipse((x, -60), 2, 2), STEEL * 0.8, 0.7)
    line_stroke(cv, [(-300, -100), (-150, -112), (150, -116), (300, -88)], 1.0, STEEL, 0.25, blur=0.2)
    # emblema estampado en la puerta
    bat = [(-26, 0), (-17, -6), (-12, -2), (-7, -9), (-3, -3), (0, -6), (3, -3), (7, -9), (12, -2), (17, -6), (26, 0), (14, 3), (6, 9), (0, 5), (-6, 9), (-14, 3)]
    emb = cv.mask_poly([(20 + x * 0.9, -92 + y * 0.9) for x, y in bat])
    cv.fill(emb, (0.03, 0.04, 0.06), 0.9)
    cv.save(os.path.join(ROOT, "props", "batmobile.png"))


def wheel():
    cv = Canvas(140, 140, -70, -70, ppu=2.0)
    tire = cv.mask_ellipse((0, 0), 68, 68)
    tread = 1 + 0.18 * np.sign(np.sin(np.arctan2(cv.uy, cv.ux) * 28))
    shade(cv, tire, hexc("#101215"), bevel=6, tex=tread, spec=0.2, rim=0.4)
    rim_m = cv.mask_ellipse((0, 0), 40, 40)
    shade(cv, rim_m, hexc("#2c3445"), bevel=4, spec=0.8, rim=0.6, tex=carbon(cv, 0.2, 0.05))
    for k in range(6):
        a = k * math.pi / 3
        spoke = cv.mask_poly([(math.cos(a - 0.12) * 12, math.sin(a - 0.12) * 12), (math.cos(a - 0.2) * 38, math.sin(a - 0.2) * 38),
                              (math.cos(a + 0.2) * 38, math.sin(a + 0.2) * 38), (math.cos(a + 0.12) * 12, math.sin(a + 0.12) * 12)])
        cv.fill(spoke, (0.02, 0.025, 0.03), 0.85)
    hub = cv.mask_ellipse((0, 0), 11, 11)
    shade(cv, hub, GOLD * 0.7, bevel=2, spec=0.8)
    cv.save(os.path.join(ROOT, "props", "wheel.png"))


def drone():
    cv = Canvas(120, 64, -60, -32, ppu=2.5)
    body = cv.mask_poly([(-34, -6), (-22, -16), (22, -16), (36, -4), (26, 10), (-26, 10)])
    shade(cv, body, hexc("#bcc4cc"), bevel=4, spec=0.7, rim=0.6, tex=grain(cv, 0.03))
    for x in (-46, 46):
        arm = cv.mask_poly([(x * 0.5, -10), (x, -14), (x, -10), (x * 0.5, -5)])
        cv.fill(arm, (0.2, 0.22, 0.26), 1.0)
        rotor = cv.mask_ellipse((x, -17), 16, 2.6)
        cv.fill(rotor, (0.55, 0.6, 0.66), 0.55)
        cv.fill(cv.mask_ellipse((x, -15), 3, 3), (0.1, 0.1, 0.12), 1.0)
    eye = cv.mask_ellipse((20, -2), 7, 7)
    shade(cv, eye, hexc("#0b1a24"), bevel=1.5, spec=1.0, ao=0)
    cv.fill(cv.mask_ellipse((21, -2), 3.4, 3.4), DROID["led"], 1.0)
    glow(cv, (21, -2), 10, DROID["led"], 0.4)
    line_stroke(cv, [(-26, 2), (14, 2)], 1.2, DROID["led"], 0.8)
    cv.fill(cv.mask_poly([(-10, 10), (10, 10), (6, 18), (-6, 18)]), (0.2, 0.22, 0.26), 1.0)
    cv.save(os.path.join(ROOT, "props", "drone.png"))


def skyline():
    """Panorama nocturno de Gotham para los ventanales de la Torre Wayne."""
    W, H = 2048, 640
    sky_y = np.linspace(0, 1, H)[:, None]
    sky = (hexc("#0b1424")[None, None, :] * (1 - sky_y[..., None]) + hexc("#1c2333")[None, None, :] * sky_y[..., None]) * np.ones((1, W, 1))
    img = sky.copy()
    r = np.random.default_rng(42)
    for layer, (col, hmin, hmax, wd, light) in enumerate([
            (hexc("#111827"), 160, 330, (40, 110), 0.25), (hexc("#0b1019"), 220, 470, (60, 150), 0.45), (hexc("#05070b"), 300, 560, (80, 200), 0.7)]):
        x = -20
        while x < W:
            w = r.integers(*wd)
            h = r.integers(hmin, hmax)
            top = H - h
            img[top:, max(0, x):min(W, x + w)] = col
            if r.random() < 0.15:   # agujas góticas
                for k in range(30):
                    yy = top - 30 + k
                    hw = int(k * w / 60)
                    img[max(0, yy), max(0, x + w // 2 - hw):min(W, x + w // 2 + hw)] = col
            # ventanas encendidas
            for wy in range(top + 12, H - 6, 14):
                for wx in range(x + 6, x + w - 6, 10):
                    if 0 <= wx < W - 4 and r.random() < light * 0.35:
                        c = np.array([0.95, 0.72, 0.4]) * r.uniform(0.35, 1.0)
                        img[wy:wy + 5, wx:wx + 4] = c
            x += w + r.integers(2, 14)
    # niebla baja y lluvia
    fogv = np.clip((sky_y - 0.55) / 0.45, 0, 1)[..., None] * 0.35
    fogv = fogv * np.ones((1, W, 1))
    img = img * (1 - fogv) + hexc("#33414f") * fogv
    rain = np.zeros((H, W))
    for _ in range(2500):
        x0, y0 = r.integers(0, W), r.integers(0, H)
        for k in range(14):
            yy, xx = y0 + k, x0 - k // 5
            if 0 <= yy < H and 0 <= xx < W:
                rain[yy, xx] = 0.18
    img = img + rain[..., None] * 0.6
    im = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), "RGB").filter(ImageFilter.GaussianBlur(0.6))
    os.makedirs(os.path.join(ROOT, "props"), exist_ok=True)
    im.save(os.path.join(ROOT, "props", "skyline.png"), optimize=True)
    print("   props/skyline.png", im.size)


def main():
    print("Generando sprites en", os.path.abspath(ROOT))
    # Batman: dimensiones de HeroRig (brazo 36/34, muslo 49, espinilla 48)
    body_set("batman", BAT, (36, 34, 49, 48))
    cape_texture()
    # maniquí táctico: dimensiones de ThugRig (31/29, 42/42)
    body_set("droid", DROID, (31, 29, 42, 42), droid=True)
    for fr in ("base", "talk", "blink"):
        lucius(fr).save(os.path.join(ROOT, "portraits", "lucius_%s.png" % fr))
    for fr in ("base", "talk"):
        batman_portrait(fr).save(os.path.join(ROOT, "portraits", "batman_%s.png" % fr))
    batmobile()
    wheel()
    drone()
    skyline()


if __name__ == "__main__":
    main()
