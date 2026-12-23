class_name TecnicoRig
extends RigBase
## Personal de tierra de Ferris Aircraft (Capítulo 1). Sin nombre, sin rasgos y sin diálogo, por
## canon: gorra o casco, protectores auditivos y la cara sin dibujar. Mismo esqueleto que el resto.

const OFICIOS := {
	# mono, chaleco (alfa 0 = no lleva), casco
	"mecanico": [Color("#33435a"), Color(0, 0, 0, 0), Color("#1d2733")],
	"tecnico": [Color("#4a4a50"), Color(0, 0, 0, 0), Color("#8b5a2c")],
	"senalero": [Color("#2b3546"), Color("#d2762a"), Color("#d9d4c8")],
	"bombero": [Color("#6a5636"), Color("#3a2f22"), Color("#7d2320")],
}
const POSES := {
	"parado": {"lean": 0.02, "head": 0.02, "l_sh": 0.06, "l_el": 0.3, "r_sh": 0.14, "r_el": 0.34, "l_hip": -0.1, "l_knee": 0.06, "r_hip": 0.16, "r_knee": 0.08, "drop": 0.0},
	"tablilla": {"lean": 0.06, "head": 0.34, "l_sh": 0.62, "l_el": 1.45, "r_sh": 0.5, "r_el": 1.6, "l_hip": -0.08, "l_knee": 0.05, "r_hip": 0.16, "r_knee": 0.1, "drop": 0.0},
	"jarras": {"lean": -0.04, "head": 0.0, "l_sh": -0.55, "l_el": 1.5, "r_sh": -0.4, "r_el": 1.45, "l_hip": -0.16, "l_knee": 0.02, "r_hip": 0.2, "r_knee": 0.04, "drop": 0.0},
	"senala": {"lean": 0.05, "head": 0.05, "l_sh": 0.1, "l_el": 0.4, "r_sh": 1.32, "r_el": 0.16, "l_hip": -0.12, "l_knee": 0.06, "r_hip": 0.2, "r_knee": 0.1, "drop": 0.0},
	"saluda": {"lean": -0.03, "head": -0.08, "l_sh": 0.05, "l_el": 0.3, "r_sh": 2.15, "r_el": 0.75, "l_hip": -0.1, "l_knee": 0.04, "r_hip": 0.16, "r_knee": 0.06, "drop": 0.0},
	"agachado": {"lean": 0.42, "head": -0.12, "l_sh": 0.7, "l_el": 0.75, "r_sh": 1.15, "r_el": 0.4, "l_hip": 1.45, "l_knee": 2.1, "r_hip": -0.15, "r_knee": 1.9, "drop": -8.0},
	"inclinado": {"lean": 0.5, "head": 0.1, "l_sh": 0.55, "l_el": 0.7, "r_sh": 0.75, "r_el": 0.55, "l_hip": -0.12, "l_knee": 0.05, "r_hip": 0.28, "r_knee": 0.18, "drop": 0.0},
	"taza": {"lean": -0.02, "head": -0.04, "l_sh": 0.02, "l_el": 0.25, "r_sh": 0.55, "r_el": 1.95, "l_hip": -0.1, "l_knee": 0.04, "r_hip": 0.14, "r_knee": 0.06, "drop": 0.0},
	"atento": {"lean": -0.02, "head": -0.06, "l_sh": 2.5, "l_el": 0.5, "r_sh": 2.7, "r_el": 0.35, "l_hip": -0.2, "l_knee": 0.04, "r_hip": 0.22, "r_knee": 0.05, "drop": 0.0},
	"salida": {"lean": 0.1, "head": -0.04, "l_sh": -0.5, "l_el": 0.3, "r_sh": 1.5, "r_el": 0.05, "l_hip": -0.4, "l_knee": 0.1, "r_hip": 0.5, "r_knee": 0.5, "drop": 5.0},
}
const PIEL := Color("#a87456")

var oficio: String = "mecanico"
## Lo que lleva en la mano: "", "tablilla", "varillas", "linterna", "taza", "soldador".
var mano: String = ""


func _init() -> void:
	super()
	torso_len = 55.0
	neck_len = 5.0
	head_r = 13.5
	upper_arm = 31.0
	fore_arm = 28.0
	thigh = 43.0
	shin = 43.0
	outline = Color(0.02, 0.02, 0.04, 0.6)
	# luz de atardecer: todo un punto por debajo de Hal, para que él destaque
	tint = Color(0.82, 0.74, 0.78)


## Actualizaciones por segundo: es gente de fondo. Al andar conviene subirlo.
var ritmo: float = 20.0
var _acum: float = randf() * 0.05


func _process(delta: float) -> void:
	_acum += delta
	if _acum < 1.0 / ritmo:
		return
	super(_acum)
	_acum = 0.0


