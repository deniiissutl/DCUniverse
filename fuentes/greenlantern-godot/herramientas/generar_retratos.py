"""Retratos 512x512 para los diálogos, el HUD y el Archivo del Cuerpo.

Kilowog y Abin Sur: estilo de cómic moderno de ciencia ficción: contornos de tinta limpios,
colores planos, sombras por planos recortadas a cada forma, luz de contorno
(verde esmeralda en los Linternas) y una trama de puntos discreta.
Ilustración 2D con Pillow (supermuestreo 3x). Sin Blender ni 3D.

Uso:  python herramientas/generar_retratos.py
Salida: assets/art/retratos/{kilowog,hal,hal_piloto,abin_sur,torre,anillo}.png
"""
import math
import os

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

S = 3
W = 512 * S
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "art", "retratos")
INK = (14, 12, 14, 255)


def C(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def spline(pts, closed=True, n=14):
    """Curva Catmull-Rom que pasa por los puntos (formas limpias, sin picos)."""
    out = []
    m = len(pts)
    rng = range(m) if closed else range(m - 1)
    for i in rng:
        p0 = pts[(i - 1) % m] if closed or i > 0 else pts[0]
        p1 = pts[i]
        p2 = pts[(i + 1) % m]
        p3 = pts[(i + 2) % m] if closed or i + 2 < m else pts[-1]
        for k in range(n):
            t = k / n
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * ((2 * p1[j]) + (-p0[j] + p2[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t2
                                    + (-p0[j] + 3 * p1[j] - 3 * p2[j] + p3[j]) * t3) for j in range(2)))
    if not closed:
        out.append(pts[-1])
    return out


def mirror(half):
    """Contorno simétrico a partir de la mitad derecha (de arriba abajo)."""
    return half + [(512 - x, y) for x, y in reversed(half)]


def ell(cx, cy, rx, ry, n=48):
    return [(cx + rx * math.cos(math.tau * i / n), cy + ry * math.sin(math.tau * i / n)) for i in range(n)]


def P(pts):
    return [(x * S, y * S) for x, y in pts]


class Art:
    def __init__(self, bg_in, bg_out, rim):
        self.rim = rim
        self.im = Image.new("RGBA", (W, W), bg_out)
        g = Image.new("L", (W, W), 0)
        ImageDraw.Draw(g).ellipse([W * 0.08, W * 0.02, W * 0.92, W * 0.86], fill=255)
        g = g.filter(ImageFilter.GaussianBlur(70 * S))
        self.im.paste(Image.new("RGBA", (W, W), bg_in), (0, 0), g)
        self._dots = self._halftone()

    def _halftone(self):
        d = Image.new("L", (W, W), 0)
        dr = ImageDraw.Draw(d)
        step = 7 * S
        for y in range(0, W, step):
            off = step // 2 if (y // step) % 2 else 0
            for x in range(-step, W, step):
                r = 1.25 * S
                dr.ellipse([x + off - r, y - r, x + off + r, y + r], fill=255)
        return d

    def mask(self, pts):
        m = Image.new("L", (W, W), 0)
        ImageDraw.Draw(m).polygon(P(pts), fill=255)
        return m

    def paint(self, m, col):
        layer = Image.new("RGBA", (W, W), col[:3] + (255,))
        if col[3] < 255:
            m = ImageChops.multiply(m, Image.new("L", (W, W), col[3]))
        layer.putalpha(m)
        self.im.alpha_composite(layer)

    def shape(self, pts, col, ink=4.0):
        """Forma con relleno plano y contorno de tinta. Devuelve su máscara."""
        m = self.mask(pts)
        if ink > 0:
            o = Image.new("L", (W, W), 0)
            ImageDraw.Draw(o).line(P(pts + [pts[0]]), fill=255, width=int(ink * 2 * S), joint="curve")
            self.paint(ImageChops.lighter(o, m), INK)
        self.paint(m, col)
        return m

    def shade(self, base, pts, col):
        """Sombra o luz de borde duro recortada a la forma base."""
        self.paint(ImageChops.multiply(self.mask(pts), base), col)

    def form_shadow(self, base, dx, dy, col, dots=True):
        """Sombra que sigue el contorno: la parte de la forma que «no ve» la luz."""
        sh = ImageChops.offset(base, int(-dx * S), int(-dy * S))
        band = ImageChops.subtract(base, sh)
        self.paint(band, col)
        if dots:
            self.paint(ImageChops.multiply(band, self._dots), INK[:3] + (40,))

    def rim_light(self, base, dx, dy, col=None):
        col = col or self.rim
        inner = base.filter(ImageFilter.MinFilter(4 * S + 1))
        sh = ImageChops.offset(inner, int(-dx * S), int(-dy * S))
        self.paint(ImageChops.subtract(inner, sh), col)

    def line(self, pts, w=3.0, col=INK, clip=None, closed=False):
        o = Image.new("L", (W, W), 0)
        q = P(pts + [pts[0]] if closed else pts)
        ImageDraw.Draw(o).line(q, fill=255, width=max(1, int(w * S)), joint="curve")
        if clip is not None:
            o = ImageChops.multiply(o, clip)
        self.paint(o, col)

    def soft(self, base, pts, col, blur):
        """Sombra o luz de borde suave (degradado) recortada a la forma base."""
        m = self.mask(pts).filter(ImageFilter.GaussianBlur(blur * S))
        if base is not None:
            m = ImageChops.multiply(m, base)
        self.paint(m, col)

    def layer(self):
        """Capa transparente que comparte estilo (para deformarla después)."""
        b = Art.__new__(Art)
        b.rim = self.rim
        b._dots = self._dots
        b.im = Image.new("RGBA", (W, W), (0, 0, 0, 0))
        return b

    def put(self, other, turn=0.0, tilt=0.0):
        """Pega una capa con un leve giro de tres cuartos y ladeo de cabeza:
        rompe la simetría frontal sin redibujar la cara."""
        img = other.im
        if turn or tilt:
            def src_x(xo):
                d = xo / S - 256 - turn * 6
                return (256 + d / (1.0 + 0.12 * turn if d < 0 else 1.0 - 0.22 * turn)) * S
            mesh = []
            step = 16 * S
            for x0 in range(0, W, step):
                x1 = x0 + step
                s0, s1 = src_x(x0), src_x(x1)
                dy0 = (s0 / S - 256) * tilt * S
                dy1 = (s1 / S - 256) * tilt * S
                mesh.append(((x0, 0, x1, W), (s0, -dy0, s0, W - dy0, s1, W - dy1, s1, -dy1)))
            img = img.transform((W, W), Image.MESH, mesh, Image.BICUBIC)
        self.im.alpha_composite(img)

    def glow(self, pts, col, blur):
        m = self.mask(pts).filter(ImageFilter.GaussianBlur(blur * S))
        self.paint(m, col)

    def save(self, name):
        os.makedirs(OUT, exist_ok=True)
        m = Image.new("L", (W, W), 0)
        ImageDraw.Draw(m).ellipse([3 * S, 3 * S, W - 3 * S, W - 3 * S], fill=255)
        out = self.im.copy()
        out.putalpha(m)
        out.resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))
        print("ok", name)


# ---------------------------------------------------------------- piezas comunes

