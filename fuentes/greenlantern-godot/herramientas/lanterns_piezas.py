"""Piezas PNG de los Green Lantern del reparto (`LanternRig`) a partir de Gemini.

Uso:  python herramientas/lanterns_piezas.py
Origen: herramientas/origen/<personaje>/ (prompts y notas en docs/PROMPTS_LANTERNS.md).
- Cabeza sobre el cuerpo de Hal (tomar_re, salaak): la figura (`<p>_figura.png`, 864x1152) se
  generó sobre la de Hal y del cuello abajo coincide con ella; solo se recorta la cabeza, con
  los cortes de `hal_piezas.piezas_figura`, y el resto del cuerpo usa las piezas de Hal.
- Cuerpo propio (kilowog, arisia, katma, chp, gnort): hoja de siete piezas sobre negro
  (`<p>_piezas_hoja.png`: cabeza, torso, brazo, antebrazo, muslo, espinilla, bota), con los
  miembros rectos y verticales. Las anclas se ponen con las mismas proporciones que tienen en
  las piezas de Hal. Cada miembro se estira a su hueso (Gemini no respeta las proporciones entre
  piezas de la hoja); la cabeza y la bota usan la escala del torso (píxeles por unidad), para
  que su tamaño frente al cuerpo sea el de la hoja.
  El brazo izquierdo (el de atrás) es el mismo brazo sin el anillo.
- Auras del perfil Bajo (`<pieza>__halo.png`): contorno de neón generado aquí a partir de la
  silueta de cada pieza (mismo margen y colores que las de Hal).
- Uniones de Arisia, Katma y Ch'p (`UNIONES`): ver las constantes de abajo; la cola de Ch'p
  usa OpenCV (`pip install opencv-python-headless`).
Salida: assets/art/<personaje>/<pieza>.png y <pieza>__halo.png, y scripts/piezas_lanterns.gd
(anclas y huesos; lo lee `LanternRig.setup`). No editar ese script a mano: se regenera.
Después: `python herramientas/validar_piezas.py` (pivotes, alfa y uniones) y, en Godot,
`guion=reparto solo=<personaje>` para verlo.
"""
import json
import os

import numpy as np
from PIL import Image, ImageOps
from scipy import ndimage

import hal_piezas as hp
import montaje_piezas as mp

ARTE = os.path.join(hp.AQUI, "..", "assets", "art")
SCRIPT = os.path.join(hp.AQUI, "..", "scripts", "piezas_lanterns.gd")
NOMBRES = ["head", "torso", "upper_arm", "forearm", "thigh", "shin", "boot"]
# Plantilla v3 de la hoja (desde Ch'p): los dos brazos enteros, cada uno en una sola pieza (el
# derecho con el anillo y el izquierdo, el de atrás, con el puño visto por el lado del pulgar),
# y la cola pegada al torso. El generador parte cada brazo por el codo y saca los huesos
# (muslo, espinilla, brazo y antebrazo) de las proporciones de la propia hoja.
HOJA_V3 = ["chp"]
# Capítulo 1: Hal con el mono de piloto y Abin Sur llevan el esqueleto de Hal tal cual (el mono se
# cambia por el traje pieza a pieza y sus poses están hechas con esos huesos): los largos no salen
# de la hoja; cada miembro se ajusta a lo ancho para conservar el grosor que tiene en ella.
HUESOS_HAL = {"upper_arm": 32.0, "forearm": 30.0, "thigh": 45.0, "shin": 44.0}
CON_HUESOS_HAL = ["hal_piloto", "abin_sur"]
# Hoja calcada del despiece de Hal (`hal_piezas_hoja.png`: mismas siete piezas, sitio y tamaño) y el
# brazo izquierdo aparte (`<p>_brazo_izq.png`): piernas, botas y antebrazo llevan las anclas de
# `HalRig.PIEZAS`. (Su primera hoja, con brazos enteros y cadera, queda en `_piezas_hoja_v3.png`.)
ANCLAS_CLASICAS = {"torso": [(115, 79), (115, 446)], "upper_arm": [(62, 55), (62, 232)], "forearm": [(57, 40), (88, 224)],
                   "thigh": [(72, 55), (72, 335)], "shin": [(57, 45), (57, 361)], "boot": [(68, 59), (68, 126)]}
# cabeza: centro y radio de la de Hal, a la escala de la hoja (1,24 veces su PNG)
CABEZA_CLASICA = {"hal_piloto": [(51, 105), (51, 197)], "abin_sur": [(42, 101), (42, 196)]}
# antebrazo acortado por tramos (como `hal_piezas.TRAMOS_ANTEBRAZO`): más la manga que la mano
TRAMOS_CLASICOS = {"hal_piloto": [(0, 40, 1.0), (40, 290, 0.42), (290, 345, 0.75), (345, None, 0.88)],
                   "abin_sur": hp.TRAMOS_ANTEBRAZO}
SIN_ANILLO = ["abin_sur"]  # además, el antebrazo sin el anillo (`forearm__sin.png`)
NOMBRES_V3 = ["head", "torso", "arm", "arm_l", "thigh", "shin", "boot"]
CODO_T = 0.45           # fracción del largo hombro-puño donde está el codo de un brazo entero
CABEZA_ADELANTE = {"chp": 2.5, "hal_piloto": 6.5, "abin_sur": 6.0}  # unidades que la cabeza se adelanta respecto al cuello del torso
CABEZA_ALTO = 300       # px de la cabeza dibujada aparte (la de la hoja de Ch'p mide unos 290)
NECK_ENTRA_PROPIO = {"hal_piloto": 9.5, "abin_sur": 11.0}  # el mentón asoma sobre el cuello
NECK_ENTRA = 14.0       # unidades que el cuello de una cabeza sin collar entra bajo el del torso
CABEZA_SOBRE_HAL = ["tomar_re", "salaak"]
# huesos propios (unidades) cuando los del dibujo vectorial no casan con la figura ilustrada:
# Kilowog vectorial tenía piernas y antebrazos muy cortos para su torso, y sus piezas salían
# estrechadas. Medidos en `kilowog_figura.png` respecto al torso (muslo 0,8, espinilla 0,75,
# brazo 0,6, antebrazo 0,78 y radio de cabeza 0,23 del torso), con algo más de alto total que
# antes. `LanternRig.setup` los aplica cuando el personaje usa piezas.
# ajustes del esqueleto que salen del montaje a mano (hombros, caderas, orden de dibujo)
MONTAJE: dict = {}
HUESOS = {"kilowog": {"torso_len": 58.0, "head_r": 13.4, "neck_len": -5.5, "thigh": 46.0,
                      "shin": 43.5, "upper_arm": 35.0, "fore_arm": 45.0}}
# personaje -> (torso_len, head_r) del esqueleto en `LanternRig.setup` (fijan la escala del
# torso y el tamaño de la cabeza de su hoja; si cambian allí, cambiarlos aquí)
CUERPO_PROPIO = {"kilowog": (HUESOS["kilowog"]["torso_len"], HUESOS["kilowog"]["head_r"]), "arisia": (54.0, 13.6), "katma": (55.0, 13.8),
                 "chp": (58.0, 23.0), "gnort": (58.0, 21.0),
                 "hal_piloto": (58.0, 14.5), "abin_sur": (58.0, 15.0)}
