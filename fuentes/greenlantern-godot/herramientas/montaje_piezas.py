"""Montaje a mano de las piezas de un personaje en el editor de Godot.

    python herramientas/montaje_piezas.py crear chp   -> herramientas/montaje/montaje_chp.tscn
    python herramientas/montaje_piezas.py leer chp    -> herramientas/origen/chp/chp_montaje.json

`crear` hace una escena con la figura de referencia detrás y cada pieza PNG colocada donde
la pone hoy el esqueleto en su postura neutra (de pie, de perfil mirando a la derecha,
brazos y piernas rectos hacia abajo). En el editor se mueven, giran y escalan las piezas
(escala uniforme) hasta que formen bien el personaje en esa postura y se guarda la escena. El
torso es la base y no se mueve; las cruces `giro_hombro` y `giro_cadera` marcan dónde gira el
brazo y la pierna: cada miembro cuelga en vertical bajo su cruz.

`leer` toma la escena guardada y calcula las anclas de cada pieza y el largo de los huesos
para que el esqueleto, en su postura neutra, dibuje el personaje exactamente como quedó en la
escena; las demás poses giran las piezas desde ahí. `lanterns_piezas.py` aplica el JSON al
generar (si las piezas PNG cambian, hay que volver a montar).
"""
import json
import math
import os
import re
import shutil
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, ".."))
ANCLAS_GD = os.path.join(RAIZ, "scripts", "piezas_lanterns.gd")
MONTAJE = os.path.join(AQUI, "montaje")
ORIGEN = os.path.join(AQUI, "origen")

# esqueleto de HalRig (unidades): torso_len, neck_len y el hombro, que con piezas va
# SHOULDER_BACK unidades hacia atrás y 5 por debajo del pecho
TORSO_LEN = 58.0
NECK_LEN = 8.0
HOMBRO = (-9.0, 5.0)
BOTA_ALTO = 10.0
# torso propio de cada look en `lantern_rig.gd` (si no lo pisan sus HUESOS)
TORSO_PROPIO = {"arisia": 54.0, "katma": 55.0}
HEAD_R = {"chp": 23.0, "gnort": 21.0, "arisia": 13.6, "katma": 13.8, "kilowog": 13.4, "abin_sur": 15.0}
U = 5.0                 # píxeles de la escena por unidad del esqueleto
PELVIS = (700.0, 700.0)  # dónde va la pelvis en la escena
# orden de dibujo del esqueleto: brazo de atrás, cabeza, pierna, torso, brazo de delante
ORDEN = ["upper_arm_l", "forearm_l", "head", "thigh", "shin", "boot", "torso", "upper_arm", "forearm"]
PARES = {"torso": ("C", "P"), "head": ("H", "Hr"), "thigh": ("P", "K"), "shin": ("K", "F"),
         "boot": ("Fb", "F"), "upper_arm": ("S", "E"), "forearm": ("E", "Hd"),
         "upper_arm_l": ("S", "E"), "forearm_l": ("E", "Hd")}


def leer_anclas(p: str) -> dict:
    out, actual = {}, None
    for linea in open(ANCLAS_GD, encoding="utf-8"):
        m = re.match(r'\t"(\w+)": \{$', linea)
        if m:
            actual = m.group(1)
            continue
        m = re.match(r'\t\t"(\w+)": \[Vector2\((-?[\d.]+), (-?[\d.]+)\), Vector2\((-?[\d.]+), (-?[\d.]+)\)\]', linea)
        if m and actual == p:
            v = [float(x) for x in m.groups()[1:]]
            out[m.group(1)] = ((v[0], v[1]), (v[2], v[3]))
    return out


def leer_huesos(p: str) -> dict:
    for linea in open(ANCLAS_GD, encoding="utf-8"):
        m = re.match(r'\t"%s": \{(.*)\},$' % p, linea)
        if m and "Vector2" not in linea:
            return {k: float(v) for k, v in re.findall(r'"(\w+)": (-?[\d.]+)', m.group(1))}
    return {}


