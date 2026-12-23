"""Pared de los desaparecidos de Korugar (Capítulos 6 y 7): 108 retratos dibujados a mano, todos distintos.

Uso:  python herramientas/retratos_korugar.py
Salida: assets/art/vecinos/retratos.png (12 x 9 hojas de papel; las usa `ParedRetratos`)

Parte de las cabezas de `vecinos_piezas.py` (cara, pelo, oreja, tocado, torso), cambia proporciones y
rasgos y lo pasa a grafito, carboncillo o sanguina sobre papel. El número es el de la lista de traslados.
Los cuatro primeros de la segunda pared son los detenidos del furgón (`Convoy.PRESOS`).
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
VEC = os.path.join(AQUI, "..", "assets", "art", "vecinos")
COLS, FILAS = 12, 9
W, H = 80, 108          # hoja de papel, al doble de como se ve
M = 3                   # se dibuja al triple y se reduce
POR_PARED = 54
EL_388 = 22             # sitio de la primera pared: centro, a la altura de los ojos
LETRA = os.path.join(AQUI, "..", "fonts", "Inter-Bold.otf")
PAPELES = [(222, 208, 180), (208, 196, 172), (230, 221, 200), (198, 182, 154), (214, 206, 192)]
TRAZOS = [(46, 42, 48), (30, 27, 30), (122, 44, 40)]     # grafito, carboncillo, sanguina
# pelo -> caras a las que les va (el 3 lleva barba)
CASA = {0: "m", 1: "hv", 2: "mv", 3: "vh", 4: "h", 5: "m"}


def pieza(n, _c={}):
    if n not in _c:
        _c[n] = Image.open(os.path.join(VEC, n + ".png")).convert("RGBA")
    return _c[n]


def tinte(im, k):
    a = np.asarray(im, np.float32) * np.array(list(k) + [1.0], np.float32)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def persona(cara, pelo, tocado, torso, canas):
    """Busto en gris: la piel clara, el pelo según las canas."""
    b = Image.new("RGBA", (340, 420))
    b.alpha_composite(pieza("torso_%d" % torso), (40, 205))
    cab = Image.new("RGBA", pieza("cara_h").size)
    cab.alpha_composite(tinte(pieza("cara_" + cara), (1.12, 1.12, 1.12)))
    if pelo is not None:
        cab.alpha_composite(tinte(pieza("pelo_%d" % pelo), (canas,) * 3))
    cab.alpha_composite(tinte(pieza("oreja_k"), (1.12, 1.12, 1.12)))
    if tocado is not None:
        cab.alpha_composite(pieza("tocado_%d" % tocado))
    b.alpha_composite(cab, (52, 40))
    return b


def proporciones(im, r):
    """Cada cual con lo suyo: cara ancha o estrecha, frente alta, mandíbula corta o larga, cabeza echada."""
    w, h = im.size
    sx, frente, menton, cae = r.uniform(0.86, 1.13), r.uniform(-9, 9), r.uniform(-11, 13), r.uniform(-0.07, 0.09)
    pts, src = [], []
    for y in range(0, h + 1, 20):
        for x in range(0, w + 1, 20):
            dy = frente * np.exp(-((y - 95) / 40.0) ** 2) - menton * np.exp(-((y - 205) / 34.0) ** 2)
            k = np.clip((260 - y) / 120.0, 0, 1)
            cx = 165 + (x - 165) / (1 + (sx - 1) * k) - cae * (240 - y) * k
            src.append((cx, y + dy))
            pts.append((x, y))
    n = w // 20 + 1
    malla = []
    for j in range(h // 20):
        for i in range(w // 20):
            a = j * n + i
            q = [src[a], src[a + n], src[a + n + 1], src[a + 1]]
            malla.append(((pts[a][0], pts[a][1], pts[a][0] + 20, pts[a][1] + 20), [float(c) for p in q for c in p]))
    return im.transform(im.size, Image.MESH, malla, Image.BICUBIC)


def ruido(r, w, h, paso):
    a = r.random((h // paso + 2, w // paso + 2)).astype(np.float32)
    im = Image.fromarray((a * 255).astype(np.uint8)).resize((w + paso * 2, h + paso * 2), Image.BICUBIC)
    return np.asarray(im, np.float32)[:h, :w] / 255.0


def retrato(i, ficha, num):
    r = np.random.default_rng(4100 + i)
    cara, pelo, tocado, torso, canas = ficha
    im = proporciones(persona(cara, pelo, tocado, torso, canas), r)
    if r.random() < 0.5:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    w, h = W * M, H * M
    papel = np.array(PAPELES[r.integers(len(PAPELES))], np.float32)
    # encuadre: cabeza y hombros
    e = r.uniform(0.86, 0.98)
    cx = 165 if im is not None else 0
    vista = im.crop((int(cx - 120 / e), int(172 - 122 / e), int(cx + 120 / e), int(172 + 142 / e))).resize((w, int(264 / 240 * w)), Image.LANCZOS)
    capa = Image.new("RGBA", (w, h))
    capa.alpha_composite(vista, (0, 10))
    a = np.asarray(capa, np.float32) / 255.0
    alfa = a[..., 3]
    luz = a[..., :3] @ np.array([0.3, 0.59, 0.11], np.float32)
    # el dibujo se desvanece por abajo, como un apunte
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    borde = 1 - np.clip((yy - h * 0.66 + 14 * (ruido(r, w, h, 24) - 0.5)) / (h * 0.13), 0, 1)
    alfa = alfa * borde
    osc = np.clip(1.0 - luz, 0, 1) * alfa
    estilo = int(r.choice(3, p=[0.5, 0.28, 0.22]))
    ang = r.uniform(0.6, 0.95) * (1 if r.random() < 0.8 else -1)
    fase = xx * np.cos(ang) + yy * np.sin(ang) + 3.0 * ruido(r, w, h, 30)
    raya = 0.5 + 0.5 * np.sin(fase * 2 * np.pi / 9.0)
    grano = 0.75 + 0.5 * ruido(r, w, h, 2)
    linea = np.clip((osc - 0.66) / 0.2, 0, 1)
    medio = np.clip((osc - 0.12) / 0.5, 0, 1)
    fuerza = [0.75, 1.0, 0.85][estilo]
    d = np.clip(linea * 0.92 + medio * (0.34 + 0.5 * raya) * fuerza, 0, 1) * grano
    # contorno: la silueta se repasa
    sil = Image.fromarray((np.clip(alfa, 0, 1) * 255).astype(np.uint8))
    cont = np.asarray(sil.filter(ImageFilter.MaxFilter(5)), np.float32) / 255 - np.asarray(sil.filter(ImageFilter.MinFilter(3)), np.float32) / 255
    d = np.clip(np.maximum(d, cont * 0.85 * borde), 0, 0.95)[..., None]
    mancha = 0.93 + 0.12 * ruido(r, w, h, 60)[..., None]
    hoja = papel * mancha
    # la piel lleva un velo de sanguina
    velo = (alfa * np.clip((luz - 0.42) / 0.3, 0, 1))[..., None] * 0.2
    hoja = hoja * (1 - velo) + np.array([176, 78, 74], np.float32) * velo
    hoja = hoja * (1 - d) + np.array(TRAZOS[estilo], np.float32) * d
    out = Image.fromarray(np.clip(hoja, 0, 255).astype(np.uint8), "RGB")
    dr = ImageDraw.Draw(out)
    tin = tuple(int(c) for c in papel * 0.32)
    f = ImageFont.truetype(LETRA, 17 * M)
    tx = "%03d" % num
    dr.text(((w - dr.textlength(tx, f)) / 2, h - 23 * M), tx, font=f, fill=tin)
    # rasgos sueltos: gafas no hay en Korugar; sí arrugas de papel doblado
    if r.random() < 0.45:
        y = int(h * r.uniform(0.4, 0.6))
        dr.line([(0, y), (w, y + r.integers(-3, 4))], fill=tuple(int(c) for c in papel * 0.84), width=2)
        dr.line([(0, y + 3), (w, y + 3)], fill=tuple(int(c) for c in np.minimum(papel * 1.07, 255)), width=1)
    dr.rectangle([0, 0, w - 1, h - 1], outline=tuple(int(c) for c in papel * 0.72), width=M)
    return out.resize((W, H), Image.LANCZOS)


def fichas(r):
    """Todas las mezclas que casan, barajadas; ninguna se repite."""
    l = []
    for pelo, caras in CASA.items():
        for cara in caras:
            for torso in range(6):
                for tocado in (None, 0, 4):
                    if (tocado == 0 and cara == "h") or (tocado == 4 and cara == "m") or (pelo == 3 and tocado == 0) \
                            or (pelo == 0 and tocado is None):   # ese pelo va con pañuelo
                        continue
                    if tocado is not None and r.random() < 0.12:
                        continue
                    viejo = cara == "v" or pelo == 3
                    for canas in ((0.85,) if viejo else (0.3, 0.5)):
                        l.append((cara, pelo, tocado, torso, canas))
    r.shuffle(l)
    return l


def main():
    r = np.random.default_rng(388)
    l = fichas(r)
    fijos = {EL_388: ("h", 1, None, 4, 0.34)}
    for k, f in enumerate([("v", 3, None, 3, 0.86), ("m", 5, None, 5, 0.3), ("h", 1, None, 1, 0.3), ("m", 0, 0, 0, 0.3)]):
        fijos[POR_PARED + 11 + k * 9 + k] = f
    l = [f for f in l if f not in fijos.values()]
    n = COLS * FILAS
    assert len(l) >= n, len(l)
    nums = sorted(int(k) for k in r.choice([k for k in range(1, 413) if k != 388], n, replace=False))
    r.shuffle(nums)
    nums[EL_388] = 388
    hoja = Image.new("RGB", (COLS * W, FILAS * H))
    for i in range(n):
        hoja.paste(retrato(i, fijos.get(i, l[i]), nums[i]), (i % COLS * W, i // COLS * H))
    hoja.quantize(200, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(os.path.join(VEC, "retratos.png"), optimize=True)
    print(n, "retratos;", len(l), "mezclas posibles")


if __name__ == "__main__":
    main()