# Complexión de las figuras de referencia (`<p>_figura.png`): Ch'p y G'nort son achaparrados, de
# cabeza grande, cuerpo ancho y miembros gruesos, y las piezas de la hoja salían delgadas y
# con la cabeza pequeña (cabeza = 17 y 15 unidades; en la figura son 23 y 21). `torso` =
# (fracción que crece la barriga hacia delante, desde qué fracción del alto empieza); el
# resto, el factor de grosor de cada miembro.
ENSANCHAR = {
    "gnort": {"torso": (0.24, 0.35), "thigh": 1.3, "shin": 1.25, "upper_arm": 1.2, "forearm": 1.15},
    # Ch'p de perfil se ve más delgado que su figura de 3/4: piernas y brazos algo más gruesos
    "chp": {"torso": (0.10, 0.05), "thigh": 1.3, "shin": 1.25, "upper_arm": 1.15, "forearm": 1.12,
            "upper_arm_l": 1.15, "forearm_l": 1.12},
}
# columnas (x de la hoja) donde separar dos piezas que Gemini dibujó tocándose
CORTES = {"chp": [271]}
# torsos que Gemini dibujó con el muñón del cuello cortado en plano (asoma delante de la
# cabeza) y el hueco del hombro en negro liso (queda a la vista al mover el brazo): se
# borra el cuello, para que se vea el de la cabeza bajo el cuello del uniforme, y se rellena
# el hueco con el sombreado de alrededor
TORSO_SIN_CUELLO = ["kilowog"]
# Uniones pulidas (0.3.17): Gemini dibuja en estas hojas el negro del traje casi igual que el
# fondo, el muñón del cuello asomando sobre el cuello del uniforme y la pierna del maillot
# como una cara de corte elíptica. Para ellos:
# - el negro interior de cada pieza queda opaco (antes se volvía en parte transparente y
#   dejaba ver el fondo por las costuras y el borde: bordes sucios);
# - la cabeza se encaja por el cuello del uniforme (su centro y su altura), no por la
#   parte más baja de la pieza (en Arisia, las puntas del pelo);
# - los extremos de arriba de brazo, antebrazo y espinilla se funden con la pieza de debajo
#   (sin la tapa redonda dura en hombro, codo y rodilla).
UNIONES = ["arisia", "katma", "chp", "gnort", "hal_piloto", "abin_sur"]
# torso con el muñón del cuello cortado en plano (piel o granate sobre el cuello del traje)
# y la cara de corte de la pierna del maillot: se quita el muñón y la cara se pinta como la
# malla negra de la pierna, fundida por abajo con el muslo
SIN_MUNON = ["arisia", "katma", "gnort"]
CADERA = ["arisia", "katma", "hal_piloto", "abin_sur"]
# fracción de arriba de la bota que se quita (la bola del tobillo que Gemini dibuja sobre la
# caña: la espinilla ya trae esa parte) y nuca recta, sin la base ancha del cuello asomando
BOTA_SIN_BOLA = {"hal_piloto": 0.205, "abin_sur": 0.17}
NUCA_RECTA = {"abin_sur": 0.70, "hal_piloto": 0.76}
NECK_LEN = 8.0          # HalRig: unidades entre el pecho y la cabeza (neck_len + head_r)
CABEZA_BAJO_CUELLO = 1.5  # unidades que el cuello de la cabeza entra bajo el del torso
BRAZO_IZQ_CODO = 0.07    # radio (fracción del largo del brazo) del disco que redondea el codo
BRAZO_IZQ_ESCALA = 0.5   # el archivo es de 1024 px: las piezas se guardan a la mitad
SOLIDO_DESDE = 3        # píxeles desde el exterior a partir de los que el negro es opaco
NEGRO_FONDO = 6         # canal máximo (mediana) de un hueco que es fondo y no traje negro
# cabeza encajada también en altura en el cuello del torso; Ch'p, sin cuello, la conserva
# (más baja, el brazo le taparía el hocico al golpear) y solo se centra
CABEZA_EN_ALTURA = ["arisia", "katma", "chp", "gnort", "hal_piloto", "abin_sur"]
# brazo con el reparto de largo de la hoja: Gemini dibuja el antebrazo (con el guante) casi
# el doble de largo que el brazo; estirados a los huesos de Hal (32 y 30), el antebrazo
# quedaba con la mitad de grosor que el brazo en el codo (escalón y brazo deformado al
# extenderlo). Se reparte el largo total de Hal en la proporción de la hoja.
BRAZO_HOJA = ["arisia", "katma", "chp", "gnort"]
BRAZO_TOTAL = 62.0      # HalRig: upper_arm + fore_arm
COLA = ["chp"]          # cola en la misma pieza que el torso, con fondo entre las dos
COLA_CIERRE = 12        # píxeles: hasta qué ancho se cierra el hueco entre cola y espalda
FUNDIR = {"upper_arm": 0.55, "forearm": 0.8, "shin": 0.8}  # fracción de la tapa que se funde
CADERA_DESDE = 0.72     # fracción del alto del torso desde la que se busca la cara de corte
CADERA_OSCURO = 64      # canal máximo por debajo del cual un píxel es la cara de corte
CADERA_FUNDIDO = 9.0    # píxeles: el borde de abajo de la cadera se funde con el muslo
MALLA_PERCENTILES = (12, 80)  # sombra y luz de la malla, tomadas del brillo del muslo
ASTILLA = 5            # píxeles: grosor bajo el que una punta del collar se quita
CUELLO_ALTO = 0.3       # fracción superior del torso donde se busca el muñón
HUECO_MIN = 5000        # píxeles: mancha negra lisa a partir de la cual es un hueco
COLLAR_DESDE = 0.5      # fracción del alto de la cabeza desde la que se busca el collar
HOMBRO_LUZ = np.array([70, 73, 80], np.float32)
HOMBRO_SOMBRA = np.array([22, 23, 27], np.float32)
MIN_PIEZA = 1500        # píxeles: manchas menores (motas, brillo suelto del anillo) se descartan
HALO_MARGEN = 28        # igual que HalRig.HALO_MARGEN
HALO_COLOR = np.array([35, 225, 135], np.float32)
HALO_NUCLEO = np.array([205, 253, 230], np.float32)

# Proporciones de las anclas en las piezas de Hal (fracción del alto visible de la pieza)
P_CABEZA = (0.42, 0.39)      # centro de la cabeza y radio
P_TORSO = (0.17, 0.96)       # pecho y pelvis
P_BRAZO = (0.19, 0.86)       # hombro y codo
P_ANTEBRAZO = 0.13           # codo (la mano es el centro del puño)
P_MUSLO = (0.14, 0.93)       # cadera y rodilla
P_ESPINILLA = (0.14, 1.12)   # rodilla y pie (el pie cae bajo la pieza: lo tapa la bota)
BOTA_ALTO = 10.0             # unidades: el ancla de arriba de la bota (HalRig.piezas_colocadas)


def componentes(rgba: np.ndarray, cortes: list, nombres: list = NOMBRES) -> list:
    """Las siete piezas de la hoja (máscaras), de izquierda a derecha. Las manchas sueltas de
    una pieza (la cola, un mechón) se unen a la pieza más cercana; `cortes` separa piezas que
    se tocan por esas columnas."""
    solido = rgba[..., 3] > 20
    unir = ndimage.binary_dilation(solido, iterations=2)
    for x in cortes:
        unir[:, x - 4:x + 4] = False
    lab, n = ndimage.label(unir)
    # los píxeles del corte van a la pieza de su lado
    for x in cortes:
        for xi, xo in ((range(x - 4, x), x - 5), (range(x, x + 4), x + 4)):
            for c in xi:
                lab[:, c] = lab[:, xo]
    tam = ndimage.sum(solido, lab, range(1, n + 1))
    grupos = [lab == i + 1 for i in range(n) if tam[i] >= MIN_PIEZA]
    while len(grupos) > len(nombres):
        k = min(range(len(grupos)), key=lambda i: grupos[i].sum())
        g = grupos.pop(k)
        dist = ndimage.distance_transform_edt(~g)
        j = min(range(len(grupos)), key=lambda i: dist[grupos[i]].min())
        grupos[j] = grupos[j] | g
    if len(grupos) != len(nombres):
        raise SystemExit("Se esperaban %d piezas en la hoja y hay %d" % (len(nombres), len(grupos)))
    grupos.sort(key=lambda g: np.nonzero(g.any(axis=0))[0][0])
    return [g & solido for g in grupos]


