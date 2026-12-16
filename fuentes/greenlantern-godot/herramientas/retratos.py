"""Retratos de diálogo de Green Lantern (512 x 512), igual que en Batman.

Mismo sistema que fuentes/batman-godot/herramientas/retratos.py: busto frontal
esculpido sobre un mapa de alturas (retratos_kit.py), luz principal arriba a la
izquierda, penumbra a la derecha, contorno verde del anillo y grano.

Uso:  python herramientas/retratos.py                  (todos)
      python herramientas/retratos.py hal abin_sur     (solo esos)
      RETRATO_Q=1.5 python herramientas/retratos.py    (iterar rápido)
      python herramientas/retratos.py --hoja           (hoja de contactos)
Salida: assets/art/retratos/<id>.png          (fotograma base)
        assets/art/retratos/<id>__talk.png    (recorte de la boca abierta)
        assets/art/retratos/<id>__blink.png   (recorte de los ojos cerrados)
        scripts/retratos_atlas.gd (posición de los recortes; lo usa LanternPortrait)
"""
import math
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import retratos_kit as K  # noqa: E402
from retratos_kit import hexc, blur, poly, ellipse, line_mask, tint, multiply, screen, shade_h, pillow, garment, cloth  # noqa: E402

OUT = os.environ.get("RETRATO_OUT") or os.path.join(os.path.dirname(__file__), "..", "assets", "art", "retratos")
ATLAS = os.path.join(os.path.dirname(__file__), "..", "scripts", "retratos_atlas.gd")

GL_GREEN = hexc("#1c9a46")
GL_BLACK = hexc("#15181c")
RING = np.array([0.45, 1.0, 0.62])


def face(**kw):
    F = dict(K.DEFAULT_FACE)
    F.update(kw)
    return F


# ================================================================== piezas comunes

def gl_uniform(cv, F, seed, damage=0.0, shoulders=None, chest_w=44.0):
    """Uniforme del Cuerpo: hombros y costados negros, pecho verde, cuello alto
    negro y el emblema blanco con el símbolo de la linterna."""
    cx = F["cx"]
    tex = K.g.weave(cv, 2.4, 0.035)
    garment(cv, shoulders or K.SHOULDERS, GL_BLACK, bevel=9, depth=8, tex=tex, spec=0.18, rim=0.9, gold=0.4,
            folds=[([(30, 172), (24, 200)], 2.0, -1.6), ([(170, 172), (176, 200)], 2.0, -1.6)])
    chest = [(cx - 25, 145), (cx - 10, 141), (cx, 142), (cx + 10, 141), (cx + 25, 145), (cx + chest_w, 200), (cx - chest_w, 200)]
    garment(cv, chest, GL_GREEN, bevel=3.5, depth=3.5, tex=tex, spec=0.3, rim=0.7, gold=0.35,
            folds=[([(cx - 20, 168), (cx - 26, 200)], 1.2, -0.8), ([(cx + 20, 168), (cx + 26, 200)], 1.2, -0.8)])
    # costuras verdes claras en el borde del panel
    for s in (-1, 1):
        tint(cv, line_mask(cv, [(cx + s * 25, 145), (cx + s * chest_w, 200)], 0.6, 0.3), hexc("#4fdc78"), 0.55)
    # cuello alto negro
    nw = F["neck_w"]
    collar = [(cx - nw - 4, 146), (cx - nw - 2, 128), (cx - nw * 0.5, 131), (cx, 132), (cx + nw * 0.5, 131), (cx + nw + 2, 128), (cx + nw + 4, 146), (cx, 150)]
    garment(cv, collar, GL_BLACK * 1.15, bevel=2.2, depth=3.2, tex=tex, spec=0.25, rim=0.9, gold=0.4)
    tint(cv, line_mask(cv, [(cx - nw - 2, 128), (cx, 132), (cx + nw + 2, 128)], 0.6, 0.3), hexc("#4fdc78"), 0.45)
    # emblema: disco blanco con anillo y barras verdes
    ec = (cx, 186)
    disc = ellipse(cv, ec, 13, 13)
    shade_h(cv, disc, pillow(cv, disc, 1.5, 2.6), hexc("#eef3ef"), amb=0.35, key=0.95, spec=0.4, spec_pow=22, rim=0.6, gold=0.2)
    edge = line_mask(cv, [(ec[0] + math.cos(a) * 13, ec[1] + math.sin(a) * 13) for a in np.linspace(0, 2 * math.pi, 48)], 1.0, 0.2, curve=False)
    tint(cv, edge, GL_BLACK, 0.9)
    ring = line_mask(cv, [(ec[0] + math.cos(a) * 6.2, ec[1] + math.sin(a) * 6.2) for a in np.linspace(0, 2 * math.pi, 40)], 2.6, 0.15, curve=False)
    bars = poly(cv, [(ec[0] - 8.5, ec[1] - 10), (ec[0] + 8.5, ec[1] - 10), (ec[0] + 8.5, ec[1] - 7.6), (ec[0] - 8.5, ec[1] - 7.6)], curve=False)
    bars = np.maximum(bars, poly(cv, [(ec[0] - 8.5, ec[1] + 7.6), (ec[0] + 8.5, ec[1] + 7.6), (ec[0] + 8.5, ec[1] + 10), (ec[0] - 8.5, ec[1] + 10)], curve=False))
    sym = np.clip(ring + bars, 0, 1) * disc
    shade_h(cv, sym, pillow(cv, sym, 0.4, 1.0) + pillow(cv, disc, 1.5, 2.6), GL_GREEN * 1.1, amb=0.35, key=0.9, spec=0.5, spec_pow=26, rim=0.4)
    if damage > 0:
        rng = np.random.default_rng(seed)
        # quemaduras y desgarros de la emboscada
        burn = blur(cv, ellipse(cv, (cx + 46, 170), 20, 13, 0.4), 3.0) + blur(cv, ellipse(cv, (cx - 52, 186), 14, 10, -0.3), 2.5)
        burn = np.clip(burn * (0.7 + K.noise(cv, 1.4, 0.6)), 0, 1) * (cv.a > 0.5)
        multiply(cv, burn, (0.25, 0.18, 0.14), 0.75 * damage)
        for _ in range(5):
            x0, y0 = rng.uniform(40, 165), rng.uniform(160, 196)
            pts = [(x0, y0), (x0 + rng.uniform(-6, 6), y0 + rng.uniform(3, 7)), (x0 + rng.uniform(-8, 8), y0 + rng.uniform(8, 13))]
            tear = line_mask(cv, pts, 0.9, 0.3)
            tint(cv, tear, (0.04, 0.03, 0.03), 0.85 * damage)
            tint(cv, line_mask(cv, [(x + 0.7, y) for x, y in pts], 0.4, 0.2), hexc("#c07a6a"), 0.45 * damage)


