"""Piezas PNG de los drones de Korugar (`DronKorugar`): el de combate y el de vigilancia.

Uso:  python herramientas/dron_piezas.py [--hoja salida.png]
Salida: assets/art/korugar_dron/<pieza>.png y las anclas en scripts/piezas_dron.gd
(no editar ese script a mano: se regenera).

Mismo trazo que `soldado_piezas.py`. El frente mira a +x. Acero y carmín, sin amarillo. Vuelan con
turbinas de empuje y no con hélices: también salen en órbita. `*__luz` son sus luces, aparte, para
que el juego las suba y las baje.
"""
import math
import os
import sys
from multiprocessing import Pool

from PIL import Image

import soldado_piezas as B
from soldado_piezas import ACERO, ACERO_OSC, CARMIN, CUERO, OJO, TINTA, Pieza, c, hx
from guardia_piezas import FILO, HIERRO

B.SALIDA = os.path.join(B.AQUI, "..", "assets", "art", "korugar_dron")
SCRIPT = os.path.join(B.AQUI, "..", "scripts", "piezas_dron.gd")
CLARIDAD = hx("#ffd0c4")


def casco():
    """Fuselaje de combate: morro en cuña con ojo en ranura, lomo alto y cola con deriva."""
    p = Pieza("casco", -66, -40, 58, 30, (0, 0), (20, 0))
    # deriva y cola
    p.forma(c((-40, -8), (-58, -33), (-49, -33), (-24, -12)), HIERRO, bisel=0.9, claro=-0.06)
    p.forma(c((-51.6, -24.5), (-57, -33), (-49.4, -33), (-42.4, -24.5)), CARMIN, tinta=0.6, bisel=0.5, claro=-0.1)
    p.forma(c((-60, -5), (-36, -10), (-30, 8), (-54, 5)), ACERO_OSC, bisel=0.9)
    p.forma(c((-62, -4), (-56, -5.6), (-55, 4.6), (-61, 4)), HIERRO, bisel=0.6)
    # vientre
    p.forma(c((-38, 2), (40, 4), (30, 15), (12, 19), (-18, 17), (-34, 11)), ACERO_OSC, bisel=0.9, claro=-0.08)
    for x in (-24, -19, -14):
        p.raya([(x, 9), (x + 2, 15)], TINTA, 1.0)
    # lomo y morro
    m = p.forma(c((-40, -8), (-22, -19), (8, -21), (28, -14), (50, 1), (46, 7), (24, 9), (-36, 7)), ACERO, bisel=1.4)
    p.panel([(7, -21), (13, -8), (10, 8)], m)
    p.panel([(-24, -18), (-20, 7)], m)
    p.panel([(-38, 1), (12, 1.6)], m)
    # visera del ojo
    p.forma(c((13, -15), (28, -12.6), (45, -1.6), (47, 3), (30, 4), (15, -3)), CUERO, tinta=0.6, bisel=0.5, claro=0.05)
    r = [(20, -8), (30, -5.6), (43.6, 0.8), (43, 2.2), (29, -0.8), (20.4, -4.6)]
    p.pinta(p.mascara(r), hx("#5a1518"))
    p.raya(r + r[:1], TINTA, 0.5)
    # carmín: banda del morro y filete del costado
    p.raya([(16, 5.4), (46, 5)], CARMIN[1], 2.0, 1, m)
    p.raya([(16, 4.2), (46, 3.8)], TINTA, 0.5, 1, m)
    p.raya([(-37, 4.4), (10, 5.2)], CARMIN[1], 1.5, 1, m)
    for x, y in ((-20, -14), (4, -17.6), (17, 1), (-36, -4)):
        p.tornillo(x, y, 0.8)
    p.aranazos(m, 14)
    # toma de aire del lomo
    p.forma(c((-14, -20), (-8, -26), (4, -26), (9, -20)), HIERRO, bisel=0.8)
    p.raya([(4.6, -24.6), (7.6, -21)], TINTA, 1.4)
    return p


