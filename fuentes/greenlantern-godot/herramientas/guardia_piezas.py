"""Piezas PNG de la Guardia de Sinestro, el comandante Dren y el general Orvak (`GuardiaSinestro.Rig`).

Uso:  python herramientas/guardia_piezas.py [--hoja salida.png]
Salida: assets/art/korugar_guardia/<pieza>.png y las anclas en scripts/piezas_guardia.gd
(no editar ese script a mano: se regenera).

Mismo trazo que `soldado_piezas.py`. La Guardia lleva armadura de gala: casco cerrado con visor en T,
placas oscuras con filo claro, tela carmín y lanza. Las piezas `*__dren` son las del comandante:
penacho, coraza clara con banda cruzada y hombrera con el emblema. Las `*__orvak`, las del general:
hierro pesado, cuello alto carmín, rejillas de calor (`brasa` es su luz) y mazo. Sin amarillo.
Las capas son telas planas: el juego las deforma con una malla.
"""
import math
import os
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image

import soldado_piezas as B
from soldado_piezas import ACERO, ACERO_OSC, CARMIN, CUERO, OJO, Q, TELA, TINTA, Pieza, c, hx

B.SALIDA = os.path.join(B.AQUI, "..", "assets", "art", "korugar_guardia")
SCRIPT = os.path.join(B.AQUI, "..", "scripts", "piezas_guardia.gd")

NEGRO = [hx("#141a25"), hx("#2b3547"), hx("#5d6d86")]      # placa de la Guardia
CLARO = [hx("#333d4e"), hx("#66788f"), hx("#a9b9d0")]      # coraza del comandante
FILO = [hx("#4a566a"), hx("#90a0b8"), hx("#cfdbec")]       # cantos pulidos
HIERRO = [hx("#1b2029"), hx("#424b5a"), hx("#8d98aa")]     # blindaje del general
PANO = [hx("#2f0810"), hx("#7a1724"), hx("#bd3340")]       # tela carmín


def tela(p, pts, pliegues, claro=0.0, tinta=0.78):
    """Paño: forma carmín con pliegues en tinta y su filo de luz."""
    m = p.forma(pts, PANO, bisel=0.5, claro=claro, tinta=tinta)
    for q in pliegues:
        p.raya([(x + 0.9, y) for x, y in q], PANO[2], 0.5, 0.45, m, 0.12)
        p.raya(q, PANO[0], 1.0, 0.9, m, 0.1)
    return m


# ---------------------------------------------------------------- cabezas

def _cabeza(nombre, ojo, dren):
    p = Pieza(nombre, -34, -37, 23, 27, (0, 0), (0, 16.6))
    chapa = CLARO if dren else NEGRO
    m = p.forma([(-8.6, 4, 1), (6, 6, 1), (8, 24, 1), (-11, 24, 1)], TELA)
    p.oculta(0, 13, 14, 6, 0.6)
    if dren:   # penacho de cepillo: de la frente a la nuca
        cr = p.forma([(9.6, -14.6, 1), (10.4, -22, 1), (2, -30), (-11, -29.6), (-22.6, -20.4), (-28, -6), (-27.4, 9, 1), (-15, 9, 1), (-13, -2), (-9, -10), (-3, -14)], PANO, bisel=0.7, claro=0.12)
        for i in range(17):   # crin peinada hacia fuera
            a = math.radians(-60 - i * 9.6)
            r0, r1 = 16.0 + 0.25 * i, 27.0 + 1.6 * math.sin(i * 2.1)
            p.raya([(-2 + r0 * math.cos(a), -2 + r0 * math.sin(a)), (-3 + r1 * math.cos(a - 0.05), -2 + r1 * math.sin(a - 0.05))], PANO[0], 0.7, 0.85, cr)
            p.raya([(-2 + r0 * math.cos(a + 0.05), -2 + r0 * math.sin(a + 0.05)), (-3 + r1 * math.cos(a), -2 + r1 * math.sin(a))], PANO[2], 0.4, 0.55, cr)
    # cubrenuca en dos láminas
    p.forma(c((-12, 6), (-20.4, 14.6), (-12, 19), (-3, 15.4), (-4, 6)), ACERO_OSC if dren else NEGRO, bisel=0.7, claro=-0.06)
    p.forma(c((-13, 1.6), (-18.8, 9.4), (-11, 13.4), (-3, 10.6), (-4, 2)), chapa, bisel=0.7, claro=-0.04)
    # cara en sombra y, encima, el casco abierto en T
    p.forma(c((2, -8), (15.6, -8), (16.4, 2), (13.4, 15.6), (6, 15.6), (1, 4)), [TINTA] * 3, tinta=0.6, sombra_a=0)
    casco = p.forma([(-13, 7, 1), (-15.6, -1), (-13.6, -9.8), (-6.2, -16.4), (3.4, -17.6), (11.4, -14.2), (15.8, -7.6, 1), (16.4, -4.6, 1), (3.2, -4.4, 1), (3, 0.4, 1), (9.4, 1, 1), (10, 14.8, 1), (7.4, 17.4, 1), (-2, 11.6, 1), (-6, 7.4, 1)], chapa, bisel=0.9, claro=0.04)
    p.forma(c((13.6, 0.4), (17, 0), (16.6, 7.4), (14.2, 15.4), (12.8, 14.8)), chapa, tinta=0.6, bisel=0.5, claro=0.1)   # carrillera lejana
    p.panel([(-14, -3.4), (-6.4, -7.2), (3, -8.4), (12, -9.6)], casco)
    p.panel([(-5.4, 7), (-1.4, 2.4), (3, 0.6)], casco)
    # filo pulido alrededor del visor y en la quijada
    p.raya([(16, -5.4), (2.4, -5.2), (2.2, 1.2), (8.6, 1.8), (9.2, 14.6)], FILO[2], 0.85, 0.95, casco)
    p.raya([(-5.4, 8), (-1.4, 11.2), (7.2, 16.4)], FILO[1], 0.8, 0.9, casco)
    if dren:   # cresta de acero que sujeta el penacho
        p.forma([(12.6, -13.4, 1), (4, -19.6), (-6.4, -18.6), (-15, -11.4), (-18.4, 0, 1), (-15.8, 0.6, 1), (-12.8, -9.6), (-5.6, -16), (3.4, -17), (10.6, -12.2, 1)], FILO, tinta=0.6, bisel=0.5)
        p.emblema(-4.6, -1.6, 4.0)
    else:      # nervio central, corto
        p.forma([(13.6, -12.6, 1), (5, -20.4), (-6, -19.8), (-15.4, -11.4, 1), (-13, -9.8, 1), (-5.6, -16.4), (4, -17.2), (11.4, -12, 1)], CARMIN, tinta=0.65, bisel=0.5)
        p.forma([(-6.4 + 3.4 * math.cos(i * math.pi / 4), 0.4 + 3.4 * math.sin(i * math.pi / 4)) for i in range(8)], ACERO_OSC, bisel=0.5)
        p.raya([(-8, 0.4), (-4.8, 0.4)], CARMIN[1], 0.9)
    vis = [(4.2, -3.2), (16, -3.6), (16.2, -1.4), (5, -0.8)]
    if ojo:
        p.pinta(p.mascara(vis), OJO)
        p.raya([(5.4, -2.7), (15.8, -3)], hx("#ffd0c4"), 0.55, 0.95)
        p.brillo(vis, OJO, 1.7, 0.5)
    else:
        p.pinta(p.mascara(vis), hx("#3a1218"))
        p.raya([(5.4, -2.7), (15.8, -3)], hx("#6e2a30"), 0.45, 0.8)
    p.aranazos(casco, 6 if dren else 4)
    return p