def recortar(rgba: np.ndarray, mask: np.ndarray) -> Image.Image:
    a = rgba.copy()
    a[~mask, 3] = 0
    im = Image.fromarray(a)
    x0, y0, x1, y1 = im.getbbox()
    m = hp.MARGEN
    return im.crop((x0 - m, y0 - m, x1 + m, y1 + m))


def alfa(im: Image.Image) -> np.ndarray:
    return np.array(im)[..., 3] > 40


def caja_y(mask: np.ndarray) -> tuple:
    ys = np.nonzero(mask.any(axis=1))[0]
    return int(ys[0]), int(ys[-1])


def cx_fila(mask: np.ndarray, y: float, banda: int = 4) -> float:
    y = int(round(y))
    trozo = mask[max(0, y - banda):y + banda + 1]
    xs = np.nonzero(trozo)[1]
    if xs.size == 0:  # fuera de la pieza (ancla bajo el borde): la fila más cercana con píxeles
        filas = np.nonzero(mask.any(axis=1))[0]
        return cx_fila(mask, filas[np.argmin(np.abs(filas - y))], banda)
    return float(xs.mean())


def centroide(mask: np.ndarray) -> tuple:
    ys, xs = np.nonzero(mask)
    return float(xs.mean()), float(ys.mean())