def ring_light_below(cv, head, amt=0.35):
    """Luz verde del anillo desde abajo: sube por el mentón y la cara (no por la ropa)."""
    g = np.clip((cv.uy - 80) / 60.0, 0, 1) ** 1.4 * np.clip(head, 0, 1)
    screen(cv, g, RING, amt)


# ================================================================== HAL JORDAN
# Piloto de pruebas (2007), con los rasgos de Chris Pine: ojos azul claro,
# cejas castañas pobladas y rectas, mandíbula ancha con hoyuelo en el mentón,
# nariz recta, barba de un par de días y tupé castaño peinado hacia arriba y
# atrás. Mirada seria e intensa de piloto seguro de sí mismo.

HAL_F = face(skin=hexc("#dba584"), sss=hexc("#b8442a"), head_rx=32.0, temple_w=31.5, cheek_w=31.5, cheek_y=98, jaw_w=28.8, jaw_y=121,
             chin_w=13.0, chin_y=139.5, eye_y=85, eye_dx=14, eye_rx=6.1, eye_ry=2.8, iris=hexc("#5f95c6"), iris_r=2.6, brow_y=76,
             brow_w=3.1, brow_col=hexc("#3e2616"), brow_arch=0.7, brow_len=15.5, nose_w=6.6, nose_h=5.8, nose_bridge=2.8, nose_y=104.5,
             mouth_y=118.5, mouth_w=9.6, lip_up=1.9, lip_low=2.9, lip_col=hexc("#a05e4e"), stubble=0.32, stubble_col=hexc("#4a3020"),
             neck_w=17.5, cheekbone=1.3, chin_h=1.3, age=0.04)
HAL_E = {"neutral": dict(lid=0.3, bl_in=2.2, br_in=2.2, bl_out=-0.3, br_out=-0.3, curve=0.5, squint=0.22, frown_lines=0.5, gaze=(0.2, 0.05))}
HAL_HAIR = hexc("#6a4426")


def hal_hair(cv, F, seed):
    K.hair_back(cv, F, HAL_HAIR, hairline=47.5, recede=3.5, volume=5.2, seed=seed, sheen=0.45, flyaway=1.2)
    cx = F["cx"]
    # tupé: el pelo sube desde la frente y cae hacia atrás y a la derecha
    quiff = poly(cv, [(cx - 22, 52), (cx - 17, 41), (cx - 6, 33.5), (cx + 8, 32), (cx + 20, 35.5), (cx + 27, 43), (cx + 24, 48),
                      (cx + 12, 44.5), (cx, 45.5), (cx - 12, 49.5)])
    guides = [[(cx - 20, 51), (cx - 14, 40), (cx - 2, 34), (cx + 12, 33)], [(cx - 10, 49), (cx - 4, 39), (cx + 8, 34), (cx + 20, 37)],
              [(cx + 1, 46), (cx + 8, 38), (cx + 18, 37), (cx + 26, 43)]]
    K.hair_mass(cv, quiff, HAL_HAIR * 1.05, guides, 900, seed + 7, width=0.38, depth=3.5, bevel=2.0, sheen=0.5, extra_h=cv.hgt, soft_edge=1.0)


def cleft_chin(cv, F, head):
    cx, cy = F["cx"], F["chin_y"]
    tint(cv, line_mask(cv, [(cx + 0.3, cy - 8.5), (cx, cy - 3.0)], 0.9, 0.7) * head, F["skin"] * 0.55, 0.45)


