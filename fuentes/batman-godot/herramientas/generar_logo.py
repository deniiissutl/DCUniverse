"""Genera assets/batman_logo.png (1024x512, fondo transparente) con Pillow.

La silueta es la del emblema vectorial de la versión HTML original
(batman_gotham_2012_dcu_nv.html, viewBox 0 0 100 60): alas desplegadas y orejas
puntiagudas, simétrica. Las curvas Bézier cúbicas se muestrean finamente y se
rasterizan a 8x con supermuestreo (antialias limpio al reducir).

El PNG es blanco puro con alfa: en Godot se tiñe con `modulate`/`self_modulate`
(dorado #C9A24B en la interfaz, acero #8FB3C4 o negro en el traje).

Uso:  python herramientas/generar_logo.py
"""
import os
import re

from PIL import Image, ImageDraw

PATH = ("M50 15 C53 15 55 8 56 5 C57 10 61 14 66 14 C75 14 85 6 98 8 C90 18 88 28 94 38 "
        "C82 34 74 38 69 45 C63 37 56 42 50 55 C44 42 37 37 31 45 C26 38 18 34 6 38 "
        "C12 28 10 18 2 8 C15 6 25 14 34 14 C39 14 43 10 44 5 C45 8 47 15 50 15 Z")
W, H = 1024, 512
SS = 8          # supermuestreo
STEPS = 96      # muestras por curva
MARGIN = 24
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "batman_logo.png")


def parse(d):
    toks = re.findall(r"[MCZ]|-?\d+(?:\.\d+)?", d)
    i, cur, pts = 0, None, []
    while i < len(toks):
        t = toks[i]
        if t == "M":
            cur = (float(toks[i + 1]), float(toks[i + 2]))
            pts.append(cur)
            i += 3
        elif t == "C":
            p1 = (float(toks[i + 1]), float(toks[i + 2]))
            p2 = (float(toks[i + 3]), float(toks[i + 4]))
            p3 = (float(toks[i + 5]), float(toks[i + 6]))
            for k in range(1, STEPS + 1):
                s = k / STEPS
                a, b, c, e = (1 - s) ** 3, 3 * (1 - s) ** 2 * s, 3 * (1 - s) * s * s, s ** 3
                pts.append((a * cur[0] + b * p1[0] + c * p2[0] + e * p3[0],
                            a * cur[1] + b * p1[1] + c * p2[1] + e * p3[1]))
            cur = p3
            i += 7
        else:
            i += 1
    return pts


def main():
    pts = parse(PATH)
    # simetría exacta: refleja la mitad izquierda (x <= 50) sobre el eje
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    minx, maxx, miny, maxy = min(xs), max(xs), min(ys), max(ys)
    sc = min((W - 2 * MARGIN) / (maxx - minx), (H - 2 * MARGIN) / (maxy - miny))
    ox = W / 2 - (minx + maxx) / 2 * sc
    oy = H / 2 - (miny + maxy) / 2 * sc
    big = Image.new("L", (W * SS, H * SS), 0)
    ImageDraw.Draw(big).polygon([((x * sc + ox) * SS, (y * sc + oy) * SS) for x, y in pts], fill=255)
    mask = big.resize((W, H), Image.LANCZOS)
    # simetrizar: mitad izquierda reflejada
    left = mask.crop((0, 0, W // 2, H))
    mask.paste(left.transpose(Image.FLIP_LEFT_RIGHT), (W // 2, 0))
    img = Image.new("RGBA", (W, H), (255, 255, 255, 0))
    img.putalpha(mask)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    img.save(OUT, optimize=True)
    print("ok", os.path.abspath(OUT), img.size)


if __name__ == "__main__":
    main()
