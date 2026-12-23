"""Piezas PNG de los vecinos (`VecinoRig`): seis personas de Korugar, que sirven también para los
civiles de otros mundos cambiando el color de piel y de pelo.

Uso:  python herramientas/vecinos_piezas.py [--hoja salida.png]
Salida: assets/art/vecinos/<pieza>.png y las anclas en scripts/piezas_vecinos.gd
(no editar ese script a mano: se regenera).

Mismo trazo que `soldado_piezas.py`. La piel, el pelo, las mangas y los pantalones van en gris claro y
el juego los tiñe; el torso, el faldón y los tocados llevan ya su color. Las anclas de los tejidos con
malla (`falda_N`) no se usan. Ropa en acero, pizarra y carmín, sin amarillo.
  0 mujer con peto y pañuelo      1 hombre con chaqueta       2 mujer con abrigo y moño
  3 hombre mayor con abrigo       4 hombre con mono y gorra   5 mujer con túnica, chal y trenza
"""
import math
import os
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image

import soldado_piezas as B
from soldado_piezas import ACERO, CARMIN, CUERO, Q, TINTA, Pieza, hx

B.SALIDA = os.path.join(B.AQUI, "..", "assets", "art", "vecinos")
SCRIPT = os.path.join(B.AQUI, "..", "scripts", "piezas_vecinos.gd")

PIEL = [np.array(k, np.float32) for k in ([0.52, 0.4, 0.46], [0.83, 0.79, 0.8], [1.0, 1.0, 1.0])]
PELO = [np.array(k, np.float32) for k in ([0.2, 0.2, 0.22], [0.5, 0.5, 0.52], [1.0, 1.0, 1.0])]
NEUTRA = [np.array(k, np.float32) for k in ([0.36, 0.36, 0.4], [0.8, 0.8, 0.8], [1.0, 1.0, 1.0])]
OSCURO = [hx("#14171e"), hx("#2a2f3a"), hx("#4c5362")]


def tono(h):
    """Tela de un color, con la misma escala que `NEUTRA` teñida en el juego."""
    k = hx(h)
    return [k * np.array([0.42, 0.42, 0.5], np.float32), k, np.minimum(k * 1.3, 1.0)]


# color de la tela principal de cada vecino: el mismo que `VecinoRig.GENTE`
TELAS = ["#8791a3", "#4b6080", "#655a78", "#737884", "#4a666e", "#9a9dac"]


def pliegues(p, m, mat, *trazos):
    """Arrugas: cuña curva que nace ancha en la costura y muere en punta, con su sombra y su filo claro."""
    for q in trazos:
        g = q[0] if isinstance(q[0], (int, float)) else 1.5
        q = [np.array(k, np.float32) for k in (q[1:] if isinstance(q[0], (int, float)) else q)]
        if len(q) == 2:   # las rectas caen un poco por su peso
            q.insert(1, (q[0] + q[1]) / 2 + np.array([0.0, 0.07 * float(np.hypot(*(q[1] - q[0])))], np.float32))
        eje = [q[0] * (1 - t) ** 2 + (q[1] * 2 - (q[0] + q[-1]) / 2) * 2 * t * (1 - t) + q[-1] * t * t for t in np.linspace(0, 1, 15)]
        lados = [[], []]
        for i, k in enumerate(eje):
            d = eje[min(i + 1, 14)] - eje[max(i - 1, 0)]
            n = np.array([-d[1], d[0]]) / max(float(np.hypot(*d)), 1e-3)
            w = g * 0.5 * (1 - i / 14) ** 0.8 + 0.06
            lados[0].append(tuple(k + n * w))
            lados[1].append(tuple(k - n * w))
        cu = lados[0] + lados[1][::-1]
        p.pinta(p.mascara([(x - 0.5, y + 1.0) for x, y in cu], g * 0.9, blur=0.45) * 0.28 * m, mat[0], True)
        p.raya([(float(k[0]) + 0.6, float(k[1]) - g * 0.55) for k in eje[1:-3]], mat[2], 0.45, 0.6, m, 0.1)
        p.pinta(p.mascara(cu) * 0.92 * m, mat[0] * 0.7, True)


def miembro(p, pts, mat, ini=None, fin=None, tinta=0.78, funde=False, **k):
    """Tramo de brazo o pierna: sin tinta en las uniones (`ini`, `fin`: altura del codo o la rodilla),
    para que las dos mitades se lean como una sola manga; `funde` desvanece ese extremo en la de debajo. El canto de fuera lo pone la pieza `tapa`."""
    m = p.forma(pts, mat, tinta=0, **k)
    y = np.arange(p.h, dtype=np.float32)[:, None] / Q + p.o[1]
    v = np.ones_like(y)
    if ini is not None:
        v = v * np.clip((y - ini - 1.0) / 3.0, 0, 1)
    if fin is not None:
        v = v * np.clip((fin - 1.0 - y) / 3.0, 0, 1)
    p.pinta(p.mascara(B.curva(pts), tinta) * v, TINTA)
    if funde:
        k = (y - ini + 7) / 6.0 if ini is not None else (fin + 7 - y) / 7.0
        k = np.clip(k, 0, 1)
        p.A *= k * k * (3 - 2 * k)
    return m


def aro(y, r, a0, a1, n=7):
    """Extremo redondo de un miembro, centrado en la articulación."""
    return [(r * math.cos(math.radians(a0 + (a1 - a0) * i / (n - 1))), y + r * math.sin(math.radians(a0 + (a1 - a0) * i / (n - 1)))) for i in range(n)]


def costura(p, m, pts):
    p.raya(pts, TINTA, 0.3, 0.65, m)


# ---------------------------------------------------------------- cabezas (perfil en tres cuartos)

CAB = (-22, -24, 21, 27, (0, 0), (0, 14.5))

HOMBRE = [(-12.6, -4), (-9, -13), (0, -16), (8, -13.4), (11.6, -7.6), (12.8, -4, 1), (12, -1.8), (16.2, 3.6, 1), (12.9, 5, 1), (14.3, 7.2),
          (13, 8.6, 1), (13.7, 10.4), (13.2, 13.8), (9, 15.6), (2.6, 13.6), (-3, 9.4), (-5.4, 4), (-9.6, 5)]
MUJER = [(-12.2, -4), (-8.6, -13), (0, -15.6), (7.6, -13), (11, -7.6), (11.6, -4), (11, -1.4), (14.8, 3.2, 1), (12, 4.6, 1), (13.7, 6.7),
         (12.4, 8.0, 1), (13.4, 9.4), (11.4, 11.4), (10.6, 13.6), (7, 14.4), (1.8, 11.8), (-3, 7.8), (-5.6, 3.4), (-9.4, 4)]


