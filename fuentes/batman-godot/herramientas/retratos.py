"""Retratos de diálogo de todo el reparto (512 x 512, novela gráfica neo-noir).

Uso:  python herramientas/retratos.py                  (todos)
      python herramientas/retratos.py gordon cobblepot (solo esos)
      RETRATO_Q=1.5 python herramientas/retratos.py ... (iterar rápido)
      python herramientas/retratos.py --hoja           (hoja de contactos)
Salida: assets/sprites/portraits/<id>__<expresion>.png       (fotograma base)
        assets/sprites/portraits/<id>__<expresion>__talk.png  (recorte de la boca)
        assets/sprites/portraits/<id>__<expresion>__blink.png (recorte de los ojos)
        scenes/ui/portrait_atlas.gd (variantes, recortes y correspondencia de
        expresiones; lo usa CinePortrait)

Mismo lenguaje visual que el retrato de Batman (retrato_batman.py): busto
frontal, luz principal arriba a la izquierda, penumbra en el lado derecho,
contorno gris acero a la derecha y dorado envejecido a la izquierda.
"""
import math
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import retratos_kit as K  # noqa: E402
import retratos_reparto as R  # noqa: E402
from retratos_kit import hexc, blur, poly, ellipse, line_mask, tint, multiply, screen, shade_h, pillow, garment, cloth  # noqa: E402

OUT = os.environ.get("RETRATO_OUT") or os.path.join(os.path.dirname(__file__), "..", "assets", "sprites", "portraits")
SOLO_BASE = os.environ.get("RETRATO_SOLO_BASE") == "1"
ATLAS = os.path.join(os.path.dirname(__file__), "..", "scenes", "ui", "portrait_atlas.gd")


def face(**kw):
    F = dict(K.DEFAULT_FACE)
    F.update(kw)
    return F


# ================================================================== JIM GORDON
# 36 años, robusto: gabardina clásica de cuello alzado con charreteras, camisa
# gris azulada y corbata aflojada, placa dorada del GCPD. Gafas de pasta
# (montura superior gruesa), bigote espeso y pelo castaño rojizo peinado hacia
# atrás con canas prematuras en las sienes. Mirada cansada de veterano.

GORDON_F = face(
    skin=hexc("#cf9f84"), sss=hexc("#b9432c"), head_rx=33.5, temple_w=32.5, cheek_w=32.5, cheek_y=98, jaw_w=29.5, jaw_y=121,
    chin_w=13.0, chin_y=139.5, top=37, cran_cy=75, cran_ry=38,
    eye_y=85.5, eye_dx=14.2, eye_rx=6.0, eye_ry=2.7, iris=hexc("#5a6c78"), iris_r=2.5,
    brow_y=76.5, brow_w=2.9, brow_col=hexc("#4a2e1e"), brow_arch=0.9, brow_len=15.5,
    nose_w=7.4, nose_tip=4.5, nose_h=5.0, nose_y=105, mouth_y=120, mouth_w=9.4, lip_up=1.6, lip_low=2.6,
    lip_col=hexc("#9a5a4c"), age=0.3, bags=0.85, stubble=0.4, stubble_col=hexc("#3a2a22"), jowl=0.15, neck_w=18.5,
)
GORDON_E = {
    "neutral": dict(lid=0.22, curve=0.4, bl_in=0.5, br_in=0.5),
    "serio": dict(lid=0.18, bl_in=2.6, br_in=2.6, bl_out=-0.4, br_out=-0.4, curve=0.9, frown_lines=0.9, squint=0.2),
    "preocupado": dict(lid=0.1, bl_in=-2.6, br_in=-2.6, bl_out=0.8, br_out=0.8, curve=1.2, wide=0.15, frown_lines=0.4),
}