def hal_piloto(expr, frame):
    F, E = HAL_F, HAL_E[expr]
    cv = K.Cv(seed=28)
    cx = 100
    flight = hexc("#5f6b4c")
    K.draw_neck(cv, F, bottom=156)
    # camiseta interior oscura en el escote
    garment(cv, [(cx - 18, 200), (cx - 14, 146), (cx, 142), (cx + 14, 146), (cx + 18, 200)], hexc("#2e3328"), bevel=3, depth=2.5, tex=cloth(cv, 2.0, 0.05), rim=0.3)
    # mono de vuelo verde oliva abierto en V con cremallera
    for s in (-1, 1):
        side = sorted([p for p in K.SHOULDERS if (p[0] - cx) * s > 0], key=lambda p: abs(p[0] - cx))
        half = [(cx + s * 3, 200), (cx + s * 9, 160), (cx + s * 16, 146)] + side
        garment(cv, half, flight, bevel=8, depth=7, tex=cloth(cv, 1.1, 0.08), rim=0.7, gold=0.4,
                folds=[([(cx + s * 70, 168), (cx + s * 76, 200)], 2.0, -1.6), ([(cx + s * 30, 170), (cx + s * 24, 200)], 1.6, 1.2)])
    zip_m = line_mask(cv, [(cx + 2.5, 162), (cx + 1.5, 200)], 1.0, 0.2, curve=False)
    shade_h(cv, zip_m, pillow(cv, zip_m, 0.3, 0.8), hexc("#8a8a80"), amb=0.3, key=0.9, spec=0.8, spec_pow=30, rim=0.5)
    # cuello de solapa con picos
    for s in (-1, 1):
        col = [(cx + s * 9, 160), (cx + s * 16, 140), (cx + s * 24, 134), (cx + s * 34, 146), (cx + s * 22, 152)]
        garment(cv, col, flight * 1.08, bevel=1.8, depth=2.6, tex=cloth(cv, 1.1, 0.08), rim=0.8, gold=0.5)
    # parche de misión en el pecho (lado izquierdo en pantalla) y bolsillo
    patch = poly(cv, [(cx - 46, 172), (cx - 28, 172), (cx - 28, 186), (cx - 46, 186)], curve=False)
    shade_h(cv, patch, pillow(cv, patch, 0.8, 1.4), hexc("#c8792e"), amb=0.3, key=0.9, rim=0.4)
    tint(cv, line_mask(cv, [(cx - 44, 179), (cx - 30, 179)], 0.8, 0.2, curve=False), hexc("#3a2a1a"), 0.7)
    pocket = poly(cv, [(cx + 26, 170), (cx + 48, 170), (cx + 50, 196), (cx + 28, 196)], curve=False)
    tint(cv, line_mask(cv, [(cx + 26, 170), (cx + 48, 170), (cx + 50, 196)], 0.5, 0.2, curve=False), flight * 0.55, 0.8)
    tint(cv, pocket, flight * 1.1, 0.15)
    head, _ = K.draw_face(cv, F, E, frame)
    cleft_chin(cv, F, head)
    hal_hair(cv, F, 281)
    K.finish(cv, grain_seed=28)
    return cv


def hal(expr, frame):
    F, E = HAL_F, HAL_E[expr]
    cv = K.Cv(seed=29)
    cx = 100
    K.draw_neck(cv, F, bottom=156)
    gl_uniform(cv, F, 29)
    head, _ = K.draw_face(cv, F, E, frame)
    # antifaz verde que sigue el relieve de la cara
    ey = F["eye_y"]
    mask_pts = [(cx - 31, ey - 4), (cx - 24, ey - 10), (cx - 10, ey - 9.5), (cx - 3, ey - 4.5), (cx, ey - 3.5), (cx + 3, ey - 4.5), (cx + 10, ey - 9.5),
                (cx + 24, ey - 10), (cx + 31, ey - 4), (cx + 27, ey + 5.5), (cx + 15, ey + 9), (cx + 5, ey + 6), (cx, ey + 3.5), (cx - 5, ey + 6),
                (cx - 15, ey + 9), (cx - 27, ey + 5.5)]
    mm = poly(cv, mask_pts)
    shade_h(cv, mm, cv.hgt + pillow(cv, mm, 1.0, 1.4), GL_GREEN * 1.05, amb=0.25, key=1.0, spec=0.35, spec_pow=20, rim=0.8, gold=0.3)
    # ojos blancos del antifaz (se estrechan al parpadear)
    open_k = 0.18 if frame == "blink" else 1.0
    for s in (-1, 1):
        ex = cx + s * F["eye_dx"]
        lens = poly(cv, [(ex - s * 7.5, ey + 0.8), (ex - s * 2.5, ey - 2.6 * open_k), (ex + s * 4.5, ey - 3.4 * open_k), (ex + s * 8.2, ey - 1.8 * open_k),
                         (ex + s * 6.5, ey + 1.6), (ex - s * 1.0, ey + 2.2 * open_k + 0.6)])
        shade_h(cv, lens, pillow(cv, lens, 0.6, 1.0) + cv.hgt, hexc("#f2fbf4"), amb=0.7, key=0.4, spec=0.5, spec_pow=18, rim=0.3, gold=0.1)
        K.g.glow(cv, (ex, ey - 0.5), 7.5, RING, 0.22 * open_k)
    cleft_chin(cv, F, head)
    hal_hair(cv, F, 291)
    # luz verde del anillo desde abajo sobre todo el busto
    screen(cv, np.clip((cv.uy - 70) / 90.0, 0, 1) ** 1.6 * (cv.a > 0.5), RING, 0.12)
    K.finish(cv, grain_seed=29)
    return cv


# ================================================================== ABIN SUR
# Ungarano veterano: piel magenta-púrpura uniforme, sin pelo, cúpula craneal
# alta y lisa; rostro maduro con pliegues que bajan por las sienes y las
# mejillas, ojos ámbar hundidos y gesto serio. Uniforme del Cuerpo con la
# herida cristalizada de la emboscada en el hombro.