def _cara(nombre, mujer=False, mayor=False):
    p = Pieza(nombre, *CAB)
    an = 0.0 if mujer else 1.6
    p.forma([(-6.6 - an, 1, 1), (4, 5, 1), (4.6 + an, 15), (6.4 + an, 26.6, 1), (-9.4 - an, 26.6, 1), (-6.6 - an, 14)], PIEL, claro=-0.1)
    p.raya([(-2, 12), (2, 18), (3.4, 25)], PIEL[0], 0.8, 0.6, None, 0.2)
    p.oculta(3, 13, 9, 6, 0.55)
    m = p.forma(MUJER if mujer else HOMBRE, PIEL, bisel=0.4, claro=0.07)
    # planos de la cara: cuenca, pómulo, bajo la nariz y el labio
    p.pinta(p.mascara([(5.4, -4.4), (11.4, -4.2), (11, -0.6), (6, 0)], blur=0.5) * 0.45 * m, PIEL[0], True)
    p.pinta(p.mascara([(2, 5.6), (7.6, 6.4), (9, 12), (3, 11.4)], blur=0.9) * (0.4 if not mujer else 0.22) * m, PIEL[0], True)
    p.pinta(p.mascara([(11.2, 4.4), (14, 4.2), (13, 6), (11.4, 6)], blur=0.3) * 0.5 * m, PIEL[0], True)
    p.raya([(5.4, 2.6), (8.6, 1.6)], PIEL[2], 1.3, 0.6, m, 0.5)
    # ojo
    p.pinta(p.mascara([(6.4, -1.4), (8, -2.7), (10.6, -2.1), (10.2, -0.7), (7.8, -0.4)]), np.array([1, 1, 1], np.float32), True)
    p.pinta(p.mascara([(8.5, -2.7), (10.3, -2.4), (10.1, -0.5), (8.7, -0.4)]), TINTA, True)
    p.raya([(5.8, -1.6), (8, -3.0), (10.8, -2.2)], TINTA, 0.95 if mujer else 0.7)
    if mujer:
        p.raya([(5.8, -1.6), (4.6, -2.6)], TINTA, 0.6)
    p.raya([(6.8, -0.2), (9.8, -0.2)], PIEL[0], 0.35, 0.8)
    # aleta y boca
    p.raya([(12.2, 2), (11.4, 3.8), (12.7, 4.6)], TINTA, 0.45, 0.9)
    p.raya([(8.6 if mujer else 8, 7.9), (11, 7.7), (13.3, 8.2)], TINTA, 0.6)
    if mujer:
        p.pinta(p.mascara([(9.4, 7.4), (12, 6.2), (13.6, 6.9), (13.4, 9.4), (11.4, 9.8)], blur=0.15) * 0.5 * m, hx("#7a2436"), True)
        p.raya([(9, 7.9), (13.2, 8.1)], TINTA, 0.5)
    else:
        p.raya([(10.2, 10.2), (12.6, 10.4)], PIEL[0], 0.7, 0.7)
    if mayor:
        for q in ([(6.4, 4), (8.4, 6.4), (7.8, 9.4)], [(4.4, -1.6), (2.8, -2.4)], [(4.6, -0.4), (3, 0.2)], [(4, -9.4), (8, -9.8), (10.6, -8.6)], [(4.4, -7), (8, -7.6), (11, -6.4)], [(6.6, 0.8), (8.6, 1.4), (10, 1)]):
            p.raya(q, PIEL[0], 0.5, 0.95, m)
    return p


def cara_h():
    return _cara("cara_h")


def cara_m():
    return _cara("cara_m", mujer=True)


def cara_v():
    return _cara("cara_v", mayor=True)


def oreja_k():
    """La de Korugar: acaba en punta."""
    p = Pieza("oreja_k", *CAB)
    m = p.forma([(-1.4, 4.6), (-4.2, 2), (-6.8, -3.6), (-7.6, -8.4, 1), (-3.6, -5.6), (-0.6, -3), (0.6, 0.6)], PIEL, tinta=0.65, bisel=0.4, claro=0.05, sombra_a=0.3)
    p.raya([(-5.8, -5.4), (-3.2, -2.2), (-2, 1.6)], PIEL[0], 0.9, 0.9, m)
    return p


def oreja():
    p = Pieza("oreja", *CAB)
    m = p.forma([(-1.4, 4.8), (-4.2, 2), (-5.2, -2.4), (-2.6, -4.6), (0.2, -2.8), (0.4, 1.4)], PIEL, tinta=0.65, bisel=0.4, claro=0.05, sombra_a=0.3)
    p.raya([(-3.6, -2.4), (-1.8, -2), (-2, 1.8)], PIEL[0], 0.9, 0.9, m)
    return p


def mechones(p, m, trazos):
    for i, q in enumerate(trazos):
        p.raya(q, PELO[0] * 0.6, 0.55, 0.9, m)
        p.raya([(x + 0.9, y + 0.3) for x, y in q], PELO[2], 0.45, 0.55, m, 0.08)


def ceja(p, mujer=False, cana=False):
    q = [(5, -5), (8.4, -6.1), (11.6, -4.9)] if mujer else [(5, -4.8), (9, -5.8), (12.4, -4.3)]
    p.raya(q, TINTA if not cana else PELO[1], 0.75 if mujer else 1.2)


def _raya_suelta(p, pts, mat, g):
    """Trazo que no necesita nada debajo (cejas, barba): se pinta también donde el PNG está vacío."""
    p.pinta(p.mascara(pts, g, False), mat)


def pelo_0():
    """Recogido bajo el pañuelo: flequillo y nuca."""
    p = Pieza("pelo_0", *CAB)
    p.forma([(-11, 2), (-12.6, 7), (-8.4, 11.4), (-4.6, 7.4), (-5, 1)], PELO, tinta=0.65)
    m = p.forma([(-6, -10), (4, -13), (10, -10.4), (10.6, -6.4, 1), (6, -8.4), (1, -5.6), (-1.4, 0.6, 1), (-5, -1)], PELO, tinta=0.65, bisel=0.4)
    mechones(p, m, [[(-3, -9), (-3, -3)], [(2, -11), (0, -5.6)], [(6, -11), (3, -7.6)]])
    _raya_suelta(p, [(5, -5), (8.4, -6.1), (11.6, -4.9)], TINTA, 0.75)
    return p


