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
# Prototipo NS-9 sin pintar: Kevlar crudo gris oliva y placas de carbono desnudo
RAW = dict(suit=hexc("#4a4b43"), suit_dark=hexc("#2b2c27"), plate=hexc("#3a3e45"), plate_hi=hexc("#6d7580"),
           boot=hexc("#25272b"), cowl=hexc("#3a3e45"), skin=hexc("#7a5f50"), cape=hexc("#2b2c27"))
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


def torso(P, droid=False, emblem=True):
    # pelvis en (0,0), pecho a -62 (arriba = -y). +x = delante.
    cv = Canvas(64, 96, -30, -84)
    body = cv.mask_poly([(-16, 4), (16, 4), (19, -20), (26, -50), (24, -64), (15, -72), (-17, -72), (-24, -60), (-21, -34), (-18, -18)])
    shade(cv, body, P["suit"], bevel=6, tex=(weave(cv) * grain(cv, 0.04) if not droid else grain(cv, 0.03)), spec=0.07 if not droid else 0.25)
    if not droid:
        # coraza pectoral de fibra de carbono
        plate = cv.mask_poly([(-17, -40), (-12, -66), (14, -68), (24, -60), (25, -46), (19, -36), (0, -34)])
        shade(cv, plate, P["plate"], bevel=3, spec=0.5, tex=carbon(cv), rim=0.6)
        # el emblema del murciélago no se hornea: HeroRig estampa en tiempo de
        # ejecución res://assets/batman_logo.png (herramientas/generar_logo.py)
        if not emblem:
            # placa pectoral lisa, con marcas de rotulador de taller y remaches
            for (rx, ry) in ((-8, -60), (18, -62), (20, -42), (-10, -42)):
                cv.fill(cv.mask_ellipse((rx, ry), 1.1, 1.1), (0.75, 0.78, 0.82), 0.8)
            line_stroke(cv, [(0, -58), (12, -52)], 0.6, (0.85, 0.82, 0.6), 0.55)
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