def esqueleto(p: str) -> dict:
    """Medidas del esqueleto del personaje: las de HalRig con lo que cambian sus HUESOS."""
    h = {"torso_len": TORSO_PROPIO.get(p, TORSO_LEN), "neck_len": NECK_LEN, "head_r": HEAD_R.get(p, 14.5),
         "thigh": 45.0, "shin": 44.0, "upper_arm": 32.0, "fore_arm": 30.0}
    h.update(leer_huesos(p))
    return h


def articulaciones(P: tuple, u: float, h: dict) -> dict:
    """Articulaciones del esqueleto en la postura neutra (pelvis en P, u píxeles por unidad)."""
    def q(x, y):
        return (P[0] + x * u, P[1] + y * u)
    th, sh, ua, fa = h["thigh"], h["shin"], h["upper_arm"], h["fore_arm"]
    c = -h["torso_len"]
    s = (HOMBRO[0], c + HOMBRO[1])
    hy = c - (h["neck_len"] + h["head_r"])
    return {"P": q(0, 0), "C": q(0, c), "K": q(0, th), "F": q(0, th + sh), "Fb": q(0, th + sh - BOTA_ALTO),
            "S": q(*s), "E": q(s[0], s[1] + ua), "Hd": q(s[0], s[1] + ua + fa),
            "H": q(0, hy), "Hr": q(0, hy + h["head_r"])}


def colocar(a, b, A, B) -> tuple:
    """(posición, giro, escala) de un Sprite2D sin centrar que lleva a, b (px de la pieza) a A, B."""
    da, dA = (b[0] - a[0], b[1] - a[1]), (B[0] - A[0], B[1] - A[1])
    s = math.hypot(*dA) / math.hypot(*da)
    r = math.atan2(dA[1], dA[0]) - math.atan2(da[1], da[0])
    c, n = math.cos(r), math.sin(r)
    return (A[0] - s * (c * a[0] - n * a[1]), A[1] - s * (n * a[0] + c * a[1])), r, s


# Piezas nuevas añadidas a mano a la escena (PNG en `herramientas/montaje/<p>/`): qué pieza del
# esqueleto sustituyen y en qué nodo están (un hijo, `padre/hijo`).
SUSTITUIR = {
    "kilowog": {"torso": "torso_nuevo", "upper_arm": "upper_arm_nuevo", "forearm_l": "forearm_nuevo"},
    "arisia": {"forearm_l": "forearm_nuevo"},  # antebrazo de atrás con guante, sin anillo
    "gnort": {"forearm_l": "forearm_nuevo"},  # antebrazo de atrás con la manga y el puño de pelo
}
NODOS = {
    "kilowog": {"torso": "torso_nuevo", "upper_arm": "forearm/upper_arm_nuevo", "forearm_l": "forearm_nuevo"},
    "arisia": {"forearm_l": "forearm_nuevo"},
    "gnort": {"forearm_l": "forearm_nuevo"},
}


def anclas_nueva(pieza: str, ruta: str) -> list:
    """Anclas de una pieza nueva medidas en su PNG: torso, del cuello del uniforme al borde de
    abajo del cinturón; brazo, del centro del hombro al del codo; antebrazo, del codo al puño."""
    from PIL import Image
    import numpy as np
    a = np.array(Image.open(ruta).convert("RGBA")).astype(int)
    op = a[..., 3] > 128
    h = a.shape[0]

    def cx(y):
        xs = np.nonzero(op[int(y)])[0]
        return float((xs.min() + xs.max()) / 2)
    if pieza == "torso":
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        piel = op & (r > g + 25) & (r > b + 15) & (r > 80)
        verde = op & (g > r + 40) & (g > b + 20)
        filas = [y for y in range(int(h * 0.6), h) if verde[y].sum() > 0.45 * max(op[y].sum(), 1)]
        yb = float(max(filas))
        ys = np.nonzero(piel.any(axis=1))[0]
        xs = np.nonzero(piel[ys.max() - 15:ys.max() + 1].any(axis=0))[0]
        x = float((xs.min() + xs.max()) / 2)
        ya = float(ys.min() + 0.6 * (ys.max() - ys.min()))  # base del cuello, dentro del uniforme
        return [(x, ya), (x, yb)]
    if pieza.startswith("upper_arm"):
        return [(cx(h * 0.22), h * 0.22), (cx(h * 0.86), h * 0.86)]
    blanco = op & (a[..., :3].min(axis=2) > 170)
    if blanco[int(h * 0.75):].sum() < 50:
        blanco = op  # puño sin guante blanco (G'nort): el centro de lo opaco del cuarto de abajo
    ys, xs = np.nonzero(blanco[int(h * 0.75):])
    return [(cx(h * 0.12), h * 0.12), (float(xs.mean()), float(ys.mean() + int(h * 0.75)))]


