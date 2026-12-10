"""Reparto de retratos (resto de personajes): Alfred, Lucius, los Wayne, Bruce
en sus cuatro etapas, Joe Chill, Ducard, la Liga, Nygma, matones, GCPD y civiles.
Gordon y Cobblepot están en retratos.py. Kit: retratos_kit.py."""
import math

import numpy as np

import retratos_kit as K
from retratos_kit import hexc, blur, poly, ellipse, line_mask, tint, multiply, screen, shade_h, pillow, garment, cloth


def face(**kw):
    F = dict(K.DEFAULT_FACE)
    F.update(kw)
    return F


# ================================================================== tocados

def beanie(cv, F, col, seed, low=None):
    """Gorro de lana de punto calado hasta las cejas."""
    cx, tw = F["cx"], F["temple_w"]
    low = low if low is not None else F["brow_y"] - 4.0
    rx, ry, cy = F["head_rx"] + 3.2, F["cran_ry"] + 4.5, F["cran_cy"]
    dome_pts = [(cx + math.cos(a) * rx, cy + math.sin(a) * ry) for a in np.linspace(math.pi * 1.02, math.pi * 1.98, 17)]
    m = poly(cv, [(cx - tw - 2.8, low + 1)] + dome_pts + [(cx + tw + 2.8, low + 1), (cx + tw, low + 3.5), (cx, low + 1.5), (cx - tw, low + 3.5)])
    ang = np.arctan2(cv.ux - cx, (cy - ry - 30) - cv.uy)
    rib = np.sin(ang * 64)
    knit = 1 + 0.16 * rib + K.noise(cv, 0.15, 0.06)
    h = cv.hgt * 0.9 + pillow(cv, m, 3.0, 3.5) + 0.35 * rib
    shade_h(cv, m, h, col[None, None, :] * knit[..., None], amb=0.2, key=0.95, rim=0.8, gold=0.4)
    band = poly(cv, [(cx - tw - 3.2, low + 2.5), (cx - tw - 2.8, low - 8), (cx, low - 10), (cx + tw + 2.8, low - 8), (cx + tw + 3.2, low + 2.5), (cx, low + 1.2)])
    hb = h + pillow(cv, band, 1.4, 2.2)
    shade_h(cv, band, hb, (col * 1.1)[None, None, :] * knit[..., None], amb=0.22, key=0.95, rim=0.8, gold=0.4)
    tint(cv, line_mask(cv, [(cx - tw - 2.6, low - 8), (cx, low - 10), (cx + tw + 2.6, low - 8)], 0.8, 0.5), (0, 0, 0), 0.45)
    multiply(cv, blur(cv, poly(cv, [(cx - tw, low), (cx + tw, low), (cx + tw, low + 5), (cx - tw, low + 5)]), 1.4) * (1 - m), (0.35, 0.3, 0.32), 0.6)
    return m


def flat_cap(cv, F, col, seed):
    """Gorra plana de tweed con visera (Joe Chill)."""
    cx, tw = F["cx"], F["temple_w"]
    low = F["brow_y"] - 5.5
    crown = poly(cv, [(cx - tw - 3, low + 2), (cx - tw - 4, low - 12), (cx - 22, F["top"] - 4), (cx + 4, F["top"] - 7), (cx + 26, F["top"] - 3),
                      (cx + tw + 5, low - 13), (cx + tw + 3, low + 2)])
    tweed = 1 + 0.1 * np.sin((cv.ux + cv.uy) * 3.0) * np.sin((cv.ux - cv.uy) * 3.0) + K.noise(cv, 0.12, 0.1)
    h = pillow(cv, crown, 5, 7) + cv.hgt * 0.5
    shade_h(cv, crown, h, col[None, None, :] * tweed[..., None], amb=0.2, key=0.95, rim=0.8, gold=0.4)
    tint(cv, line_mask(cv, [(cx - 2, F["top"] - 5), (cx - 4, low - 2)], 0.6, 0.4) * crown, (0, 0, 0), 0.4)
    brim = poly(cv, [(cx - tw - 1, low), (cx - 12, low - 2.5), (cx + 12, low - 2.5), (cx + tw + 1, low), (cx + tw - 2, low + 5.5), (cx, low + 7.5), (cx - tw + 2, low + 5.5)])
    shade_h(cv, brim, pillow(cv, brim, 1.6, 2.2) + h * 0.3, col * 0.75, amb=0.2, key=0.9, rim=0.9, gold=0.4)
    shadow = poly(cv, [(cx - tw, low + 4), (cx + tw, low + 4), (cx + tw, low + 16), (cx - tw, low + 16)])
    multiply(cv, blur(cv, shadow, 2.5) * (1 - brim) * (1 - crown), (0.25, 0.22, 0.26), 0.65)


def police_cap(cv, F, seed):
    """Gorra de plato del GCPD con visera charolada y placa dorada."""
    cx, tw = F["cx"], F["temple_w"]
    low = F["brow_y"] - 3.0
    navy = hexc("#1b2440")
    crown = poly(cv, [(cx - tw - 1.5, low - 6), (cx - tw - 8, low - 24), (cx - 20, low - 30), (cx + 20, low - 30), (cx + tw + 8, low - 24), (cx + tw + 1.5, low - 6)])
    shade_h(cv, crown, pillow(cv, crown, 5, 6), navy[None, None, :] * cloth(cv, 1.5, 0.05)[..., None], amb=0.2, key=0.95, rim=0.8, gold=0.4)
    band = poly(cv, [(cx - tw - 1.5, low - 7), (cx + tw + 1.5, low - 7), (cx + tw + 1.2, low + 0.5), (cx - tw - 1.2, low + 0.5)], curve=False)
    shade_h(cv, band, pillow(cv, band, 1.2, 2.0), hexc("#0c0e14"), amb=0.25, key=0.9, spec=0.25, rim=0.7)
    for yy in (low - 6.2, low - 0.2):
        tint(cv, line_mask(cv, [(cx - tw - 1.3, yy), (cx + tw + 1.3, yy)], 0.35, 0.05, curve=False), hexc("#8a7038"), 0.8)
    visor = poly(cv, [(cx - tw + 1, low), (cx + tw - 1, low), (cx + tw - 4, low + 4.5), (cx, low + 6.5), (cx - tw + 4, low + 4.5)])
    shade_h(cv, visor, pillow(cv, visor, 1.2, 2.4), hexc("#07080b"), amb=0.3, key=0.9, spec=0.9, spec_pow=30, rim=0.9)
    shadow = poly(cv, [(cx - tw, low + 4), (cx + tw, low + 4), (cx + tw, low + 14), (cx - tw, low + 14)])
    multiply(cv, blur(cv, shadow, 2.2) * (1 - visor), (0.25, 0.22, 0.28), 0.6)
    badge = poly(cv, [(cx - 4.5, low - 22), (cx, low - 25), (cx + 4.5, low - 22), (cx + 4, low - 14), (cx, low - 11), (cx - 4, low - 14)])
    shade_h(cv, badge, pillow(cv, badge, 0.9, 1.8), hexc("#b38a3a"), amb=0.3, key=1.0, spec=0.9, spec_pow=30, rim=0.6)