def gordon(expr, frame):
    F = GORDON_F
    E = GORDON_E[expr]
    cv = K.Cv(seed=36)
    cx = 100
    coat = hexc("#6e624a")
    # cuello alzado de la gabardina: dos solapas detrás del cuello, forro oscuro
    for s in (-1, 1):
        col_pts = [(cx + s * 15, 152), (cx + s * 18, 128), (cx + s * 22, 112), (cx + s * 36, 117), (cx + s * 41, 138), (cx + s * 38, 154)]
        garment(cv, col_pts, coat * 0.85, bevel=2.2, depth=3.0, tex=cloth(cv, 1.2, 0.07), rim=0.9, gold=0.5,
                folds=[([(cx + s * 24, 116), (cx + s * 30, 150)], 0.8, -0.8)])
        lining = [(cx + s * 15, 152), (cx + s * 18, 128), (cx + s * 22, 113), (cx + s * 26, 122), (cx + s * 24, 150)]
        garment(cv, lining, coat * 0.45, bevel=1.5, depth=1.5, rim=0.2, gold=0.1)
    K.draw_neck(cv, F, bottom=158)
    # ---------------------------------------------------------- gabardina
    folds = [([(30, 172), (24, 200)], 2.0, -1.6), ([(166, 170), (174, 200)], 2.0, -1.6), ([(52, 160), (58, 200)], 1.6, 1.4)]
    garment(cv, [(0, 200), (2, 176), (14, 160), (44, 147), (76, 141), (100, 146), (124, 141), (156, 147), (186, 160), (198, 176), (200, 200)],
            coat, bevel=9, depth=8, tex=cloth(cv, 1.2, 0.07), folds=folds, rim=0.7, gold=0.4)
    # charreteras con botón
    for s in (-1, 1):
        ep = [(cx + s * 50, 150), (cx + s * 82, 157), (cx + s * 83, 163), (cx + s * 51, 157)]
        garment(cv, ep, coat * 0.92, bevel=1.4, depth=1.6, tex=cloth(cv, 1.2, 0.07), rim=0.6)
        K.button(cv, (cx + s * 56, 154.5), 1.6, hexc("#2a241c"))
    # camisa gris azulada, cuello abierto
    garment(cv, [(80, 200), (82, 150), (100, 144), (118, 150), (120, 200)], hexc("#aab6be"), bevel=4, depth=3, tex=cloth(cv, 2.2, 0.04), rim=0.3)
    for s in (-1, 1):
        garment(cv, [(cx + s * 2, 156), (cx + s * 19, 142), (cx + s * 21, 150), (cx + s * 9, 165)], hexc("#b9c4cb"), bevel=1.5, depth=1.8, rim=0.4)
    # corbata aflojada (nudo bajo y ladeado)
    garment(cv, [(97, 166), (106, 165), (110, 200), (95, 200)], hexc("#3b1e1e"), bevel=2, depth=2.4, tex=K.g.weave(cv, 1.8, 0.06), spec=0.12, rim=0.4)
    garment(cv, [(96, 158), (107, 157.5), (106, 167), (98, 167.5)], hexc("#45221f"), bevel=1.4, depth=2.2, spec=0.15, rim=0.4)
    # solapas anchas con muesca
    for s in (-1, 1):
        lap = [(cx + s * 14, 150), (cx + s * 30, 141), (cx + s * 36, 146), (cx + s * 31, 156), (cx + s * 40, 159), (cx + s * 22, 200), (cx + s * 8, 200), (cx + s * 4, 172)]
        garment(cv, lap, coat * 1.06, bevel=2.2, depth=3.0, tex=cloth(cv, 1.2, 0.07), rim=0.8, gold=0.5,
                folds=[([(cx + s * 30, 142), (cx + s * 14, 196)], 0.8, 0.7)])
        tint(cv, line_mask(cv, [(cx + s * 31, 156), (cx + s * 40, 159)], 0.5, 0.2), (0.08, 0.06, 0.04), 0.7)
    # botones de la doble botonadura
    for s in (-1, 1):
        for y in (182, 196):
            K.button(cv, (cx + s * 26, y), 2.0, hexc("#2a241c"))
    # placa dorada del GCPD en el pecho
    badge = [(134, 170), (141, 167), (148, 170), (148, 178), (141, 185), (134, 178)]
    bm = poly(cv, badge, curve=False)
    shade_h(cv, bm, pillow(cv, bm, 1.2, 2.2), hexc("#b38a3a"), amb=0.3, key=1.0, spec=0.9, spec_pow=30, rim=0.6, gold=0.3)
    star = [(141 + math.cos(a) * (3.4 if i % 2 == 0 else 1.5), 176 + math.sin(a) * (3.4 if i % 2 == 0 else 1.5)) for i, a in
            enumerate(np.linspace(-math.pi / 2, 1.5 * math.pi, 11)[:-1])]
    tint(cv, poly(cv, star, curve=False), hexc("#6a4f1c"), 0.8)
    # ---------------------------------------------------------- cabeza
    head, E2 = K.draw_face(cv, F, E, frame)
    # bigote espeso (castaño rojizo con canas)
    mus = [(cx - 14, 122.5), (cx - 11.5, 115.5), (cx - 5, 111.8), (cx, 112.8), (cx + 5, 111.8), (cx + 11.5, 115.5), (cx + 14, 122.5),
           (cx + 9, 119.6), (cx, 118.6), (cx - 9, 119.6)]
    mm = poly(cv, mus)
    guides_l = [[(cx - 1, 112.8), (cx - 6, 116), (cx - 11.5, 120)], [(cx - 2, 115.5), (cx - 7, 118.2), (cx - 12, 121)]]
    guides_r = [[(x * -1 + 200, y) for x, y in gd] for gd in guides_l]
    for gds, sd in ((guides_l, 1), (guides_r, 2)):
        K.hair_mass(cv, mm * ((cv.ux < cx) if sd == 1 else (cv.ux >= cx)), hexc("#5b3b28"), gds, 260, 360 + sd, width=0.32, depth=2.2, bevel=1.0,
                    sheen=0.2, contrast=0.7, rim=0.6)
    K.stroke_hairs(cv, mm, hexc("#a19a90"), 70, lambda x, y: math.pi / 2 + (0.5 if x < 100 else -0.5), 2.2, 0.2, 77, 0.3, 0.5)
    # pelo peinado hacia atrás, sienes canosas
    hair_pts = [(cx - 33.5, 84), (cx - 34.5, 66), (cx - 30, 49), (cx - 18, 38.5), (cx, 35), (cx + 16, 37), (cx + 29, 46), (cx + 34.5, 62), (cx + 33.5, 84),
                (cx + 31.5, 80), (cx + 30.5, 64), (cx + 24, 54), (cx + 10, 50), (cx - 6, 49.5), (cx - 20, 52), (cx - 28, 60), (cx - 31.5, 80)]
    hm = poly(cv, hair_pts)
    guides = [[(cx - 31.5, 80), (cx - 33, 62), (cx - 26, 47)], [(cx - 26, 60), (cx - 22, 46), (cx - 12, 39)], [(cx - 14, 51), (cx - 8, 42), (cx + 2, 37)],
              [(cx - 2, 50), (cx + 6, 42), (cx + 16, 38.5)], [(cx + 10, 50.5), (cx + 20, 44), (cx + 28, 46)], [(cx + 24, 55), (cx + 31, 58), (cx + 34, 68)],
              [(cx + 31.5, 80), (cx + 34, 70), (cx + 33, 60)]]
    K.hair_mass(cv, hm, hexc("#5a3824"), guides, 2600, 361, width=0.45, depth=1.5, bevel=3.5, sheen=0.35, contrast=0.75, flyaway=0.5,
                extra_h=cv.hgt * 1.0, soft_edge=1.4)
    for s in (-1, 1):
        temple = ellipse(cv, (cx + s * 31, 72), 4.5, 11)
        K.stroke_hairs(cv, temple * hm, hexc("#a8a198"), 260, -math.pi / 2 + s * 0.35, 2.6, 0.2, 90 + s, 0.25, 0.55)
    # patillas
    for s in (-1, 1):
        sb = poly(cv, [(cx + s * 31.5, 80), (cx + s * 33, 80), (cx + s * 32.5, 93), (cx + s * 30.5, 92)])
        K.stroke_hairs(cv, sb, hexc("#4a3020"), 120, math.pi / 2, 1.6, 0.2, 95 + s, 0.2, 0.7)
    K.glasses(cv, F, style="browline", col=hexc("#9aa2a8"), top_col=hexc("#20160f"))
    K.finish(cv, grain_seed=36)
    return cv