def anclas_con_nuevas(p: str) -> dict:
    an = leer_anclas(p)
    for pieza, png in SUSTITUIR.get(p, {}).items():
        an[pieza] = anclas_nueva(pieza, os.path.join(MONTAJE, p, png + ".png"))
    return an



# piezas del lado de atrás en la escena: la pierna de atrás repite las piezas de la de
# delante (el esqueleto usa las mismas), solo cuenta dónde queda su cadera
ATRAS = {"thigh_atras": "thigh", "shin_atras": "shin", "boot_atras": "boot"}
ORDEN_ESCENA = ["upper_arm_l", "forearm_l", "thigh_atras", "shin_atras", "boot_atras", "head",
                "thigh", "shin", "boot", "torso", "upper_arm", "forearm"]


# las piezas se dejan a la derecha de la figura de referencia, no encima (`leer` toma la
# pelvis del torso, así que da igual dónde estén)
AL_LADO = 550.0


# nombre de la escena cuando no es `montaje_<p>.tscn` (las de estos dos eran de su primera hoja)
ESCENA = {"hal_piloto": "hal_piloto_clasico", "abin_sur": "abin_sur_clasico"}
# piezas que cuelgan de otra en la escena, para mover el miembro entero de una vez
PADRE = {"forearm": "upper_arm", "forearm_l": "upper_arm_l", "shin": "thigh", "boot": "thigh",
         "shin_atras": "thigh_atras", "boot_atras": "thigh_atras"}


def ruta_escena(p: str) -> str:
    return os.path.join(MONTAJE, "montaje_%s.tscn" % ESCENA.get(p, p))


def figura(p: str, J: dict, h: dict) -> list:
    """Nodo de la figura de referencia: a la altura del personaje, con los pies en el suelo."""
    from PIL import Image
    import numpy as np
    ruta = os.path.join(ORIGEN, p, p + "_figura.png")
    a = np.array(Image.open(ruta).convert("RGB")).max(axis=2) > 40
    ys, xs = np.nonzero(a)
    alto = J["F"][1] - (J["H"][1] - 1.35 * h["head_r"] * U)
    k = alto / (ys.max() - ys.min())
    x = PELVIS[0] - (xs.min() + xs.max()) / 2 * k
    y = J["F"][1] - ys.max() * k
    return ['[node name="referencia" type="Sprite2D" parent="."]', "modulate = Color(1, 1, 1, 0.5)",
            'texture = ExtResource("1")', "centered = false", "position = Vector2(%.2f, %.2f)" % (x, y),
            "scale = Vector2(%.4f, %.4f)" % (k, k), "metadata/_edit_lock_ = true", ""]


