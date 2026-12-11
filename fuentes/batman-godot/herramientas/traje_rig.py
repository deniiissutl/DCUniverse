"""Piezas PNG del Batman jugable (HeroRig, vista lateral) con el diseño
definitivo del traje de la vitrina (herramientas/traje_vitrina.py):

  * placas balísticas facetadas en grafito #242A34 sobre negro carbón #101318,
    con biseles, filo de luz y contraluz acero #8FB3C4;
  * emblema del murciélago en el pecho con hilo de dorado envejecido #C9A24B;
  * cinturón táctico dorado con bolsillos rectangulares y hebilla con murciélago;
  * guanteletes con 3 cuchillas, codera, rodillera hexagonal, espinillera
    segmentada y botas tácticas con hebillas;
  * capucha de planos angulosos, orejas afiladas y lentes blancas.

Genera assets/sprites/batman/*.png (traje terminado) y batman_raw/*.png
(prototipo NS-9 sin pintar del Capítulo 3: Kevlar crudo, placas de carbono
desnudo, sin emblema y con el cinturón sin dorar). Mismas medidas que antes:
HeroRig y RigBase.LIMB_TEX no cambian.

Uso:  python herramientas/generar_sprites.py batman
"""
import math

import numpy as np

import generar_sprites as gs
from generar_sprites import Canvas, hexc, weave, carbon, grain, line_stroke, glow, STEEL, GOLD, KEY, HEAD_PROFILE

INK = hexc("#040507")

FINAL = dict(suit=hexc("#12151B"), plate=hexc("#242A34"), dark=hexc("#101318"), boot=hexc("#0E1116"),
             cowl=hexc("#20262F"), skin=hexc("#7a5f50"), hi=hexc("#4A5566"),
             belt=GOLD, belt_hi=hexc("#D9B866"), belt_lo=hexc("#4A3812"), emblem=True)
# prototipo sin pintar: Kevlar oliva, carbono desnudo y correaje gris
RAW = dict(suit=hexc("#4a4b43"), plate=hexc("#3a3e45"), dark=hexc("#2b2c27"), boot=hexc("#25272b"),
           cowl=hexc("#3a3e45"), skin=hexc("#7a5f50"), hi=hexc("#6d7580"),
           belt=hexc("#5b5f66"), belt_hi=hexc("#9aa1aa"), belt_lo=hexc("#202226"), emblem=False)


# ------------------------------------------------------------------ placas facetadas

def _centroid(pts):
    return sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)


def _inset(pts, d):
    cx, cy = _centroid(pts)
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
        if abs(den) < 1e-9:
            q = p2
        else:
            t = ((p2[0] - p1[0]) * d2[1] - (p2[1] - p1[1]) * d2[0]) / den
            q = (p1[0] + d1[0] * t, p1[1] + d1[1] * t)
        vx, vy = pts[i]
        dx, dy = q[0] - vx, q[1] - vy
        L = math.hypot(dx, dy)
        if L > d * 2.6:
            q = (vx + dx / L * d * 2.6, vy + dy / L * d * 2.6)
        out.append(q)
    return out


def _normal(a, b, c):
    ex, ey = b[0] - a[0], b[1] - a[1]
    L = math.hypot(ex, ey) or 1.0
    nx, ny = ey / L, -ex / L
    if ((a[0] + b[0]) / 2 - c[0]) * nx + ((a[1] + b[1]) / 2 - c[1]) * ny < 0:
        nx, ny = -nx, -ny
    return nx, ny