# ================================================================== OSWALD COBBLEPOT
# 59 años: cabeza ancha y calva con mechones negros engominados en las sienes
# y la nuca, nariz larga y ganchuda, papada y ojos pequeños; monóculo grueso
# incrustado en el ojo derecho con cadena. Abrigo pesado con un cuello de piel
# enorme sobre el esmoquin: camisa de cuello de pajarita, pajarita negra y
# chaleco de brocado desabrochado con leontina dorada. Boquilla de marfil
# humeante y el paraguas trucado con virolas de acero.

COB_F = face(
    skin=hexc("#d9bfa9"), sss=hexc("#c0503a"), head_rx=35.5, temple_w=34.5, cheek_w=35.5, cheek_y=99, jaw_w=32, jaw_y=123,
    chin_w=15, chin_y=141, top=33, cran_cy=74, cran_ry=41, eye_y=86, eye_dx=14.6, eye_rx=5.3, eye_ry=2.4, iris=hexc("#3a2c24"),
    iris_r=2.2, brow_y=77, brow_w=2.8, brow_col=hexc("#181414"), brow_arch=2.4, brow_len=15.5, nose_top=83, nose_y=109,
    nose_w=8.8, nose_tip=6.4, nose_h=10.5, nose_hook=3.2, nose_bridge=4.0, mouth_y=123, mouth_w=11.0, lip_up=1.4, lip_low=2.4,
    lip_col=hexc("#a0645a"), age=0.85, jowl=1.0, bags=0.7, neck_w=21, cheekbone=0.6, chin_h=0.7, skin_rough=0.07, ear_y=92,
)
COB_E = {
    "arrogante": dict(lid=0.42, lid_r=0.2, bl_in=0.5, bl_out=0.5, br_in=-1.8, br_out=-2.6, curve_l=0.8, curve_r=-1.8, sneer=0.5, gaze=(0.8, 0.3)),
    "ira": dict(lid=0.0, bl_in=4.2, br_in=4.2, bl_out=-1.2, br_out=-1.2, open=0.85, snarl=1.0, teeth=1.0, wide=0.45, frown_lines=1.0, curve=1.6),
}


