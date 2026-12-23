"""Piezas PNG de los Linternas anónimos de Oa (`LinternaRig`): nueve especies con el uniforme del Cuerpo.

Uso:  python herramientas/cuerpo_piezas.py [--hoja salida.png]
Salida: assets/art/cuerpo/<pieza>.png y las anclas en scripts/piezas_cuerpo.gd
(no editar ese script a mano: se regenera).

Mismo trazo que `vecinos_piezas.py`. La piel (`cara_X`, brazos desnudos) y los rasgos (`rasgo_X`: cresta,
branquias, hojas...) van en gris claro y el juego los tiñe; antifaz, ojos y uniforme llevan su color.
Uniforme: verde y negro con el emblema, guantes blancos y botas verdes. Cortes: clásico, entallado,
sin mangas, túnica y coraza.
"""
import math
import os
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image

import soldado_piezas as B
import vecinos_piezas as V
from soldado_piezas import Q, TINTA, Pieza, hx
from vecinos_piezas import HOMBRE, MUJER, NEUTRA, PIEL, TRONCO_H, TRONCO_M, aro, corta, costura, miembro, pliegues, recorte

B.SALIDA = os.path.join(B.AQUI, "..", "assets", "art", "cuerpo")
SCRIPT = os.path.join(B.AQUI, "..", "scripts", "piezas_cuerpo.gd")

VERDE = [hx("#0f3f22"), hx("#23803f"), hx("#55c078")]
VERDE_OSC = [hx("#0a2716"), hx("#185a2d"), hx("#35934f")]
NEGRO = [hx("#0d1013"), hx("#22272d"), hx("#454e57")]
BLANCO = [hx("#7d8b92"), hx("#d5dedd"), hx("#ffffff")]
LUZ = hx("#8dffb0")
CLARO = np.array([1, 1, 1], np.float32)

ESPECIES = ["escamado", "pez", "velada", "roca", "anciano", "insecto", "felino", "vegetal", "anfibio"]
CAB = (-38, -38, 30, 30, (0, 0), (0, 14.5))


# ---------------------------------------------------------------- cabezas

def cuello(p, w0=7.6, w1=9.6):
    p.forma([(-w0, 0, 1), (4, 5, 1), (w0 - 1, 15), (w1 - 1.6, 28, 1), (-w1, 28, 1), (-w0, 14)], PIEL, claro=-0.1)
    p.oculta(2, 13, 11, 6, 0.55)


def sombra(p, m, pts, k=0.4, b=0.8):
    p.pinta(p.mascara(pts, blur=b) * k * m, PIEL[0], True)


def ojo(p, m, x, y, k=1.0):
    p.pinta(p.mascara([(x - 2.2 * k, y + 0.5 * k), (x - 0.4 * k, y - 1.1 * k), (x + 2.2 * k, y - 0.3 * k), (x + 1.6 * k, y + 1.0 * k), (x - 0.6 * k, y + 1.2 * k)]), CLARO, True)
    p.pinta(p.mascara([(x - 0.1 * k, y - 1 * k), (x + 1.6 * k, y - 0.6 * k), (x + 1.4 * k, y + 1 * k), (x, y + 1.1 * k)]), TINTA, True)
    p.raya([(x - 2.6 * k, y + 0.4 * k), (x - 0.4 * k, y - 1.4 * k), (x + 2.5 * k, y - 0.5 * k)], TINTA, 0.8)


def elipse(x, y, rx, ry, giro=0.0, n=28):
    c, s = math.cos(giro), math.sin(giro)
    return [(x + rx * math.cos(a) * c - ry * math.sin(a) * s, y + rx * math.cos(a) * s + ry * math.sin(a) * c) for a in np.linspace(0, math.tau, n, endpoint=False)]


def cara_escamado():
    p = Pieza("cara_escamado", *CAB)
    cuello(p, 8.6, 11)
    m = p.forma([(-12.4, -3), (-9, -11.4), (0, -14.4), (8, -11.6), (12, -6.4), (17.4, -2.6), (20.6, 2), (19.4, 6), (13.4, 8.4), (10, 12.4), (3, 13.4), (-3, 9.6), (-6, 4), (-10, 5)], PIEL, bisel=0.5, claro=0.05)
    sombra(p, m, [(6, -5), (12, -4), (11, -0.5), (6, 0)], 0.5)
    sombra(p, m, [(2, 6.4), (10, 7), (9, 12), (3, 12)], 0.5)
    p.raya([(20, 4), (14, 5.6), (8.4, 5), (5, 3)], TINTA, 0.8)
    p.raya([(18.6, 0.2), (17.6, 0.9)], TINTA, 0.9)
    for x, y in ((-7, -5), (-4, -9), (0, -5.4), (-3.4, -1), (1, -10.4), (-8, 0), (1, 1.6), (4.4, 8.6), (0.6, 7), (15, 0.6), (13, 3)):   # escamas
        p.raya([(x - 1.3, y - 0.6), (x, y + 0.7), (x + 1.3, y - 0.6)], PIEL[0], 0.5, 0.85, m)
    p.raya([(5, -6.6), (9.4, -7.6), (13, -4.8)], PIEL[2], 1.2, 0.8, m, 0.2)
    return p


def rasgo_escamado():
    """Gorguera de púas unidas por membrana."""
    p = Pieza("rasgo_escamado", *CAB)
    pts, nerv = [(7, -11, 1)], []
    for i in range(8):
        a = math.radians(-58 - i * 19)
        r = 29 - 1.1 * i
        pts.append((-1 + r * math.cos(a), -1 + r * math.sin(a), 1))
        nerv.append([(-1 + 11 * math.cos(a), -1 + 11 * math.sin(a)), (-1 + (r - 1) * math.cos(a), -1 + (r - 1) * math.sin(a))])
        if i < 7:
            b = a - math.radians(9.5)
            pts.append((-1 + (r - 7) * math.cos(b), -1 + (r - 7) * math.sin(b)))
    pts.append((-6, 6, 1))
    m = p.forma(pts, NEUTRA, bisel=0.5)
    for q in nerv:
        p.raya([(x + 0.8, y + 0.3) for x, y in q], NEUTRA[2], 0.6, 0.7, m)
        p.raya(q, NEUTRA[0] * 0.6, 0.9, 1, m)
    p.oculta(0, -1, 18, 17, 0.5)
    return p


def _antifaz(nombre, pts, x, y, k=1.0):
    """Antifaz verde con el ojo en blanco, como el de Hal."""
    p = Pieza(nombre, *CAB)
    m = p.forma(pts, VERDE, tinta=0.6, bisel=0.4, claro=0.1)
    p.pinta(p.mascara([(x - 2.4 * k, y + 0.8 * k), (x - 0.6 * k, y - 1.2 * k), (x + 2.4 * k, y - 0.4 * k), (x + 1.4 * k, y + 1.1 * k)]), CLARO, True)
    p.raya([(x - 2.8 * k, y + 0.7 * k), (x - 0.6 * k, y - 1.5 * k), (x + 2.7 * k, y - 0.6 * k)], TINTA, 0.7, 1, m)
    return p