def cabeza():
    return _cabeza("head", True, False)


def cabeza_sin():
    return _cabeza("head__sin", False, False)


def cabeza_dren():
    return _cabeza("head__dren", True, True)


def cabeza_dren_sin():
    return _cabeza("head__sin__dren", False, True)


# ---------------------------------------------------------------- torso

def _torso(nombre, dren):
    p = Pieza(nombre, -31, -17, 30, 82, (0, 0), (0, 56))
    chapa = CLARO if dren else NEGRO
    base = p.forma([(-12, -6), (8, -7), (16, 0), (20, 12), (17.4, 27), (13, 40), (14, 50), (13.4, 61, 1), (3, 66, 1), (-13.4, 62, 1), (-15, 52), (-11.8, 41), (-14.6, 28), (-19.4, 13), (-17, 0)], TELA)
    p.trama(base)
    p.forma([(-6, -6.5, 1), (-15.4, -4), (-21.2, 9), (-18.6, 27, 1), (-11.4, 38, 1), (-7, 14)], NEGRO, bisel=0.8, claro=-0.05)
    # vientre: tres láminas en V alrededor del eje (x = 8)
    for y, k in ((42.6, 0.88), (37, 0.95), (31.4, 1.02)):
        p.forma([(8 - 12.4 * k, y - 3.4, 1), (8, y - 0.6, 1), (8 + 8.8 * k, y - 4, 1), (8 + 8.2 * k, y + 3, 1), (8, y + 7.4, 1), (8 - 12 * k, y + 3.8, 1)], chapa if dren else ACERO_OSC, bisel=0.6, claro=-0.08 if dren else 0.0)
    # coraza de una pieza con quilla: el lado lejano en escorzo
    lej = p.forma([(8.6, -7.4, 1), (14, -6), (20.4, 1.4), (23.2, 12), (20.4, 24, 1), (14, 30.4), (8.8, 32.6, 1)], chapa, bisel=0.9, claro=0.09)
    cer = p.forma([(-7, -7, 1), (2, -8, 1), (8.6, -7.4, 1), (8.8, 32.6, 1), (-0.4, 30.6), (-8.4, 25, 1), (-10.6, 10)], chapa, bisel=0.9, claro=0.03)
    p.panel([(-10, 17.6), (-2, 22), (8.6, 20.6)], cer)
    p.panel([(8.8, 20.6), (15.4, 20.2), (22, 16.4)], lej)
    p.raya([(8.7, -7), (8.8, 32)], FILO[2], 0.6, 0.8)
    p.raya([(-8, 24.2), (-0.4, 29.6), (8.8, 31.6), (14, 29.4), (20, 23.4)], FILO[2 if dren else 1], 1.0, 0.95)
    p.raya([(-8.4, 22.8), (-0.4, 28.2), (8.8, 30.2), (14, 28), (20.4, 22)], TINTA, 0.4, 0.9)
    if dren:
        # banda cruzada: del hombro cercano a la cadera lejana, con su broche
        ban = tela(p, c((-8.6, -5.4), (0.4, -8), (18.8, 25.6), (14.6, 47.4), (9.6, 46), (11.4, 28)), [[(-4, -6), (13.6, 27.4), (12, 46)]], 0.1)
        p.raya([(-7.6, -5.6), (11.9, 28), (10.4, 45.6)], FILO[1], 0.55, 0.9, ban)
        p.raya([(-0.2, -7.4), (18, 25.8), (14, 46.8)], FILO[1], 0.55, 0.9, ban)
        p.emblema(15.2, 9.6, 4.4, FILO[2])
    else:
        p.emblema(14.8, 7.6, 4.0)
        p.forma(c((-9.2, 10.6), (-1.8, 13.4), (-2, 17.6), (-9.4, 14.8)), CARMIN, tinta=0.5, bisel=0.4, sombra_a=0.2)
    p.aranazos(cer, 5)
    p.oculta(-3, 10, 12, 17, 0.5)        # bajo el hombro cercano
    # faldón: tiras de cuero con remate de acero sobre tela carmín
    tela(p, c((-14.6, 53), (13.6, 52), (17.4, 70), (9, 76.6), (-2, 74), (-9.6, 77), (-18.4, 69)), [[(-8, 56), (-10.6, 75)], [(1, 56), (0.6, 73)], [(10.6, 55), (12.4, 73)]], -0.12)
    for x0, x1, y in ((-15.4, -9.6, 65), (-8.6, -2.2, 68.4), (-1.2, 5.2, 70), (6.2, 11.2, 68.4), (12, 15, 65)):
        f = 1.12
        p.forma(c((x0, 52), (x1, 52.4), (x1 * f, y - 3), ((x0 + x1) / 2 * f, y), (x0 * f, y - 3)), NEGRO, tinta=0.65, bisel=0.6, claro=0.05 if x0 > 0 else -0.02)
        p.raya([(x0 * f + 0.6, y - 5.4), (x1 * f - 0.6, y - 5.4)], FILO[1], 1.0, 0.95)
    p.oculta(0, 55, 19, 6, 0.55)
    cin = p.forma(c((-15.8, 47), (7, 48.8), (14.4, 46.4), (15, 52.6), (7, 55.4), (-16.2, 53.4)), CUERO if not dren else CARMIN, claro=0.03 if not dren else -0.1)
    p.raya([(-15.2, 48.4), (7, 50.2), (14, 47.8)], FILO[1], 0.5, 0.9, cin)
    p.raya([(-15.6, 52.2), (7, 54.2), (14.4, 51.4)], FILO[1], 0.5, 0.9, cin)
    p.forma(c((3.2, 46.4), (12.4, 45.8), (13.6, 50.6), (12.2, 56), (3.6, 56.6), (2, 51.4)), FILO if dren else ACERO, tinta=0.65, bisel=0.6)
    p.emblema(7.8, 51.2, 3.3)
    # manto recogido sobre los hombros: de aquí sale la capa
    tela(p, [(-20.4, 7, 1), (-20, -3), (-11, -10.6), (2, -12.4), (13.4, -9.4), (18.6, -2.6, 1), (11.4, 2.2), (2, 3.6), (-8, 4.4), (-14, 8.4, 1)],
         [[(-17.4, 2.6), (-8, -3.4), (4, -5.2), (14.4, -4)], [(-15.4, 6), (-6, 0.4), (6, -0.8), (14, -1.8)]], 0.1)
    p.forma(c((-10.4, -9.4), (10.6, -10.8), (12.6, -6.2), (-11.6, -4.4)), chapa, tinta=0.65, bisel=0.7)   # gola
    p.forma([(13 + 3.4 * math.cos(i * math.pi / 5), 0.4 + 3.4 * math.sin(i * math.pi / 5)) for i in range(10)], FILO, tinta=0.6, bisel=0.5)
    p.oculta(0, -10, 14, 5, 0.6)
    return p


