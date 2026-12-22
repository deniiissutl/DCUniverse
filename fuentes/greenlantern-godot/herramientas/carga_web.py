"""Imágenes de la pantalla de carga web (web/shell.html), sacadas de imágenes reales del repo.

No dibuja nada: recorta y pasa a monocromo. El fondo (carga/fondo_bateria.webp) va aparte. Salida en juegos/greenlantern/carga/:
  logo_dc.webp       <- Imagenes/Favicon/favicon_dc.png (blanco sobre transparente)
  titulo.webp        <- logotipo del póster, recortado (sin «The Animated Series»)

Uso, desde la raíz de UNIVERSE:  python fuentes/greenlantern-godot/herramientas/carga_web.py
"""
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

RAIZ = Path(__file__).resolve().parents[3]
SALIDA = RAIZ / "juegos/greenlantern/carga"
POSTER = RAIZ / "Imagenes/Posters/greenlantern_poster.jpg"
LOGO_DC = RAIZ / "Imagenes/Favicon/favicon_dc.png"


def logo_dc() -> Image.Image:
    a = np.asarray(Image.open(LOGO_DC).convert("RGBA")).astype(np.float32)
    # El azul del logo no tiene rojo: el canal rojo separa el blanco con su borde suavizado.
    blanco = np.clip((a[..., 0] - 40.0) / 215.0, 0.0, 1.0) * a[..., 3]
    out = np.full(a.shape, 255, np.uint8)
    out[..., 3] = blanco.astype(np.uint8)
    return Image.fromarray(out, "RGBA").resize((800, 800), Image.LANCZOS)


def titulo(poster: Image.Image) -> Image.Image:
    a = np.asarray(poster.crop((140, 1860, 1860, 3000)))
    hsv = cv2.cvtColor(a, cv2.COLOR_RGB2HSV)
    tono = hsv[..., 0].astype(int) * 2
    m = (hsv[..., 2] < 60) | ((tono > 128) & (tono < 190) & (hsv[..., 1] > 90))
    n, etiquetas, datos, _ = cv2.connectedComponentsWithStats(m.astype(np.uint8), connectivity=4)
    mayor = 1 + int(np.argmax(datos[1:, cv2.CC_STAT_AREA]))
    m = (etiquetas == mayor).astype(np.uint8) * 255
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((9, 9), np.uint8))
    m = cv2.erode(m, np.ones((3, 3), np.uint8))
    m = cv2.GaussianBlur(m, (0, 0), 1.6)
    im = Image.fromarray(np.dstack([a, m]), "RGBA")
    im = im.crop(im.getchannel("A").getbbox())
    im.thumbnail((1200, 1200), Image.LANCZOS)
    return im


def main() -> None:
    SALIDA.mkdir(parents=True, exist_ok=True)
    poster = Image.open(POSTER).convert("RGB")
    for nombre, im, calidad in (
        ("logo_dc", logo_dc(), 90),
        ("titulo", titulo(poster), 90),
    ):
        ruta = SALIDA / f"{nombre}.webp"
        im.save(ruta, quality=calidad, method=6)
        print(ruta.relative_to(RAIZ), im.size, ruta.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