def capa_escamado():
    return _antifaz("capa_escamado", [(2, -3.4), (5.4, -7.6), (11, -6.6), (15, -3.4, 1), (12.4, 0.4), (7, 1.6), (3, -0.4)], 8.6, -3.2, 1.05)


def cara_pez():
    p = Pieza("cara_pez", *CAB)
    cuello(p, 8, 10)
    m = p.forma([(-12.4, 0), (-10.4, -9), (-2, -14), (7, -13), (13, -8), (15.6, -2.6), (18.4, 1.4), (17.6, 4), (18, 6.4), (14.4, 9.6), (9, 12), (2, 12.4), (-4, 10), (-9, 6)], PIEL, bisel=0.5, claro=0.05)
    sombra(p, m, [(4, 6), (13, 7), (11, 12), (3, 12)], 0.4)
    p.raya([(18, 3.8), (14, 4.6), (11.4, 6.6)], TINTA, 0.8)
    p.raya([(17.8, 5.6), (14.6, 6.4)], PIEL[0], 0.8, 0.8, m)
    for i in range(3):   # agallas
        x = -1.4 - i * 2.6
        p.raya([(x + 0.9, 0.4), (x - 0.6, 4.4), (x + 1.2, 8.4)], PIEL[2], 0.5, 0.7, m)
        p.raya([(x, 0.4), (x - 1.5, 4.4), (x + 0.3, 8.4)], TINTA, 0.8, 1, m)
    for x, y in ((-6, -6), (-2, -9.4), (2.4, -11), (-8, -2), (1.4, -6.6)):
        p.pinta(p.mascara(elipse(x, y, 0.9, 0.7)) * 0.7, PIEL[0], True)
    p.forma(elipse(7.6, -3.4, 4.2, 4.2), PIEL, tinta=0.6, claro=0.1, sombra_a=0.3)
    p.pinta(p.mascara(elipse(8, -3.4, 3, 3)), CLARO, True)
    p.pinta(p.mascara(elipse(8.7, -3.3, 1.7, 1.9)), TINTA, True)
    p.pinta(p.mascara(elipse(9.3, -4.2, 0.55, 0.55)), CLARO, True)
    return p


def rasgo_pez():
    p = Pieza("rasgo_pez", *CAB)
    m = p.forma([(6, -12, 1), (3, -18.6), (-4, -21.4, 1), (-6.4, -18), (-11, -18.4, 1), (-11.4, -13.6), (-15.6, -11.4, 1), (-14, -7), (-17, -2.4, 1), (-12, 0, 1), (-9, -8), (-2, -12)], NEUTRA, bisel=0.4)
    for q in ([(0, -13), (-3.6, -20)], [(-5, -11.6), (-10.4, -17.4)], [(-9, -8), (-15, -11)], [(-11, -4), (-16, -3)]):
        p.raya(q, NEUTRA[0] * 0.6, 0.7, 1, m)
    return p


def capa_pez():
    """Escafandra: respira agua."""
    p = Pieza("capa_pez", *CAB)
    esf = elipse(0.6, -2.4, 22.4, 22.4, n=60)
    m = p.mascara(esf)
    Y, X = np.mgrid[0:p.h, 0:p.w].astype(np.float32) / Q
    d = np.sqrt(((X + p.o[0] - 0.6) / 22.4) ** 2 + ((Y + p.o[1] + 2.4) / 22.4) ** 2)
    p.A = m * (0.1 + 0.42 * np.clip((d - 0.62) / 0.38, 0, 1) ** 2)
    p.C[:] = hx("#8fe6e0")
    nivel = p.mascara([(-24, -13.5), (-8, -14.6), (8, -13), (24, -14), (24, 24), (-24, 24)]) * m   # agua hasta arriba, casi
    p.A = np.maximum(p.A, nivel * 0.2)
    p.pinta(p.mascara([(-20, -13.4), (-8, -14.6), (8, -13), (19.4, -14)], 0.7, False) * m * 0.8, CLARO)
    p.pinta(p.mascara(esf, 0.95), hx("#1c4a46"))
    p.pinta(p.mascara([(-15.4, -11), (-10.6, -17), (-4, -20.4)], 2.0, False, 0.12) * 0.85, CLARO)
    p.pinta(p.mascara([(18.4, 5), (15, 11.6)], 1.2, False, 0.12) * 0.6, CLARO)
    for x, y, r in ((13.6, -8, 1.1), (15, -11.4, 0.7), (12, -5, 0.6)):
        p.pinta(p.mascara(elipse(x, y, r, r), 0.35) * 0.9, CLARO)
    p.forma([(-15.6, 14.4, 1), (0, 18.4), (16.4, 14.4, 1), (17.4, 20, 1), (0, 24.6), (-16.6, 20, 1)], BLANCO, tinta=0.7, bisel=0.6, claro=-0.1)
    p.raya([(-16, 18.4), (0, 22.6), (16.6, 18.4)], VERDE[1], 1.3)
    return p


def cara_velada():
    p = Pieza("cara_velada", *CAB)
    cuello(p, 6, 8)
    m = p.forma(MUJER, PIEL, bisel=0.4, claro=0.08)
    sombra(p, m, [(2, 5.6), (7.6, 6.4), (8.6, 11), (3, 10.6)], 0.25, 0.9)
    p.raya([(5.4, 2.8), (8.6, 1.8)], PIEL[2], 1.3, 0.6, m, 0.5)
    p.raya([(12.2, 2.4), (11, 3.6), (12, 4.2)], TINTA, 0.45, 0.9)
    p.pinta(p.mascara([(9.4, 7.4), (12, 6.2), (13.6, 6.9), (13.4, 9.4), (11.4, 9.8)], blur=0.15) * 0.45 * m, hx("#3a2a66"), True)
    p.raya([(9, 7.9), (13.2, 8.1)], TINTA, 0.5)
    for i, (x, y) in enumerate(((9.4, -9.6), (6.6, -11), (3.6, -11.6))):   # marcas de la frente
        p.pinta(p.mascara(elipse(x, y, 0.8 - 0.1 * i, 1.0 - 0.1 * i)), CLARO, True)
    return p


def rasgo_velada():
    """Velos del cráneo, peinados hacia atrás en tres hojas."""
    p = Pieza("rasgo_velada", *CAB)
    for pts, cl, q in (([(-6, 2, 1), (-14, 3), (-20, 9), (-24.6, 19, 1), (-14, 14.6), (-7, 9), (-4, 4, 1)], -0.12, [(-7, 5), (-14, 8), (-21, 15.6)]),
                       ([(-4, -4, 1), (-13, -7), (-23, -4), (-32, 5.4, 1), (-20.6, 4.6), (-11, 4), (-5, 2, 1)], -0.02, [(-7, -1), (-17, -1.4), (-27, 2.6)]),
                       ([(10.4, -10, 1), (5, -17.4), (-5, -20.6), (-18, -19), (-31, -10, 1), (-19, -9.4), (-9, -6), (-4, -1), (-2, -6), (4, -10)], 0.06, [(5, -13), (-6, -14.6), (-24, -12)])):
        m = p.forma(pts, NEUTRA, bisel=0.6, claro=cl)
        pliegues(p, m, NEUTRA, [2.0, *q])
    return p


