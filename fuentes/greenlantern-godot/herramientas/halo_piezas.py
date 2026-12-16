"""Auras de las piezas (halo del anillo en el perfil de rendimiento Bajo) a partir de Gemini.

Uso:  python herramientas/halo_piezas.py
Origen: herramientas/origen/halo/<personaje>_<pieza>_halo.(png|jpg), una imagen por pieza sobre
negro: el contorno de la pieza en verde neón con resplandor, el interior negro. Se generaron en
Gemini adjuntando cada pieza sobre negro (margen del 25 % y escala x3); Gemini no respeta del
todo el encuadre, así que cada aura se alinea con su pieza: el contorno se rellena para obtener
la silueta y su caja se lleva a la caja del alfa de la pieza (escala x/y y desplazamiento).
Salida: assets/art/<personaje>/<pieza>__halo.png, del tamaño de la pieza más HALO_MARGEN por
lado (mismo origen que la pieza desplazado -HALO_MARGEN), alfa por luminancia. Imprime el
solapamiento (IoU) de cada silueta con su pieza para detectar un aura cambiada de pieza.
"""
import glob
import os
import re

import numpy as np
from PIL import Image
from scipy import ndimage

AQUI = os.path.dirname(os.path.abspath(__file__))
ORIGEN = os.path.join(AQUI, "origen", "halo")
ARTE = os.path.join(AQUI, "..", "assets", "art")
HALO_MARGEN = 28  # igual que HalRig.HALO_MARGEN
IOU_MINIMO = 0.75


def silueta(rgb: np.ndarray) -> np.ndarray:
    """Interior del contorno de neón: la línea brillante rellena."""
    linea = rgb.max(axis=2) > 150
    linea = ndimage.binary_closing(linea, iterations=3)
    relleno = ndimage.binary_fill_holes(linea)
    lab, n = ndimage.label(relleno)
    if n > 1:
        tam = ndimage.sum(np.ones_like(relleno), lab, range(1, n + 1))
        relleno = lab == (int(np.argmax(tam)) + 1)
    return relleno


def caja(mask: np.ndarray) -> tuple:
    ys, xs = np.where(mask)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def alinear(personaje: str, pieza: str, ruta: str) -> float:
    pz = Image.open(os.path.join(ARTE, personaje, pieza + ".png")).convert("RGBA")
    alfa = np.array(pz)[..., 3] > 40
    rgb = np.array(Image.open(ruta).convert("RGB")).astype(np.float32)
    sil = silueta(rgb)
    ax0, ay0, ax1, ay1 = caja(sil)
    px0, py0, px1, py1 = caja(alfa)
    sx = (px1 - px0) / (ax1 - ax0)
    sy = (py1 - py0) / (ay1 - ay0)
    g = HALO_MARGEN
    w, h = pz.width + 2 * g, pz.height + 2 * g
    # punto (u, v) de la salida → (x, y) del aura: x = ax0 + (u - g - px0) / sx
    coef = (1 / sx, 0, ax0 - (g + px0) / sx, 0, 1 / sy, ay0 - (g + py0) / sy)
    img = Image.fromarray(rgb.astype(np.uint8)).transform((w, h), Image.AFFINE, coef, resample=Image.BICUBIC)
    a = np.array(img).astype(np.float32)
    mx = a.max(axis=2)
    alfa_out = np.clip((mx - 8) / 200.0, 0, 1)
    col = np.clip(a / np.maximum(alfa_out[..., None], 0.02), 0, 255)
    out = np.dstack([col, alfa_out * 255]).astype(np.uint8)
    Image.fromarray(out).save(os.path.join(ARTE, personaje, pieza + "__halo.png"), optimize=True)
    # comprobación: silueta alineada frente al alfa de la pieza
    m = Image.fromarray((sil * 255).astype(np.uint8)).transform((w, h), Image.AFFINE, coef, resample=Image.NEAREST)
    sil_out = np.array(m)[g:g + pz.height, g:g + pz.width] > 127
    return float((sil_out & alfa).sum() / max((sil_out | alfa).sum(), 1))


def main() -> None:
    malos = []
    for ruta in sorted(glob.glob(os.path.join(ORIGEN, "*_halo.*"))):
        m = re.match(r"(hal|sinestro)_(.+)_halo\.(png|jpg)$", os.path.basename(ruta))
        if not m:
            continue
        personaje, pieza = m.group(1), m.group(2)
        iou = alinear(personaje, pieza, ruta)
        print("%-9s %-12s IoU %.2f" % (personaje, pieza, iou))
        if iou < IOU_MINIMO:
            malos.append("%s/%s" % (personaje, pieza))
    if malos:
        raise SystemExit("Auras que no encajan con su pieza: " + ", ".join(malos))


if __name__ == "__main__":
    main()
