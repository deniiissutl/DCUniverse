class_name VecinoRig
extends LanternRig
## Vecino de Korugar o civil de otro mundo, por piezas PNG (`herramientas/vecinos_piezas.py`). Seis
## personas (`GENTE`): cada una con su cara, su pelo y su ropa. El juego tiñe piel, pelo, mangas y
## pantalón. Es solo dibujo: el esqueleto y las poses son los de siempre, salvo `POSTURA` y agacharse.

const CARPETA := PiezasVecinos.CARPETA
## [cara, talla, grosor de los miembros, mangas, pantalón, faldón (largo; 0 = no), postura de pie]
const GENTE := [
	["cara_m", 0.95, 0.86, Color("#8791a3"), Color("#3d485b"), 0.0, "manos"],
	["cara_h", 1.0, 1.0, Color("#4b6080"), Color("#343944"), 0.0, "suelto"],
	["cara_m", 0.96, 0.86, Color("#655a78"), Color("#2c303b"), 44.0, "carpeta"],
	["cara_v", 0.97, 0.98, Color("#737884"), Color("#3a3337"), 42.0, "espalda"],
	["cara_h", 1.03, 1.06, Color("#4a666e"), Color("#4a666e"), 0.0, "suelto"],
	["cara_m", 0.94, 0.84, Color("#9a9dac"), Color("#383a49"), 58.0, "manos"],
]
const PELO_KORUGAR := Color(0.3, 0.29, 0.36)
const PELOS := [Color(0.42, 0.27, 0.19), Color(0.3, 0.27, 0.27), Color(0.62, 0.46, 0.32)]
const CANAS := Color(0.86, 0.86, 0.9)
## De pie, en vez de los puños de Hal: ángulos que cambian y, si la hay, a dónde van las manos desde la
## pelvis (cercana y lejana; x hacia delante, y hacia arriba).
const POSTURA := {
	"suelto": {"l_sh": 0.02, "l_el": 0.2, "r_sh": -0.04, "r_el": 0.22},
	"manos": {"lean": 0.04, "head": 0.03},
	"carpeta": {"lean": 0.02},
	"espalda": {"lean": 0.08, "head": 0.02},
	"jarra": {"lean": 0.0, "l_sh": 0.02, "l_el": 0.2},
	"cristal": {"lean": 0.02, "l_sh": 0.02, "l_el": 0.22},
}
## `null`: esa mano cuelga.
const MANOS := {
	"manos": [Vector2(13.0, 9.0), Vector2(17.0, 8.0)],
	"carpeta": [Vector2(16.0, 24.0), Vector2(19.0, 33.0)],
	"espalda": [Vector2(-13.0, -2.0), Vector2(-12.0, -3.0)],
	"jarra": [Vector2(1.0, 5.0), null],
	"cristal": [Vector2(21.0, 26.0), null],
}
## Las poses de cubrirse del juego hunden los pies: aquí, una rodilla en tierra y las manos en la cabeza.
const CUBIERTO := {"lean": 0.62, "head": 0.3, "l_hip": 1.39, "l_knee": 1.85, "r_hip": -0.3, "r_knee": 1.55, "drop": 0.0}
const PIEL_K := 1.08
const HOMBRO_R := -6.0
const HOMBRO_L := 7.0
const CADERA_R := Vector2(-2.5, 0.0)
const CADERA_L := Vector2(4.5, -3.0)

var ropa: int = 0
var _g: Array = GENTE[0].duplicate()   # su fila de `GENTE`
var _dir: String = CARPETA
var _anclas: Dictionary = PiezasVecinos.ANCLAS
var pelo := PELO_KORUGAR
var _talla: float = 1.0          # la del personaje, aparte de `size_mul`
var _cubre: float = 0.0          # 0..1 manos a la cabeza
var _de_pie: float = 0.0         # 0..1 en su postura: lo que sujeta solo se ve entonces
var _sentado: float = 0.0         # 1: el faldón cae sobre las piernas, hasta la rodilla
var _meta_cubre: float = 0.0
var _meta_pie: float = 0.0


func _init() -> void:
	super()
	setup("civil")
	cull_offscreen = true


func dress(i: int) -> LanternRig:
	super.dress(i)
	ropa = posmod(i, GENTE.size())
	_g = GENTE[ropa].duplicate()
	_talla = _g[1]
	return self


func set_pose(p: Dictionary, speed: float = 16.0) -> void:
	super.set_pose(p, speed)
	var cubre: bool = float(p.get("drop", 0.0)) > 20.0
	var pie: bool = p == Hal.POSES["idle"]
	if cubre:
		super.set_pose(CUBIERTO, speed)
	elif pie:
		super.set_pose(POSTURA[_g[6]], speed)
	_meta_cubre = 1.0 if cubre else 0.0
	_meta_pie = 1.0 if pie else 0.0
	if speed >= 100.0:
		_cubre = _meta_cubre
		_de_pie = _meta_pie


