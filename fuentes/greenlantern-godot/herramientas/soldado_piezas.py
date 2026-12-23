"""Piezas PNG del soldado de Korugar (`SoldierRig.uniforme_korugar`): ilustración 2D por código.

Uso:  python herramientas/soldado_piezas.py [--previa salida.png]
Salida: assets/art/korugar_soldado/<pieza>.png y las anclas en scripts/piezas_soldado.gd
(no editar ese script a mano: se regenera).

Mismo acabado que las piezas de Hal: tinta de cómic, planos de color con un punto de degradado y
líneas de panel. Se dibuja en unidades de juego (K px por unidad), con el miembro colgando hacia
abajo y el frente hacia +x; el origen de cada pieza es su primera articulación.
Uniforme: acero azulado y carmín, sin amarillo. Emblema del gobierno: hexágono con una línea
vertical y dos galones que apuntan a ella.
"""
import math
import os
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

AQUI = os.path.dirname(os.path.abspath(__file__))
SALIDA = os.path.join(AQUI, "..", "assets", "art", "korugar_soldado")
SCRIPT = os.path.join(AQUI, "..", "scripts", "piezas_soldado.gd")
K = 5.2          # px por unidad en el PNG (como las piezas de Hal)
SS = 3           # supermuestreo
Q = K * SS
LUZ = (0.5, -0.86)