def plate(cv, pts, base, bevel=1.2, hi=None, lo=None, ink=0.35, gloss=0.2, rim=0.8, tex=None, drop=0.4, edge=True):
    """Placa balística: sombra proyectada, trazo de tinta, biseles por arista
    (iluminados según su normal) y cara superior con degradado hacia la luz."""
    base = np.asarray(base, float)
    # biseles con bastante contraste: la silueta se recorta en escenarios muy oscuros
    hi = base * 2.25 + 0.035 if hi is None else np.asarray(hi, float)
    lo = base * 0.35 if lo is None else np.asarray(lo, float)
    c = _centroid(pts)
    if drop:
        sm = cv.mask_poly([(x + 0.4, y + 0.8) for x, y in pts])
        sm = gs.ndimage.gaussian_filter(sm, 0.6 * cv.k) * (cv.a > 0.01)
        cv.rgb = cv.rgb * (1.0 - sm * drop)[..., None]
    full = cv.mask_poly(pts)
    if ink:
        full = np.clip(full + cv.mask_line(list(pts) + [pts[0]], ink * 2), 0, 1)
    cv.fill(full, INK)
    inner = _inset(pts, bevel)
    n = len(pts)
    for i in range(n):
        a, b = pts[i], pts[(i + 1) % n]
        nx, ny = _normal(a, b, c)
        l = nx * KEY[0] + ny * KEY[1]
        col = base + (hi - base) * max(l, 0.0) + (lo - base) * max(-l, 0.0)
        if l < -0.2:
            col = col + STEEL * (-l - 0.2) * rim * 0.45
        cv.fill(cv.mask_poly([a, b, inner[(i + 1) % n], inner[i]]), np.clip(col, 0, 1))
    xs = [p[0] for p in inner]
    ys = [p[1] for p in inner]
    R = max(max(xs) - min(xs), max(ys) - min(ys), 0.5) * 0.5
    t = ((cv.ux - c[0]) * KEY[0] + (cv.uy - c[1]) * KEY[1]) / R
    g = 1.0 + gloss * np.clip(t, -1.2, 1.2)
    top = base[None, None, :] * g[..., None]
    if tex is not None:
        top = top * tex[..., None]
    top = top + STEEL * (np.exp(-((t - 0.55) / 0.22) ** 2) * 0.05)[..., None]
    cv.over(np.clip(top, 0, 1), cv.mask_poly(inner))
    if edge:
        for i in range(n):
            a, b = inner[i], inner[(i + 1) % n]
            nx, ny = _normal(a, b, c)
            l = nx * KEY[0] + ny * KEY[1]
            if l > 0.35:
                line_stroke(cv, [a, b], 0.2, np.clip(hi * 1.4, 0, 1), min(1.0, (l - 0.35) * 1.1))
    return inner


def suit_base(cv, mask, P, tex_amt=0.1):
    """Malla de Kevlar bajo las placas: trama fina, volumen suave y contraluz."""
    gs.shade(cv, mask, P["suit"], bevel=3.0, tex=weave(cv, 1.6, tex_amt) * grain(cv, 0.035), spec=0.04, rim=0.75, top_light=0.12)


def rivet(cv, x, y, r=0.45):
    cv.fill(cv.mask_ellipse((x, y), r * 1.3, r * 1.3), INK)
    cv.fill(cv.mask_ellipse((x, y), r, r), STEEL * 0.55)
    cv.fill(cv.mask_ellipse((x + r * 0.25, y - r * 0.3), r * 0.45, r * 0.45), STEEL * 1.1, 0.9)


def bat_shape(cx, cy, w, h, squash=1.0):
    """Murciélago del emblema (el mismo diseño que el de la vitrina)."""
    def P(x, y):
        return (cx + x * w * 0.5 * squash, cy + (y - 0.5) * h)

    def qb(p0, p1, p2, n=5):
        return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0],
                 (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]) for t in np.linspace(0, 1, n + 1)]
    right = [P(0.0, 0.17), P(0.055, 0.0), P(0.085, 0.24), P(0.2, 0.12), P(0.55, 0.06), P(0.82, 0.1), P(1.0, 0.28)]
    pts_b = [P(1.0, 0.28), P(0.74, 0.62), P(0.45, 0.66), P(0.2, 0.78), P(0.0, 1.0)]
    ctrl = [P(0.8, 0.36), P(0.6, 0.46), P(0.32, 0.5), P(0.1, 0.7)]
    bottom = []
    for i in range(4):
        bottom += qb(pts_b[i], ctrl[i], pts_b[i + 1])[1:]
    half = right + bottom
    left = [(2 * cx - x, y) for x, y in half[::-1]]
    return half + left[1:-1]