def traje(im: Image.Image) -> np.ndarray:
    """Píxeles del uniforme (sin piel, pelaje ni pelo): para centrar el torso sin la cola."""
    a = np.array(im).astype(np.int32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    piel = (r > g + 18) & (r > b + 18)
    return alfa(im) & ~piel


def anclas_hoja(piezas: dict, torso_len: float, head_r: float) -> dict:
    """Anclas de cada pieza (píxeles del PNG)."""
    an = {}
    m = traje(piezas["torso"])
    t0, t1 = caja_y(m)
    h = t1 - t0
    pc, pp = t0 + P_TORSO[0] * h, t0 + P_TORSO[1] * h
    # en vertical (como en Hal): con la x de cada fila, un torso encorvado (los trapecios de
    # Kilowog) saldría girado
    tx = (cx_fila(m, pc, 10) + cx_fila(m, pp, 10)) * 0.5
    an["torso"] = [(tx, pc), (tx, pp)]
    s = (pp - pc) / torso_len  # píxeles por unidad de esta hoja
    m = alfa(piezas["head"])
    y0, y1 = caja_y(m)
    h = y1 - y0
    r = head_r * s
    cy = y0 + r * P_CABEZA[0] / P_CABEZA[1]
    cuello = m.copy()
    cuello[:int(y1 - 0.12 * h)] = False
    cx = centroide(cuello)[0]
    an["head"] = [(cx, cy), (cx, cy + r)]
    for nombre, (fa, fb) in (("upper_arm", P_BRAZO), ("thigh", P_MUSLO), ("shin", P_ESPINILLA)):
        m = alfa(piezas[nombre])
        y0, y1 = caja_y(m)
        h = y1 - y0
        ya, yb = y0 + fa * h, y0 + fb * h
        an[nombre] = [(cx_fila(m, ya), ya), (cx_fila(m, yb), yb)]
    m = alfa(piezas["forearm"])
    y0, y1 = caja_y(m)
    h = y1 - y0
    ya = y0 + P_ANTEBRAZO * h
    puno = m.copy()
    puno[:int(y1 - 0.22 * h)] = False
    an["forearm"] = [(cx_fila(m, ya), ya), centroide(puno)]
    m = alfa(piezas["boot"])
    y0, y1 = caja_y(m)
    tobillo = m.copy()
    tobillo[int(y0 + 0.3 * (y1 - y0)):] = False
    bx = centroide(tobillo)[0]
    an["boot"] = [(bx, y1 - BOTA_ALTO * s), (bx, float(y1))]
    return an


def sin_anillo(im: Image.Image) -> Image.Image:
    """Mismo antebrazo con el anillo apagado: el verde brillante toma el color de alrededor."""
    a = np.array(im).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    anillo = (g > 120) & (g > r + 50) & (g > b + 20) & (a[..., 3] > 0)
    y1 = caja_y(alfa(im))[1]
    anillo[:int(y1 * 0.6)] = False  # solo en la mano
    anillo = ndimage.binary_dilation(anillo, iterations=3) & (a[..., 3] > 0)
    if anillo.any():
        borde = ndimage.binary_dilation(anillo, iterations=4) & ~anillo & (a[..., 3] > 200)
        a[anillo, :3] = np.median(a[borde, :3], axis=0) if borde.any() else 200.0
    return Image.fromarray(a.astype(np.uint8))


def piel(a: np.ndarray) -> np.ndarray:
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    return (a[..., 3] > 0) & (r > g + 20) & (r > b + 15) & (r > 70)


def hombro(a: np.ndarray, hueco: np.ndarray) -> None:
    """Pinta `hueco` como un hombro de traje redondeado: degradado radial de gris carbón con
    la luz arriba delante, como el resto del uniforme."""
    ys, xs = np.nonzero(hueco)
    cy, cx = ys.mean(), xs.mean()
    r = max(np.sqrt(hueco.sum() / np.pi), 1.0)
    yy, xx = np.mgrid[:a.shape[0], :a.shape[1]]
    d = np.clip(np.hypot((yy - (cy - r * 0.3)) / r, (xx - (cx + r * 0.2)) / r), 0.0, 1.4) / 1.4
    col = HOMBRO_LUZ[None, None] * (1 - d[..., None]) + HOMBRO_SOMBRA[None, None] * d[..., None]
    suave = ndimage.gaussian_filter(hueco.astype(np.float32), 2.0)[..., None]
    a[..., :3] = a[..., :3] * (1 - suave) + col * suave


def cabeza_sin_collar(im: Image.Image) -> Image.Image:
    """Quita a la cabeza la banda gris del cuello del traje que Gemini dibujó bajo la nuca y
    la papada: con el cuello del torso borrado, la nuca acaba en piel y entra bajo el cuello
    del torso. La banda es lo que no es piel por debajo de la piel de cada columna (y a la
    izquierda de la de cada fila, en la nuca)."""
    a = np.array(im).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    vis = a[..., 3] > 0
    carne = vis & (r > g + 10) & (r > b + 5) & (r > 55)
    carne = ndimage.binary_opening(carne, iterations=1)
    y0, y1 = caja_y(vis)
    desde = int(y0 + (y1 - y0) * COLLAR_DESDE)
    quitar = np.zeros_like(vis)
    filas = np.arange(a.shape[0])[:, None]
    hay = carne.any(axis=0)
    fondo = np.where(hay, a.shape[0] - 1 - np.argmax(carne[::-1], axis=0), -1)
    quitar |= (filas > fondo[None, :]) & hay[None, :]
    cols = np.arange(a.shape[1])[None, :]
    hay = carne.any(axis=1)
    izq = np.where(hay, np.argmax(carne, axis=1), a.shape[1])
    quitar |= (cols < izq[:, None]) & hay[:, None]
    quitar &= vis & ~carne
    quitar[:desde] = False
    a[quitar, 3] = 0
    # astillas finas que quedan del collar en el borde de la nuca
    resto = a[..., 3] > 0
    fino = resto & ~ndimage.binary_opening(resto, iterations=3)
    fino[:desde] = False
    a[fino, 3] = 0
    lab, n = ndimage.label(a[..., 3] > 0)
    if n > 1:
        mayor = 1 + int(np.argmax(ndimage.sum(a[..., 3] > 0, lab, range(1, n + 1))))
        a[(lab != mayor) & (lab > 0), 3] = 0
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def torso_sin_cuello(im: Image.Image) -> Image.Image:
    a = np.array(im).astype(np.float32)
    alto = int(a.shape[0] * CUELLO_ALTO)
    cuello = piel(a)
    cuello[alto:] = False
    lab, n = ndimage.label(cuello)
    if n:
        cuello = lab == 1 + int(np.argmax(ndimage.sum(cuello, lab, range(1, n + 1))))
        # el muñón y la cara oscura del corte, que es marrón (el traje es gris o verde)
        cerca = ndimage.binary_dilation(cuello, iterations=16)
        marron = a[..., 0] > a[..., 1] + 6
        quitar = (cuello | (cerca & marron)) & (a[..., 3] > 0)
        quitar = ndimage.binary_dilation(quitar, iterations=2) & cerca
        quitar[alto:] = False
        a[quitar, 3] = 0
        # restos sueltos del contorno del corte, separados del torso
        lab, n = ndimage.label(a[..., 3] > 0)
        if n > 1:
            mayor = 1 + int(np.argmax(ndimage.sum(a[..., 3] > 0, lab, range(1, n + 1))))
            a[(lab != mayor) & (lab > 0), 3] = 0
        # puntas finas que deja el corte en el borde del cuello (se ven como una espina)
        vis = a[..., 3] > 0
        fino = vis & ~ndimage.binary_opening(vis, iterations=ASTILLA)
        fino[alto:] = False
        a[fino, 3] = 0
    negro = (a[..., 3] > 200) & (a[..., :3].max(axis=2) < 26)
    lab, n = ndimage.label(negro)
    if n:
        tam = ndimage.sum(negro, lab, range(1, n + 1))
        if tam.max() >= HUECO_MIN:
            hombro(a, lab == 1 + int(np.argmax(tam)))
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def negro_opaco(rgba: np.ndarray, rgb: np.ndarray) -> None:
    """El negro del traje que queda dentro de la silueta de una pieza (costuras, paneles,
    hueco del hombro) vuelve a ser opaco: `quitar_fondo_negro` lo toma por fondo cuando toca
    el borde por un hueco del contorno."""
    mx = rgb.max(axis=2)
    dentro = ndimage.binary_fill_holes(ndimage.binary_closing(mx > 22, iterations=3))
    # un hueco de fondo de verdad (el que queda entre la cola de Ch'p y su espalda) es negro
    # puro; el negro del traje no baja de ~10
    lab, n = ndimage.label(dentro & (mx <= 22))
    for i in range(1, n + 1):
        m = lab == i
        if np.median(mx[m]) < NEGRO_FONDO:
            dentro &= ~m
    # negro del traje abierto al borde (la rodilla de Katma): dentro de la silueta cerrada y
    # más claro que el fondo; el cierre no crece por los bordes convexos, así que el
    # antialias del contorno sigue siendo suave
    dentro |= ndimage.binary_closing(mx > 22, iterations=10) & (mx >= 2 * NEGRO_FONDO)
    rgba[dentro, :3] = rgb[dentro].astype(np.uint8)
    rgba[dentro, 3] = 255


def solidificar(im: Image.Image) -> Image.Image:
    """El negro semitransparente que queda dentro de una pieza, a más de `SOLIDO_DESDE`
    píxeles de su exterior (la rodilla de Katma, que toca el borde y el relleno de huecos no
    alcanza), pasa a opaco; el contorno conserva su antialias y el brillo verde del anillo, su
    transparencia."""
    a = np.array(im)
    al = a[..., 3]
    rgb = a[..., :3].astype(np.int32)
    hondo = ndimage.distance_transform_edt(al > 0) > SOLIDO_DESDE
    oscuro = (rgb.max(axis=2) < 70) & ~(rgb[..., 1] > rgb[..., 0] + 20)
    a[hondo & oscuro & (al < 255), 3] = 255
    return Image.fromarray(a)


def mayor(mask: np.ndarray) -> np.ndarray:
    lab, n = ndimage.label(mask)
    if n == 0:
        return mask
    return lab == 1 + int(np.argmax(ndimage.sum(mask, lab, range(1, n + 1))))


def torso_sin_munon(im: Image.Image) -> Image.Image:
    """Quita el muñón del cuello (piel o granate, cortado en plano) que asoma sobre el cuello
    del uniforme: la cabeza, que va debajo del torso, pone su propio cuello."""
    a = np.array(im).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    vis = a[..., 3] > 0
    y0, y1 = caja_y(vis)
    alto = int(y0 + 0.16 * (y1 - y0))
    munon = vis & (r > g + 12) & (r > 40)
    munon[alto:] = False
    if not munon.any():
        return im
    munon = mayor(munon)
    verde = g > r + 10
    quitar = ndimage.binary_dilation(munon, iterations=3) & vis & ~verde
    quitar[alto:] = False
    a[quitar, 3] = 0
    a[~mayor(a[..., 3] > 0), 3] = 0
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def malla(muslo: Image.Image) -> tuple:
    """Colores de sombra y luz de la malla negra, sacados del muslo (mismo negro brillante)."""
    a = np.array(muslo).astype(np.float32)
    px = a[a[..., 3] > 200][:, :3]
    lum = px.mean(axis=1)
    lo, hi = np.percentile(lum, MALLA_PERCENTILES)
    return px[np.abs(lum - lo) < 4].mean(axis=0), px[np.abs(lum - hi) < 4].mean(axis=0)


def cadera(im: Image.Image, muslo: Image.Image) -> Image.Image:
    """La cara de corte de la pierna del maillot (elipse oscura bajo la línea de la pierna)
    se pinta como la malla negra del muslo, con la luz arriba delante, y su borde de abajo
    se funde con el muslo que va debajo: sin el escalón en la cadera y el glúteo."""
    from PIL import ImageDraw
    from scipy.spatial import ConvexHull
    a = np.array(im).astype(np.float32)
    al = a[..., 3]
    vis = al > 128
    y0, y1 = caja_y(vis)
    desde = int(y0 + CADERA_DESDE * (y1 - y0))
    ys, xs = np.nonzero(vis[desde:])
    pts = np.c_[xs, ys + desde]
    casco_img = Image.new("L", im.size, 0)
    ImageDraw.Draw(casco_img).polygon([tuple(map(float, p)) for p in pts[ConvexHull(pts).vertices]], fill=1)
    casco = np.array(casco_img, bool)
    casco[:desde] = False
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    oscuro = (a[..., :3].max(axis=2) < CADERA_OSCURO) & (g - np.maximum(r, b) < 20)
    cara = casco & ((al < 128) | oscuro)
    cara = ndimage.binary_opening(cara, iterations=2)
    if not cara.any():
        return im
    cara = ndimage.binary_closing(mayor(cara), iterations=3) & casco
    cy, cx = [float(v.mean()) for v in np.nonzero(cara)]
    rad = max(np.sqrt(cara.sum() / np.pi), 1.0)
    yy, xx = np.mgrid[:a.shape[0], :a.shape[1]]
    d = np.clip(np.hypot((yy - (cy - rad * 0.45)) / rad, (xx - (cx + rad * 0.35)) / rad), 0.0, 1.5) / 1.5
    sombra, luz = malla(muslo)
    col = luz[None, None] * (1 - d[..., None]) + sombra[None, None] * d[..., None]
    suave = ndimage.gaussian_filter(cara.astype(np.float32), 1.2)[..., None]
    a[..., :3] = a[..., :3] * (1 - suave) + col * suave
    a[cara, 3] = 255
    # borde de abajo fundido (el de arriba es la línea de la pierna del maillot)
    dist = ndimage.distance_transform_edt(a[..., 3] > 128)
    abajo = cara & (yy > cy)
    a[abajo, 3] *= np.clip(dist[abajo] / CADERA_FUNDIDO, 0.0, 1.0)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def bota_sin_bola(im: Image.Image, k: float) -> Image.Image:
    a = np.array(im)
    y0, y1 = caja_y(a[..., 3] > 40)
    a[:int(y0 + k * (y1 - y0)), :, 3] = 0
    return Image.fromarray(a)


def nuca_recta(im: Image.Image, k: float) -> Image.Image:
    """Por debajo de la fracción `k` del alto, el cuello no se abre hacia la espalda."""
    a = np.array(im)
    vis = a[..., 3] > 128
    y0, y1 = caja_y(vis)
    y = int(y0 + k * (y1 - y0))
    x = int(np.nonzero(vis[y])[0].min())
    a[y:, :x, 3] = 0
    a[y:, x:x + 2, 3] //= 2
    return Image.fromarray(a)


def cuello_uniforme(im: Image.Image, desde: float) -> tuple:
    """(x media, y de arriba) del verde del cuello del uniforme bajo `desde` (fracción del
    alto de la pieza)."""
    a = np.array(im).astype(np.int32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    vis = a[..., 3] > 128
    y0, y1 = caja_y(vis)
    verde = vis & (g > r + 25) & (g > b + 10)
    verde[:int(y0 + desde * (y1 - y0))] = False
    ys, xs = np.nonzero(mayor(verde))
    return float(xs.mean()), float(ys.min())


def encajar_cabeza(piezas: dict, an: dict, torso_len: float, head_r: float, en_altura: bool,
                   sin_collar: bool = False, personaje: str = "") -> None:
    """Ancla la cabeza de modo que el cuello de su uniforme quede justo dentro del cuello del
    torso, con el esqueleto en reposo: centrado y, con `en_altura`, un poco por debajo de su
    borde (sin él se queda la altura de `anclas_hoja`)."""
    (tx, pc), (_, pp) = an["torso"]
    s = (pp - pc) / torso_len
    m = mayor(traje(piezas["torso"]))  # sin motas de la cola de Ch'p
    ty0, ty1 = caja_y(m)
    arriba = m.copy()
    arriba[int(ty0 + 0.04 * (ty1 - ty0)):] = False
    kx = float(np.nonzero(arriba)[1].mean())
    ky = float(ty0) + CABEZA_BAJO_CUELLO * s
    if sin_collar:
        # cabeza con solo el cuello de pelo: se centra por el cuello y entra `NECK_ENTRA` bajo el
        # borde del torso (el torso se dibuja encima)
        m = alfa(piezas["head"])
        y0, y1 = caja_y(m)
        cuello = m.copy()
        cuello[:int(y1 - 0.12 * (y1 - y0))] = False
        hx, hy = centroide(cuello)[0], y1 - NECK_ENTRA_PROPIO.get(personaje, NECK_ENTRA) * s
    else:
        hx, hy = cuello_uniforme(piezas["head"], 0.6)
    cx = hx + (tx - kx) - CABEZA_ADELANTE.get(personaje, 0.0) * s
    cy = hy + (pc - (NECK_LEN + head_r) * s - ky) if en_altura else an["head"][0][1]
    an["head"] = [(cx, cy), (cx, cy + head_r * s)]


def fundir_tapa(im: Image.Image, y_ancla: float, k: float) -> Image.Image:
    """Funde la tapa redonda de arriba de un miembro (la que queda por encima de su
    articulación) con la pieza que va debajo: alfa de 0 a 1 en la fracción `k` de la tapa."""
    a = np.array(im).astype(np.float32)
    y0 = caja_y(a[..., 3] > 40)[0]
    alto = max((y_ancla - y0) * k, 1.0)
    t = np.clip((np.arange(a.shape[0]) - y0) / alto, 0.0, 1.0)
    a[..., 3] *= (t * t * (3 - 2 * t))[:, None]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def cola_cerrada(im: Image.Image) -> Image.Image:
    """Cierra el hueco de fondo entre la cola y la espalda (Ch'p): se rellena con el pelaje de
    la cola más cercano, como si su base siguiera por detrás del torso, y la costura entre el
    relleno y el resto se repasa con el inpainting de OpenCV (Telea) para que no quede escalón
    de color. Quedan opacos el hueco y su cerco semitransparente oscuro."""
    import cv2
    a = np.array(im)
    al = a[..., 3]
    solido = al > 200
    hueco = ndimage.binary_fill_holes(ndimage.binary_closing(solido, iterations=COLA_CIERRE)) & ~solido
    hueco = ndimage.binary_opening(hueco, iterations=1)
    if hueco.sum() < 50:
        return im
    r, g, b = [a[..., i].astype(np.int32) for i in range(3)]
    pelo = solido & (r > g + 12) & (r > b + 12)
    # pelaje de dentro de la cola (sin su contorno oscuro, que dejaría rayas)
    nucleo = ndimage.binary_erosion(pelo, iterations=5) & ((r + g + b) / 3 > 60)
    _, (iy, ix) = ndimage.distance_transform_edt(~nucleo, return_indices=True)
    relleno = a[iy, ix, :3].astype(np.float32)
    relleno = np.dstack([ndimage.gaussian_filter(relleno[..., i], 3.0) for i in range(3)])
    # en sombra junto a la espalda, que lo tapa
    traje = solido & ~pelo
    cerca = np.clip(ndimage.distance_transform_edt(~traje) / COLA_CIERRE, 0.0, 1.0)
    relleno *= (0.5 + 0.5 * cerca)[..., None]
    a[hueco, :3] = np.clip(relleno[hueco], 0, 255).astype(np.uint8)
    a[hueco, 3] = 255
    # rendijas semitransparentes que quedan dentro de la silueta (cola contra la espalda)
    dentro = ndimage.binary_fill_holes(ndimage.binary_closing(a[..., 3] > 200, iterations=3))
    rendija = dentro & (a[..., 3] < 255)
    a[rendija, 3] = 255
    costura = ndimage.binary_dilation(hueco, iterations=2) & ~ndimage.binary_erosion(hueco, iterations=2) & (a[..., 3] > 0)
    costura |= ndimage.binary_dilation(rendija, iterations=1) & dentro
    bgr = cv2.cvtColor(np.ascontiguousarray(a[..., :3]), cv2.COLOR_RGB2BGR)
    bgr = cv2.inpaint(bgr, costura.astype(np.uint8) * 255, 3, cv2.INPAINT_TELEA)
    a[costura, :3] = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)[costura]
    return Image.fromarray(a)


def barriga(im: Image.Image, extra: float, desde: float) -> Image.Image:
    """Ensancha el cuerpo del torso hacia delante (la espalda, la cola y el cuello no se
    mueven): a partir de `desde` (fracción del alto) crece hasta `extra` del ancho del
    cuerpo en el vientre y vuelve a su ancho en la pelvis, con un perfil suave. El lienzo
    crece por la derecha; las anclas (en vertical por el eje del cuerpo) no cambian."""
    import cv2
    a = np.array(im)
    m = mayor(traje(im))
    y0, y1 = caja_y(m)
    h, w = m.shape
    xl = np.array([np.nonzero(m[y])[0].min() if m[y].any() else -1 for y in range(h)], np.float32)
    xr = np.array([np.nonzero(m[y])[0].max() if m[y].any() else -1 for y in range(h)], np.float32)
    ok = xl >= 0
    xl = ndimage.median_filter(np.where(ok, xl, np.nanmedian(xl[ok])), 15)
    ancho = float((xr - xl)[ok].max())
    t = np.clip((np.arange(h) - (y0 + desde * (y1 - y0))) / max((1.0 - desde) * (y1 - y0), 1.0), 0.0, 1.0)
    f = 1.0 + extra * np.sin(np.pi * t) ** 2 * (1.0 - 0.25 * t)
    f = ndimage.gaussian_filter1d(f, 6)
    pad = int(extra * ancho) + 8
    xx = np.tile(np.arange(w + pad, dtype=np.float32), (h, 1))
    src = np.where(xx < xl[:, None], xx, xl[:, None] + (xx - xl[:, None]) / f[:, None])
    yy = np.tile(np.arange(h, dtype=np.float32)[:, None], (1, w + pad))
    prem = a.astype(np.float32)
    prem[..., :3] *= prem[..., 3:] / 255.0
    prem = np.pad(prem, ((0, 0), (0, pad), (0, 0)))
    out = cv2.remap(prem, src.astype(np.float32), yy, cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
    al = np.clip(out[..., 3:], 0, 255)
    out[..., :3] = out[..., :3] * 255.0 / np.maximum(al, 1.0)
    out[..., 3:] = al
    return sangrar(Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)))