def hx(s):
    return np.array([int(s[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255.0


# cada material: sombra, medio, luz
ACERO = [hx("#28313f"), hx("#4f5f76"), hx("#8b9db8")]
ACERO_OSC = [hx("#181e29"), hx("#2d3746"), hx("#566479")]
TELA = [hx("#0f1218"), hx("#20252f"), hx("#3a4250")]
CARMIN = [hx("#5c0f1b"), hx("#b32231"), hx("#ea5a5c")]
CUERO = [hx("#12141a"), hx("#262a34"), hx("#474e5d")]
TINTA = hx("#07090d")
OJO = hx("#ff5648")


def curva(pts, n=14):
    """Contorno cerrado: puntos suaves, o esquinas si llevan un tercer valor."""
    P = [np.array(p[:2], np.float32) for p in pts]
    esq = [len(p) > 2 for p in pts]
    out = []
    m = len(P)
    for i in range(m):
        a, b = P[i], P[(i + 1) % m]
        ta = (b - a) if esq[i] else (b - P[i - 1]) * 0.5
        tb = (b - a) if esq[(i + 1) % m] else (P[(i + 2) % m] - a) * 0.5
        if esq[i] and esq[(i + 1) % m]:
            out.append(tuple(a))
            continue
        for j in range(n):
            t = j / n
            h = (2 * t**3 - 3 * t**2 + 1, t**3 - 2 * t**2 + t, -2 * t**3 + 3 * t**2, t**3 - t**2)
            out.append(tuple(h[0] * a + h[1] * ta + h[2] * b + h[3] * tb))
    return out


def c(*pts):
    """Todos los puntos son esquinas."""
    return [(x, y, 1) for x, y in pts]


class Pieza:
    def __init__(self, nombre, x0, y0, x1, y1, a, b):
        self.nombre, self.o, self.a, self.b = nombre, (x0, y0), a, b
        self.w, self.h = int((x1 - x0) * Q), int((y1 - y0) * Q)
        self.C = np.zeros((self.h, self.w, 3), np.float32)
        self.A = np.zeros((self.h, self.w), np.float32)
        self.rng = np.random.default_rng(len(nombre) * 97 + ord(nombre[0]))

    def _px(self, pts):
        return [((x - self.o[0]) * Q, (y - self.o[1]) * Q) for x, y in pts]

    def mascara(self, pts, trazo=0.0, cerrado=True, blur=0.0):
        im = Image.new("L", (self.w, self.h), 0)
        d = ImageDraw.Draw(im)
        P = self._px(pts)
        if trazo:
            g = max(1, int(round(trazo * Q)))
            d.line(P + ([P[0], P[1]] if cerrado else []), fill=255, width=g, joint="curve")
            if not cerrado:
                for x, y in (P[0], P[-1]):
                    d.ellipse([x - g / 2, y - g / 2, x + g / 2, y + g / 2], fill=255)
        else:
            d.polygon(P, fill=255)
        if blur:
            im = im.filter(ImageFilter.GaussianBlur(blur * Q))
        return np.asarray(im, np.float32) / 255.0

    def pinta(self, m, col, dentro=False):
        """`col`: RGB o mapa HxWx3. `dentro`: solo sobre lo ya pintado."""
        if dentro:
            m = m * self.A
        self.C = self.C * (1 - m[..., None]) + col * m[..., None]
        if not dentro:
            self.A = self.A * (1 - m) + m

    @staticmethod
    def _corre(m, dx, dy):
        out = np.zeros_like(m)
        h, w = m.shape
        dx, dy = int(round(dx)), int(round(dy))
        ys, xs = slice(max(dy, 0), min(h + dy, h)), slice(max(dx, 0), min(w + dx, w))
        yo, xo = slice(max(-dy, 0), min(h - dy, h)), slice(max(-dx, 0), min(w - dx, w))
        out[ys, xs] = m[yo, xo]
        return out

    def forma(self, pts, mat, tinta=0.78, bisel=0.0, recorta=None, claro=0.0, sombra_a=0.45):
        """Volumen: tono según lo que gira la superficie a lo ancho, en planos de cómic."""
        P = curva(pts)
        m = self.mascara(P)
        if recorta is not None:
            m = m * recorta
        if sombra_a and self.A.max() > 0:   # sombra de contacto sobre lo de debajo
            s = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.9 * Q)), np.float32) / 255.0
            s = self._corre(s, -0.4 * Q, 1.5 * Q)
            self.C *= (1 - s * sombra_a)[..., None]
        on = m > 0.5
        fil = np.where(on.any(1))[0]
        if len(fil) == 0:
            return m
        X = np.arange(self.w, dtype=np.float32)[None, :]
        izq = np.where(on.any(1), on.argmax(1), 0).astype(np.float32)[:, None]
        der = np.where(on.any(1), self.w - 1 - on[:, ::-1].argmax(1), 1).astype(np.float32)[:, None]
        u = np.clip((X - izq) / np.maximum(der - izq, 1) * 2 - 1, -1, 1)
        v = np.clip((np.arange(self.h, dtype=np.float32)[:, None] - fil[0]) / max(fil[-1] - fil[0], 1), 0, 1)
        l = 0.5 + 0.42 * (u * 0.62 + np.sqrt(1 - u * u) * 0.78 - 0.45) - 0.2 * (v - 0.35) + claro
        # planos: tres tonos con el paso apenas suavizado, más un poco de degradado
        paso = lambda e, x, s=0.018: np.clip((x - e) / s + 0.5, 0, 1)
        t = 0.62 * (0.42 * paso(0.36, l) + 0.33 * paso(0.52, l) + 0.25 * paso(0.665, l)) + 0.38 * np.clip(l * 1.25 - 0.12, 0, 1)
        t = t[..., None]
        col = np.where(t < 0.5, mat[0] + (mat[1] - mat[0]) * (t * 2), mat[1] + (mat[2] - mat[1]) * (t * 2 - 1))
        if bisel:
            hi = m * (1 - self._corre(m, -LUZ[0] * bisel * Q, -LUZ[1] * bisel * Q))
            lo = m * (1 - self._corre(m, LUZ[0] * bisel * Q, LUZ[1] * bisel * Q))
            col = col + (np.minimum(mat[2] * 1.18, 1.0) - col) * (hi * 0.8)[..., None]
            col = col + (mat[0] * 0.75 - col) * (lo * 0.6)[..., None]
        self.pinta(m, col)
        if tinta:
            tr = self.mascara(P, tinta)
            self.pinta(tr if recorta is None else tr * recorta, TINTA)
        return m

    def raya(self, pts, col=TINTA, ancho=0.45, alfa=1.0, m=None, blur=0.0):
        k = self.mascara(pts, ancho, False, blur) * alfa
        self.pinta(k if m is None else k * m, col, dentro=True)

    def panel(self, pts, m=None):
        """Junta entre placas: ranura oscura con su filo claro."""
        self.raya([(x + 0.32, y + 0.42) for x, y in pts], ACERO[2], 0.28, 0.5, m)
        self.raya(pts, TINTA, 0.5, 0.95, m)

    def trama(self, m, paso=1.5):
        """Tejido técnico: rombos finos."""
        Y, X = np.mgrid[0:self.h, 0:self.w].astype(np.float32) / Q
        k = (np.abs(((X + Y) / paso) % 1 - 0.5) < 0.09) | (np.abs(((X - Y) / paso) % 1 - 0.5) < 0.09)
        self.pinta(m * k * 0.35, TELA[0], dentro=True)

    def aranazos(self, m, n=7):
        """Uso: marcas cortas en el acero."""
        ys, xs = np.where(m > 0.9)
        for i in self.rng.integers(0, len(ys), n):
            x, y = xs[i] / Q + self.o[0], ys[i] / Q + self.o[1]
            g, a = self.rng.uniform(0.8, 2.4), self.rng.uniform(-0.9, 0.3)
            self.raya([(x, y), (x + g * math.cos(a), y + g * math.sin(a))], ACERO[2], 0.16, 0.5, m)

    def tornillo(self, x, y, r=0.7):
        e = [(x + r * math.cos(i * math.pi / 6), y + r * math.sin(i * math.pi / 6)) for i in range(12)]
        self.pinta(self.mascara(e), TINTA, True)
        self.pinta(self.mascara([(px * 0.55 + x * 0.45 + 0.1, py * 0.55 + y * 0.45 - 0.12) for px, py in e]), ACERO[2], True)

    def emblema(self, x, y, r, col=None):
        col = CARMIN[1] if col is None else col
        hexa = [(x + r * 0.8 * math.sin(i * math.pi / 3), y - r * math.cos(i * math.pi / 3)) for i in range(6)]
        self.pinta(self.mascara(hexa), TINTA, True)
        self.raya(hexa + hexa[:1], col, r * 0.2)
        self.raya([(x, y - r * 0.6), (x, y + r * 0.6)], col, r * 0.17)
        for s in (-1, 1):
            self.raya([(x + s * r * 0.5, y - r * 0.36), (x + s * r * 0.2, y), (x + s * r * 0.5, y + r * 0.36)], col, r * 0.17)

    def brillo(self, pts, col, r=1.6, fuerza=0.7):
        """Luz propia: ilumina lo de alrededor."""
        g = self.mascara(pts, blur=r) * fuerza
        self.C = np.minimum(self.C + col * (g * self.A)[..., None], 1.0)

    def oculta(self, x, y, rx, ry, k=0.5):
        """Sombra fija donde otra pieza tapa a esta (axila, ingle, corva): une el cuerpo."""
        Y, X = np.mgrid[0:self.h, 0:self.w].astype(np.float32) / Q
        d = np.sqrt(((X + self.o[0] - x) / rx) ** 2 + ((Y + self.o[1] - y) / ry) ** 2)
        self.C *= (1 - k * np.clip(1.25 - d, 0, 1) ** 0.8 * (d < 1.25))[..., None]

    def guarda(self):
        a = self.A[..., None]
        prem = np.concatenate([self.C * a, a], 2)
        w, h = round(self.w / SS), round(self.h / SS)
        can = [np.asarray(Image.fromarray(prem[..., i]).resize((w, h), Image.LANCZOS)) for i in range(4)]
        al = np.clip(can[3], 0, 1)
        rgb = np.stack([np.clip(k / np.maximum(al, 1e-4), 0, 1) for k in can[:3]], 2)
        rgb[al < 0.004] = TINTA
        im = Image.fromarray((np.dstack([rgb, al]) * 255 + 0.5).astype(np.uint8), "RGBA")
        im.save(os.path.join(SALIDA, self.nombre + ".png"))
        self.im = im
        return im

    def ancla(self, p):
        return ((p[0] - self.o[0]) * K, (p[1] - self.o[1]) * K)


# ---------------------------------------------------------------- piezas
# Cuerpo en tres cuartos: el lado cercano (derecho) manda y del lejano asoma una franja.

def _cabeza(nombre, ojo):
    p = Pieza(nombre, -21, -24, 21, 27, (0, 0), (0, 16.6))
    m = p.forma([(-8.6, 4, 1), (6, 6, 1), (8, 24, 1), (-11, 24, 1)], TELA)
    for y in (15.5, 18.5, 21.5):
        p.raya([(-10, y), (8, y + 1)], TELA[2], 0.35, 0.8, m)
    p.oculta(0, 13, 14, 6, 0.6)
    p.forma(c((-13, 3), (-16.8, 12), (-10.6, 15), (-3, 12), (-4, 4)), ACERO_OSC, bisel=0.7)
    casco = p.forma([(-13, 8, 1), (-15.2, 0), (-13.2, -9.2), (-6, -15.2), (3, -16.2), (10.4, -13), (15, -6.6, 1), (15.4, 2, 1), (4, 9, 1), (-4, 9, 1)], ACERO, bisel=0.8, claro=0.03)
    p.forma([(-13.8, -8.8, 1), (-8.8, -15.8), (-1, -19), (6.8, -18.2, 1), (11, -13, 1), (4, -15), (-4.5, -13.8), (-10.6, -7.8, 1)], CARMIN, bisel=0.6)
    p.panel([(-12.2, -3.5), (-7, -7.5), (0.5, -9)], casco)
    p.forma(c((-0.5, -5.8), (16, -7), (16.8, 2.4), (2.4, 3.6)), [TINTA] * 3, tinta=0.7, sombra_a=0)
    jaw = p.forma(c((-3.5, 2.6), (3, 3.4), (16.4, 1.8), (15.2, 9.2), (9.8, 14.4), (2, 12.8), (-4.5, 8.6)), ACERO_OSC, bisel=0.8, claro=0.05)
    p.panel([(4.4, 4), (6.4, 8.4), (3.8, 12.6)], jaw)
    for i in range(3):
        p.raya([(9.2 + i * 2.1, 6), (8.4 + i * 2.1, 10.4 - i * 0.7)], TINTA, 0.7)
    p.forma(c((-3.4, -7.6), (3, -10.4), (13, -11.2), (17.6, -4.6), (10, -5.2), (1.6, -4.2)), ACERO, bisel=0.7, claro=0.1)
    vis = [(2.6, -2.8), (16.3, -3.7), (16.6, 0), (4.2, 0.9)]
    if ojo:
        p.pinta(p.mascara(vis), OJO)
        p.raya([(4, -1.8), (16.2, -2.6)], hx("#ffd0c4"), 0.65, 0.95)
        p.raya([(4.4, 0.7), (16.2, -0.2)], CARMIN[0], 0.6, 0.8)
        p.brillo(vis, OJO, 1.7, 0.45)
    else:
        p.pinta(p.mascara(vis), hx("#3a1218"))
        p.raya([(4, -1.8), (16.2, -2.6)], hx("#6e2a30"), 0.5, 0.8)
    p.forma([(-7.4 + 4 * math.cos(i * math.pi / 4), 1 + 4 * math.sin(i * math.pi / 4)) for i in range(8)], ACERO_OSC, bisel=0.5)
    p.raya([(-9.4, 1), (-5.4, 1)], CARMIN[1], 1.0)
    p.aranazos(casco, 6)
    return p


def cabeza():
    return _cabeza("head", True)


def cabeza_apagada():
    """Rendido: el visor sin luz."""
    return _cabeza("head__sin", False)


def torso():
    p = Pieza("torso", -31, -13, 28, 76, (0, 0), (0, 56))
    p.forma(c((-15, 2), (-23.6, 4), (-25.4, 11), (-24.4, 25), (-14, 29)), ACERO_OSC, bisel=0.8, claro=-0.08)
    luz = [(-23.4, 10), (-21.8, 10), (-21.2, 20), (-22.6, 20)]
    p.pinta(p.mascara(luz), OJO)
    p.brillo(luz, OJO, 1.3, 0.5)
    # cuerpo: espalda ancha, cintura recogida, cadera
    tela = p.forma([(-12, -6), (8, -7), (16, 0), (19, 13), (16.6, 27), (12.6, 40), (13.6, 50), (13, 61, 1), (3, 66, 1), (-13, 62, 1), (-14.6, 52), (-11.4, 41), (-14, 28), (-18.6, 13), (-16.6, 0)], TELA)
    p.trama(tela)
    esp = p.forma([(-6, -6.5, 1), (-14.6, -4), (-20.4, 9), (-17.8, 26, 1), (-10.6, 32, 1), (-8, 14)], ACERO_OSC, bisel=0.8, claro=-0.05)
    p.panel([(-19.4, 13), (-8.4, 16)], esp)
    # vientre: láminas en V alrededor del eje del cuerpo (x = 8)
    for y, k in ((42.4, 0.86), (36.6, 0.94), (30.6, 1.0)):
        p.forma([(8 - 11.4 * k, y - 3.4, 1), (8, y - 0.6, 1), (8 + 8.6 * k, y - 4, 1), (8 + 8 * k, y + 3, 1), (8, y + 7.4, 1), (8 - 11 * k, y + 3.8, 1)], ACERO_OSC, bisel=0.6)
        p.raya([(8, y - 0.4), (8, y + 7)], TINTA, 0.45)
    # peto: dos pectorales, el lejano en escorzo
    lej = p.forma([(8.4, -7.4, 1), (13.6, -6), (19.4, 1.4), (22, 12), (20, 22.6, 1), (14, 27.4), (8.4, 27.6, 1)], ACERO, bisel=0.9, claro=0.07)
    cer = p.forma([(-6.4, -7, 1), (2, -8, 1), (8.4, -7.4, 1), (8.4, 27.6, 1), (0, 28.4), (-7.4, 23, 1), (-9.8, 10)], ACERO, bisel=0.9, claro=0.02)
    p.panel([(-8.8, 16.4), (-1, 20.4), (8.4, 19.2)], cer)
    p.panel([(8.4, 19.2), (15, 18.8), (21, 15.2)], lej)
    p.forma(c((-8, 11), (-1.6, 13.4), (-1.8, 17.6), (-8.2, 15)), CARMIN, tinta=0.5, bisel=0.4, sombra_a=0.2)
    for i in range(2):   # galones
        p.raya([(11.4, 6 + i * 3.4), (14.6, 8.4 + i * 3.4), (18.6, 5 + i * 3.4)], CARMIN[1], 1.2, 1, lej)
    p.tornillo(5.4, -4.4, 0.6)
    p.tornillo(5.2, 24.6, 0.6)
    p.aranazos(cer, 6)
    p.aranazos(lej, 5)
    p.forma(c((-10.4, -8.6), (11, -9.8), (15.4, -3), (7.6, 1.6), (-13, -1.2)), ACERO_OSC, bisel=0.8)
    p.raya([(-11.6, -2.8), (7.6, -0.4), (14, -4)], CARMIN[1], 0.9)
    p.oculta(0, -9, 14, 5, 0.6)          # bajo el casco
    p.oculta(-3, 10, 12, 17, 0.5)        # bajo el hombro cercano
    # faldón y cinturón
    p.forma(c((-15.6, 52), (-8, 53), (-9, 67.6), (-16.8, 63)), ACERO_OSC, bisel=0.7, claro=-0.06)
    p.forma(c((8, 53), (14.2, 51.4), (17.2, 62), (12.6, 68.6), (7.6, 66)), ACERO_OSC, bisel=0.7, claro=0.03)
    fal = p.forma(c((-9.4, 53), (3.4, 53.4), (3, 67), (-3.6, 71.6), (-10.6, 66.4)), ACERO, bisel=0.8, claro=-0.05)
    p.raya([(-10, 63.6), (-3.6, 68.4), (2.8, 64.2)], CARMIN[1], 1.1, 1, fal)
    pan = p.forma(c((3, 53.4), (9, 53), (9.8, 68), (6.4, 72.6), (3, 68.4)), CARMIN, bisel=0.5, claro=-0.05)
    p.raya([(6.2, 54), (6.4, 71)], CARMIN[0], 0.5, 0.8, pan)
    p.oculta(0, 55, 19, 5, 0.55)
    cin = p.forma(c((-15.2, 47), (7, 48.8), (14, 46.4), (14.6, 52.6), (7, 55.4), (-15.8, 53.4)), CUERO, claro=0.03)
    p.raya([(-14.6, 48.4), (7, 50.2), (13.6, 47.8)], CUERO[2], 0.4, 0.8, cin)
    for x in (-13, -6.4):
        p.forma(c((x, 46.6), (x + 5.4, 47.2), (x + 5.4, 55.8), (x, 55.2)), CUERO, tinta=0.6, bisel=0.5, claro=0.09)
        p.raya([(x + 0.2, 49.6), (x + 5.2, 50.2)], TINTA, 0.4)
    p.forma(c((4, 47), (11.6, 46.4), (12.6, 50.6), (11.4, 55.4), (4.4, 56), (3, 51.4)), ACERO, tinta=0.65, bisel=0.6)
    p.emblema(7.8, 51.2, 3)
    return p


def brazo():
    p = Pieza("upper_arm", -15, -16, 15, 41, (0, 0), (0, 31))
    m = p.forma([(-7.6, -4), (0, -8.6), (7.4, -4), (8.6, 9), (8, 19), (5.8, 30), (0, 36), (-5.8, 30), (-7.2, 18), (-7.8, 8)], TELA)
    p.trama(m)
    p.raya([(5.4, 14), (3, 22), (3.4, 30)], TELA[2], 0.45, 0.8, m)
    p.forma([(-9.4, 6, 1), (9.8, 5, 1), (9, 12.6, 1), (0, 15.2), (-8.6, 12.8, 1)], ACERO_OSC, bisel=0.7, claro=-0.03)
    d = p.forma([(-10.8, -1), (-8, -8.8), (0.6, -11.8), (8.6, -8.6), (11.4, -0.6), (10.6, 6.2, 1), (0, 9), (-10.6, 6.8, 1)], ACERO, bisel=0.9, claro=0.05)
    p.raya([(-10.4, 4.6), (0, 6.8), (10.6, 4)], CARMIN[1], 1.4, 1, d)
    p.raya([(-10.6, 3.4), (0, 5.6), (11, 2.8)], TINTA, 0.4, 1, d)
    p.emblema(0.8, -3, 4.2)
    p.oculta(0, 34, 9, 9, 0.55)
    p.aranazos(d, 6)
    return p


def _antebrazo(nombre, atras):
    p = Pieza(nombre, -13, -11, 13, 41, (0, 0), (0, 29))
    m = p.forma([(-6, -4), (0, -7), (6, -4), (7.4, 5), (5, 22), (-4.6, 22), (-7, 7)], TELA)
    p.trama(m)
    p.forma([(-4.6, 20, 1), (4.8, 20, 1), (6.8, 25.4), (6.8, 31), (3.8, 34.6), (-2.6, 34.8), (-6, 31.4), (-5.8, 25)], CUERO, claro=0.07)
    if atras:
        p.raya([(-4.4, 30.6), (4.6, 31.4)], TINTA, 0.5)
    else:
        p.forma([(-5, 23.4), (0, 22.6), (5.8, 24), (6, 28), (0, 28.6), (-5.4, 28)], ACERO_OSC, tinta=0.5, bisel=0.45, sombra_a=0.25)
        for i in range(3):
            x = -3 + i * 3.0
            p.raya([(x, 28.6), (x + 0.3, 34.2)], TINTA, 0.5)
    # guantelete: ancho en el codo, estrecho en la muñeca
    g = p.forma([(-7.2, 1.6, 1), (7.8, 0.8, 1), (9, 6.4), (7.8, 14), (5.8, 22, 1), (-5.4, 22.2, 1), (-7.2, 14), (-8.4, 7)], ACERO, bisel=0.8)
    p.panel([(-7.4, 15), (7.4, 14.4)], g)
    p.forma(c((-0.8, 3.4), (4, 3.2), (3, 13), (-0.6, 13.2)), CARMIN if not atras else ACERO_OSC, tinta=0.5, bisel=0.45, sombra_a=0.15)
    p.tornillo(-3.8, 19.4, 0.55)
    p.tornillo(4, 19.2, 0.55)
    p.aranazos(g, 5)
    p.forma([(-5, -5, 1), (2.6, -6.4, 1), (6, -1.4, 1), (3.4, 3.4, 1), (-5.2, 2.8, 1)], ACERO_OSC, tinta=0.65, bisel=0.6)
    return p


def antebrazo():
    return _antebrazo("forearm", False)


def antebrazo_l():
    return _antebrazo("forearm_l", True)


def dedos():
    """Los dedos de la mano de apoyo, por delante del guardamanos."""
    p = Pieza("dedos", -8, -6, 8, 6, (0, 0), (0, 5))
    for i in range(4):
        x = 4.5 - i * 3.0
        p.forma([(x - 1.4, 3.4), (x - 1.6, -0.6), (x, -2.4), (x + 1.6, -0.6), (x + 1.4, 3.4)], CUERO, tinta=0.55, claro=0.12, sombra_a=0.15)
    return p


def muslo():
    p = Pieza("thigh", -18, -18, 18, 56, (0, 0), (0, 44))
    # cuádriceps delante, bíceps femoral detrás, rodilla estrecha
    m = p.forma([(-12.6, -4), (-6, -13), (4.6, -14), (12, -7), (13.8, 6), (12, 20), (8.4, 34), (7, 45), (3, 50), (-3.4, 50), (-7, 44), (-9.2, 30), (-12.6, 14)], TELA)
    p.trama(m)
    p.raya([(-6, 6), (-3.6, 22), (-4.4, 38)], TELA[2], 0.45, 0.8, m)
    for y in (14, 27):
        p.forma(c((-14, y), (5, y - 1.6), (5, y + 2.6), (-13, y + 4.2)), CUERO, tinta=0.55, bisel=0.4, recorta=m)
    q = p.forma([(-0.6, 5, 1), (11.6, 1.4, 1), (15, 9), (12.6, 24), (8.8, 34, 1), (4.4, 37, 1), (0.6, 30, 1)], ACERO, bisel=0.9, claro=-0.03)
    p.panel([(6.2, 3), (7.8, 18), (5.4, 36)], q)
    p.oculta(6, 34, 14, 16, 0.3)
    p.raya([(-0.6, 9.4), (15, 5.8)], CARMIN[1], 1.2, 1, q)
    p.tornillo(2.6, 28)
    p.aranazos(q, 6)
    p.oculta(0, -2, 17, 17, 0.6)         # bajo el faldón
    p.oculta(-2, 48, 10, 9, 0.5)
    return p


def espinilla():
    p = Pieza("shin", -16, -13, 15, 45, (0, 0), (0, 43))
    m = p.forma([(-6.6, -4), (0, -8), (6.8, -4), (7.4, 6), (6, 20), (4.6, 32), (4.4, 36.4, 1), (-4.4, 36.4, 1), (-5.2, 31), (-10.8, 17), (-10.4, 8), (-7.4, 2)], TELA)
    p.trama(m)
    p.forma([(-6.4, 6, 1), (-11.8, 10), (-11.4, 19), (-7, 30, 1), (-3, 30, 1), (-3.6, 12, 1)], ACERO_OSC, bisel=0.7, claro=-0.05)
    g = p.forma([(-3.4, 5.4, 1), (7.4, 4.4, 1), (9.4, 12), (7.4, 26), (5.6, 35.6, 1), (-3.6, 35.6, 1), (-2.6, 20)], ACERO_OSC, bisel=0.9, claro=0.1)
    p.panel([(3.6, 6), (4.6, 20), (2.4, 35.4)], g)
    p.aranazos(g, 7)
    p.oculta(0, 36, 10, 7, 0.55)
    r = p.forma(c((-2.6, -6), (5, -7.4), (9.4, -1.6), (7.6, 5.2), (1.6, 7.2), (-3.4, 1.2)), ACERO, bisel=0.8, claro=0.03)
    p.raya([(-3, 0.2), (3, 2.2), (9, -0.6)], CARMIN[1], 1.0, 1, r)
    return p


def bota():
    p = Pieza("boot", -14, -20, 25, 4, (0, -10), (0, 0))
    b = p.forma([(-7.4, -17.4, 1), (6.8, -17.4, 1), (7.8, -10.4), (14.6, -7.4), (20.6, -2.8), (20.6, 0, 1), (-10, 0, 1), (-10.4, -6.4), (-7.8, -11)], CUERO, claro=0.05)
    p.forma([(8.4, -9.8, 1), (15.4, -7.4), (21, -2.4, 1), (10.8, -1.8, 1)], ACERO, bisel=0.7, claro=-0.05)
    p.forma([(-8.6, -8.6, 1), (-4.4, -8.4, 1), (-3.8, -1.6, 1), (-11, -1.6, 1), (-10.8, -5.4)], ACERO_OSC, bisel=0.6)
    p.forma(c((-8, -14), (7.6, -14), (8.4, -10), (-8.4, -9.8)), CUERO, tinta=0.55, bisel=0.5, claro=0.06)
    p.forma(c((1.6, -14.6), (6, -14.6), (6.4, -9.4), (1.6, -9.4)), ACERO, tinta=0.55, bisel=0.5)
    p.raya([(-2.6, -7), (4, -5.4), (9.6, -4.8)], TINTA, 0.45, 1, b)
    p.oculta(0, -18, 10, 4, 0.55)
    p.forma(c((-11.4, -1.9), (21.6, -1.9), (21.2, 1), (7, 1), (5.6, 0.2), (0, 0.2), (-1.4, 1), (-11, 1)), CUERO, tinta=0.55)
    return p


def fusil():
    p = Pieza("fusil", -25, -15, 56, 16, (0, 0), (49, 0))
    p.forma(c((-5, -3.6), (-15, -4.4), (-22, -1.8), (-22.6, 6.6), (-17.6, 7), (-13, 2.6), (-4, 3.4)), CUERO, bisel=0.7, claro=0.06)
    p.forma(c((-3, 2), (3.6, 2), (2.2, 11.4), (-4, 11)), CUERO, bisel=0.5)
    p.forma(c((10, 2.4), (17, 2.4), (15.4, 11.6), (9, 10.8)), ACERO_OSC, bisel=0.6)
    p.forma(c((26, 1), (32, 1), (31, 8.4), (27, 8.4)), CUERO, bisel=0.5)
    p.forma(c((38, -2.8), (49.6, -2.8), (49.6, 1.4), (38, 1.4)), ACERO_OSC, bisel=0.6)
    p.forma(c((18, -4.8), (40.6, -4.2), (42.4, -1), (40.6, 2.4), (18, 3.4)), ACERO_OSC, bisel=0.8)
    for x in (24, 28, 32, 36):
        p.raya([(x, -2.4), (x + 1.4, 0.8)], TINTA, 0.9)
    m = p.forma(c((-7, -5.4), (4, -7.2), (19, -6.8), (22, -3), (20.6, 4), (-5.4, 4.2)), ACERO, bisel=0.9)
    p.panel([(8, -7), (9.6, -1), (8.4, 4)], m)
    cel = [(11.6, -3.6), (18.4, -3.6), (18.8, -0.6), (11.8, -0.6)]
    p.pinta(p.mascara(cel), OJO)
    p.raya([(12, -2.8), (18, -2.8)], hx("#ffd0c4"), 0.5)
    p.brillo(cel, OJO, 1.3, 0.5)
    p.raya(cel + cel[:1], TINTA, 0.45)
    p.forma(c((-1, -10.6), (12.4, -11), (13.4, -7.6), (-0.4, -7)), CUERO, tinta=0.7, bisel=0.5, claro=0.08)
    p.pinta(p.mascara([(12, -10.2), (13.4, -10.2), (13.8, -8), (12.2, -8)]), OJO)
    p.forma(c((47, -4.6), (53, -4), (53.6, 2.4), (47, 3)), ACERO, bisel=0.7)
    p.raya([(51.4, -2.8), (51.6, 1.4)], OJO, 0.9)
    return p


def hombrera():
    p = Pieza("hombrera", -26, -24, 27, 20, (0, 0), (0, 15))
    p.forma([(-19, 2, 1), (20, 0, 1), (22, 12, 1), (0, 17), (-20.4, 13, 1)], ACERO_OSC, bisel=1.0)
    d = p.forma([(-20.4, 0), (-15, -14), (0, -20.4), (15.4, -14.6), (22.6, -1), (22, 7.4, 1), (0, 11.4), (-20.8, 8.4, 1)], ACERO, bisel=1.3)
    p.raya([(-20.6, 5), (0, 8), (22, 4.2)], CARMIN[1], 2.0, 1, d)
    p.raya([(-20.8, 3.4), (0, 6.4), (22.4, 2.6)], TINTA, 0.5, 1, d)
    p.panel([(-15, -13.6), (-9, 0), (-10, 6)], d)
    p.panel([(15.6, -14), (11.6, 0), (12.4, 5)], d)
    p.emblema(1.4, -6.4, 7.6)
    p.tornillo(-15.4, -1, 0.9)
    p.tornillo(17, -2, 0.9)
    p.aranazos(d, 10)
    return p


PIEZAS = [cabeza, cabeza_apagada, torso, brazo, antebrazo, antebrazo_l, dedos, muslo, espinilla, bota, fusil, hombrera]


def _hace(i):
    p = PIEZAS[i]()
    p.guarda()
    p.C = p.A = None
    return p


# ---------------------------------------------------------------- montaje de comprobación

H = dict(torso_len=56.0, neck_len=6.0, head_r=15.0, upper_arm=31.0, fore_arm=29.0, thigh=44.0, shin=43.0)


def articula(q):
    L = lambda a: np.array([math.sin(a), math.cos(a)])
    g = lambda k: q.get(k, 0.0)
    J = {}
    P = np.array([0.0, -max(H["thigh"] * math.cos(g(s + "_hip")) + H["shin"] * math.cos(g(s + "_hip") - g(s + "_knee")) for s in "lr") + g("drop")])
    J["pelvis"] = P
    for s in "lr":
        J[s + "_knee"] = P + L(g(s + "_hip")) * H["thigh"]
        J[s + "_foot"] = J[s + "_knee"] + L(g(s + "_hip") - g(s + "_knee")) * H["shin"]
    le, hd = g("lean"), g("lean") + g("head")
    up = np.array([math.sin(le), -math.cos(le)])
    J["chest"] = P + up * H["torso_len"]
    hu = np.array([math.sin(hd), -math.cos(hd)])
    J["head"], J["hu"] = J["chest"] + hu * (H["neck_len"] + H["head_r"]), hu
    J["shoulder"] = J["chest"] - up * 5.0
    for s in "lr":
        a = g(s + "_sh") + le
        J[s + "_elbow"] = J["shoulder"] + L(a) * H["upper_arm"]
        J[s + "_hand"] = J[s + "_elbow"] + L(a + g(s + "_el")) * H["fore_arm"]
    return J


def suave(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def dos_huesos(S, T, l1, l2):
    """Codo de un brazo de `S` a `T` (el codo cae hacia abajo y atrás)."""
    d = T - S
    r = min(max(np.hypot(*d), abs(l1 - l2) + 0.5), l1 + l2 - 0.4)
    u = d / max(np.hypot(*d), 1e-3)
    al = math.acos((l1 * l1 + r * r - l2 * l2) / (2 * l1 * r))
    ca, sa = math.cos(al), math.sin(al)
    return S + np.array([u[0] * ca - u[1] * sa, u[0] * sa + u[1] * ca]) * l1, S + u * r


# agarre del fusil según lo levantado que está el brazo: [r_sh, empuñadura desde el hombro, ángulo]
AGARRE = [(0.3, (9.0, 31.0), 0.95), (1.2, (17.0, 21.0), 0.3), (1.55, (22.0, 6.0), 0.0)]


def agarre(r_sh):
    x = min(max(r_sh, AGARRE[0][0]), AGARRE[-1][0])
    for (a, pa, ga), (b, pb, gb) in zip(AGARRE, AGARRE[1:]):
        if x <= b:
            t = (x - a) / (b - a)
            return np.array(pa) * (1 - t) + np.array(pb) * t, ga * (1 - t) + gb * t


def monta(pz, q, esc=3.0, pesado=False, lado=640):
    """El mismo montaje que hace `SoldierRig` en el juego."""
    im = Image.new("RGBA", (lado, lado), (0, 0, 0, 0))
    J = articula(q)
    o = np.array([lado * 0.42, lado * 0.93])

    def pon(n, a, b, luz=1.0, ancho=1.0):
        p = pz[n]
        pa, pb = np.array(p.ancla(p.a)), np.array(p.ancla(p.b))
        ds, dt = pb - pa, (np.array(b) - np.array(a)) * esc
        s = np.hypot(*dt) / np.hypot(*ds)
        t = math.atan2(dt[1], dt[0]) - math.atan2(ds[1], ds[0])
        M = np.array([[math.cos(t), -math.sin(t)], [math.sin(t), math.cos(t)]]) @ np.diag([s * ancho, s])
        Mi = np.linalg.inv(M)
        org = o + np.array(a) * esc
        d = pa - Mi @ org
        x = p.im.transform(im.size, Image.AFFINE, (Mi[0, 0], Mi[0, 1], d[0], Mi[1, 0], Mi[1, 1], d[1]), Image.BICUBIC)
        if luz != 1.0:
            r, g, b_, al = x.split()
            x = Image.merge("RGBA", [k.point(lambda v: int(v * luz)) for k in (r, g, b_)] + [al])
        im.alpha_composite(x)

    w = 1.16 if pesado else 1.0
    up = (J["chest"] - J["pelvis"]) / H["torso_len"]
    fw = np.array([-up[1], up[0]])
    Sr, Sl = J["shoulder"] - fw * 3.5, J["shoulder"] + fw * 6.5 - up * 0.5
    # fusil a dos manos
    lean, r = q.get("lean", 0), q.get("r_sh", 0)
    k = suave(0.0, 0.15, r) * (1 - suave(1.7, 2.0, r)) * (1 - suave(0.25, 0.4, lean))
    fk = J["r_hand"] - J["r_elbow"]
    ang_fk = math.atan2(fk[1], fk[0]) - 0.25
    g, ga = agarre(r)
    ang = ang_fk * (1 - k) + ga * k
    e = np.array([math.cos(ang), math.sin(ang)])
    mano = (J["r_hand"] - fw * 3.5) * (1 - k) + (J["shoulder"] + g) * k
    Er, Hr = dos_huesos(Sr, mano, H["upper_arm"], H["fore_arm"])
    apoyo = Hr + e * 25 + np.array([-e[1], e[0]]) * 3.4
    if pesado:
        El, Hl = dos_huesos(Sl, J["shoulder"] + fw * 38 - up * 22, H["upper_arm"], H["fore_arm"])
    else:
        El, Hl = dos_huesos(Sl, (J["l_hand"] + fw * 6.5) * (1 - k) + apoyo * k, H["upper_arm"], H["fore_arm"])
    pon("upper_arm", Sl, El, 0.62, w)
    pon("forearm_l", El, Hl, 0.66, w)
    for s, lz, off in (("l", 0.64, np.array([4.0, -3.0])), ("r", 0.94, np.array([-3.0, 0.0]))):
        F, Kn = J[s + "_foot"] + off, J[s + "_knee"] + off
        d = F - Kn
        a = math.atan2(d[0], d[1])
        giro = a * max(0.28, suave(3, 16, -F[1] - 3), suave(0.9, 1.3, abs(a)))
        pon("thigh", J["pelvis"] + off, Kn, lz, w)
        pon("shin", Kn, F, lz * 0.95, w)
        pon("boot", F - np.array([math.sin(giro), math.cos(giro)]) * 10, F, lz * 0.95, 1.0)
    pon("head", J["head"], J["head"] - J["hu"] * H["head_r"])
    pon("torso", J["chest"], J["pelvis"], 1, w)
    pon("fusil", Hr, Hr + e * 46)
    if not pesado:
        n = np.array([-e[1], e[0]])
        pon("dedos", Hr + e * 25 + n * 1.0, Hr + e * 25 + n * 6.0, 0.8)
    pon("upper_arm", Sr, Er, 1, w)
    pon("forearm", Er, Hr, 1, w)
    if pesado:
        pon("hombrera", Sr, Sr - up * 15)
    return im


POSES = [({"lean": 0.05, "l_sh": 0.9, "l_el": 1.3, "r_sh": 1.2, "r_el": 0.5, "l_hip": -0.2, "l_knee": 0.25, "r_hip": 0.3, "r_knee": 0.2}, False),
         ({"l_sh": 1.35, "l_el": 0.3, "r_sh": 1.55, "r_el": 0.05, "l_hip": -0.25, "l_knee": 0.3, "r_hip": 0.35, "r_knee": 0.3, "drop": 4}, False),
         ({"l_sh": 0.35, "l_el": 0.75, "r_sh": 0.3, "r_el": 0.35, "l_hip": -0.12, "l_knee": 0.06, "r_hip": 0.14, "r_knee": 0.06}, False),
         ({"lean": 0.12, "head": -0.05, "l_sh": 1.4, "l_el": 0.7, "r_sh": 1.2, "r_el": 0.8, "l_hip": -0.35, "l_knee": 0.4, "r_hip": 0.45, "r_knee": 0.35, "drop": 8}, True)]


def escribe_anclas(script, clase, carpeta, generador, pz):
    with open(script, "w", encoding="utf-8", newline="\n") as f:
        f.write("class_name %s\nextends RefCounted\n## Generado por herramientas/%s. No editar a mano.\n\n" % (clase, generador))
        f.write('const CARPETA := "res://assets/art/%s/"\n\n## pieza -> [ancla a, ancla b] en px del PNG\nconst ANCLAS := {\n' % carpeta)
        for n, p in pz.items():
            (ax, ay), (bx, by) = p.ancla(p.a), p.ancla(p.b)
            f.write('\t"%s": [Vector2(%.1f, %.1f), Vector2(%.1f, %.1f)],\n' % (n, ax, ay, bx, by))
        f.write("}\n")


def main():
    os.makedirs(SALIDA, exist_ok=True)
    with Pool(min(6, os.cpu_count() or 2)) as grupo:
        pz = {p.nombre: p for p in grupo.map(_hace, range(len(PIEZAS)), 1)}
    escribe_anclas(SCRIPT, "PiezasSoldado", "korugar_soldado", "soldado_piezas.py", pz)
    print({n: p.im.size for n, p in pz.items()})
    if "--previa" in sys.argv:
        W = Image.new("RGBA", (1920, 1130), (70, 78, 94, 255))
        x = 8
        for p in pz.values():
            W.alpha_composite(p.im, (x, 8))
            x += p.im.width + 6
        for i, (q, h) in enumerate(POSES):
            W.alpha_composite(monta(pz, q, 2.9, h, 600), (i * 480 - 60 if i else 0, 520))
        W.convert("RGB").save(sys.argv[sys.argv.index("--previa") + 1])


if __name__ == "__main__":
    main()