def body_set(folder, P, dims, droid=False, raw=False):
    ua, fa, th, sh = dims
    upper_arm(P, ua, droid).save(os.path.join(ROOT, folder, "upper_arm.png"))
    forearm(P, fa, droid).save(os.path.join(ROOT, folder, "forearm.png"))
    thigh(P, th, droid).save(os.path.join(ROOT, folder, "thigh.png"))
    shin(P, sh, droid).save(os.path.join(ROOT, folder, "shin.png"))
    boot(P, droid).save(os.path.join(ROOT, folder, "boot.png"))
    torso(P, droid, emblem=not raw).save(os.path.join(ROOT, folder, "torso.png"))
    if not raw:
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
    """Retrato de novela gráfica neo-noir (256x256): orejas afiladas, ceño
    marcado sobre lentes blancas, mandíbula angulosa y doble luz de contorno
    (acero #8FB3C4 por la derecha, dorado envejecido #C9A24B por la izquierda)."""
    cv = portrait_canvas()
    P = BAT
    key_l = np.array([-0.62, -0.78])
    # capa y hombros blindados
    bust = cv.mask_poly([(0, 200), (8, 166), (40, 140), (100, 130), (160, 140), (192, 166), (200, 200)])
    shade(cv, bust, P["cape"], bevel=14, tex=weave(cv, 0.5, 0.05), rim=0.8)
    chest = cv.mask_poly([(48, 200), (58, 154), (100, 144), (142, 154), (152, 200)])
    shade(cv, chest, P["plate"], bevel=9, spec=0.45, tex=carbon(cv, 0.35, 0.08), rim=0.55)
    bat = [(-28, 0), (-18, -6), (-13, -2), (-8, -10), (-3, -3), (0, -7), (3, -3), (8, -10), (13, -2), (18, -6), (28, 0), (15, 3), (6, 10), (0, 5), (-6, 10), (-15, 3)]
    emb = cv.mask_poly([(100 + x * 1.15, 180 + y * 1.15) for x, y in bat])
    shade(cv, emb, hexc("#03050a"), bevel=1, spec=0.35, rim=0.3, ao=0)
    # cuello de la capucha
    neck = cv.mask_poly([(76, 114), (124, 114), (130, 148), (100, 156), (70, 148)])
    shade(cv, neck, P["cowl"], bevel=6, rim=0.5)
    # mandíbula angulosa: planos duros, mentón cuadrado con hendidura
    jaw = cv.mask_poly([(72, 94), (128, 94), (132, 108), (124, 128), (110, 138), (90, 138), (76, 128), (68, 108)])
    shade(cv, jaw, hexc("#8a6b58"), bevel=6, spec=0.2, rim=0.4, tex=grain(cv, 0.05), gloss_dir=key_l)
    # plano en sombra del lado derecho de la cara y bajo los pómulos
    side = cv.mask_poly([(108, 96), (128, 94), (132, 108), (124, 128), (110, 138), (104, 126)])
    cv.fill(ndimage.gaussian_filter(side, 2.2 * cv.k), (0.08, 0.05, 0.05), 0.55)
    for sx in (-1, 1):
        cheek = cv.mask_poly([(100 + sx * 10, 104), (100 + sx * 28, 100), (100 + sx * 24, 116)])
        cv.fill(ndimage.gaussian_filter(cheek, 2 * cv.k), (0.1, 0.06, 0.05), 0.4)
    stub = cv.mask_poly([(76, 110), (124, 110), (118, 132), (100, 138), (82, 132)])
    cv.fill(ndimage.gaussian_filter(stub, 3 * cv.k), (0.05, 0.04, 0.04), 0.45)
    line_stroke(cv, [(100, 131), (100, 137)], 0.9, (0.18, 0.1, 0.08), 0.6, blur=0.4)
    if frame == "talk":
        cv.fill(cv.mask_ellipse((101, 119), 9, 3.4), (0.1, 0.03, 0.03), 1.0)
    else:
        line_stroke(cv, [(90, 119), (101, 120.5), (112, 118.5)], 1.3, (0.12, 0.05, 0.04), 0.95)
    line_stroke(cv, [(86, 126), (114, 126)], 0.8, (0.95, 0.85, 0.75), 0.12, blur=0.6)
    # capucha con orejas altas y afiladas, ligeramente abiertas
    cowl_m = cv.mask_poly([(64, 112), (58, 72), (64, 46), (80, 30), (100, 27), (120, 30), (136, 46), (142, 72), (136, 112),
                           (128, 98), (116, 92), (104, 97), (100, 106), (96, 97), (84, 92), (72, 98)])
    ears = cv.mask_poly([(68, 50), (70, 0), (74, -2), (86, 34)]) + cv.mask_poly([(132, 50), (130, 0), (126, -2), (114, 34)])
    shade(cv, np.clip(cowl_m + ears, 0, 1), P["cowl"], bevel=11, spec=0.6, tex=carbon(cv, 0.6, 0.05), rim=0.9,
          gloss_dir=np.array([-0.5, -0.86]))
    # ceño: arista en V que baja hacia la nariz y sombra profunda sobre las lentes
    brow = cv.mask_poly([(66, 62), (100, 74), (134, 62), (134, 67), (100, 80), (66, 67)])
    shade(cv, brow, P["cowl"] * 1.6, bevel=2.5, spec=0.8, rim=0.4, gloss_dir=np.array([-0.3, -0.95]))
    under = cv.mask_poly([(70, 68), (100, 80), (130, 68), (128, 80), (100, 88), (72, 80)])
    cv.fill(ndimage.gaussian_filter(under, 1.6 * cv.k), (0.0, 0.0, 0.01), 0.7)
    line_stroke(cv, [(100, 80), (100, 96)], 1.1, STEEL, 0.3, blur=0.5)
    # lentes blancas luminosas, rasgadas hacia dentro
    for side in (-1, 1):
        lens = cv.mask_poly([(100 + side * 7, 82), (100 + side * 27, 72), (100 + side * 25, 80), (100 + side * 9, 86)])
        glow(cv, (100 + side * 17, 79), 13, (0.75, 0.86, 1.0), 0.35)
        cv.fill(lens, (0.96, 0.98, 1.0), 1.0)
    # luz de contorno: acero por la derecha, dorado envejecido por la izquierda
    line_stroke(cv, [(130, 0), (132, 50), (142, 72), (136, 112)], 1.2, STEEL, 0.75, blur=0.35)
    line_stroke(cv, [(160, 140), (192, 166)], 1.4, STEEL, 0.5, blur=0.5)
    line_stroke(cv, [(70, 0), (68, 50), (58, 72), (64, 112)], 1.2, GOLD, 0.6, blur=0.35)
    line_stroke(cv, [(68, 108), (76, 128), (90, 138)], 1.0, GOLD, 0.45, blur=0.4)
    line_stroke(cv, [(8, 166), (40, 140)], 1.4, GOLD, 0.35, blur=0.5)
    return cv