def gcpd_badge(cv, c, size=1.0):
    x, y = c
    badge = [(x - 7 * size, y - 3 * size), (x, y - 6 * size), (x + 7 * size, y - 3 * size), (x + 7 * size, y + 5 * size), (x, y + 11 * size), (x - 7 * size, y + 5 * size)]
    bm = poly(cv, badge, curve=False)
    shade_h(cv, bm, pillow(cv, bm, 1.2 * size, 2.2 * size), hexc("#b38a3a"), amb=0.3, key=1.0, spec=0.9, spec_pow=30, rim=0.6, gold=0.3)
    star = [(x + math.cos(a) * (3.4 if i % 2 == 0 else 1.5) * size, y + 2.5 * size + math.sin(a) * (3.4 if i % 2 == 0 else 1.5) * size)
            for i, a in enumerate(np.linspace(-math.pi / 2, 1.5 * math.pi, 11)[:-1])]
    tint(cv, poly(cv, star, curve=False), hexc("#6a4f1c"), 0.8)


def pearls(cv, pts, r=1.7):
    for p in pts:
        m = ellipse(cv, p, r, r)
        shade_h(cv, m, pillow(cv, m, r * 0.5, r), hexc("#efe8dc"), amb=0.35, key=0.9, spec=1.0, spec_pow=28, rim=0.6, gold=0.3)


# ================================================================== ALFRED PENNYWORTH
# 55 años: delgado, rígido, rostro anguloso con arrugas de sarcasmo; calvicie
# con pelo canoso en sienes y nuca. Chaqué negro, chaleco gris marengo, camisa
# blanca de cuello duro y corbata negra; auricular del canal seguro.

ALF_F = face(skin=hexc("#d4a990"), sss=hexc("#b8503a"), head_rx=31.5, temple_w=31, cheek_w=29.5, cheek_y=98, jaw_w=23.5, jaw_y=121, chin_w=9.5,
             chin_y=138.5, top=38, cran_cy=75, cran_ry=37, eye_y=85, eye_dx=13.4, eye_rx=5.8, eye_ry=2.6, iris=hexc("#5c6a70"), iris_r=2.3,
             brow_y=75.5, brow_w=1.9, brow_col=hexc("#8f8a84"), brow_arch=2.2, brow_len=14, nose_w=6.2, nose_tip=4.0, nose_h=7.0, nose_y=106,
             nose_bridge=2.6, mouth_y=119.5, mouth_w=8.8, lip_up=1.2, lip_low=1.9, lip_col=hexc("#a06a5e"), age=0.75, hollow=0.7, bags=0.45,
             cheekbone=1.35, neck_w=14.5, jowl=0.2)
ALF_E = {
    "neutral": dict(lid=0.28, curve=0.2),
    "preocupado": dict(lid=0.1, bl_in=-2.6, br_in=-2.6, bl_out=0.6, br_out=0.6, curve=1.0, frown_lines=0.3),
    "sarcastico": dict(lid=0.32, br_in=-2.0, br_out=-3.2, bl_in=1.0, curve_l=0.5, curve_r=-1.7, gaze=(0.9, 0.2)),
}


def alfred(expr, frame):
    F, E = ALF_F, ALF_E[expr]
    cv = K.Cv(seed=55)
    cx = 100
    K.draw_neck(cv, F, bottom=156)
    K.suit(cv, F, hexc("#121419"), hexc("#e8e6e0"), tie=hexc("#16171c"), vest=hexc("#3a3c42"), tex_scale=1.1)
    K.draw_face(cv, F, E, frame)
    K.hair_sides(cv, F, hexc("#a9a6a0"), 550, top_y=54, bottom=98, width_out=3.4, sparse_top=0.9, sheen=0.4)
    ear = (cx - F["temple_w"] - 1.2, F["ear_y"] + 1)
    m = ellipse(cv, ear, 2.4, 3.3)
    shade_h(cv, m, pillow(cv, m, 0.8, 1.6), hexc("#1d2026"), amb=0.3, key=0.9, spec=0.6, spec_pow=30, rim=0.6)
    tint(cv, line_mask(cv, [ear, (cx - 29, 110), (cx - 20, 121)], 0.55, 0.05), hexc("#24272e"), 0.95)
    m = ellipse(cv, (cx - 19.5, 121.5), 1.5, 1.2)
    shade_h(cv, m, pillow(cv, m, 0.5, 1.0), hexc("#2a2e36"), amb=0.3, key=0.9, spec=0.6, spec_pow=30, rim=0.5)
    K.finish(cv, grain_seed=55)
    return cv


# ================================================================== LUCIUS FOX
# 54 años: CEO calculador. Pelo gris rapado, bigote y perilla grises, gafas de
# montura fina dorada, traje marengo de tres piezas con corbata granate.

LUC_F = face(skin=hexc("#694634"), sss=hexc("#7a2a18"), head_rx=32, temple_w=31.5, cheek_w=31, cheek_y=98, jaw_w=26, jaw_y=121, chin_w=11, chin_y=138.5,
             top=35, eye_y=85, eye_dx=13.8, eye_rx=5.9, eye_ry=2.8, iris=hexc("#2a1a12"), iris_r=2.6, brow_y=76, brow_w=2.2, brow_col=hexc("#8e8a84"),
             brow_arch=1.4, nose_w=8.6, nose_tip=4.9, nose_h=5.2, nose_y=105, mouth_y=119.5, mouth_w=9.8, lip_up=2.3, lip_low=3.0, lip_col=hexc("#5a3428"),
             age=0.55, bags=0.4, neck_w=16.5, sclera=np.array([0.78, 0.74, 0.68]), skin_rough=0.012)
LUC_E = {
    "neutral": dict(lid=0.22, curve=0.3),
    "sarcastico": dict(lid=0.25, br_in=-1.6, br_out=-2.6, bl_in=0.8, curve_l=0.3, curve_r=-1.6, gaze=(0.9, 0.2)),
}


def lucius(expr, frame):
    F, E = LUC_F, LUC_E[expr]
    cv = K.Cv(seed=54)
    K.draw_neck(cv, F, bottom=156)
    K.suit(cv, F, hexc("#2c2f36"), hexc("#dcdfe3"), tie=hexc("#4a1c24"), vest=hexc("#26282e"), pocket=hexc("#b9b3a8"))
    K.draw_face(cv, F, E, frame)
    K.hair_buzz(cv, F, hexc("#9c9a96"), 540, hairline=48, recede=7)
    K.mustache(cv, F, hexc("#a6a39e"), 541, style="full")
    K.goatee(cv, F, hexc("#9a9792"), 542)
    K.glasses(cv, F, style="rect", col=hexc("#c2a86a"), rim_w=0.6, scale=0.92)
    K.finish(cv, grain_seed=54)
    return cv


# ================================================================== THOMAS WAYNE
# Médico y filántropo (Gotham, 1990): rostro amable, pelo castaño oscuro con
# raya, bigote recortado. Abrigo marengo sobre traje, camisa blanca, corbata granate.