def torso():
    return _torso("torso", False)


def torso_dren():
    return _torso("torso__dren", True)


# ---------------------------------------------------------------- miembros

def brazo():
    p = Pieza("upper_arm", -16, -17, 16, 41, (0, 0), (0, 31))
    m = p.forma([(-8, -4), (0, -8.6), (7.8, -4), (9.2, 9), (8.6, 19), (6.2, 30), (0, 36), (-6.2, 30), (-7.8, 18), (-8.2, 8)], TELA)
    p.trama(m)
    p.raya([(5.4, 16), (3, 23), (3.4, 30)], TELA[2], 0.45, 0.8, m)
    for y, a in ((12.6, 9.6), (7.4, 10.8)):   # hombro de tres láminas
        d = p.forma([(-a, y - 6, 1), (a, y - 7, 1), (a - 0.4, y + 1.4, 1), (0, y + 5.4), (-a + 0.6, y + 2, 1)], NEGRO, bisel=0.7)
        p.raya([(-a + 0.4, y + 1.2), (0, y + 4.4), (a - 0.2, y + 0.6)], FILO[1], 0.6, 0.9, d)
    d = p.forma([(-11.4, -1), (-8.4, -9.4), (0.6, -12.6), (9.2, -9.2), (12, -0.6), (11.2, 4.4, 1), (0, 7.6), (-11.2, 5, 1)], ACERO, bisel=0.9, claro=0.03)
    p.raya([(-11.2, 3.4), (0, 6), (11.4, 2.8)], FILO[2], 0.9, 0.95, d)
    p.raya([(-11.2, 1.4), (0, 4), (11.6, 0.8)], CARMIN[1], 1.2, 1, d)
    p.emblema(0.8, -4.2, 3.8)
    p.oculta(0, 34, 9, 9, 0.55)
    p.aranazos(d, 5)
    return p


def _antebrazo(nombre, atras):
    p = Pieza(nombre, -14, -13, 15, 41, (0, 0), (0, 29))
    m = p.forma([(-6.2, -4), (0, -7), (6.2, -4), (7.6, 5), (5.2, 22), (-4.8, 22), (-7.2, 7)], TELA)
    p.trama(m)
    p.forma([(-4.8, 20, 1), (5, 20, 1), (7, 25.4), (7, 31), (4, 34.8), (-2.8, 35), (-6.2, 31.4), (-6, 25)], CUERO, claro=0.07)
    if not atras:
        p.forma([(-5.2, 23.4), (0, 22.6), (6, 24), (6.2, 28.2), (0, 28.8), (-5.6, 28.2)], ACERO_OSC, tinta=0.5, bisel=0.45, sombra_a=0.25)
        for i in range(3):
            x = -3 + i * 3.0
            p.raya([(x, 28.8), (x + 0.3, 34.4)], TINTA, 0.5)
    else:
        p.raya([(-4.4, 30.6), (4.6, 31.4)], TINTA, 0.5)
    # brazal acampanado hacia el codo, con nervio y puño carmín
    g = p.forma([(-8.2, 0.6, 1), (8.8, -0.4, 1), (9.6, 6.4), (8, 14), (6, 21.6, 1), (-5.6, 21.8, 1), (-7.4, 14), (-9, 7)], ACERO, bisel=0.9)
    p.raya([(2.4, 0.4), (2.8, 10), (1.8, 21)], TINTA, 0.5, 0.95, g)
    p.raya([(3.2, 0.6), (3.6, 10), (2.6, 21)], FILO[2], 0.45, 0.8, g)
    p.raya([(-8.2, 2.4), (0, 3.6), (9, 1.6)], FILO[2], 0.8, 0.9, g)
    p.raya([(-5.8, 18.8), (0, 19.8), (6.4, 18.6)], CARMIN[1], 1.8, 1, g)
    p.raya([(-6, 17.4), (0, 18.4), (6.6, 17.2)], TINTA, 0.4, 1, g)
    p.aranazos(g, 5)
    p.forma([(-6.4, -4, 1), (-1, -9.4, 1), (5.4, -6.6, 1), (6.8, -0.6, 1), (2.6, 4.4, 1), (-5.4, 2.8, 1)], NEGRO, tinta=0.65, bisel=0.7, claro=0.05)
    return p


def antebrazo():
    return _antebrazo("forearm", False)


def antebrazo_l():
    return _antebrazo("forearm_l", True)


def muslo():
    p = Pieza("thigh", -18, -18, 18, 56, (0, 0), (0, 44))
    m = p.forma([(-13, -4), (-6, -13), (4.6, -14), (12.4, -7), (14.2, 6), (12.4, 20), (8.8, 34), (7.4, 45), (3, 50), (-3.6, 50), (-7.4, 44), (-9.6, 30), (-13, 14)], TELA)
    p.trama(m)
    p.raya([(-6, 6), (-3.6, 22), (-4.4, 38)], TELA[2], 0.45, 0.8, m)
    q = p.forma([(-3, 6, 1), (12, 1.4, 1), (15.6, 9), (13.2, 24), (9.4, 35, 1), (4.4, 38, 1), (-0.8, 32, 1)], NEGRO, bisel=0.9, claro=0.02)
    p.panel([(5.4, 4), (7.4, 19), (4.8, 37)], q)
    for y in (14, 23.4):   # láminas
        p.raya([(-3, y + 1.6), (6, y + 2.4), (15.6, y - 1.4)], TINTA, 0.5, 0.95, q)
        p.raya([(-3, y + 0.6), (6, y + 1.4), (15.6, y - 2.4)], FILO[1], 0.5, 0.8, q)
    p.oculta(6, 34, 14, 16, 0.3)
    p.aranazos(q, 4)
    p.oculta(0, -2, 17, 20, 0.6)
    p.oculta(-2, 48, 10, 9, 0.5)
    return p


