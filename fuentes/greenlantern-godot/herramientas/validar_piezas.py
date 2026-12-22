"""Valida las piezas PNG del reparto antes de exportar (pivotes, cajas, alfa y uniones).

Uso:  python herramientas/validar_piezas.py [personaje ...]   (por defecto arisia katma chp)
Lee las anclas de scripts/piezas_lanterns.gd y las piezas de assets/art/<personaje>/.
Comprueba, por pieza:
- caja: el PNG conserva su margen transparente (nada tocando el borde) y las anclas caen
  dentro del PNG o muy cerca;
- pivote: la primera ancla (articulación de arriba) cae sobre la pieza opaca o a pocos
  píxeles de ella;
- agujeros: píxeles semitransparentes dentro de la silueta (el negro del traje tomado por
  fondo), sin contar las zonas fundidas a propósito (tapa de arriba de los miembros y borde
  de abajo de la cadera);
- cerco: píxeles del borde casi transparentes y oscuros (el halo negro que deja el fondo);
- uniones: grosor de los dos lados de codo y rodilla en unidades del esqueleto (un salto
  grande se ve como escalón).
Sale con código 1 si algo falla.
"""
import os
import re
import sys

sys.stdout.reconfigure(encoding="utf-8")

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from montaje_piezas import DIFUMINAR  # noqa: E402

AQUI = os.path.dirname(os.path.abspath(__file__))
ARTE = os.path.join(AQUI, "..", "assets", "art")
ANCLAS_GD = os.path.join(AQUI, "..", "scripts", "piezas_lanterns.gd")
# huesos de HalRig (unidades) de los miembros; los propios de cada personaje salen de
# PiezasLanterns.HUESOS (en el esqueleto, el antebrazo se llama fore_arm)
HUESOS = {"upper_arm": 32.0, "forearm": 30.0, "thigh": 45.0, "shin": 44.0}
NOMBRE_HUESO = {"fore_arm": "forearm"}
MAX_AGUJERO = 0.004      # fracción del área opaca que puede ser semitransparente por dentro
MAX_CERCO = 0.02         # fracción del contorno que puede ser cerco oscuro
MAX_SALTO = 1.45         # razón máxima entre los grosores de los dos lados de una unión
PIVOTE_TOL = 6           # píxeles
ALFA_AGUJERO = 200       # por debajo, un píxel de dentro deja ver lo de detrás
FUNDIDAS = ("upper_arm", "upper_arm_l", "forearm", "forearm_l", "shin")


def leer_huesos() -> dict:
    out = {}
    for linea in open(ANCLAS_GD, encoding="utf-8"):
        m = re.match(r'\t"(\w+)": \{(.*)\},$', linea)
        if m and '": ' in m.group(2):
            out[m.group(1)] = {NOMBRE_HUESO.get(k, k): float(v) for k, v in re.findall(r'"(\w+)": (-?[\d.]+)', m.group(2))}
    return out


def leer_anclas() -> dict:
    out, actual = {}, None
    for linea in open(ANCLAS_GD, encoding="utf-8"):
        m = re.match(r'\t"(\w+)": \{$', linea)
        if m:
            actual = out.setdefault(m.group(1), {})
            continue
        m = re.match(r'\t\t"(\w+)": \[Vector2\((-?\d+), (-?\d+)\), Vector2\((-?\d+), (-?\d+)\)\]', linea)
        if m and actual is not None:
            v = [int(x) for x in m.groups()[1:]]
            actual[m.group(1)] = ((v[0], v[1]), (v[2], v[3]))
    return out


def grosor(opaco: np.ndarray, y: float) -> int:
    fila = opaco[int(round(np.clip(y, 0, opaco.shape[0] - 1)))]
    xs = np.nonzero(fila)[0]
    return int(xs[-1] - xs[0] + 1) if xs.size else 0