def cobblepot(expr, frame):
    F = dict(COB_F)
    E = COB_E[expr]
    if expr == "ira":
        F["skin"] = F["skin"] * np.array([1.04, 0.9, 0.86])     # rojo de cólera
    cv = K.Cv(seed=59)
    cx = 100
    coat = hexc("#121318")
    K.draw_neck(cv, F, bottom=156)
    # ---------------------------------------------------------- abrigo pesado
    garment(cv, [(0, 200), (0, 168), (10, 152), (40, 140), (72, 136), (100, 140), (128, 136), (160, 140), (190, 152), (200, 168), (200, 200)],
            coat, bevel=10, depth=9, tex=cloth(cv, 0.9, 0.08), rim=0.7, gold=0.35,
            folds=[([(24, 170), (18, 200)], 2.5, -2.0), ([(176, 170), (184, 200)], 2.5, -2.0)])
    # chaleco de brocado desabrochado
    vest = hexc("#3b2630")
    brocade = 1.0 + 0.16 * np.sin(cv.ux * 1.6) * np.sin(cv.uy * 1.6) + 0.1 * np.sin((cv.ux + cv.uy) * 0.8)
    for s in (-1, 1):
        garment(cv, [(cx + s * 4, 160), (cx + s * 30, 152), (cx + s * 40, 200), (cx + s * 12, 200)], vest, bevel=3, depth=3,
                tex=brocade * cloth(cv, 2.0, 0.05), spec=0.12, rim=0.5)
        K.button(cv, (cx + s * 11, 186), 1.5, hexc("#b08d48"))
    # camisa de esmoquin con pechera plisada
    garment(cv, [(cx - 13, 200), (cx - 10, 150), (cx, 146), (cx + 10, 150), (cx + 13, 200)], hexc("#e2dccf"), bevel=3, depth=2.5, rim=0.25,
            folds=[([(cx - 5, 162), (cx - 6, 200)], 0.6, -0.6), ([(cx + 5, 162), (cx + 6, 200)], 0.6, -0.6)])
    for y in (172, 184, 196):
        K.button(cv, (cx, y), 0.9, hexc("#1a1a1e"), spec=0.8)
    # cuello de pajarita y pajarita negra
    for s in (-1, 1):
        garment(cv, [(cx + s * 1, 151), (cx + s * 16, 140), (cx + s * 15, 147), (cx + s * 6, 155)], hexc("#ece6da"), bevel=1.2, depth=1.6, rim=0.3)
    for s in (-1, 1):
        garment(cv, [(cx, 153), (cx + s * 10, 147.5), (cx + s * 11, 158.5)], hexc("#0f0f12"), bevel=1.2, depth=1.8, spec=0.35, rim=0.5)
    K.button(cv, (cx, 153), 2.0, hexc("#0f0f12"), spec=0.4)
    # leontina dorada
    chain = line_mask(cv, [(cx + 13, 180), (cx + 22, 189), (cx + 33, 186)], 0.8, 0.1)
    shade_h(cv, chain, pillow(cv, chain, 0.3, 0.6), hexc("#c9a24b"), amb=0.35, key=1.0, spec=0.9, spec_pow=30)
    # cuello de piel enorme sobre los hombros
    for s in (-1, 1):
        region = [(cx + s * 10, 152), (cx + s * 20, 134), (cx + s * 36, 124), (cx + s * 56, 128), (cx + s * 78, 140), (cx + s * 92, 152),
                  (cx + s * 82, 166), (cx + s * 50, 160), (cx + s * 36, 182), (cx + s * 30, 200), (cx + s * 16, 200), (cx + s * 20, 170)]
        K.fur(cv, region, hexc("#4a443e"), 590 + s, n=2200, ln=3.0)
    # ---------------------------------------------------------- cabeza
    head, E2 = K.draw_face(cv, F, E, frame)
    # mechones negros engominados en sienes y nuca (calvo en la coronilla)
    for s in (-1, 1):
        side = [(cx + s * 27, 56), (cx + s * 34, 60), (cx + s * 37.8, 70), (cx + s * 38.4, 86), (cx + s * 36.8, 100), (cx + s * 34.2, 101),
                (cx + s * 34.6, 88), (cx + s * 32.4, 76), (cx + s * 29, 64)]
        hm = poly(cv, side)
        gds = [[(cx + s * 33.5, 99), (cx + s * 34.5, 82), (cx + s * 31.5, 68), (cx + s * 27, 57)], [(cx + s * 36.5, 99), (cx + s * 38, 84), (cx + s * 35.5, 68), (cx + s * 31, 59)]]
        K.hair_mass(cv, hm, hexc("#1a181c"), gds, 700, 600 + s, width=0.32, depth=1.6, bevel=1.0, sheen=0.6, contrast=0.8, rim=0.6,
                    extra_h=cv.hgt * 0.8, soft_edge=0.8)
    # brillo de la calva y venas de la sien
    K.g.glow(cv, (cx - 12, 48), 9, (1.0, 0.93, 0.86), 0.22)
    if expr == "ira":
        for s in (-1, 1):
            tint(cv, line_mask(cv, [(cx + s * 26, 58), (cx + s * 28, 66), (cx + s * 26.5, 72)], 0.9, 0.4) * head, hexc("#8a4a52"), 0.4)
        tint(cv, line_mask(cv, [(cx - 3, 52), (cx - 1, 60), (cx - 3, 66)], 0.9, 0.4) * head, hexc("#8a4a52"), 0.3)
    # monóculo grueso incrustado (ojo derecho en pantalla) con cadena
    ex, ey = cx + F["eye_dx"], F["eye_y"]
    lens = ellipse(cv, (ex + 0.5, ey + 0.3), 7.8, 7.8)
    screen(cv, lens * np.clip(1 - np.abs((cv.ux - ex) + (cv.uy - ey) * 0.9 + 2.5) / 2.0, 0, 1), (0.85, 0.92, 1.0), 0.45)
    tint(cv, lens, (0.75, 0.85, 0.95), 0.1)
    ring = line_mask(cv, [(ex + 0.5 + math.cos(a) * 8.0, ey + 0.3 + math.sin(a) * 8.0) for a in np.linspace(0, 2 * math.pi, 48)], 1.8, 0.1, curve=False)
    shade_h(cv, ring, pillow(cv, ring, 0.6, 1.6), hexc("#b79a58"), amb=0.3, key=1.0, spec=1.0, spec_pow=36, rim=0.9)
    # mejilla apretada bajo el monóculo
    tint(cv, line_mask(cv, [(ex - 6, ey + 8.6), (ex + 1, ey + 9.6), (ex + 7, ey + 8)], 0.9, 0.5) * head, F["skin"] * 0.45, 0.5)
    ch = line_mask(cv, [(ex + 7.8, ey + 3), (ex + 14, ey + 22), (ex + 16, ey + 44), (ex + 26, 150)], 0.55, 0.05)
    shade_h(cv, ch, pillow(cv, ch, 0.2, 0.4), hexc("#b79a58"), amb=0.35, key=0.9, spec=0.8, spec_pow=30, rim=0.5)
    # boquilla de marfil con el cigarrillo encendido y humo
    my = F["mouth_y"]
    m0 = (cx + F["mouth_w"] - 1.5, my - 0.6 - (1.2 if expr == "arrogante" else 0))
    m1 = (m0[0] + 34, m0[1] - 11)
    hold = line_mask(cv, [m0, m1], 2.1, 0.05, curve=False)
    shade_h(cv, hold, pillow(cv, hold, 0.6, 1.2), hexc("#e4d8bc"), amb=0.3, key=1.0, spec=0.6, spec_pow=24, rim=0.6)
    tip = (m1[0] + (m1[0] - m0[0]) * 0.22, m1[1] + (m1[1] - m0[1]) * 0.22)
    cig = line_mask(cv, [m1, tip], 2.0, 0.05, curve=False)
    shade_h(cv, cig, pillow(cv, cig, 0.5, 1.0), hexc("#f2eee6"), amb=0.4, key=0.8, rim=0.4)
    K.g.glow(cv, tip, 1.6, (1.0, 0.45, 0.12), 0.95)
    K.g.glow(cv, tip, 4.0, (1.0, 0.5, 0.2), 0.25)
    smoke = np.zeros_like(cv.a)
    for i in range(5):
        smoke += ellipse(cv, (tip[0] + 2 + math.sin(i * 1.7) * 4, tip[1] - 6 - i * 9), 3 + i * 1.6, 5 + i * 1.2)
    sm = blur(cv, np.clip(smoke, 0, 1), 2.0) * (K.noise(cv, 1.2, 0.5) + 0.6)
    cv.over(np.broadcast_to(np.array([0.62, 0.66, 0.7]), cv.rgb.shape), np.clip(sm, 0, 1) * 0.08)
    K.finish(cv, grain_seed=59)
    return cv