# ------------------------------------------------------------------ extremidades
# Convención de generar_sprites: articulación superior en (0, 0), inferior en
# (0, L); +x = delante; el PNG cubre x∈[-w/2, w/2], y∈[-pad, L+pad].

def upper_arm(P, L):
    cv = gs.limb_canvas(26, L, 11)
    suit_base(cv, cv.mask_capsule((0, 0), (0, L), 11.0, 8.6), P)
    tex = carbon(cv, 1.1, 0.06)
    # tríceps y bíceps: placas en ángulo
    plate(cv, [(-9.6, 12), (-2.0, 11), (-1.6, 28), (-4.5, 31.5), (-8.4, 29)], P["plate"] * 0.8, tex=tex)
    plate(cv, [(1.6, 11), (9.0, 12.5), (9.6, 23), (6.6, 30.5), (1.2, 29.5)], P["plate"], tex=tex, gloss=0.25)
    # codera angulosa (cara exterior, atrás)
    plate(cv, [(-9.4, L - 5.5), (-3.5, L - 7.5), (2.5, L - 5.5), (3.0, L + 2.5), (-3.0, L + 6.5), (-9.6, L + 3.0)],
          P["plate"], bevel=1.1, gloss=0.3)
    plate(cv, [(-6.6, L - 3.2), (-3.4, L - 4.4), (0.2, L - 3.2), (0.4, L + 1.4), (-3.2, L + 3.6), (-6.8, L + 1.6)],
          P["plate"] * 1.1, bevel=0.6, drop=0.25, gloss=0.3)
    # hombrera segmentada: dos láminas que montan sobre el deltoides
    plate(cv, [(-11.6, 3.5), (11.6, 2.5), (11.0, 9.5), (2.0, 11.5), (-10.4, 10.5)], P["plate"] * 0.9, bevel=1.1)
    plate(cv, [(-11.2, -4.5), (-5.0, -10.5), (5.5, -10.6), (11.6, -4.0), (12.2, 3.5), (-11.8, 4.5)], P["plate"],
          bevel=1.3, gloss=0.3)
    rivet(cv, 7.6, -1.5)
    return cv


def forearm(P, L):
    cv = gs.limb_canvas(30, L, 13)
    suit_base(cv, cv.mask_capsule((0, 0), (0, L - 2), 9.0, 9.5), P)
    tex = carbon(cv, 1.1, 0.07)
    # tres cuchillas afiladas en la cara exterior, inclinadas hacia el codo
    # (dentro del ancho del PNG: x >= -15)
    for k in range(3):
        y = 5.0 + k * 8.0
        plate(cv, [(-8.0, y + 1.0), (-14.6, y - 5.2), (-12.4, y + 2.2), (-8.0, y + 7.5)], STEEL * 0.42 if P["emblem"] else P["plate"],
              bevel=0.55, hi=STEEL * 1.05, lo=INK, gloss=0.35, rim=1.0, drop=0.3, ink=0.25)
    # guantelete en dos placas con arista central
    plate(cv, [(-9.4, -2.5), (9.2, -3.2), (9.8, 15.0), (-9.8, 15.8)], P["plate"], tex=tex, gloss=0.28)
    plate(cv, [(-9.8, 15.8), (9.8, 15.0), (9.0, L - 3.2), (-8.6, L - 2.4)], P["plate"] * 0.92, tex=tex)
    # puño de la manga
    plate(cv, [(-8.8, L - 3.0), (9.2, L - 4.0), (9.8, L + 0.6), (-9.0, L + 1.2)], P["dark"] * 1.4, bevel=0.6, drop=0.3)
    # guante: puño cerrado anguloso con protector de nudillos
    plate(cv, [(-8.2, L + 0.4), (8.6, L - 0.2), (10.8, L + 3.2), (10.2, L + 9.6), (5.2, L + 12.0), (-4.8, L + 11.6),
               (-8.8, L + 7.4)], P["dark"] * 1.5, bevel=1.1, gloss=0.25)
    plate(cv, [(4.8, L + 0.6), (10.8, L + 3.2), (10.4, L + 9.4), (6.2, L + 10.6)], P["plate"], bevel=0.6, drop=0.3, gloss=0.3)
    for k in range(3):
        line_stroke(cv, [(6.6, L + 4.0 + k * 2.2), (10.2, L + 4.4 + k * 2.2)], 0.22, INK, 0.9)
    return cv