def espinilla():
    p = Pieza("shin", -16, -16, 17, 45, (0, 0), (0, 43))
    m = p.forma([(-6.8, -4), (0, -8), (7, -4), (7.6, 6), (6.2, 20), (4.8, 32), (4.6, 36.4, 1), (-4.6, 36.4, 1), (-5.4, 31), (-11, 17), (-10.6, 8), (-7.6, 2)], TELA)
    p.trama(m)
    p.forma([(-6.6, 6, 1), (-12, 10), (-11.6, 19), (-7.2, 31, 1), (-3, 31, 1), (-3.6, 12, 1)], NEGRO, bisel=0.7, claro=-0.05)
    g = p.forma([(-4, 4.4, 1), (8, 3.4, 1), (10.2, 12), (8, 26), (6.2, 36, 1), (-4, 36, 1), (-3, 20)], NEGRO, bisel=1.0, claro=0.1)
    p.raya([(4.4, 5), (5.8, 14), (3.4, 35.4)], TINTA, 0.5, 0.95, g)
    p.raya([(5.2, 5), (6.6, 14), (4.2, 35.4)], FILO[2], 0.5, 0.85, g)
    p.raya([(-4, 33.6), (1, 34.4), (6.4, 33.4)], FILO[1], 0.8, 0.9, g)
    p.aranazos(g, 5)
    p.oculta(0, 37, 10, 6, 0.5)
    r = p.forma(c((-4, -6), (3.6, -10.6), (9.6, -5), (10.8, 1.4), (6, 9), (0.6, 7), (-4.6, 1.4)), ACERO, bisel=0.8, claro=0.02)
    p.raya([(-4.2, 0.4), (3.8, 2.6), (10.6, -0.6)], CARMIN[1], 1.1, 1, r)
    p.raya([(3.6, -10), (5, -2), (4.8, 7.6)], FILO[2], 0.45, 0.8, r)
    return p


def bota():
    p = Pieza("boot", -14, -20, 26, 4, (0, -10), (0, 0))
    b = p.forma([(-7.6, -17.4, 1), (7, -17.4, 1), (8, -10.4), (14.8, -7.4), (21.4, -2.8), (21.4, 0, 1), (-10, 0, 1), (-10.4, -6.4), (-8, -11)], CUERO, claro=0.05)
    for x, y in ((14.4, -6.6), (10.4, -8.2), (6.4, -9.8)):   # escarpe de láminas
        d = p.forma([(x - 4.4, y - 1.6, 1), (x + 1.6, y - 0.6, 1), (x + 6.4, y + 4.6, 1), (x - 2, y + 5.2, 1)], NEGRO, tinta=0.55, bisel=0.55, claro=0.1)
        p.raya([(x - 4, y - 0.4), (x + 1.4, y + 0.6)], FILO[1], 0.5, 0.8, d)
    p.forma([(-8.6, -8.6, 1), (-3.8, -8.4, 1), (-3.2, -1.6, 1), (-11, -1.6, 1), (-10.8, -5.4)], NEGRO, bisel=0.6)
    p.forma(c((-8.4, -15), (8, -15), (8.8, -10), (-8.8, -9.6)), NEGRO, tinta=0.55, bisel=0.6, claro=0.08)
    p.raya([(-8.4, -13.8), (8.2, -13.8)], FILO[1], 0.6, 0.9)
    p.oculta(0, -18, 10, 4, 0.55)
    p.forma(c((-11.4, -1.9), (22.4, -1.9), (22, 1), (7, 1), (5.6, 0.2), (0, 0.2), (-1.4, 1), (-11, 1)), CUERO, tinta=0.55)
    return p


# ---------------------------------------------------------------- arma, hombrera y capas

def lanza():
    """Asta de 174 unidades; la mano va en el origen y la punta mira a +x."""
    p = Pieza("lanza", -56, -12, 126, 12, (0, 0), (46, 0))
    p.forma(c((-52, -1.9), (90, -1.9), (90, 1.9), (-52, 1.9)), CUERO, tinta=0.65, bisel=0.5, claro=0.1)
    p.forma(c((-54.4, 0), (-49, -2.9), (-44, -2.4), (-44, 2.4), (-49, 2.9)), FILO, tinta=0.6, bisel=0.5)
    for x0, x1 in ((-8, 9), (20, 33)):   # empuñaduras
        p.forma(c((x0, -2.5), (x1, -2.5), (x1, 2.5), (x0, 2.5)), CARMIN, tinta=0.55, bisel=0.4, claro=-0.12)
        for i in range(int((x1 - x0) / 2.4)):
            p.raya([(x0 + 0.6 + i * 2.4, -2.4), (x0 + 1.9 + i * 2.4, 2.4)], TINTA, 0.4, 0.8)
    # emisor y hoja de energía entre dos filos de acero
    p.forma(c((78, -2.4), (84, -4.6), (92, -5), (94, 0), (92, 5), (84, 4.6), (78, 2.4)), ACERO_OSC, bisel=0.7)
    p.raya([(84.6, -4), (84.6, 4)], CARMIN[1], 1.0)
    p.forma(c((90, -3), (96, -9.4), (108, -5), (122.6, 0), (108, 5), (96, 9.4), (90, 3)), FILO, bisel=1.1, claro=0.05)
    hoja = [(94, -0.9), (102, -2.2), (117, 0), (102, 2.2), (94, 0.9)]
    p.pinta(p.mascara(hoja), OJO)
    p.raya([(95, 0), (114, 0)], hx("#ffd0c4"), 0.8, 0.95)
    p.brillo(hoja, OJO, 1.8, 0.55)
    p.raya(hoja + hoja[:1], TINTA, 0.4, 0.8)
    return p


def hombrera():
    p = Pieza("hombrera", -26, -24, 27, 22, (0, 0), (0, 15))
    p.forma([(-17, 3, 1), (18, 1, 1), (19.6, 14, 1), (0, 19), (-18.4, 15, 1)], NEGRO, bisel=1.0)
    p.forma([(-18.4, -2, 1), (20, -4, 1), (20.6, 8, 1), (0, 13), (-19, 9, 1)], NEGRO, bisel=1.0, claro=0.04)
    d = p.forma([(-18.4, 0), (-13.6, -12.6), (0, -18.4), (14, -13), (20.4, -1), (20, 3.4, 1), (0, 7.4), (-18.8, 4.4, 1)], ACERO, bisel=1.2)
    p.raya([(-18.8, 2.6), (0, 5.6), (20.2, 1.8)], FILO[2], 1.2, 0.95, d)
    p.raya([(-18.8, 0.2), (0, 3.2), (20.4, -0.6)], CARMIN[1], 1.5, 1, d)
    p.emblema(1.2, -6.8, 6.2)
    p.aranazos(d, 7)
    return p