# ================================================================== registro

CHARS = {
    "gordon": (gordon, GORDON_E, "neutral"),
    "cobblepot": (cobblepot, COB_E, "arrogante"),
    "alfred": (R.alfred, R.ALF_E, "neutral"),
    "lucius": (R.lucius, R.LUC_E, "neutral"),
    "thomas": (R.thomas, R.THO_E, "neutral"),
    "martha": (R.martha, R.MAR_E, "neutral"),
    "bruce": (R.bruce, R.BRU_E, "neutral"),
    "bruce_civil": (R.bruce_civil, R.CIV_E, "serio"),
    "bruce_young": (R.bruce_young, R.YNG_E, "serio"),
    "bruce_child": (R.bruce_child, R.CHI_E, "neutral"),
    "chill": (R.chill, R.CHL_E, "neutral"),
    "ducard": (R.ducard, R.DUC_E, "neutral"),
    "league": (R.league, R.LEA_E, "neutral"),
    "nygma": (R.nygma, R.NYG_E, "neutral"),
    "thug": (R.thug, R.THG_E, "neutral"),
    "gcpd": (R.gcpd, R.GCP_E, "neutral"),
    "executive": (R.executive, R.EXE_E, "neutral"),
    "civil_f": (R.civil_f, R.CVF_E, "neutral"),
}


