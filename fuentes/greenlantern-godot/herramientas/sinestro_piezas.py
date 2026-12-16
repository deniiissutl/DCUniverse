"""Cabeza de Sinestro para `LanternRig` (look "sinestro") a partir de `origen/sinestro/`.

Uso:  python herramientas/sinestro_piezas.py
La figura de Gemini (`sinestro_figura.jpg`, 864x1152) se generó sobre la de Hal y, del cuello
alto del traje hacia abajo, es idéntica píxel a píxel a `hal_figura_gemini.png`: el cuerpo usa
las piezas de Hal (`assets/art/hal/`, mismas anclas) y aquí solo se recorta la cabeza, con los
mismos cortes y anclas que la de Hal (`hal_piezas.piezas_figura`).
Salida: assets/art/sinestro/head.png. Imprime sus anclas: van en `LanternRig.PIEZAS_SINESTRO`.
`sinestro_piezas_hoja.jpg` y `sinestro_brazo_izq.jpg` quedan en el origen como respaldo.
"""
import json
import os

import numpy as np
from PIL import Image

import hal_piezas as hp

ORIGEN = os.path.join(hp.ORIGEN, "sinestro")
SALIDA = os.path.join(hp.AQUI, "..", "assets", "art", "sinestro")
# por encima de esta fila la figura de Sinestro difiere de la de Hal (cabeza); por debajo, no
FILA_IGUAL = 250


def comprobar_cuerpo(rgb: np.ndarray) -> None:
    """Para si el cuerpo ya no coincide con el de Hal (entonces hay que recortarlo todo)."""
    hal = np.array(Image.open(os.path.join(hp.ORIGEN, "hal_figura_gemini.png")).convert("RGB")).astype(np.float32)
    dif = np.abs(hal[FILA_IGUAL:] - rgb[FILA_IGUAL:]).max(axis=2) > 60
    if dif.sum() > 200:
        raise SystemExit("El cuerpo de la figura no coincide con el de Hal (%d px distintos)" % dif.sum())


def main() -> None:
    rgb = np.array(Image.open(os.path.join(ORIGEN, "sinestro_figura.jpg")).convert("RGB")).astype(np.float32)
    comprobar_cuerpo(rgb)
    hoja = hp.recortar_hoja(np.array(Image.open(os.path.join(hp.ORIGEN, "hal_piezas_hoja.png")).convert("RGBA")))
    figura, anclas = hp.piezas_figura(rgb, hoja["torso"])
    os.makedirs(SALIDA, exist_ok=True)
    img = hp.limpiar(figura["head"])
    img.save(os.path.join(SALIDA, "head.png"), optimize=True)
    print("head", img.size)
    print("anclas de la cabeza:", json.dumps(anclas["head"]))


if __name__ == "__main__":
    main()