def casco_luz():
    p = Pieza("casco__luz", -66, -40, 58, 30, (0, 0), (20, 0))
    r = [(20, -8), (30, -5.6), (43.6, 0.8), (43, 2.2), (29, -0.8), (20.4, -4.6)]
    p.pinta(p.mascara(r), OJO)
    p.raya([(23, -5.8), (30, -3.4), (41, 1)], CLARIDAD, 0.9)
    e = [(-56.4, -31.6), (-51, -31.6), (-50, -29.8), (-55.2, -29.8)]
    p.pinta(p.mascara(e), OJO)
    return p


def turbina():
    """Góndola de empuje: toma arriba, anillo carmín y tobera abajo. Origen en su eje de giro."""
    p = Pieza("turbina", -25, -20, 25, 22, (0, 0), (0, 12))
    p.forma(c((-13, 9), (13, 9), (10, 16.6), (-10, 16.6)), CUERO, bisel=0.7, claro=0.04)
    p.pinta(p.mascara([(-8.6, 14.6), (8.6, 14.6), (8, 16.4), (-8, 16.4)]), OJO)
    p.raya([(-6.4, 15.7), (6.4, 15.7)], CLARIDAD, 0.7)
    p.forma(c((-16.6, -12.6), (-13, -16.6), (13, -16.6), (16.6, -12.6)), CUERO, bisel=0.6)
    for i in range(8):
        x = -11.4 + i * 3.2
        p.raya([(x, -16), (x + 0.9, -13)], ACERO[2], 0.5, 0.6)
    m = p.forma([(-20, -11, 1), (-17, -13.6, 1), (17, -13.6, 1), (20, -11, 1), (19, 4), (15.4, 11.4, 1), (-15.4, 11.4, 1), (-19, 4)], HIERRO, bisel=1.4, claro=0.04)
    p.raya([(-20, -7.4), (20, -7.4)], CARMIN[1], 2.6, 1, m)
    for y in (-8.9, -5.9):
        p.raya([(-20, y), (20, y)], TINTA, 0.5, 1, m)
    p.panel([(-11, -5.6), (-9.6, 11)], m)
    p.panel([(11, -5.6), (9.6, 11)], m)
    p.emblema(0, 2.6, 5.8)
    for x in (-15.6, 15.6):
        p.tornillo(x, 1, 0.8)
    p.aranazos(m, 7)
    return p


def canon():
    """Cañón doble de barbilla. Origen en la rótula; bocas a 36 unidades."""
    p = Pieza("canon", -13, -11, 42, 12, (0, 0), (36, 0))
    for y in (3.4, -2.6):
        p.forma(c((6, y - 1.9), (31, y - 1.7), (31, y + 1.7), (6, y + 1.9)), ACERO_OSC, tinta=0.65, bisel=0.6)
        p.forma(c((28, y - 2.7), (36, y - 2.4), (36, y + 2.4), (28, y + 2.7)), FILO, tinta=0.65, bisel=0.6, claro=-0.08)
        for x in (12, 15.4, 18.8):
            p.raya([(x, y - 1.4), (x, y + 1.4)], TINTA, 0.9)
        p.raya([(35, y - 1.2), (35, y + 1.2)], OJO, 0.8)
    m = p.forma(c((-8, -6.6), (8, -6.8), (13, -3), (13, 4.6), (8, 7.6), (-8, 7)), HIERRO, bisel=0.9)
    p.raya([(8.6, -5), (8.6, 6)], CARMIN[1], 1.5, 1, m)
    p.forma([(0, -5), (5, 0), (0, 5), (-5, 0)], ACERO, tinta=0.65, bisel=0.8)
    p.tornillo(0, 0, 1.5)
    return p


