"""Prepara un retrato hecho fuera (ilustración externa) para el juego.

Solo hace trabajo técnico, no dibuja: recorte cuadrado, escalado exacto a
512x512 (Lanczos) y PNG RGBA en assets/art/retratos/<nombre>.png. El HUD los
muestra en un marco cuadrado como en Batman (fondo oscuro, luz y marco los pone
el juego). Con --circulo se aplica además una máscara circular (iconos).

Uso:
    python herramientas/preparar_retrato.py ORIGEN NOMBRE [--cx 0.5] [--cy 0.42] [--zoom 1.0]

    NOMBRE: hal, hal_piloto, abin_sur, kilowog, torre, anillo... (ver scripts/reparto.gd),
            o una variante: NOMBRE__EXPRESION, NOMBRE[__EXPRESION]__talk / __blink.
    --cx/--cy: centro del recorte en fracciones de la imagen (la cara suele ir algo alta).
    --zoom:    >1 acerca (recorte más pequeño), <1 aleja.
    --circulo: máscara circular suavizada (solo para iconos como torre o anillo).
    --borde:   margen transparente del círculo en píxeles (por defecto 4).
"""
import argparse
import os
import sys

from PIL import Image, ImageDraw

SIZE = 512
SS = 4
NAMES = ["hal", "hal_piloto", "abin_sur", "kilowog", "torre", "anillo", "sinestro", "tomar_re", "salaak", "guardianes", "guardian_anciano", "arisia", "chp", "katma_tui", "gnort"]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "art", "retratos")


def circle_mask(size: int, margin: int) -> Image.Image:
    big = Image.new("L", (size * SS, size * SS), 0)
    m = margin * SS
    ImageDraw.Draw(big).ellipse((m, m, size * SS - 1 - m, size * SS - 1 - m), fill=255)
    return big.resize((size, size), Image.LANCZOS)


def prepare(src: str, cx: float, cy: float, zoom: float, margin: int, circle: bool = False) -> Image.Image:
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    side = min(w, h) / max(zoom, 0.05)
    x0 = min(max(cx * w - side / 2, 0), max(w - side, 0))
    y0 = min(max(cy * h - side / 2, 0), max(h - side, 0))
    crop = im.crop((round(x0), round(y0), round(x0 + side), round(y0 + side)))
    out = crop.resize((SIZE, SIZE), Image.LANCZOS)
    if not circle:
        return out
    alpha = Image.composite(out.getchannel("A"), Image.new("L", out.size, 0), circle_mask(SIZE, margin))
    out.putalpha(alpha)
    return out


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("origen")
    ap.add_argument("nombre")
    ap.add_argument("--cx", type=float, default=0.5)
    ap.add_argument("--cy", type=float, default=0.42)
    ap.add_argument("--zoom", type=float, default=1.0)
    ap.add_argument("--borde", type=int, default=4)
    ap.add_argument("--circulo", action="store_true")
    a = ap.parse_args()
    base = a.nombre.split("__")[0]
    if base not in NAMES:
        ap.error("retrato desconocido: %s (válidos: %s)" % (base, ", ".join(NAMES)))
    img = prepare(a.origen, a.cx, a.cy, a.zoom, a.borde, a.circulo)
    os.makedirs(OUT, exist_ok=True)
    dst = os.path.normpath(os.path.join(OUT, a.nombre + ".png"))
    img.save(dst, optimize=True)
    print("retrato listo:", dst, img.size)
    return 0


if __name__ == "__main__":
    sys.exit(main())