def hombrera_dren():
    p = Pieza("hombrera__dren", -28, -28, 29, 24, (0, 0), (0, 15))
    p.forma([(-18, 4, 1), (19, 2, 1), (21, 15.4, 1), (0, 21), (-19.4, 16.4, 1)], ACERO_OSC, bisel=1.0)
    k = p.forma([(-20, -2, 1), (21.4, -4, 1), (22.4, 9, 1), (0, 14.4), (-20.6, 10, 1)], CLARO, bisel=1.0, claro=-0.05)
    p.raya([(-20.2, 8.2), (0, 12.4), (22.2, 7.2)], FILO[2], 1.0, 0.95, k)
    d = p.forma([(-20.4, 0), (-15.6, -14.4), (-1, -21.4), (15, -16), (22.6, -2), (22, 4, 1), (0, 8.4), (-20.8, 5, 1)], CLARO, bisel=1.3, claro=0.03)
    p.raya([(-20.8, 3), (0, 6.4), (22.2, 2)], FILO[2], 1.4, 0.95, d)
    p.raya([(-20.6, 0.2), (0, 3.6), (22.6, -1)], CARMIN[1], 2.0, 1, d)
    p.raya([(-20.6, -1.2), (0, 2.2), (22.6, -2.4)], TINTA, 0.45, 1, d)
    # ribete alto que protege el cuello
    p.forma([(-16.6, -13.4, 1), (-13, -21.4, 1), (0, -26, 1), (4, -20.4, 1), (-6, -18.8)], CLARO, bisel=0.9, claro=-0.06)
    p.raya([(-13, -20.6), (0, -25)], FILO[2], 0.9, 0.95)
    p.emblema(1.2, -8.4, 7.8)
    p.tornillo(-15.4, -4, 0.9)
    p.tornillo(17, -5, 0.9)
    p.aranazos(d, 9)
    return p


def _capa(nombre, ancho, largo, dren):
    """Tela extendida: pliegues que nacen en el cuello y se abren hacia el bajo."""
    p = Pieza(nombre, -ancho / 2, 0, ancho / 2, largo, (0, 0), (0, largo))
    Y, X = np.mgrid[0:p.h, 0:p.w].astype(np.float32)
    u, v = X / p.w * 2 - 1, Y / p.h
    fase = u * (7.2 if dren else 5.4) + 0.5 * np.sin(v * 3.1 + u * 2) + 0.25 * v
    honda = 0.35 + 0.65 * np.clip(v * 1.5, 0, 1)
    ola = np.sin(fase * 1.9) * 0.7 + np.sin(fase * 3.7 + 1.3) * 0.3
    luz = 0.47 + 0.27 * ola * honda - 0.12 * v + 0.1 * u - 0.3 * np.clip(0.12 - v, 0, 1) * 6
    paso = lambda e, s=0.03: np.clip((luz - e) / s + 0.5, 0, 1)
    t = (0.62 * (0.42 * paso(0.3) + 0.33 * paso(0.48) + 0.25 * paso(0.66)) + 0.38 * np.clip(luz * 1.25 - 0.12, 0, 1))[..., None]
    p.C = np.where(t < 0.5, PANO[0] + (PANO[1] - PANO[0]) * (t * 2), PANO[1] + (PANO[2] - PANO[1]) * (t * 2 - 1)).astype(np.float32)
    valle = np.clip((-ola - 0.72) / 0.12, 0, 1) * np.clip(v * 4 - 0.4, 0, 1)
    p.C = p.C * (1 - 0.6 * valle[..., None]) + PANO[0] * 0.5 * (0.6 * valle[..., None])
    # bajo con cenefa; el borde ondula con los pliegues
    bajo = 1 - 0.022 + 0.014 * np.sin(fase * 1.9)
    cen = (0.955, 0.925) if dren else (0.94, 0.915)
    banda = (v < bajo - (1 - cen[0])) & (v > bajo - (1 - cen[1]) - 0.02)
    tono = np.clip(luz * 1.3, 0, 1)[..., None]
    p.C = np.where(banda[..., None], FILO[0] * 0.8 + (FILO[2] * 0.9 - FILO[0] * 0.8) * tono, p.C)
    p.A = (np.clip((bajo - v) * p.h / 2, 0, 1) * np.clip((1 - np.abs(u)) * p.w / 2 / 2, 0, 1)).astype(np.float32)
    if dren:
        p.emblema(1, largo * 0.6, 8.6, PANO[0] * 0.8)
    tin = 0.9 * Q
    canto = np.clip(1 - np.minimum((1 - np.abs(u)) * p.w / 2, (bajo - v) * p.h) / tin, 0, 1) > 0.02
    p.C = np.where(canto[..., None], TINTA, p.C).astype(np.float32)
    return p


# ---------------------------------------------------------------- general Orvak

def cabeza_orvak():
    """Yelmo bajo y ancho, hundido entre los hombros: una ranura y una rejilla, sin adornos."""
    p = Pieza("head__orvak", -26, -25, 26, 27, (0, 0), (0, 16.6))
    m = p.forma([(-11, 4, 1), (8, 6, 1), (11, 24, 1), (-14, 24, 1)], TELA)
    p.oculta(0, 14, 16, 6, 0.6)
    p.forma(c((-14, 4), (-20.6, 12.6), (-12, 17), (-2, 13), (-4, 4)), HIERRO, bisel=0.8, claro=-0.06)
    casco = p.forma([(-14.4, 9, 1), (-17.4, -1), (-15.4, -10.4), (-7.4, -16.8), (4.4, -17.4), (13.4, -13.4), (17.6, -6, 1), (17.6, 2, 1), (4, 9, 1), (-5, 10, 1)], HIERRO, bisel=1.0, claro=0.05)
    # faja carmín sobre la bóveda y costura
    p.forma([(-4.6, -17.6, 1), (3.2, -18, 1), (4.6, -10.6, 1), (3.8, -6, 1), (-3.4, -5.4, 1), (-4.4, -10.6, 1)], CARMIN, tinta=0.55, bisel=0.5, claro=-0.06)
    p.panel([(-16.4, -4.4), (-9.6, -7.4), (-4, -8)], casco)
    p.forma(c((1.4, -4.4), (18.6, -5.4), (18.8, 2.4), (3, 3)), [TINTA] * 3, tinta=0.6, sombra_a=0)
    # mandíbula: bloque ancho con rejilla
    jaw = p.forma(c((-5.6, 1.6), (4, 2.2), (18.6, 1.2), (18, 10.6), (12.6, 17), (1.4, 16.4), (-6.4, 10.4)), HIERRO, bisel=1.0, claro=0.02)
    for i in range(4):
        p.raya([(7.6 + i * 2.7, 5.2), (6.8 + i * 2.7, 13.4 - i * 0.7)], TINTA, 1.05, 1, jaw)
        p.raya([(8.5 + i * 2.7, 5.2), (7.7 + i * 2.7, 13.2 - i * 0.7)], FILO[1], 0.35, 0.7, jaw)
    p.raya([(-5.4, 2.4), (4, 3.2), (18.4, 2.2)], FILO[2], 0.8, 0.95, jaw)
    p.tornillo(-1.6, 7.6, 1.1)
    # visera gruesa
    p.forma(c((-5, -8), (4.6, -10.6), (15.6, -11.2), (20.6, -4.6), (11.4, -4.6), (0.4, -3.4)), HIERRO, bisel=0.9, claro=0.13)
    p.raya([(0.4, -4.2), (11.4, -5.4), (20, -5.2)], FILO[2], 0.7, 0.95)
    vis = [(3.4, -2.3), (18.2, -2.9), (18.4, -0.4), (4.6, 0.3)]
    p.pinta(p.mascara(vis), OJO)
    p.raya([(5, -1.7), (18, -2.1)], hx("#ffd0c4"), 0.6, 0.95)
    p.brillo(vis, OJO, 1.8, 0.5)
    for i in range(3):   # galones de general
        p.raya([(-13.4, 0.4 + i * 2.5), (-8.2, 0.9 + i * 2.5)], FILO[2], 1.1, 1, casco)
    p.aranazos(casco, 9)
    p.aranazos(jaw, 5)
    return p