# ---------------------------------------------------------------- una sola malla
# En la web cada polígono suelto es una orden de dibujo, y son diez personas de sesenta trazos. Las
# primitivas de RigBase se acumulan aquí y `_vuelca` las manda juntas.

var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


func _vuelca() -> void:
	if _idx.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, _pts, _cols)
	_pts.clear()
	_cols.clear()
	_idx.clear()


## Polígono convexo.
func _abanico(pts: PackedVector2Array, cols: PackedColorArray) -> void:
	var n: int = _pts.size()
	_pts.append_array(pts)
	_cols.append_array(cols)
	for i in range(1, pts.size() - 1):
		_idx.append_array([n, n + i, n + i + 1])


## Franja entre dos filas de puntos emparejados.
func _franja(a: PackedVector2Array, b: PackedVector2Array, ca: Color, cb: Color) -> void:
	var n: int = _pts.size()
	for i in a.size():
		_pts.append(a[i])
		_pts.append(b[i])
		_cols.append(ca)
		_cols.append(cb)
		if i > 0:
			var k: int = n + i * 2
			_idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])


func _disco(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in 16:
		pts.append(c + Vector2.from_angle(TAU * i / 16.0) * r)
		cols.append(col)
	_abanico(pts, cols)


## Trazo de borde suave, con las esquinas en inglete.
func _trazo(pts: PackedVector2Array, col: Color, w: float) -> void:
	var filas: Array[PackedVector2Array] = []
	for d: float in [w * 0.5 + 0.7, maxf(w * 0.5 - 0.5, 0.2), -maxf(w * 0.5 - 0.5, 0.2), -w * 0.5 - 0.7]:
		filas.append(_paralela(pts, d, false))
	var nada := Color(col, 0.0)
	_franja(filas[0], filas[1], nada, col)
	_franja(filas[1], filas[2], col, col)
	_franja(filas[2], filas[3], col, nada)


## La misma línea desplazada `d` a un lado.
static func _paralela(pts: PackedVector2Array, d: float, cerrada: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n: int = pts.size()
	for i in n:
		var antes: Vector2 = pts[posmod(i - 1, n)] if i > 0 or cerrada else pts[i]
		var luego: Vector2 = pts[(i + 1) % n] if i < n - 1 or cerrada else pts[i]
		var n1: Vector2 = (pts[i] - antes).orthogonal().normalized()
		var n2: Vector2 = (luego - pts[i]).orthogonal().normalized()
		var m: Vector2 = (n1 + n2).normalized()
		var ref: Vector2 = n2 if n2 != Vector2.ZERO else n1
		out.append(pts[i] + m * d / maxf(m.dot(ref), 0.5))
	return out


## Extremidad: cápsula en un solo polígono.
func cap(a: Vector2, b: Vector2, ra: float, rb: float, col: Color) -> void:
	var d: Vector2 = b - a
	var borde: float = _engorde if outline_pass else 0.0
	if d.length_squared() < 0.01:
		_disco(a, maxf(ra, rb) + borde, outline if outline_pass else shade(col))
		return
	var ang: float = d.angle()
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in 12:
		var en_b: bool = i < 6
		var dir := Vector2.from_angle(ang - PI * 0.5 + PI * (i if en_b else i - 1) / 5.0)
		pts.append((b if en_b else a) + dir * ((rb if en_b else ra) + borde))
		cols.append(outline if outline_pass else lit(col, dir))
	_abanico(pts, cols)


func circ(p: Vector2, r: float, col: Color) -> void:
	if outline_pass:
		_disco(p, r + _engorde, outline)
		return
	_disco(p, r, lit(col, Vector2.ZERO))
	_disco(p - KEY_LIGHT * r * 0.18, r * 0.84, Color(lit(col, -KEY_LIGHT), 0.35))
	_disco(p + KEY_LIGHT * r * 0.26, r * 0.6, Color(lit(col, KEY_LIGHT), 0.25))


func poly(pts: PackedVector2Array, col: Color) -> void:
	if outline_pass:
		# solo asoma lo de fuera: el relleno tapa el resto
		var fuera: float = -1.0 if Geometry2D.is_polygon_clockwise(pts) else 1.0
		var filas: Array[PackedVector2Array] = []
		for d: float in [-0.5, 3.0, 4.2]:
			var f: PackedVector2Array = _paralela(pts, d * fuera, true)
			f.append(f[0])
			filas.append(f)
		_franja(filas[0], filas[1], outline, outline)
		_franja(filas[1], filas[2], outline, Color(outline, 0.0))
		return
	var ctr := Vector2.ZERO
	for v in pts:
		ctr += v
	ctr /= float(pts.size())
	var cols := PackedColorArray()
	for v in pts:
		cols.append(lit(col, (v - ctr).normalized()))
	_relleno(pts, cols)


func flat(pts: PackedVector2Array, col: Color) -> void:
	if outline_pass:
		return
	var cols := PackedColorArray()
	cols.resize(pts.size())
	cols.fill(shade(col))
	_relleno(pts, cols)


## Polígono cualquiera, también cóncavo.
func _relleno(pts: PackedVector2Array, cols: PackedColorArray) -> void:
	var n: int = _pts.size()
	_pts.append_array(pts)
	_cols.append_array(cols)
	for i in Geometry2D.triangulate_polygon(pts):
		_idx.append(n + i)


func line(a: Vector2, b: Vector2, col: Color, w: float = 2.0) -> void:
	if not outline_pass:
		_trazo(PackedVector2Array([a, b]), shade(col), w)


func draw_hand(h: Vector2, d: Vector2, r: float, col: Color) -> void:
	var n: Vector2 = d.orthogonal()
	if outline_pass:
		_disco(h + d * r * 0.3, r + 3.0, outline)
		return
	poly(PackedVector2Array([h - d * r * 0.6 + n * r * 0.75, h + d * r * 0.7 + n * r * 0.85, h + d * r * 1.25 + n * r * 0.2,
		h + d * r * 1.05 - n * r * 0.7, h - d * r * 0.5 - n * r * 0.8]), col)
	_trazo(PackedVector2Array([h + d * r * 0.1 - n * r * 0.55, h + d * r * 0.75 - n * r * 1.05]), lit(col.darkened(0.08), -n), r * 0.55)


func _draw_body() -> void:
	var c: Array = OFICIOS[oficio]
	var mono: Color = c[0]
	var P: Vector2 = J["pelvis"]
	_pierna(P, J["l_knee"], J["l_foot"], mono.darkened(0.38))
	_brazo(J["l_elbow"], J["l_hand"], mono.darkened(0.38))
	_torso(mono, c[1])
	_pierna(P, J["r_knee"], J["r_foot"], mono)
	_cabeza(c[2])
	_util()
	_brazo(J["r_elbow"], J["r_hand"], mono)
	if not outline_pass:
		_vuelca()


func _pierna(P: Vector2, R: Vector2, F: Vector2, col: Color) -> void:
	cap(P, R, 10.5, 8.5, col)
	cap(R, F - (F - R).normalized() * 6.0, 8.5, 7.5, col)
	poly(PackedVector2Array([F + Vector2(-8, -12), F + Vector2(6, -12), F + Vector2(15, -5), F + Vector2(16, 0), F + Vector2(-9, 0)]), Color("#1a1a1e"))
	if oficio in ["senalero", "bombero"]:
		var q: Vector2 = R.lerp(F, 0.62)
		line(q + Vector2(-7.5, 0), q + Vector2(7.5, 0), Color(0.86, 0.86, 0.72), 3.5)


func _brazo(E: Vector2, Mn: Vector2, col: Color) -> void:
	var Sh: Vector2 = J["shoulder"]
	cap(Sh, E, 8.8, 7.4, col)
	cap(E, Mn, 7.4, 6.0, col)
	draw_hand(Mn, (Mn - E).normalized(), 6.2, Color("#2a2a2c") if oficio != "tecnico" else PIEL)


func _torso(mono: Color, chaleco: Color) -> void:
	var P: Vector2 = J["pelvis"]
	var C: Vector2 = J["chest"]
	var up: Vector2 = J["up"]
	var fw: Vector2 = J["fwd"]
	var silueta := PackedVector2Array([P - fw * 12.0 - up * 5.0, P + fw * 12.0 - up * 5.0, P + fw * 12.5 + up * 20.0, C + fw * 15.0 - up * 14.0,
		C + fw * 11.0 + up * 3.0, C - fw * 9.0 + up * 4.0, C - fw * 14.5 - up * 11.0, P - fw * 12.5 + up * 22.0])
	poly(silueta, mono)
	if outline_pass:
		return
	if chaleco.a > 0.0:
		poly(PackedVector2Array([P - fw * 13.0 + up * 6.0, P + fw * 13.0 + up * 6.0, C + fw * 15.5 - up * 12.0, C + fw * 9.0 + up * 2.0, C - fw * 7.0 + up * 3.0, C - fw * 15.0 - up * 11.0]), chaleco)
		for k: float in [16.0, 28.0]:
			line(P - fw * 13.0 + up * k, P + fw * 13.0 + up * k, Color(0.9, 0.9, 0.76), 3.5)
	else:
		line(P - fw * 12.0 + up * 4.0, P + fw * 12.0 + up * 4.0, Color("#16181c"), 4.5)
		line(C + fw * 5.0, P + fw * 5.0 + up * 6.0, mono.darkened(0.4), 1.5)
		flat(PackedVector2Array([C + fw * 7.0 - up * 14.0, C + fw * 12.5 - up * 14.0, C + fw * 12.0 - up * 22.0, C + fw * 7.0 - up * 22.0]), mono.darkened(0.25))
	# contraluz del ocaso en la espalda y el hombro
	_trazo(PackedVector2Array([C - fw * 9.0 + up * 4.0, C - fw * 14.5 - up * 11.0, P - fw * 12.5 + up * 22.0]), Color(1.0, 0.6, 0.36, 0.4), 1.8)


func _cabeza(casco: Color) -> void:
	var H: Vector2 = J["head"]
	var hu: Vector2 = J["head_up"]
	var hf := Vector2(-hu.y, hu.x)
	var r: float = head_r
	cap(J["chest"], H - hu * r * 0.5, 5.5, 5.5, PIEL.darkened(0.2))
	poly(head_shape(H, hu, hf, r), PIEL)
	var P := func(x: float, y: float) -> Vector2: return H + hf * x * r + hu * y * r
	# visera baja: la cara queda en sombra, sin ojos ni boca
	flat(PackedVector2Array([P.call(-0.1, 0.45), P.call(0.98, 0.42), P.call(1.14, -0.1), P.call(0.98, -0.42), P.call(0.3, -0.3), P.call(0.0, 0.0)]), Color(0.1, 0.06, 0.08, 0.5))
	if oficio == "mecanico":
		poly(PackedVector2Array([P.call(-1.0, 0.2), P.call(-0.86, 0.8), P.call(-0.2, 1.12), P.call(0.55, 0.98), P.call(0.92, 0.5), P.call(1.5, 0.36), P.call(1.48, 0.22), P.call(0.8, 0.3)]), casco)
	else:
		poly(PackedVector2Array([P.call(-1.16, 0.18), P.call(-1.04, 0.86), P.call(-0.36, 1.3), P.call(0.42, 1.22), P.call(1.0, 0.72), P.call(1.4, 0.36), P.call(1.38, 0.22), P.call(0.6, 0.26)]), casco)
	# protector auditivo
	circ(P.call(-0.16, 0.02), r * 0.42, Color("#26282d"))
	line(P.call(-0.16, 0.3), P.call(-0.1, 1.2), Color("#26282d"), 3.0)
	if not outline_pass:
		_trazo(PackedVector2Array([P.call(-1.0, 0.2), P.call(-0.9, 0.8), P.call(-0.3, 1.18)]), Color(1.0, 0.62, 0.38, 0.45), 1.6)


func _util() -> void:
	if outline_pass or mano == "":
		return
	var Mn: Vector2 = J["r_hand"]
	var d: Vector2 = (Mn - (J["r_elbow"] as Vector2)).normalized()
	match mano:
		"tablilla":
			var n: Vector2 = d.orthogonal()
			flat(PackedVector2Array([Mn - n * 11.0 - d * 5.0, Mn + n * 11.0 - d * 5.0, Mn + n * 12.0 + d * 22.0, Mn - n * 10.0 + d * 22.0]), Color("#b9b2a2"))
			line(Mn - n * 5.0 - d * 5.0, Mn + n * 5.0 - d * 5.0, Color("#55524c"), 4.0)
		"taza":
			flat(PackedVector2Array([Mn + Vector2(2, -9), Mn + Vector2(13, -9), Mn + Vector2(12, 4), Mn + Vector2(3, 4)]), Color("#d8d2c4"))
		"linterna":
			line(Mn, Mn + d * 15.0, Color("#30333a"), 6.0)
			_haz(Mn + d * 15.0, d)
		"varillas":
			for m: String in ["l", "r"]:
				var h: Vector2 = J[m + "_hand"]
				var dv: Vector2 = (h - (J[m + "_elbow"] as Vector2)).normalized()
				line(h - dv * 5.0, h + dv * 5.0, Color("#26262a"), 6.0)
				_vuelca()   # el resplandor lleva textura: va entre dos mallas
				RigBase.mancha(self, h + dv * 20.0, 20.0, Color(1.0, 0.45, 0.12, 0.35))
				_trazo(PackedVector2Array([h + dv * 6.0, h + dv * 34.0]), Color(1.0, 0.5, 0.16), 6.0)
				_trazo(PackedVector2Array([h + dv * 8.0, h + dv * 32.0]), Color(1.0, 0.86, 0.62), 2.4)


## Haz corto de la linterna, en tres abanicos para que el borde no corte.
func _haz(p: Vector2, d: Vector2) -> void:
	for s: float in [0.3, 0.2, 0.1]:
		_abanico(PackedVector2Array([p, p + d.rotated(-s) * 120.0, p + d.rotated(s) * 120.0]),
			PackedColorArray([Color(1.0, 0.93, 0.76, 0.22), Color(1.0, 0.93, 0.76, 0.0), Color(1.0, 0.93, 0.76, 0.0)]))
