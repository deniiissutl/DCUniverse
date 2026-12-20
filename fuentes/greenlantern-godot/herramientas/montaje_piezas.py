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
HEAD_R = {"chp": 23.0, "gnort": 21.0, "arisia": 13.6, "katma": 13.8, "kilowog": 13.4}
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


def articulaciones(P: tuple, u: float, h: dict, head_r: float) -> dict:
    """Articulaciones del esqueleto en la postura neutra (pelvis en P, u píxeles por unidad)."""
    def q(x, y):
        return (P[0] + x * u, P[1] + y * u)
    th, sh, ua, fa = h["thigh"], h["shin"], h["upper_arm"], h["fore_arm"]
    c = -TORSO_LEN
    s = (HOMBRO[0], c + HOMBRO[1])
    hy = c - (NECK_LEN + head_r)
    return {"P": q(0, 0), "C": q(0, c), "K": q(0, th), "F": q(0, th + sh), "Fb": q(0, th + sh - BOTA_ALTO),
            "S": q(*s), "E": q(s[0], s[1] + ua), "Hd": q(s[0], s[1] + ua + fa),
            "H": q(0, hy), "Hr": q(0, hy + head_r)}


def colocar(a, b, A, B) -> tuple:
    """(posición, giro, escala) de un Sprite2D sin centrar que lleva a, b (px de la pieza) a A, B."""
    da, dA = (b[0] - a[0], b[1] - a[1]), (B[0] - A[0], B[1] - A[1])
    s = math.hypot(*dA) / math.hypot(*da)
    r = math.atan2(dA[1], dA[0]) - math.atan2(da[1], da[0])
    c, n = math.cos(r), math.sin(r)
    return (A[0] - s * (c * a[0] - n * a[1]), A[1] - s * (n * a[0] + c * a[1])), r, s


def crear(p: str) -> None:
    an, h = leer_anclas(p), leer_huesos(p)
    head_r = HEAD_R[p]
    J = articulaciones(PELVIS, U, h, head_r)
    os.makedirs(MONTAJE, exist_ok=True)
    ref = "%s_referencia.png" % p
    shutil.copy(os.path.join(ORIGEN, p, p + "_figura.png"), os.path.join(MONTAJE, ref))
    texturas = ["res://herramientas/montaje/" + ref] + ["res://assets/art/%s/%s.png" % (p, n) for n in ORDEN]
    lineas = ["[gd_scene format=3]", ""]
    for i, t in enumerate(texturas):
        lineas.append('[ext_resource type="Texture2D" path="%s" id="%d"]' % (t, i + 1))
    lineas += ["", '[node name="Montaje_%s" type="Node2D"]' % p, ""]
    # figura de referencia: el alto del personaje, con los pies en el suelo del esqueleto
    alto = J["F"][1] - (J["H"][1] - 1.35 * head_r * U)
    k = alto / 1040.0
    lineas += ['[node name="referencia" type="Sprite2D" parent="."]', "modulate = Color(1, 1, 1, 0.5)",
               'texture = ExtResource("1")', "centered = false",
               "position = Vector2(%.2f, %.2f)" % (PELVIS[0] - 480 * k, J["F"][1] - 1107 * k),
               "scale = Vector2(%.4f, %.4f)" % (k, k), "metadata/_edit_lock_ = true", ""]
    for i, n in enumerate(ORDEN):
        a, b = an[n]
        pos, rot, s = colocar(a, b, J[PARES[n][0]], J[PARES[n][1]])
        lineas += ['[node name="%s" type="Sprite2D" parent="."]' % n, 'texture = ExtResource("%d")' % (i + 2),
                   "centered = false", "position = Vector2(%.2f, %.2f)" % pos, "rotation = %.5f" % rot,
                   "scale = Vector2(%.5f, %.5f)" % (s, s), ""]
    # cruces fijas (no se mueven): giro del hombro y de la cadera en el esqueleto
    for n, k in (("giro_hombro", "S"), ("giro_cadera", "P")):
        lineas += ['[node name="%s" type="Marker2D" parent="."]' % n, "position = Vector2(%.2f, %.2f)" % J[k],
                   "gizmo_extents = 40.0", "metadata/_edit_lock_ = true", ""]
    ruta = os.path.join(MONTAJE, "montaje_%s.tscn" % p)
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
DEFECTO_HOMBRO = (-9.0, -53.0)  # hombro del esqueleto con piezas, relativo a la pelvis