def tocado_0():
    p = Pieza("tocado_0", *CAB)
    p.forma([(-13, 3, 1), (-18.6, 7.4), (-17.4, 13.4, 1), (-13, 10.4), (-9, 5, 1)], CARMIN, tinta=0.65, bisel=0.5, claro=-0.1)
    m = p.forma([(-13.4, 5, 1), (-15.6, -4), (-12, -14), (-1, -18.4), (8, -15.4), (11.4, -9.6, 1), (3, -11.4), (-3.4, -7.4), (-6.8, 0), (-9, 5.6, 1)], CARMIN, bisel=0.6, claro=-0.03)
    pliegues(p, m, CARMIN, [(-12.4, 2.6), (-11.4, -6), (-4, -14)], [(-10, 3.4), (-8, -5), (0, -13.4)], [(-14, -4), (-9, -12)])
    p.raya([(-8, 4.6), (-5.6, -1.4), (-2.4, -7), (3.4, -10.4), (11, -8.9)], CARMIN[2], 0.5, 0.6, m)
    return p


def pelo_1():
    """Corto, peinado hacia atrás con volumen."""
    p = Pieza("pelo_1", *CAB)
    m = p.forma([(-2.4, 2.6, 1), (-3, -2), (-0.6, -5.4), (1.6, -8, 1), (7, -9.6), (11.4, -8, 1), (14, -12.6, 1), (10, -17), (2, -19.6), (-8, -17.4), (-14.8, -9), (-14.6, 0), (-11.6, 7, 1), (-7, 6), (-5, 2)], PELO, bisel=0.5)
    mechones(p, m, [[(10.6, -10), (4, -14.4), (-4, -15)], [(7, -10.6), (0, -12.4), (-7, -11)], [(1, -8.4), (-5, -7.4), (-10, -3)], [(-3.6, -3), (-8, -1), (-10.6, 4)], [(-6, 1), (-9.6, 5)]])
    _raya_suelta(p, [(4.8, -4.8), (9, -5.9), (12.4, -4.3)], TINTA, 1.25)
    return p


def pelo_2():
    """Moño bajo y raya al lado."""
    p = Pieza("pelo_2", *CAB)
    mo = p.forma([(-12, 0), (-18.4, 0.6), (-20.6, 6.4), (-16.6, 11.4), (-10.6, 9.4), (-9, 4)], PELO, bisel=0.4)
    mechones(p, mo, [[(-12, 3), (-17, 4), (-17.4, 8.6)], [(-11, 6), (-14.4, 8.4)]])
    m = p.forma([(10.6, -8.2, 1), (7, -15.4), (-2, -18), (-11, -14.6), (-14.4, -5), (-13, 4), (-9, 6.6), (-4.6, 4, 1), (-3, -2), (0.6, -6.4), (6.4, -8.6)], PELO, bisel=0.5)
    mechones(p, m, [[(8.6, -10.4), (1, -12), (-6, -6), (-11, 2)], [(6, -9.4), (-1, -8.4), (-6, -1), (-9, 4)], [(5, -14.6), (-5, -14), (-12, -6)]])
    p.raya([(-1.6, -2), (-0.6, 3), (-1.2, 7)], TINTA, 0.5)
    _raya_suelta(p, [(-1.4, -3), (0, 1), (-0.4, 6.4)], PELO[1], 0.9)
    _raya_suelta(p, [(5, -5), (8.4, -6.1), (11.6, -4.9)], TINTA, 0.75)
    return p


def pelo_3():
    """Mayor: entradas, patilla y barba corta."""
    p = Pieza("pelo_3", *CAB)
    m = p.forma([(-1.4, 2, 1), (-2, -4), (0, -8.6), (3.6, -13, 1), (-1, -17.6), (-9.6, -14.6), (-14.4, -6), (-13.8, 2), (-10.6, 7, 1), (-6, 5.6), (-4.4, 1)], PELO, bisel=0.5, claro=0.1)
    mechones(p, m, [[(1, -13), (-6, -13), (-11, -6)], [(-1.4, -8.4), (-6.6, -7.4), (-11, 0)], [(-3, -3), (-7.6, -1), (-9.6, 5)]])
    b = p.forma([(-2.4, 1, 1), (0, 4), (4.4, 8.4), (7.6, 9.4), (9.4, 6), (12, 5.2), (14, 6.4), (12.4, 7.2), (10, 8), (13.4, 9.8), (14.6, 13), (11.4, 18.4), (4.6, 17.2), (-2, 12), (-4, 6)], PELO, tinta=0.65, bisel=0.4, claro=0.14)
    mechones(p, b, [[(0, 6), (3, 13)], [(4, 9.4), (6.4, 16)], [(7.6, 10.4), (9.4, 17)], [(11, 10.6), (12, 16)], [(9, 6.4), (12.6, 6.6)]])
    p.raya([(8.4, 8.2), (11, 7.9), (13.2, 8.6)], TINTA, 0.7)
    _raya_suelta(p, [(5, -4.6), (9, -5.8), (12, -4.2)], PELO[2] * 0.8, 1.3)
    return p


def pelo_4():
    """Rapado a los lados: lo que asoma bajo la gorra, y barba de dos días."""
    p = Pieza("pelo_4", *CAB)
    m = p.forma([(-2, 3.4, 1), (-2.4, -3), (0, -7, 1), (-10, -8, 1), (-13.6, -3), (-12.6, 3), (-9.6, 7, 1), (-5.6, 5)], PELO, tinta=0.65, claro=-0.14)
    mechones(p, m, [[(-4, -5), (-6, 4)], [(-8, -5), (-9.4, 4)]])
    s = p.mascara([(-2, 5), (3, 9), (8.4, 6.8), (12.4, 5.6), (13.4, 7), (10, 8), (13.6, 10), (13, 14), (9, 15.4), (2.6, 13.4), (-2.8, 9.2)], blur=0.5)
    p.pinta(s * 0.42, TINTA)
    _raya_suelta(p, [(4.8, -4.6), (9, -5.6), (12.4, -4.1)], TINTA, 1.35)
    return p


def tocado_4():
    p = Pieza("tocado_4", *CAB)
    t = tono(TELAS[4])
    m = p.forma([(-13.6, -5, 1), (-15.8, -11), (-11, -17.6), (0, -20.4), (9, -17.8), (12.4, -11), (12.6, -7.4, 1), (0, -8.4)], t, bisel=0.6)
    pliegues(p, m, t, [(-11, -8), (-9, -15.6)], [(4, -18.6), (8.4, -10)])
    p.forma([(-14, -8, 1), (0, -10.6), (12.8, -9.6, 1), (13, -6, 1), (0, -6.6), (-13.6, -3.4, 1)], OSCURO, tinta=0.65, bisel=0.4)
    p.forma([(6, -8.6, 1), (13, -9.4, 1), (20, -6), (20.6, -4.4, 1), (13, -5.4), (6.6, -5.4, 1)], OSCURO, tinta=0.65, bisel=0.5, claro=0.06)
    p.raya([(-4.6, -14.6), (1.4, -15.2)], CARMIN[1], 1.5, 1, m)
    return p


