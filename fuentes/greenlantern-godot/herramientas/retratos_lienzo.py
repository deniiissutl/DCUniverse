"""Lienzo base de los retratos (copia del Canvas de Batman, generar_sprites.py).

Supermuestreo x3, máscaras en unidades de 200 x 200 y composición en coma
flotante. Luces de contorno de Green Lantern: verde del anillo por la derecha
y un hilo verde pálido por la izquierda (en Batman: acero y dorado).
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw

SS = 3            # supermuestreo


def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0


STEEL = hexc("#59F08A")   # contorno principal: verde del anillo
GOLD = hexc("#C8F5D2")    # hilo de luz secundario: verde pálido
SHADOW = np.array([0.02, 0.07, 0.045])   # tono de las sombras (Batman: azul noche)


class Canvas:
    """Lienzo RGBA en coma flotante con coordenadas en unidades.
    (ox, oy) = posición en unidades del píxel (0,0); y crece hacia abajo."""

    def __init__(self, w_units, h_units, ox, oy, ppu=6):
        self.k = ppu * SS
        self.W = int(round(w_units * self.k))
        self.H = int(round(h_units * self.k))
        self.ox, self.oy = ox, oy
        self.rgb = np.zeros((self.H, self.W, 3))
        self.a = np.zeros((self.H, self.W))
        yy, xx = np.mgrid[0:self.H, 0:self.W]
        self.ux = xx / self.k + ox
        self.uy = yy / self.k + oy

    def px(self, p):
        return ((p[0] - self.ox) * self.k, (p[1] - self.oy) * self.k)

    def mask_poly(self, pts):
        im = Image.new("L", (self.W, self.H), 0)
        ImageDraw.Draw(im).polygon([self.px(p) for p in pts], fill=255)
        return np.asarray(im, dtype=np.float64) / 255.0

    def mask_ellipse(self, c, rx, ry):
        im = Image.new("L", (self.W, self.H), 0)
        x0, y0 = self.px((c[0] - rx, c[1] - ry))
        x1, y1 = self.px((c[0] + rx, c[1] + ry))
        ImageDraw.Draw(im).ellipse([x0, y0, x1, y1], fill=255)
        return np.asarray(im, dtype=np.float64) / 255.0

    def mask_line(self, pts, width):
        im = Image.new("L", (self.W, self.H), 0)
        ImageDraw.Draw(im).line([self.px(p) for p in pts], fill=255, width=max(1, int(width * self.k)), joint="curve")
        return np.asarray(im, dtype=np.float64) / 255.0

    def over(self, rgb, alpha):
        """Compone (rgb, alpha) encima."""
        alpha = np.clip(alpha, 0, 1)
        out_a = alpha + self.a * (1 - alpha)
        num = rgb * alpha[..., None] + self.rgb * (self.a * (1 - alpha))[..., None]
        self.rgb = np.where(out_a[..., None] > 1e-6, num / np.maximum(out_a, 1e-6)[..., None], 0)
        self.a = out_a

    def fill(self, mask, col, alpha=1.0):
        rgb = np.broadcast_to(np.array(col, float), self.rgb.shape)
        self.over(rgb, mask * alpha)


def weave(cv, scale=1.6, amt=0.08):
    """Tejido técnico: trama cruzada fina."""
    x, y = cv.ux * scale * 2 * math.pi, cv.uy * scale * 2 * math.pi
    return 1.0 + amt * (np.sin(x) * np.sin(y)) + amt * 0.5 * np.sign(np.sin(x * 0.5) * np.sin(y * 0.5))


def glow(cv, center, r, col, amt=0.8):
    d = np.sqrt((cv.ux - center[0]) ** 2 + (cv.uy - center[1]) ** 2)
    g = np.exp(-(d / r) ** 2) * amt
    cv.over(np.broadcast_to(np.array(col, float), cv.rgb.shape), g * (cv.a > 0.01))