ABIN_F = face(skin=hexc("#a8447c"), sss=hexc("#5a1840"), head_rx=35.5, temple_w=34.5, cheek_w=32.0, cheek_y=99, jaw_w=25.5, jaw_y=122,
              chin_w=11.0, chin_y=140, top=26, cran_cy=68, cran_ry=42, eye_y=87, eye_dx=14.4, eye_rx=6.0, eye_ry=2.5,
              iris=hexc("#c99a3e"), iris_r=2.4, brow_y=78.5, brow_w=1.1, brow_col=hexc("#5a1a40"), brow_arch=0.8, brow_ridge=1.7,
              nose_top=86, nose_w=6.8, nose_tip=4.0, nose_h=5.4, nose_bridge=2.8, nose_y=106, mouth_y=121, mouth_w=9.4, lip_up=1.6,
              lip_low=2.5, lip_col=hexc("#6a2044"), age=0.65, bags=0.8, hollow=0.35, neck_w=17.0, cheekbone=1.5, chin_h=1.1,
              ears=False, skin_rough=0.012)
ABIN_E = {"neutral": dict(lid=0.3, bl_in=1.6, br_in=1.6, curve=0.8, squint=0.15, frown_lines=0.4, gaze=(0.25, 0.2))}


def crystal_wound(cv, c, seed):
    """Herida cristalizada (roja y magenta) sobre el uniforme."""
    rng = np.random.default_rng(seed)
    base = np.clip(blur(cv, ellipse(cv, c, 13, 9, 0.35), 1.6) * (0.75 + K.noise(cv, 1.0, 0.5)), 0, 1) * (cv.a > 0.5)
    tint(cv, base, hexc("#3a0614"), 0.85)
    for _ in range(70):
        x, y = c[0] + rng.normal(0, 6.0), c[1] + rng.normal(0, 4.0)
        r = rng.uniform(1.8, 4.2)
        a0 = rng.uniform(0, 6.28)
        pts = [(x + math.cos(a0 + k * 2.1) * r * rng.uniform(0.7, 1.2), y + math.sin(a0 + k * 2.1) * r * rng.uniform(0.7, 1.2)) for k in range(3)]
        m = poly(cv, pts, curve=False) * (cv.a > 0.5)
        col = hexc("#a01840") if rng.random() < 0.6 else hexc("#d0487a")
        shade_h(cv, m, pillow(cv, m, 0.3, 1.4), col * rng.uniform(0.75, 1.15), amb=0.3, key=1.0, spec=1.0, spec_pow=40, rim=0.7, gold=0.3)
    multiply(cv, blur(cv, ellipse(cv, c, 18, 12, 0.3), 3.0) * (1 - base) * (cv.a > 0.5), (0.35, 0.1, 0.18), 0.3)


def abin_sur(expr, frame):
    F, E = ABIN_F, ABIN_E[expr]
    cv = K.Cv(seed=81)
    cx = F["cx"]
    K.draw_neck(cv, F, bottom=156)
    gl_uniform(cv, F, 81, damage=0.25)
    crystal_wound(cv, (cx + 40, 164), 81)
    head, _ = K.draw_face(cv, F, E, frame)
    # pliegues que bajan por las sienes y las mejillas (no en la frente)
    for s in (-1, 1):
        for i, (x0, y0, x1, y1, x2, y2) in enumerate(((29, 70, 30, 88, 27, 104), (24, 96, 23, 108, 19, 118))):
            pts = [(cx + s * x0, y0), (cx + s * x1, y1), (cx + s * x2, y2)]
            tint(cv, line_mask(cv, pts, 0.9, 0.6) * head, F["skin"] * 0.5, 0.45)
            tint(cv, line_mask(cv, [(x - s * 0.9, y) for x, y in pts], 0.5, 0.4) * head, F["skin"] * 1.2, 0.2)
    K.g.glow(cv, (cx - 14, 42), 13, (1.0, 0.75, 0.9), 0.14)
    ring_light_below(cv, head, 0.22)
    K.finish(cv, grain_seed=81)
    return cv


# ================================================================== KILOWOG
# Bolovaxiano de Bolovax Vik: piel parda anaranjada, cabeza calva y pequeña
# respecto al cuerpo, con orejas cortas en punta en lo alto del cráneo; hocico
# chato y respingón de grandes fosas, papada y belfos pesados, boca hacia
# abajo, antifaz verde del Cuerpo y trapecios que suben casi hasta las orejas.

KIL_F = face(skin=hexc("#b07652"), sss=hexc("#8a3a22"), head_rx=31, temple_w=32, cheek_w=40, cheek_y=104, jaw_w=44, jaw_y=129,
             chin_w=25, chin_y=147, top=42, cran_cy=77, cran_ry=33, eye_y=86, eye_dx=16.5, eye_rx=5.0, eye_ry=2.1,
             iris=hexc("#2a1008"), iris_r=2.0, brow_y=78.5, brow_w=2.8, brow_col=hexc("#4a2414"), brow_arch=0.1, brow_len=16.0,
             brow_ridge=2.8, nose_top=90, nose_y=106, nose_w=12.5, nose_tip=6.0, nose_h=3.4, nose_bridge=6.0, mouth_y=128, mouth_w=15.0,
             lip_up=2.4, lip_low=4.0, lip_col=hexc("#6a3a2a"), age=0.4, jowl=1.0, bags=0.3, neck_w=36, cheekbone=1.8, chin_h=1.4,
             ears=False, skin_rough=0.05)
