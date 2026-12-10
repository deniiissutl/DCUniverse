"""Traje de la vitrina de la Batcueva: armadura prototipo WayneTech NS-9
(diseño propio del juego).

1. Renderiza el modelo 3D con Blender (Cycles, fondo transparente) usando
   herramientas/blender_ns9.py  ->  1024 x 2048 px.
2. Con Pillow lo reduce a assets/sprites/props/batsuit_display.png
   (512 x 1024, RGBA, LANCZOS) y mide la figura: fila superior del casco y
   fila de la suela. scenes/world/batcave_kit.gd usa esas filas
   (SUIT_TOP_PX / SUIT_SOLE_PX) para que el traje mida lo mismo que Bruce
   Wayne (escala 1:1).

Uso:
    (variable de entorno BLENDER con la ruta a blender.exe, opcional)
    python herramientas/traje_vitrina.py [--muestras 256]
    python herramientas/traje_vitrina.py --solo-reducir render.png
"""
import os
import subprocess
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "sprites", "props", "batsuit_display.png")
RAW = os.path.join(HERE, "..", ".godot", "ns9_render.png")   # intermedio (ignorado por git)
DEFAULT_BLENDER = os.path.expanduser(r"~\Downloads\blender-portable\extraido\blender-5.3.1-windows-x64\blender.exe")


def render(samples):
    blender = os.environ.get("BLENDER", DEFAULT_BLENDER)
    if not os.path.exists(blender):
        sys.exit("No encuentro Blender: define la variable BLENDER con la ruta a blender.exe")
    os.makedirs(os.path.dirname(RAW), exist_ok=True)
    env = dict(os.environ, NS9_SAMPLES=str(samples))
    subprocess.run([blender, "-b", "--factory-startup", "-P", os.path.join(HERE, "blender_ns9.py"), "--", RAW],
                   check=True, env=env)
    return RAW


def reduce(src):
    im = Image.open(src).convert("RGBA").resize((512, 1024), Image.LANCZOS)
    a = np.asarray(im)[..., 3]
    rows = np.nonzero(a.max(axis=1) > 24)[0]
    top, sole = int(rows.min()), int(rows.max())
    im.save(OUT, optimize=True)
    print("traje de la vitrina ->", os.path.normpath(OUT), im.size)
    print("SUIT_TOP_PX = %d   SUIT_SOLE_PX = %d   (altura %d px)" % (top, sole, sole - top))
    return top, sole


def main(argv):
    if "--solo-reducir" in argv:
        reduce(argv[argv.index("--solo-reducir") + 1])
        return
    samples = int(argv[argv.index("--muestras") + 1]) if "--muestras" in argv else 256
    reduce(render(samples))


if __name__ == "__main__":
    main(sys.argv[1:])