# ------------------------------------------------------------------ props

def batmobile():
    """Batmóvil inspirado en el modelo de 1989 (vista lateral, frente a la
    derecha): carrocería larga y baja en negro brillante, toma de aire baja y
    afilada integrada en el morro (de perfil, la turbina se ve de canto), pasos de rueda esculpidos, cabina baja blindada y alerones traseros
    en ala de murciélago. Ruedas aparte (wheel.png); la llama de postcombustión
    se dibuja en el juego."""
    cv = Canvas(660, 230, -330, -215, ppu=2.0)
    gloss = hexc("#0b0d12")
    sh = cv.mask_ellipse((0, 2), 310, 10)
    cv.fill(ndimage.gaussian_filter(sh, 4 * cv.k), (0, 0, 0), 0.6)
    # alerones traseros en ala de murciélago (detrás de la carrocería)
    fin = cv.mask_poly([(-120, -112), (-210, -150), (-262, -196), (-282, -212), (-300, -186), (-318, -160),
                        (-330, -132), (-300, -112)])
    # festón del borde de salida del ala: tres mordidas como en un ala de murciélago
    for cx, cy, r in ((-292, -196, 13), (-310, -170, 12), (-322, -146, 10)):
        fin = fin * (1.0 - cv.mask_ellipse((cx, cy), r, r))
    shade(cv, fin, gloss, bevel=6, spec=0.9, spec_pow=26, rim=0.9)
    line_stroke(cv, [(-120, -112), (-210, -150), (-262, -196), (-276, -206)], 1.0, STEEL, 0.55, blur=0.2)
    # carrocería larga y baja
    hull = cv.mask_poly([(-322, -48), (-326, -96), (-300, -116), (-160, -124), (-70, -132), (-40, -150), (60, -154),
                         (110, -130), (200, -116), (280, -104), (316, -92), (328, -70), (322, -48), (250, -36), (-250, -36)])
    shade(cv, hull, gloss, bevel=12, spec=1.0, spec_pow=30, tex=grain(cv, 0.02), rim=0.85)
    # reflejo largo de la ciudad sobre la laca negra
    line_stroke(cv, [(-300, -104), (-160, -112), (-60, -120), (120, -118), (290, -96)], 2.2, (0.75, 0.85, 0.95), 0.22, blur=1.2)
    line_stroke(cv, [(-280, -60), (-120, -64), (130, -64), (300, -60)], 1.0, (0.6, 0.72, 0.85), 0.18, blur=0.6)
    # pasos de rueda esculpidos (aleta abultada sobre cada rueda)
    for x, r in ((-200, 64), (200, 56)):
        fender = cv.mask_ellipse((x, -50), r + 26, r + 18) * (cv.uy < -40)
        shade(cv, fender * (cv.uy > -130), gloss, bevel=8, spec=0.9, spec_pow=26, rim=0.8)
        # hueco del paso de rueda: transparente para que la rueda (sprite aparte,
        # detrás de la carrocería) se vea girar; borde interior oscuro
        wc = (x, -64 if x < 0 else -56)
        rim_m = cv.mask_ellipse(wc, r + 12, r + 12) * (cv.uy < -30)
        hole = cv.mask_ellipse(wc, r + 6, r + 6) * (cv.uy < -30)
        cv.fill(np.clip(rim_m - hole, 0, 1), (0.01, 0.012, 0.016), 1.0)
        cv.a = cv.a * (1.0 - hole)
    # faldón inferior con tomas laterales
    for x0 in (-130, 40):
        vent = cv.mask_poly([(x0, -58), (x0 + 90, -60), (x0 + 84, -48), (x0 + 4, -46)])
        cv.fill(vent, (0.02, 0.025, 0.03), 0.9)
        for k in range(5):
            line_stroke(cv, [(x0 + 10 + k * 16, -58), (x0 + 6 + k * 16, -48)], 1.0, STEEL, 0.25)
    # cabina baja blindada con cristal tintado
    canopy = cv.mask_poly([(-58, -132), (-34, -150), (56, -153), (104, -132), (60, -126), (-40, -124)])
    shade(cv, canopy, hexc("#05080e"), bevel=5, spec=1.0, rim=0.6, ao=0.1)
    line_stroke(cv, [(-36, -146), (52, -149), (92, -134)], 1.2, (0.6, 0.75, 0.9), 0.4, blur=0.3)
    glow(cv, (20, -138), 34, hexc("#3f7fb0"), 0.14)
    # toma de aire delantera: ranura baja en cuña integrada en el morro, con
    # labio superior de acero, deflectores y el resplandor tenue de la turbina
    # vista de canto en el fondo del conducto
    lip = cv.mask_poly([(274, -90), (312, -88), (330, -78), (327, -74), (308, -82), (276, -84)])
    shade(cv, lip, hexc("#1d222b"), bevel=2, spec=1.0, spec_pow=30, rim=0.9)
    duct = cv.mask_poly([(276, -84), (308, -82), (327, -74), (322, -66), (300, -68), (280, -76)])
    cv.fill(duct, (0.008, 0.01, 0.014), 1.0)
    glow(cv, (292, -77), 10, hexc("#ff8a3c"), 0.10)
    for k in range(4):
        x0 = 288 + k * 9
        line_stroke(cv, [(x0, -82 + k * 0.8), (x0 - 4, -72 + k * 0.8)], 0.8, STEEL, 0.35)
    line_stroke(cv, [(276, -84), (308, -82), (328, -75)], 0.8, (0.75, 0.85, 0.95), 0.55, blur=0.2)
    # cuchilla inferior del morro (splitter)
    blade = cv.mask_poly([(272, -48), (322, -51), (338, -46), (324, -42), (274, -43)])
    shade(cv, blade, hexc("#14171d"), bevel=1.5, spec=0.9, rim=0.8)
    # faros estrechos bajo la toma de aire
    for y in (-62, -56):
        cv.fill(cv.mask_poly([(302, y), (324, y - 1), (322, y + 3), (300, y + 3)]), (0.95, 0.9, 0.75), 1.0)
        glow(cv, (318, y + 1), 10, (1.0, 0.9, 0.7), 0.45)
    # tobera de postcombustión trasera
    noz = cv.mask_poly([(-326, -98), (-306, -102), (-306, -66), (-326, -70)])
    shade(cv, noz, hexc("#2b313c"), bevel=3, spec=0.8, rim=0.7)
    cv.fill(cv.mask_ellipse((-326, -84), 6, 15), (0.05, 0.02, 0.01), 1.0)
    # líneas de panel
    line_stroke(cv, [(-40, -124), (-40, -60)], 0.8, STEEL, 0.2)
    line_stroke(cv, [(104, -128), (110, -60)], 0.8, STEEL, 0.2)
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
    hub = cv.mask_ellipse((0, 0), 13, 13)
    shade(cv, hub, hexc("#0b0d12"), bevel=2, spec=0.9)
    bat = [(-26, 0), (-17, -6), (-12, -2), (-7, -9), (-3, -3), (0, -6), (3, -3), (7, -9), (12, -2), (17, -6), (26, 0), (14, 3), (6, 9), (0, 5), (-6, 9), (-14, 3)]
    cv.fill(cv.mask_poly([(x * 0.42, y * 0.42) for x, y in bat]), GOLD * 0.85, 1.0)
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
    # prototipo NS-9 sin pintar (arnés de Ciencias Aplicadas, sin emblema ni capucha)
    body_set("batman_raw", RAW, (36, 34, 49, 48), raw=True)
    # maniquí táctico: dimensiones de ThugRig (31/29, 42/42)
    body_set("droid", DROID, (31, 29, 42, 42), droid=True)
    for fr in ("base", "talk", "blink"):
        lucius(fr).save(os.path.join(ROOT, "portraits", "lucius_%s.png" % fr))
    for fr in ("base", "talk"):
        batman_portrait(fr).save(os.path.join(ROOT, "portraits", "batman_%s.png" % fr), final_size=(512, 512))
    batmobile()
    wheel()
    drone()
    skyline()


if __name__ == "__main__":
    main()
