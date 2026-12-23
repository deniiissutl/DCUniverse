"""Constructos del anillo: de la imagen generada (sobre negro) al PNG de su ranura.

Entrada: herramientas/origen/constructos/<ranura>.png (RGB, fondo negro, prompts en
docs/PROMPTS_CONSTRUCTOS.md). Salida: assets/art/constructos/<ranura>.png (RGBA).

La luz verde es aditiva: el alfa sale de la luminancia (el brillo tenue queda
semitransparente y el negro desaparece) y el color se desmezcla del negro. Después se
recorta al contenido con un margen y se reduce a 1024 px de lado como mucho.
Si la imagen de origen ya trae transparencia (la esfera), se respeta la suya.
El pivote y la escala de cada ranura los pone ConstructFx.ARTE (scripts/construct_fx.gd).

Versiones: en el origen conviven `<ranura>.png` (v1), `<ranura>v2.png`, `<ranura>v3.png`...;
se usa siempre la más alta y las anteriores quedan para volver atrás.

Uso: python herramientas/constructos_png.py [ranura ...]   (sin argumentos: todas)
"""
import os
import re
import sys

import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
ORIGEN = os.path.join(AQUI, "origen", "constructos")
SALIDA = os.path.join(AQUI, "..", "assets", "art", "constructos")
# ranuras que no se publican (vacío desde que llegó el impacto_escudo bueno, v2)
OMITIR: set[str] = set()
VERSION = re.compile(r"^(?P<ranura>.+?)(?:v(?P<n>\d+))?$")
NEGRO = 8.0       # por debajo de este valor (0-255) es fondo
OPACO = 150.0     # a partir de aquí la luz es opaca
UMBRAL_RECORTE = 0.04
SUCIEDAD = 6      # alfa residual de un fondo ya quitado
MARGEN = 10
LADO_MAX = 1024


def versiones() -> dict[str, str]:
    """Ranura -> archivo de origen de su versión más alta."""
    mejor: dict[str, tuple[int, str]] = {}
    for f in os.listdir(ORIGEN):
        base, ext = os.path.splitext(f)
        if ext.lower() != ".png":
            continue
        m = VERSION.match(base)
        ranura, n = m.group("ranura"), int(m.group("n") or 1)
        if ranura not in mejor or n > mejor[ranura][0]:
            mejor[ranura] = (n, f)
    return {r: f for r, (_, f) in mejor.items()}


def a_alfa(rgb: np.ndarray) -> np.ndarray:
    m = rgb.max(axis=2)
    alfa = np.clip((m - NEGRO) / (OPACO - NEGRO), 0.0, 1.0)
    col = np.clip(rgb / np.maximum(alfa[..., None], 1e-3), 0, 255)
    return np.dstack([col, alfa * 255.0]).astype(np.uint8)


def procesar(ranura: str, archivo: str) -> None:
    origen = Image.open(os.path.join(ORIGEN, archivo))
    if origen.mode == "RGBA" and origen.getchannel("A").getextrema()[0] == 0:
        rgba = np.array(origen)
        rgba[rgba[..., 3] < SUCIEDAD] = 0
    else:
        rgba = a_alfa(np.array(origen.convert("RGB")).astype(np.float32))
    ys, xs = np.nonzero(rgba[..., 3] > UMBRAL_RECORTE * 255)
    h, w = rgba.shape[:2]
    caja = (max(0, xs.min() - MARGEN), max(0, ys.min() - MARGEN), min(w, xs.max() + MARGEN + 1), min(h, ys.max() + MARGEN + 1))
    img = Image.fromarray(rgba).crop(caja)
    k = min(1.0, LADO_MAX / max(img.size))
    if k < 1.0:
        img = img.resize((round(img.width * k), round(img.height * k)), Image.LANCZOS)
    img.save(os.path.join(SALIDA, ranura + ".png"), optimize=True)
    print(f"{ranura}: {archivo} -> {img.size}")


def main() -> None:
    fuentes = versiones()
    for r in sys.argv[1:] or sorted(fuentes):
        if r in OMITIR:
            destino = os.path.join(SALIDA, r + ".png")
            if os.path.exists(destino):
                os.remove(destino)
            print(f"{r}: omitida (ver OMITIR)")
            continue
        if r not in fuentes:
            print(f"{r}: sin imagen de origen")
            continue
        procesar(r, fuentes[r])


if __name__ == "__main__":
    main()