def emblem(a, cx, cy, r, bg=C("#f3f6f1"), fg=C("#1a9b47")):
    a.shape(ell(cx, cy, r, r), bg, 3)
    ring = ImageChops.subtract(a.mask(ell(cx, cy, r * 0.52, r * 0.52)), a.mask(ell(cx, cy, r * 0.3, r * 0.3)))
    a.paint(ring, fg)
    for sy in (-1, 1):
        a.paint(a.mask([(cx - r * 0.66, cy + sy * r * 0.52), (cx + r * 0.66, cy + sy * r * 0.52), (cx + r * 0.66, cy + sy * r * 0.68), (cx - r * 0.66, cy + sy * r * 0.68)]), fg)
        a.paint(a.mask([(cx - r * 0.11, cy + sy * r * 0.28), (cx + r * 0.11, cy + sy * r * 0.28), (cx + r * 0.11, cy + sy * r * 0.54), (cx - r * 0.11, cy + sy * r * 0.54)]), fg)


def lantern_uniform(a, sh_y, neck, wide=1.0, green=C("#22a653"), damage=False):
    """Hombros del uniforme: costados negros, pecho verde, cuello alto."""
    body = spline(mirror([(256, sh_y - 30), (256 + neck + 22, sh_y - 26), (256 + 150 * wide, sh_y + 6), (256 + 232 * wide, sh_y + 60), (256 + 262 * wide, 540)]), True, 10)
    bm = a.shape(body, C("#1b1e24"))
    a.rim_light(bm, -5, 4, C("#3f4652"))
    chest = spline(mirror([(256, sh_y - 30), (256 + neck + 14, sh_y - 24), (256 + 110 * wide, sh_y + 30), (256 + 128 * wide, 540)]), True, 10)
    cm = a.shape(chest, green, 3.5)
    a.form_shadow(cm, -26, -10, C("#137038"))
    a.rim_light(cm, -6, 3, C("#8dffb0"))
    # cuello alto del traje
    collar = spline(mirror([(256, sh_y - 8), (256 + neck + 6, sh_y - 22), (256 + neck + 16, sh_y - 42), (256 + neck + 2, sh_y - 52)]), True, 8)
    clm = a.shape(collar, green, 3.5)
    a.shade(clm, [(256, sh_y - 60), (256 + neck + 30, sh_y - 60), (256 + neck + 30, sh_y), (256, sh_y)], C("#137038"))
    if damage:
        cx, cy = 334, sh_y + 62
        # chamuscado: degradado de verde a marrón quemado
        a.soft(cm, ell(cx, cy, 52, 44), C("#3a2a14", 230), 14)
        a.soft(cm, ell(cx, cy, 34, 28), C("#1d140c", 240), 8)
        # desgarro de bordes irregulares que deja ver la herida
        tear = [(cx - 26, cy - 6), (cx - 14, cy - 18), (cx - 4, cy - 10), (cx + 8, cy - 22), (cx + 16, cy - 8), (cx + 28, cy - 12),
                (cx + 22, cy + 4), (cx + 30, cy + 16), (cx + 12, cy + 14), (cx + 2, cy + 26), (cx - 8, cy + 12), (cx - 24, cy + 16), (cx - 18, cy + 2)]
        tm = a.shape(tear, C("#7c2340"), 2.2)
        a.soft(tm, ell(cx + 6, cy + 6, 16, 12), C("#3a0a18", 220), 5)
        a.soft(tm, ell(cx - 8, cy - 4, 8, 5), C("#d8608a", 160), 3)
        for (x0, y0, x1, y1) in ((cx - 30, cy - 10, cx - 40, cy - 16), (cx + 32, cy + 18, cx + 40, cy + 26), (cx + 10, cy - 24, cx + 12, cy - 34)):
            a.line([(x0, y0), (x1, y1)], 1.6, C("#1d140c"), cm)
    return bm


# ---------------------------------------------------------------- Kilowog

def kilowog():
    a = Art(C("#123f27"), C("#04120a"), C("#7dffa8", 190))
    SK, SK_D, SK_DD, SK_L = C("#c98466"), C("#975641"), C("#6b3528"), C("#e8ad8c")
    lantern_uniform(a, 418, 112, wide=1.2)
    emblem(a, 256, 492, 40)
    # cuello de toro
    nk = a.shape(spline(mirror([(256, 300), (356, 306), (384, 380), (412, 418), (256, 440)]), True, 8), SK)
    a.form_shadow(nk, -30, 0, SK_D)
    a.soft(nk, [(150, 280), (362, 280), (372, 384), (140, 370)], SK_DD[:3] + (220,), 16)
    for sx in (-1, 1):
        a.soft(nk, [(256 + sx * 70, 372), (256 + sx * 150, 404), (256 + sx * 160, 420), (256 + sx * 80, 400)], SK_D[:3] + (150,), 8)
    # orejas puntiagudas (detrás del cráneo)
    for sx in (-1, 1):
        ear = [(256 + sx * 96, 196), (256 + sx * 104, 150), (256 + sx * 134, 104), (256 + sx * 130, 160), (256 + sx * 114, 206)]
        em = a.shape(spline(ear, True, 6), SK_D if sx > 0 else SK, 3.5)
        a.shade(em, [(256 + sx * 108, 180), (256 + sx * 124, 128), (256 + sx * 126, 170)], SK_DD)
    # cabeza: bóveda baja, mandíbula y pómulos enormes
    head = spline(mirror([(256, 74), (304, 80), (338, 112), (350, 162), (380, 214), (396, 268), (388, 320), (354, 360), (300, 384), (256, 390)]), True, 10)
    hm = a.shape(head, SK, 4.5)
    a.form_shadow(hm, -34, -14, SK_D)
    a.soft(hm, [(256, 60), (420, 60), (420, 420), (330, 400), (356, 300), (300, 180)], SK_D[:3] + (120,), 18)
    a.soft(hm, spline(mirror([(256, 352), (310, 346), (360, 334), (340, 384), (256, 396)]), True, 8), SK_D[:3] + (170,), 10)
    a.rim_light(hm, -6, 2)
    # frente: arrugas y surco central
    for i, y in enumerate((116, 132, 148)):
        a.line(spline([(212 + i * 6, y + 4), (256, y - 3), (300 - i * 6, y + 4)], False, 8), 2.4, SK_DD, hm)
    a.line([(256, 150), (256, 172)], 2.2, SK_DD, hm)
    # arco superciliar pesado que proyecta sombra sobre los ojos (ceño)
    # el hueso de la frente sobresale: luz arriba, sombra profunda debajo
    ridge = spline(mirror([(256, 186), (294, 172), (338, 170), (358, 186), (336, 190), (294, 192), (262, 202)]), True, 8)
    a.soft(hm, ridge, SK_L[:3] + (200,), 5)
    sockets = spline(mirror([(256, 210), (296, 200), (340, 204), (336, 232), (300, 242), (264, 232)]), True, 8)
    a.soft(hm, sockets, SK_DD[:3] + (230,), 7)
    # trazo del ceño solo donde la forma lo pide (sin contorno cerrado)
    for sx in (-1, 1):
        a.line(spline([(256 + sx * 10, 212), (256 + sx * 36, 200), (256 + sx * 70, 198), (256 + sx * 90, 206)], False, 8), 4.0)
        a.line([(256 + sx * 8, 186), (256 + sx * 12, 204)], 2.4, SK_DD, hm)
    # ojos pequeños, firmes, con iris rojo (sin mirada desorbitada)
    for sx in (-1, 1):
        ex = 256 + sx * 52
        eye = [(ex - 18 * sx, 226), (ex, 219), (ex + 18 * sx, 224), (ex + 4 * sx, 232)]
        e = a.shape(spline(eye, True, 6), C("#efe0cc"), 2.5)
        a.paint(ImageChops.multiply(a.mask(ell(ex + sx * 2, 226, 6.5, 6.5)), e), C("#b3261e"))
        a.paint(ImageChops.multiply(a.mask(ell(ex + sx * 2, 226, 3, 3)), e), INK)
        a.paint(a.mask(ell(ex + sx * 2 - 2, 224, 1.4, 1.4)), C("#ffffff"))
        # párpado superior grueso (ceño de instructor)
        a.line([(ex - 20 * sx, 219), (ex - 2 * sx, 216), (ex + 20 * sx, 223)], 4.5)
    # nariz chata y ancha
    nose = spline(mirror([(256, 232), (284, 236), (300, 262), (312, 286), (296, 302), (256, 306)]), True, 8)
    nm = a.shape(nose, C("#c27a5f"), 3.5)
    a.form_shadow(nm, -16, -10, SK_D, False)
    a.shade(nm, [(232, 238), (262, 238), (258, 270), (236, 274)], SK_L)
    for sx in (-1, 1):
        a.shape(ell(256 + sx * 22, 291, 9, 6.5), C("#3b130d"), 1.5)
    # pliegues nasolabiales
    for sx in (-1, 1):
        a.line(spline([(256 + sx * 52, 262), (256 + sx * 70, 300), (256 + sx * 66, 340)], False, 8), 3.0, SK_DD, hm)
    # boca: ancha, firme, comisuras hacia abajo
    a.line(spline([(194, 334), (226, 326), (256, 328), (286, 326), (318, 334)], False, 10), 5.0)
    a.shade(hm, spline(mirror([(256, 338), (288, 338), (300, 344), (280, 352), (256, 354)]), True, 8), SK_D)
    a.line(spline([(228, 360), (256, 364), (284, 360)], False, 6), 2.5, SK_DD, hm)
    # mentón cuadrado y barba de un día (trama)
    chin = spline(mirror([(256, 362), (300, 360), (338, 352), (320, 382), (256, 392)]), True, 8)
    a.paint(ImageChops.multiply(ImageChops.multiply(a.mask(chin), hm), a._dots), C("#5a2a1e", 120))
    # cicatrices y textura de piel curtida
    a.line([(176, 252), (186, 276)], 2.0, SK_DD, hm)
    a.line([(330, 118), (344, 132)], 2.0, SK_DD, hm)
    a.save("kilowog")