def _job(args):
    """Un fotograma (proceso aparte): devuelve el PNG de 512 px como array."""
    who, expr, fr = args
    cv = CHARS[who][0](expr, fr)
    img = np.dstack([np.clip(cv.rgb, 0, 1), np.clip(cv.a, 0, 1)])
    im = Image.fromarray((img * 255).astype(np.uint8), "RGBA").resize((512, 512), Image.LANCZOS)
    return who, expr, fr, np.asarray(im)


def save_variant(who, expr, frames, crops):
    base = frames["base"]
    name = "%s__%s" % (who, expr)
    base.save(os.path.join(OUT, name + ".png"), optimize=True)
    b = np.asarray(base).astype(int)
    for fr in ("talk", "blink"):
        if fr not in frames:
            continue
        f = np.asarray(frames[fr]).astype(int)
        diff = np.abs(f - b).max(axis=2) > 3
        ys, xs = np.nonzero(diff)
        if len(xs) == 0:
            continue
        x0, x1 = max(0, xs.min() - 4), min(512, xs.max() + 5)
        y0, y1 = max(0, ys.min() - 4), min(512, ys.max() + 5)
        frames[fr].crop((x0, y0, x1, y1)).save(os.path.join(OUT, "%s__%s.png" % (name, fr)), optimize=True)
        crops["%s__%s" % (name, fr)] = (x0, y0)
    print("  ", name, base.size)


