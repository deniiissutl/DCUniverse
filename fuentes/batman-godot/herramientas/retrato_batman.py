"""Retrato de diálogo de Batman (512 x 512, novela gráfica neo-noir).

Uso:  python herramientas/retrato_batman.py      (solo el retrato)
      python herramientas/generar_sprites.py     (todo, incluido el retrato)
Salida: assets/sprites/portraits/batman_{base,talk,blink}.png

Plano medio / busto, ligeramente girado hacia el texto del diálogo:
- capucha de Kevlar mate con orejas puntiagudas proporcionadas (1/4 de la
  altura de la cabeza), arista del ceño en V y sombra profunda bajo ella;
- lentes blancas luminosas rasgadas, con halo frío;
- mandíbula cuadrada con mentón hendido, barba de un día, labios firmes y
  claroscuro duro (luz principal arriba-izquierda, lado derecho en penumbra);
- luz de contorno gris acero #8FB3C4 por la derecha y un hilo cálido dorado
  #C9A24B por la izquierda, como el marco de la interfaz;
- placas pectorales de carbono con el emblema en relieve oscuro (solo en el
  retrato: el sprite lateral 2D no lleva emblema).

Fondo transparente: CinePortrait y UIKit ponen el fondo nocturno y el marco.
Fotogramas: base, talk (boca entreabierta) y blink (lentes entornadas).
"""
import os
import sys

import numpy as np
from scipy import ndimage

sys.path.insert(0, os.path.dirname(__file__))
import generar_sprites as g  # noqa: E402

STEEL = g.STEEL
GOLD = g.GOLD
hexc = g.hexc

KEY = np.array([-0.56, -0.83])     # luz principal: arriba a la izquierda
COWL = hexc("#0b1019")
COWL_HI = hexc("#243044")
CAPE = hexc("#080b11")
PLATE = hexc("#121823")
SKIN = hexc("#8c6a58")
SKIN_SHADOW = hexc("#24160f")
# calidad: 4 = 2048 px de trabajo (final); RETRATO_Q=2 para iterar rápido
QUALITY = float(os.environ.get("RETRATO_Q", "4"))


def canvas():
    # 200 x 200 unidades (las de CinePortrait) a 10,24 px/unidad -> 2048 px,
    # reducido con Lanczos a 512 px al guardar (supermuestreo x4).
    return g.Canvas(200, 200, 0, 0, ppu=2.56 * QUALITY / g.SS)


def soft(cv, mask, sigma):
    return ndimage.gaussian_filter(mask, sigma * cv.k)


def tint(cv, mask, col, alpha):
    cv.over(np.broadcast_to(np.array(col, float), cv.rgb.shape), np.clip(mask, 0, 1) * alpha * (cv.a > 0.01))


def mirror(pts):
    return [(200 - x, y) for x, y in reversed(pts)]


def lens_poly(side, frame):
    """Lente rasgada: borde superior paralelo al ceño (cae hacia la nariz)."""
    if frame == "blink":
        pts = [(93, 84.5), (83, 82.6), (73.5, 79.6), (75, 81.6), (84, 85.2), (92.5, 86.2)]
    else:
        pts = [(93, 83.5), (83, 80.8), (73, 77), (74.5, 81), (83.5, 86.4), (92, 87.2)]
    if side > 0:
        pts = [(200 - x, y) for x, y in pts]
    return pts