THO_F = face(skin=hexc("#d4a68a"), head_rx=32, temple_w=31.5, cheek_w=31, jaw_w=26.5, jaw_y=121, chin_w=11, chin_y=138.5, eye_ry=2.9,
             iris=hexc("#5a4530"), brow_col=hexc("#2c2219"), brow_w=2.3, brow_arch=1.4, nose_w=7.0, nose_h=5.6, nose_y=105, mouth_y=119.5,
             lip_col=hexc("#9a5e50"), age=0.3, neck_w=16.5, cheekbone=1.1)
THO_E = {
    "neutral": dict(lid=0.15, curve=-1.3, bl_in=-0.5, br_in=-0.5, gaze=(0.6, 0.2)),
    "preocupado": dict(lid=0.05, bl_in=-3.0, br_in=-3.0, bl_out=0.6, br_out=0.6, curve=1.0, wide=0.2, frown_lines=0.4),
}


def thomas(expr, frame):
    F, E = THO_F, THO_E[expr]
    cv = K.Cv(seed=40)
    K.collar_up(cv, hexc("#24262d"), height=120)
    K.draw_neck(cv, F, bottom=156)
    K.suit(cv, F, hexc("#24262d"), hexc("#e8e6e0"), tie=hexc("#5a1a1a"), overcoat=True)
    K.draw_face(cv, F, E, frame)
    K.mustache(cv, F, hexc("#2c2219"), 401, style="thin")
    K.hair_back(cv, F, hexc("#2e2219"), hairline=49, recede=3, volume=3.5, seed=402, sheen=0.4)
    K.finish(cv, grain_seed=40)
    return cv


# ================================================================== MARTHA WAYNE
# Elegante, cálida: recogido castaño rojizo, carmín, collar y pendientes de
# perlas; abrigo de noche ciruela sobre vestido negro.

MAR_F = face(skin=hexc("#e8c4aa"), sss=hexc("#c0503a"), head_rx=30, temple_w=29.5, cheek_w=29.5, cheek_y=98, jaw_w=23.5, jaw_y=118, chin_w=9.5,
             chin_y=135, blush=0.6, top=37, cran_cy=74, cran_ry=37, eye_y=85, eye_dx=13.2, eye_rx=6.1, eye_ry=3.0, iris=hexc("#4a6a4a"), iris_r=2.5,
             brow_y=75.5, brow_w=1.6, brow_col=hexc("#2a1a14"), brow_arch=2.6, brow_len=14, nose_w=5.6, nose_tip=3.4, nose_h=4.2, nose_y=103,
             nose_bridge=2.4, mouth_y=116.5, mouth_w=8.6, lip_up=2.3, lip_low=3.3, lip_col=hexc("#9a2a38"), lipstick=1.0, lashes=1.8,
             neck_w=13.5, cheekbone=1.25, chin_h=0.8, brow_ridge=0.6, ear_y=89)
MAR_E = {
    "neutral": dict(lid=0.12, curve=-1.4, gaze=(0.6, 0.2)),
    "miedo": dict(lid=0.0, wide=0.9, bl_in=-3.4, br_in=-3.4, bl_out=0.4, br_out=0.4, open=0.45, teeth=0.5, curve=1.0, gaze=(-0.4, 0.0)),
}


def martha(expr, frame):
    F, E = MAR_F, MAR_E[expr]
    cv = K.Cv(seed=41)
    cx = 100
    K.draw_neck(cv, F, bottom=170)
    coat = hexc("#241c26")   # abrigo de noche oscuro, berenjena casi negro
    garment(cv, K.SHOULDERS, coat, bevel=9, depth=8, tex=cloth(cv, 1.0, 0.05), rim=0.7, gold=0.4,
            folds=[([(30, 172), (24, 200)], 2.0, -1.6), ([(170, 172), (176, 200)], 2.0, -1.6)])
    # vestido negro con escote barco
    garment(cv, [(cx - 30, 200), (cx - 26, 160), (cx - 12, 166), (cx, 168), (cx + 12, 166), (cx + 26, 160), (cx + 30, 200)], hexc("#121014"), bevel=3, depth=3,
            spec=0.15, rim=0.5)
    for s in (-1, 1):
        lap = [(cx + s * 24, 150), (cx + s * 42, 146), (cx + s * 50, 160), (cx + s * 34, 200), (cx + s * 26, 200), (cx + s * 26, 172)]
        garment(cv, lap, coat * 1.15, bevel=2.5, depth=3.5, tex=cloth(cv, 1.0, 0.05), rim=0.8, gold=0.5)
    pearls(cv, [(cx + math.sin(a) * 15.5, 150 + math.cos(a) * 9.5) for a in np.linspace(-1.25, 1.25, 17)], 1.55)
    K.draw_face(cv, F, E, frame)
    # pelo oscuro: recogido alto con ondas suaves que enmarcan la cara
    dark = hexc("#2b1c17")
    bun = ellipse(cv, (cx + 3, F["top"] - 3), 15, 9.5)
    gds = [[(cx - 12 + i * 4, F["top"] + 4), (cx - 14 + i * 5, F["top"] - 8), (cx + 3, F["top"] - 11)] for i in range(7)]
    K.hair_mass(cv, bun, dark, gds, 900, 411, width=0.4, depth=4, bevel=3, sheen=0.5, contrast=0.7)
    K.hair_back(cv, F, dark, hairline=50, recede=1, volume=5.0, seed=412, sheen=0.55, side_len=88)
    tw = F["temple_w"]
    for s in (-1, 1):
        # mechón ondulado que cae desde la sien hasta la mandíbula
        wave = [(cx + s * (tw - 6 + 3.2 * math.sin(t * 2.2)), 58 + t * 11) for t in np.linspace(0, 4, 9)]
        outer = [(x + s * 5.5, y) for x, y in wave]
        lock = poly(cv, wave + outer[::-1])
        K.hair_mass(cv, lock, dark * 1.05, [wave, outer], 500, 420 + s, width=0.35, depth=2.5, bevel=1.4, sheen=0.6,
                    contrast=0.8, extra_h=cv.hgt * 0.8, soft_edge=0.8)
    for s in (-1, 1):
        pearls(cv, [(cx + s * (F["temple_w"] + 0.5), F["ear_y"] + 9)], 1.6)
    K.finish(cv, grain_seed=41)
    return cv


# ================================================================== BRUCE WAYNE
# 30 años (2012), 1,96 m: mandíbula cuadrada, pelo negro peinado hacia atrás,
# ojos gris azulado fríos. Heredero corporativo: traje negro, corbata azul noche.

BRU_F = face(skin=hexc("#c9997c"), head_rx=32.5, temple_w=32, cheek_w=32, cheek_y=98, jaw_w=29, jaw_y=121, chin_w=12.5, chin_y=139.5,
             eye_y=85, eye_dx=14, eye_rx=6.0, eye_ry=2.7, iris=hexc("#4f6a80"), iris_r=2.5, brow_y=76, brow_w=2.6, brow_col=hexc("#1e1612"),
             brow_arch=1.2, nose_w=7.0, nose_h=5.8, nose_y=105, mouth_y=119, mouth_w=9.4, lip_col=hexc("#94584a"), stubble=0.18,
             stubble_col=hexc("#1a1c22"), neck_w=18, cheekbone=1.3, chin_h=1.25, age=0.08)