def capa_velada():
    return _antifaz("capa_velada", [(-1, -1.6), (4, -5.4), (9, -5.6), (12.4, -3.4, 1), (11.4, 0.2), (7, 0.8), (2.4, 0.6)], 8.2, -2.0, 0.95)


def cara_roca():
    p = Pieza("cara_roca", *CAB)
    p.forma([(-13, 0, 1), (6, 4, 1), (12, 16, 1), (15, 28, 1), (-16, 28, 1), (-13, 14, 1)], PIEL, claro=-0.12, bisel=0.8)
    p.oculta(2, 14, 14, 7, 0.55)
    m = p.forma([(-14, -5, 1), (-10, -14, 1), (2, -16.6, 1), (12, -12.6, 1), (15.6, -7, 1), (13.6, -2.4, 1), (17.4, 1.6, 1), (15, 4.8, 1), (16.8, 10, 1), (12, 16.4, 1), (1, 15.4, 1), (-7, 10, 1), (-12, 6, 1)], PIEL, bisel=1.0, claro=0.04)
    p.forma([(-1, -7.6, 1), (8, -9.6, 1), (16, -8, 1), (15.4, -4.6, 1), (6, -4.8, 1), (-1, -4, 1)], PIEL, tinta=0.6, bisel=0.8, claro=0.1)   # ceño
    p.forma([(0, 8, 1), (9, 9.4, 1), (16, 8.8, 1), (16.4, 11, 1), (12, 16, 1), (2, 15, 1)], PIEL, tinta=0.6, bisel=0.8, claro=0.02)   # mandíbula
    for q in ([(-9, -11), (-6, -6), (-8, -1)], [(-6, -6), (-2, -5)], [(3, -16), (4.6, -11.6)], [(-4, 6), (-1, 2), (2, 1)], [(8, 11), (7, 15)], [(-10, 3), (-5, 5)]):
        p.raya([(x + 0.7, y + 0.4) for x, y in q], PIEL[2], 0.5, 0.6, m)
        p.raya(q, TINTA, 0.75, 0.95, m)
    p.raya([(15.6, 6.8), (8, 7.2), (4.6, 6)], TINTA, 1.0)
    return p