KIL_E = {"neutral": dict(lid=0.2, bl_in=3.0, br_in=3.0, curve=2.0, frown_lines=0.8, squint=0.2)}
# trapecios altos y hombros anchos (más grande que Hal y Abin Sur)
KIL_SHOULDERS = [(0, 200), (0, 158), (6, 144), (30, 130), (56, 120), (74, 116), (100, 132), (126, 116), (144, 120), (170, 130), (194, 144),
                 (200, 158), (200, 200)]


def gl_mask(cv, F, frame, scale=1.0, lens_col=hexc("#f2fbf4")):
    """Antifaz verde del Cuerpo con ojos blancos luminosos (como el de Hal)."""
    cx, ey = F["cx"], F["eye_y"]
    w = scale
    pts = [(cx - 31 * w, ey - 4), (cx - 24 * w, ey - 10), (cx - 10 * w, ey - 9.5), (cx - 3, ey - 4.5), (cx, ey - 3.5), (cx + 3, ey - 4.5),
           (cx + 10 * w, ey - 9.5), (cx + 24 * w, ey - 10), (cx + 31 * w, ey - 4), (cx + 27 * w, ey + 5.5), (cx + 15 * w, ey + 9), (cx + 5, ey + 6),
           (cx, ey + 3.5), (cx - 5, ey + 6), (cx - 15 * w, ey + 9), (cx - 27 * w, ey + 5.5)]
    mm = poly(cv, pts)
    shade_h(cv, mm, cv.hgt + pillow(cv, mm, 1.0, 1.4), GL_GREEN * 1.05, amb=0.25, key=1.0, spec=0.35, spec_pow=20, rim=0.8, gold=0.3)
    open_k = 0.18 if frame == "blink" else 1.0
    for s in (-1, 1):
        ex = cx + s * F["eye_dx"]
        lens = poly(cv, [(ex - s * 7.0, ey + 0.6), (ex - s * 2.5, ey - 2.2 * open_k), (ex + s * 4.5, ey - 2.8 * open_k), (ex + s * 8.0, ey - 1.6 * open_k),
                         (ex + s * 6.5, ey + 1.4), (ex - s * 1.0, ey + 1.9 * open_k + 0.5)])
        shade_h(cv, lens, pillow(cv, lens, 0.6, 1.0) + cv.hgt, lens_col, amb=0.7, key=0.4, spec=0.5, spec_pow=18, rim=0.3, gold=0.1)
        K.g.glow(cv, (ex, ey - 0.5), 7.5, RING, 0.25 * open_k)


def kilowog(expr, frame):
    F, E = KIL_F, KIL_E[expr]
    cv = K.Cv(seed=44)
    cx = 100
    # orejas cortas en punta en lo alto del cráneo (detrás de la cabeza)
    for s in (-1, 1):
        ear = poly(cv, [(cx + s * 17, 50), (cx + s * 25, 37), (cx + s * 30, 52)])
        shade_h(cv, ear, pillow(cv, ear, 1.4, 2.4), F["skin"] * 0.95, amb=0.17, key=1.0, rim=0.9, gold=0.4, sss=F["sss"])
        tint(cv, poly(cv, [(cx + s * 20.5, 49), (cx + s * 25, 41), (cx + s * 27.5, 50)]), F["skin"] * 0.55, 0.5)
    K.draw_neck(cv, F, bottom=160)
    gl_uniform(cv, F, 44, shoulders=KIL_SHOULDERS, chest_w=52.0)
    head, _ = K.draw_face(cv, F, E, frame)
    # papada y belfos: pliegues desde el hocico hasta la quijada
    for s in (-1, 1):
        pts = [(cx + s * 12, 110), (cx + s * 20, 124), (cx + s * 24, 138)]
        tint(cv, line_mask(cv, pts, 1.6, 1.0) * head, F["skin"] * 0.42, 0.6)
        tint(cv, line_mask(cv, [(x + s * 1.4, y) for x, y in pts], 0.8, 0.8) * head, F["skin"] * 1.2, 0.25)
        tint(cv, line_mask(cv, [(cx + s * 34, 104), (cx + s * 38, 120), (cx + s * 33, 136)], 1.4, 1.0) * head, F["skin"] * 0.5, 0.45)
    # arrugas horizontales de la frente
    for y in (60, 66):
        tint(cv, line_mask(cv, [(cx - 16, y + 1.5), (cx, y), (cx + 16, y + 1.5)], 0.9, 0.7) * head, F["skin"] * 0.5, 0.4)
    # hocico chato y respingón: placa ancha con dos fosas frontales
    ny = F["nose_y"]
    sn = ellipse(cv, (cx, ny + 1.0), 12.0, 7.4)
    shade_h(cv, sn * head, cv.hgt + pillow(cv, sn, 3.4, 2.0), F["skin"] * np.array([1.0, 0.86, 0.84]), amb=0.18, key=1.05, wrap=0.35,
            spec=0.25, spec_pow=16, rim=0.7, gold=0.3, sss=F["sss"])
    multiply(cv, blur(cv, ellipse(cv, (cx + 3, ny + 9.0), 11, 2.4), 1.4) * head, (0.35, 0.22, 0.2), 0.6)
    for s in (-1, 1):
        n = ellipse(cv, (cx + s * 5.0, ny + 2.4), 2.5, 3.2, -s * 0.35)
        tint(cv, blur(cv, n, 0.4) * head, hexc("#1e0a06"), 0.9)
    gl_mask(cv, F, frame, scale=1.12)
    ring_light_below(cv, head, 0.1)
    K.finish(cv, grain_seed=44)
    return cv