def sangrar(im: Image.Image) -> Image.Image:
    """El color de los píxeles casi transparentes del borde se toma del píxel firme más
    cercano: tras estirar o girar una pieza quedan oscuros y se ve un cerco negro al dibujarla."""
    a = np.array(im)
    firme = a[..., 3] > 200
    _, (iy, ix) = ndimage.distance_transform_edt(~firme, return_indices=True)
    dudoso = ~firme
    a[dudoso, :3] = a[iy[dudoso], ix[dudoso], :3]
    return Image.fromarray(a)


def engrosar(im: Image.Image, an: list, k: float) -> tuple:
    """Estira una pieza a lo ancho (el eje de la pieza es vertical: queda más gruesa)."""
    im2 = im.convert("RGBa").resize((round(im.width * k), im.height), Image.LANCZOS).convert("RGBA")
    return sangrar(im2), [(x * k, y) for x, y in an]


def partir_brazo(pieza: Image.Image, sufijo: str, t: float = CODO_T, e: float = 1.0, codo_ancho: bool = False) -> tuple:
    """Parte un brazo entero (una pieza RGBA de la hoja, de hombro redondo arriba a puño
    blanco abajo) en `upper_arm<sufijo>` y `forearm<sufijo>` por el codo, a la fracción `t` del
    largo hombro-puño, con el codo redondeado en las dos y el corte horizontal por el codo.
    Devuelve (piezas, anclas); las anclas (hombro, codo, puño) van en píxeles de cada pieza."""
    a = np.array(pieza)
    solido = a[..., 3] > 128
    ys, xs = np.nonzero(solido)
    y0, y1 = int(ys.min()), int(ys.max())
    largo = y1 - y0
    arriba = solido.copy()
    arriba[:y0 + int(0.03 * largo)] = False
    arriba[y0 + int(0.09 * largo):] = False
    hombro = (float(np.nonzero(arriba)[1].mean()), y0 + 0.06 * largo)
    blanco = solido & (a[..., :3].min(axis=2) > 150)
    if blanco.sum() < 0.01 * solido.sum():
        blanco = solido & piel(a.astype(np.int32))  # mano desnuda (Hal con el mono de piloto)
    blanco[:y1 - int(0.25 * largo)] = False
    py, px = np.nonzero(blanco)
    puno = (float(px.mean()), float(py.mean()))
    cy = hombro[1] + (puno[1] - hombro[1]) * t
    fila = solido[int(round(cy)) - 2:int(round(cy)) + 3].any(axis=0)
    codo = (float(np.nonzero(fila)[0].mean()), cy)
    h, w = solido.shape
    yy, xx = np.mgrid[0:h, 0:w]
    lado = yy - codo[1]  # corte horizontal: el brazo de la hoja va inclinado y torcido
    # `codo_ancho`: el disco del codo ocupa todo el ancho de la manga (sin esquinas al doblar)
    radio = fila.sum() * 0.5 if codo_ancho else BRAZO_IZQ_CODO * largo
    disco = (xx - codo[0]) ** 2 + (yy - codo[1]) ** 2 <= radio ** 2
    piezas, anclas = {}, {}
    for nombre, mask, (pa, pb) in (("upper_arm" + sufijo, (lado < 0) | disco, (hombro, codo)),
                                   ("forearm" + sufijo, (lado >= 0) | disco, (codo, puno))):
        im = a.copy()
        im[~mask, 3] = 0
        img = Image.fromarray(im)
        bx0, by0, bx1, by1 = img.getbbox()
        bx0, by0 = max(0, bx0 - hp.MARGEN), max(0, by0 - hp.MARGEN)
        img = ImageOps.expand(img.crop((bx0, by0, min(w, bx1 + hp.MARGEN), min(h, by1 + hp.MARGEN))), hp.MARGEN)
        pa, pb = (pa[0] - bx0 + hp.MARGEN, pa[1] - by0 + hp.MARGEN), (pb[0] - bx0 + hp.MARGEN, pb[1] - by0 + hp.MARGEN)
        if e != 1.0:
            img = sangrar(img.convert("RGBa").resize((round(img.width * e), round(img.height * e)), Image.LANCZOS).convert("RGBA"))
        piezas[nombre] = img
        anclas[nombre] = [(pa[0] * e, pa[1] * e), (pb[0] * e, pb[1] * e)]
    piezas["forearm" + sufijo] = fundir_tapa(piezas["forearm" + sufijo], anclas["forearm" + sufijo][0][1], 0.8)
    return piezas, anclas