def validar(personaje: str, anclas: dict, huesos: dict) -> list:
    fallos = []
    # montado a mano (`montaje_piezas.py`): pivotes y uniones son los que se colocaron en el editor
    montado = os.path.exists(os.path.join(AQUI, "origen", personaje, personaje + "_montaje.json"))
    huesos = {**HUESOS, **huesos}
    escala = {}
    for pieza, (a, b) in anclas.items():
        ruta = os.path.join(ARTE, personaje, pieza + ".png")
        if not os.path.exists(ruta):
            fallos.append("%s/%s: falta el PNG" % (personaje, pieza))
            continue
        px = np.array(Image.open(ruta).convert("RGBA"))
        al = px[..., 3]
        h, w = al.shape
        opaco = al > 128
        if not al.any():
            continue  # pieza vacía a propósito (montaje: la tapa otra pieza)
        if al[0].any() or al[-1].any() or al[:, 0].any() or al[:, -1].any():
            fallos.append("%s/%s: la pieza toca el borde del PNG (sin margen)" % (personaje, pieza))
        # el pie de la espinilla cae bajo su PNG (lo tapa la bota): en la de Hal, 76 px
        bajo = 80 if pieza == "shin" else 40
        for p in (a, b):
            if not montado and not (-40 <= p[0] <= w + 40 and -40 <= p[1] <= h + bajo):
                fallos.append("%s/%s: ancla %s fuera del PNG %dx%d" % (personaje, pieza, p, w, h))
        if pieza != "head" and not montado:
            d = ndimage.distance_transform_edt(~opaco)
            ax, ay = int(np.clip(a[0], 0, w - 1)), int(np.clip(a[1], 0, h - 1))
            if d[ay, ax] > PIVOTE_TOL:
                fallos.append("%s/%s: pivote %s a %.0f px de la pieza" % (personaje, pieza, a, d[ay, ax]))
        # zonas fundidas a propósito: no cuentan ni como agujero ni como cerco
        fundida = np.zeros_like(opaco)
        if pieza in FUNDIDAS:
            fundida[:int(a[1]) + 2] = True
        if pieza == "torso":
            fundida[int(b[1] - 0.2 * (b[1] - a[1])):] = True
        if montado and pieza in DIFUMINAR.get(personaje, {}):
            # borde de abajo difuminado a propósito (`montaje_piezas.DIFUMINAR`)
            filas = np.nonzero(al.max(axis=1) > 20)[0]
            fundida[int(filas[-1] - (filas[-1] - filas[0]) * DIFUMINAR[personaje][pieza]) - 6:] = True
        # agujeros dentro de la silueta (sin la banda del contorno: antialias y trazo del dibujo)
        revisar = ndimage.binary_erosion(ndimage.binary_fill_holes(ndimage.binary_closing(opaco, iterations=2)), iterations=4)
        revisar &= ~fundida
        agujero = revisar & (al < ALFA_AGUJERO)
        if agujero.sum() > MAX_AGUJERO * max(opaco.sum(), 1):
            ys, xs = np.nonzero(agujero)
            fallos.append("%s/%s: %d px semitransparentes dentro (x %d-%d, y %d-%d)" % (
                personaje, pieza, agujero.sum(), xs.min(), xs.max(), ys.min(), ys.max()))
        borde = (al > 0) & ~ndimage.binary_erosion(al > 0)
        # cerco: borde casi transparente y oscuro junto a un cuerpo claro (el trazo oscuro del
        # dibujo, junto a otro trazo oscuro, no cuenta)
        firme = al > 200
        _, (iy, ix) = ndimage.distance_transform_edt(~firme, return_indices=True)
        junto_claro = px[..., :3].max(axis=2)[iy, ix] >= 70
        cerco = borde & (al < 60) & (px[..., :3].max(axis=2) < 30) & junto_claro & ~fundida
        if cerco.sum() > MAX_CERCO * max(borde.sum(), 1):
            fallos.append("%s/%s: cerco oscuro en %d px del borde" % (personaje, pieza, cerco.sum()))
        if pieza in HUESOS:
            escala[pieza] = (np.hypot(b[0] - a[0], b[1] - a[1]) / huesos[pieza], opaco, a, b)
    for padre, hijo in (("upper_arm", "forearm"), ("thigh", "shin")):
        if not montado and padre in escala and hijo in escala:
            sp, mp, _, bp = escala[padre]
            sh, mh, ah, _ = escala[hijo]
            gp, gh = grosor(mp, bp[1]) / sp, grosor(mh, ah[1]) / sh
            razon = max(gp, gh) / max(min(gp, gh), 1e-3)
            estado = "ok" if razon <= MAX_SALTO else "ESCALÓN"
            print("  %s > %s: %.1f / %.1f unidades (x%.2f) %s" % (padre, hijo, gp, gh, razon, estado))
            if razon > MAX_SALTO:
                fallos.append("%s: escalón en la unión %s→%s (x%.2f)" % (personaje, padre, hijo, razon))
    return fallos


def main() -> None:
    personajes = sys.argv[1:] or ["arisia", "katma", "chp"]
    todas = leer_anclas()
    huesos = leer_huesos()
    fallos = []
    for p in personajes:
        if p not in todas:
            fallos.append("%s: sin anclas en piezas_lanterns.gd" % p)
            continue
        print(p)
        fallos += validar(p, todas[p], huesos.get(p, {}))
    for f in fallos:
        print("FALLO", f)
    print("VALIDACIÓN %s (%d fallos)" % ("OK" if not fallos else "CON FALLOS", len(fallos)))
    sys.exit(1 if fallos else 0)


if __name__ == "__main__":
    main()