def crear(p: str, forzar: bool = False) -> None:
    ruta = ruta_escena(p)
    if os.path.exists(ruta) and not forzar:
        raise SystemExit("ya hay un montaje de %s (%s): no se pisa; usa --forzar para rehacerlo" % (p, ruta))
    an, h = leer_anclas(p), esqueleto(p)
    J = articulaciones(PELVIS, U, h)
    os.makedirs(MONTAJE, exist_ok=True)
    ref = "%s_referencia.png" % p
    shutil.copy(os.path.join(ORIGEN, p, p + "_figura.png"), os.path.join(MONTAJE, ref))
    piezas = [n for n in ORDEN if n in an]
    tex = {n: i + 2 for i, n in enumerate(piezas)}
    lineas = ["[gd_scene format=3]", "", '[ext_resource type="Texture2D" path="res://herramientas/montaje/%s" id="1"]' % ref]
    for n in piezas:
        lineas.append('[ext_resource type="Texture2D" path="res://assets/art/%s/%s.png" id="%d"]' % (p, n, tex[n]))
    lineas += ["", '[node name="Montaje_%s" type="Node2D"]' % p, ""] + figura(p, J, h)
    J = articulaciones((PELVIS[0] + AL_LADO, PELVIS[1]), U, h)
    atras = (-6.0 * U, 0.0)  # la pierna de atrás, algo retrasada para que se vea
    puestas = {}
    for n in ORDEN_ESCENA:
        pieza = ATRAS.get(n, n)
        if pieza not in an:
            continue
        a, b = an[pieza]
        A, B = J[PARES[pieza][0]], J[PARES[pieza][1]]
        if n in ATRAS:
            A, B = (A[0] + atras[0], A[1]), (B[0] + atras[0], B[1])
        pos, rot, s = colocar(a, b, A, B)
        puestas[n] = {"position": pos, "rotation": rot, "scale": (s, s)}
        padre = PADRE.get(n, ".")
        if padre != ".":
            q = puestas[padre]
            pos, rot, s = inversa(q, pos), rot - q["rotation"], s / q["scale"][0]
        lineas += ['[node name="%s" type="Sprite2D" parent="%s"]' % (n, padre), 'texture = ExtResource("%d")' % tex[pieza]]
        if n in ATRAS:
            lineas.append("self_modulate = Color(0.75, 0.75, 0.75, 1)")
        lineas += ["centered = false", "position = Vector2(%.2f, %.2f)" % pos, "rotation = %.5f" % rot,
                   "scale = Vector2(%.5f, %.5f)" % (s, s), ""]
    with open(ruta, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lineas))
    print("escrita", os.path.normpath(ruta))


def nodos(ruta: str) -> dict:
    """Transformación global de cada nodo de la escena (un hijo, `padre/hijo`)."""
    out = {}
    for bloque in open(ruta, encoding="utf-8").read().split("[node ")[1:]:
        nombre = re.search(r'name="(\w+)"', bloque).group(1)
        padre = re.search(r'parent="([^"]*)"', bloque)
        padre = padre.group(1) if padre else ""
        t = {"position": (0.0, 0.0), "rotation": 0.0, "scale": (1.0, 1.0)}
        for k in ("position", "scale"):
            m = re.search(r"\n%s = Vector2\((-?[\d.e-]+), (-?[\d.e-]+)\)" % k, bloque)
            if m:
                t[k] = (float(m.group(1)), float(m.group(2)))
        m = re.search(r"\nrotation = (-?[\d.e-]+)", bloque)
        if m:
            t["rotation"] = float(m.group(1))
        m = re.search(r'\ntexture = ExtResource\("(\w+)"\)', bloque)
        t["textura"] = m.group(1) if m else None
        if padre not in ("", "."):
            q = out[padre]
            t["position"] = directa(q, t["position"])
            t["rotation"] += q["rotation"]
            t["scale"] = (q["scale"][0] * t["scale"][0], q["scale"][1] * t["scale"][1])
            nombre = padre + "/" + nombre
        out[nombre] = t
    return out


def directa(t: dict, p: tuple) -> tuple:
    c, n = math.cos(t["rotation"]), math.sin(t["rotation"])
    x, y = p[0] * t["scale"][0], p[1] * t["scale"][1]
    return (t["position"][0] + c * x - n * y, t["position"][1] + n * x + c * y)


def inversa(t: dict, w: tuple) -> tuple:
    c, n = math.cos(t["rotation"]), math.sin(t["rotation"])
    x, y = w[0] - t["position"][0], w[1] - t["position"][1]
    return ((c * x + n * y) / t["scale"][0], (-n * x + c * y) / t["scale"][1])