def cabeza_propia(personaje: str) -> Image.Image:
    """Cabeza dibujada aparte (`origen/<p>/<p>_cabeza.png`, sobre negro), que sustituye a la de
    la hoja: sin fondo, el negro del cuello del traje opaco, recortada y a `CABEZA_ALTO` px."""
    ruta = os.path.join(hp.ORIGEN, personaje, personaje + "_cabeza.png")
    if not os.path.exists(ruta):
        return None
    rgb = np.array(Image.open(ruta).convert("RGB")).astype(np.float32)
    a = hp.quitar_fondo_negro(rgb)
    negro_opaco(a, rgb)
    m = mayor(a[..., 3] > 20)
    a[~ndimage.binary_dilation(m, iterations=3), 3] = 0
    im = hp.limpiar(recortar(a, a[..., 3] > 0))
    k = CABEZA_ALTO / im.height
    im = sangrar(im.convert("RGBa").resize((round(im.width * k), CABEZA_ALTO), Image.LANCZOS).convert("RGBA"))
    return ImageOps.expand(im, hp.MARGEN)


def huesos_de_hoja(an: dict, torso_len: float) -> dict:
    """Largos de hueso (unidades) con las proporciones de la propia hoja: la distancia entre las
    dos anclas de cada miembro, respecto a la del torso (que mide `torso_len`)."""
    def largo(n):
        return float(np.hypot(*np.subtract(an[n][1], an[n][0])))
    k = torso_len / largo("torso")
    return {"thigh": round(largo("thigh") * k, 1), "shin": round(largo("shin") * k, 1),
            "upper_arm": round(largo("upper_arm") * k, 1), "fore_arm": round(largo("forearm") * k, 1)}


