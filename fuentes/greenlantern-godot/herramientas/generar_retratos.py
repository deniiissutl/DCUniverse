"""Iconos 512x512 de las voces que no son personajes (radio y anillo).

Las caras de los personajes las genera `herramientas/retratos.py` (mismo
sistema que los retratos de Batman).

Uso:  python herramientas/generar_retratos.py
Salida: assets/art/retratos/anillo.png (torre.png ya es una ilustración externa;
        su icono antiguo solo se regenera con: python herramientas/generar_retratos.py torre)
"""
import math
import os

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
    import sys
    if "torre" in sys.argv[1:]:
        torre()
    anillo()