# ---------------------------------------------------------------- Hal Jordan (acabado realista)
#
# Los dos retratos de Hal no usan contorno de tinta: modelado por volumen con
# degradados, luz principal cálida desde la izquierda, luz de rebote y de
# contorno (verde esmeralda con el traje, fría sin él), textura de piel,
# barba de un día, pelo por mechones y tejidos con costuras.
# Rasgos de referencia (casting del documento de diseño, Chris Pine): cejas
# expresivas algo arqueadas, ojos azules intensos, nariz recta de puente
# definido, pómulos marcados, mandíbula fuerte con hoyuelo en la barbilla y
# pelo castaño corto con volumen peinado hacia atrás.

def _noise(seed, scale, lo, hi, blur=0.0):
    """Máscara de grano: 255 donde el ruido cae entre lo y hi."""
    rng = np.random.default_rng(seed)
    n = rng.random((W // scale + 1, W // scale + 1))
    img = Image.fromarray((n * 255).astype("uint8"), "L").resize((W, W), Image.NEAREST if scale <= 2 else Image.BICUBIC)
    img = img.point(lambda v: 255 if lo <= v <= hi else 0)
    if blur:
        img = img.filter(ImageFilter.GaussianBlur(blur * S))
    return img


def soft_fill(a, pts, col, edge=0.9, clip=None):
    """Forma sin contorno, con el borde apenas suavizado."""
    m = a.mask(pts).filter(ImageFilter.GaussianBlur(edge * S))
    if clip is not None:
        m = ImageChops.multiply(m, clip)
    a.paint(m, col)
    return m


def soft_line(a, pts, w, col, blur=0.6, clip=None):
    o = Image.new("L", (W, W), 0)
    ImageDraw.Draw(o).line(P(pts), fill=255, width=max(1, int(w * S)), joint="curve")
    o = o.filter(ImageFilter.GaussianBlur(blur * S))
    if clip is not None:
        o = ImageChops.multiply(o, clip)
    a.paint(o, col)


def dashed(a, pts, col, w=1.4, dash=5, gap=4, clip=None):
    """Pespunte: trazo discontinuo a lo largo de una polilínea."""
    o = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(o)
    acc, on = 0.0, True
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        L = math.hypot(x1 - x0, y1 - y0)
        t = 0.0
        while t < L:
            seg = min((dash if on else gap) - acc, L - t)
            if on:
                xa, ya = x0 + (x1 - x0) * t / L, y0 + (y1 - y0) * t / L
                xb, yb = x0 + (x1 - x0) * (t + seg) / L, y0 + (y1 - y0) * (t + seg) / L
                d.line([(xa * S, ya * S), (xb * S, yb * S)], fill=255, width=max(1, int(w * S)))
            t += seg
            acc += seg
            if acc >= (dash if on else gap) - 1e-6:
                acc, on = 0.0, not on
    if clip is not None:
        o = ImageChops.multiply(o, clip)
    a.paint(o, col)


def edge_light(a, base, dx, dy, col, blur=1.5):
    sh = ImageChops.offset(base, int(-dx * S), int(-dy * S))
    band = ImageChops.subtract(base, sh).filter(ImageFilter.GaussianBlur(blur * S))
    a.paint(ImageChops.multiply(band, base), col)


def fabric(a, base, seed, col_d, col_l, alpha=26):
    """Trama de tejido técnico: grano fino y hilos cruzados muy tenues."""
    a.paint(ImageChops.multiply(_noise(seed, 2, 0, 70, 0.4), base), col_d[:3] + (alpha,))
    a.paint(ImageChops.multiply(_noise(seed + 1, 2, 200, 255, 0.4), base), col_l[:3] + (alpha,))
    o = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(o)
    for k in range(-W, W, 4 * S):
        d.line([(k, 0), (k + W, W)], fill=255, width=1)
    a.paint(ImageChops.multiply(o, base), col_d[:3] + (alpha // 2,))


def real_eye(a, ex, ey, s, face, iris=C("#5f8fb8"), lid_up=0.0, squint=0.0):
    """Ojo realista. s = +1 a la derecha del eje de la cara, -1 a la izquierda."""
    almond = spline([(ex - 19 * s, ey + 2), (ex - 8 * s, ey - 7 - lid_up), (ex + 6 * s, ey - 8 - lid_up), (ex + 21 * s, ey - 1),
                     (ex + 8 * s, ey + 5 - squint), (ex - 8 * s, ey + 6 - squint)], True, 8)
    # cuenca y párpado (antes de la esclerótica)
    a.soft(face, ell(ex + 2 * s, ey - 4, 30, 17), C("#8a4a32", 165), 8)
    soft_line(a, spline([(ex - 18 * s, ey - 9), (ex, ey - 17 - lid_up), (ex + 20 * s, ey - 11)], False, 8), 2.2, C("#8a4c36", 150), 1.2, face)
    sc = soft_fill(a, almond, C("#ece3dc"), 0.5)
    a.soft(sc, ell(ex, ey - 9, 26, 8), C("#9b8278", 200), 4)
    a.soft(sc, ell(ex + 16 * s, ey + 2, 8, 6), C("#c9a49a", 150), 3)
    a.soft(sc, ell(ex - 15 * s, ey + 2, 6, 5), C("#d59a90", 170), 2)
    # iris con anillo oscuro, fibras y pupila
    ix, iy = ex + 1.5 * s, ey - 1
    ir = soft_fill(a, ell(ix, iy, 8.6, 8.6), C("#2c4a68"), 0.3, sc)
    soft_fill(a, ell(ix, iy, 7.2, 7.2), iris, 0.6, sc)
    soft_fill(a, ell(ix, iy, 4.6, 4.6), C("#9cc3df", 200), 1.2, sc)
    for k in range(18):
        t = math.tau * k / 18
        soft_line(a, [(ix + 3.6 * math.cos(t), iy + 3.6 * math.sin(t)), (ix + 7.6 * math.cos(t), iy + 7.6 * math.sin(t))], 0.7, C("#264060", 120), 0.3, sc)
    soft_fill(a, ell(ix, iy, 3.3, 3.3), C("#0b0d12"), 0.3, sc)
    a.soft(ImageChops.multiply(ir, sc), ell(ix, iy - 7, 11, 6), C("#10202e", 190), 2.5)
    soft_fill(a, ell(ix - 2.6, iy - 2.8, 1.7, 1.3), C("#ffffff", 235), 0.3)
    soft_fill(a, ell(ix + 3, iy + 3, 0.9, 0.8), C("#ffffff", 120), 0.3)
    # línea del párpado superior con pestañas, inferior más suave
    up = spline([(ex - 19 * s, ey + 2), (ex - 8 * s, ey - 7 - lid_up), (ex + 6 * s, ey - 8 - lid_up), (ex + 21 * s, ey - 1)], False, 8)
    soft_line(a, up, 2.6, C("#24140e", 235), 0.5)
    for k in range(6, len(up) - 2, 3):
        x, y = up[k]
        soft_line(a, [(x, y), (x + 2.4 * s, y - 3.0)], 0.9, C("#24140e", 200), 0.3)
    low = spline([(ex - 17 * s, ey + 3), (ex - 4 * s, ey + 6 - squint), (ex + 12 * s, ey + 5 - squint), (ex + 20 * s, ey)], False, 8)
    soft_line(a, low, 1.4, C("#a4644e", 170), 0.6)
    soft_line(a, [(x, y + 2.2) for x, y in low], 1.6, C("#f2c6aa", 120), 1.0, face)


def real_brow(a, ex, ey, s, raise_=0.0, seed=0):
    """Ceja por pelos: arranque denso cerca de la nariz y cola afinada."""
    rnd = np.random.default_rng(seed)
    body = spline([(ex - 22 * s, ey + 6), (ex - 4 * s, ey - 2 - raise_), (ex + 16 * s, ey - 3 - raise_), (ex + 28 * s, ey + 2 - raise_ * 0.4),
                   (ex + 16 * s, ey + 2 - raise_), (ex - 4 * s, ey + 3 - raise_), (ex - 22 * s, ey + 10)], True, 8)
    a.soft(None, body, C("#4a2c1a", 190), 1.6)
    pts = spline([(ex - 22 * s, ey + 5), (ex - 4 * s, ey - 3 - raise_), (ex + 14 * s, ey - 4 - raise_), (ex + 27 * s, ey + 1 - raise_ * 0.4)], False, 10)
    base = Image.new("L", (W, W), 0)
    for k, (x, y) in enumerate(pts):
        t = k / (len(pts) - 1)
        th = 6.5 * (1 - t) + 2.2 * t
        for _ in range(5):
            yy = y + rnd.uniform(-th / 2, th / 2)
            ang = (-0.55 if t < 0.25 else -0.18) * s
            L = rnd.uniform(4, 7)
            soft_line(a, [(x, yy), (x + L * math.cos(ang) * s, yy + L * math.sin(ang))], 0.9,
                      C("#3e2416", int(150 + 70 * (1 - t))), 0.35)
    return base


def hal_real_head(a, masked):
    SK, SK_L, SK_D, SK_DD = C("#e2a888"), C("#f8cfae"), C("#b97a5c"), C("#8c4f38")
    RED = C("#d98572")
    body = a
    a = body.layer()
    rim = C("#7dffa8", 170) if masked else C("#a9c8ff", 140)
    # orejas
    for s in (-1, 1):
        ear = spline([(256 + s * 84, 210), (256 + s * 96, 204), (256 + s * 101, 226), (256 + s * 96, 254), (256 + s * 86, 262), (256 + s * 80, 248)], True, 8)
        em = soft_fill(a, ear, SK if s < 0 else SK_D, 0.8)
        a.soft(em, ell(256 + s * 92, 230, 6, 16), RED[:3] + (170,), 4)
        soft_line(a, [(256 + s * 92, 212), (256 + s * 96, 232), (256 + s * 90, 250)], 1.6, C("#7a3e2a", 150), 1.0, em)
    # cara: frente amplia, pómulos marcados, mandíbula fuerte que se estrecha suave
    face = spline(mirror([(256, 104), (300, 108), (334, 130), (346, 170), (348, 214), (345, 254), (337, 290),
                          (320, 322), (298, 346), (274, 358), (256, 361)]), True, 10)
    fm = soft_fill(a, face, SK, 0.8)
    # volumen: luz cálida desde la izquierda, sombra amplia a la derecha
    a.soft(fm, [(170, 120), (250, 110), (240, 340), (176, 300)], SK_L[:3] + (150,), 26)
    a.soft(fm, [(292, 110), (360, 140), (360, 340), (286, 352), (306, 250)], SK_D[:3] + (240,), 20)
    a.soft(fm, [(316, 160), (360, 160), (360, 320), (326, 316)], SK_DD[:3] + (150,), 14)
    # sienes, hueco bajo los pómulos y plano de la mandíbula
    for s in (-1, 1):
        a.soft(fm, ell(256 + s * 80, 176, 14, 26), SK_D[:3] + (120,), 10)
        a.soft(fm, [(256 + s * 58, 272), (256 + s * 80, 254), (256 + s * 86, 290), (256 + s * 64, 300)], SK_D[:3] + (150 if s > 0 else 110,), 9)
        a.soft(fm, ell(256 + s * 62, 250, 18, 10), SK_L[:3] + (120 if s < 0 else 50,), 7)
        a.soft(fm, ell(256 + s * 56, 266, 16, 10), RED[:3] + (60,), 8)
    a.soft(fm, spline(mirror([(256, 330), (288, 326), (316, 312), (300, 340), (256, 356)]), True, 8), SK_DD[:3] + (90,), 8)
    # frente: luz central y leve arruga de expresión
    a.soft(fm, ell(238, 150, 40, 22), SK_L[:3] + (150,), 14)
    soft_line(a, spline([(222, 160), (256, 156), (292, 162)], False, 8), 1.4, C("#b06e52", 70), 1.6, fm)
    # arco superciliar (hueso de la frente) y sombra bajo él
    a.soft(fm, spline(mirror([(256, 196), (292, 186), (330, 192), (330, 200), (292, 196), (262, 206)]), True, 8), SK_L[:3] + (140,), 4)
    a.soft(fm, spline(mirror([(256, 206), (292, 202), (330, 206), (324, 222), (290, 218), (262, 222)]), True, 8), SK_DD[:3] + (170,), 6)
    # nariz recta: puente con luz, plano lateral en sombra, punta y aletas
    soft_line(a, [(250, 216), (249, 250), (251, 276)], 4.0, SK_L[:3] + (190,), 2.0, fm)
    a.soft(fm, [(262, 214), (268, 250), (276, 280), (262, 286), (258, 250)], SK_D[:3] + (190,), 4)
    a.soft(fm, ell(254, 280, 11, 8), SK_L[:3] + (130,), 4)
    a.soft(fm, ell(256, 284, 18, 8), RED[:3] + (90,), 5)
    for s in (-1, 1):
        soft_fill(a, ell(256 + s * 10, 292, 5.2, 2.8), C("#4a2218", 220), 1.0, fm)
        soft_line(a, spline([(256 + s * 16, 278), (256 + s * 20, 288), (256 + s * 14, 294)], False, 6), 1.6, C("#8c4f38", 170), 0.8, fm)
    a.soft(fm, spline(mirror([(256, 296), (270, 294), (282, 300), (256, 304)]), True, 6), SK_DD[:3] + (160,), 3)
    # surco nasolabial suave
    for s in (-1, 1):
        soft_line(a, spline([(256 + s * 22, 290), (256 + s * 34, 308), (256 + s * 38, 322)], False, 8), 2.0, C("#a0604a", 90 if s < 0 else 120), 2.4, fm)
    # barba de un día (antes de los labios)
    beard = spline(mirror([(256, 300), (290, 302), (326, 264), (344, 240), (338, 292), (314, 330), (284, 354), (256, 362)]), True, 8)
    bm = ImageChops.multiply(a.mask(beard).filter(ImageFilter.GaussianBlur(14 * S)), fm)
    a.paint(ImageChops.multiply(bm, _noise(11, 2, 150, 255, 0.35)), C("#3e281c", 110))
    a.paint(ImageChops.multiply(bm, _noise(12, 14, 120, 255, 5)), C("#6a4e40", 45))
    # labios: superior con arco de cupido, inferior más lleno; media sonrisa a la derecha
    a.soft(fm, spline([(248, 298), (252, 308), (260, 308), (264, 298)], True, 6), SK_D[:3] + (110,), 2)
    lip_u = spline([(232, 319), (246, 313), (254, 314), (258, 313), (266, 314), (280, 317), (284, 320), (258, 320), (236, 321)], True, 8)
    soft_fill(a, lip_u, C("#b06656"), 0.8, fm)
    lip_l = spline([(238, 322), (258, 322), (278, 322), (274, 330), (258, 334), (242, 330)], True, 8)
    lm = soft_fill(a, lip_l, C("#c47a66"), 0.9, fm)
    a.soft(lm, ell(254, 326, 12, 3.5), C("#f0b6a0", 150), 2.5)
    soft_line(a, spline([(228, 323), (244, 321), (258, 321), (272, 321), (288, 323)], False, 8), 1.8, C("#4a1e16", 220), 0.6)
    a.soft(fm, ell(258, 340, 18, 5), SK_DD[:3] + (130,), 3)
    # barbilla con hoyuelo
    a.soft(fm, ell(250, 350, 16, 7), SK_L[:3] + (90,), 4)
    soft_line(a, [(258, 344), (258, 354)], 1.6, C("#8c4f38", 120), 1.2, fm)
    # piel: poros y variación de tono
    a.paint(ImageChops.multiply(fm, _noise(3, 2, 0, 40, 0.3)), C("#9a5a40", 40))
    a.paint(ImageChops.multiply(fm, _noise(4, 2, 225, 255, 0.3)), C("#ffe0c8", 40))
    a.paint(ImageChops.multiply(fm, _noise(5, 18, 170, 255, 6)), RED[:3] + (40,))
    # ojos azules intensos, mirada segura con un punto de picardía
    if masked:
        # antifaz de energía: material técnico verde con trama hexagonal
        mask = spline(mirror([(256, 210), (280, 198), (318, 192), (350, 198), (346, 214), (336, 238), (312, 250), (284, 246), (264, 234)]), True, 10)
        a.soft(fm, [(x, y + 6) for x, y in mask], C("#3a2a10", 130), 5)   # sombra sobre la piel
        a.glow(mask, C("#5dff9a", 110), 8)
        mm = soft_fill(a, mask, C("#159a49"), 0.7)
        a.soft(mm, [(170, 220), (342, 220), (342, 260), (170, 260)], C("#0a4e24", 210), 10)
        a.soft(mm, [(170, 190), (240, 190), (236, 230), (170, 230)], C("#6dffa6", 120), 10)
        hexes = Image.new("L", (W, W), 0)
        hd = ImageDraw.Draw(hexes)
        r = 5.0
        for row in range(0, 30):
            for col in range(0, 50):
                cx = 160 + col * r * 1.5
                cy = 186 + row * r * 1.732 + (r * 0.866 if col % 2 else 0)
                hd.polygon([((cx + r * math.cos(math.pi / 3 * k)) * S, (cy + r * math.sin(math.pi / 3 * k)) * S) for k in range(6)], outline=255)
        a.paint(ImageChops.multiply(hexes, mm), C("#b8ffd0", 45))
        soft_line(a, spline([(186, 204), (226, 198), (250, 208)], False, 8), 3.0, C("#e6fff0", 170), 2.0, mm)
        soft_line(a, spline([(272, 206), (312, 196), (344, 202)], False, 8), 2.4, C("#e6fff0", 110), 2.0, mm)
        edge_light(a, mm, 3, 3, C("#073a1b", 200), 1.2)
        for s in (-1, 1):
            ex = 256 + s * 46
            hole = spline([(ex - 21 * s, 226), (ex - 6 * s, 213), (ex + 10 * s, 212), (ex + 25 * s, 220), (ex + 10 * s, 233), (ex - 8 * s, 234)], True, 8)
            hm_ = a.mask(hole)
            a.paint(hm_, SK_D)
            a.soft(hm_, ell(ex, 222, 26, 14), C("#8a4c36", 160), 5)
            real_eye(a, ex, 225, s, hm_, lid_up=-2.0 if s < 0 else -2.6, squint=2.6)
            a.paint(ImageChops.subtract(hm_.filter(ImageFilter.MaxFilter(5 * S)), hm_).filter(ImageFilter.GaussianBlur(1.2 * S)), C("#9dffc0", 150))
        real_brow_masked = [(256 + s * 46, 202) for s in (-1, 1)]
        for s, (bx, by) in zip((-1, 1), real_brow_masked):
            up = 1.5 if s < 0 else 0
            soft_line(a, spline([(bx - 22 * s, by + 7), (bx, by - 1 - up), (bx + 26 * s, by + 1 - up * 0.4)], False, 8), 3.5, C("#0a4f24", 170), 2.0, mm)
    else:
        for s in (-1, 1):
            ex = 256 + s * 46
            real_eye(a, ex, 228, s, fm, lid_up=-2.0 if s < 0 else -2.6, squint=2.6)
            real_brow(a, ex, 209, s, raise_=1.5 if s < 0 else 0.0, seed=20 + s)
        for s in (-1, 1):
            soft_line(a, [(256 + s * 7, 206), (256 + s * 9, 220)], 2.2, C("#8c4f38", 130), 1.4, fm)
    # pelo castaño corto con volumen, peinado hacia atrás y a un lado
    hair = spline([(174, 196), (168, 150), (174, 112), (198, 86), (240, 70), (290, 70), (328, 86), (348, 116), (352, 152), (346, 198),
                   (334, 160), (318, 136), (290, 128), (256, 126), (224, 130), (200, 140), (186, 162)], True, 10)
    hrm = soft_fill(a, hair, C("#3a2214"), 1.2)
    a.soft(hrm, [(290, 70), (360, 110), (356, 200), (320, 150)], C("#2a160a", 170), 14)
    rnd = np.random.default_rng(7)
    shades = [C("#4e3020"), C("#5f3c26"), C("#74502f"), C("#2e1a0e"), C("#8a6242")]
    for _ in range(520):
        x0 = rnd.uniform(184, 336)
        y0 = 130 + ((x0 - 256) / 80) ** 2 * 16 + rnd.uniform(-2, 6)
        x2 = 256 + (x0 - 256) * 0.82 + 24 + rnd.uniform(-10, 10)
        y2 = 78 + ((x2 - 268) / 86) ** 2 * 36 + rnd.uniform(-2, 8)
        cx_, cy_ = x0 + (x2 - x0) * 0.25 - 8, y0 - 36 + rnd.uniform(-6, 6)
        pts = [((1 - t) ** 2 * x0 + 2 * (1 - t) * t * cx_ + t * t * x2, (1 - t) ** 2 * y0 + 2 * (1 - t) * t * cy_ + t * t * y2) for t in [k / 8 for k in range(9)]]
        col = shades[int(rnd.integers(0, len(shades)))]
        soft_line(a, pts, rnd.uniform(0.8, 1.8), col[:3] + (int(rnd.uniform(110, 220)),), 0.4, hrm)
    for _ in range(140):   # laterales cortos, hacia atrás
        s = -1 if rnd.random() < 0.5 else 1
        x0 = 256 + s * rnd.uniform(74, 90)
        y0 = rnd.uniform(150, 200)
        soft_line(a, [(x0, y0), (x0 + s * rnd.uniform(2, 6), y0 - rnd.uniform(14, 26))], rnd.uniform(0.8, 1.4), shades[int(rnd.integers(0, 4))][:3] + (180,), 0.4, hrm)
    a.soft(hrm, spline([(206, 92), (250, 74), (294, 78), (270, 96), (226, 104)], True, 8), C("#a8805a", 90), 8)
    a.soft(fm, spline([(200, 126), (250, 122), (262, 150), (232, 160), (206, 146)], True, 8), C("#7a4030", 120), 8)
    for _ in range(80):
        x0, y0 = rnd.uniform(200, 266), rnd.uniform(112, 128)
        x2, y2 = x0 - rnd.uniform(4, 22), rnd.uniform(138, 160)
        cx_, cy_ = x0 + 3, (y0 + y2) / 2 - 6
        pts = [((1 - t) ** 2 * x0 + 2 * (1 - t) * t * cx_ + t * t * x2, (1 - t) ** 2 * y0 + 2 * (1 - t) * t * cy_ + t * t * y2) for t in [k / 8 for k in range(9)]]
        col = shades[int(rnd.integers(0, len(shades)))]
        soft_line(a, pts, rnd.uniform(0.8, 1.6), col[:3] + (int(rnd.uniform(120, 220)),), 0.4)
    edge_light(a, hrm, 3, 1, rim[:3] + (120,), 1.2)
    soft_line(a, spline([(214, 76), (230, 66), (248, 66)], False, 6), 1.0, C("#6e4426", 150), 0.4)
    # luz de contorno sobre la cara (lado en sombra) y borde cálido del lado iluminado
    edge_light(a, fm, 3, 1, rim[:3] + (110,), 1.4)
    edge_light(a, fm, -2, 0, C("#ffd9bc", 50), 1.6)
    body.put(a, turn=0.6, tilt=0.015)


def hal(masked):
    a = Art(C("#3c4950"), C("#0a0e12"), C("#7dffa8") if masked else C("#a9c8ff"))
    rnd = np.random.default_rng(3)
    for _ in range(14):
        cx, cy = rnd.uniform(0, 512), rnd.uniform(0, 380)
        a.glow(ell(cx, cy, rnd.uniform(50, 110), rnd.uniform(30, 60)), C("#5a6a74", int(rnd.uniform(30, 70))), 26)
    a.glow(ell(256, 520, 200, 80), C("#2aa05a", 70) if masked else C("#3a3226", 60), 40)
    SK, SK_D, SK_DD = C("#e2a888"), C("#b97a5c"), C("#8c4f38")
    rim = C("#7dffa8", 170) if masked else C("#a9c8ff", 140)
    # cuello y trapecios
    neck = spline(mirror([(256, 300), (306, 304), (320, 360), (346, 396), (256, 410)]), True, 8)
    nk = soft_fill(a, neck, SK, 0.8)
    a.soft(nk, [(190, 290), (330, 290), (336, 360), (186, 346)], SK_DD[:3] + (220,), 12)
    a.soft(nk, [(286, 300), (340, 300), (340, 410), (296, 410)], SK_D[:3] + (170,), 10)
    for s in (-1, 1):
        soft_line(a, spline([(256 + s * 26, 338), (256 + s * 20, 364), (256 + s * 8, 396)], False, 6), 3.0, SK_D[:3] + (120,), 3, nk)
    a.soft(nk, ell(258, 364, 7, 10), C("#f0bea0", 90), 4)
    if masked:
        # traje del Cuerpo: verde profundo, cuello alto y costuras de energía
        suit = spline(mirror([(256, 344), (304, 344), (326, 366), (410, 392), (486, 436), (524, 540)]), True, 10)
        sm = soft_fill(a, suit, C("#145c2e"), 0.8)
        a.soft(sm, [(120, 370), (250, 356), (250, 540), (100, 540)], C("#2b9a55", 140), 32)
        a.soft(sm, [(320, 360), (524, 420), (524, 540), (316, 540)], C("#05190c", 220), 30)
        a.soft(sm, [(0, 420), (80, 400), (70, 540), (0, 540)], C("#05190c", 200), 22)
        mesh = Image.new("L", (W, W), 0)
        md = ImageDraw.Draw(mesh)
        for k in range(-W, 2 * W, 5 * S):
            md.line([(k, 0), (k - W, W)], fill=255, width=1)
            md.line([(k - W, 0), (k, W)], fill=255, width=1)
        a.paint(ImageChops.multiply(mesh, sm), C("#03140a", 55))
        # cuello alto (mock neck) con pliegue y sombra de la mandíbula
        collar = spline(mirror([(256, 340), (296, 326), (312, 344), (318, 386), (256, 398)]), True, 8)
        clm = soft_fill(a, collar, C("#17662f"), 0.8)
        a.soft(clm, [(256, 330), (330, 330), (330, 400), (264, 400)], C("#05190c", 190), 10)
        a.soft(clm, ell(256, 346, 52, 12), C("#03100a", 200), 6)
        a.soft(clm, ell(232, 372, 14, 20), C("#3dbb6c", 90), 8)
        # costuras de energía
        for s_ in (-1, 1):
            for seam in ([(256 + s_ * 46, 392), (256 + s_ * 108, 420), (256 + s_ * 166, 470), (256 + s_ * 196, 540)],
                         [(256 + s_ * 26, 400), (256 + s_ * 54, 452), (256 + s_ * 64, 540)],
                         [(256 + s_ * 70, 372), (256 + s_ * 150, 392), (256 + s_ * 250, 440)]):
                pts = spline(seam, False, 8)
                soft_line(a, pts, 7.0, C("#3cff86", 70), 5.0, sm)
                soft_line(a, pts, 1.8, C("#c8ffd8", 220), 0.6, sm)
        for _ in range(46):
            x, y = rnd.uniform(60, 460), rnd.uniform(380, 540)
            r = rnd.uniform(0.8, 2.2)
            a.glow(ell(x, y, r * 3, r * 3), C("#5dff9a", 90), 3)
            soft_fill(a, ell(x, y, r, r), C("#e0ffe8", 200), 0.4, sm)
        edge_light(a, sm, 4, 2, rim, 1.5)
        # emblema grande con luz propia
        a.glow(ell(256, 506, 64, 64), C("#7dffa8", 140), 20)
        emblem_real(a, 256, 506, 52)
    else:
        # mono de vuelo de piloto de pruebas: tejido técnico, costuras, cremallera
        suit = spline(mirror([(256, 372), (306, 366), (386, 388), (470, 438), (524, 540)]), True, 10)
        sm = soft_fill(a, suit, C("#6a7452"), 0.8)
        a.soft(sm, [(300, 380), (520, 430), (520, 540), (300, 540)], C("#3f4630", 200), 30)
        a.soft(sm, [(0, 440), (180, 392), (200, 460), (40, 540)], C("#98a37a", 120), 22)
        fabric(a, sm, 30, C("#2c3220"), C("#b4bd92"))
        # pliegues
        for pts, al in (([(120, 430), (160, 470), (170, 540)], 120), ([(380, 420), (350, 470), (352, 540)], 150), ([(214, 460), (226, 540)], 90)):
            soft_line(a, spline(pts, False, 8), 5.0, C("#3a4128", al), 4.0, sm)
            soft_line(a, spline([(x - 5, y) for x, y in pts], False, 8), 2.0, C("#a7b184", al // 2), 2.5, sm)
        # camiseta interior en la abertura del cuello
        tee = spline(mirror([(256, 386), (290, 372), (300, 380), (256, 418)]), True, 6)
        tm = soft_fill(a, tee, C("#5a5f4a"), 0.8)
        a.soft(tm, [(220, 370), (300, 370), (300, 392), (220, 392)], C("#2f3326", 160), 4)
        # solapas del cuello con pespunte
        for s in (-1, 1):
            lap = spline([(256 + s * 8, 432), (256 + s * 50, 374), (256 + s * 92, 378), (256 + s * 50, 452)], True, 6)
            lm = soft_fill(a, lap, C("#5f6947"), 0.8)
            a.soft(lm, [(256 + s * 8, 432), (256 + s * 50, 374), (256 + s * 62, 380), (256 + s * 18, 440)], C("#323823", 170), 5)
            edge_light(a, lm, s * 3, 2, C("#aab486", 120), 1.0)
            dashed(a, [(256 + s * 16, 430), (256 + s * 52, 382), (256 + s * 84, 384)], C("#3a4128", 200), 1.2, 4, 3)
            a.soft(sm, [(256 + s * 10, 446), (256 + s * 54, 456), (256 + s * 50, 470), (256 + s * 14, 460)], C("#2c3220", 140), 6)
        # cremallera metálica
        for y in range(422, 540, 5):
            soft_fill(a, [(252, y), (260, y), (260, y + 2.5), (252, y + 2.5)], C("#b8b6a8", 220), 0.3)
            soft_fill(a, [(252, y + 2.5), (256, y + 2.5), (256, y + 4.5), (252, y + 4.5)], C("#5a5a52", 200), 0.3)
        soft_fill(a, [(250, 418), (262, 418), (262, 438), (250, 438)], C("#d8d6c8"), 0.4)
        soft_fill(a, [(253, 438), (259, 438), (259, 452), (253, 452)], C("#8a887c"), 0.4)
        # parche bordado en el hombro y cinta con el nombre
        pm = soft_fill(a, ell(156, 470, 30, 30), C("#c77a2e"), 0.8)
        fabric(a, pm, 40, C("#6a3a10"), C("#f2b26a"), 50)
        a.soft(pm, ell(146, 460, 22, 16), C("#ffcf8a", 110), 8)
        dashed(a, ell(156, 470, 26, 26, 64) + [ell(156, 470, 26, 26, 64)[0]], C("#5a2e0c", 200), 1.2, 3, 2)
        wing = [(132, 472), (150, 462), (156, 456), (162, 462), (180, 472), (162, 474), (156, 480), (150, 474)]
        wm = soft_fill(a, wing, C("#efe2c2"), 0.6)
        fabric(a, wm, 41, C("#8a7a5a"), C("#ffffff"), 60)
        nt = soft_fill(a, [(318, 452), (388, 448), (390, 474), (320, 478)], C("#3c4430"), 0.8)
        fabric(a, nt, 50, C("#1c2014"), C("#7a8460"), 50)
        dashed(a, [(322, 455), (385, 451), (387, 471), (323, 475), (322, 455)], C("#7a8460", 200), 1.0, 3, 2)
        soft_line(a, [(330, 463), (378, 461)], 2.2, C("#d8d0b0", 190), 0.8)
        edge_light(a, sm, 4, 2, rim, 1.5)
    hal_real_head(a, masked)
    a.save("hal" if masked else "hal_piloto")


def emblem_real(a, cx, cy, r):
    """Emblema del Cuerpo con luz propia (sin contorno de tinta)."""
    soft_fill(a, ell(cx, cy, r, r), C("#eafff0"), 0.8)
    a.soft(None, ell(cx - r * 0.3, cy - r * 0.3, r * 0.6, r * 0.5), C("#ffffff", 120), 6)
    fg = C("#1a9b47")
    ring = ImageChops.subtract(a.mask(ell(cx, cy, r * 0.52, r * 0.52)), a.mask(ell(cx, cy, r * 0.3, r * 0.3)))
    a.paint(ring, fg)
    for sy in (-1, 1):
        a.paint(a.mask([(cx - r * 0.66, cy + sy * r * 0.52), (cx + r * 0.66, cy + sy * r * 0.52), (cx + r * 0.66, cy + sy * r * 0.68), (cx - r * 0.66, cy + sy * r * 0.68)]), fg)
        a.paint(a.mask([(cx - r * 0.11, cy + sy * r * 0.28), (cx + r * 0.11, cy + sy * r * 0.28), (cx + r * 0.11, cy + sy * r * 0.54), (cx - r * 0.11, cy + sy * r * 0.54)]), fg)
    a.paint(ImageChops.subtract(a.mask(ell(cx, cy, r + 3, r + 3)), a.mask(ell(cx, cy, r, r))).filter(ImageFilter.GaussianBlur(1.5 * S)), C("#0b4a24", 200))


# ---------------------------------------------------------------- Abin Sur

def abin_sur():
    a = Art(C("#3b1830"), C("#0c0509"), C("#7dffa8", 190))
    SK, SK_D, SK_DD, SK_L = C("#c04a72"), C("#8a2c51"), C("#5c1734"), C("#e7799d")
    lantern_uniform(a, 400, 64, wide=1.1, green=C("#1c9447"), damage=True)
    emblem(a, 256, 490, 36, bg=C("#e2e8e1"))
    nk = a.shape(spline(mirror([(256, 306), (302, 310), (316, 368), (330, 396), (256, 402)]), True, 8), SK)
    a.form_shadow(nk, -18, 0, SK_D)
    a.soft(nk, [(196, 294), (320, 294), (326, 356), (190, 344)], SK_DD[:3] + (220,), 12)
    for sx in (-1, 1):
        em = a.shape(spline([(256 + sx * 82, 212), (256 + sx * 98, 204), (256 + sx * 104, 236), (256 + sx * 90, 262), (256 + sx * 80, 258)], True, 6), SK if sx < 0 else SK_D, 3)
    # cráneo calvo y alto, rasgos nobles
    head = spline(mirror([(256, 70), (304, 76), (336, 108), (348, 160), (344, 222), (336, 272), (318, 308), (288, 334), (256, 342)]), True, 10)
    hm = a.shape(head, SK, 4.0)
    a.form_shadow(hm, -24, -8, SK_D)
    a.soft(hm, spline([(302, 232), (338, 236), (330, 292), (300, 322), (308, 280)], True, 8), SK_D, 6)
    a.rim_light(hm, -5, 2)
    # crestas craneales modeladas con luz y sombra (no líneas sueltas)
    for sx in (-1, 1):
        cr = [(256 + sx * 22, 80), (256 + sx * 46, 112), (256 + sx * 58, 160), (256 + sx * 50, 160), (256 + sx * 38, 116), (256 + sx * 16, 86)]
        a.soft(hm, cr, SK_L[:3] + (170,) if sx < 0 else SK_L[:3] + (90,), 4)
        sh = [(x + sx * 9, y + 3) for x, y in cr]
        a.soft(hm, sh, SK_DD[:3] + (150,), 5)
    a.soft(hm, spline([(222, 88), (262, 80), (288, 94), (262, 108), (230, 104)], True, 6), SK_L[:3] + (200,), 10)
    a.soft(hm, spline(mirror([(256, 206), (292, 196), (334, 202), (330, 226), (296, 234), (262, 226)]), True, 8), SK_DD[:3] + (150,), 7)
    # cejas y ojos cansados pero serenos
    for sx in (-1, 1):
        ex = 256 + sx * 48
        a.line([(256 + sx * 22, 204), (256 + sx * 46, 196), (256 + sx * 72, 202)], 4.0, SK_DD)
        eye = [(ex - 22 * sx, 224), (ex, 215), (ex + 22 * sx, 220), (ex + 2 * sx, 229)]
        e = a.shape(spline(eye, True, 6), C("#f4eef2"), 2.5)
        a.paint(ImageChops.multiply(a.mask(ell(ex + sx, 222, 6.5, 6.5)), e), C("#d8b64a"))
        a.paint(ImageChops.multiply(a.mask(ell(ex + sx, 222, 3.2, 3.2)), e), INK)
        a.paint(a.mask(ell(ex + sx - 2, 220, 1.5, 1.5)), C("#ffffff"))
        # párpado caído (agotamiento)
        a.shade(e, [(ex - 26, 210), (ex + 26, 210), (ex + 26, 220), (ex - 26, 219)], SK_D)
        a.line([(ex - 22 * sx, 222), (ex, 213), (ex + 22 * sx, 218)], 3.2)
        a.line([(ex - 14 * sx, 236), (ex + 14 * sx, 234)], 1.8, SK_DD, hm)
    a.shade(hm, spline([(258, 234), (272, 272), (276, 286), (262, 292), (264, 268)], True, 6), SK_D)
    a.line(spline([(244, 288), (256, 294), (272, 288)], False, 6), 2.6)
    a.line(spline([(230, 314), (256, 316), (284, 312)], False, 8), 3.4)
    a.shade(hm, spline([(236, 320), (280, 318), (268, 330), (246, 330)], True, 6), SK_D)
    # herida en la sien y moratón
    a.soft(hm, ell(204, 156, 26, 20), C("#5a1438", 200), 10)
    a.soft(hm, ell(206, 156, 13, 9), C("#3d0a22", 200), 5)
    a.line(spline([(192, 148), (204, 156), (218, 164)], False, 6), 2.4, C("#2a0610"), hm)
    a.soft(hm, [(208, 162), (212, 162), (206, 194), (203, 194)], C("#6e0f1c", 190), 1.5)
    a.shape(spline(mirror([(256, 394), (292, 382), (320, 374), (326, 392), (300, 406), (256, 412)]), True, 8), C("#1c9447"), 3.5)
    a.save("abin_sur")


# ---------------------------------------------------------------- voces e iconos

def torre():
    """Voz de la torre de control: icono de radio, no un personaje."""
    a = Art(C("#2e3338"), C("#0a0c0e"), C("#ffc27a"))
    a.shape([(232, 168), (280, 168), (306, 420), (206, 420)], C("#454d55"))
    cab = a.shape([(172, 122), (340, 122), (318, 176), (194, 176)], C("#5f6a74"))
    a.shape([(190, 132), (322, 132), (310, 164), (202, 164)], C("#f0b55a"), 2.5)
    for i in range(3):
        r = 54 + i * 36
        a.line([(256 + r * math.cos(t), 112 + r * math.sin(t)) for t in [-2.4 + 0.08 * k for k in range(21)]], 7.0, C("#f0b55a", 230 - i * 60))
    a.shape([(148, 420), (364, 420), (382, 462), (130, 462)], C("#2e343a"))
    a.save("torre")


def anillo():
    a = Art(C("#0f5a30"), C("#020a05"), C("#7dffa8", 190))
    a.glow(ell(256, 236, 170, 170), C("#4dff8a", 120), 40)
    band = ImageChops.subtract(a.mask(ell(256, 318, 126, 58)), a.mask(ell(256, 318, 88, 34)))
    a.paint(band.filter(ImageFilter.MaxFilter(13)), INK)
    a.paint(band, C("#1fb257"))
    a.shape(ell(256, 216, 96, 96), C("#16893f"), 4.5)
    gm = a.shape(ell(256, 216, 78, 78), C("#36dc72"), 3)
    a.shade(gm, ell(226, 186, 36, 22), C("#c8ffd8"))
    emblem(a, 256, 220, 56, bg=C("#c8ffd8"), fg=C("#0b5a28"))
    a.save("anillo")


if __name__ == "__main__":
    kilowog()
    hal(True)
    hal(False)
    abin_sur()
    torre()
    anillo()
