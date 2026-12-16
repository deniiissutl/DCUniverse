"""Piezas del traje de Hal para `HalRig` a partir de dos imágenes de `herramientas/origen/`.

Uso:  python herramientas/hal_piezas.py
1) hal_piezas_hoja.png: hoja de SpriteCook con fondo transparente y siete piezas de
   izquierda a derecha (cabeza, torso, brazo, antebrazo, muslo, espinilla, bota). Da las
   antebrazo (guante y puño completos), las piernas y las botas, y sirve de relleno del
   torso. Su antebrazo es casi el doble de largo que el del esqueleto: se acorta en vertical
   por tramos (más la manga que el guante) para que el puño caiga en la mano sin aplastarlo.
2) hal_figura_gemini.png: la misma figura montada por Gemini sobre fondo negro (de pie, de
   perfil). Da la cabeza con el cuello alto del traje, el torso y el brazo (hombro a codo)
   con las proporciones de la referencia. El brazo tapa el costado del torso: ese hueco se
   rellena con el torso de SpriteCook alineado debajo (mismo diseño). Su puño no se usa:
   se superpone a la cadera y sale recortado.
Salida: assets/art/hal/<pieza>.png; upper_arm_l y forearm_l (brazo izquierdo, sin anillo) salen
de origen/hal_brazo_izq_c.png. Imprime las anclas de cada pieza de la figura: van en
`HalRig.PIEZAS` (si cambias contornos o recortes, cópialas de nuevo).
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

AQUI = os.path.dirname(os.path.abspath(__file__))
ORIGEN = os.path.join(AQUI, "origen")
SALIDA = os.path.join(AQUI, "..", "assets", "art", "hal")
NOMBRES = ["head", "torso", "upper_arm", "forearm", "thigh", "shin", "boot"]
DE_LA_HOJA = ["forearm", "thigh", "shin", "boot"]
# Antebrazo de la hoja: (y0, y1, escala vertical) por tramo, en píxeles del recorte.
TRAMOS_ANTEBRAZO = [(0, 40, 1.0), (40, 245, 0.42), (245, 375, 0.75), (375, None, 0.75)]
MARGEN = 6
# anclas del torso de la hoja (pecho C y pelvis P) para alinearlo bajo el de la figura
TORSO_HOJA = [(127, 36), (127, 459)]

# --- figura de Gemini (píxeles de hal_figura_gemini.png, 864x1152) ---
ANCLAS = {  # dos puntos del esqueleto por pieza (ver HalRig.PIEZAS)
    "torso": [(410, 267), (410, 564)],      # pecho → pelvis
    "head": [(410, 152), (410, 226)],       # cabeza (sobre el pecho) → un radio abajo
    "upper_arm": [(355, 295), (350, 442)],  # hombro → codo
}
CONTORNO_BRAZO = [(335, 255), (380, 258), (396, 285), (396, 315), (388, 335), (384, 360), (382, 400),
    (380, 430), (386, 460), (392, 482), (392, 515), (372, 530), (358, 555), (375, 575), (410, 590),
    (428, 615), (426, 645), (402, 664), (360, 664), (342, 640), (335, 600), (322, 560), (316, 520),
    (305, 490), (307, 440), (305, 380), (307, 320), (312, 285)]
CODO, R_CODO = (350, 442), 30
CUELLO_Y = 215        # por encima: cabeza; por debajo, solo la columna del cuello alto
CUELLO_X = (395, 505)  # (hasta y=262) que queda bajo el torso: sin esquinas que asomen
TORSO_Y = (206, 556)  # del cuello alto del traje al cinturón


def recortar_hoja(hoja: np.ndarray) -> dict:
    alfa = hoja[..., 3]
    lab, n = ndimage.label(alfa > 20)
    tam = ndimage.sum(np.ones_like(alfa), lab, range(1, n + 1))
    cajas = ndimage.find_objects(lab)
    grandes = sorted((i for i in range(n) if tam[i] > 2000), key=lambda i: cajas[i][1].start)
    if len(grandes) != len(NOMBRES):
        sys.exit("Se esperaban %d piezas en la hoja y hay %d" % (len(NOMBRES), len(grandes)))
    piezas = {}
    for nombre, i in zip(NOMBRES, grandes):
        sy, sx = cajas[i]
        y0, y1 = max(sy.start - MARGEN, 0), sy.stop + MARGEN
        x0, x1 = max(sx.start - MARGEN, 0), sx.stop + MARGEN
        sub = hoja[y0:y1, x0:x1].copy()
        otras = [j + 1 for j in grandes if j != i]
        sub[np.isin(lab[y0:y1, x0:x1], otras), 3] = 0
        piezas[nombre] = Image.fromarray(sub)
    return piezas


def acortar(img: Image.Image, tramos: list) -> Image.Image:
    trozos = []
    for y0, y1, k in tramos:
        y1 = img.height if y1 is None else y1
        t = img.crop((0, y0, img.width, y1))
        trozos.append(t.resize((img.width, max(1, round((y1 - y0) * k))), Image.LANCZOS))
    out = Image.new("RGBA", (img.width, sum(t.height for t in trozos)))
    y = 0
    for t in trozos:
        out.alpha_composite(t, (0, y))
        y += t.height
    return out


def pieza_principal(mask: np.ndarray, minimo: int = 200) -> np.ndarray:
    """Deja la mancha mayor y las que tengan al menos `minimo` píxeles (fuera motas sueltas)."""
    lab, n = ndimage.label(mask)
    if n <= 1:
        return mask
    tam = ndimage.sum(np.ones_like(mask), lab, range(1, n + 1))
    vale = [i + 1 for i in range(n) if tam[i] >= minimo or tam[i] == tam.max()]
    return np.isin(lab, vale)


def limpiar(img: Image.Image) -> Image.Image:
    """Quita motas sueltas y el cerco casi transparente y oscuro que deja el fondo."""
    a = np.array(img.convert("RGBA"))
    cerco = (a[..., 3] < 90) & (a[..., :3].max(axis=2) < 35)
    a[cerco, 3] = 0
    a[~pieza_principal(a[..., 3] > 0, minimo=10 ** 9), 3] = 0
    return Image.fromarray(a)


def quitar_fondo_negro(rgb: np.ndarray) -> np.ndarray:
    """Fondo negro conectado al borde → transparente, con borde suave y color desmezclado."""
    mx = rgb.max(axis=2)
    lab, _ = ndimage.label(mx <= 22)
    borde = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    fondo = np.isin(lab, list(borde))
    alfa = np.where(fondo, np.clip((mx - 2) / 20.0, 0, 1), 1.0)
    col = np.clip(rgb / np.maximum(alfa[..., None], 0.01), 0, 255)
    return np.dstack([col, alfa * 255]).astype(np.uint8)


# Brazo izquierdo completo dibujado aparte (1024x1024 sobre negro, sin anillo; el puño se ve
# por el lado del pulgar, como la mano izquierda desde este lado): hombro, codo y centro del
# puño en píxeles del original. hal_brazo_izq_a/b.png son otras vistas del mismo brazo.
BRAZO_IZQ = {"archivo": "hal_brazo_izq_c.png", "hombro": (468, 228), "codo": (512, 488),
             "puno": (580, 850), "r_codo": 60}
# el guante entre el puño de la manga y la muñeca se acorta para que el antebrazo tenga el
# mismo grosor en el codo que el brazo (cada pieza se escala por su largo en el esqueleto)
TRAMO_GUANTE_IZQ = (655, 790, 0.6)
ESCALA_BRAZO_IZQ = 0.5


def brazo_izquierdo() -> tuple:
    """Parte el brazo izquierdo en upper_arm_l y forearm_l (codo redondeado en las dos para
    que la unión no muestre corte al doblarse) y oscurece el trazo gris claro del contorno."""
    rgb = np.array(Image.open(os.path.join(ORIGEN, BRAZO_IZQ["archivo"])).convert("RGB")).astype(np.float32)
    a = quitar_fondo_negro(rgb).astype(np.float32)
    solido = a[..., 3] > 128
    cerca = ndimage.distance_transform_edt(solido) <= 8
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    gris = cerca & (a[..., :3].max(axis=2) < 80) & ~((g > r + 20) & (g > b))
    a[gris, :3] *= 0.4
    a = a.astype(np.uint8)
    h, w = solido.shape
    yy, xx = np.mgrid[0:h, 0:w]
    cx, cy = BRAZO_IZQ["codo"]
    disco = (xx - cx) ** 2 + (yy - cy) ** 2 <= BRAZO_IZQ["r_codo"] ** 2
    piezas, anclas = {}, {}
    for nombre, mask, (pa, pb) in (
        ("upper_arm_l", (yy < cy) | disco, (BRAZO_IZQ["hombro"], BRAZO_IZQ["codo"])),
        ("forearm_l", (yy >= cy) | disco, (BRAZO_IZQ["codo"], BRAZO_IZQ["puno"])),
    ):
        im = a.copy()
        im[~mask, 3] = 0
        img = Image.fromarray(im)
        x0, y0, x1, y1 = img.getbbox()
        x0, y0 = max(0, x0 - MARGEN), max(0, y0 - MARGEN)
        img = img.crop((x0, y0, min(w, x1 + MARGEN), min(h, y1 + MARGEN)))
        pa, pb = (pa[0] - x0, pa[1] - y0), (pb[0] - x0, pb[1] - y0)
        if nombre == "forearm_l":
            t0, t1, k = TRAMO_GUANTE_IZQ
            t0, t1 = t0 - y0, t1 - y0
            img = acortar(img, [(0, t0, 1.0), (t0, t1, k), (t1, None, 1.0)])
            pb = (pb[0], round(t0 + (t1 - t0) * k + (pb[1] - t1)))
        e = ESCALA_BRAZO_IZQ
        img = img.resize((round(img.width * e), round(img.height * e)), Image.LANCZOS)
        piezas[nombre] = img
        anclas[nombre] = [[round(pa[0] * e), round(pa[1] * e)], [round(pb[0] * e), round(pb[1] * e)]]
    return piezas, anclas


def piezas_figura(rgb: np.ndarray, torso_hoja: Image.Image) -> tuple:
    h, w = rgb.shape[:2]
    rgba = quitar_fondo_negro(rgb)
    yy, xx = np.mgrid[0:h, 0:w]
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).polygon(CONTORNO_BRAZO, fill=255)
    brazo = ndimage.binary_dilation(np.array(m) > 0, iterations=2)
    codo = (xx - CODO[0]) ** 2 + (yy - CODO[1]) ** 2 <= R_CODO ** 2
    fig = rgba[..., 3] > 0
    piel = (rgb[..., 0] > 110) & (rgb[..., 0] > rgb[..., 1] + 25) & (rgb[..., 0] > rgb[..., 2] + 40)
    piel = ndimage.binary_dilation(piel & (yy < 245), iterations=2)
    blanco = rgb.min(axis=2) > 150
    mascaras = {
        "head": fig & ((yy < CUELLO_Y) | ((yy < 262) & (xx > CUELLO_X[0]) & (xx < CUELLO_X[1]))) & ~brazo,
        "torso": fig & ~brazo & (yy >= TORSO_Y[0]) & (yy < TORSO_Y[1]) & ~piel & ~(blanco & (yy > 470)),
        "upper_arm": brazo & ((yy < CODO[1] + 6) | codo),
    }
    # restos: trazos finos sueltos (la línea de la mandíbula pegada al cuello del torso) y motas
    arriba = yy < TORSO_Y[0] + 30
    abierto = ndimage.binary_opening(mascaras["torso"], iterations=2)
    mascaras["torso"] = np.where(arriba, abierto, mascaras["torso"])
    for k in mascaras:
        mascaras[k] = pieza_principal(mascaras[k])
    # relleno del costado tapado por el brazo: torso de la hoja alineado (C y P) y algo oscurecido
    (pa, pb), (qa, qb) = TORSO_HOJA, ANCLAS["torso"]
    s = (qb[1] - qa[1]) / (pb[1] - pa[1])
    base = np.array(torso_hoja.transform((w, h), Image.AFFINE,
        (1 / s, 0, pa[0] - qa[0] / s, 0, 1 / s, pa[1] - qa[1] / s), resample=Image.BICUBIC))
    base[~(brazo & (yy >= TORSO_Y[0]) & (yy < TORSO_Y[1])), 3] = 0
    base[..., :3] = (base[..., :3] * 0.92).astype(np.uint8)
    piezas, anclas = {}, {}
    for nombre, mask in mascaras.items():
        a = rgba.copy()
        a[~mask, 3] = 0
        im = Image.fromarray(a)
        if nombre == "torso":
            im = Image.alpha_composite(Image.fromarray(base), im)
        bb = im.getchannel("A").getbbox()
        x0, y0 = bb[0] - 4, bb[1] - 4
        piezas[nombre] = im.crop((x0, y0, bb[2] + 4, bb[3] + 4))
        anclas[nombre] = [[p[0] - x0, p[1] - y0] for p in ANCLAS[nombre]]
    return piezas, anclas


def main() -> None:
    hoja = recortar_hoja(np.array(Image.open(os.path.join(ORIGEN, "hal_piezas_hoja.png")).convert("RGBA")))
    rgb = np.array(Image.open(os.path.join(ORIGEN, "hal_figura_gemini.png")).convert("RGB")).astype(np.float32)
    figura, anclas = piezas_figura(rgb, hoja["torso"])
    hoja["forearm"] = acortar(hoja["forearm"], TRAMOS_ANTEBRAZO)
    piezas = {n: hoja[n] for n in DE_LA_HOJA}
    izq, anclas_izq = brazo_izquierdo()
    piezas.update(izq)
    piezas.update(figura)
    os.makedirs(SALIDA, exist_ok=True)
    for nombre, img in piezas.items():
        img = limpiar(img)
        img.save(os.path.join(SALIDA, nombre + ".png"), optimize=True)
        print(nombre, img.size)
    print("anclas de la figura:", json.dumps(anclas))
    print("anclas del brazo izquierdo:", json.dumps(anclas_izq))


if __name__ == "__main__":
    main()