BRU_E = {
    "neutral": dict(lid=0.2, curve=0.3),
    "serio": dict(lid=0.2, bl_in=2.6, br_in=2.6, bl_out=-0.4, br_out=-0.4, curve=0.7, frown_lines=0.8, squint=0.25),
}


def bruce(expr, frame):
    F, E = BRU_F, BRU_E[expr]
    cv = K.Cv(seed=30)
    K.draw_neck(cv, F, bottom=156)
    K.suit(cv, F, hexc("#15181f"), hexc("#d8dbe0"), tie=hexc("#1d2333"))
    K.draw_face(cv, F, E, frame)
    K.hair_back(cv, F, hexc("#1e1612"), hairline=48.5, recede=2, volume=4.0, seed=301, sheen=0.5)
    K.finish(cv, grain_seed=30)
    return cv


# Bruce Wayne en su primera patrulla (2012, sin traje): gorro de lana, cicatriz
# falsa de látex en la mejilla, barba de varios días, abrigo negro de cuello
# alto y jersey oscuro. «dolor»: herida de bala del .38 en el hombro izquierdo.
CIV_F = dict(BRU_F, stubble=0.6)
CIV_E = {
    "neutral": dict(lid=0.25, curve=0.4),
    "serio": dict(lid=0.22, bl_in=2.8, br_in=2.8, bl_out=-0.4, br_out=-0.4, curve=0.8, frown_lines=1.0, squint=0.3),
    "dolor": dict(lid=0.3, bl_in=-2.2, br_in=-2.2, bl_out=1.2, br_out=1.2, open=0.3, teeth=1.0, curve=1.6, frown_lines=1.0, squint=0.55, snarl=0.4),
}


def bruce_civil(expr, frame):
    F, E = CIV_F, CIV_E[expr]
    cv = K.Cv(seed=31)
    cx = 100
    K.collar_up(cv, hexc("#0e1014"), height=118)
    K.draw_neck(cv, F, bottom=156)
    K.suit(cv, F, hexc("#0e1014"), hexc("#16181d"), overcoat=True, sweater=hexc("#16181d"))
    if expr == "dolor":
        blood = blur(cv, ellipse(cv, (150, 166), 24, 17, 0.3), 2.0) * (1 + K.noise(cv, 1.0, 0.3))
        tint(cv, np.clip(blood, 0, 1) * (cv.a > 0.5), hexc("#5a0a0e"), 0.75)
        K.g.glow(cv, (148, 162), 2.5, (0.75, 0.15, 0.15), 0.35)
    K.draw_face(cv, F, E, frame)
    # cicatriz falsa de látex en la mejilla izquierda (en pantalla)
    sc = [(cx - 25, 92), (cx - 21, 102), (cx - 15.5, 114)]
    tint(cv, line_mask(cv, sc, 1.6, 0.25), hexc("#8a5048"), 0.85)
    tint(cv, line_mask(cv, [(x + 0.5, y - 0.5) for x, y in sc], 0.5, 0.15), (0.98, 0.78, 0.7), 0.4)
    for t in (0.25, 0.5, 0.75):
        mx, my = sc[0][0] + (sc[2][0] - sc[0][0]) * t, sc[0][1] + (sc[2][1] - sc[0][1]) * t
        tint(cv, line_mask(cv, [(mx - 2.2, my + 1.0), (mx + 2.2, my - 1.0)], 0.5, 0.1, curve=False), hexc("#5e3430"), 0.8)
    if expr == "dolor":
        for p in ((cx - 27, 70), (cx + 28, 92), (cx - 6, 66)):
            m = ellipse(cv, p, 1.0, 1.5)
            shade_h(cv, m, pillow(cv, m, 0.4, 1.0), (0.75, 0.82, 0.88), amb=0.4, key=0.8, spec=1.0, spec_pow=30, rim=0.6)
    beanie(cv, F, hexc("#17191d"), 311)
    K.finish(cv, grain_seed=31)
    return cv


# Bruce joven (Santuario del Himalaya): pelo largo revuelto, barba de semanas,
# túnica cruzada de entrenamiento.
YNG_F = dict(BRU_F, stubble=0.85, stubble_col=hexc("#1c1612"), age=0.0, bags=0.4)
YNG_E = {"serio": dict(lid=0.2, bl_in=2.4, br_in=2.4, curve=0.7, frown_lines=0.6, squint=0.15)}


def bruce_young(expr, frame):
    F, E = YNG_F, YNG_E[expr]
    cv = K.Cv(seed=25)
    cx = 100
    K.draw_neck(cv, F, bottom=162)
    tunic = hexc("#4a463e")
    garment(cv, K.SHOULDERS, tunic, bevel=9, depth=8, tex=cloth(cv, 0.8, 0.09), rim=0.7, gold=0.4,
            folds=[([(36, 168), (30, 200)], 2.4, -1.8), ([(164, 168), (170, 200)], 2.4, -1.8), ([(80, 170), (70, 200)], 1.8, 1.2)])
    garment(cv, [(cx - 16, 150), (cx - 8, 148), (cx + 26, 200), (cx + 10, 200)], tunic * 1.1, bevel=2, depth=3, tex=cloth(cv, 0.8, 0.09), rim=0.6)
    garment(cv, [(cx + 16, 150), (cx + 8, 148), (cx - 8, 186), (cx - 14, 176)], tunic * 1.18, bevel=2, depth=3, tex=cloth(cv, 0.8, 0.09), rim=0.6)
    K.draw_face(cv, F, E, frame)
    K.hair_back(cv, F, hexc("#1e1612"), hairline=51, recede=0, volume=6.0, seed=251, sheen=0.3, flyaway=1.6, side_len=94)
    lock = poly(cv, [(cx - 6, 48), (cx + 4, 50), (cx - 2, 66), (cx - 9, 70), (cx - 8, 60)])
    K.hair_mass(cv, lock, hexc("#1e1612"), [[(cx - 2, 48), (cx - 4, 58), (cx - 8, 69)], [(cx + 3, 50), (cx, 60), (cx - 3, 66)]], 220, 252,
                width=0.35, depth=1.4, bevel=1.0, sheen=0.3, extra_h=cv.hgt, soft_edge=0.6)
    K.finish(cv, grain_seed=25)
    return cv


# Bruce Wayne con 8 años (1990): cara redonda, ojos grandes, flequillo,
# americana azul marino del colegio y camisa blanca.
CHI_F = face(skin=hexc("#e0b89c"), head_rx=31, temple_w=30.5, cheek_w=30.5, cheek_y=101, jaw_w=24, jaw_y=121, chin_w=11, chin_y=134, top=40, cran_cy=78,
             cran_ry=38, eye_y=91, eye_dx=13, eye_rx=6.4, eye_ry=3.5, iris=hexc("#4a6688"), iris_r=3.0, brow_y=81, brow_w=1.6, brow_col=hexc("#3a2a1e"),
             brow_arch=1.6, brow_len=13, nose_top=91, nose_w=5.6, nose_tip=3.4, nose_h=3.4, nose_y=107, mouth_y=118.5, mouth_w=7.4, lip_up=1.8,
             lip_low=2.6, lip_col=hexc("#b06a62"), neck_w=12.5, cheekbone=0.5, chin_h=0.6, brow_ridge=0.35, ear_y=95, skin_rough=0.01, blush=0.5)