def thigh(P, L):
    cv = gs.limb_canvas(32, L, 13)
    suit_base(cv, cv.mask_capsule((0, 0), (0, L), 13.6, 10.2), P)
    tex = carbon(cv, 1.0, 0.06)
    plate(cv, [(-11.4, 9.0), (-4.0, 8.0), (-3.6, 33.0), (-6.8, 38.0), (-10.4, 31.0)], P["plate"] * 0.78, tex=tex)
    plate(cv, [(0.8, 3.0), (12.2, 5.8), (13.0, 22.0), (8.8, 25.0), (1.6, 24.0)], P["plate"], tex=tex, gloss=0.28)
    plate(cv, [(1.6, 25.6), (8.8, 26.4), (12.6, 24.2), (11.2, L * 0.8), (6.0, L * 0.86), (2.4, L * 0.84)],
          P["plate"] * 0.92, tex=tex)
    rivet(cv, 9.6, 8.6)
    line_stroke(cv, [(-1.5, 12), (-1.0, L - 6)], 0.2, INK, 0.7)
    return cv


def shin(P, L):
    cv = gs.limb_canvas(28, L, 10)
    # la malla termina dentro de la bota (no asoma bajo la suela)
    suit_base(cv, cv.mask_capsule((0, 0), (0, L - 9.0), 10.0, 8.4), P)
    tex = carbon(cv, 1.1, 0.07)
    # pantorrilla blindada (atrás) y espinillera segmentada (delante)
    plate(cv, [(-9.6, 8.0), (-2.4, 7.0), (-2.0, L - 7.0), (-4.6, L - 3.0), (-8.6, L - 8.0)], P["plate"] * 0.78, tex=tex)
    plate(cv, [(0.4, 8.5), (10.6, 9.5), (10.4, 24.0), (1.4, 25.5)], P["plate"], tex=tex, gloss=0.28)
    plate(cv, [(1.4, 26.6), (10.4, 25.2), (9.4, L - 4.0), (5.0, L - 1.6), (1.6, L - 3.0)], P["plate"] * 0.92, tex=tex)
    # rodillera hexagonal doble
    knee = [(-3.6, -6.8), (5.6, -8.0), (11.0, -2.4), (10.4, 4.6), (4.6, 8.8), (-3.0, 7.2), (-5.4, 0.0)]
    plate(cv, knee, P["plate"], bevel=1.3, gloss=0.32)
    plate(cv, [(-0.6, -3.8), (5.0, -4.6), (8.0, -1.2), (7.6, 3.0), (4.0, 5.2), (-0.4, 4.4), (-1.8, 0.2)],
          P["plate"] * 1.08, bevel=0.8, drop=0.25, gloss=0.3)
    return cv


def boot(P):
    cv = Canvas(40, 28, -14, -24)
    body = [(-10.6, -20.5), (5.0, -21.0), (10.0, -14.0), (21.5, -6.5), (25.0, -2.0), (25.0, 0.8), (-11.0, 1.2), (-11.2, -10.0)]
    plate(cv, body, P["boot"] * 1.4, bevel=1.2, gloss=0.25)
    plate(cv, [(9.0, -12.5), (21.5, -6.5), (25.0, -2.0), (25.0, 0.0), (12.0, 0.0)], P["boot"] * 2.0, bevel=0.8, drop=0.3, gloss=0.3)
    # correas con hebillas de acero
    for y0, x1 in ((-17.5, 6.8), (-10.5, 10.4)):
        plate(cv, [(-10.8, y0), (x1, y0 - 0.8), (x1 + 0.6, y0 + 2.2), (-10.8, y0 + 3.0)], P["dark"] * 1.2, bevel=0.4, drop=0.3, gloss=0.1)
        plate(cv, [(-1.2, y0 - 0.6), (2.4, y0 - 0.8), (2.4, y0 + 3.4), (-1.2, y0 + 3.6)], STEEL * 0.55, bevel=0.35,
              hi=STEEL * 1.2, lo=INK, drop=0.25, ink=0.2)
        cv.fill(cv.mask_poly([(-0.2, y0 + 0.6), (1.4, y0 + 0.5), (1.4, y0 + 2.2), (-0.2, y0 + 2.3)]), INK)
    # suela con dibujo
    cv.fill(cv.mask_poly([(-11.6, 0.0), (25.6, 0.0), (25.6, 2.4), (-11.6, 2.6)]), INK)
    for x in np.arange(-10.5, 25.0, 2.4):
        cv.fill(cv.mask_poly([(x, 1.2), (x + 1.0, 1.2), (x + 1.0, 2.4), (x, 2.4)]), P["dark"] * 1.6)
    return cv