REJILLA = [[(10.6, 11 + i * 4.6), (21.6, 9.2 + i * 4.4), (21.6, 11.6 + i * 4.4), (10.6, 13.6 + i * 4.6)] for i in range(4)]
ESCAPE = [[(-25.4 - i * 2.2, -8.4 + i * 5), (-19.6 - i * 1.2, -11 + i * 5), (-18.8 - i * 1.2, -8.8 + i * 5), (-24.6 - i * 2.2, -6 + i * 5)] for i in range(3)]


def torso_orvak():
    p = Pieza("torso__orvak", -40, -30, 36, 84, (0, 0), (0, 56))
    # espaldar con escapes de calor
    e = p.forma(c((-12, -12), (-22, -15), (-31, -6), (-32.4, 14), (-25, 31), (-12, 34)), HIERRO, bisel=1.0, claro=-0.08)
    for q in ESCAPE:
        p.pinta(p.mascara(q), TINTA, True)
        p.raya([q[3], q[2]], FILO[1], 0.4, 0.8, e)
    base = p.forma([(-14, -6), (9, -8), (20, 0), (24.6, 13), (22, 28), (18, 40), (18.4, 50), (17, 61, 1), (3, 66, 1), (-17, 62, 1), (-19, 51), (-17, 40), (-20, 28), (-23, 12), (-19, -1)], TELA)
    p.trama(base)
    # faja ventral: tres aros anchos, sin talle
    for y, k in ((44, 0.96), (37.6, 1.03), (31, 1.1)):
        q = p.forma([(9 - 15.4 * k, y - 4, 1), (9, y - 1.6, 1), (9 + 10.4 * k, y - 4.4, 1), (9 + 10 * k, y + 3.6, 1), (9, y + 7, 1), (9 - 15.2 * k, y + 4.2, 1)], HIERRO, bisel=0.8, claro=-0.05)
        p.raya([(9 - 15 * k, y + 2.8), (9, y + 5.6), (9 + 9.8 * k, y + 2.4)], FILO[0], 0.5, 0.9, q)
    # peto de barril
    lej = p.forma([(9, -8.4, 1), (16, -7), (24, 1), (27.6, 13), (24.6, 25.6, 1), (17, 31), (9, 33.4, 1)], HIERRO, bisel=1.1, claro=0.08)
    cer = p.forma([(-9, -8, 1), (2, -9, 1), (9, -8.4, 1), (9, 33.4, 1), (-1, 32), (-11.4, 26.4, 1), (-14, 11)], HIERRO, bisel=1.1, claro=0.03)
    p.panel([(-13.6, 18), (-4, 22), (9, 21)], cer)
    # rejilla de calor en el pecho
    r = p.forma(c((8, 6.4), (23.4, 4), (24.4, 26.4), (17, 29.6), (8, 31)), ACERO_OSC, bisel=0.8, claro=-0.05)
    for q in REJILLA:
        p.pinta(p.mascara(q), TINTA, True)
        p.raya([q[3], q[2]], FILO[1], 0.4, 0.8, r)
    p.raya([(8, 6.8), (23.2, 4.4)], FILO[2], 0.8, 0.95, r)
    p.raya([(-10.8, 25.6), (-1, 31), (9, 32.4), (17, 30), (24, 25)], FILO[2], 1.1, 0.95)
    p.tornillo(-6.4, 21.8, 0.9)
    p.tornillo(5.2, 28, 0.9)
    p.aranazos(cer, 8)
    p.aranazos(lej, 4)
    p.oculta(-6, 10, 13, 18, 0.45)
    # faldón: placas anchas sobre tela
    tela(p, c((-18, 53), (17, 52), (21, 71), (11, 78), (-1, 75), (-11, 79), (-22, 70)), [[(-10, 56), (-13, 77)], [(1, 56), (0.6, 74)], [(12, 55), (15, 74)]], -0.14)
    for x0, x1, y in ((-19, -9.4, 69), (10.4, 18.4, 68), (-8.6, 9.6, 74)):
        q = p.forma(c((x0, 51.6), (x1, 52), (x1 * 1.12, y - 4), ((x0 + x1) / 2 * 1.12, y), (x0 * 1.12, y - 4)), HIERRO, tinta=0.7, bisel=0.9, claro=-0.03)
        p.raya([(x0 * 1.12, y - 6), ((x0 + x1) / 2 * 1.12, y - 2.4), (x1 * 1.12, y - 6)], FILO[2], 0.9, 0.95, q)
    p.emblema(0.6, 63.4, 4.4)
    p.oculta(0, 56, 22, 6, 0.55)
    cin = p.forma(c((-19.6, 46.6), (9, 49), (18, 46), (18.6, 53), (9, 56.4), (-20, 54)), CARMIN, claro=-0.1)
    p.raya([(-19.2, 48.2), (9, 50.6), (17.8, 47.6)], FILO[1], 0.6, 0.9, cin)
    p.raya([(-19.6, 52.6), (9, 55), (18.2, 51.8)], FILO[1], 0.6, 0.9, cin)
    p.forma(c((3.4, 46.4), (15, 45.4), (16.4, 51), (14.6, 57.4), (4, 58), (2, 52)), FILO, tinta=0.7, bisel=0.8)
    p.raya([(5.4, 51.8), (13.6, 51.2)], CARMIN[1], 1.8)
    # cuello alto: tela carmín con canto de acero. Tapa la nuca y baja hacia la garganta
    cu = tela(p, [(-20, 4, 1), (-22.6, -9), (-20, -22.6, 1), (-9, -17), (3, -11.4), (15.6, -9.4, 1), (19, -1.4, 1), (9, 3.4), (-6, 6.4, 1)],
              [[(-15, 2), (-15.6, -17)], [(-7.4, 3.6), (-7, -13)], [(2, 2.8), (3.6, -9)]], 0.08)
    p.raya([(-20, -21.6), (-9.4, -16), (3, -10.4), (15.4, -8.4)], FILO[2], 1.5, 1, cu)
    p.raya([(-20.2, -19.8), (-9.4, -14.4), (3, -8.8), (15.6, -6.8)], TINTA, 0.4, 0.9, cu)
    p.forma(c((-20.6, 2), (-6, 3.6), (9, 0.4), (19.4, -3), (20.4, 1.4), (9.6, 5.6), (-6, 8.8), (-21, 7)), HIERRO, tinta=0.7, bisel=0.8, claro=0.06)
    return p