def pelo_5():
    """Raya al medio y trenza que cae por la espalda."""
    p = Pieza("pelo_5", *CAB)
    for i, (x, y, r) in enumerate([(-12.4, 7, 4.2), (-14.4, 12.6, 3.9), (-15.4, 18, 3.4), (-15.6, 22.6, 2.8)]):
        g = p.forma([(x - r, y - 1), (x, y - r), (x + r, y), (x + r * 0.5, y + r), (x - r * 0.6, y + r)], PELO, tinta=0.6, bisel=0.4)
        mechones(p, g, [[(x - r * 0.6, y - 1.4), (x + r * 0.5, y + 1.6)]])
    m = p.forma([(9.4, -9.6, 1), (5, -15.8), (-3, -17.6), (-11.4, -13.6), (-14, -4), (-12.4, 5), (-8, 7), (-4, 3.4, 1), (-2, -3), (2.4, -8, 1), (6, -7.4)], PELO, bisel=0.5)
    mechones(p, m, [[(6.4, -12), (-1, -9.6), (-6, -3), (-9, 4)], [(3, -14.4), (-6, -12), (-11, -3)], [(0, -6.6), (-4, -1), (-6.6, 4.4)]])
    p.pinta(p.mascara([(9, -10), (12, -7), (10.6, -2), (9.8, -6.4)]), PELO[1])
    p.raya([(9, -10), (12, -7), (10.6, -2), (9.8, -6.4), (9, -10)], TINTA, 0.45)
    _raya_suelta(p, [(5, -5), (8.4, -6.1), (11.4, -5)], TINTA, 0.75)
    return p


# ---------------------------------------------------------------- torsos

MARCO = (-24, -14, 26, 70, (0, 0), (0, 58))
TRONCO_H = [(-7, -4), (6, -5), (13.4, -0.6), (17.4, 9), (17, 22), (14.8, 36), (14.8, 50), (15.4, 62, 1), (3, 65, 1), (-13.4, 62, 1), (-13.6, 50), (-13.4, 36), (-16, 20), (-16.4, 8), (-13, -1)]
TRONCO_M = [(-6, -4), (5, -5), (10.6, -0.6), (14, 8), (17, 18), (13.6, 28), (10.8, 37), (14, 50), (16, 62, 1), (3, 65, 1), (-14.6, 62, 1), (-13.4, 50), (-9.4, 37), (-12, 22), (-13.4, 8), (-11, -1)]


def corta(p, baja=0.0):
    """El torso acaba en el cinturón: lo de debajo es el faldón."""
    k = p.mascara([(-24, -14), (26, -14), (26, 48.4 + baja), (4, 50.8 + baja), (-24, 48.4 + baja)])
    p.A *= k


def recorte(p, tronco):
    return p.mascara(B.curva(tronco))


def torso_0():
    """Camisa clara y peto de trabajo con bolsillo."""
    p = Pieza("torso_0", *MARCO)
    cam, pet = tono(TELAS[0]), tono("#3d485b")
    m = p.forma(TRONCO_M, cam, bisel=0.4)
    pliegues(p, m, cam, [(-11, 14), (-6, 17)], [(-10, 26), (-4, 25)], [(13, 26), (9, 30)], [(-8, 34), (0, 33)])
    r = recorte(p, TRONCO_M)
    b = p.forma([(-1, 14, 1), (13.6, 13, 1), (15.6, 22), (12.4, 36), (17, 63, 1), (3, 67, 1), (-16, 63, 1), (-14, 48), (-10.6, 38, 1), (-3.4, 30), (-2, 22)], pet, bisel=0.6, recorta=r)
    pliegues(p, b, pet, [(-9.6, 42), (0, 44)], [(-12, 50), (-4, 51)], [(12, 40), (6, 44)], [(5, 34), (12, 32)])
    for q in ([(-0.4, 15), (-4.6, 4), (-7.4, -3)], [(12.4, 14), (10.4, 4), (7.4, -4)]):
        p.raya(q, TINTA, 3.9, 1, r)
        p.raya(q, pet[1], 2.7, 1, r)
        p.raya([(x - 0.8, y) for x, y in q], pet[2], 0.45, 0.8, r)
    p.tornillo(0.2, 16.2, 1.0)
    p.tornillo(12.2, 15.6, 1.0)
    bo = p.forma([(2.2, 20, 1), (11.6, 19.4, 1), (11.6, 28), (7, 30), (2.8, 28.6)], pet, tinta=0.5, bisel=0.4, claro=0.08, sombra_a=0.2)
    costura(p, bo, [(2.6, 22), (11.4, 21.4)])
    p.raya([(9.6, 18), (9.6, 23.4)], CARMIN[1], 1.0)
    p.forma([(-15, 53, 1), (-6, 54, 1), (-7, 65, 1), (-15.4, 63, 1)], pet, tinta=0.5, bisel=0.4, claro=0.05, sombra_a=0.2)
    p.forma([(-6.4, -5.4, 1), (0, 0.4), (3.4, 5.4, 1), (-4.4, 5), (-9.6, 0, 1)], cam, tinta=0.6, bisel=0.4, claro=0.1)
    p.forma([(4.6, -5.8, 1), (8.4, -2.6, 1), (8, 4.6, 1), (3.4, 5.4, 1), (3.4, 0)], cam, tinta=0.6, bisel=0.4, claro=0.1)
    p.oculta(-5, 9, 9, 13, 0.4)
    return p


