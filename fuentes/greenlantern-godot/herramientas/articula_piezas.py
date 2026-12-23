"""Piezas de flexión de un personaje montado a mano (`LanternRig.ARTICULA`).

Uso:  python herramientas/articula_piezas.py
El montaje a mano encaja de pie, pero al doblar asoma lo que estaba tapado. De las piezas que ya
tiene saca, en archivos nuevos y sin tocar los originales:
  forearm__flex.png  antebrazo cortado en redondo por el codo (el original trae medio brazo pegado)
  boot__flex.png     bota sin la caña que asoma cuando la espinilla se inclina
  thigh__flex.png    muslo sin el muñón difuminado que queda dentro de la espinilla
  shin__flex.png     espinilla cortada en redondo por la rodilla
  torso__flex.png    el borde de abajo se funde con los muslos en vez de cortarlos en recto
y sus auras (`*__flex__halo.png`). El juego pasa de una a otra según lo que se dobla.
"""
import os

import numpy as np
from PIL import Image

ARTE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "art")
MARGEN = 28   # HalRig.HALO_MARGEN

# px del PNG: codo, dirección del antebrazo desde el codo, radio del corte; y tramo que se funde
DATOS = {
    "gnort": {"thigh": ((102, 43), (0.0, -1.0), 260), "shin": ((77, 128), (0.0, 1.0), 62)},
    "kilowog": {"forearm": ((49, 141), (0.55, 0.84), 44), "boot": ((42, 58), (0.0, 1.0), 31), "torso": (612, 716)},
}


def recorta(im, alfa):
    a = np.array(im)
    a[..., 3] = (a[..., 3] * np.clip(alfa, 0, 1)).astype(np.uint8)
    return Image.fromarray(a, "RGBA")


def main():
    for quien, d in DATOS.items():
        for pieza, dato in d.items():
            for halo, g in (("", 0), ("__halo", MARGEN)):
                ruta = os.path.join(ARTE, quien, pieza + halo + ".png")
                if not os.path.exists(ruta):
                    continue
                im = Image.open(ruta).convert("RGBA")
                Y, X = np.mgrid[0:im.height, 0:im.width].astype(np.float32) - g
                if pieza != "torso":
                    (cx, cy), (dx, dy), r = dato
                    n = (dx * dx + dy * dy) ** 0.5
                    lejos = ((X - cx) * dx + (Y - cy) * dy) / n
                    alfa = np.maximum(lejos + 0.5, r - np.hypot(X - cx, Y - cy) + 0.5)
                else:
                    y0, y1 = dato
                    t = np.clip((Y - y0) / (y1 - y0), 0, 1)
                    alfa = 1 - t * t * (3 - 2 * t)
                recorta(im, alfa).save(os.path.join(ARTE, quien, pieza + "__flex" + halo + ".png"), optimize=True)
                print(quien, pieza + "__flex" + halo, im.size)


if __name__ == "__main__":
    main()