def brasa_orvak():
    """Luz de las rejillas: el juego la sube cuando la armadura purga calor."""
    p = Pieza("brasa__orvak", -40, -30, 36, 84, (0, 0), (0, 56))
    luz = sum(p.mascara(q) for q in REJILLA + ESCAPE)
    halo = sum(p.mascara(q, blur=3.2) for q in REJILLA + ESCAPE)
    nucleo = np.clip(sum(p.mascara(q, blur=0.5) for q in REJILLA + ESCAPE) * 1.6 - 0.9, 0, 1)[..., None]
    p.A = np.clip(luz + halo * 1.2, 0, 1).astype(np.float32)
    p.C = (OJO + (hx("#ffe0d2") - OJO) * nucleo * 0.8).astype(np.float32)
    return p


def hombrera_orvak():
    p = Pieza("hombrera__orvak", -32, -31, 33, 28, (0, 0), (0, 15))
    for y, a in ((8, 22.4), (1, 24.4)):
        k = p.forma([(-a, y - 2, 1), (a + 1, y - 4, 1), (a, y + 9.4, 1), (0, y + 15), (-a + 0.8, y + 10.4, 1)], HIERRO, bisel=1.1, claro=-0.04)
        p.raya([(-a + 0.6, y + 8.4), (0, y + 13), (a - 0.2, y + 7.4)], FILO[1], 0.9, 0.95, k)
    d = p.forma([(-24, 1), (-20.6, -15, 1), (-9, -23.4, 1), (9, -24.4, 1), (21.6, -16.6, 1), (26, -1), (25, 5, 1), (0, 10.4), (-24.2, 6.4, 1)], HIERRO, bisel=1.6, claro=0.05)
    p.panel([(-20, -14.4), (-12.6, -9), (-13.4, 7)], d)
    p.panel([(21, -16), (14.6, -10), (15.4, 6)], d)
    p.panel([(-12.6, -9), (14.6, -10)], d)
    p.raya([(-24.2, 4.4), (0, 8.4), (25, 3)], FILO[2], 1.7, 0.95, d)
    p.raya([(-13.2, 1.6), (0, 3.8), (15, 0.8)], CARMIN[1], 2.4, 1, d)
    p.emblema(1, -3.4, 5.6)
    p.raya([(-9, -16.4), (9, -17.2)], CARMIN[1], 2.6, 1, d)
    for x, y in ((-17.6, -4), (19.4, -5.4), (-17.6, 2), (19.8, 0.6)):
        p.tornillo(x, y, 1.1)
    p.aranazos(d, 14)
    return p


def _antebrazo_orvak(nombre, atras):
    p = Pieza(nombre, -17, -15, 18, 42, (0, 0), (0, 29))
    m = p.forma([(-6.6, -4), (0, -7), (6.6, -4), (8, 5), (6, 22), (-5.4, 22), (-7.6, 7)], TELA)
    p.trama(m)
    p.forma([(-5.4, 20, 1), (5.6, 20, 1), (8, 25.4), (8, 31.6), (4.6, 35.8), (-3.2, 36), (-7, 32), (-6.8, 25)], CUERO, claro=0.07)
    if not atras:
        p.forma([(-6.4, 22.8), (0, 22), (7, 23.4), (7.4, 28.8), (0, 29.6), (-6.8, 28.8)], HIERRO, tinta=0.55, bisel=0.55, sombra_a=0.25)
        for i in range(3):
            p.raya([(-3.4 + i * 3.4, 29.6), (-3 + i * 3.4, 35.4)], TINTA, 0.55)
    # guantelete en bloque, casi recto: pesa
    g = p.forma([(-10.6, -0.6, 1), (11.4, -1.8, 1), (12, 8), (9.6, 21.4, 1), (-8.6, 21.8, 1), (-11, 9)], HIERRO, bisel=1.2, claro=0.04)
    p.panel([(-10.8, 13), (0, 14.4), (10.8, 12.4)], g)
    p.raya([(-10.6, 1.8), (0, 3.2), (11.6, 0.8)], FILO[2], 1.1, 0.95, g)
    p.raya([(-8.8, 19), (0, 20.2), (9.8, 18.6)], CARMIN[1], 2.2, 1, g)
    p.forma(c((-3, 4.6), (5, 4), (4.4, 11.4), (-2.6, 11.8)), ACERO_OSC, tinta=0.5, bisel=0.5, sombra_a=0.2)
    p.tornillo(-7, 7, 0.9)
    p.tornillo(8, 6.2, 0.9)
    p.aranazos(g, 8)
    p.forma([(-7.6, -4, 1), (-1, -11, 1), (6.6, -7.4, 1), (8, -0.6, 1), (3, 4.4, 1), (-6.6, 3, 1)], HIERRO, tinta=0.7, bisel=0.9, claro=-0.03)
    return p


def antebrazo_orvak():
    return _antebrazo_orvak("forearm__orvak", False)


def antebrazo_l_orvak():
    return _antebrazo_orvak("forearm_l__orvak", True)


def espinilla_orvak():
    p = Pieza("shin__orvak", -18, -18, 19, 45, (0, 0), (0, 43))
    m = p.forma([(-7, -4), (0, -8), (7.4, -4), (8, 6), (7, 20), (6, 36.4, 1), (-6, 36.4, 1), (-6.4, 31), (-11.6, 17), (-11, 8), (-8, 2)], TELA)
    p.trama(m)
    p.forma([(-6.6, 5, 1), (-13.4, 9), (-13.4, 20), (-9.6, 35, 1), (-4, 36, 1), (-3.6, 12, 1)], HIERRO, bisel=0.8, claro=-0.1)
    g = p.forma([(-5.4, 3.4, 1), (9.4, 2.4, 1), (12, 12), (10.4, 26), (9.6, 37, 1), (-6, 37, 1), (-4.6, 20)], HIERRO, bisel=1.2, claro=0.0)
    p.panel([(-4.8, 17), (4, 18.6), (12, 16)], g)
    p.panel([(4, 18.6), (3.6, 36)], g)
    p.raya([(-5.6, 33.6), (2, 34.6), (9.8, 33.4)], FILO[1], 1.0, 0.9, g)
    p.aranazos(g, 7)
    p.oculta(0, 38, 12, 5, 0.5)
    r = p.forma(c((-6, -7), (3.6, -12), (11.4, -6), (12.8, 2), (7, 9.6), (-0.6, 8.4), (-6.6, 2)), HIERRO, bisel=1.0, claro=0.06)
    p.raya([(-6.4, 0.8), (3.8, 3.4), (12.6, 0)], CARMIN[1], 1.6, 1, r)
    p.tornillo(3.2, -4.6, 1.1)
    return p


