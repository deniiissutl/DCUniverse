"""Prepara un retrato hecho fuera (ilustración externa) para el juego.

Solo hace trabajo técnico, no dibuja: recorte cuadrado, escalado exacto a
512x512 (Lanczos), máscara circular suavizada (supermuestreo 4x) y PNG RGBA en
assets/art/retratos/<nombre>.png. Los retratos de generar_retratos.py son
provisionales: este script los sustituye.

Uso:
    python herramientas/preparar_retrato.py ORIGEN NOMBRE [--cx 0.5] [--cy 0.42] [--zoom 1.0]

    NOMBRE: hal, hal_piloto, abin_sur, kilowog, torre o anillo (ver hud.gd PORTRAITS).
    --cx/--cy: centro del recorte en fracciones de la imagen (la cara suele ir algo alta).
    --zoom:    >1 acerca (recorte más pequeño), <1 aleja.
    --borde:   margen transparente del círculo en píxeles (por defecto 4).
"""
import argparse
import os
import sys

from PIL import Image, ImageDraw

SIZE = 512
SS = 4
NAMES = ["hal", "hal_piloto", "abin_sur", "kilowog", "torre", "anillo"]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "art", "retratos")


def circle_mask(size: int, margin: int) -> Image.Image:
    big = Image.new("L", (size * SS, size * SS), 0)
    m = margin * SS
    ImageDraw.Draw(big).ellipse((m, m, size * SS - 1 - m, size * SS - 1 - m), fill=255)
    return big.resize((size, size), Image.LANCZOS)


def prepare(src: str, cx: float, cy: float, zoom: float, margin: int) -> Image.Image:
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    side = min(w, h) / max(zoom, 0.05)
    x0 = min(max(cx * w - side / 2, 0), max(w - side, 0))
    y0 = min(max(cy * h - side / 2, 0), max(h - side, 0))
    crop = im.crop((round(x0), round(y0), round(x0 + side), round(y0 + side)))
    out = crop.resize((SIZE, SIZE), Image.LANCZOS)
    alpha = Image.composite(out.getchannel("A"), Image.new("L", out.size, 0), circle_mask(SIZE, margin))
    out.putalpha(alpha)
    return out


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("origen")
    ap.add_argument("nombre", choices=NAMES)
    ap.add_argument("--cx", type=float, default=0.5)
    ap.add_argument("--cy", type=float, default=0.42)
    ap.add_argument("--zoom", type=float, default=1.0)
    ap.add_argument("--borde", type=int, default=4)
    a = ap.parse_args()
    img = prepare(a.origen, a.cx, a.cy, a.zoom, a.borde)
    os.makedirs(OUT, exist_ok=True)
    dst = os.path.normpath(os.path.join(OUT, a.nombre + ".png"))
    img.save(dst, optimize=True)
    print("retrato listo:", dst, img.size)
    return 0


if __name__ == "__main__":
    sys.exit(main())
