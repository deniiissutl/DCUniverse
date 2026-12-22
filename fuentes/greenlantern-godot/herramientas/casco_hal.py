"""Cabeza de Hal con casco y máscara de oxígeno para la cabina del caza.

    python herramientas/casco_hal.py

origen/hal_piloto/hal_piloto_casco.png (fondo negro) -> assets/art/hal_piloto/head__casco.png
Quita el fondo negro y los huecos entre el tubo y el cable, y escribe las anclas que van en
`HalRig.CASCO` (el mismo punto de la cabeza sin casco, para que ojos y cuello no salten).
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

RAIZ = Path(__file__).resolve().parent.parent
ORIGEN = RAIZ / "herramientas/origen/hal_piloto/hal_piloto_casco.png"
SALIDA = RAIZ / "assets/art/hal_piloto/head__casco.png"
UMBRAL = 8                      # más oscuro que esto es fondo
HUECOS = [(795, 725), (746, 834)]  # dentro del lazo del cable y tras el final del tubo
ESCALA = 0.5
# cabeza sin casco (píxeles de head.png) = imagen * K + D, ajustado con ojo y cuello
K = 0.30
D = (-56.0, -27.6)
ANCLAS_CABEZA = [(51, 105), (51, 197)]


def main() -> None:
    im = Image.open(ORIGEN).convert("RGB")
    rgb = np.asarray(im).astype(np.float32)
    etiquetas, _ = ndimage.label(rgb.max(axis=2) < UMBRAL)
    fondo = etiquetas == etiquetas[0, 0]
    for x, y in HUECOS:
        assert etiquetas[y, x] > 0, f"el hueco {x},{y} no es fondo"
        fondo |= etiquetas == etiquetas[y, x]
    figura, n = ndimage.label(~fondo)
    # solo la figura: fuera motas sueltas de compresión
    figura = figura == 1 + int(np.argmax(ndimage.sum(~fondo, figura, range(1, n + 1))))
    ys, xs = np.nonzero(figura)
    x0, y0 = int(xs.min()) - 6, int(ys.min()) - 6
    x1, y1 = int(xs.max()) + 7, int(ys.max()) + 7
    # premultiplicado al reducir: el borde no coge halo del fondo
    a = figura.astype(np.float32)
    capas = [Image.fromarray(c[y0:y1, x0:x1]) for c in (*(rgb[..., i] * a for i in range(3)), a * 255.0)]
    tam = (round((x1 - x0) * ESCALA), round((y1 - y0) * ESCALA))
    r, g, b, al = (np.asarray(c.resize(tam, Image.BOX)) for c in capas)
    div = np.maximum(al / 255.0, 1e-3)
    out = np.dstack([r / div, g / div, b / div, al]).clip(0, 255).round().astype(np.uint8)
    out[al < 1] = 0
    Image.fromarray(out, "RGBA").save(SALIDA)
    anclas = [(((x - D[0]) / K - x0) * ESCALA, ((y - D[1]) / K - y0) * ESCALA) for x, y in ANCLAS_CABEZA]
    print(SALIDA.name, tam, "const CASCO := [%s]" % ", ".join("Vector2(%.1f, %.1f)" % p for p in anclas))


if __name__ == "__main__":
    main()