CHI_E = {
    "neutral": dict(lid=0.0, curve=-0.8, gaze=(0.5, 0.3)),
    "llanto": dict(lid=0.0, bl_in=-3.4, br_in=-3.4, bl_out=0.8, br_out=0.8, open=0.55, teeth=0.4, curve=1.8, wide=0.25, tears=True, frown_lines=0.4),
}


def bruce_child(expr, frame):
    F, E = CHI_F, CHI_E[expr]
    cv = K.Cv(seed=8)
    K.draw_neck(cv, F, bottom=156)
    K.suit(cv, F, hexc("#1f2a44"), hexc("#e8e6e0"), tie=hexc("#3a1a22"), tex_scale=1.2)
    K.draw_face(cv, F, E, frame)
    if expr == "llanto":
        for s in (-1, 1):
            K.g.glow(cv, (100 + s * 19, 102), 6, (0.85, 0.3, 0.3), 0.18)
    K.hair_back(cv, F, hexc("#2a1d15"), fringe=70, volume=4.5, seed=81, sheen=0.35, side_len=92)
    K.finish(cv, grain_seed=8)
    return cv


# ================================================================== JOE CHILL
# Atracador callejero (1990, revólver .38): rostro castigado, ojeras, barba
# sucia, gorra plana de tweed y gabardina raída.

CHL_F = face(skin=hexc("#b48c72"), head_rx=32, temple_w=31.5, cheek_w=31, jaw_w=26, jaw_y=121, chin_w=11, chin_y=138, eye_ry=2.6, iris=hexc("#3a3028"),
             brow_col=hexc("#2a2420"), brow_w=2.8, brow_arch=0.8, nose_w=7.6, nose_h=5.4, nose_y=105, mouth_y=119.5, lip_col=hexc("#8a5a4c"),
             age=0.45, hollow=0.6, bags=0.9, stubble=0.75, stubble_col=hexc("#2a2420"), neck_w=16, skin_rough=0.03)
CHL_E = {
    "neutral": dict(lid=0.3, bl_in=2.8, br_in=2.8, bl_out=-0.6, br_out=-0.6, curve=0.9, frown_lines=0.8, squint=0.2, sneer=0.3),
    "panico": dict(lid=0.0, wide=1.0, bl_in=-3.6, br_in=-3.6, bl_out=0.4, br_out=0.4, open=0.65, teeth=0.8, curve=1.6, gaze=(-0.6, 0.1)),
}


def chill(expr, frame):
    F, E = CHL_F, CHL_E[expr]
    cv = K.Cv(seed=38)
    K.collar_up(cv, hexc("#3b3428"), height=122)
    K.draw_neck(cv, F, bottom=156)
    K.suit(cv, F, hexc("#3b3428"), hexc("#8a8270"), overcoat=True, collar_shirt=True, tex_scale=0.8)
    K.draw_face(cv, F, E, frame)
    flat_cap(cv, F, hexc("#3a342b"), 381)
    K.finish(cv, grain_seed=38)
    return cv


# ================================================================== HENRI DUCARD / RA'S AL GHUL
# 47 años: demacrado, facciones angulosas, pelo engominado con canas, bigote
# fino y perilla en punta, mirada gélida. «feral»: el arrebato de los Pozos de
# Lázaro le enciende los ojos de verde.

DUC_F = face(skin=hexc("#b08a6e"), head_rx=31, temple_w=30.5, cheek_w=30.5, cheek_y=96, jaw_w=24, jaw_y=121, chin_w=9.5, chin_y=139, top=35,
             eye_y=85, eye_dx=13.6, eye_rx=5.8, eye_ry=2.4, iris=hexc("#5a6a5e"), iris_r=2.3, brow_y=76, brow_w=2.4, brow_col=hexc("#1f1b19"),
             brow_arch=2.6, nose_w=6.8, nose_tip=3.8, nose_h=7.0, nose_y=106, nose_bridge=2.8, mouth_y=119.5, mouth_w=8.8, lip_col=hexc("#7e5248"),
             age=0.55, hollow=1.0, cheekbone=1.6, bags=0.5, neck_w=14.5, stubble=0.2, stubble_col=hexc("#1f1b19"))
DUC_E = {
    "neutral": dict(lid=0.35, bl_in=1.2, br_in=1.2, curve=0.4),
    "sonrisa": dict(lid=0.32, bl_in=0.8, br_in=0.8, curve_l=-0.6, curve_r=-1.3, gaze=(0.8, 0.2)),
    "feral": dict(lid=0.0, wide=0.7, bl_in=4.2, br_in=4.2, bl_out=-1.4, br_out=-1.4, open=0.7, snarl=1.0, teeth=1.0, frown_lines=1.0,
                  iris_glow=(0.36, 0.95, 0.58)),
}


def ducard(expr, frame):
    F, E = DUC_F, DUC_E[expr]
    cv = K.Cv(seed=47)
    cx = 100
    K.draw_neck(cv, F, bottom=156)
    robe = hexc("#16181c")
    garment(cv, K.SHOULDERS, robe, bevel=9, depth=8, tex=cloth(cv, 0.9, 0.06), rim=0.7, gold=0.4,
            folds=[([(36, 168), (30, 200)], 2.4, -1.8), ([(164, 168), (170, 200)], 2.4, -1.8)])
    # cuello alto mandarín y fajín verde oscuro cruzado
    garment(cv, [(cx - 18, 156), (cx - 17, 138), (cx, 135), (cx + 17, 138), (cx + 18, 156), (cx, 160)], robe * 1.2, bevel=2, depth=3, rim=0.7)
    garment(cv, [(cx - 34, 150), (cx - 22, 146), (cx + 30, 200), (cx + 12, 200)], hexc("#2f4a3a"), bevel=2.5, depth=3, tex=cloth(cv, 1.4, 0.08), rim=0.6)
    K.draw_face(cv, F, E, frame)
    K.mustache(cv, F, hexc("#26211e"), 471, style="ducard", gray=hexc("#8a857e"))
    K.goatee(cv, F, hexc("#26211e"), 472, pointed=True, gray=hexc("#8a857e"))
    K.hair_back(cv, F, hexc("#1a1716"), hairline=47, recede=6, volume=2.2, seed=473, gray=hexc("#9a958e"), gray_amt=0.7, sheen=0.55)
    if expr == "feral":
        vap = np.zeros_like(cv.a)
        for i in range(6):
            vap += ellipse(cv, (40 + i * 26, 196 - (i % 3) * 14), 16, 12)
        vm = blur(cv, np.clip(vap, 0, 1), 4) * (0.6 + K.noise(cv, 2.0, 0.4))
        cv.over(np.broadcast_to(np.array([0.3, 0.85, 0.5]), cv.rgb.shape), np.clip(vm, 0, 1) * 0.18)
    K.finish(cv, grain_seed=47)
    return cv