def batman_portrait(frame):
    cv = canvas()

    # ---------------------------------------------------------- capa y hombros
    cape = cv.mask_poly([(0, 200), (0, 166), (12, 152), (36, 142), (62, 136), (84, 140), (100, 144), (116, 140),
                         (138, 136), (164, 142), (188, 152), (200, 166), (200, 200)])
    folds = 1.0 + 0.09 * np.sin(cv.ux * 0.34 + 0.6 * np.sin(cv.uy * 0.05)) + 0.05 * np.sin(cv.ux * 0.83)
    g.shade(cv, cape, CAPE, bevel=16, tex=g.weave(cv, 0.45, 0.03) * folds, rim=0.55, gloss_dir=KEY, ao=0.3)
    # ---------------------------------------------------------- pecho blindado
    for s in (-1, 1):
        pec = [(100 + s * 2, 154), (100 + s * 46, 158), (100 + s * 54, 200), (100 + s * 2, 200)]
        g.shade(cv, cv.mask_poly(pec), PLATE, bevel=7, spec=0.4, spec_pow=14, rim=0.35, gloss_dir=KEY,
                tex=g.carbon(cv, 0.42, 0.07) * g.grain(cv, 0.03))
    # costura central y borde inferior de los pectorales
    g.line_stroke(cv, [(100, 152), (100, 200)], 1.2, (0.01, 0.015, 0.025), 0.9, blur=0.3)
    for s in (-1, 1):
        g.line_stroke(cv, [(100 + s * 4, 192), (100 + s * 30, 196), (100 + s * 52, 190)], 0.9, (0.0, 0.0, 0.01), 0.7, blur=0.4)
    # emblema en relieve oscuro con filo de acero arriba
    bat = [(-28, 0), (-18, -6), (-13, -2), (-8, -10), (-3, -3), (0, -7), (3, -3), (8, -10), (13, -2), (18, -6),
           (28, 0), (15, 3), (6, 10), (0, 5), (-6, 10), (-15, 3)]
    emb_pts = [(100 + x * 1.35, 184 + y * 1.35) for x, y in bat]
    emb = cv.mask_poly(emb_pts)
    edge = np.clip(emb - np.roll(emb, int(0.9 * cv.k), axis=0), 0, 1)
    g.shade(cv, emb, hexc("#070a10"), bevel=1.2, spec=0.18, rim=0.2, ao=0.0, gloss_dir=KEY)
    tint(cv, soft(cv, edge, 0.2), STEEL, 0.3)

    # ---------------------------------------------------------- cuello (capucha)
    neck = cv.mask_poly([(66, 112), (134, 112), (138, 140), (152, 150), (120, 158), (100, 160), (80, 158), (48, 150), (62, 140)])
    g.shade(cv, neck, COWL * 0.85, bevel=8, spec=0.12, rim=0.45, gloss_dir=KEY, tex=g.weave(cv, 0.8, 0.03))
    # trapecios bajo la capucha
    for s in (-1, 1):
        tr = cv.mask_poly([(100 + s * 26, 140), (100 + s * 48, 146), (100 + s * 30, 152)])
        tint(cv, soft(cv, tr, 2.5), (0.0, 0.0, 0.0), 0.35)

    # ---------------------------------------------------------- mandíbula y boca
    jaw_pts = [(70, 90), (130, 90), (131, 106), (130.6, 118), (128.6, 125.6), (114, 138.6), (108, 140.8), (100, 141.4),
               (92, 140.8), (86, 138.6), (71.4, 125.6), (69.4, 118), (69, 106)]
    jaw = cv.mask_poly(jaw_pts)
    g.shade(cv, jaw, SKIN, bevel=9, spec=0.12, spec_pow=10, rim=0.35, gloss_dir=KEY, tex=g.grain(cv, 0.05, 0.5), ao=0.3)
    # claroscuro: el lado derecho cae en penumbra (terminador suave)
    shadow_side = cv.mask_poly([(106, 88), (134, 88), (134, 142), (102, 142), (104, 128), (108, 112)])
    tint(cv, soft(cv, shadow_side, 3.4) * jaw, SKIN_SHADOW * 0.6, 0.88)
    # sombra que proyecta la capucha sobre la parte alta de la cara
    tint(cv, soft(cv, cv.mask_poly([(66, 88), (134, 88), (134, 106), (100, 110), (66, 106)]), 2.2) * jaw, (0.02, 0.01, 0.01), 0.55)
    # zona del terminador algo más cálida (dispersión subsuperficial)
    term = cv.mask_poly([(102, 96), (110, 96), (106, 140), (98, 140)])
    tint(cv, soft(cv, term, 2.5) * jaw, hexc("#7a3f2e"), 0.18)
    # pómulo / mejilla bajo la capucha y hueco de la mejilla
    for s, a in ((-1, 0.32), (1, 0.55)):
        hollow = cv.mask_poly([(100 + s * 14, 108), (100 + s * 30, 104), (100 + s * 29, 122), (100 + s * 20, 124)])
        tint(cv, soft(cv, hollow, 2.6) * jaw, (0.12, 0.07, 0.06), a)
    # barba de un día (sombra azulada granulada en mentón y mejillas)
    beard = cv.mask_poly([(74, 112), (86, 120), (100, 122), (114, 120), (126, 112), (127, 124), (118, 134), (100, 141),
                          (82, 134), (73, 124)])
    stub_tex = np.clip(g.grain(cv, 1.0, 0.12) - 0.6, 0, 1)
    tint(cv, soft(cv, beard, 1.6) * jaw, hexc("#1d1f26"), 0.32)
    tint(cv, soft(cv, beard, 1.2) * jaw * stub_tex, hexc("#0e0f13"), 0.35)
    # surcos nasolabiales
    g.line_stroke(cv, [(89, 104), (86, 112), (85.5, 118)], 0.9, (0.22, 0.12, 0.09), 0.45, blur=0.7)
    g.line_stroke(cv, [(111, 104), (114, 112), (114.5, 118)], 0.9, (0.05, 0.03, 0.03), 0.55, blur=0.7)
    # filtrum y labio superior
    g.line_stroke(cv, [(98.6, 103), (98.6, 109)], 0.7, (0.25, 0.14, 0.11), 0.35, blur=0.5)
    g.line_stroke(cv, [(101.4, 103), (101.4, 109)], 0.7, (0.1, 0.06, 0.05), 0.35, blur=0.5)
    # boca
    if frame == "talk":
        mouth = cv.mask_poly([(88, 114.2), (95, 112.6), (100, 113.2), (105, 112.6), (112, 114.2), (108, 118.6), (100, 119.8), (92, 118.6)])
        cv.fill(mouth, (0.06, 0.02, 0.02), 1.0)
        teeth = cv.mask_poly([(92, 114), (100, 113.6), (108, 114), (106, 115.4), (100, 115.8), (94, 115.4)])
        cv.fill(teeth, (0.78, 0.74, 0.7), 0.55)
        lip_low = [(91, 119), (100, 120.6), (109, 119)]
    else:
        g.line_stroke(cv, [(87.4, 117.2), (90, 116), (95, 115.8), (100, 115.4), (105, 115.8), (110, 116), (112.6, 117.2)], 1.3, (0.1, 0.04, 0.035), 0.95, blur=0.15)
        g.line_stroke(cv, [(86.8, 117.4), (87.6, 119.4)], 0.6, (0.1, 0.05, 0.04), 0.45, blur=0.4)
        g.line_stroke(cv, [(113.2, 117.4), (112.4, 119.4)], 0.6, (0.05, 0.02, 0.02), 0.5, blur=0.4)
        lip_low = [(91, 117.6), (100, 118.8), (109, 117.6)]
    # labio superior en sombra y brillo del labio inferior
    g.line_stroke(cv, [(89, 113.6), (100, 112.6), (111, 113.6)], 1.1, (0.32, 0.16, 0.13), 0.3, blur=0.5)
    g.line_stroke(cv, lip_low, 1.4, (0.86, 0.66, 0.56), 0.22, blur=0.6)
    g.line_stroke(cv, [(92, 123), (100, 124.4), (108, 123)], 1.6, (0.06, 0.03, 0.03), 0.38, blur=0.9)
    # mentón cuadrado con hendidura y brillo del plano iluminado
    g.line_stroke(cv, [(100, 131), (100, 138)], 1.0, (0.12, 0.06, 0.05), 0.5, blur=0.6)
    g.glow(cv, (92, 132), 6, (1.0, 0.86, 0.74), 0.22)
    tint(cv, soft(cv, cv.mask_poly([(72, 126), (86, 138.8), (100, 141.6), (114, 138.8), (128, 126),
                                    (122, 138), (100, 146), (78, 138)]), 1.2), (0.0, 0.0, 0.0), 0.55)
    # luz de contorno acero a lo largo de la mandíbula derecha
    g.line_stroke(cv, [(130.2, 110), (129.8, 118), (127.8, 125.2), (114, 138)], 0.6, STEEL, 0.6, blur=0.3)
    g.line_stroke(cv, [(69.8, 110), (70.2, 118), (72.2, 125.2)], 0.5, GOLD, 0.3, blur=0.4)

    # ---------------------------------------------------------- capucha
    head = [(63, 112), (60, 92), (59.5, 74), (61.5, 58), (66, 46), (74, 36), (86, 29.5), (100, 27.5), (114, 29.5),
            (126, 36), (134, 46), (138.5, 58), (140.5, 74), (140, 92), (137, 112), (134, 130), (66, 130)]
    face_open = [(72, 104), (78, 101.2), (86, 99.8), (93, 99.2), (97, 102.4), (100, 103.2), (103, 102.4), (107, 99.2),
                 (114, 99.8), (122, 101.2), (128, 104), (131, 112), (130.6, 118), (128.6, 125.6), (114, 138.6), (108, 140.8),
                 (100, 141.4), (92, 140.8), (86, 138.6), (71.4, 125.6), (69.4, 118), (69, 112)]
    ear_l = [(64.5, 52), (66, 34), (68.2, 14), (69.6, 4), (71.4, 3.5), (74.8, 16), (79.5, 30), (84, 36)]
    ear_r = [(200 - x, y) for x, y in ear_l]
    cowl = np.clip(cv.mask_poly(head) + cv.mask_poly(ear_l) + cv.mask_poly(ear_r) - cv.mask_poly(face_open), 0, 1)
    cowl_tex = g.weave(cv, 0.9, 0.025) * g.grain(cv, 0.035, 0.6)
    g.shade(cv, cowl, COWL, bevel=13, spec=0.42, spec_pow=12, rim=0.6, gloss_dir=KEY, tex=cowl_tex, ao=0.4)
    # volumen del cráneo: brillo ancho arriba a la izquierda
    g.glow(cv, (82, 46), 15, COWL_HI * 1.3, 0.38)
    tint(cv, soft(cv, cv.mask_poly([(104, 30), (126, 36), (138, 58), (140, 92), (136, 112), (118, 100), (112, 70)]), 6) * cowl,
         (0.0, 0.0, 0.0), 0.6)
    # orejas: filo iluminado (izquierda) y cara interior en sombra
    g.line_stroke(cv, [(65, 50), (66.4, 32), (68.6, 12), (70.4, 3.6)], 0.9, (0.55, 0.62, 0.72), 0.55, blur=0.3)
    g.line_stroke(cv, [(71.6, 4.2), (75, 17), (79.5, 30)], 0.7, (0.0, 0.0, 0.0), 0.6, blur=0.5)
    g.line_stroke(cv, [(135, 50), (133.6, 32), (131.4, 12), (129.6, 3.6)], 1.1, STEEL, 0.85, blur=0.3)
    tint(cv, soft(cv, cv.mask_poly(ear_r), 0.6) * soft(cv, cv.mask_poly([(122, 0), (129, 0), (126, 36), (120, 36)]), 1.5),
         (0.0, 0.0, 0.0), 0.45)
    # paneles esculpidos: arco de la sien a la oreja
    for s, c, a in ((-1, (0.45, 0.52, 0.62), 0.3), (1, STEEL, 0.22)):
        g.line_stroke(cv, [(100 + s * 34, 64), (100 + s * 31, 52), (100 + s * 25, 40)], 0.6, c, a, blur=0.5)

    # arista del ceño en V (fruncido), con brillo arriba y sombra profunda debajo
    brow_l = [(61, 62), (74, 66.4), (88, 72.4), (97.5, 77.4), (100, 79.6), (100, 84), (96, 82), (86, 78.6), (73, 73.4), (61.4, 69)]
    brow_r = mirror(brow_l)
    brow = np.clip(cv.mask_poly(brow_l) + cv.mask_poly(brow_r), 0, 1)
    g.shade(cv, brow, COWL * 1.5, bevel=2.2, spec=0.7, spec_pow=8, rim=0.45, gloss_dir=np.array([-0.35, -0.94]), ao=0.15)
    g.line_stroke(cv, [(62, 62.4), (74, 66.6), (88, 72.6), (99.4, 79.4)], 0.8, (0.6, 0.68, 0.78), 0.5, blur=0.25)
    g.line_stroke(cv, [(138, 62.4), (126, 66.6), (112, 72.6), (100.6, 79.4)], 0.8, STEEL, 0.55, blur=0.25)
    # entrecejo: pliegues del fruncido sobre la nariz
    for dx in (-2.4, 2.4):
        g.line_stroke(cv, [(100 + dx, 70), (100 + dx * 0.4, 79)], 0.6, (0.0, 0.0, 0.0), 0.45, blur=0.35)
    # cuencas: sombra densa bajo el ceño
    for s in (-1, 1):
        sock = [(100 + s * 3, 82), (100 + s * 16, 78.6), (100 + s * 30, 72), (100 + s * 32, 80), (100 + s * 18, 90), (100 + s * 5, 90)]
        tint(cv, soft(cv, cv.mask_poly(sock), 1.4) * cowl, (0.0, 0.0, 0.005), 0.82)
    # tabique de la capucha y pómulos esculpidos
    nose = cv.mask_poly([(97.4, 82), (102.6, 82), (104.4, 97), (103, 102.4), (100, 103.2), (97, 102.4), (95.6, 97)])
    g.shade(cv, nose, COWL * 1.25, bevel=2.5, spec=0.45, rim=0.5, gloss_dir=KEY, ao=0.2)
    g.line_stroke(cv, [(98, 84), (96.6, 97), (97.6, 101.6)], 0.6, (0.5, 0.57, 0.67), 0.4, blur=0.3)
    g.line_stroke(cv, [(103, 98), (106.5, 99.6)], 0.7, (0.0, 0.0, 0.0), 0.5, blur=0.35)
    g.glow(cv, (80, 93), 6.5, COWL_HI * 1.4, 0.3)
    tint(cv, soft(cv, cv.mask_poly([(108, 90), (128, 86), (130, 104), (114, 99)]), 2.0) * cowl, (0.0, 0.0, 0.0), 0.5)
    g.line_stroke(cv, [(72.6, 103.6), (79, 100.8), (87, 99.4), (93.4, 99.2)], 0.7, (0.0, 0.0, 0.0), 0.55, blur=0.25)
    g.line_stroke(cv, [(106.6, 99.2), (113, 99.4), (121, 100.8), (127.4, 103.6)], 0.7, (0.0, 0.0, 0.0), 0.7, blur=0.25)
    # borde lateral de la capucha sobre la mandíbula (contorno acero a la derecha)
    g.line_stroke(cv, [(128.4, 104.6), (131.2, 112)], 0.6, STEEL, 0.4, blur=0.3)

    # ---------------------------------------------------------- lentes luminosas
    for s in (-1, 1):
        lp = lens_poly(s, frame)
        lens = cv.mask_poly(lp)
        cx = sum(p[0] for p in lp) / len(lp)
        cy = sum(p[1] for p in lp) / len(lp)
        halo = soft(cv, lens, 2.6)
        cv.fill(np.clip(halo * 1.6, 0, 1), (0.62, 0.78, 0.92), 0.55)
        cv.fill(lens, (0.93, 0.97, 1.0), 1.0)
        # núcleo más brillante y borde interior frío
        core = soft(cv, cv.mask_poly([(cx + (p[0] - cx) * 0.55, cy + (p[1] - cy) * 0.45) for p in lp]), 0.6)
        cv.fill(core * lens, (1.0, 1.0, 1.0), 0.9)
        rim_in = np.clip(lens - soft(cv, lens, 0.35) * 1.15, 0, 1)
        cv.fill(rim_in, (0.55, 0.72, 0.86), 0.35)
    # reflejo de las lentes sobre el tabique y los pómulos
    g.glow(cv, (100, 88), 7, (0.55, 0.7, 0.85), 0.12)

    # ---------------------------------------------------------- contornos finales
    # acero (derecha): oreja, cráneo, capucha y hombro
    g.line_stroke(cv, [(129.6, 4), (133.6, 30), (136, 44), (139.4, 58), (141, 74), (140.4, 92), (137.4, 112)], 1.1, STEEL, 0.8, blur=0.35)
    g.line_stroke(cv, [(137.6, 112), (138.4, 140), (152, 150)], 0.9, STEEL, 0.45, blur=0.4)
    g.line_stroke(cv, [(164, 142.4), (188, 152.4), (199.4, 166)], 1.3, STEEL, 0.6, blur=0.5)
    # hilo dorado envejecido (izquierda), más tenue
    g.line_stroke(cv, [(70.4, 4), (66.4, 30), (64, 44), (60.6, 58), (59.2, 74), (59.6, 92), (62.6, 112)], 0.8, GOLD, 0.45, blur=0.4)
    g.line_stroke(cv, [(36, 142.4), (12, 152.4), (0.6, 166)], 1.0, GOLD, 0.3, blur=0.5)
    g.line_stroke(cv, [(54, 158.4), (98, 154.4)], 0.7, GOLD, 0.18, blur=0.5)
    # grano de película muy leve
    cv.rgb = np.clip(cv.rgb * g.grain(cv, 0.025, 0.25)[..., None], 0, 1)
    return cv


def main():
    out = os.path.join(g.ROOT, "portraits")
    for fr in ("base", "talk", "blink"):
        batman_portrait(fr).save(os.path.join(out, "batman_%s.png" % fr), final_size=(512, 512))


if __name__ == "__main__":
    main()