def bota_orvak():
    p = Pieza("boot__orvak", -17, -21, 29, 4, (0, -10), (0, 0))
    p.forma([(-9, -17.4, 1), (8.4, -17.4, 1), (10, -10.4), (18, -8), (24.4, -3), (24.4, 0, 1), (-12, 0, 1), (-12.4, -6.4), (-9.6, -11)], CUERO, claro=0.05)
    q = p.forma([(6.4, -10.8, 1), (17, -9.2), (25, -3, 1), (24.6, -1.4, 1), (9, -1.4, 1)], HIERRO, bisel=0.9, claro=0.02)
    p.raya([(8, -5), (16, -5.6), (24, -2.6)], TINTA, 0.5, 0.95, q)
    p.forma([(-10.4, -9.6, 1), (-3, -9.4, 1), (-2.4, -1.4, 1), (-13, -1.4, 1), (-12.8, -5.4)], HIERRO, bisel=0.8, claro=-0.06)
    k = p.forma(c((-10.4, -16.4), (9.8, -16.4), (10.8, -9.8), (-10.8, -9.4)), HIERRO, tinta=0.6, bisel=0.8, claro=0.05)
    p.raya([(-10.4, -14.8), (10, -14.8)], FILO[1], 0.8, 0.9, k)
    p.oculta(0, -19, 12, 4, 0.55)
    p.forma(c((-13.4, -1.9), (25.6, -1.9), (25.2, 1), (8, 1), (6.6, 0.2), (0, 0.2), (-1.4, 1), (-13, 1)), CUERO, tinta=0.55)
    return p


def mazo():
    """La mano trasera va en el origen; la cara del mazo queda a 90 unidades y es la boca del cañón."""
    p = Pieza("mazo", -29, -22, 96, 22, (0, 0), (46, 0))
    p.forma(c((-22, -2.3), (56, -2.3), (56, 2.3), (-22, 2.3)), CUERO, tinta=0.7, bisel=0.6, claro=0.1)
    p.forma([(-26.4, 0), (-23, -4.4), (-17.4, -3.4, 1), (-17.4, 3.4, 1), (-23, 4.4)], FILO, tinta=0.65, bisel=0.7)
    for x0, x1 in ((-14, 6), (18, 34)):
        p.forma(c((x0, -3), (x1, -3), (x1, 3), (x0, 3)), CARMIN, tinta=0.6, bisel=0.4, claro=-0.14)
        for i in range(int((x1 - x0) / 2.8)):
            p.raya([(x0 + 0.7 + i * 2.8, -2.9), (x0 + 2.2 + i * 2.8, 2.9)], TINTA, 0.45, 0.8)
    p.forma(c((46, -4.6), (56, -6.6), (56, 6.6), (46, 4.6)), HIERRO, bisel=0.8)
    # cabeza: bloque con aletas y boca de energía
    p.forma(c((56, -14.6), (62, -19), (82, -19), (86, -15), (86, 15), (82, 19), (62, 19), (56, 14.6)), HIERRO, bisel=1.4, claro=-0.05)
    for y in (-13, 13):
        p.raya([(59, y), (84, y)], TINTA, 0.6, 0.95)
        p.raya([(59, y + 0.9), (84, y + 0.9)], FILO[1], 0.4, 0.7)
    d = p.forma(c((60, -10.4), (81, -10.4), (81, 10.4), (60, 10.4)), HIERRO, bisel=1.0, claro=0.1)
    p.emblema(70.6, 0, 7.6)
    p.aranazos(d, 8)
    p.forma(c((84, -16.6), (90, -13.4), (90, 13.4), (84, 16.6)), FILO, bisel=0.9)
    boca = [(86, -9), (90, -8), (90, 8), (86, 9)]
    p.pinta(p.mascara(boca), OJO)
    p.raya([(89, -6.6), (89, 6.6)], hx("#ffd0c4"), 1.0, 0.95)
    p.brillo(boca, OJO, 2.4, 0.6)
    p.raya(boca + boca[:1], TINTA, 0.45, 0.85)
    for y in (-16, 16):
        p.tornillo(64.4, y, 1.0)
        p.tornillo(79.4, y, 1.0)
    return p


def capa_orvak():
    return _capa("capa__orvak", 60, 132, True)


def capa():
    return _capa("capa", 40, 74, False)


def capa_dren():
    return _capa("capa__dren", 52, 132, True)


PIEZAS = [cabeza, cabeza_sin, cabeza_dren, cabeza_dren_sin, torso, torso_dren, brazo, antebrazo, antebrazo_l,
          muslo, espinilla, bota, lanza, hombrera, hombrera_dren, capa, capa_dren,
          cabeza_orvak, torso_orvak, brasa_orvak, hombrera_orvak, antebrazo_orvak, antebrazo_l_orvak,
          espinilla_orvak, bota_orvak, mazo, capa_orvak]


def _hace(i):
    p = PIEZAS[i]()
    p.guarda()
    p.C = p.A = None
    return p


def main():
    os.makedirs(B.SALIDA, exist_ok=True)
    with Pool(min(6, os.cpu_count() or 2)) as grupo:
        pz = {p.nombre: p for p in grupo.map(_hace, range(len(PIEZAS)), 1)}
    B.escribe_anclas(SCRIPT, "PiezasGuardia", "korugar_guardia", "guardia_piezas.py", pz)
    print({n: p.im.size for n, p in pz.items()})
    if "--hoja" in sys.argv:
        W = Image.new("RGBA", (1920, 1300), (70, 78, 94, 255))
        x = y = alto = 0
        for p in sorted(pz.values(), key=lambda k: -k.im.height):
            if x + p.im.width > 1910:
                x, y, alto = 0, y + alto + 6, 0
            W.alpha_composite(p.im, (x, y))
            x, alto = x + p.im.width + 6, max(alto, p.im.height)
        W.convert("RGB").save(sys.argv[sys.argv.index("--hoja") + 1])


if __name__ == "__main__":
    main()