# Discípulo de la Liga de las Sombras: capucha y embozo de tela oscura, solo los ojos.
LEA_F = face(skin=hexc("#9c7a62"), iris=hexc("#2a2420"), brow_col=hexc("#141210"), brow_w=2.8, eye_ry=2.5, neck_w=17)
LEA_E = {"neutral": dict(lid=0.3, bl_in=2.6, br_in=2.6, frown_lines=0.6, squint=0.2)}


def league(expr, frame):
    F, E = LEA_F, LEA_E[expr]
    cv = K.Cv(seed=12)
    cx = 100
    K.draw_neck(cv, F, bottom=156)
    robe = hexc("#121316")
    garment(cv, K.SHOULDERS, robe, bevel=9, depth=8, tex=cloth(cv, 0.9, 0.07), rim=0.7, gold=0.4)
    garment(cv, [(cx - 30, 150), (cx - 18, 146), (cx + 26, 200), (cx + 10, 200)], hexc("#3a1a1a"), bevel=2.5, depth=3, tex=cloth(cv, 1.4, 0.08), rim=0.6)
    K.draw_face(cv, F, E, frame)
    wrap_tex = cloth(cv, 1.2, 0.09) * (1 + 0.1 * np.sin(cv.uy * 1.8 + cv.ux * 0.3))
    hood = poly(cv, [(cx - 44, 150), (cx - 42, 92), (cx - 36, 56), (cx - 20, 30), (cx, 24), (cx + 20, 30), (cx + 36, 56), (cx + 42, 92), (cx + 44, 150),
                     (cx + 30, 150), (cx + 31, 96), (cx + 26, 79), (cx, 76), (cx - 26, 79), (cx - 31, 96), (cx - 30, 150)])
    shade_h(cv, hood, pillow(cv, hood, 5, 7) + cv.hgt * 0.3, robe[None, None, :] * wrap_tex[..., None], amb=0.2, key=0.9, rim=0.8, gold=0.4)
    veil = poly(cv, [(cx - 31, 96), (cx - 20, 92.5), (cx, 94), (cx + 20, 92.5), (cx + 31, 96), (cx + 31, 150), (cx - 31, 150)])
    shade_h(cv, veil, pillow(cv, veil, 3, 4) + cv.hgt * 0.8, hexc("#0e0f12")[None, None, :] * wrap_tex[..., None], amb=0.2, key=0.9, rim=0.8, gold=0.4)
    for y in (104, 116, 128):
        tint(cv, line_mask(cv, [(cx - 30, y + 2), (cx, y - 1), (cx + 30, y + 3)], 0.7, 0.5) * veil, (0, 0, 0), 0.5)
    K.finish(cv, grain_seed=12)
    return cv


# ================================================================== EDWARD NYGMA
# 41 años. Mezcla del diseño Arkham y del actor de referencia: rostro alargado
# y anguloso, pelo castaño despeinado con flequillo bajo un bombín verde, gafas
# rectangulares con cristal violeta y reflejo verde esmeralda (sus pantallas) y
# sonrisa amplia de suficiencia. Traje verde apagado con «?» dorados, solapas y
# corbata violeta oscuro con alfiler de «?» y camisa verde grisácea.

NYG_F = face(skin=hexc("#dcbea8"), head_rx=29.0, temple_w=28.5, cheek_w=28.0, cheek_y=97, jaw_w=21.5, jaw_y=122, chin_w=9.0, chin_y=141, top=35,
             eye_y=85, eye_dx=13.4, eye_rx=5.9, eye_ry=2.6, iris=hexc("#4a3a2a"), brow_col=hexc("#2a1d16"), brow_arch=3.0, brow_w=2.3,
             nose_w=6.6, nose_h=6.0, nose_y=105, mouth_y=119, mouth_w=10.6, lip_col=hexc("#90585a"), age=0.4, hollow=0.6, cheekbone=1.7,
             neck_w=14, stubble=0.3, stubble_col=hexc("#3a2a20"))
NYG_E = {
    "neutral": dict(lid=0.3, br_in=-1.0, br_out=-2.2, curve_l=-1.0, curve_r=-2.4, sneer=0.25, gaze=(0.8, 0.2)),
    "sonrisa": dict(lid=0.32, bl_in=0.4, br_in=-1.4, bl_out=-0.6, br_out=-2.8, curve_l=-2.6, curve_r=-3.2, open=0.46, teeth=1.0, sneer=0.2, gaze=(-0.5, 0.1)),
    "ira": dict(lid=0.0, wide=0.6, bl_in=4.0, br_in=4.0, bl_out=-1.0, br_out=-1.0, open=0.75, snarl=0.8, teeth=1.0, frown_lines=1.0, curve=1.2),
}
NYG_GREEN = hexc("#00FF66")
NYG_GOLD = hexc("#b8973f")


def _question(cx, cy, k=1.0):
    """Trazo de un signo de interrogación (sin el punto) centrado en (cx, cy)."""
    return [(cx - 2.6 * k, cy - 3.0 * k), (cx - 1.4 * k, cy - 5.0 * k), (cx + 1.2 * k, cy - 5.2 * k), (cx + 2.8 * k, cy - 3.4 * k),
            (cx + 1.8 * k, cy - 1.0 * k), (cx + 0.2 * k, cy + 0.4 * k), (cx + 0.1 * k, cy + 2.0 * k)]


def _rot(pts, c, a):
    ca, sa = math.cos(a), math.sin(a)
    return [(c[0] + (x - c[0]) * ca - (y - c[1]) * sa, c[1] + (x - c[0]) * sa + (y - c[1]) * ca) for x, y in pts]