def torso_1():
    """Chaqueta corta de trabajo, abierta sobre jersey oscuro."""
    p = Pieza("torso_1", *MARCO)
    ch, je = tono(TELAS[1]), tono("#343a48")
    m0 = p.forma(TRONCO_H, OSCURO, bisel=0.4)
    r = recorte(p, TRONCO_H)
    j = p.forma([(0, -8, 1), (8, -8, 1), (15, 10), (14, 50, 1), (2, 51, 1), (3, 20)], je, recorta=r)
    for y in range(4, 50, 5):
        p.raya([(2, y), (14, y - 1)], je[0], 0.4, 0.5, j)
    p.forma([(-3.4, -7, 1), (6.6, -8, 1), (8.4, -1.4, 1), (3.4, 2), (-4, 0.4, 1)], je, tinta=0.6, bisel=0.4, claro=0.08)
    l = p.forma([(10, -4, 1), (13.6, -1), (17.8, 9), (17.2, 24), (15.6, 49, 1), (10.6, 50, 1), (11.4, 26), (9.6, 10, 1)], ch, bisel=0.6, claro=0.06, recorta=r)
    m = p.forma([(-9, -4.6, 1), (-3, -3), (3, 9, 1), (5.4, 26), (4.8, 51, 1), (-14.4, 49.6, 1), (-13.8, 36), (-16.6, 20), (-17, 8), (-13.4, -1)], ch, bisel=0.7, recorta=r)
    pliegues(p, m, ch, [(-14, 24), (-6, 29), (2, 29)], [(-12.6, 32), (-5, 36)], [(-12, 42), (-4, 42)], [(3.4, 38), (-2, 42)])
    costura(p, m, [(-15, 12), (-6, 13.6), (3.4, 12.6)])
    for x, y in ((4.0, 16), (4.6, 25), (4.6, 34), (4.4, 43)):
        p.tornillo(x - 1.2, y, 0.75)
    bo = p.forma([(-8.6, 17, 1), (-0.6, 17.4, 1), (-0.6, 21.6, 1), (-4.6, 23.2), (-8.6, 21.4, 1)], ch, tinta=0.5, bisel=0.4, claro=0.08, sombra_a=0.2)
    p.raya([(-7.8, 25.4), (-1.4, 25.8)], CARMIN[1], 1.3, 1, m)
    cu = p.forma([(-10.4, -5.6, 1), (-4, -6.6), (2.6, 3), (3.6, 10, 1), (-3, 7), (-8.6, 2.4, 1)], ch, tinta=0.65, bisel=0.5, claro=0.1)
    p.forma([(8.6, -5.6, 1), (13, -2, 1), (13.4, 4, 1), (9.4, 10, 1), (9, 2)], ch, tinta=0.65, bisel=0.5, claro=0.12)
    p.forma([(-14.8, 47, 1), (5, 48.6, 1), (4.8, 54, 1), (-14.6, 52.4, 1)], OSCURO, tinta=0.6, bisel=0.4, claro=0.08)
    p.forma([(10.6, 48.4, 1), (15.8, 47, 1), (15.8, 52, 1), (10.6, 53.6, 1)], OSCURO, tinta=0.6, bisel=0.4, claro=0.1)
    pan = p.forma([(-14.4, 53, 1), (4.8, 54.6, 1), (15.4, 52.6, 1), (15.6, 62, 1), (3, 66, 1), (-13.6, 62, 1)], tono("#2f343f"), tinta=0.6, claro=-0.05)
    p.oculta(0, 53, 18, 4, 0.5)
    p.oculta(-6, 9, 10, 14, 0.4)
    return p


def _abrigo(nombre, mat, tronco, mujer, vivo):
    """Abrigo cruzado con solapa y cinturón; el faldón va aparte."""
    p = Pieza(nombre, *MARCO)
    m = p.forma(tronco, mat, bisel=0.6)
    k = -1.0 if mujer else 0.0
    pliegues(p, m, mat, [(-12 - k * 2, 22), (-5, 27)], [(-10, 32), (-2, 36)], [(-10, 40), (-4, 43)], [(13, 26), (8, 34)], [(11, 38), (6, 43)])
    # cruce
    costura(p, m, [(7.6, 14), (8.6, 30), (8.4, 46)])
    p.raya([(7.2, 14), (8.2, 30), (8, 46)], mat[2], 0.5, 0.5, m)
    for y in (22, 31):
        p.tornillo(4.6, y, 0.95)
        p.tornillo(11.6 - (0.4 if mujer else 0), y - 0.6, 0.95)
    # cuello interior y solapas
    p.forma([(-4, -8, 1), (5.8, -9, 1), (8.4, -1, 1), (7.6, 12, 1), (0, 4), (-5, 0, 1)], vivo, tinta=0.6, bisel=0.4)
    s = p.forma([(-11 - k, -5, 1), (-4.6, -8.6, 1), (-1, 0), (7.4, 14.6, 1), (0, 14, 1), (0.6, 10, 1), (-6.4, 8, 1), (-11 - k, 1.6)], mat, tinta=0.7, bisel=0.6, claro=0.1)
    p.forma([(6.6, -8.4, 1), (11.4, -4, 1), (12.6, 3, 1), (13 , 9, 1), (7.8, 14.4, 1), (8, 3)], mat, tinta=0.7, bisel=0.6, claro=0.13)
    p.raya([(-4.4, -7.2), (-0.6, 0.6), (7.2, 14)], CARMIN[1], 0.8, 0.95, s)
    p.oculta(-6, 11, 9, 13, 0.36)
    # cinturón de la misma tela
    ci = p.forma([(-13.4 - k * 2, 44.4, 1), (4, 46, 1), (13.6 + k, 44, 1), (14 + k, 49.6, 1), (4, 51.8, 1), (-13.8 - k * 2, 50, 1)], mat, tinta=0.65, bisel=0.5, claro=-0.12)
    p.forma([(5, 44.6, 1), (10.6, 44.2, 1), (10.8, 51.8, 1), (5.2, 52.2, 1)], ACERO, tinta=0.55, bisel=0.5)
    p.forma([(6.4, 46.4, 1), (9.2, 46.2, 1), (9.4, 50, 1), (6.6, 50.2, 1)], mat, tinta=0.45, sombra_a=0)
    corta(p, 1.4)
    return p


def torso_2():
    return _abrigo("torso_2", tono(TELAS[2]), TRONCO_M, True, tono("#c3c7d2"))


def torso_3():
    p = _abrigo("torso_3", tono(TELAS[3]), TRONCO_H, False, tono("#40303a"))
    b = tono("#7c2734")   # bufanda
    f = p.forma([(-3.6, 2, 1), (3, 3.6, 1), (5, 14), (5.4, 27, 1), (-0.6, 27.6, 1), (-2.6, 14)], b, tinta=0.65, bisel=0.5)
    pliegues(p, f, b, [(-0.4, 8), (1.6, 22)])
    for i in range(4):
        p.raya([(0.4 + i * 1.4, 24.6), (0.4 + i * 1.4, 27)], TINTA, 0.35, 1, f)
    m = p.forma([(-10.6, -4.4), (-3, -8.6), (6, -9), (10.4, -4), (8.6, 2), (0, 5.4), (-8, 3)], b, tinta=0.7, bisel=0.6, claro=0.06)
    pliegues(p, m, b, [(-8.4, -2), (0, 1.4), (8, -1.4)], [(-6, -5.4), (0, -3), (7.6, -5)])
    return p


