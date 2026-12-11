"""Traje de la vitrina de la Batcueva (armería del Modo Libre y del 8A):
ilustración 2D vectorial de alta definición, sin 3D.

Calca la silueta, la altura y las proporciones del sprite de referencia del
traje (512 x 1024: orejas en la fila 25, suela en la 1003, capa de 22 a 490)
y lo redibuja con acabado *animated series / Arkham*:

  * capucha esculpida con planos angulosos (ceño, pómulos, tabique, mentón del
    maniquí oscuro), orejas afiladas y lentes blancas con brillo interior;
  * placas balísticas facetadas (grafito #242A34 sobre negro carbón #101318)
    con biseles metálicos, micro-textura de Kevlar y murciélago en relieve con
    un hilo de dorado envejecido #C9A24B;
  * hombreras segmentadas, codera, guanteletes con 3 cuchillas, rodilleras
    hexagonales y botas tácticas con hebillas;
  * cinturón dorado con hebilla y compartimentos rectangulares;
  * capa pesada con pliegues verticales y luz de contorno fría #8FB3C4.

Se pinta con Pillow + NumPy a 4x (2048 x 4096, alfa premultiplicado) y se
reduce con LANCZOS a assets/sprites/props/batsuit_display.png (512 x 1024).
Imprime las filas de la coronilla y la suela: BatcaveKit.ArmoryCase las usa
para que el traje mida lo mismo que Bruce Wayne (escala 1:1).

Uso:  python herramientas/traje_vitrina.py [salida.png]
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "sprites", "props", "batsuit_display.png")

OUT_W, OUT_H = 512, 1024
SS = 4                       # supermuestreo
K = float(SS)                # px del lienzo por unidad (unidades = px finales)
W, H = OUT_W * SS, OUT_H * SS
CX = 256.0                   # eje de simetría

CROWN_Y = 74.0               # coronilla de la capucha (sin orejas)
SOLE_Y = 1003.0              # suela


def hexc(s):
    s = s.lstrip("#")
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255.0


INK = hexc("#040507")
CARBON = hexc("#101318")
GRAPHITE = hexc("#242A34")
SUIT = hexc("#12151B")
CAPE = hexc("#0B0E13")
GOLD = hexc("#C9A24B")
RIM = hexc("#8FB3C4")
STEEL = hexc("#4A5566")
LENS = hexc("#EEF6FF")
FACE = hexc("#1A1E25")
LIGHT = np.array([-0.55, -0.835])            # hacia la luz (arriba a la izquierda)
LIGHT /= np.linalg.norm(LIGHT)


def mirror(pts):
    return [(2 * CX - x, y) for x, y in pts]


def lerp(a, b, t):
    return a + (b - a) * t


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


# ---------------------------------------------------------------- lienzo ---
class Canvas:
    def __init__(self):
        self.C = np.zeros((H, W, 3), np.float32)   # color premultiplicado
        self.A = np.zeros((H, W), np.float32)

    def _mask(self, pts, line=0.0, closed=True, blur=0.0, offset=(0.0, 0.0)):
        P = [((x + offset[0]) * K, (y + offset[1]) * K) for x, y in pts]
        pad = line * K + blur * K * 3 + 3
        xs = [p[0] for p in P]
        ys = [p[1] for p in P]
        x0, y0 = max(int(min(xs) - pad), 0), max(int(min(ys) - pad), 0)
        x1, y1 = min(int(max(xs) + pad) + 1, W), min(int(max(ys) + pad) + 1, H)
        if x1 <= x0 or y1 <= y0:
            return None
        im = Image.new("L", (x1 - x0, y1 - y0), 0)
        d = ImageDraw.Draw(im)
        Q = [(x - x0, y - y0) for x, y in P]
        if line:
            d.line(Q + ([Q[0]] if closed else []), fill=255, width=max(1, int(round(line * K))), joint="curve")
        else:
            d.polygon(Q, fill=255)
        if blur:
            im = im.filter(ImageFilter.GaussianBlur(blur * K))
        return (x0, y0, x1, y1), np.asarray(im, np.float32) / 255.0

    @staticmethod
    def coords(box):
        x0, y0, x1, y1 = box
        X = (np.arange(x0, x1, dtype=np.float32) + 0.5) / K
        Y = (np.arange(y0, y1, dtype=np.float32) + 0.5) / K
        return np.meshgrid(X, Y)

    def paint(self, pts, color, alpha=1.0, line=0.0, closed=True, blur=0.0, over=False, add=False):
        """Pinta un polígono (o su trazo). color: RGB o función (X, Y) -> RGB.
        over: solo sobre lo ya pintado. add: suma luz (no tapa)."""
        r = self._mask(pts, line, closed, blur)
        if r is None:
            return
        box, m = r
        x0, y0, x1, y1 = box
        k = m * alpha
        col = color(*self.coords(box)) if callable(color) else np.asarray(color, np.float32)
        c = self.C[y0:y1, x0:x1]
        a = self.A[y0:y1, x0:x1]
        if add:
            c += col * (k * a)[..., None]
        elif over:
            c[...] = c * (1 - k[..., None]) + col * (k * a)[..., None]
        else:
            c[...] = c * (1 - k[..., None]) + col * k[..., None]
            a[...] = a * (1 - k) + k

    def shadow(self, pts, strength=0.5, blur=3.0, offset=(2.0, 4.0)):
        """Sombra proyectada suave sobre lo ya pintado."""
        r = self._mask(pts, blur=blur, offset=offset)
        if r is None:
            return
        (x0, y0, x1, y1), m = r
        self.C[y0:y1, x0:x1] *= (1.0 - m * strength)[..., None]


# ---------------------------------------------------------------- formas ---
def centroid(pts):
    return sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)


def inset(pts, d):
    """Polígono interior a distancia d (inglete limitado)."""
    cx, cy = centroid(pts)
    n = len(pts)
    lines = []
    for i in range(n):
        ax, ay = pts[i]
        bx, by = pts[(i + 1) % n]
        ex, ey = bx - ax, by - ay
        L = math.hypot(ex, ey) or 1.0
        nx, ny = -ey / L, ex / L
        if (cx - (ax + bx) / 2) * nx + (cy - (ay + by) / 2) * ny < 0:
            nx, ny = -nx, -ny
        lines.append(((ax + nx * d, ay + ny * d), (ex, ey)))
    out = []
    for i in range(n):
        (p1, d1), (p2, d2) = lines[i - 1], lines[i]
        den = d1[0] * d2[1] - d1[1] * d2[0]
        if abs(den) < 1e-6:
            q = p2
        else:
            t = ((p2[0] - p1[0]) * d2[1] - (p2[1] - p1[1]) * d2[0]) / den
            q = (p1[0] + d1[0] * t, p1[1] + d1[1] * t)
        vx, vy = pts[i]
        dx, dy = q[0] - vx, q[1] - vy
        L = math.hypot(dx, dy)
        if L > d * 2.6:                       # punta muy aguda: limitar
            q = (vx + dx / L * d * 2.6, vy + dy / L * d * 2.6)
        out.append(q)
    return out


def outward_normal(a, b, c):
    ex, ey = b[0] - a[0], b[1] - a[1]
    L = math.hypot(ex, ey) or 1.0
    nx, ny = ey / L, -ex / L
    mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
    if (mx - c[0]) * nx + (my - c[1]) * ny < 0:
        nx, ny = -nx, -ny
    return nx, ny


def facet_color(base, n, hi, lo, rim=0.45):
    l = n[0] * LIGHT[0] + n[1] * LIGHT[1]
    col = base + (hi - base) * max(l, 0.0) + (lo - base) * max(-l, 0.0)
    if n[0] > 0.25:                                   # contraluz frío a la derecha
        col = col + RIM * (n[0] - 0.25) * rim * 0.5
    return col


def kevlar(base, amp=0.09, period=3.2, grad=0.10):
    """Tejido balístico: trama diagonal fina + degradado hacia la luz."""
    f = 2 * math.pi / period

    def fn(X, Y):
        w = np.sin((X + Y) * f) * np.sin((X - Y) * f)
        g = 1.0 + amp * w - grad * ((X - CX) / 200.0)
        return base * g[..., None]
    return fn


def plate(cv, pts, base=GRAPHITE, bevel=3.0, hi=None, lo=None, ink=0.9, gloss=0.16,
          drop=0.45, rim=0.45, sheen=True):
    """Placa balística facetada: sombra, trazo de tinta, biseles y cara superior."""
    hi = GRAPHITE * 1.75 if hi is None else hi
    lo = CARBON * 0.55 if lo is None else lo
    c = centroid(pts)
    if drop:
        cv.shadow(pts, drop, blur=2.2, offset=(1.6, 3.0))
    cv.paint(pts, INK)
    cv.paint(pts, INK, line=ink * 2)
    inner = inset(pts, bevel)
    n = len(pts)
    for i in range(n):
        a, b = pts[i], pts[(i + 1) % n]
        cv.paint([a, b, inner[(i + 1) % n], inner[i]], facet_color(base, outward_normal(a, b, c), hi, lo, rim))
    xs = [p[0] for p in inner]
    ys = [p[1] for p in inner]
    R = max(max(xs) - min(xs), max(ys) - min(ys), 1.0) * 0.5

    def top(X, Y):
        t = ((X - c[0]) * LIGHT[0] + (Y - c[1]) * LIGHT[1]) / R
        g = 1.0 + gloss * np.clip(t, -1.2, 1.2)
        col = base * g[..., None]
        if sheen:   # reflejo especular diagonal muy suave (metal satinado)
            s = np.exp(-((t - 0.55) / 0.22) ** 2) * 0.06
            col = col + (STEEL * s[..., None])
        return col
    cv.paint(inner, top)
    # filo brillante en las aristas encaradas a la luz
    for i in range(n):
        a, b = inner[i], inner[(i + 1) % n]
        nn = outward_normal(a, b, c)
        l = nn[0] * LIGHT[0] + nn[1] * LIGHT[1]
        if l > 0.35:
            cv.paint([a, b], STEEL * 1.25, alpha=min(1.0, (l - 0.35) * 0.8), line=0.45, closed=False)
    return inner


def rivet(cv, x, y, r=1.6):
    circ = [(x + r * math.cos(t), y + r * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 12, endpoint=False)]
    cv.paint(circ, INK, line=0.5)
    cv.paint(circ, STEEL * 0.8)
    cv.paint([(x - r * 0.5, y - r * 0.5), (x, y - r * 0.6), (x - r * 0.1, y)], STEEL * 2.0, alpha=0.8)


def seam(cv, pts, w=0.6, color=None, alpha=0.9):
    cv.paint(pts, INK if color is None else color, alpha=alpha, line=w, closed=False)


def quad_bezier(p0, p1, p2, n=10):
    out = []
    for i in range(n + 1):
        t = i / n
        out.append(((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0],
                    (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]))
    return out


# ------------------------------------------------------------------ capa ---
CAPE_L = [(112, 246), (84, 292), (62, 450), (42, 650), (28, 850), (22, 990)]


def cape_half(y):
    ys = [p[1] for p in CAPE_L]
    xs = [p[0] for p in CAPE_L]
    return CX - np.interp(y, ys, xs)


def cape_fn(X, Y):
    half = cape_half(Y)
    u = (X - CX) / half
    yn = np.clip((Y - 240.0) / 760.0, 0.0, 1.0)
    # pliegues verticales que se abren hacia el bajo, con borde de sombra duro
    ph = u * math.pi * 5.5 + 0.35 * np.sin(Y / 70.0) * yn
    fold = np.tanh(np.sin(ph) * 3.2)
    tone = 1.0 + 0.55 * fold * (0.4 + 0.6 * yn)
    # interior de la capa (detrás del cuerpo) en sombra
    tone *= 1.0 - 0.5 * (1.0 - smooth(0.45, 0.85, np.abs(u)))
    # degradado vertical: el foco cae desde arriba
    tone *= 1.15 - 0.35 * yn
    col = CAPE * tone[..., None]
    # contraluz frío en los bordes exteriores
    e = smooth(0.86, 1.0, np.abs(u))
    side = np.where(u > 0, 1.0, 0.55)
    col = col + RIM * (e * side * 0.42)[..., None]
    return col


def draw_cape(cv):
    left = CAPE_L
    hem = []
    for x in np.linspace(22, 490, 60):
        u = (x - CX) / cape_half(990.0)
        hem.append((x, 992 + 6.0 * math.sin(u * math.pi * 5.5 - math.pi / 2)))
    top = [(150, 238), (200, 232), (312, 232), (362, 238)]
    pts = top + mirror(left)[::-1][:0] + [(400, 246)] + mirror(left)[1:] + hem[::-1][1:-1] + left[::-1]
    cv.paint(pts, INK, line=1.6)
    cv.paint(pts, cape_fn)


# -------------------------------------------------------------- piernas ---
def draw_leg(cv, m):
    f = (lambda p: mirror(p)) if m else (lambda p: p)
    suit = [(165, 596), (254, 596), (254, 640), (247, 720), (243, 800), (246, 850), (243, 942),
            (171, 942), (170, 850), (167, 800), (169, 720)]
    cv.paint(f(suit), INK, line=1.6)
    cv.paint(f(suit), kevlar(SUIT))
    seam(cv, f([(209, 640), (211, 740)]), 0.5, alpha=0.5)
    # muslo: dos placas en ángulo
    plate(cv, f([(174, 612), (212, 616), (214, 668), (205, 720), (184, 726), (173, 690)]))
    plate(cv, f([(216, 616), (240, 624), (243, 676), (236, 720), (209, 724), (218, 668)]), gloss=0.1)
    rivet(cv, *f([(182, 626)])[0])
    # rodillera hexagonal doble
    knee = [(188, 750), (232, 750), (246, 773), (238, 797), (210, 806), (182, 797), (174, 773)]
    plate(cv, f(knee), bevel=3.2)
    plate(cv, f([(197, 760), (223, 760), (232, 775), (225, 790), (210, 795), (195, 790), (188, 775)]),
          bevel=2.2, drop=0.3)
    # espinillera: dos facetas a lo largo de la arista
    plate(cv, f([(178, 826), (209, 830), (209, 928), (180, 936), (171, 880)]), gloss=0.2)
    plate(cv, f([(209, 830), (241, 826), (247, 880), (240, 936), (209, 928)]), gloss=0.08)
    # bota
    boot = [(168, 934), (245, 934), (250, 972), (253, 994), (158, 994), (160, 966)]
    plate(cv, f(boot), base=CARBON * 1.3, bevel=2.6)
    plate(cv, f([(160, 978), (200, 972), (252, 978), (253, 994), (158, 994)]), base=CARBON * 1.6, bevel=1.6, drop=0.2)
    sole = [(155, 992), (254, 992), (254, 1003), (155, 1003)]
    cv.paint(f(sole), INK)
    for x in range(160, 252, 7):
        cv.paint(f([(x, 997), (x + 3, 997), (x + 3, 1003), (x, 1003)]), CARBON * 1.4)
    # correas con hebillas de acero
    for y in (948, 962):
        strap = [(166, y), (247, y - 2), (248, y + 6), (166, y + 8)]
        plate(cv, f(strap), base=CARBON * 1.1, bevel=1.0, drop=0.35, gloss=0.05)
        bk = [(175, y - 1.5), (187, y - 1.8), (187, y + 9.0), (175, y + 9.3)]
        plate(cv, f(bk), base=STEEL * 0.9, bevel=1.0, drop=0.3, hi=STEEL * 2.0, lo=CARBON)
        cv.paint(f([(178.5, y + 1.8), (183.5, y + 1.8), (183.5, y + 5.6), (178.5, y + 5.6)]), INK)


# ---------------------------------------------------------------- torso ---
TORSO = [(175, 248), (337, 248), (378, 268), (380, 392), (362, 470), (356, 528),
         (156, 528), (150, 470), (132, 392), (134, 268)]


def bat_emblem(cx, cy, w, h):
    """Murciélago propio del traje: alas anchas, orejas cortas y cola en pico."""
    def P(x, y):
        return (cx + x * w * 0.5, cy + (y - 0.5) * h)
    right = [P(0.0, 0.17), P(0.055, 0.0), P(0.085, 0.24), P(0.2, 0.12), P(0.55, 0.06), P(0.82, 0.1), P(1.0, 0.28)]
    bottom = []
    pts_b = [P(1.0, 0.28), P(0.74, 0.62), P(0.45, 0.66), P(0.2, 0.78), P(0.0, 1.0)]
    ctrl = [P(0.8, 0.36), P(0.6, 0.46), P(0.32, 0.5), P(0.1, 0.7)]
    for i in range(4):
        bottom += quad_bezier(pts_b[i], ctrl[i], pts_b[i + 1], 6)[1:]
    half = right + bottom
    left = [(2 * cx - x, y) for x, y in half[::-1]]
    return half + left[1:-1]


def draw_torso(cv):
    cv.paint(TORSO, INK, line=1.8)
    cv.paint(TORSO, kevlar(SUIT, amp=0.1))
    # costuras del traje
    seam(cv, [(256, 380), (256, 528)], 0.6, alpha=0.7)
    for m in (False, True):
        f = mirror if m else (lambda p: p)
        # oblicuos
        plate(cv, f([(150, 392), (186, 398), (192, 458), (185, 516), (161, 518), (149, 462), (142, 420)]),
              base=GRAPHITE * 0.85)
        # abdominales: 3 filas de placas angulosas
        plate(cv, f([(198, 394), (252, 392), (252, 430), (203, 434), (191, 414)]))
        plate(cv, f([(199, 441), (252, 439), (252, 474), (204, 478), (194, 460)]), base=GRAPHITE * 0.95)
        plate(cv, f([(203, 485), (252, 483), (252, 513), (210, 517), (199, 500)]), base=GRAPHITE * 0.9)
        # pectorales
        plate(cv, f([(150, 266), (253, 260), (253, 352), (238, 378), (196, 390), (164, 376), (146, 344)]), bevel=3.6, gloss=0.2)
        for p in [(158, 284), (160, 320), (163, 354)]:
            rivet(cv, *f([p])[0])
    # murciélago en relieve con hilo dorado
    bat = bat_emblem(256, 330, 152, 70)
    cv.shadow(bat, 0.6, blur=2.0, offset=(1.5, 3.0))
    cv.paint(bat, GOLD * 0.55, line=2.6)
    cv.paint(bat, GOLD, line=1.1)
    inner = plate(cv, bat, base=CARBON * 1.15, bevel=2.2, drop=0.0, ink=0.0, hi=GRAPHITE * 1.9, lo=INK, gloss=0.25)
    # filo dorado envejecido (un hilo fino, con brillo arriba a la izquierda)
    cv.paint(bat, GOLD * 1.08, line=0.5)


def draw_hips(cv):
    hips = [(160, 560), (352, 560), (354, 604), (300, 616), (262, 646), (250, 646), (212, 616), (158, 604)]
    cv.paint(hips, INK, line=1.6)
    cv.paint(hips, kevlar(SUIT * 0.92))
    seam(cv, [(212, 612), (256, 642), (300, 612)], 0.6, alpha=0.6)


# ---------------------------------------------------------------- brazos ---
def draw_arm(cv, m):
    f = mirror if m else (lambda p: p)
    upper = [(92, 296), (150, 296), (153, 340), (149, 400), (142, 440), (139, 472), (87, 472), (83, 440), (81, 380), (85, 330)]
    cv.paint(f(upper), INK, line=1.6)
    cv.paint(f(upper), kevlar(SUIT))
    # bíceps: placa partida
    plate(cv, f([(92, 322), (136, 318), (145, 350), (141, 396), (130, 420), (98, 422), (86, 392), (86, 350)]), gloss=0.22)
    seam(cv, f([(114, 330), (112, 414)]), 0.6, alpha=0.7)
    # codera
    plate(cv, f([(91, 426), (131, 424), (140, 444), (129, 466), (95, 467), (84, 446)]), bevel=2.6)
    plate(cv, f([(101, 434), (122, 433), (128, 445), (121, 456), (103, 457), (96, 445)]), bevel=1.6, drop=0.25)
    # cuchillas del guantelete (detrás del borde exterior)
    for k in range(3):
        y = 494 + k * 32
        blade = [(86, y + 2), (48, y - 12), (60, y + 4), (86, y + 22)]
        plate(cv, f(blade), base=STEEL * 0.75, bevel=1.4, hi=STEEL * 2.1, lo=CARBON, gloss=0.3, drop=0.3, rim=0.9)
    # guantelete en dos placas
    plate(cv, f([(84, 470), (138, 470), (136, 536), (82, 540), (79, 504)]), bevel=3.0, gloss=0.2)
    plate(cv, f([(82, 540), (136, 536), (133, 598), (90, 604), (80, 570)]), bevel=3.0)
    for y in (498, 566):
        seam(cv, f([(86, y), (134, y - 2)]), 0.6, alpha=0.8)
    # puño de la manga
    plate(cv, f([(88, 600), (134, 596), (136, 612), (88, 616)]), base=CARBON * 1.4, bevel=1.4, drop=0.3)
    # guante: puño cerrado anguloso
    glove = [(86, 612), (137, 610), (143, 632), (140, 660), (124, 676), (100, 676), (85, 662), (80, 632)]
    plate(cv, f(glove), base=CARBON * 1.5, bevel=2.8, gloss=0.2)
    # protector de nudillos y dedos cerrados
    plate(cv, f([(88, 632), (136, 630), (140, 642), (134, 650), (90, 652), (84, 642)]), base=GRAPHITE, bevel=1.6,
          drop=0.35, gloss=0.25)
    for i in range(4):
        x = 90 + i * 11
        fing = [(x, 651), (x + 10, 651), (x + 10.5, 668 - abs(i - 1.5) * 2), (x + 5, 672 - abs(i - 1.5) * 2), (x, 668 - abs(i - 1.5) * 2)]
        plate(cv, f(fing), base=CARBON * 1.7, bevel=1.3, drop=0.25, gloss=0.25)
    # pulgar (lado del cuerpo)
    plate(cv, f([(130, 618), (144, 626), (145, 648), (136, 654), (128, 640)]), base=CARBON * 1.6, bevel=1.4, drop=0.3)


def draw_shoulders(cv):
    for m in (False, True):
        f = mirror if m else (lambda p: p)
        plate(cv, f([(88, 292), (152, 288), (147, 312), (97, 320), (84, 308)]), base=GRAPHITE * 0.9, bevel=2.6)
        plate(cv, f([(80, 266), (158, 264), (155, 290), (100, 298), (77, 286)]), base=GRAPHITE * 0.95, bevel=2.8)
        plate(cv, f([(97, 238), (142, 230), (162, 244), (160, 268), (100, 274), (82, 262)]), bevel=3.2, gloss=0.22)
        rivet(cv, *f([(102, 256)])[0])
        # trapecio: placa inclinada del cuello al hombro (sin "salchicha")
        plate(cv, f([(232, 212), (160, 236), (150, 252), (176, 258), (236, 250)]), base=GRAPHITE * 0.9, bevel=2.6)


def draw_belt(cv):
    gold_hi, gold_lo = hexc("#D9B866"), hexc("#4A3812")
    aged = lambda X, Y: GOLD[None, None, :] * (0.9 + 0.1 * np.sin(X * 0.9) * np.sin(Y * 1.3))[..., None]
    strap = [(156, 530), (356, 530), (358, 572), (154, 572)]
    plate(cv, strap, base=GOLD * 0.48, bevel=2.0, hi=gold_hi, lo=gold_lo, gloss=0.2, drop=0.55, rim=0.2)
    seam(cv, [(158, 538), (354, 538)], 0.5, color=gold_lo, alpha=0.8)
    seam(cv, [(158, 564), (354, 564)], 0.5, color=gold_lo, alpha=0.8)
    for m in (False, True):
        f = mirror if m else (lambda p: p)
        for x0, x1, y0 in [(160, 184, 522), (188, 211, 522), (214, 231, 526)]:
            pouch = [(x0, y0), (x1, y0), (x1, 574), (x0, 574)]
            plate(cv, f(pouch), base=GOLD * 0.62, bevel=1.8, hi=gold_hi, lo=gold_lo, gloss=0.25, drop=0.4, rim=0.2)
            flap = [(x0 - 0.5, y0 - 0.5), (x1 + 0.5, y0 - 0.5), (x1 + 0.5, y0 + 15), (x0 - 0.5, y0 + 15)]
            plate(cv, f(flap), base=GOLD * 0.74, bevel=1.4, hi=gold_hi, lo=gold_lo, gloss=0.3, drop=0.35, rim=0.2)
            cx = (x0 + x1) / 2
            rivet(cv, *f([(cx, y0 + 10)])[0], r=1.4)
        cv.paint(f([(160, 574), (231, 574)]), gold_lo, alpha=0.7, line=0.8, closed=False)
    buckle = [(234, 518), (278, 518), (284, 542), (278, 568), (234, 568), (228, 542)]
    plate(cv, buckle, base=GOLD * 0.82, bevel=3.0, hi=gold_hi, lo=gold_lo, gloss=0.35, drop=0.6, rim=0.2)
    well = [(242, 527), (270, 527), (270, 559), (242, 559)]
    cv.paint(well, gold_lo * 0.7)
    plate(cv, [(245, 530), (267, 530), (267, 556), (245, 556)], base=GOLD * 0.8, bevel=1.6,
          hi=gold_hi, lo=gold_lo, drop=0.5, gloss=0.3, rim=0.2)
    cv.paint(bat_emblem(256, 543, 18, 9), gold_lo * 0.6)


# ---------------------------------------------------------------- cabeza ---
COWL_L = [(256, 74), (234, 76), (224, 81), (209, 24), (199, 99), (196, 128), (199, 160),
          (205, 190), (218, 205), (236, 177), (256, 171)]


def draw_head(cv):
    # cuello corto: gola blindada entre la capucha y el pecho
    gorget = [(232, 196), (280, 196), (290, 238), (256, 252), (222, 238)]
    plate(cv, gorget, base=GRAPHITE * 0.8, bevel=2.4, drop=0.5)
    seam(cv, [(256, 212), (256, 250)], 0.6, alpha=0.6)
    # rostro del maniquí oscuro: mandíbula esculpida, sin boca marcada
    face = [(220, 160), (292, 160), (297, 188), (288, 205), (272, 214), (240, 214), (224, 205), (215, 188)]
    plate(cv, face, base=FACE, bevel=1.0, drop=0.0, gloss=0.25, sheen=False)
    seam(cv, [(217, 188), (228, 203), (244, 212)], 0.6, alpha=0.8)            # línea de mandíbula
    seam(cv, [(295, 188), (284, 203), (268, 212)], 0.6, alpha=0.8)
    # capucha
    cowl = COWL_L + mirror(COWL_L[1:-1])[::-1]
    cv.shadow(cowl, 0.6, blur=3.0, offset=(1.5, 4.0))
    cv.paint(cowl, INK, line=2.0)
    base = GRAPHITE * 0.92

    def cowl_fn(X, Y):
        t = ((X - 256) * LIGHT[0] + (Y - 130) * LIGHT[1]) / 70.0
        g = 1.0 + 0.22 * np.clip(t, -1.2, 1.2)
        top = np.exp(-(((X - 240) / 26) ** 2 + ((Y - 92) / 18) ** 2)) * 0.10   # brillo del foco en la coronilla
        return base * g[..., None] + STEEL[None, None, :] * top[..., None]
    cv.paint(cowl, cowl_fn)
    for m in (False, True):
        f = mirror if m else (lambda p: p)
        lit = 1.0 if not m else 0.0
        # cara interior de la oreja (faceta)
        cv.paint(f([(209, 30), (224, 81), (214, 90)]), lerp(GRAPHITE * 0.6, GRAPHITE * 1.5, lit))
        cv.paint(f([(209, 30), (214, 90), (201, 98)]), lerp(GRAPHITE * 1.25, GRAPHITE * 0.7, lit))
        # sien y pómulo: planos angulosos
        cv.paint(f([(199, 112), (214, 118), (219, 150), (205, 160), (198, 140)]), base * lerp(0.7, 1.3, lit), alpha=0.9)
        cv.paint(f([(205, 160), (219, 150), (240, 156), (236, 177), (218, 205), (205, 190)]),
                 base * lerp(0.62, 1.18, lit), alpha=0.95)
        seam(cv, f([(205, 160), (219, 150), (240, 156)]), 0.7, alpha=0.9)
        seam(cv, f([(219, 150), (214, 118)]), 0.5, alpha=0.6)
        # ceño marcado: arista del entrecejo
        brow = [(203, 120), (244, 128), (254, 140), (252, 145), (241, 136), (206, 128)]
        cv.paint(f(brow), base * lerp(0.75, 1.75, lit))
        seam(cv, f([(206, 129), (241, 137), (252, 146)]), 1.0)
        # cuenca del ojo
        cv.paint(f([(210, 131), (241, 138), (249, 148), (243, 154), (219, 154), (208, 143)]), INK * 1.5)
        # tabique: dos planos
        cv.paint(f([(256, 142), (256, 171), (236, 177), (246, 158)]), base * lerp(0.7, 1.4, lit))
        # frente: plano que baja en V hacia el entrecejo
        cv.paint(f([(256, 80), (256, 128), (244, 128), (205, 118), (203, 104)]), base * lerp(0.92, 1.12, lit), alpha=0.85)
    seam(cv, [(256, 140), (256, 168)], 0.6, alpha=0.7)
    seam(cv, [(256, 96), (256, 118)], 0.5, alpha=0.35)
    # lentes blancas (brillo interior + halo)
    for m in (False, True):
        f = mirror if m else (lambda p: p)
        lens = f([(213, 136), (240, 141), (246, 147), (241, 150), (221, 149), (211, 142)])
        cv.paint(lens, hexc("#9FB8CC"))
        cv.paint(inset(lens, 0.9), LENS)
        core = f([(221, 142), (238, 144), (240, 147), (224, 147)])
        cv.paint(core, np.array([1.0, 1.0, 1.0]), alpha=1.0)


def glow(cv):
    """Halo de las lentes y luz de contorno global (fría) sobre la silueta."""
    for m in (False, True):
        f = mirror if m else (lambda p: p)
        lens = f([(213, 136), (240, 141), (246, 147), (241, 150), (221, 149), (211, 142)])
        cv.paint(lens, hexc("#CFE6FF") * 0.55, blur=2.5, add=True)
    # contorno: píxeles del borde de la silueta (izquierda tenue, derecha marcada)
    A = cv.A
    r = int(2.2 * K)
    right = np.zeros_like(A)
    right[:, :-r] = A[:, r:]
    left = np.zeros_like(A)
    left[:, r:] = A[:, :-r]
    up = np.zeros_like(A)
    up[r:, :] = A[:-r, :]
    edge_r = np.clip(A - right, 0, 1)
    edge_l = np.clip(A - left, 0, 1)
    edge_u = np.clip(A - up, 0, 1)
    em = Image.fromarray((edge_r * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(K * 0.8))
    el = Image.fromarray((edge_l * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(K * 0.8))
    eu = Image.fromarray((edge_u * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(K * 0.8))
    e = (np.asarray(em, np.float32) * 0.55 + np.asarray(el, np.float32) * 0.22
         + np.asarray(eu, np.float32) * 0.18) / 255.0
    cv.C += RIM[None, None, :] * (e * A)[..., None]


def spotlight(cv):
    """Foco cenital de la vitrina: más luz en cabeza y pecho, cae hacia las botas."""
    Y = (np.arange(H, dtype=np.float32)[:, None] + 0.5) / K
    X = (np.arange(W, dtype=np.float32)[None, :] + 0.5) / K
    f = 1.08 - 0.42 * np.clip((Y - 60) / 940.0, 0, 1) - 0.22 * ((X - CX) / 240.0) ** 2
    cv.C *= np.clip(f, 0.5, 1.2)[..., None]


def render():
    cv = Canvas()
    draw_cape(cv)
    for m in (False, True):
        draw_leg(cv, m)
    draw_hips(cv)
    draw_torso(cv)
    for m in (False, True):
        draw_arm(cv, m)
    draw_belt(cv)
    draw_shoulders(cv)
    draw_head(cv)
    spotlight(cv)
    glow(cv)
    return cv


def downsample(cv):
    chans = [cv.C[..., i] for i in range(3)] + [cv.A]
    small = [np.asarray(Image.fromarray(np.ascontiguousarray(c), "F").resize((OUT_W, OUT_H), Image.LANCZOS))
             for c in chans]
    a = np.clip(small[3], 0, 1)
    rgb = np.stack(small[:3], -1) / np.maximum(a, 1e-4)[..., None]
    rgb = np.where(a[..., None] > 1e-3, rgb, 0.0)
    return Image.fromarray((np.dstack([np.clip(rgb, 0, 1), a]) * 255 + 0.5).astype(np.uint8), "RGBA")


def main(argv):
    out = argv[0] if argv else OUT
    img = downsample(render())
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    img.save(out, optimize=True)
    a = np.asarray(img)[..., 3]
    rows = np.nonzero(a.max(axis=1) > 24)[0]
    print("traje ->", os.path.normpath(out), img.size, "filas opacas %d..%d" % (rows.min(), rows.max()))
    print("SUIT_TOP_PX = %.1f   SUIT_SOLE_PX = %.1f   (traje %.1f px)" % (CROWN_Y, SOLE_Y, SOLE_Y - CROWN_Y))


if __name__ == "__main__":
    main(sys.argv[1:])