# ------------------------------------------------------------------ torso

def torso(P):
    # pelvis en (0,0), pecho a -62 (arriba = -y). +x = delante.
    cv = Canvas(64, 96, -30, -84)
    body = cv.mask_poly([(-16, 4), (16, 4), (19, -20), (26, -50), (24, -64), (15, -72), (-17, -72), (-24, -60), (-21, -34), (-18, -18)])
    suit_base(cv, body, P)
    tex = carbon(cv, 1.0, 0.06)
    # espalda: placa dorsal
    plate(cv, [(-23.0, -58.0), (-15.0, -69.0), (-7.0, -70.0), (-8.0, -44.0), (-19.6, -36.0), (-22.0, -46.0)], P["plate"] * 0.75, tex=tex)
    # oblicuo lateral
    plate(cv, [(-14.0, -34.0), (-3.0, -33.0), (-1.6, -14.0), (-6.0, -9.0), (-14.6, -12.0), (-17.0, -22.0)], P["plate"] * 0.82, tex=tex)
    # abdominales: tres placas con el frente en ángulo
    for k in range(3):
        y = -11.0 - k * 8.0
        plate(cv, [(0.6, y), (16.4 - k * 0.6, y - 0.4), (18.2 + k * 0.9, y - 3.4), (17.6 + k * 1.0, y - 6.6), (1.4, y - 6.8)],
              P["plate"] * (0.92 - k * 0.04), bevel=0.9, tex=tex, gloss=0.25)
    # pectoral: placa facetada en dos planos
    plate(cv, [(-12.0, -67.0), (14.0, -69.0), (23.5, -61.0), (25.0, -48.0), (19.0, -38.0), (4.0, -36.0), (-6.0, -43.0)],
          P["plate"], bevel=1.6, tex=tex, gloss=0.3)
    line_stroke(cv, [(4.0, -36.6), (9.5, -52.0), (14.0, -68.0)], 0.18, INK, 0.55)
    for rx, ry in ((-8.0, -63.0), (-4.0, -45.0), (20.5, -44.5)):
        rivet(cv, rx, ry)
    if P["emblem"]:
        # murciélago en relieve con hilo de dorado envejecido (en escorzo 3/4)
        # (adelantado sobre el pectoral para asomar por delante del brazo)
        bat = bat_shape(16.6, -53.0, 17.4, 10.4, squash=1.0)
        cv.fill(cv.mask_line(bat + [bat[0]], 1.1), GOLD * 0.45)
        cv.fill(cv.mask_line(bat + [bat[0]], 0.55), GOLD * 1.08)
        plate(cv, bat, P["dark"] * 1.05, bevel=0.55, hi=P["plate"] * 1.9, lo=INK, ink=0.0, drop=0.0, gloss=0.3, edge=False)
        cv.fill(cv.mask_line(bat + [bat[0]], 0.16), np.clip(GOLD * 1.25, 0, 1), 0.85)
    else:
        # prototipo: placa lisa con marcas de rotulador de taller
        line_stroke(cv, [(0, -58), (12, -52)], 0.6, (0.85, 0.82, 0.6), 0.55)
    # cinturón táctico: correa, bolsillos rectangulares y hebilla con murciélago
    bh, bl, bb = P["belt_hi"], P["belt_lo"], np.asarray(P["belt"], float)
    plate(cv, [(-17.4, -4.2), (18.8, -4.6), (19.0, 5.6), (-17.4, 6.0)], bb * 0.5, bevel=0.6, hi=bh, lo=bl, gloss=0.2, rim=0.2, drop=0.5)
    for x in (-15.6, -9.2, -2.8, 3.6):
        plate(cv, [(x, -5.8), (x + 5.6, -5.8), (x + 5.6, 7.0), (x, 7.0)], bb * 0.62, bevel=0.55, hi=bh, lo=bl, gloss=0.25, rim=0.2, drop=0.4)
        plate(cv, [(x - 0.2, -6.0), (x + 5.8, -6.0), (x + 5.8, -1.6), (x - 0.2, -1.6)], bb * 0.74, bevel=0.45, hi=bh, lo=bl,
              gloss=0.3, rim=0.2, drop=0.35)
        rivet(cv, x + 2.8, -3.0, 0.38)
    buckle = [(12.4, -6.6), (19.2, -6.6), (21.2, 0.4), (19.2, 7.4), (12.4, 7.4), (10.6, 0.4)]
    plate(cv, buckle, bb * 0.82, bevel=0.9, hi=bh, lo=bl, gloss=0.35, rim=0.2, drop=0.6)
    if P["emblem"]:
        cv.fill(cv.mask_poly(bat_shape(15.9, 0.6, 7.4, 3.6)), bl * 0.6)
    return cv