def torso_4():
    """Mono de taller con cremallera, bolsillos y cinturón de herramientas."""
    p = Pieza("torso_4", *MARCO)
    t = tono(TELAS[4])
    m = p.forma(TRONCO_H, t, bisel=0.6)
    pliegues(p, m, t, [(-14, 22), (-6, 28), (2, 28)], [(-12, 33), (-3, 38)], [(16, 26), (10, 32)], [(-11, 42), (-3, 43)], [(14, 38), (9, 43)])
    costura(p, m, [(-15.6, 11), (-6, 13), (8, 12), (16.8, 10)])
    p.forma([(-3.4, -7.6, 1), (6, -8.4, 1), (8.4, -1, 1), (7.4, 7, 1), (0, 3), (-4.4, 0, 1)], OSCURO, tinta=0.6)
    p.raya([(7.8, 5), (8.6, 28), (8.2, 60)], TINTA, 1.3, 1, m)
    p.raya([(8, 5), (8.8, 28), (8.4, 60)], ACERO[2], 0.45, 0.9, m)
    for x0, x1 in ((-8.4, 1.6), (11.2, 16.4)):
        q = p.forma([(x0, 15, 1), (x1, 15.2, 1), (x1, 24, 1), ((x0 + x1) / 2, 25.4), (x0, 24, 1)], t, tinta=0.5, bisel=0.4, claro=0.07, sombra_a=0.2)
        costura(p, q, [(x0, 18), ((x0 + x1) / 2, 19.4), (x1, 18)])
    p.raya([(-7.2, 12.6), (0.6, 12.8)], CARMIN[1], 1.6, 1, m)
    p.forma([(-10.6, -5, 1), (-4.4, -7.6, 1), (-0.6, 1), (7.4, 8.6, 1), (0, 9), (-9.4, 3, 1)], t, tinta=0.65, bisel=0.5, claro=0.1)
    p.forma([(6.6, -7.6, 1), (12, -3.6, 1), (12.4, 3.4, 1), (8, 8.6, 1), (8.2, 1)], t, tinta=0.65, bisel=0.5, claro=0.13)
    ci = p.forma([(-14.4, 45.6, 1), (4, 47.4, 1), (15.2, 45.2, 1), (15.4, 51, 1), (4, 53.6, 1), (-14.6, 51.6, 1)], CUERO, tinta=0.65, bisel=0.5, claro=0.06)
    p.forma([(6, 46.4, 1), (11.4, 45.6, 1), (11.6, 52, 1), (6.2, 53, 1)], ACERO, tinta=0.55, bisel=0.5)
    bl = p.forma([(-13.4, 48, 1), (-3.6, 49, 1), (-3.8, 60, 1), (-8.6, 62), (-13.8, 59.4, 1)], CUERO, tinta=0.6, bisel=0.6, claro=0.12)
    p.raya([(-13.4, 52.4), (-3.8, 53.4)], TINTA, 0.5, 1, bl)
    p.forma([(-11.4, 40, 1), (-9.2, 40, 1), (-9, 49.4, 1), (-11.4, 49.2, 1)], ACERO, tinta=0.5, bisel=0.4)
    p.forma([(-7.6, 42, 1), (-5.4, 42, 1), (-5.2, 49.6, 1), (-7.6, 49.6, 1)], CARMIN, tinta=0.5, bisel=0.4)
    p.oculta(-6, 9, 10, 14, 0.4)
    return p


def torso_5():
    """Túnica entallada con faja carmín y chal cruzado."""
    p = Pieza("torso_5", *MARCO)
    t, ch = tono(TELAS[5]), tono("#4d4a60")
    m = p.forma(TRONCO_M, t, bisel=0.5)
    pliegues(p, m, t, [(-10, 24), (-5, 30)], [(13, 26), (8, 33)], [(-8, 33), (-2, 37)], [(4, 24), (5.4, 36)])
    r = recorte(p, TRONCO_M)
    f = p.forma([(-10.6, 37, 1), (4, 38.6, 1), (11.4, 36.6, 1), (13.4, 46, 1), (4, 48.6, 1), (-13, 47, 1)], CARMIN, tinta=0.65, bisel=0.5, claro=-0.06, recorta=r)
    pliegues(p, f, CARMIN, [(-10.4, 41), (3, 42.4), (11.8, 40)], [(-11.8, 44.4), (3, 45.6), (12.4, 43.4)])
    p.forma([(-13, 47, 1), (4, 48.8, 1), (13.6, 46.4, 1), (16, 62, 1), (3, 65, 1), (-14.6, 62, 1)], t, tinta=0, claro=-0.04, sombra_a=0.3, recorta=r)
    p.raya([(-13, 47.2), (4, 49), (13.6, 46.6)], TINTA, 0.6)
    # chal: rodea el cuello y cae cruzado por delante
    s2 = p.forma([(6, -7, 1), (12.4, -4), (14.4, 4), (9, 14), (1, 24, 1), (0, 17, 1), (6, 8)], ch, tinta=0.7, bisel=0.5, claro=0.08)
    s = p.forma([(-10.6, -5.4), (-3, -8.4), (0, 0), (7, 11), (14.8, 24, 1), (13.4, 33, 1), (4, 24), (-7, 12), (-13.6, 5)], ch, tinta=0.75, bisel=0.6)
    pliegues(p, s, ch, [(-9, -2), (-2, 8), (12.4, 28)], [(-10.6, 2), (-3, 12), (6, 21)], [(-4, -5), (3, 7), (11, 19)])
    p.raya([(-13, 5.6), (-6.8, 13), (4.2, 24.6), (13.2, 32)], CARMIN[1], 0.8, 0.9, s)
    p.tornillo(4.6, 15.4, 1.3)
    corta(p, -2.4)
    p.oculta(-7, 12, 8, 12, 0.3)
    return p


# ---------------------------------------------------------------- faldones (los deforma el juego)

def _falda(nombre, mat, largo, abierta, orla):
    p = Pieza(nombre, 0, 0, 44, largo, (22, 0), (22, largo))
    pts = [(9, 0.6, 1), (35, 0.6, 1), (43.2, largo - 1.4, 1), (30, largo - 0.6), (14, largo - 0.6), (0.8, largo - 1.4, 1)]
    m = p.forma(pts, mat, bisel=0.5)
    # caída irregular: cada pliegue nace a su altura, de abajo arriba
    for k, y0, g in (((0.16, 0.5, 2.0), (0.52, 0.34, 2.4), (0.9, 0.56, 1.8)) if abierta else ((0.12, 0.42, 1.8), (0.34, 0.2, 2.2), (0.55, 0.5, 1.8), (0.74, 0.12, 2.4), (0.92, 0.45, 1.8))):
        x0, x1, y0 = 9 + 26 * k, 1 + 42 * k, y0 * largo
        pliegues(p, m, mat, [g, (x1, largo + 0.5), (x0 + (x1 - x0) * y0 / largo, y0)])
    if orla is not None:
        p.raya([(1, largo - 5), (22, largo - 3.6), (43, largo - 5)], orla, 1.2, 0.95, m)
    if abierta:
        p.raya([(28.6, 0), (32.4, largo)], TINTA, 0.9, 1, m)
        p.raya([(27.8, 0), (31.4, largo)], mat[2], 0.5, 0.7, m)
    p.oculta(22, 0, 24, 7, 0.4)
    return p


def falda_2():
    return _falda("falda_2", tono(TELAS[2]), 50, True, None)


def falda_3():
    return _falda("falda_3", tono(TELAS[3]), 46, True, None)


def falda_5():
    return _falda("falda_5", tono(TELAS[5]), 56, False, CARMIN[1])