func _update_extra(delta: float) -> void:
	super._update_extra(delta)
	_cubre = move_toward(_cubre, _meta_cubre, delta * 5.0)
	_de_pie = move_toward(_de_pie, _meta_pie, delta * 5.0)


func _compute_joints() -> void:
	var s: float = size_mul
	size_mul = s * _talla
	super._compute_joints()
	size_mul = s


func _con_piezas() -> bool:
	return true


## ¿Piel de Korugar? Entonces, oreja en punta y pelo negro.
func _korugar() -> bool:
	return skin.r > skin.g * 1.8


func _pelo() -> Color:
	if ropa == 3:
		return CANAS
	return PELO_KORUGAR if _korugar() else PELOS[ropa % PELOS.size()]


# ---------------------------------------------------------------- dibujo

func _pon(part: String, a: Vector2, b: Vector2, luz: float = 1.0, tinte := Color.WHITE, ancho: float = 1.0) -> void:
	var t: Texture2D = RigBase.sprite(_dir + part + ".png")
	if t == null:
		return
	var anc: Array = _anclas[part]
	var ds: Vector2 = anc[1] - anc[0]
	var dt: Vector2 = b - a
	var s: float = dt.length() / ds.length()
	var xf: Transform2D = body_xf * Transform2D(dt.angle() - ds.angle(), Vector2(s * ancho, s), 0.0, a) * Transform2D(0.0, -(anc[0] as Vector2))
	draw_set_transform_matrix(xf)
	draw_texture(t, Vector2.ZERO, _tex_mod(1.0 - luz) * tinte)
	_puestas.append([t, xf])
	draw_set_transform_matrix(body_xf)


## El blanco del PNG es la luz: el color pedido es el del tono medio.
static func _tinte(c: Color, k: float = 1.2) -> Color:
	return Color(c.r * k, c.g * k, c.b * k)


func _draw_body() -> void:
	if outline_pass:
		return
	var g: Array = _g
	var w: float = g[2]
	var up: Vector2 = J["up"]
	var fw: Vector2 = J["fwd"]
	var ch: Vector2 = J["chest"]
	var H: Vector2 = J["head"]
	var hu: Vector2 = J["head_up"]
	var hf := Vector2(-hu.y, hu.x)
	var S: Vector2 = J["shoulder"]
	var largo: float = g[5]
	var sr: Vector2 = S + fw * HOMBRO_R * w - up * 3.0
	var sl: Vector2 = S + fw * HOMBRO_L * w - up * 3.5
	var mr: Vector2 = (J["r_hand"] as Vector2) + sr - S
	var ml: Vector2 = (J["l_hand"] as Vector2) + sl - S
	var er: Vector2 = (J["r_elbow"] as Vector2) + sr - S
	var el: Vector2 = (J["l_elbow"] as Vector2) + sl - S
	var pie: float = smoothstep(0.0, 1.0, _de_pie)
	if pie > 0.0 and MANOS.has(g[6]):
		var pel: Vector2 = J["pelvis"]
		var des: Array = MANOS[g[6]]
		var pr: Array[Vector2] = dos_huesos(sr, mr.lerp(pel + fw * (des[0] as Vector2).x + up * (des[0] as Vector2).y, pie), upper_arm, fore_arm)
		er = pr[0]
		mr = pr[1]
		if des[1] != null:
			var pl: Array[Vector2] = dos_huesos(sl, ml.lerp(pel + fw * (des[1] as Vector2).x + up * (des[1] as Vector2).y, pie), upper_arm, fore_arm)
			el = pl[0]
			ml = pl[1]
	if _cubre > 0.0:
		var br: Array[Vector2] = _codo_alto(sr, H + hu * 9.0 - hf * 7.0)
		var bl: Array[Vector2] = _codo_alto(sl, H + hu * 13.0 + hf * 5.0)
		er = er.lerp(br[0], _cubre)
		mr = mr.lerp(br[1], _cubre)
		el = el.lerp(bl[0], _cubre)
		ml = ml.lerp(bl[1], _cubre)
	_brazo(sl, el, ml, 0.64, w)
	_pierna(CADERA_L * w, J["l_knee"], J["l_foot"], 0.62, w)
	_pierna(CADERA_R * w, J["r_knee"], J["r_foot"], 0.92, w)
	if largo > 0.0:
		_faldon(lerpf(largo, minf(largo, 38.0), _sentado))
	_cabeza(H, H - hu * head_r)
	_busto(ch, J["pelvis"])
	_sujeta(ch, mr)
	_brazo(sr, er, mr, 1.0, w)


func _busto(ch: Vector2, pel: Vector2) -> void:
	_pon("torso_%d" % ropa, ch, pel)


## Lo que lleva en las manos, de pie (`_mano`: la cercana).
func _sujeta(ch: Vector2, _mano: Vector2) -> void:
	if ropa == 2 and _de_pie > 0.5:
		var up: Vector2 = J["up"]
		var c: Vector2 = ch + (J["fwd"] as Vector2) * 11.0 - up * 23.0
		_pon("carpeta", c, c - up.rotated(-0.12) * 10.0)