# ================================================================== SINESTRO
# Korugariano (como en la película de 2011): piel magenta rojiza, pelo negro
# corto peinado hacia atrás con entradas profundas y un pico de viuda marcado,
# orejas largas en punta, cejas negras arqueadas y afiladas, ojos amarillo
# verdoso hundidos, pómulos altos y mejillas chupadas, nariz larga y bigote
# fino. Gesto severo de mentor exigente. Uniforme del Cuerpo, sin antifaz.

SIN_F = face(skin=hexc("#b4505c"), sss=hexc("#6a1a2a"), head_rx=31.0, temple_w=30.0, cheek_w=28.5, cheek_y=99, jaw_w=23.5, jaw_y=122,
             chin_w=10.5, chin_y=141, top=34, cran_cy=72, cran_ry=39, eye_y=86, eye_dx=13.8, eye_rx=5.8, eye_ry=2.4,
             iris=hexc("#c8c046"), iris_r=2.4, brow_y=77, brow_w=2.6, brow_col=hexc("#140a0c"), brow_arch=2.2, brow_len=15.5,
             brow_ridge=1.9, nose_top=85, nose_y=107, nose_w=6.0, nose_tip=4.2, nose_h=5.8, nose_bridge=3.2, nose_hook=0.5,
             mouth_y=121, mouth_w=9.2, lip_up=1.4, lip_low=2.2, lip_col=hexc("#7a2a34"), age=0.35, hollow=0.5, bags=0.35,
             cheekbone=1.7, chin_h=1.2, neck_w=15.5, ears=False, skin_rough=0.016)
SIN_E = {"neutral": dict(lid=0.28, bl_in=2.8, br_in=2.8, bl_out=0.9, br_out=0.9, curve=-0.5, squint=0.25, frown_lines=0.7, gaze=(0.1, 0.1))}
SIN_HAIR = hexc("#141014")


def pointed_ears(cv, F, tip_up=13.0):
    """Orejas korugarianas: de forma humana, a la altura normal (entre ojos y
    nariz) y pegadas al cráneo, con el borde superior estirado en una punta
    que sube hacia arriba y algo hacia atrás (como en la referencia)."""
    cx, tw, ey = F["cx"], F["temple_w"], F["ear_y"]
    for s in (-1, 1):
        ex = cx + s * (tw - 0.5)
        top = ey - 10 - tip_up
        pts = [(ex - s * 0.5, ey + 10), (ex + s * 2.4, ey + 12.5), (ex + s * 4.6, ey + 8), (ex + s * 5.4, ey + 1), (ex + s * 5.8, ey - 7),
               (ex + s * 6.4, top + 7), (ex + s * 6.6, top), (ex + s * 3.6, top + 6), (ex + s * 1.0, ey - 9), (ex - s * 0.5, ey - 4)]
        m = poly(cv, pts)
        # pabellón: hélice con relieve y concha hundida
        hgt = pillow(cv, m, 1.4, 2.8) - line_mask(cv, [(ex + s * 2.6, ey + 6), (ex + s * 3.4, ey - 2), (ex + s * 3.6, ey - 9), (ex + s * 4.6, top + 9)], 1.1, 0.7) * 1.4
        shade_h(cv, m, hgt, F["skin"] * np.array([1.02, 0.9, 0.9]), amb=0.16, key=0.9, sss=F["sss"], rim=0.9, gold=0.45)
        tint(cv, blur(cv, ellipse(cv, (ex + s * 2.2, ey + 1), 1.6, 4.0), 0.8) * m, F["skin"] * 0.45, 0.55)


def sinestro(expr, frame):
    F, E = SIN_F, SIN_E[expr]
    cv = K.Cv(seed=63)
    cx = F["cx"]
    K.draw_neck(cv, F, bottom=156)
    gl_uniform(cv, F, 63)
    head, _ = K.draw_face(cv, F, E, frame)
    # pelo corto y pegado hacia atrás, con entradas hondas
    hm = K.hair_back(cv, F, SIN_HAIR, hairline=49.0, recede=9.0, volume=1.6, seed=631, sheen=0.55, flyaway=0.2, side_len=80.0, contrast=0.6)
    # pico de viuda: punta de pelo que baja hasta el centro de la frente
    peak = poly(cv, [(cx - 11, 47), (cx - 4, 50.5), (cx, 56.5), (cx + 4, 50.5), (cx + 11, 47), (cx, 44)])
    K.hair_mass(cv, peak, SIN_HAIR * 1.05, [[(cx, 56), (cx, 48), (cx, 40)], [(cx - 8, 48), (cx - 6, 42)], [(cx + 8, 48), (cx + 6, 42)]], 260, 637,
                width=0.3, depth=1.2, bevel=1.0, sheen=0.5, extra_h=cv.hgt, soft_edge=0.6)
    pointed_ears(cv, F)
    # pliegues duros de la boca y surco de las mejillas
    for s in (-1, 1):
        tint(cv, line_mask(cv, [(cx + s * 9.5, 108), (cx + s * 13, 118), (cx + s * 12, 128)], 0.9, 0.7) * head, F["skin"] * 0.5, 0.5)
        tint(cv, line_mask(cv, [(cx + s * 24, 98), (cx + s * 22, 112)], 1.2, 1.0) * head, F["skin"] * 0.55, 0.3)
    K.mustache(cv, F, SIN_HAIR, 639, style="thin")
    # brillo amarillo verdoso en los ojos
    for s in (-1, 1):
        K.g.glow(cv, (cx + s * F["eye_dx"], F["eye_y"]), 5.0, (0.85, 0.95, 0.35), 0.12 if frame != "blink" else 0.0)
    ring_light_below(cv, head, 0.16)
    K.finish(cv, grain_seed=63)
    return cv