def write_atlas(crops):
    """scenes/ui/portrait_atlas.gd: variantes de expresión y recortes."""
    lines = ['class_name PortraitAtlas', 'extends RefCounted', '## GENERADO por herramientas/retratos.py: no editar a mano.',
             '## Variantes de expresión de cada retrato PNG y posición (en píxeles del',
             '## retrato de 512) de los recortes de habla y parpadeo.', '', 'const VARIANTS := {']
    for who, (_, exprs, default) in CHARS.items():
        lines.append('\t"%s": {"default": "%s", "list": [%s]},' % (who, default, ", ".join('"%s"' % e for e in exprs)))
    lines.append('}')
    lines.append('')
    lines.append('## Expresiones del guion sin variante propia -> variante más cercana.')
    lines.append('const ALIASES := {')
    for who, al in ALIASES.items():
        if who in CHARS:
            lines.append('\t"%s": {%s},' % (who, ", ".join('"%s": "%s"' % kv for kv in al.items())))
    lines.append('}')
    lines.append('')
    lines.append('const CROPS := {')
    for k in sorted(crops):
        lines.append('\t"%s": Vector2(%d, %d),' % (k, crops[k][0], crops[k][1]))
    lines.append('}')
    lines.append('')
    lines.append('''
## Nombre del PNG base de «who» con la expresión «expr», o "" si no hay retrato PNG.
static func variant(who: String, expr: String) -> String:
	if not VARIANTS.has(who):
		return ""
	var v: Dictionary = VARIANTS[who]
	var e: String = expr
	if not e in v["list"]:
		e = String(ALIASES.get(who, {}).get(expr, v["default"]))
		if not e in v["list"]:
			e = v["default"]
	return "%s__%s" % [who, e]''')
    with open(ATLAS, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(lines) + "\n")