# ------------------------------------------------------------------ capucha

def cowl(P):
    """Cabeza centrada en (0,0) con radio 16; +x = delante; arriba = -y."""
    r = 16.0
    cv = Canvas(52, 70, -24, -42)
    F = lambda x, y: (x * r, -y * r)
    skin = cv.mask_poly([F(*p) for p in HEAD_PROFILE])
    gs.shade(cv, skin, P["skin"], bevel=4, spec=0.1, rim=0.5)
    stub = cv.mask_poly([F(0.1, -0.3), F(0.85, -0.5), F(0.9, -0.85), F(0.4, -0.95), F(-0.1, -0.7)])
    cv.fill(gs.ndimage.gaussian_filter(stub, 1.2 * cv.k), (0.08, 0.06, 0.06), 0.35)
    # boca firme (recta, sin sonrisa)
    line_stroke(cv, [F(0.87, -0.47), F(1.0, -0.47)], 0.7, (0.16, 0.11, 0.09), 0.9)
    base = P["cowl"]
    # oreja trasera (más oscura) y capucha con oreja delantera afilada
    plate(cv, [F(-0.62, 0.58), F(-0.12, 0.84), F(-0.36, 2.0)], base * 0.62, bevel=0.5, gloss=0.2, drop=0.0)
    cowl_pts = [F(*p) for p in [(-1.12, -1.26), (-1.04, -0.7), (-1.08, 0.5), (-0.66, 0.98), (-0.1, 1.12), (0.46, 1.04),
                                (0.84, 0.76), (0.98, 0.44), (1.04, 0.2), (1.12, 0.08), (1.28, -0.15), (1.12, -0.25),
                                (0.7, -0.22), (0.34, -0.3), (0.14, -0.62), (-0.18, -0.92), (-0.7, -0.98)]]
    plate(cv, cowl_pts, base, bevel=1.0, gloss=0.3, drop=0.0, tex=carbon(cv, 1.2, 0.04))
    plate(cv, [F(0.16, 0.62), F(0.62, 0.84), F(0.5, 2.06)], base * 1.05, bevel=0.55, gloss=0.3, drop=0.0)
    # planos de la cara: sien en sombra y pómulo bajo la lente
    cv.fill(cv.mask_poly([F(-0.3, 0.3), F(0.34, 0.36), F(0.36, -0.26), F(0.14, -0.6), F(-0.3, -0.5)]), base * 0.72, 0.85)
    cv.fill(cv.mask_poly([F(0.38, 0.1), F(1.02, 0.08), F(1.24, -0.14), F(1.1, -0.22), F(0.7, -0.2), F(0.36, -0.26)]), base * 0.85, 0.9)
    # ceño marcado: arista inclinada sobre la lente
    cv.fill(cv.mask_poly([F(0.34, 0.5), F(1.0, 0.34), F(1.02, 0.26), F(0.4, 0.4)]), np.clip(base * 2.0, 0, 1))
    line_stroke(cv, [F(0.36, 0.38), F(1.02, 0.25)], 0.45, INK, 0.95)
    line_stroke(cv, [F(0.36, -0.26), F(0.38, 0.1), F(1.02, 0.08)], 0.25, INK, 0.7)
    # borde de la máscara sobre la mejilla
    line_stroke(cv, [F(1.12, -0.25), F(0.7, -0.22), F(0.34, -0.3), F(0.14, -0.62)], 0.6, INK, 0.75)
    # lente blanca angulosa con brillo interior
    lens = cv.mask_poly([F(0.42, 0.33), F(0.95, 0.26), F(0.89, 0.12), F(0.47, 0.16)])
    cv.fill(lens, (0.62, 0.72, 0.8), 1.0)
    cv.fill(cv.mask_poly([F(0.48, 0.29), F(0.9, 0.24), F(0.86, 0.15), F(0.5, 0.19)]), (0.95, 0.98, 1.0), 1.0)
    glow(cv, F(0.7, 0.22), 4.5, (0.75, 0.85, 1.0), 0.3)
    # contraluz acero en la nuca y en la oreja
    line_stroke(cv, [F(-1.08, 0.5), F(-0.66, 0.98), F(-0.1, 1.12)], 0.35, STEEL, 0.55, blur=0.1)
    line_stroke(cv, [F(0.62, 0.84), F(0.5, 2.06)], 0.3, STEEL, 0.6, blur=0.1)
    return cv