def nygma(expr, frame):
    F, E = NYG_F, NYG_E[expr]
    cv = K.Cv(seed=41)
    cx = 100
    K.draw_neck(cv, F, bottom=156)
    jacket = hexc("#344d38")
    K.suit(cv, F, jacket, hexc("#7f9482"), tie=hexc("#2b2338"), lapel_col=hexc("#2e2638"), tex_scale=1.2)
    # «?» dorados estampados en la chaqueta (fuera de solapas y camisa)
    qs = [(20, 182), (36, 168), (50, 192), (62, 160), (14, 198), (150, 166), (164, 186), (178, 170), (140, 194), (188, 194), (30, 196), (172, 156)]
    for k, (qx, qy) in enumerate(qs):
        pts = _rot(_question(qx, qy, 1.15), (qx, qy), (k % 3 - 1) * 0.35)
        tint(cv, line_mask(cv, pts, 0.75, 0.25), NYG_GOLD, 0.62)
        K.g.glow(cv, _rot([(qx + 0.1, qy + 4.2)], (qx, qy), (k % 3 - 1) * 0.35)[0], 0.7, NYG_GOLD, 0.55)
    # cuadrícula tenue en solapas y corbata
    for s in (-1, 1):
        lap = poly(cv, [(cx + s * 13, 150), (cx + s * 26, 142), (cx + s * 33, 147), (cx + s * 28, 157), (cx + s * 36, 160), (cx + s * 22, 200), (cx + s * 18, 200), (cx + s * 12, 176)])
        grid = (np.abs(np.sin(cv.ux * 2.2 + cv.uy * 2.2)) < 0.12) | (np.abs(np.sin(cv.ux * 2.2 - cv.uy * 2.2)) < 0.12)
        tint(cv, lap * grid, hexc("#5a4c70"), 0.35)
    # alfiler de «?» dorado en la corbata
    pin = _question(cx, 174, 1.5)
    m = line_mask(cv, pin, 0.9, 0.1)
    shade_h(cv, m, pillow(cv, m, 0.6, 1.0), NYG_GOLD, amb=0.3, key=1.0, spec=0.9, spec_pow=30, rim=0.6, gold=0.3)
    K.g.glow(cv, (cx + 0.1, 180), 1.0, NYG_GOLD, 0.9)
    # ---------------------------------------------------------- cabeza
    K.draw_face(cv, F, E, frame)
    # pelo castaño despeinado con flequillo (asoma bajo el bombín)
    hair = hexc("#3a281c")
    K.hair_back(cv, F, hair, hairline=48, volume=3.2, seed=411, sheen=0.45, fringe=60, flyaway=0.9, side_len=90)
    fr = ellipse(cv, (cx - 5, 64), 23, 6.5)
    K.stroke_hairs(cv, fr, hair * 1.3, 380, lambda x, y: math.pi / 2 + (x - cx) / 26 + 0.3, 7.5, 0.4, 417, 0.5, 0.75)
    for sd in (-1, 1):
        side = ellipse(cv, (cx + sd * 28, 68), 4.5, 9)
        K.stroke_hairs(cv, side, hair * 1.2, 120, math.pi / 2 + sd * 0.5, 6.0, 0.35, 420 + sd, 0.5, 0.7)
    K.glasses(cv, F, style="rect", col=hexc("#2e3036"), rim_w=0.85, scale=0.95, tint_col=(0.42, 0.28, 0.62), tint_amt=0.3,
              refl_col=(0.25, 1.0, 0.55), refl_amt=0.8)
    # ---------------------------------------------------------- bombín verde ladeado
    tilt, pivot = -0.07, (cx, 57)
    hat = hexc("#2f4a33")
    crown = _rot([(cx - 26, 56), (cx - 27.5, 42), (cx - 23, 29), (cx - 11, 22.5), (cx + 2, 21.5), (cx + 14, 23.5), (cx + 24, 30), (cx + 27.5, 43), (cx + 26.5, 56)], pivot, tilt)
    cm = poly(cv, crown)
    garment(cv, crown, hat, bevel=9, depth=10, tex=cloth(cv, 1.4, 0.08), rim=0.8, gold=0.5, spec=0.12)
    band = _rot([(cx - 26.6, 49), (cx + 26.8, 49), (cx + 26.6, 57), (cx - 26.2, 57)], pivot, tilt)
    garment(cv, band, hexc("#15161a"), bevel=1.5, depth=1.6, curve=False, spec=0.3, rim=0.5)
    brim = _rot([(cx + math.cos(a) * 43, 58.5 + math.sin(a) * 6.4) for a in np.linspace(0, 2 * math.pi, 36, endpoint=False)], pivot, tilt)
    garment(cv, brim, hat * 0.9, bevel=2.5, depth=3.0, tex=cloth(cv, 1.4, 0.08), rim=0.9, gold=0.6, spec=0.1)
    # sombra del ala sobre la frente
    shadow = ellipse(cv, (cx, 66), 34, 7) * (1 - cm)
    multiply(cv, blur(cv, shadow, 2.5) * cv.a, (0.35, 0.33, 0.36), 0.7)
    # resplandor verde de las pantallas desde abajo, muy sutil
    glow = np.clip(1 - np.hypot(cv.ux - 100, cv.uy - 150) / 70.0, 0, 1) ** 2 * cv.a
    screen(cv, glow, (0.0, 0.5, 0.22), 0.14)
    K.finish(cv, grain_seed=41)
    return cv


# ================================================================== MATÓN (East End)
THG_F = face(skin=hexc("#9a7660"), head_rx=33, temple_w=32.5, cheek_w=33, jaw_w=29, jaw_y=121, chin_w=13, chin_y=139, eye_ry=2.5,
             iris=hexc("#2a2420"), brow_col=hexc("#1a1512"), brow_w=3.0, nose_w=8.4, nose_h=5.0, nose_y=105, mouth_y=120, lip_col=hexc("#7a4c40"),
             age=0.3, stubble=0.8, stubble_col=hexc("#1a1512"), neck_w=19.5, bags=0.5, skin_rough=0.03)
THG_E = {
    "neutral": dict(lid=0.35, bl_in=2.2, br_in=2.2, curve_l=0.6, curve_r=-1.0, sneer=0.6),
    "miedo": dict(lid=0.0, wide=0.9, bl_in=-3.2, br_in=-3.2, open=0.5, teeth=0.7, curve=1.4, gaze=(-0.6, 0.0)),
}


def thug(expr, frame):
    F, E = THG_F, THG_E[expr]
    cv = K.Cv(seed=99)
    cx = 100
    K.draw_neck(cv, F, bottom=156)
    jacket = hexc("#2e2723")
    garment(cv, K.SHOULDERS, jacket, bevel=9, depth=8, tex=1 + K.noise(cv, 0.4, 0.08), spec=0.18, rim=0.7, gold=0.4,
            folds=[([(36, 168), (30, 200)], 2.4, -1.8), ([(164, 168), (170, 200)], 2.4, -1.8)])
    garment(cv, [(cx - 20, 200), (cx - 16, 152), (cx, 148), (cx + 16, 152), (cx + 20, 200)], hexc("#3a3e44"), bevel=3, depth=3, tex=cloth(cv, 1.6, 0.06), rim=0.4)
    # pañuelo granate anudado al cuello
    garment(cv, [(cx - 20, 148), (cx - 18, 136), (cx, 134), (cx + 18, 136), (cx + 20, 148), (cx + 6, 168), (cx - 6, 168)], hexc("#5a1717"), bevel=2.4, depth=3,
            tex=cloth(cv, 1.4, 0.08), rim=0.6, folds=[([(cx - 12, 142), (cx, 160)], 0.8, -0.8), ([(cx + 12, 142), (cx, 160)], 0.8, -0.8)])
    K.draw_face(cv, F, E, frame)
    tint(cv, line_mask(cv, [(cx + 10, 72), (cx + 14, 80), (cx + 16, 84)], 0.9, 0.2), hexc("#6e4038"), 0.8)
    beanie(cv, F, hexc("#262c38"), 991, low=F["brow_y"] - 7)
    K.finish(cv, grain_seed=99)
    return cv


# ================================================================== AGENTE / SARGENTO DEL GCPD
GCP_F = face(skin=hexc("#c49478"), head_rx=32.5, temple_w=32, cheek_w=32.5, jaw_w=28, jaw_y=121, chin_w=12.5, chin_y=139, eye_ry=2.6,
             iris=hexc("#3a3228"), brow_col=hexc("#2a2018"), brow_w=2.6, nose_w=7.8, nose_h=5.6, nose_y=105, mouth_y=120, lip_col=hexc("#8e5648"),
             age=0.45, bags=0.4, stubble=0.25, stubble_col=hexc("#2a2018"), neck_w=18, jowl=0.3)