## Brazo con el codo hacia delante y arriba (`RigBase.dos_huesos` lo deja caer).
func _codo_alto(s: Vector2, t: Vector2) -> Array[Vector2]:
	var d: Vector2 = t - s
	var r: float = clampf(d.length(), 3.0, upper_arm + fore_arm - 0.4)
	var u: Vector2 = d.normalized()
	var al: float = acos(clampf((upper_arm * upper_arm + r * r - fore_arm * fore_arm) / (2.0 * upper_arm * r), -1.0, 1.0))
	return [s + u.rotated(al) * upper_arm, s + u * r]


func _brazo(s: Vector2, e: Vector2, m: Vector2, luz: float, w: float) -> void:
	var tela: Color = _tinte(_g[3])
	var piel: Color = _tinte(skin, PIEL_K)
	_pon("tapa", e, e + Vector2(0.0, 6.6), luz, Color.WHITE, w)
	if ropa == 0:   # remangada
		_pon("mano", e, m, luz, piel, w)
		_pon("forearm_piel", e, m, luz, piel, w)
		_pon("upper_arm", s, e, luz, tela, w)
		_pon("remangue", e, m, luz, tela, w)
		return
	_pon("mano", e, m, luz, piel, w)
	_pon("upper_arm", s, e, luz, tela, w)
	_pon("forearm", e, m, luz, tela, w)


func _tinta_pierna() -> Color:
	return _tinte(_g[4])


## Muslo, pernera y bota. En el suelo la suela apoya plana; en el aire o de rodillas sigue a la espinilla.
func _pierna(off: Vector2, K: Vector2, F: Vector2, luz: float, w: float) -> void:
	K += off
	F += off
	var d: Vector2 = F - K
	var a: float = atan2(d.x, d.y)
	var giro: float = a * maxf(0.28, maxf(smoothstep(3.0, 16.0, -F.y - 3.0), smoothstep(0.9, 1.3, absf(a))))
	var tela: Color = _tinta_pierna()
	_pon("boot", F - limb_dir(giro) * 10.0, F, luz * 0.95)
	_pon("tapa", K, K + Vector2(0.0, 8.0), luz, Color.WHITE, w)
	_pon("shin", K, F, luz * 0.95, tela, w)
	_pon("thigh", (J["pelvis"] as Vector2) + off, K, luz, tela, w)


func _cabeza(h: Vector2, b: Vector2) -> void:
	var piel: Color = _tinte(skin, PIEL_K)
	_pon(_g[0], h, b, 1.0, piel)
	_pon("pelo_%d" % ropa, h, b, 1.0, _pelo())
	_pon("oreja_k" if _korugar() else "oreja", h, b, 1.0, piel)
	if ropa in [0, 4]:
		_pon("tocado_%d" % ropa, h, b)


## Faldón con malla: el borde de delante sigue al muslo más adelantado y el de atrás cuelga del más
## atrasado, así que se abre al andar, cubre la rodilla al agacharse y no entra en el suelo.
const FALDA_N := 4
const FALDA_M := 4

func _tex_falda() -> Texture2D:
	return RigBase.sprite(CARPETA + "falda_%d.png" % ropa)


func _faldon(largo: float) -> void:
	var t: Texture2D = _tex_falda()
	if t == null:
		return
	var P: Vector2 = J["pelvis"]
	var up: Vector2 = J["up"]
	var fw: Vector2 = J["fwd"]
	var ang := func(k: String) -> float:
		var d: Vector2 = (J[k] as Vector2) - P
		return atan2(d.x, d.y)
	var al: float = ang.call("l_knee")
	var ar: float = ang.call("r_knee")
	# de pie la tela frena la zancada; agachado, sigue al muslo entero
	var del: float = clampf(maxf(al, ar), 0.0, lerpf(0.3, 1.6, maxf(_cubre, _sentado))) + 0.06 + 0.16 * _cubre
	var atr: float = clampf(minf(al, ar), -0.3, 0.0) - 0.06
	var o: Vector2 = P + up * 12.0   # nace bajo el cinturón del torso
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var ind := PackedInt32Array()
	var luz: Color = _tex_mod(0.03)
	for i in FALDA_N + 1:
		var v: float = float(i) / FALDA_N
		for j in FALDA_M + 1:
			var u: float = float(j) / FALDA_M
			var a: float = lerpf(atr, del, u) + sin(_t * 1.7 + u * 3.0) * 0.012 * v
			var q: Vector2 = o + fw * lerpf(-13.0, 14.0, u) + limb_dir(a) * v * (largo + 12.0)
			q.y = minf(q.y, -1.5)
			pts.append(q)
			uvs.append(Vector2(lerpf(lerpf(0.2, 0.8, u), u, v), v))
			cols.append(luz)
			if i < FALDA_N and j < FALDA_M:
				var k: int = i * (FALDA_M + 1) + j
				ind.append_array([k, k + 1, k + FALDA_M + 1, k + 1, k + FALDA_M + 2, k + FALDA_M + 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), ind, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), t.get_rid())