ALIASES = {
    "gordon": {"ira": "serio", "analiza": "serio"},
    "cobblepot": {"neutral": "arrogante", "sonrisa": "arrogante", "serio": "arrogante", "sarcastico": "arrogante"},
    "alfred": {"sonrisa": "sarcastico", "serio": "neutral"},
    "lucius": {"sonrisa": "sarcastico"},
    "thomas": {"sonrisa": "neutral", "miedo": "preocupado"},
    "martha": {"sonrisa": "neutral", "preocupado": "miedo"},
    "bruce": {"analiza": "serio", "ira": "serio", "dolor": "serio"},
    "bruce_civil": {"analiza": "neutral", "ira": "serio"},
    "bruce_young": {"neutral": "serio"},
    "bruce_child": {"sonrisa": "neutral", "miedo": "llanto"},
    "chill": {"ira": "neutral", "miedo": "panico"},
    "ducard": {"serio": "neutral"},
    "nygma": {"arrogante": "sonrisa", "sarcastico": "sonrisa", "miedo": "ira", "dolor": "ira", "serio": "neutral"},
    "thug": {"arrogante": "neutral", "dolor": "miedo", "preocupado": "miedo"},
    "gcpd": {"ira": "serio"},
    "civil_f": {"preocupado": "miedo"},
}


def contact_sheet(names, path):
    ims = [Image.open(os.path.join(OUT, n + ".png")) for n in names]
    cols = min(4, len(ims))
    rows = (len(ims) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * 256, rows * 256), (2, 3, 5, 255))
    for i, im in enumerate(ims):
        bg = Image.new("RGBA", (512, 512), (9, 13, 20, 255))
        bg.alpha_composite(im)
        sheet.paste(bg.resize((256, 256), Image.LANCZOS), ((i % cols) * 256, (i // cols) * 256))
    sheet.save(path)


def main(argv):
    want = [a for a in argv if not a.startswith("-")] or list(CHARS)
    os.makedirs(OUT, exist_ok=True)
    crops = {}
    # conserva los recortes de los personajes no regenerados
    if os.path.exists(ATLAS):
        import re
        for m in re.finditer(r'"([a-z_]+__[a-z]+__(?:talk|blink))": Vector2\((\d+), (\d+)\)', open(ATLAS, encoding="utf-8").read()):
            crops[m.group(1)] = (int(m.group(2)), int(m.group(3)))
    done = []
    frames_wanted = ("base",) if SOLO_BASE else ("base", "talk", "blink")
    jobs = [(who, expr, fr) for who in want for expr in CHARS[who][1] for fr in frames_wanted]
    results = {}
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(max_workers=int(os.environ.get("RETRATO_JOBS", "8"))) as ex:
        for who, expr, fr, arr in ex.map(_job, jobs):
            results.setdefault((who, expr), {})[fr] = Image.fromarray(arr, "RGBA")
    for who in want:
        for expr in CHARS[who][1]:
            save_variant(who, expr, results[(who, expr)], crops)
            done.append("%s__%s" % (who, expr))
    if not SOLO_BASE:
        write_atlas(crops)
    if "--hoja" in argv:
        contact_sheet(done, os.path.join(os.environ.get("HOJA_DIR", OUT), "_hoja.png"))


if __name__ == "__main__":
    main(sys.argv[1:])