# Cómo se lee cada montaje: dónde quedan las articulaciones del esqueleto en la figura
# montada (unidades, con la pelvis en 0,0: x hacia delante, y hacia abajo) y qué nodo de la
# escena hace de cada pieza. Lo que no se nombra conserva sus anclas de la hoja.
#   chp: figura de 3/4. La pierna de delante es el muslo con la bota hija (la bota sin
#   hijo marca la pierna de atrás, que va adelantada); la espinilla la cubre la bota; el
#   brazo de atrás es el guante que asoma junto al pecho (su brazo va tapado por el torso).
ESQUELETO = {
    "chp": {
        "hombro": (-11.1, -50.0), "codo": -30.8, "mano": -9.0, "hombro_atras": (18.8, -53.3),
        "cadera": (-7.0, 0.0), "rodilla": 17.0, "pie": 40.3, "cadera_atras": (10.1, 0.0),
        "encima": True, "vacias": ["shin"],
        "nodos": {"head": "head", "thigh": "thigh", "boot": "boot/boot", "upper_arm": "upper_arm",
                  "forearm": "forearm", "forearm_l": "forearm_l"},
    },
}


def deducir(p: str, an: dict, T: dict, P: tuple, u: float, h: dict, nodos_orden: list) -> dict:
    """Articulaciones del montaje (unidades desde la pelvis) a partir de dónde quedaron las
    anclas de la hoja de cada pieza: hombro y cadera, el extremo de arriba; codo y rodilla,
    entre las dos piezas; mano y pie, el extremo de abajo. El esqueleto cuelga cada miembro
    en vertical desde su hombro o su cadera."""
    N = {n: n for n in ("head", "torso", "upper_arm", "forearm", "upper_arm_l", "forearm_l", "thigh", "shin", "boot")}
    # una pieza puede estar suelta o colgada de otra (`thigh/shin`)
    N = {n: next((k for k in T if k.split("/")[-1] == n), n) for n in N}
    N.update(NODOS.get(p, {}))
    T = {**T, **{pieza: T[nodo] for pieza, nodo in N.items() if nodo in T}}
    T = {k: v for k, v in T.items() if k in N.values() or k in N or k in ATRAS or k == "referencia"}
    orden_nodos = list(T)

    def un(nodo, pieza, i):
        q = directa(T[nodo], an[pieza][i])
        return ((q[0] - P[0]) / u, (q[1] - P[1]) / u)

    def medio(q1, q2):
        return ((q1[0] + q2[0]) / 2, (q1[1] + q2[1]) / 2)
    e = {"hombro": un("upper_arm", "upper_arm", 0)}
    e["codo"] = medio(un("upper_arm", "upper_arm", 1), un("forearm", "forearm", 0))[1]
    e["mano"] = un("forearm", "forearm", 1)[1]
    # la cadera gira a la altura de la pelvis (así los pies siguen en el suelo); el muslo,
    # rígido, queda donde se puso
    e["cadera"] = (un("thigh", "thigh", 0)[0], 0.0)
    if "shin" in T:
        e["rodilla"] = medio(un("thigh", "thigh", 1), un("shin", "shin", 0))[1]
        e["pie"] = un("boot", "boot", 1)[1] if "boot" in T else un("shin", "shin", 1)[1]
    else:  # sin espinilla: la bota la cubre y la rodilla es donde acaba el muslo
        e["rodilla"] = un("thigh", "thigh", 1)[1]
        e["pie"] = un("boot", "boot", 1)[1]
    e["hombro_atras"] = un("upper_arm_l", "upper_arm_l", 0) if "upper_arm_l" in T else e["hombro"]
    e["cadera_atras"] = (un("thigh_atras", "thigh", 0)[0], 0.0) if "thigh_atras" in T else e["cadera"]
    escena = list(nodos_orden)

    def z(pieza):
        return escena.index(N[pieza]) if N[pieza] in escena else -1
    e["cabeza_encima"] = z("head") > z("torso")
    e["pierna_encima"] = z("thigh") > z("torso")
    e["orden_pierna"] = sorted(("thigh", "shin", "boot"), key=z)
    e["orden_brazo"] = sorted(("upper_arm", "forearm"), key=z)
    e["orden_brazo_l"] = [n[:-2] for n in sorted(("upper_arm_l", "forearm_l"), key=z)]
    e["vacias"] = [n for n in ("upper_arm", "forearm", "upper_arm_l", "forearm_l", "thigh", "shin", "boot", "head")
                   if n in an and N[n] not in escena]
    e["nodos"] = {n: N[n] for n in ("torso", "head", "upper_arm", "forearm", "upper_arm_l", "forearm_l", "thigh", "shin", "boot")
                  if N[n] in escena}
    return {k: (tuple(round(c, 1) for c in v) if isinstance(v, tuple) else (round(v, 1) if isinstance(v, float) else v))
            for k, v in e.items()}