def brazo_izquierdo(personaje: str, upper: float, fore: float) -> tuple:
    """Brazo izquierdo dibujado aparte (`<p>_brazo_izq.png`, 1024x1024 sobre negro, sin anillo,
    visto como se ve la mano izquierda desde el lado derecho del personaje: el puño de la mano
    de atrás no es el de la derecha girado). Lo parte en `upper_arm_l` y `forearm_l` por el
    codo, que cae donde le toca por el reparto de huesos (`upper`/`fore`), con el codo
    redondeado en las dos. Devuelve (piezas, anclas) o None si no hay archivo."""
    ruta = os.path.join(hp.ORIGEN, personaje, personaje + "_brazo_izq.png")
    if not os.path.exists(ruta):
        return None
    rgb = np.array(Image.open(ruta).convert("RGB")).astype(np.float32)
    a = hp.quitar_fondo_negro(rgb)
    negro_opaco(a, rgb)
    solido = a[..., 3] > 128
    ys, xs = np.nonzero(solido)
    y0, y1 = int(ys.min()), int(ys.max())
    largo = y1 - y0
    arriba = solido.copy()
    arriba[:y0 + int(0.03 * largo)] = False
    arriba[y0 + int(0.09 * largo):] = False
    hombro = (float(np.nonzero(arriba)[1].mean()), y0 + 0.06 * largo)
    blanco = solido & (rgb.min(axis=2) > 150)
    blanco[:y1 - int(0.2 * largo)] = False
    py, px = np.nonzero(blanco)
    puno = (float(px.mean()), float(py.mean()))
    t = upper / (upper + fore)
    codo = (hombro[0] + (puno[0] - hombro[0]) * t, hombro[1] + (puno[1] - hombro[1]) * t)
    h, w = solido.shape
    yy, xx = np.mgrid[0:h, 0:w]
    # el corte pasa por el codo en perpendicular al brazo (el brazo no es vertical)
    d = np.array(puno) - np.array(hombro)
    d /= np.linalg.norm(d)
    lado = (xx - codo[0]) * d[0] + (yy - codo[1]) * d[1]
    disco = (xx - codo[0]) ** 2 + (yy - codo[1]) ** 2 <= (BRAZO_IZQ_CODO * largo) ** 2
    piezas, anclas = {}, {}
    for nombre, mask, (pa, pb) in (("upper_arm_l", (lado < 0) | disco, (hombro, codo)),
                                   ("forearm_l", (lado >= 0) | disco, (codo, puno))):
        im = a.copy()
        im[~mask, 3] = 0
        img = Image.fromarray(im)
        bx0, by0, bx1, by1 = img.getbbox()
        bx0, by0 = max(0, bx0 - hp.MARGEN), max(0, by0 - hp.MARGEN)
        img = ImageOps.expand(img.crop((bx0, by0, min(w, bx1 + hp.MARGEN), min(h, by1 + hp.MARGEN))), hp.MARGEN)
        pa, pb = (pa[0] - bx0 + hp.MARGEN, pa[1] - by0 + hp.MARGEN), (pb[0] - bx0 + hp.MARGEN, pb[1] - by0 + hp.MARGEN)
        e = BRAZO_IZQ_ESCALA
        piezas[nombre] = sangrar(img.convert("RGBa").resize((round(img.width * e), round(img.height * e)), Image.LANCZOS).convert("RGBA"))
        anclas[nombre] = [(pa[0] * e, pa[1] * e), (pb[0] * e, pb[1] * e)]
    piezas["forearm_l"] = fundir_tapa(piezas["forearm_l"], anclas["forearm_l"][0][1], 0.8)
    return piezas, anclas


def halo(im: Image.Image) -> Image.Image:
    """Aura de neón: línea brillante en el borde de la silueta y resplandor a los dos lados."""
    g = HALO_MARGEN
    m = np.pad(np.array(im)[..., 3] > 128, g)
    if not m.any():
        return Image.new("RGBA", m.shape[::-1])
    fuera = ndimage.distance_transform_edt(~m)
    dentro = ndimage.distance_transform_edt(m)
    d = np.where(m, dentro, fuera)
    a = np.exp(-(d / 9.0) ** 2) * 0.62
    nucleo = np.clip(1.0 - d / 2.5, 0.0, 1.0)
    a = np.maximum(a, nucleo)
    col = HALO_COLOR[None, None] * (1 - nucleo[..., None]) + HALO_NUCLEO[None, None] * nucleo[..., None]
    return Image.fromarray(np.dstack([col, a * 255]).astype(np.uint8))


def guardar(personaje: str, piezas: dict) -> None:
    out = os.path.join(ARTE, personaje)
    os.makedirs(out, exist_ok=True)
    for nombre, img in piezas.items():
        img.save(os.path.join(out, nombre + ".png"), optimize=True)
        halo(img).save(os.path.join(out, nombre + "__halo.png"), optimize=True)


def cuello_sin_trazo(im: Image.Image) -> Image.Image:
    """Quita el trazo negro del corte del cuello de piel del torso: funde su borde de arriba con
    el cuello de la cabeza, que va debajo."""
    a = np.array(im)
    p = (a[..., 3] > 128) & piel(a.astype(np.int32))
    p[int(0.25 * a.shape[0]):] = False
    p = mayor(p)
    for x in np.nonzero(p.any(axis=0))[0]:
        y = int(np.nonzero(p[:, x])[0].min())
        a[:y + 3, x, 3] = 0
        a[y + 3:y + 11, x, 3] = (a[y + 3:y + 11, x, 3] * np.linspace(0.1, 1.0, 8)).astype(np.uint8)
    return Image.fromarray(a)


def cuerpo_clasico(personaje: str, torso_len: float, head_r: float) -> dict:
    """Personaje con la hoja calcada de la de Hal (ver `ANCLAS_CLASICAS`)."""
    rgb = np.array(Image.open(os.path.join(hp.ORIGEN, personaje, personaje + "_piezas_hoja.png"))
                   .convert("RGB")).astype(np.float32)
    rgba = hp.quitar_fondo_negro(rgb)
    negro_opaco(rgba, rgb)
    piezas = {n: solidificar(hp.limpiar(recortar(rgba, m))) for n, m in zip(NOMBRES, componentes(rgba, []))}
    an = anclas_hoja(piezas, torso_len, head_r)
    an.update({n: list(a) for n, a in ANCLAS_CLASICAS.items()})
    piezas["forearm"] = sangrar(hp.acortar(piezas["forearm"], TRAMOS_CLASICOS[personaje]))
    if personaje == "hal_piloto":
        piezas["torso"] = cuello_sin_trazo(piezas["torso"])
    rgb = np.array(Image.open(os.path.join(hp.ORIGEN, personaje, personaje + "_brazo_izq.png"))
                   .convert("RGB")).astype(np.float32)
    brazo = hp.quitar_fondo_negro(rgb)
    negro_opaco(brazo, rgb)
    brazo = solidificar(hp.limpiar(recortar(brazo, brazo[..., 3] > 20)))
    izq, an_izq = partir_brazo(brazo, "_l", 32.0 / 62.0, codo_ancho=True)
    piezas.update(izq)
    an.update(an_izq)
    an["head"] = list(CABEZA_CLASICA[personaje])
    for nombre, k in FUNDIR.items():
        piezas[nombre] = fundir_tapa(piezas[nombre], an[nombre][0][1], k)
    montaje = mp.aplicar(personaje, piezas, an, sangrar)
    if montaje:
        HUESOS.setdefault(personaje, {}).update(montaje["huesos"])
        MONTAJE[personaje] = montaje["rig"]
    guardar(personaje, piezas)
    if personaje in SIN_ANILLO:
        sin_anillo(piezas["forearm"]).save(os.path.join(ARTE, personaje, "forearm__sin.png"), optimize=True)
    return an