# ---------------------------------------------------------------- miembros (los tiñe el juego)

def brazo():
    p = Pieza("upper_arm", -13, -14, 13, 42, (0, 0), (0, 32))
    m = miembro(p, [(-7.4, -3), (-1, -8.4), (6, -5), (8, 5), (7.4, 17), (6.6, 26)] + aro(32, 6.2, 0, 180) + [(-6.4, 26), (-7, 17), (-8, 7)], NEUTRA, None, 30)
    pliegues(p, m, NEUTRA, [(-6.6, 3), (-1, 6.6), (4, 5.6)], [(-6.8, 17), (0, 20.4)], [(6.8, 23), (1, 26.6), (-3, 26)])
    costura(p, m, [(-4.6, -5), (-3.6, 2), (-7, 8)])
    return p


def antebrazo():
    """Manga larga con puño; la mano va aparte."""
    p = Pieza("forearm", -12, -11, 12, 32, (0, 0), (0, 30))
    m = miembro(p, aro(0, 6.2, 180, 360) + [(6.8, 6), (6, 16), (5.2, 23.4, 1), (-4.8, 23.4, 1), (-6, 14), (-6.8, 6)], NEUTRA, 2, funde=True)
    pliegues(p, m, NEUTRA, [(-6, 0), (0, 3), (4, 2)], [(-6.6, 7), (1, 10.4)], [(6.2, 13), (0, 17), (-4, 16.4)])
    p.forma([(-5.4, 20, 1), (5.6, 20, 1), (5.4, 25.4, 1), (-5.2, 25.4, 1)], NEUTRA, tinta=0.6, bisel=0.5, claro=-0.1)
    return p


def antebrazo_piel():
    """Manga remangada: solo el antebrazo desnudo, en piel."""
    p = Pieza("forearm_piel", -12, -11, 12, 32, (0, 0), (0, 30))
    m = p.forma([(-5, -3), (0, -6), (5, -3), (6, 5), (4.6, 15), (3.4, 25, 1), (-3.2, 25, 1), (-4.4, 14), (-5.6, 5)], PIEL, bisel=0.4)
    p.raya([(-2.4, 6), (-1, 14), (-1.4, 21)], PIEL[0], 0.7, 0.6, m, 0.15)
    return p


def remangue():
    p = Pieza("remangue", -12, -11, 12, 32, (0, 0), (0, 30))
    m = miembro(p, aro(0, 6.2, 180, 360) + [(7.4, 4), (7.6, 8.4, 1), (0, 10), (-7.2, 8.4, 1), (-7.2, 4)], NEUTRA, 1, funde=True)
    pliegues(p, m, NEUTRA, [(-7, 4), (0, 6), (7.2, 4)], [(-5, 0), (1, 1.6)])
    return p


def tapa():
    """Disco de tinta bajo codos y rodillas: el canto que las mangas no llevan."""
    p = Pieza("tapa", -8, -8, 8, 8, (0, 0), (0, 6))
    p.pinta(p.mascara([(6 * math.cos(i * math.pi / 24), 6 * math.sin(i * math.pi / 24)) for i in range(48)]), TINTA)
    return p


def mano():
    """Mano suelta, con los dedos algo recogidos."""
    p = Pieza("mano", -10, 18, 12, 42, (0, 0), (0, 30))
    m = p.forma([(-3, 22, 1), (3, 22, 1), (4.2, 26.6), (4.3, 31), (3.2, 35.4), (0.4, 38.2), (-2.4, 37), (-3.9, 32), (-3.9, 27)], PIEL, tinta=0.62, bisel=0.4)
    for x in (-1.7, 0.4, 2.2):
        p.raya([(x, 32), (x - 0.4, 36.8)], TINTA, 0.38, 0.8, m)
    p.forma([(2, 25.4), (5.2, 27.4), (6, 31.2), (4.7, 33.8), (3.1, 31.8), (2.2, 28.8)], PIEL, tinta=0.5, bisel=0.4, claro=0.05, sombra_a=0.3)
    return p


def muslo():
    p = Pieza("thigh", -16, -16, 16, 57, (0, 0), (0, 45))
    m = miembro(p, [(-11.6, -4), (-5, -12), (5, -12.6), (11.4, -5), (12, 7), (10.4, 21), (8.6, 34)] + aro(45, 7.6, 0, 180) + [(-8.4, 34), (-9.6, 24), (-11.4, 12)], NEUTRA, None, 43, funde=True, claro=-0.05)
    pliegues(p, m, NEUTRA, [(-9, 4), (0, 9), (8, 6)], [(-9.6, 18), (-3, 23)], [(9.6, 27), (3, 32), (-3, 31.6)], [(-7.4, 38), (0, 41)])
    costura(p, m, [(1.4, -8), (2.6, 14), (1, 34), (0.6, 50)])
    p.oculta(0, -3, 16, 13, 0.4)
    return p


def espinilla():
    p = Pieza("shin", -14, -13, 14, 46, (0, 0), (0, 44))
    m = miembro(p, aro(0, 7.6, 180, 360) + [(8, 6), (7.4, 20), (7.2, 32), (7.8, 40, 1), (-7.4, 40, 1), (-7, 32), (-8.6, 17), (-8.2, 7)], NEUTRA, 2, claro=-0.05)
    pliegues(p, m, NEUTRA, [(-7.8, 9), (0, 13)], [(7, 24), (0, 29), (-5, 28)], [(-6.6, 33), (1, 36.4), (7, 34)])
    p.oculta(0, 41, 11, 5, 0.4)
    return p


def bota():
    p = Pieza("boot", -13, -18, 22, 4, (0, -10), (0, 0))
    cu = [hx("#17141a"), hx("#37313a"), hx("#65596a")]
    b = p.forma([(-4.8, -13.6, 1), (5, -13.6, 1), (6.6, -9.6), (12.6, -7), (18, -3), (18.4, 0, 1), (-9, 0, 1), (-9.4, -5.6), (-6.6, -9.4)], cu, bisel=0.6, claro=0.05)
    costura(p, b, [(-7, -8.6), (0, -7), (6.6, -9.6)])
    costura(p, b, [(11, -7.4), (12.4, -1)])
    for i in range(3):
        p.raya([(3.4 + i * 1.7, -12.6 + i * 1.9), (6.6 + i * 1.5, -13 + i * 1.9)], TINTA, 0.5, 1, b)
    p.oculta(0, -16, 9, 4, 0.5)
    p.forma([(-9.8, -1.8, 1), (19, -1.8, 1), (18.8, 0.9, 1), (-9.6, 0.9, 1)], CUERO, tinta=0.5)
    return p