def leer(p: str) -> None:
    an = anclas_con_nuevas(p)
    T = nodos(ruta_escena(p))
    # la pelvis y la escala de la escena salen del torso
    hs = esqueleto(p)
    Tt = T[NODOS.get(p, {}).get("torso", "torso")]
    C0, P = directa(Tt, an["torso"][0]), directa(Tt, an["torso"][1])
    u = math.hypot(C0[0] - P[0], C0[1] - P[1]) / hs["torso_len"]
    # Ch'p se montó antes de que la escena trajera las piezas de atrás: su lectura va escrita a mano
    e = ESQUELETO[p] if p in ESQUELETO else deducir(p, an, T, P, u, hs, list(T))
    print("articulaciones", e)

    def w(x, y):
        return (P[0] + x * u, P[1] + y * u)
    h = {"upper_arm": round(e["codo"] - e["hombro"][1], 1), "fore_arm": round(e["mano"] - e["codo"], 1),
         "thigh": round(e["rodilla"] - e["cadera"][1], 1), "shin": round(e["pie"] - e["rodilla"], 1)}
    hx, hy = e["hombro"]
    bx, by = e["hombro_atras"]
    cx = e["cadera"][0]
    head_r, cuello, torso_len = hs["head_r"], hs["neck_len"], hs["torso_len"]
    J = {"head": (w(0, -torso_len - cuello - head_r), w(0, -torso_len - cuello)), "torso": (w(0, -torso_len), w(0, 0))}
    J["upper_arm"] = (w(hx, hy), w(hx, e["codo"]))
    J["forearm"] = (w(hx, e["codo"]), w(hx, e["mano"]))
    J["upper_arm_l"] = (w(bx, by), w(bx, by + h["upper_arm"]))
    J["forearm_l"] = (w(bx, by + h["upper_arm"]), w(bx, by + h["upper_arm"] + h["fore_arm"]))
    J["shin"] = (w(cx, e["rodilla"]), w(cx, e["pie"]))
    J["thigh"] = (w(cx, e["cadera"][1]), w(cx, e["rodilla"]))
    J["boot"] = (w(cx, e["pie"] - BOTA_ALTO), w(cx, e["pie"]))
    escala, anclas = {}, {}
    for pieza, nodo in e["nodos"].items():
        t = dict(T[nodo])
        sx, sy = t["scale"]
        s = max(sx, sy)
        escala[pieza] = [round(sx / s, 5), round(sy / s, 5)]
        t["scale"] = (s, s)  # la pieza se reescala así al generar y queda con escala uniforme
        anclas[pieza] = [[round(v, 1) for v in inversa(t, q)] for q in J[pieza]]
    rig = {"hombro": [round(hx - HOMBRO[0], 1), round(hy - (HOMBRO[1] - torso_len), 1)],
           "hombro_atras": [round(bx - hx, 1), round(by - hy, 1)],
           "cadera": [cx, e["cadera"][1]],
           "cadera_atras": [round(e["cadera_atras"][0] - cx, 1), round(e["cadera_atras"][1] - e["cadera"][1], 1)],
           "cabeza_encima": e.get("cabeza_encima", e.get("encima")),
           "pierna_encima": e.get("pierna_encima", e.get("encima")),
           "orden_pierna": e.get("orden_pierna", ["thigh", "shin", "boot"]),
           "orden_brazo": e.get("orden_brazo", ["upper_arm", "forearm"]),
           "orden_brazo_l": e.get("orden_brazo_l", ["upper_arm", "forearm"])}
    ruta = os.path.join(ORIGEN, p, p + "_montaje.json")
    with open(ruta, "w", encoding="utf-8") as f:
        json.dump({"escala": escala, "anclas": anclas, "huesos": h, "rig": rig, "vacias": list(e["vacias"])}, f, indent=1)
    print("escrito", os.path.normpath(ruta))
    print("huesos", h, "rig", rig)
    # la escena pasa a usar las copias sin reescalar que deja `aplicar` (las de assets/ quedan
    # reescaladas), para que se pueda volver a abrir, retocar y leer
    escena = ruta_escena(p)
    txt = open(escena, encoding="utf-8").read()
    txt = re.sub(r'\[ext_resource type="Texture2D"(?: uid="[^"]*")? path="res://assets/art/%s/(\w+)\.png"' % p,
                 r'[ext_resource type="Texture2D" path="res://herramientas/montaje/%s/\1.png"' % p, txt)
    with open(escena, "w", encoding="utf-8", newline="\n") as f:
        f.write(txt)