def rasgo_roca():
    """Cristales que le crecen en la nuca."""
    p = Pieza("rasgo_roca", *CAB)
    for x, y, a, l, w in ((-8, -10, -128, 17, 4.4), (-12, -3, -158, 15, 4.2), (-2, -13, -104, 13, 3.8), (-12, 4, -186, 12, 3.6)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        q = lambda u, v: (x + c * u - s * v, y + s * u + c * v, 1)
        p.forma([q(-4, -w), q(l * 0.62, -w * 0.9), q(l, 0), q(l * 0.62, w * 0.9), q(-4, w)], NEUTRA, bisel=0.7, claro=0.1)
        p.raya([q(-4, w * 0.2)[:2], q(l * 0.6, w * 0.15)[:2], q(l, 0)[:2]], NEUTRA[0], 0.6, 0.9)
    return p


def capa_roca():
    p = Pieza("capa_roca", *CAB)
    v = [(7, -3.6), (13.8, -4), (13.2, -1.8), (8, -1.2)]
    p.pinta(p.mascara(V.B.curva([(5, -4.6, 1), (14.6, -4.8, 1), (14, -1, 1), (6, -0.4, 1)])), TINTA)
    p.pinta(p.mascara(v), LUZ, True)
    p.raya([(8, -3), (13, -3.4)], CLARO, 0.6)
    return p


CRANEO = [(-14, -6), (-12, -18), (-3, -23), (6, -20), (11, -12), (12.4, -5, 1)] + HOMBRE[6:]


def cara_anciano():
    p = Pieza("cara_anciano", *CAB)
    cuello(p, 7, 9)
    m = p.forma(CRANEO, PIEL, bisel=0.5, claro=0.06)
    sombra(p, m, [(5.4, -4.6), (11.4, -4.4), (11, 0), (6, 0.4)], 0.5, 0.5)
    sombra(p, m, [(1, 4), (6, 3), (8, 10), (2, 12)], 0.4)
    ojo(p, m, 8.4, -1.6, 0.95)
    for q in ([(6, -6.4), (9.6, -7), (12, -5.2)], [(4, -10), (8, -10.8), (11, -9)], [(2, -13.6), (6, -14.6), (9.6, -13)], [(4.6, 1), (3, 2.6), (3.6, 5)], [(6.4, 1.6), (9.6, 1.6)], [(-6, -17), (-2, -14), (-3, -9)], [(-10, -12), (-7, -8), (-8.6, -3)], [(3.4, -1.4), (1.6, -2.4)], [(3.6, 0.2), (1.8, 0.8)]):
        p.raya([(x + 0.4, y + 0.6) for x, y in q], PIEL[2], 0.45, 0.6, m)
        p.raya(q, PIEL[0] * 0.8, 0.65, 1, m)
    for x, y, r in ((-6, -4, 1.5), (-3, -19, 1.3), (1.4, -17.4, 0.9), (-9.6, -8, 1)):
        p.pinta(p.mascara(elipse(x, y, r, r * 0.8), blur=0.15) * 0.5 * m, PIEL[0], True)
    m2 = p.forma([(-2, 4.6), (-5, 1), (-6.4, -3.6), (-2.6, -4.4), (0, -1), (0, 3)], PIEL, tinta=0.6, bisel=0.4, sombra_a=0.3)
    p.raya([(-4.4, -2.4), (-2, -1), (-2, 2.4)], PIEL[0], 0.9, 1, m2)
    return p


def barba_anciano():
    """Zarcillos de la barba: caen sobre el pecho."""
    p = Pieza("barba_anciano", *CAB)
    for i, (x0, y0, x1, y1, x2, y2, w) in enumerate(((0, 9, -3, 17, 0, 25, 2.6), (3, 11, 1.4, 20, 5, 29, 2.9), (6.6, 12, 7, 21, 10, 28.6, 2.9), (10, 11.6, 12, 19, 11, 25.4, 2.6), (12.6, 9.4, 16, 15, 14.4, 21, 2.2))):
        a = [((1 - t) ** 2 * x0 + 2 * t * (1 - t) * x1 + t * t * x2, (1 - t) ** 2 * y0 + 2 * t * (1 - t) * y1 + t * t * y2) for t in np.linspace(0, 1, 9)]
        an = [w * (1 - 0.72 * t) for t in np.linspace(0, 1, 9)]
        m = p.forma([(x - k, y) for (x, y), k in zip(a, an)] + [(a[-1][0], a[-1][1] + 1.2)] + [(x + k, y) for (x, y), k in list(zip(a, an))[::-1]], PIEL, tinta=0.6, bisel=0.5, claro=0.04)
        for (x, y), k in list(zip(a, an))[1:-1:2]:
            p.raya([(x - k, y - 0.4), (x, y + 0.5), (x + k, y - 0.4)], PIEL[0], 0.45, 0.8, m)
    m = p.forma([(-1.4, 7), (3, 8.6), (8, 6.4), (13, 5, 1), (15.4, 8), (13.6, 12.4), (8, 14.4), (2, 13)], PIEL, tinta=0.6, bisel=0.5, claro=0.08)
    p.raya([(8.4, 9.4), (11.4, 8.8), (14.4, 9.2)], TINTA, 0.7, 1, m)
    return p


def cara_insecto():
    p = Pieza("cara_insecto", *CAB)
    p.forma([(-4.6, 0, 1), (4, 2, 1), (4.4, 14), (7, 28, 1), (-8, 28, 1), (-5, 14)], PIEL, claro=-0.12, bisel=0.4)
    for y in (13, 17, 21):
        p.raya([(-6, y), (0, y + 1.6), (6, y)], TINTA, 0.5)
    m = p.forma([(-10.4, -9), (-4, -16), (5, -16.4), (12.6, -11), (14, -3), (12, 5), (10, 12), (6.4, 15.4), (2.6, 11.4), (-3, 4), (-8.6, -1)], PIEL, bisel=0.6, claro=0.05)
    for y, x0, x1 in ((7, 2, 11), (10, 4, 10.4)):
        p.raya([(x0, y), ((x0 + x1) / 2, y + 1), (x1, y)], TINTA, 0.5, 0.9, m)
    p.forma([(7, 12.4, 1), (13.4, 13), (16.4, 17.4, 1), (12, 17), (7.4, 15.6, 1)], PIEL, tinta=0.6, bisel=0.4, claro=0.08)
    p.forma([(2.6, 11, 1), (7.4, 14), (11, 20.4, 1), (6, 18), (2.4, 14, 1)], PIEL, tinta=0.6, bisel=0.4)
    p.raya([(-6, -9), (0, -14), (7, -14)], PIEL[2], 1.0, 0.7, m, 0.2)
    return p


def rasgo_insecto():
    """Antenas."""
    p = Pieza("rasgo_insecto", *CAB)
    for q in ([(4, -14), (3, -24), (-6, -33), (-15, -35)], [(9, -13), (12, -23), (8, -32), (0, -36)]):
        P = B.curva(q, 10)[:31]
        p.pinta(p.mascara(P, 2.7, False), TINTA)
        p.raya(P, NEUTRA[1], 1.4)
        for i in range(3, 28, 4):
            p.raya([P[i], (P[i][0] + 0.01, P[i][1] + 0.6)], TINTA, 1.1)
    return p


def capa_insecto():
    """Ojos compuestos."""
    p = Pieza("capa_insecto", *CAB)
    col = [hx("#062a18"), hx("#12643a"), hx("#4fd08a")]
    e = elipse(5, -5, 6.2, 8.4, 0.35)
    m = p.forma(e, col, bisel=0.4, tinta=0.8, claro=0.05)
    Y, X = np.mgrid[0:p.h, 0:p.w].astype(np.float32) / Q
    t = (np.abs(((X + Y * 0.58) / 1.7) % 1 - 0.5) < 0.1) | (np.abs(((X - Y * 0.58) / 1.7) % 1 - 0.5) < 0.1)
    p.pinta(m * t * 0.55, col[0], True)
    p.pinta(p.mascara(elipse(3.4, -9, 1.6, 2.4, 0.5), blur=0.3) * 0.85, CLARO, True)
    p.pinta(p.mascara(elipse(7.6, -1, 0.8, 1.2, 0.5), blur=0.2) * 0.5, CLARO, True)
    return p


def cara_felino():
    p = Pieza("cara_felino", *CAB)
    cuello(p, 8, 10)
    p.forma([(1, -14, 1), (4.4, -24, 1), (9, -12.6, 1)], PIEL, tinta=0.7, claro=-0.12)
    m = p.forma([(-11.6, -2), (-9, -11), (-1, -15), (7, -12.4), (10.4, -6.4), (15.6, -1), (17.4, 2.4, 1), (15.8, 5.6), (15.4, 9.4), (10.6, 13), (3, 12.6), (-3, 9.4), (-6, 4), (-9, 5)], PIEL, bisel=0.5, claro=0.06)
    p.pinta(p.mascara([(8, 3), (14.6, 1.6), (16.6, 4), (15, 9.6), (10, 12), (6, 9)], blur=0.6) * 0.6 * m, CLARO, True)   # hocico claro
    p.pinta(p.mascara([(14.6, 0.2), (17.6, 1.4), (17, 3.8), (15.2, 3)]), hx("#3a1a22"), True)
    p.raya([(16, 4), (15, 6.6), (10.4, 7.4)], TINTA, 0.7)
    for y in (4, 5.8):
        p.raya([(11, y), (12.2, y + 0.3)], TINTA, 0.5)
    for q in ([(1, -13), (2, -8), (0, -5)], [(-3, -13), (-2, -8), (-4, -4)], [(5.4, -11.6), (6, -8.4)], [(-6, -10), (-6, -5)], [(0, 6), (4, 7), (3, 10)], [(-4, 2), (0, 3)]):   # rayas
        pliegues(p, m, [PIEL[0] * 0.75, PIEL[1], PIEL[1]], [1.8, *q])
    o = p.forma([(-8.6, -10, 1), (-11.4, -24, 1), (-2.4, -20), (1.4, -13.4, 1), (-3, -11)], PIEL, tinta=0.75, bisel=0.5, claro=0.05, sombra_a=0.3)
    p.pinta(p.mascara([(-7, -12), (-9.4, -20.6), (-3.6, -17.6), (-1.4, -13.4)], blur=0.3) * 0.75 * o, PIEL[0], True)
    return p


def rasgo_felino():
    """Melena corta."""
    p = Pieza("rasgo_felino", *CAB)
    m = p.forma([(-2, -16, 1), (-9, -20, 1), (-10.6, -15, 1), (-17, -15.6, 1), (-15.8, -9, 1), (-21, -6.4, 1), (-17, -2, 1), (-21, 3.4, 1), (-15.4, 5.6, 1), (-17, 12, 1), (-10.6, 11.8, 1), (-9.4, 18.6, 1), (-3.6, 14.4, 1), (0, 20, 1), (4, 12, 1), (-2, 4), (-5, -6)], NEUTRA, bisel=0.5)
    pliegues(p, m, NEUTRA, [1.8, (-6, -12), (-14, -13)], [1.8, (-8, -6), (-18, -6)], [1.8, (-8, 1), (-18, 3)], [1.8, (-6, 6), (-14, 10)], [1.6, (-3, 9), (-8, 16)], [1.4, (1, 10), (0, 17)])
    return p


def capa_felino():
    return _antifaz("capa_felino", [(0.4, -3), (4, -7), (9.4, -6.6), (13, -2.4, 1), (10.4, 0.8), (6, 1.4), (2, -0.2)], 7.4, -2.8, 1.05)


def cara_vegetal():
    p = Pieza("cara_vegetal", *CAB)
    cuello(p, 5.8, 8)
    m = p.forma(MUJER, PIEL, bisel=0.4, claro=0.08)
    sombra(p, m, [(5.4, -4.6), (11, -4.2), (10.6, -0.4), (6, 0.2)], 0.4, 0.5)
    ojo(p, m, 8, -1.6, 0.95)
    p.raya([(5, -5.4), (8.4, -6.6), (11.4, -5.2)], PIEL[0] * 0.6, 0.9)
    p.raya([(12.2, 2.4), (11, 3.6), (12, 4.2)], TINTA, 0.45, 0.9)
    p.pinta(p.mascara([(9.4, 7.4), (12, 6.2), (13.6, 6.9), (13.4, 9.4), (11.4, 9.8)], blur=0.15) * 0.5 * m, hx("#28503a"), True)
    p.raya([(9, 7.9), (13.2, 8.1)], TINTA, 0.5)
    for q in ([(-4, 6), (1, 5), (5, 6.6), (6, 9)], [(1, 5), (3, 2.4), (5.6, 2)], [(-1, 14), (0, 20), (3, 25)], [(0, 20), (-4, 23)]):   # nervaduras
        p.raya(q, PIEL[0], 0.55, 0.85)
    return p


def rasgo_vegetal():
    """Melena de hojas, de la nuca a la frente."""
    p = Pieza("rasgo_vegetal", *CAB)
    for x, y, a, l, w in ((-7, 6, 118, 22, 6), (-10, 2, 146, 23, 6.4), (-11, -4, 172, 22, 6.4), (-8, -9, 200, 21, 6.4), (-3, -11, 226, 19, 6), (4, -10, 196, 20, 5.6), (9.6, -8, 214, 18, 5)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        q = lambda u, v: (x + c * u - s * v, y + s * u + c * v)
        m = p.forma([q(0, -1) + (1,), q(l * 0.35, -w), q(l * 0.75, -w * 0.6), q(l, 0) + (1,), q(l * 0.72, w * 0.66), q(l * 0.3, w), q(0, 1) + (1,)], NEUTRA, tinta=0.7, bisel=0.5, claro=0.04)
        p.raya([q(0, 0), q(l * 0.9, 0)], NEUTRA[0] * 0.7, 0.7, 1, m)
        for u in (0.3, 0.5, 0.7):
            for v in (-1, 1):
                p.raya([q(l * u, 0), q(l * (u + 0.13), v * w * 0.6)], NEUTRA[0] * 0.8, 0.4, 0.9, m)
    return p


def cara_anfibio():
    p = Pieza("cara_anfibio", *CAB)
    cuello(p, 8.6, 10.6)
    m = p.forma([(-12, -1), (-9.4, -9.6), (-1, -13), (8, -12), (14, -7), (17, -1), (17.4, 4), (14.6, 8.8), (8, 12.6), (1, 12.8), (-5, 9.6), (-9, 5)], PIEL, bisel=0.5, claro=0.05)
    p.pinta(p.mascara([(-2, 7), (6, 6.4), (16, 4.6), (14, 9), (7, 12.4), (0, 12)], blur=0.6) * 0.55 * m, CLARO, True)   # garganta clara
    p.raya([(17, 3), (10, 5.4), (3, 5), (-1, 2.8)], TINTA, 0.85)
    p.raya([(16.4, -1.6), (15.6, -1)], TINTA, 0.8)
    for x, y, r in ((-6, -5, 1.7), (-2, -9, 1.3), (-8, 1, 1.2), (-2.4, -2, 1), (2, -10.4, 0.9)):
        p.pinta(p.mascara(elipse(x, y, r, r * 0.8), blur=0.12) * 0.7 * m, PIEL[0], True)
    p.forma(elipse(7, -7.6, 6, 6), PIEL, tinta=0.7, bisel=0.4, claro=0.1, sombra_a=0.3)
    return p


def rasgo_anfibio():
    """Branquias externas en pluma."""
    p = Pieza("rasgo_anfibio", *CAB)
    for x, y, a, l in ((-9, -7, 214, 19), (-11, -1, 186, 20), (-9, 5, 156, 18)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        q = lambda u, v: (x + c * u - s * v, y + s * u + c * v)
        for u in np.linspace(0.25, 0.95, 7):
            for v in (-1, 1):
                k = 5.4 * (1.15 - u)
                h = [q(l * u, 0), q(l * u + 3.4, v * k)]
                p.pinta(p.mascara(h, 2.3, False), TINTA)
                p.raya(h, NEUTRA[1], 1.1)
        p.forma([q(-2, -2.6), q(l * 0.5, -1.7), q(l, 0) + (1,), q(l * 0.5, 1.7), q(-2, 2.6)], NEUTRA, tinta=0.65, bisel=0.4, claro=0.08)
    return p


def capa_anfibio():
    p = Pieza("capa_anfibio", *CAB)
    col = [hx("#1c1206"), hx("#57401a"), hx("#c39a4a")]
    p.forma(elipse(7.6, -7.6, 4.5, 4.5), col, tinta=0.6, claro=0.1)
    p.pinta(p.mascara(elipse(8.2, -7.4, 3.3, 1.5)), TINTA, True)
    p.pinta(p.mascara(elipse(6.4, -9.6, 1.0, 0.8)), CLARO, True)
    return p


# ---------------------------------------------------------------- uniformes

MARCO = (-32, -16, 34, 72, (0, 0), (0, 58))
TRONCO_G = [(-11, -5), (8, -7), (18, -2), (24, 9), (23, 24), (18.6, 38), (17, 50), (18, 62, 1), (3, 66, 1), (-17, 62, 1), (-17, 50), (-19, 36), (-23, 20), (-22.4, 7), (-18, -2)]


def emblema(p, x, y, r, m):
    """La linterna del Cuerpo, en escorzo."""
    k = 0.86
    p.pinta(p.mascara(elipse(x, y, r * k + 0.5, r + 0.5)) * m, TINTA, True)
    p.pinta(p.mascara(elipse(x, y, r * k, r)) * m, hx("#eef6f0"), True)
    p.raya(elipse(x, y, r * 0.44 * k, r * 0.44) + elipse(x, y, r * 0.44 * k, r * 0.44)[:1], VERDE[1], r * 0.25, 1, m)
    for s in (-1, 1):
        p.raya([(x - r * 0.52 * k, y + s * r * 0.74), (x + r * 0.52 * k, y + s * r * 0.74)], VERDE[1], r * 0.2, 1, m)


def _cuello_alto(p, d=0.0):
    p.forma([(-8.4 - d, -4, 1), (-7.6 - d, -9.6), (0, -6.4), (8 + d, -10.4, 1), (10.6 + d, -5, 1), (6, 2.4), (0, 4), (-6 - d, 1.4)], VERDE, tinta=0.7, bisel=0.6, claro=0.1)
    p.raya([(-7.4 - d, -7.8), (0, -4.4), (8.6 + d, -8.4)], LUZ, 0.5, 0.5)


def _cinturon(p, x0, x1, y=49.0):
    p.forma([(x0, y - 2.4, 1), (4, y - 0.4, 1), (x1, y - 2.8, 1), (x1 + 0.4, y + 2.6, 1), (4, y + 5, 1), (x0 - 0.4, y + 3, 1)], VERDE_OSC, tinta=0.65, bisel=0.5, claro=0.05)
    p.forma([(4.4, y - 1.8, 1), (10.4, y - 2.4, 1), (11.4, y + 1, 1), (10, y + 4.2, 1), (4.8, y + 4.6, 1), (3.6, y + 1.4, 1)], VERDE, tinta=0.6, bisel=0.5, claro=0.16)
    p.pinta(p.mascara(elipse(7.4, y + 1.2, 1.5, 1.7)), LUZ, True)


def _paneles(p, m, trazos):
    for q in trazos:
        p.raya([(x + 0.6, y + 0.4) for x, y in q], NEGRO[2], 0.4, 0.6, m)
        p.raya(q, TINTA, 0.6, 0.95, m)


def torso_clasico():
    """Verde en hombros y pecho, costados negros."""
    p = Pieza("torso_clasico", *MARCO)
    m = p.forma(TRONCO_H, NEGRO, bisel=0.6)
    r = recorte(p, TRONCO_H)
    _paneles(p, m, [[(-13, 24), (-7, 34), (-9, 46)], [(-15, 14), (-9, 20)]])
    v = p.forma([(-13.6, -1, 1), (-7, -6), (6, -7), (14, -1), (18.6, 9), (18, 22), (14.6, 34, 1), (13.4, 48), (15.6, 64, 1), (-1, 66, 1), (-2.4, 48), (-4, 34, 1), (-9, 24), (-12.6, 12, 1), (-17, 6, 1)], VERDE, bisel=0.7, recorta=r)
    pliegues(p, v, VERDE, [1.6, (-1, 30), (6, 33.6), (13.6, 31)], [1.3, (0, 42), (6, 44.6), (12.6, 42)], [1.4, (-9, 21), (-2, 25.6), (6, 25)], [1.3, (16.6, 20), (11, 25.4)])
    costura(p, v, [(7.4, 24), (8, 46)])
    emblema(p, 7.4, 13.6, 6.6, v)
    _cinturon(p, -13.6, 14.6)
    _cuello_alto(p)
    p.oculta(-6, 9, 9, 13, 0.4)
    return p


def torso_entallado():
    p = Pieza("torso_entallado", *MARCO)
    m = p.forma(TRONCO_M, NEGRO, bisel=0.6)
    r = recorte(p, TRONCO_M)
    _paneles(p, m, [[(-9, 24), (-5, 34), (-8, 46)]])
    v = p.forma([(-11, -1, 1), (-6, -5), (5, -6), (11, -0.6), (15, 8), (18, 18), (13.6, 28), (10.6, 37), (14.6, 52), (16, 64, 1), (0, 66, 1), (-2, 50), (-2, 37), (-6.4, 25), (-10, 12, 1), (-14, 7, 1)], VERDE, bisel=0.7, recorta=r)
    pliegues(p, v, VERDE, [1.6, (-6, 21), (2, 27), (12, 25)], [1.2, (0, 36), (5, 38.4), (9.6, 37)])
    p.raya([(2, 15), (8, 19.6), (14.6, 17)], VERDE[2], 1.0, 0.5, v, 0.3)
    emblema(p, 6.6, 9.6, 5.4, v)
    _cinturon(p, -12.4, 13)
    _cuello_alto(p, -1.4)
    p.oculta(-5, 9, 8, 12, 0.35)
    return p


def torso_chaleco():
    """Sin mangas: chaleco cruzado con hombreras cortas."""
    p = Pieza("torso_chaleco", *MARCO)
    m = p.forma(TRONCO_H, VERDE, bisel=0.7)
    r = recorte(p, TRONCO_H)
    pliegues(p, m, VERDE, [1.5, (-14, 22), (-6, 28), (3, 29)], [1.4, (-11, 34), (-3, 38)], [1.4, (15.6, 24), (9, 31)])
    p.forma([(-14.6, 8, 1), (-9, 14), (-6, 28), (-7, 48, 1), (-15, 48, 1), (-14, 34), (-17, 18)], NEGRO, tinta=0.6, bisel=0.5, recorta=r)
    b = p.forma([(-8, -5, 1), (-1, -7, 1), (17.6, 30, 1), (15, 40, 1), (8, 30, 1)], NEGRO, tinta=0.65, bisel=0.6, recorta=r)
    _paneles(p, b, [[(-2, 2), (12.6, 32)]])
    emblema(p, 9, 12.4, 6, m)
    _cinturon(p, -13.6, 14.6)
    _cuello_alto(p)
    p.oculta(-6, 9, 9, 12, 0.35)
    return p


def torso_tunica():
    """Archivo: túnica larga con estola; el faldón va aparte."""
    p = Pieza("torso_tunica", *MARCO)
    m = p.forma(TRONCO_M, VERDE_OSC, bisel=0.6)
    r = recorte(p, TRONCO_M)
    pliegues(p, m, VERDE_OSC, [1.6, (-10, 24), (-4, 31)], [1.4, (-8, 34), (-3, 37)], [1.6, (13, 25), (9, 34)])
    e = p.forma([(-10.6, -4, 1), (-3, -8, 1), (4, 6), (6.4, 26), (6, 50, 1), (-1, 50, 1), (-1.6, 28), (-6, 12)], NEGRO, tinta=0.65, bisel=0.6, recorta=r)
    p.raya([(-7.6, -2), (0.6, 12), (2.6, 30), (2.6, 50)], VERDE[2], 0.8, 0.9, e)
    p.forma([(5.4, -7.6, 1), (11, -3, 1), (12.4, 10), (11, 30), (11, 50, 1), (7.4, 50, 1), (8, 26), (7, 6)], NEGRO, tinta=0.65, bisel=0.6, recorta=r, claro=0.06)
    _cinturon(p, -12.4, 13)
    p.forma(elipse(5.6, 6.4, 5.6, 6.2), VERDE, tinta=0.7, bisel=0.6)
    emblema(p, 5.6, 6.4, 4.4, r)
    _cuello_alto(p, -1.4)
    corta(p, 3.0)
    p.oculta(-5, 9, 8, 12, 0.35)
    return p


def torso_coraza():
    """El de los grandes: placas anchas y tirantes."""
    p = Pieza("torso_coraza", *MARCO)
    m = p.forma(TRONCO_G, NEGRO, bisel=0.7)
    r = recorte(p, TRONCO_G)
    _paneles(p, m, [[(-19, 24), (-11, 34), (-13, 46)], [(-14, 38), (16, 38)], [(-14, 43.6), (15, 44)]])
    v = p.forma([(-19, -1, 1), (-10, -6), (8, -8), (18.6, -2), (25, 9), (24, 25, 1), (10, 32, 1), (-6, 30, 1), (-14, 20, 1), (-23, 13, 1), (-23, 6)], VERDE, bisel=1.0, recorta=r)
    _paneles(p, v, [[(8, 24), (8, 31)], [(-12, 17), (-3, 23), (8, 23.6), (23, 19)]])
    p.forma([(-4, 32, 1), (14, 33, 1), (12, 47, 1), (-2, 47, 1)], VERDE_OSC, tinta=0.65, bisel=0.8, recorta=r)
    emblema(p, 8, 10.6, 8, v)
    _cinturon(p, -17, 17, 49.6)
    _cuello_alto(p, 4)
    p.oculta(-9, 10, 11, 14, 0.4)
    return p


def falda_tunica():
    p = V._falda("falda_tunica", VERDE_OSC, 56, True, VERDE[2])
    return p


# ---------------------------------------------------------------- miembros

def _brazo(nombre, mat):
    p = Pieza(nombre, -13, -14, 13, 42, (0, 0), (0, 32))
    m = miembro(p, [(-7.4, -3), (-1, -8.4), (6, -5), (8, 5), (7.2, 17), (6.4, 26)] + aro(32, 6.0, 0, 180) + [(-6.2, 26), (-6.8, 17), (-8, 7)], mat, None, 30)
    return p, m


def manga():
    p, m = _brazo("upper_arm", NEGRO)
    pliegues(p, m, NEGRO, [(-6.8, 19), (0, 22.4)], [(6.6, 24), (1, 27.4), (-3, 27)])
    p.forma([(-8.4, 5.4, 1), (-7.4, -3.4), (-0.6, -8.8), (6.4, -5.4), (8.4, 4.8, 1), (0, 9.6)], VERDE, tinta=0.65, bisel=0.7, claro=0.04)
    p.raya([(-7, 14), (-5, 26)], VERDE[2], 0.55, 0.7, m)
    return p


def brazo_piel():
    p, m = _brazo("upper_arm_piel", PIEL)
    p.raya([(-3, 2), (-5, 10), (-3, 17)], PIEL[0], 0.9, 0.6, m, 0.2)
    p.raya([(4, 12), (3, 20), (4, 25)], PIEL[0], 0.8, 0.5, m, 0.2)
    return p


def hombrera():
    """Hombro verde de los que van sin mangas y de los grandes."""
    p = Pieza("hombrera", -13, -14, 13, 42, (0, 0), (0, 32))
    m = p.forma([(-9.4, 4.4, 1), (-8.6, -4), (-0.6, -10), (7.4, -6.4), (9.4, 3.8, 1), (0, 8.6)], VERDE, tinta=0.7, bisel=0.8, claro=0.04)
    p.raya([(-8.4, 2.6), (0, 6.4), (8.6, 2)], LUZ, 0.6, 0.55, m)
    return p


def _guante(nombre, anillo, manga=True):
    """Antebrazo negro (o nada: brazo al aire) y guante blanco con el puño suelto; el derecho lleva el anillo."""
    p = Pieza(nombre, -13, -11, 13, 44, (0, 0), (0, 30))
    if manga:
        m = miembro(p, aro(0, 6.0, 180, 360) + [(6.4, 6), (5.4, 15), (-4.8, 15), (-6.4, 6)], NEGRO, 2, funde=True)
        pliegues(p, m, NEGRO, [(-6, 5), (0, 8.4)])
    h = p.forma([(-3.6, 21, 1), (3.8, 21, 1), (5.4, 26), (5.6, 31), (4.4, 35.4), (0.8, 37.8), (-3, 36.8), (-5, 32), (-4.8, 26)], BLANCO, tinta=0.7, bisel=0.5)
    for x in (-2.4, 0.2, 2.6):
        p.raya([(x, 31.4), (x - 0.2, 36.6)], TINTA, 0.45, 0.85, h)
    p.forma([(2.6, 25), (6.6, 27), (7.2, 31), (5.4, 33.8), (3.6, 31.4), (2.6, 28.4)], BLANCO, tinta=0.55, bisel=0.4, claro=0.05, sombra_a=0.3)
    g = p.forma([(-5.4, 13.6, 1), (5.8, 13.2, 1), (5, 22.6, 1), (-4.6, 22.8, 1)], BLANCO, tinta=0.7, bisel=0.5, claro=-0.03)
    p.forma([(-7.4, 11.2, 1), (0, 12.6), (7.6, 10.6, 1), (6.6, 15.4, 1), (0, 16.8), (-6.6, 15.8, 1)], BLANCO, tinta=0.65, bisel=0.5, claro=0.06)
    costura(p, g, [(0.4, 17), (0.2, 22.4)])
    if anillo:
        p.forma([(-3.8, 32.2, 1), (0, 33), (0, 34.8), (-3.6, 34.2, 1)], VERDE, tinta=0.4, bisel=0.3, claro=0.2)
        p.pinta(p.mascara(elipse(-2, 33.4, 1.0, 0.8)), LUZ, True)
        p.brillo(elipse(-2, 33.4, 1.4, 1.2), LUZ, 1.4, 0.6)
    return p


def guante():
    return _guante("forearm", True)


def guante_l():
    return _guante("forearm_l", False)


def guante_solo():
    return _guante("guante", True, False)


def guante_solo_l():
    return _guante("guante_l", False, False)


def antebrazo_piel():
    p = Pieza("forearm_piel", -13, -11, 13, 44, (0, 0), (0, 30))
    m = miembro(p, aro(0, 6.0, 180, 360) + [(6.6, 6), (5.4, 16), (-4.8, 16), (-6.6, 6)], PIEL, 2, funde=True)
    p.raya([(-4, 4), (-3.4, 12)], PIEL[0], 0.8, 0.5, m, 0.2)
    return p


def muslo():
    p = Pieza("thigh", -16, -16, 16, 57, (0, 0), (0, 45))
    m = miembro(p, [(-11, -4), (-5, -12), (5, -12.6), (10.8, -5), (11.4, 7), (10, 21), (8.2, 34)] + aro(45, 7.2, 0, 180) + [(-7.8, 34), (-8.8, 24), (-10.8, 12)], NEGRO, None, 43, funde=True)
    pliegues(p, m, NEGRO, [(-9, 4), (0, 9), (8, 6)], [(-8.6, 20), (-2, 25)], [(8.8, 30), (3, 34)])
    p.raya([(5, 8), (6.4, 24), (4.4, 36)], VERDE[2], 0.5, 0.65, m)
    p.oculta(0, -3, 16, 12, 0.4)
    return p


def espinilla():
    """Pernera negra que entra en la caña verde."""
    p = Pieza("shin", -14, -13, 14, 46, (0, 0), (0, 44))
    m = miembro(p, aro(0, 7.2, 180, 360) + [(7.6, 6), (7, 16), (5.8, 30), (5.4, 39, 1), (-5, 39, 1), (-6, 30), (-8.8, 17), (-7.8, 7)], NEGRO, 2)
    pliegues(p, m, NEGRO, [(-7, 3), (0, 6)])
    c = p.forma([(-8.8, 13, 1), (0, 9.4), (8, 10.4, 1), (6.8, 22), (5.8, 32), (5.6, 40, 1), (-5.2, 40, 1), (-6.2, 30), (-9.2, 19)], VERDE, bisel=0.7)
    p.forma([(-9.6, 12, 1), (0, 8), (8.8, 9.2, 1), (8.2, 13.4, 1), (0, 12.6), (-9.6, 16.2, 1)], VERDE_OSC, tinta=0.6, bisel=0.5, claro=0.1)
    pliegues(p, c, VERDE, [1.4, (-7, 24), (0, 27.4)], [1.3, (6, 30), (0, 33.6), (-3.6, 33)])
    p.oculta(0, 41, 10, 5, 0.4)
    return p


def bota():
    p = Pieza("boot", -13, -18, 22, 4, (0, -10), (0, 0))
    b = p.forma([(-5.4, -15, 1), (5.6, -15, 1), (6.8, -9.6), (12.6, -7), (18, -3), (18.4, 0, 1), (-9, 0, 1), (-9.4, -5.6), (-6.6, -10)], VERDE, bisel=0.7, claro=0.02)
    p.forma([(9.4, -8.2, 1), (14, -6.2), (18.4, -2.4, 1), (11, -1.8, 1)], VERDE_OSC, tinta=0.5, bisel=0.5, claro=0.1)
    pliegues(p, b, VERDE, [1.3, (6, -10), (1, -7.6), (-3, -8.4)])
    p.oculta(0, -16, 9, 4, 0.45)
    p.forma([(-9.8, -1.8, 1), (19, -1.8, 1), (18.8, 0.9, 1), (-9.6, 0.9, 1)], NEGRO, tinta=0.5)
    return p


def cristal():
    """Cristal de memoria del Archivo."""
    p = Pieza("cristal", -12, -16, 12, 16, (0, 0), (0, 10))
    col = [hx("#0f6a3c"), hx("#3fd486"), hx("#c8ffe0")]
    p.forma([(0, -13, 1), (6, -6, 1), (5.4, 6, 1), (0, 12, 1), (-5.4, 6, 1), (-6, -6, 1)], col, tinta=0.65, bisel=0.8)
    for q in ([(0, -13), (-1.4, -4), (0, 12)], [(-6, -6), (-1.4, -4), (6, -6)]):
        p.raya(q, CLARO, 0.5, 0.75)
    return p


SITIO = (-30, -66, 84, 52, (0, 0), (0, 40))


def silla():
    """Asiento de operador (pelvis en 0,0; suelo en y=48)."""
    p = Pieza("silla", *SITIO)
    p.forma([(-3, 16, 1), (7, 16, 1), (6, 42, 1), (-2, 42, 1)], NEGRO, tinta=0.7, bisel=0.6)
    p.forma([(-16, 45), (-4, 40), (8, 40), (20, 45), (20, 49, 1), (-16, 49, 1)], NEGRO, tinta=0.7, bisel=0.6, claro=0.05)
    m = p.forma([(-17, 14, 1), (-20, -8), (-26, -40), (-23, -48), (-16, -47), (-13, -36), (-10, -6), (-8, 10, 1)], NEGRO, bisel=0.8, claro=0.06)
    p.raya([(-21.4, -42), (-15.6, -4), (-13, 11)], VERDE[2], 0.9, 0.9, m)
    p.forma([(-18, 8, 1), (0, 6), (22, 7), (25, 11), (22, 17, 1), (-16, 18, 1)], VERDE_OSC, tinta=0.8, bisel=0.8)
    return p


def consola():
    """Puesto de mando de perfil: teclado inclinado y pie; la pantalla de luz la dibuja la sala."""
    p = Pieza("consola", *SITIO)
    p.forma([(40, -6, 1), (64, -14, 1), (62, 14), (66, 46, 1), (44, 46, 1), (48, 16)], NEGRO, bisel=0.8)
    p.raya([(55, -4), (54, 18), (56, 42)], VERDE[2], 1.0, 0.8)
    p.forma([(36, 44, 1), (74, 44, 1), (76, 49, 1), (34, 49, 1)], NEGRO, tinta=0.7, bisel=0.6, claro=0.06)
    t = p.forma([(28, -9, 1), (68, -24, 1), (74, -20, 1), (72, -12, 1), (34, -1, 1), (28, -4, 1)], VERDE_OSC, bisel=0.8, claro=0.04)
    p.raya([(30, -9.4), (67, -23)], LUZ, 1.3, 0.95)
    for i in range(5):
        p.pinta(p.mascara(elipse(38 + i * 7, -7.4 - i * 2.4, 1.6, 1.1)) * t, LUZ if i % 2 else hx("#ffc46a"), True)
    p.forma([(68, -26, 1), (74, -28, 1), (76, -18, 1), (70, -14, 1)], BLANCO, tinta=0.6, bisel=0.4, claro=-0.2)
    return p


CARAS = [cara_escamado, cara_pez, cara_velada, cara_roca, cara_anciano, cara_insecto, cara_felino, cara_vegetal, cara_anfibio,
         rasgo_escamado, rasgo_pez, rasgo_velada, rasgo_roca, rasgo_insecto, rasgo_felino, rasgo_vegetal, rasgo_anfibio,
         capa_escamado, capa_pez, capa_velada, capa_roca, capa_insecto, capa_felino, capa_anfibio, barba_anciano]
PIEZAS = CARAS + [torso_clasico, torso_entallado, torso_chaleco, torso_tunica, torso_coraza, falda_tunica,
                  manga, brazo_piel, hombrera, guante, guante_l, guante_solo, guante_solo_l, antebrazo_piel, V.tapa, muslo, espinilla, bota, cristal, silla, consola]


def _hace(i):
    p = PIEZAS[i]()
    p.guarda()
    p.C = p.A = None
    return p


def _hoja(pz, salida):
    W = Image.new("RGBA", (1920, 1300), (60, 72, 80, 255))
    COL = {"escamado": ("#d07a3a", "#9c3a2e"), "pez": ("#7fb6a0", "#d98f6a"), "velada": ("#8fa0d8", "#5a62b0"), "roca": ("#b9ab84", "#6fb8a8"), "anciano": ("#c8a0b0", "#c8a0b0"),
           "insecto": ("#9a8fc8", "#6a5c9e"), "felino": ("#d0968a", "#8a4038"), "vegetal": ("#8fcf9c", "#3f8a4e"), "anfibio": ("#7aa8c8", "#d07a90")}
    x = 0
    for e in ESPECIES:
        h = Image.new("RGBA", pz["cara_escamado"].im.size)
        for capa in ("rasgo", "cara", "capa", "barba"):
            if capa + "_" + e in pz:
                im = pz[capa + "_" + e].im
                if capa != "capa":
                    im = V._tinte(im, hx(COL[e][1 if capa == "rasgo" else 0]) * 1.12)
                h.alpha_composite(im)
        W.alpha_composite(h.resize((h.width * 6 // 10, h.height * 6 // 10), Image.LANCZOS), (x * 212, 0))
        W.alpha_composite(h, ((x % 5) * 380, 260 + (x // 5) * 380)) if x < 5 else None
        x += 1
    x = 6
    for n in ("torso_clasico", "torso_entallado", "torso_chaleco", "torso_tunica", "torso_coraza"):
        W.alpha_composite(pz[n].im, (x, 620))
        x += pz[n].im.width + 4
    x = 6
    for n in ("falda_tunica", "upper_arm", "upper_arm_piel", "hombrera", "forearm", "forearm_l", "thigh", "shin", "boot", "cristal"):
        W.alpha_composite(pz[n].im, (x, 1000))
        x += pz[n].im.width + 4
    W.convert("RGB").save(salida)


def main():
    os.makedirs(B.SALIDA, exist_ok=True)
    with Pool(min(6, os.cpu_count() or 2)) as grupo:
        pz = {p.nombre: p for p in grupo.map(_hace, range(len(PIEZAS)), 1)}
    B.escribe_anclas(SCRIPT, "PiezasCuerpo", "cuerpo", "cuerpo_piezas.py", pz)
    print(len(pz), "piezas")
    if "--hoja" in sys.argv:
        _hoja(pz, sys.argv[sys.argv.index("--hoja") + 1])


if __name__ == "__main__":
    main()