def leer(p: str) -> None:
    e = ESQUELETO[p]
    an = leer_anclas(p)
    T = nodos(os.path.join(MONTAJE, "montaje_%s.tscn" % p))
    # la pelvis y la escala de la escena salen del torso, que no se mueve
    C0, P = directa(T["torso"], an["torso"][0]), directa(T["torso"], an["torso"][1])
    u = math.hypot(C0[0] - P[0], C0[1] - P[1]) / TORSO_LEN

    def w(x, y):
        return (P[0] + x * u, P[1] + y * u)
    h = {"upper_arm": round(e["codo"] - e["hombro"][1], 1), "fore_arm": round(e["mano"] - e["codo"], 1),
         "thigh": round(e["rodilla"] - e["cadera"][1], 1), "shin": round(e["pie"] - e["rodilla"], 1)}
    hx, hy = e["hombro"]
    bx, by = e["hombro_atras"]
    cx = e["cadera"][0]
    head_r = HEAD_R[p]
    J = {"head": (w(0, -TORSO_LEN - NECK_LEN - head_r), w(0, -TORSO_LEN - NECK_LEN))}
    J["upper_arm"] = (w(hx, hy), w(hx, e["codo"]))
    J["forearm"] = (w(hx, e["codo"]), w(hx, e["mano"]))
    J["forearm_l"] = (w(bx, by + h["upper_arm"]), w(bx, by + h["upper_arm"] + h["fore_arm"]))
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
    rig = {"hombro": [round(hx - DEFECTO_HOMBRO[0], 1), round(hy - DEFECTO_HOMBRO[1], 1)],
           "hombro_atras": [round(bx - hx, 1), round(by - hy, 1)],
           "cadera": [cx, e["cadera"][1]],
           "cadera_atras": [round(e["cadera_atras"][0] - cx, 1), round(e["cadera_atras"][1] - e["cadera"][1], 1)],
           "encima": e["encima"]}
    ruta = os.path.join(ORIGEN, p, p + "_montaje.json")
    with open(ruta, "w", encoding="utf-8") as f:
        json.dump({"escala": escala, "anclas": anclas, "huesos": h, "rig": rig, "vacias": e["vacias"]}, f, indent=1)
    print("escrito", os.path.normpath(ruta))
    print("huesos", h, "rig", rig)
    # la escena pasa a usar las copias sin reescalar que deja `aplicar` (las de assets/ quedan
    # reescaladas), para que se pueda volver a abrir, retocar y leer
    escena = os.path.join(MONTAJE, "montaje_%s.tscn" % p)
    txt = open(escena, encoding="utf-8").read()
    txt = re.sub(r'\[ext_resource type="Texture2D"(?: uid="[^"]*")? path="res://assets/art/%s/(\w+)\.png"' % p,
                 r'[ext_resource type="Texture2D" path="res://herramientas/montaje/%s/\1.png"' % p, txt)
    with open(escena, "w", encoding="utf-8", newline="\n") as f:
        f.write(txt)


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
    for n, im in piezas.items():
        im.save(os.path.join(copia, n + ".png"), optimize=True)
    for n, (kx, ky) in m["escala"].items():
        im = piezas[n]
        if abs(kx - 1) > 1e-4 or abs(ky - 1) > 1e-4:
            piezas[n] = im.convert("RGBa").resize((round(im.width * kx), round(im.height * ky)),
                                                   Image.LANCZOS).convert("RGBA")
            if retoque is not None:
                piezas[n] = retoque(piezas[n])
    for n in m["vacias"]:
        piezas[n] = Image.new("RGBA", (8, 8))
        an[n] = [(4.0, 0.0), (4.0, 8.0)]
    an.update({n: [tuple(a), tuple(b)] for n, (a, b) in m["anclas"].items()})
    return {"huesos": m["huesos"], "rig": m["rig"]}


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] not in ("crear", "leer"):
        raise SystemExit("uso: montaje_piezas.py crear|leer <personaje>")
    {"crear": crear, "leer": leer}[sys.argv[1]](sys.argv[2])