def carpeta():
    """Fichas contra el pecho: la colaboradora del registro."""
    p = Pieza("carpeta", -13, -13, 13, 13, (0, 0), (0, 10))
    p.forma([(-9.6, -11, 1), (8.6, -11.6, 1), (9.4, 10, 1), (-9, 10.6, 1)], tono("#c9ccd6"), tinta=0.6)
    m = p.forma([(-10.6, -9.6, 1), (7.4, -10.4, 1), (8.4, 11, 1), (-10, 11.6, 1)], tono("#343c4b"), tinta=0.7, bisel=0.6, claro=0.05)
    p.forma([(-6.6, -5, 1), (3.4, -5.4, 1), (3.6, 0, 1), (-6.4, 0.4, 1)], tono("#c9ccd6"), tinta=0.4, sombra_a=0)
    p.raya([(-5, -3.4), (2, -3.6)], TINTA, 0.4)
    p.raya([(-5, -1.6), (0, -1.8)], TINTA, 0.4)
    p.raya([(5.6, -10), (6.4, 11)], CARMIN[1], 1.0, 1, m)
    return p


SITIO = (-44, -52, 44, 52, (0, 0), (0, 40))


def taburete():
    """Taburete del comedor (pelvis en 0,0; suelo en y=48)."""
    p = Pieza("taburete", *SITIO)
    for x in (-11, 11):
        p.forma([(x * 0.7 - 2, 14, 1), (x * 0.7 + 2, 14, 1), (x + 2, 48, 1), (x - 2, 48, 1)], ACERO, tinta=0.6, bisel=0.4, claro=-0.2)
    p.raya([(-9, 34), (9, 34)], TINTA, 2.6)
    p.raya([(-9, 34), (9, 34)], ACERO[1], 1.4)
    p.forma([(-15, 9), (0, 7), (15, 9), (16, 13), (13, 17, 1), (-13, 17, 1), (-16, 13)], CARMIN, tinta=0.8, bisel=0.7, claro=-0.08)
    return p


def mesa():
    """Mesa para dos, con sus cuencos."""
    p = Pieza("mesa", *SITIO)
    p.forma([(-3.4, -16, 1), (3.4, -16, 1), (3, 42, 1), (-3, 42, 1)], ACERO, tinta=0.7, bisel=0.5, claro=-0.15)
    p.forma([(-17, 48, 1), (-14, 43), (0, 40), (14, 43), (17, 48, 1)], ACERO, tinta=0.7, bisel=0.6, claro=-0.15)
    for x in (-17, 17):
        c = p.forma([(x - 9, -31, 1), (x + 9, -31, 1), (x + 6, -23.6), (x + 3, -22, 1), (x - 3, -22, 1), (x - 6, -23.6)], tono("#c9ccd6"), tinta=0.7, bisel=0.6)
        p.raya([(x - 8, -29), (x + 8, -29)], CARMIN[1], 1.1, 1, c)
    p.forma([(-3, -35, 1), (3, -35, 1), (3.6, -22, 1), (-3.6, -22, 1)], ACERO, tinta=0.6, bisel=0.5, claro=0.1)
    p.forma([(-32, -22, 1), (32, -22, 1), (33, -18, 1), (30, -15, 1), (-30, -15, 1), (-33, -18, 1)], tono("#6a4f42"), tinta=0.8, bisel=0.7)
    return p


def taza():
    p = Pieza("taza", -8, -9, 8, 9, (0, 0), (0, 6))
    p.forma([(-4.4, -6, 1), (4.4, -6, 1), (3.6, 5, 1), (-3.6, 5, 1)], tono("#c9ccd6"), tinta=0.7, bisel=0.5)
    p.raya([(-4, -3), (4, -3)], CARMIN[1], 1.1)
    return p


def cuchara():
    p = Pieza("cuchara", -4, -4, 20, 6, (0, 0), (10, 0))
    p.raya([(0, 0), (12, 1)], TINTA, 2.4)
    p.raya([(0, 0), (12, 1)], hx("#dfe5ea"), 1.2)
    p.forma([(11, -1), (15, -1.4), (17.4, 1), (15, 3), (11, 2.6)], tono("#c9ccd6"), tinta=0.5)
    return p


PIEZAS = [cara_h, cara_m, cara_v, oreja_k, oreja, pelo_0, pelo_1, pelo_2, pelo_3, pelo_4, pelo_5, tocado_0, tocado_4,
          torso_0, torso_1, torso_2, torso_3, torso_4, torso_5, falda_2, falda_3, falda_5,
          brazo, antebrazo, antebrazo_piel, remangue, mano, tapa, muslo, espinilla, bota, carpeta,
          taburete, mesa, taza, cuchara]


def _hace(i):
    p = PIEZAS[i]()
    p.guarda()
    p.C = p.A = None
    return p


def _tinte(im, k):
    a = np.asarray(im, np.float32)
    a = a * np.array(list(k) + [1.0], np.float32)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def _hoja(pz, salida):
    W = Image.new("RGBA", (1920, 1420), (70, 78, 94, 255))
    piel, pelo = hx("#c4566e") * 1.2, np.array([0.3, 0.29, 0.36])
    for i in range(6):
        h = Image.new("RGBA", pz["cara_h"].im.size)
        h.alpha_composite(_tinte(pz["cara_" + "mhmvhm"[i]].im, piel))
        h.alpha_composite(_tinte(pz["pelo_%d" % i].im, pelo if i != 3 else np.array([0.8, 0.8, 0.86])))
        h.alpha_composite(_tinte(pz["oreja_k"].im, piel))
        if "tocado_%d" % i in pz:
            h.alpha_composite(pz["tocado_%d" % i].im)
        W.alpha_composite(h.resize((h.width * 13 // 10, h.height * 13 // 10), Image.LANCZOS), (10 + i * 316, 0))
        W.alpha_composite(pz["torso_%d" % i].im, (20 + i * 316, 350))
    x = 6
    for n in ("falda_2", "falda_3", "falda_5", "upper_arm", "forearm", "forearm_piel", "remangue", "mano", "thigh", "shin", "boot", "carpeta"):
        im = pz[n].im
        if n in ("forearm_piel", "mano"):
            im = _tinte(im, piel)
        W.alpha_composite(im, (x, 1000))
        x += im.width + 4
    W.convert("RGB").save(salida)


def main():
    os.makedirs(B.SALIDA, exist_ok=True)
    with Pool(min(6, os.cpu_count() or 2)) as grupo:
        pz = {p.nombre: p for p in grupo.map(_hace, range(len(PIEZAS)), 1)}
    B.escribe_anclas(SCRIPT, "PiezasVecinos", "vecinos", "vecinos_piezas.py", pz)
    print(len(pz), "piezas")
    if "--hoja" in sys.argv:
        _hoja(pz, sys.argv[sys.argv.index("--hoja") + 1])


if __name__ == "__main__":
    main()