# ------------------------------------------------------------------ capa

def cape_texture(path):
    """Tela de la capa (u = ancho, v = largo): pliegues verticales de sombra
    dura como en la vitrina, nailon balístico y contraluz frío en el borde."""
    from PIL import Image
    W, H = 256, 512
    x = np.linspace(0, 1, W)[None, :]
    y = np.linspace(0, 1, H)[:, None]
    fold = np.tanh(np.sin(x * math.pi * 7 + np.sin(y * 3.0) * 1.1) * 3.0)
    fold2 = np.sin(x * math.pi * 17 + 1.3) * 0.35
    n = gs.ndimage.gaussian_filter(gs.rng.standard_normal((H, W)), 1.0)
    wv = 1 + 0.05 * np.sin(np.arange(W)[None, :] * 1.7) * np.sin(np.arange(H)[:, None] * 1.7)
    light = (0.78 + 0.32 * fold * (0.4 + 0.6 * y) + 0.08 * fold2 + 0.03 * n) * wv * (0.82 + 0.3 * (1 - y))
    base = hexc("#10141B")
    rgb = np.clip(base[None, None, :] * light[..., None] * 1.3, 0, 1)
    rim = np.clip((x - 0.86) / 0.14, 0, 1) ** 2
    rgb = rgb + rim[..., None] * STEEL * 0.38 * np.ones_like(y)[..., None]
    out = np.dstack([np.clip(rgb, 0, 1), np.ones((H, W))])
    Image.fromarray((out * 255).astype(np.uint8), "RGBA").save(path, optimize=True)
    print("   batman/cape.png", (W, H))


def body_set(folder, P, dims):
    import os
    ua, fa, th, sh = dims
    root = os.path.join(gs.ROOT, folder)
    upper_arm(P, ua).save(os.path.join(root, "upper_arm.png"))
    forearm(P, fa).save(os.path.join(root, "forearm.png"))
    thigh(P, th).save(os.path.join(root, "thigh.png"))
    shin(P, sh).save(os.path.join(root, "shin.png"))
    boot(P).save(os.path.join(root, "boot.png"))
    torso(P).save(os.path.join(root, "torso.png"))
    if P["emblem"]:
        cowl(P).save(os.path.join(root, "head.png"))
        cape_texture(os.path.join(root, "cape.png"))


def main():
    body_set("batman", FINAL, (36, 34, 49, 48))
    body_set("batman_raw", RAW, (36, 34, 49, 48))


if __name__ == "__main__":
    main()