def cuerpo_propio(personaje: str, torso_len: float, head_r: float) -> dict:
    rgb = np.array(Image.open(os.path.join(hp.ORIGEN, personaje, personaje + "_piezas_hoja.png"))
                   .convert("RGB")).astype(np.float32)
    rgba = hp.quitar_fondo_negro(rgb)
    if personaje in UNIONES:
        negro_opaco(rgba, rgb)
    v3 = personaje in HOJA_V3
    nombres = NOMBRES_V3 if v3 else NOMBRES
    piezas = {n: hp.limpiar(recortar(rgba, m)) for n, m in zip(nombres, componentes(rgba, CORTES.get(personaje, []), nombres))}
    propia = cabeza_propia(personaje)
    if propia is not None:
        piezas["head"] = propia
    if personaje in UNIONES:
        piezas = {n: solidificar(im) for n, im in piezas.items()}
    an_brazos = {}
    if v3:
        for n, suf in (("arm", ""), ("arm_l", "_l")):
            t = CODO_T
            if personaje in CON_HUESOS_HAL:
                t = HUESOS_HAL["upper_arm"] / (HUESOS_HAL["upper_arm"] + HUESOS_HAL["forearm"])
            sp, sa = partir_brazo(piezas.pop(n), suf, t, codo_ancho=personaje in CON_HUESOS_HAL)
            piezas.update(sp)
            an_brazos.update(sa)
    an = anclas_hoja(piezas, torso_len, head_r)
    an.update(an_brazos)
    if personaje in TORSO_SIN_CUELLO:
        piezas["torso"] = torso_sin_cuello(piezas["torso"])
        piezas["head"] = cabeza_sin_collar(piezas["head"])
    if personaje in SIN_MUNON:
        piezas["torso"] = torso_sin_munon(piezas["torso"])
    if personaje in CADERA:
        piezas["torso"] = cadera(piezas["torso"], piezas["thigh"])
    if personaje in BOTA_SIN_BOLA:
        piezas["boot"] = bota_sin_bola(piezas["boot"], BOTA_SIN_BOLA[personaje])
    if personaje in NUCA_RECTA:
        piezas["head"] = nuca_recta(piezas["head"], NUCA_RECTA[personaje])
    if personaje in COLA:
        piezas["torso"] = cola_cerrada(piezas["torso"])
    if personaje in CON_HUESOS_HAL:
        s = (an["torso"][1][1] - an["torso"][0][1]) / torso_len
        for nombre in ("upper_arm", "forearm", "upper_arm_l", "forearm_l", "thigh", "shin"):
            largo = float(np.hypot(*np.subtract(an[nombre][1], an[nombre][0])))
            k = largo / HUESOS_HAL[nombre.removesuffix("_l")] / s
            print("  %s %s: ancho x%.2f" % (personaje, nombre, k))
            piezas[nombre], an[nombre] = engrosar(piezas[nombre], an[nombre], k)
    elif v3:
        HUESOS[personaje] = huesos_de_hoja(an, torso_len)
    elif personaje in BRAZO_HOJA:
        largo = {n: float(np.hypot(*np.subtract(an[n][1], an[n][0]))) for n in ("upper_arm", "forearm")}
        k = BRAZO_TOTAL / (largo["upper_arm"] + largo["forearm"])
        HUESOS[personaje] = {"upper_arm": round(largo["upper_arm"] * k, 1), "fore_arm": round(largo["forearm"] * k, 1)}
    if personaje in UNIONES:
        encajar_cabeza(piezas, an, torso_len, head_r, personaje in CABEZA_EN_ALTURA, v3, personaje)
        for nombre, k in FUNDIR.items():
            if v3 and nombre == "forearm":
                continue  # `partir_brazo` ya funde la tapa del antebrazo
            piezas[nombre] = fundir_tapa(piezas[nombre], an[nombre][0][1], k)
    for nombre, k in ENSANCHAR.get(personaje, {}).items():
        if nombre == "torso":
            piezas["torso"] = barriga(piezas["torso"], *k)
        else:
            piezas[nombre], an[nombre] = engrosar(piezas[nombre], an[nombre], k)
    izq = None if v3 else brazo_izquierdo(personaje, HUESOS.get(personaje, {}).get("upper_arm", 32.0),
                                          HUESOS.get(personaje, {}).get("fore_arm", 30.0))
    if v3:
        pass  # los brazos izquierdo y derecho salen de la hoja
    elif izq:
        piezas.update(izq[0])
        an.update(izq[1])
    else:
        piezas["upper_arm_l"] = piezas["upper_arm"]
        piezas["forearm_l"] = sin_anillo(piezas["forearm"])
        an["upper_arm_l"], an["forearm_l"] = an["upper_arm"], an["forearm"]
    # montaje a mano en el editor (`montaje_piezas.py`): manda sobre las anclas y los huesos
    montaje = mp.aplicar(personaje, piezas, an, sangrar)
    if montaje:
        HUESOS.setdefault(personaje, {}).update(montaje["huesos"])
        MONTAJE[personaje] = montaje["rig"]
    guardar(personaje, piezas)
    if personaje in SIN_ANILLO:
        sin_anillo(piezas["forearm"]).save(os.path.join(ARTE, personaje, "forearm__sin.png"), optimize=True)
    return an


def cabeza_sobre_hal(personaje: str, hoja_hal: dict) -> dict:
    rgb = np.array(Image.open(os.path.join(hp.ORIGEN, personaje, personaje + "_figura.png"))
                   .convert("RGB")).astype(np.float32)
    figura, anclas = hp.piezas_figura(rgb, hoja_hal["torso"])
    guardar(personaje, {"head": hp.limpiar(figura["head"])})
    return {"head": [tuple(p) for p in anclas["head"]]}


def v2(p: tuple) -> str:
    return "Vector2(%d, %d)" % (round(p[0]), round(p[1]))


def escribir(anclas: dict) -> None:
    lineas = [
        "class_name PiezasLanterns",
        "extends RefCounted",
        "## GENERADO por herramientas/lanterns_piezas.py: no editar a mano.",
        "## Piezas PNG de cada Green Lantern en assets/art/<look>/: dos anclas por pieza (en",
        "## píxeles del PNG) que caen sobre dos puntos del esqueleto, como `HalRig.PIEZAS`.",
        "## Lo que no está aquí sale de las piezas de Hal.",
        "",
        "const ANCLAS := {",
    ]
    for p, an in anclas.items():
        lineas.append('\t"%s": {' % p)
        for n, (a, b) in an.items():
            lineas.append('\t\t"%s": [%s, %s],' % (n, v2(a), v2(b)))
        lineas.append("\t},")
    lineas.append("}")
    lineas += ["", "## Huesos propios del esqueleto (unidades) para los looks con piezas que los necesitan.",
               "const HUESOS := {"]
    for p, h in HUESOS.items():
        lineas.append('\t"%s": {%s},' % (p, ", ".join('"%s": %.1f' % kv for kv in h.items())))
    lineas.append("}")
    lineas += ["", "## Ajustes del esqueleto sacados del montaje a mano (`herramientas/montaje_piezas.py`):",
               "## hombro y cadera (unidades; x hacia delante, y hacia abajo), desfase del lado de atrás",
               "## si la cabeza y la pierna de delante van encima del torso y el orden de las piezas de",
               "## cada miembro.", "const MONTAJE := {"]
    for p, r in MONTAJE.items():
        def vec(k):
            return "Vector2(%s, %s)" % tuple(r[k])

        def lista(k):
            return "[%s]" % ", ".join('"%s"' % n for n in r[k])
        lineas.append('\t"%s": {"hombro_off": %s, "hombro_atras": %s, "cadera_off": %s, "cadera_atras": %s, '
                      '"cabeza_encima": %s, "pierna_encima": %s, "orden_pierna": %s, "orden_brazo": %s, '
                      '"orden_brazo_l": %s},' % (
                          p, vec("hombro"), vec("hombro_atras"), vec("cadera"), vec("cadera_atras"),
                          "true" if r["cabeza_encima"] else "false", "true" if r["pierna_encima"] else "false",
                          lista("orden_pierna"), lista("orden_brazo"), lista("orden_brazo_l")))
    lineas.append("}")
    with open(SCRIPT, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lineas) + "\n")


def main() -> None:
    hoja_hal = hp.recortar_hoja(np.array(Image.open(os.path.join(hp.ORIGEN, "hal_piezas_hoja.png")).convert("RGBA")))
    anclas = {}
    for p in CABEZA_SOBRE_HAL:
        anclas[p] = cabeza_sobre_hal(p, hoja_hal)
        print(p, "cabeza", anclas[p]["head"])
    for p, (torso_len, head_r) in CUERPO_PROPIO.items():
        anclas[p] = (cuerpo_clasico if p in CON_HUESOS_HAL else cuerpo_propio)(p, torso_len, head_r)
        print(p, {k: [tuple(round(c) for c in q) for q in v] for k, v in anclas[p].items() if k in ("head", "torso")})
    escribir(anclas)
    print("escrito", os.path.normpath(SCRIPT))


if __name__ == "__main__":
    main()