# ================================================================== GUARDIANES
# El Guardián anciano que habla por todos: piel azul, cráneo enorme, alto y
# calvo, melena blanca larga que cae desde las sienes sobre los hombros, cejas
# pobladas, ojos pequeños y hundidos, rostro muy arrugado y gesto grave.
# Túnica roja con cuello alto rojo y pechera blanca con el emblema del Cuerpo.

GUA_F = face(skin=hexc("#4f7cc0"), sss=hexc("#22346a"), head_rx=36.0, temple_w=33.5, cheek_w=29.0, cheek_y=101, jaw_w=23.0, jaw_y=124,
             chin_w=10.0, chin_y=141, top=14, cran_cy=66, cran_ry=52, eye_y=90, eye_dx=13.6, eye_rx=5.0, eye_ry=2.0,
             iris=hexc("#0f1830"), iris_r=2.2, brow_y=81, brow_w=3.4, brow_col=hexc("#dfe6ec"), brow_arch=0.6, brow_len=16.0,
             brow_ridge=2.4, nose_top=89, nose_y=109, nose_w=6.8, nose_tip=4.4, nose_h=5.4, nose_bridge=3.0,
             mouth_y=123, mouth_w=10.0, lip_up=1.3, lip_low=2.0, lip_col=hexc("#304a80"), age=0.95, hollow=0.35, bags=0.9, jowl=0.4,
             cheekbone=1.4, chin_h=1.2, neck_w=14.5, ears=True, ear_y=94, skin_rough=0.03,
             sclera=np.array([0.82, 0.84, 0.88]))
GUA_E = {"neutral": dict(lid=0.38, bl_in=2.4, br_in=2.4, curve=-0.6, squint=0.2, frown_lines=1.0, gaze=(0.0, 0.25))}
GUA_ROBE = hexc("#a3242c")
GUA_WHITE = hexc("#e8ece6")
GUA_HAIR = hexc("#e6eaee")


def guardianes(expr, frame):
    F, E = GUA_F, GUA_E[expr]
    cv = K.Cv(seed=72)
    cx = F["cx"]
    rng_seed = 72
    # melena larga detrás de los hombros
    # melena detrás de la cabeza: nace bajo la cúpula y cae por detrás de los
    # hombros (la túnica tapa la parte de abajo)
    for s in (-1, 1):
        back = poly(cv, [(cx + s * 30, 84), (cx + s * 40, 96), (cx + s * 48, 130), (cx + s * 56, 176), (cx + s * 50, 196), (cx + s * 34, 190), (cx + s * 28, 130)])
        K.hair_mass(cv, back, GUA_HAIR * 0.78, [[(cx + s * 32, 88), (cx + s * 44, 130), (cx + s * 52, 190)], [(cx + s * 30, 100), (cx + s * 36, 150), (cx + s * 40, 192)]],
                    1200, rng_seed + s, width=0.3, depth=1.6, bevel=2.0, sheen=0.35, contrast=0.7, flyaway=1.0, soft_edge=1.4)
    K.draw_neck(cv, F, bottom=156)
    tex = cloth(cv, 1.2, 0.06)
    # túnica roja
    garment(cv, K.SHOULDERS, GUA_ROBE, bevel=9, depth=8, tex=tex, spec=0.08, rim=0.8, gold=0.4,
            folds=[([(40, 168), (34, 200)], 2.2, -1.6), ([(160, 168), (166, 200)], 2.2, -1.6), ([(70, 160), (66, 200)], 1.6, 1.2), ([(130, 160), (134, 200)], 1.6, 1.2)])
    # pechera blanca en V con el emblema
    garment(cv, [(cx - 16, 150), (cx, 158), (cx + 16, 150), (cx + 30, 200), (cx - 30, 200)], GUA_WHITE, bevel=3, depth=3, tex=tex, spec=0.1, rim=0.5, gold=0.3)
    ec = (cx, 184)
    disc = ellipse(cv, ec, 9.5, 9.5)
    ring = line_mask(cv, [(ec[0] + math.cos(a) * 4.6, ec[1] + math.sin(a) * 4.6) for a in np.linspace(0, 2 * math.pi, 40)], 2.0, 0.15, curve=False)
    bars = poly(cv, [(ec[0] - 6.5, ec[1] - 7.6), (ec[0] + 6.5, ec[1] - 7.6), (ec[0] + 6.5, ec[1] - 5.8), (ec[0] - 6.5, ec[1] - 5.8)], curve=False)
    bars = np.maximum(bars, poly(cv, [(ec[0] - 6.5, ec[1] + 5.8), (ec[0] + 6.5, ec[1] + 5.8), (ec[0] + 6.5, ec[1] + 7.6), (ec[0] - 6.5, ec[1] + 7.6)], curve=False))
    sym = np.clip(ring + bars, 0, 1) * disc
    shade_h(cv, sym, pillow(cv, sym, 0.4, 1.0), GL_GREEN * 1.1, amb=0.35, key=0.9, spec=0.5, spec_pow=26, rim=0.4)
    # cuello rojo alto y rígido que enmarca la barbilla
    for s in (-1, 1):
        col = [(cx + s * 13, 154), (cx + s * 17, 128), (cx + s * 24, 112), (cx + s * 36, 118), (cx + s * 38, 140), (cx + s * 28, 152)]
        garment(cv, col, GUA_ROBE * 1.1, bevel=2.5, depth=3.5, tex=tex, spec=0.12, rim=0.9, gold=0.45)
    head, _ = K.draw_face(cv, F, E, frame)
    # arrugas profundas de la frente alta y del entrecejo
    for i, y in enumerate((48, 56, 64, 72)):
        w = 18 - i * 1.5
        tint(cv, line_mask(cv, [(cx - w, y + 2), (cx, y - 0.5), (cx + w, y + 2)], 0.8, 0.7) * head, F["skin"] * 0.5, 0.42)
    for s in (-1, 1):
        tint(cv, line_mask(cv, [(cx + s * 3.5, 80), (cx + s * 2.5, 86)], 0.7, 0.5) * head, F["skin"] * 0.45, 0.5)
        tint(cv, line_mask(cv, [(cx + s * 11, 110), (cx + s * 15, 122), (cx + s * 14, 134)], 1.0, 0.8) * head, F["skin"] * 0.5, 0.5)
    # melena blanca que nace en las sienes y cae junto a las mejillas
    # pelo de las sienes pegado al cráneo, que baja junto a las mejillas
    K.hair_sides(cv, F, GUA_HAIR, 721, top_y=70.0, bottom=148.0, width_out=8.0, sheen=0.45)
    # resplandor del anillo de la Batería sobre la cúpula
    K.g.glow(cv, (cx - 16, 36), 18, (0.75, 1.0, 0.85), 0.12)
    ring_light_below(cv, head, 0.22)
    K.finish(cv, grain_seed=72)
    return cv