GCP_E = {
    "neutral": dict(lid=0.25, curve=0.5),
    "serio": dict(lid=0.2, bl_in=2.6, br_in=2.6, curve=0.9, frown_lines=0.8, squint=0.2),
}


def gcpd(expr, frame):
    F, E = GCP_F, GCP_E[expr]
    cv = K.Cv(seed=77)
    cx = 100
    K.draw_neck(cv, F, bottom=156)
    navy = hexc("#22304e")
    garment(cv, K.SHOULDERS, navy, bevel=9, depth=8, tex=cloth(cv, 1.3, 0.05), rim=0.7, gold=0.4,
            folds=[([(36, 168), (30, 200)], 2.4, -1.6), ([(164, 168), (170, 200)], 2.4, -1.6)])
    for s in (-1, 1):
        garment(cv, [(cx + s * 1, 154), (cx + s * 16, 140), (cx + s * 18, 149), (cx + s * 7, 161)], navy * 1.1, bevel=1.4, depth=1.8, rim=0.5)
        garment(cv, [(cx + s * 52, 152), (cx + s * 82, 158), (cx + s * 83, 164), (cx + s * 53, 158)], navy * 0.9, bevel=1.4, depth=1.6, rim=0.6)
        K.button(cv, (cx + s * 57, 155.5), 1.4, hexc("#b38a3a"))
    garment(cv, [(cx - 3.6, 160), (cx + 3.6, 160), (cx + 6, 200), (cx - 6, 200)], hexc("#0f1626"), bevel=2, depth=2.4, spec=0.15, rim=0.4)
    garment(cv, [(cx - 4.6, 153), (cx + 4.6, 153), (cx + 3.4, 161), (cx - 3.4, 161)], hexc("#141c30"), bevel=1.4, depth=2.2, rim=0.4)
    for y in (172, 188):
        K.button(cv, (cx - 9, y), 1.2, hexc("#141c30"))
    gcpd_badge(cv, (cx + 30, 172), 1.0)
    K.draw_face(cv, F, E, frame)
    K.mustache(cv, F, hexc("#3a2a20"), 771, style="full")
    K.hair_back(cv, F, hexc("#2a2018"), hairline=52, volume=2.0, seed=772, side_len=84)
    police_cap(cv, F, 773)
    K.finish(cv, grain_seed=77)
    return cv


# ================================================================== EJECUTIVO (junta de Empresas Wayne)
EXE_F = face(skin=hexc("#cfa286"), head_rx=32, temple_w=31.5, cheek_w=31.5, jaw_w=26.5, chin_w=11, chin_y=138.5, eye_ry=2.6, iris=hexc("#4a4a40"),
             brow_col=hexc("#5a5048"), brow_w=2.2, nose_w=7.2, nose_h=5.8, nose_y=105.5, mouth_y=119.5, lip_col=hexc("#94584c"), age=0.6, bags=0.5,
             jowl=0.45, neck_w=17)
EXE_E = {"neutral": dict(lid=0.3, br_in=-0.6, br_out=-1.2, curve=0.6, gaze=(0.9, 0.2))}


def executive(expr, frame):
    F, E = EXE_F, EXE_E[expr]
    cv = K.Cv(seed=52)
    K.draw_neck(cv, F, bottom=156)
    K.suit(cv, F, hexc("#30343c"), hexc("#e6e8ec"), tie=hexc("#1d2a44"), pocket=hexc("#c8c2b4"))
    K.draw_face(cv, F, E, frame)
    K.hair_back(cv, F, hexc("#4a4038"), hairline=47, recede=8, volume=2.4, seed=521, gray=hexc("#a8a29a"), gray_amt=0.9, sheen=0.4)
    K.glasses(cv, F, style="rect", col=hexc("#2a2622"), rim_w=1.1, scale=0.95)
    K.finish(cv, grain_seed=52)
    return cv


# ================================================================== CIVIL (vecina del East End / recepcionista)
CVF_F = face(skin=hexc("#d8b098"), sss=hexc("#c0503a"), head_rx=30, temple_w=29.5, cheek_w=29, cheek_y=97, jaw_w=22.5, jaw_y=119, chin_w=8.8,
             chin_y=135.5, top=37, cran_cy=74, cran_ry=37, eye_dx=13.2, eye_rx=6.0, eye_ry=2.9, iris=hexc("#4a3a2a"), brow_y=75.5, brow_w=1.7,
             brow_col=hexc("#3a2418"), brow_arch=2.2, brow_len=14, nose_w=5.8, nose_tip=3.5, nose_h=4.4, nose_y=103.5, mouth_y=117, mouth_w=8.4,
             lip_up=2.0, lip_low=3.0, lip_col=hexc("#8a4a48"), lipstick=0.4, lashes=1.6, neck_w=13.5, cheekbone=1.1, chin_h=0.8, brow_ridge=0.6,
             age=0.3, bags=0.5, ear_y=89, blush=0.3)
CVF_E = {
    "neutral": dict(lid=0.15, curve=0.2),
    "miedo": dict(lid=0.0, wide=0.9, bl_in=-3.2, br_in=-3.2, open=0.45, teeth=0.5, curve=1.0, gaze=(-0.5, 0.0)),
}


def civil_f(expr, frame):
    F, E = CVF_F, CVF_E[expr]
    cv = K.Cv(seed=33)
    cx = 100
    # melena por detrás de los hombros
    back = poly(cv, [(cx - 36, 80), (cx - 40, 120), (cx - 38, 156), (cx - 22, 160), (cx + 22, 160), (cx + 38, 156), (cx + 40, 120), (cx + 36, 80)])
    K.hair_mass(cv, back, hexc("#2e1c14"), [[(cx + t * 34, 80), (cx + t * 38, 120), (cx + t * 36, 156)] for t in np.linspace(-1, 1, 7)], 1200, 331,
                width=0.45, depth=4, bevel=3, sheen=0.35, contrast=0.7)
    K.draw_neck(cv, F, bottom=158)
    coat = hexc("#4a2f3a")
    garment(cv, K.SHOULDERS, coat, bevel=9, depth=8, tex=cloth(cv, 1.0, 0.06), rim=0.7, gold=0.4)
    garment(cv, [(cx - 24, 158), (cx - 20, 144), (cx, 150), (cx + 20, 144), (cx + 24, 158), (cx + 10, 176), (cx - 10, 176)], hexc("#6b5a48"), bevel=3, depth=4,
            tex=cloth(cv, 1.6, 0.1), rim=0.6, folds=[([(cx - 16, 152), (cx, 170)], 1.0, -1.0), ([(cx + 16, 152), (cx, 170)], 1.0, -1.0)])
    K.draw_face(cv, F, E, frame)
    K.hair_back(cv, F, hexc("#3a2418"), hairline=50, recede=0, volume=4.0, seed=332, sheen=0.4, side_len=104)
    K.finish(cv, grain_seed=33)
    return cv