def vigia():
    """Dron de vigilancia: disco simétrico con antena. Las góndolas van a los lados."""
    p = Pieza("vigia", -60, -40, 60, 24, (0, 0), (20, 0))
    p.raya([(6, -20), (10, -36)], TINTA, 0.1)
    p.forma(c((8, -22), (9.2, -37), (10.8, -37), (12, -22)), FILO, tinta=0.6, bisel=0.3)
    for s in (-1, 1):   # brazos
        p.forma(c((s * 24, -9), (s * 52, -7), (s * 52, -1), (s * 24, 5)), ACERO_OSC, bisel=0.7)
    p.forma([(-28, 2, 1), (28, 2, 1), (18, 12), (0, 15.4), (-18, 12)], CUERO, bisel=0.8, claro=0.06)
    m = p.forma([(-38, -3, 1), (-26, -14), (0, -20), (26, -14), (38, -3, 1), (30, 5, 1), (-30, 5, 1)], ACERO, bisel=1.4)
    p.forma([(-15, -16, 1), (-9, -23), (9, -23), (15, -16, 1)], HIERRO, bisel=0.8)
    p.raya([(-37, -0.4), (37, -0.4)], CARMIN[1], 2.2, 1, m)
    for y in (-1.7, 0.9):
        p.raya([(-38, y), (38, y)], TINTA, 0.5, 1, m)
    p.panel([(-19, -16.6), (-22, 5)], m)
    p.panel([(19, -16.6), (22, 5)], m)
    p.emblema(0, -9.4, 6.0)
    for x in (-28.6, 28.6):
        p.tornillo(x, -6, 0.8)
    p.aranazos(m, 9)
    return p


def foco():
    """Ojo del vigía: esfera con lente. Origen en su centro; la lente mira a +x."""
    p = Pieza("foco", -13, -13, 16, 13, (0, 0), (10, 0))
    e = [(9.6 * math.cos(i * math.pi / 8), 9.6 * math.sin(i * math.pi / 8)) for i in range(16)]
    m = p.forma(e, HIERRO, bisel=1.0)
    p.raya([(1.4, -9.4), (3.6, 0), (1.4, 9.4)], CARMIN[1], 1.3, 1, m)
    p.forma(c((4.6, -7), (11.6, -6), (11.6, 6), (4.6, 7)), CUERO, tinta=0.65, bisel=0.6)
    p.pinta(p.mascara([(10.4, -5), (12.8, -4), (13.4, 0), (12.8, 4), (10.4, 5)]), hx("#e9eef6"))
    p.raya([(10.4, -5), (12.8, -4), (13.4, 0), (12.8, 4), (10.4, 5)], TINTA, 0.5)
    return p


PIEZAS = [casco, casco_luz, turbina, canon, vigia, foco]


def _hace(i):
    p = PIEZAS[i]()
    p.guarda()
    p.C = p.A = None
    return p


def main():
    os.makedirs(B.SALIDA, exist_ok=True)
    with Pool(min(6, os.cpu_count() or 2)) as grupo:
        pz = {p.nombre: p for p in grupo.map(_hace, range(len(PIEZAS)), 1)}
    B.escribe_anclas(SCRIPT, "PiezasDron", "korugar_dron", "dron_piezas.py", pz)
    print({n: p.im.size for n, p in pz.items()})
    if "--hoja" in sys.argv:
        W = Image.new("RGBA", (1400, 800), (70, 78, 94, 255))

        def pon(n, x, y, luz=1.0):
            q = pz[n]
            im = q.im if luz == 1.0 else Image.merge("RGBA", [k.point(lambda v: int(v * luz)) for k in q.im.split()[:3]] + [q.im.split()[3]])
            ax, ay = q.ancla(q.a)
            W.alpha_composite(im, (round(x - ax), round(y - ay)))

        k = B.K
        for n, x, y, l in (("turbina", 4, -13, 0.55), ("canon", 20, 14, 1), ("casco", 0, 0, 1), ("casco__luz", 0, 0, 1), ("turbina", -11, -4, 1)):
            pon(n, 380 + x * k, 230 + y * k, l)
        for n, x, y, l in (("foco", 0, 13, 1), ("vigia", 0, 0, 1), ("turbina", -50, -4, 1), ("turbina", 50, -4, 1)):
            pon(n, 1000 + x * k, 230 + y * k, l)
        x = 10
        for n in ("turbina", "canon", "foco"):
            W.alpha_composite(pz[n].im, (x, 540))
            x += pz[n].im.width + 20
        W.convert("RGB").save(sys.argv[sys.argv.index("--hoja") + 1])


if __name__ == "__main__":
    main()