# ================================================================== registro

CHARS = {
    "hal_piloto": hal_piloto,
    "hal": hal,
    "abin_sur": abin_sur,
    "kilowog": kilowog,
    "sinestro": sinestro,
    "guardianes": guardianes,
}

# Retratos que ya no salen de su receta (imágenes generadas fuera a partir de la
# referencia): sin nombrarlos explícitamente, «todos» no los sobrescribe.
EXTERNOS = {"hal", "hal_piloto", "sinestro", "abin_sur", "kilowog", "guardianes"}


def _job(args):
    """Un fotograma (proceso aparte): devuelve el PNG de 512 px como array."""
    who, fr = args
    cv = CHARS[who]("neutral", fr)
    img = np.dstack([np.clip(cv.rgb, 0, 1), np.clip(cv.a, 0, 1)])
    im = Image.fromarray((img * 255).astype(np.uint8), "RGBA").resize((512, 512), Image.LANCZOS)
    return who, fr, np.asarray(im)


def save(who, frames, crops):
    """Base entera y, de habla y parpadeo, solo el recorte que cambia."""
    base = frames["base"]
    base.save(os.path.join(OUT, who + ".png"), optimize=True)
    b = np.asarray(base).astype(int)
    for fr in ("talk", "blink"):
        f = np.asarray(frames[fr]).astype(int)
        diff = np.abs(f - b).max(axis=2) > 3
        ys, xs = np.nonzero(diff)
        if len(xs) == 0:
            continue
        x0, x1 = max(0, xs.min() - 4), min(512, xs.max() + 5)
        y0, y1 = max(0, ys.min() - 4), min(512, ys.max() + 5)
        frames[fr].crop((x0, y0, x1, y1)).save(os.path.join(OUT, "%s__%s.png" % (who, fr)), optimize=True)
        crops["%s__%s" % (who, fr)] = (x0, y0)
    print("  ", who, base.size)


def write_atlas(crops):
    lines = ["class_name RetratosAtlas", "extends RefCounted", "## GENERADO por herramientas/retratos.py: no editar a mano.",
             "## Posición (en píxeles del retrato de 512) de los recortes de habla y", "## parpadeo de cada retrato.", "", "const CROPS := {"]
    for k in sorted(crops):
        lines.append('\t"%s": Vector2(%d, %d),' % (k, crops[k][0], crops[k][1]))
    lines.append("}")
    with open(ATLAS, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(lines) + "\n")


def contact_sheet(names, path):
    ims = [Image.open(os.path.join(OUT, n + ".png")) for n in names]
    sheet = Image.new("RGBA", (len(ims) * 256, 256), (2, 8, 5, 255))
    for i, im in enumerate(ims):
        bg = Image.new("RGBA", (512, 512), (4, 18, 10, 255))
        bg.alpha_composite(im)
        sheet.paste(bg.resize((256, 256), Image.LANCZOS), (i * 256, 0))
    sheet.save(path)


def main(argv):
    want = [a for a in argv if not a.startswith("-")] or [c for c in CHARS if c not in EXTERNOS]
    os.makedirs(OUT, exist_ok=True)
    crops = {}
    if os.path.exists(ATLAS):
        import re
        for m in re.finditer(r'"([a-z_]+__(?:talk|blink))": Vector2\((\d+), (\d+)\)', open(ATLAS, encoding="utf-8").read()):
            crops[m.group(1)] = (int(m.group(2)), int(m.group(3)))
    jobs = [(who, fr) for who in want for fr in ("base", "talk", "blink")]
    results = {}
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(max_workers=int(os.environ.get("RETRATO_JOBS", "6"))) as ex:
        for who, fr, arr in ex.map(_job, jobs):
            results.setdefault(who, {})[fr] = Image.fromarray(arr, "RGBA")
    for who in want:
        save(who, results[who], crops)
    write_atlas(crops)
    if "--hoja" in argv:
        contact_sheet(want, os.path.join(os.environ.get("HOJA_DIR", OUT), "_hoja.png"))


if __name__ == "__main__":
    main(sys.argv[1:])
