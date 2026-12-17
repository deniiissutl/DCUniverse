"""Guardianes del Universo a partir de Gemini: figura de frente para `GuardianRig` y retratos.

Uso:  python herramientas/guardianes_png.py
Origen: herramientas/origen/guardianes/ (sobre negro):
  guardian_figura.png, guardian_anciano_figura.png      figura entera de frente (864x1152)
  guardian_retrato.png, guardian_anciano_retrato.png    busto (1024x1024)
  <retrato>_talk.png, <retrato>_blink.png               el mismo busto con la boca abierta /
                                                        los ojos cerrados (Gemini lo repite casi
                                                        igual: solo se recorta lo que cambia)
Salida:
  assets/art/guardianes/guardian.png y anciano.png      figura sin fondo, recortada a su caja
  assets/art/retratos/guardianes.png y guardian_anciano.png (512, sin fondo) con sus recortes
  __talk / __blink, y sus posiciones en scripts/retratos_atlas.gd (CROPS).
"""
import os
import re

import numpy as np
from PIL import Image
from scipy import ndimage

import hal_piezas as hp

ORIGEN = os.path.join(hp.ORIGEN, "guardianes")
ARTE = os.path.join(hp.AQUI, "..", "assets", "art")
ATLAS = os.path.join(hp.AQUI, "..", "scripts", "retratos_atlas.gd")
FIGURAS = {"guardian_figura.png": "guardian.png", "guardian_anciano_figura.png": "anciano.png"}
ALTO_FIGURA = 420  # píxeles de la figura en el juego (mide unas 110 unidades: margen para el zoom)
RETRATOS = {"guardian_retrato": "guardianes", "guardian_anciano_retrato": "guardian_anciano"}
LADO = 512
UMBRAL_CAMBIO = 45  # diferencia por canal a partir de la cual un píxel ha cambiado
MARGEN_RECORTE = 8
BORDE_RESPLANDOR = 6  # píxeles del borde de la figura donde se quita el cerco oscuro (por pasada)


def sin_fondo(ruta: str) -> Image.Image:
    rgb = np.array(Image.open(ruta).convert("RGB")).astype(np.float32)
    return hp.limpiar(Image.fromarray(hp.quitar_fondo_negro(rgb)))


def sin_resplandor(im: Image.Image) -> Image.Image:
    """Quita el cerco oscuro que deja el resplandor azul del fondo alrededor de la figura."""
    a = np.array(im)
    for _ in range(3):
        fuera = ndimage.distance_transform_edt(a[..., 3] > 0) <= BORDE_RESPLANDOR
        oscuro = a[..., :3].max(axis=2) < 75
        a[fuera & oscuro, 3] = 0
    return hp.limpiar(Image.fromarray(a))


def figuras() -> None:
    out = os.path.join(ARTE, "guardianes")
    os.makedirs(out, exist_ok=True)
    for src, dst in FIGURAS.items():
        im = sin_resplandor(sin_fondo(os.path.join(ORIGEN, src)))
        im = im.crop(im.getbbox())
        k = ALTO_FIGURA / im.height
        im = im.resize((round(im.width * k), ALTO_FIGURA), Image.LANCZOS)
        im.save(os.path.join(out, dst), optimize=True)
        print(dst, im.size)


def recorte_cambio(base: np.ndarray, otra: np.ndarray) -> tuple:
    """Caja (x0, y0, x1, y1) de la zona que cambia entre dos fotogramas: la mancha mayor y las
    que se le acercan en tamaño (los dos ojos son dos manchas)."""
    d = np.abs(base[..., :3].astype(int) - otra[..., :3].astype(int)).max(axis=2) > UMBRAL_CAMBIO
    d = ndimage.binary_closing(d, iterations=4)
    lab, n = ndimage.label(d)
    if n == 0:
        raise SystemExit("Los dos fotogramas son iguales")
    tam = ndimage.sum(d, lab, range(1, n + 1))
    cajas = [c for c, t in zip(ndimage.find_objects(lab), tam) if t >= tam.max() * 0.25]
    x0, y0 = min(c[1].start for c in cajas), min(c[0].start for c in cajas)
    x1, y1 = max(c[1].stop for c in cajas), max(c[0].stop for c in cajas)
    m = MARGEN_RECORTE
    return max(x0 - m, 0), max(y0 - m, 0), min(x1 + m, LADO), min(y1 + m, LADO)


def retratos() -> dict:
    out = os.path.join(ARTE, "retratos")
    crops = {}
    for src, nombre in RETRATOS.items():
        base = sin_fondo(os.path.join(ORIGEN, src + ".png")).resize((LADO, LADO), Image.LANCZOS)
        base.save(os.path.join(out, nombre + ".png"), optimize=True)
        b = np.array(base)
        for fot in ("talk", "blink"):
            ruta = os.path.join(ORIGEN, "%s_%s.png" % (src, fot))
            if not os.path.exists(ruta):
                print(nombre, "sin fotograma", fot)
                continue
            otra = sin_fondo(ruta).resize((LADO, LADO), Image.LANCZOS)
            x0, y0, x1, y1 = recorte_cambio(b, np.array(otra))
            otra.crop((x0, y0, x1, y1)).save(os.path.join(out, "%s__%s.png" % (nombre, fot)), optimize=True)
            crops["%s__%s" % (nombre, fot)] = (x0, y0)
            print(nombre, fot, (x0, y0, x1, y1))
    return crops


def actualizar_atlas(crops: dict) -> None:
    texto = open(ATLAS, encoding="utf-8").read()
    todos = {m.group(1): (int(m.group(2)), int(m.group(3)))
             for m in re.finditer(r'"([a-z_]+__(?:talk|blink))": Vector2\((\d+), (\d+)\)', texto)}
    todos.update(crops)
    cuerpo = "\n".join('\t"%s": Vector2(%d, %d),' % (k, v[0], v[1]) for k, v in sorted(todos.items()))
    texto = re.sub(r"const CROPS := \{.*?\n\}", "const CROPS := {\n%s\n}" % cuerpo, texto, flags=re.S)
    with open(ATLAS, "w", encoding="utf-8", newline="\n") as f:
        f.write(texto)


def main() -> None:
    figuras()
    actualizar_atlas(retratos())


if __name__ == "__main__":
    main()