# borde de abajo que se funde con la pieza de debajo (fracción de su alto opaco), para
# que el corte entre piezas recortadas a mano no se vea
DIFUMINAR = {"gnort": {"thigh": 0.14}}


def difuminar_abajo(im, frac: float):
    """Rampa de alfa de 1 a 0 en la franja de abajo (`frac` del alto opaco) de la pieza."""
    import numpy as np
    from PIL import Image
    a = np.array(im.convert("RGBA")).astype(np.float32)
    filas = np.nonzero(a[..., 3].max(axis=1) > 20)[0]
    if len(filas) == 0:
        return im
    y1 = filas[-1] + 1
    y0 = max(filas[0], int(y1 - (y1 - filas[0]) * frac))
    rampa = np.ones(a.shape[0], np.float32)
    t = (np.arange(y0, y1) - y0) / max(1, y1 - y0)
    rampa[y0:y1] = (1 - t) ** 1.5
    rampa[y1:] = 0
    a[..., 3] *= rampa[:, None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")


def aplicar(p: str, piezas: dict, an: dict, retoque=None) -> dict:
    """Aplica el montaje leído (si lo hay) a las piezas recién generadas: guarda una copia sin
    tocar para la escena del editor, reescala las que se estiraron, vacía las que no se usan y
    cambia sus anclas (`retoque` limpia el borde de las reescaladas). Devuelve los huesos y los ajustes del esqueleto, o {} sin montaje."""
    ruta = os.path.join(ORIGEN, p, p + "_montaje.json")
    if not os.path.exists(ruta):
        return {}
    from PIL import Image
    with open(ruta, encoding="utf-8") as f:
        m = json.load(f)
    copia = os.path.join(MONTAJE, p)
    os.makedirs(copia, exist_ok=True)
    for pieza, png in SUSTITUIR.get(p, {}).items():
        piezas[pieza] = Image.open(os.path.join(copia, png + ".png")).convert("RGBA")
    for n, im in piezas.items():
        im.save(os.path.join(copia, n + ".png"), optimize=True)
    for n, (kx, ky) in m["escala"].items():
        im = piezas[n]
        if abs(kx - 1) > 1e-4 or abs(ky - 1) > 1e-4:
            piezas[n] = im.convert("RGBa").resize((round(im.width * kx), round(im.height * ky)),
                                                   Image.LANCZOS).convert("RGBA")
            if retoque is not None:
                piezas[n] = retoque(piezas[n])
    for n, frac in DIFUMINAR.get(p, {}).items():
        piezas[n] = difuminar_abajo(piezas[n], frac)
    for n in m["vacias"]:
        piezas[n] = Image.new("RGBA", (8, 8))
        an[n] = [(4.0, 0.0), (4.0, 8.0)]
    an.update({n: [tuple(a), tuple(b)] for n, (a, b) in m["anclas"].items()})
    return {"huesos": m["huesos"], "rig": m["rig"]}


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if a != "--forzar"]
    if len(args) != 2 or args[0] not in ("crear", "leer"):
        raise SystemExit("uso: montaje_piezas.py crear [--forzar]|leer <personaje>")
    if args[0] == "crear":
        crear(args[1], "--forzar" in sys.argv)
    else:
        leer(args[1])
