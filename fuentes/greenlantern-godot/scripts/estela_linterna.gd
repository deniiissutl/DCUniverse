class_name EstelaLinterna
extends Node2D
## Estela de luz de un Linterna en vuelo (Sinestro abriendo camino en el
## Capítulo 4). Sustituye a la tira de segmentos sueltos: una sola cinta
## continua (Line2D) con la forma suavizada, que se afina y se apaga hacia la
## cola, un núcleo claro encima y chispas que se quedan atrás (GPUParticles2D).
##
## Textura opcional: si existe `TEXTURA_DEFECTO` (hecha fuera, ver
## docs/gemini_assets_cap4.md) se estira a lo largo de la cinta; también se
## puede asignar por código o en el inspector con `textura`.

const TEXTURA_DEFECTO := "res://assets/art/fx/estela_sinestro.png"
const CHISPA := "res://assets/art/glow.png"
## Distancia (px) más allá de los pies a la que nace la estela.
const PIES_MARGEN := 4.0

## Personaje al que sigue (Actor con wx, wz y alt).
var target: Node2D
## Textura a lo largo de la cinta (null: solo color y degradado).
@export var textura: Texture2D
@export var color_halo := Color(0.35, 1.0, 0.55)
@export var color_nucleo := Color(0.88, 1.0, 0.92)
@export var ancho: float = 30.0
## Longitud de la cola en puntos y separación mínima entre puntos (px).
@export var puntos: int = 28
@export var paso: float = 14.0
## Altura mínima para que se vea (en el suelo no deja estela).
@export var alt_min: float = 60.0
## Zona de vuelo: la estela solo existe mientras esto devuelve true (en el
## Capítulo 4, el tramo de vuelo guiado tras Sinestro). Al salir se apaga en
## `CORTE` segundos y se borra la cola entera; al volver a entrar nace de nuevo
## desde los pies, sin arrastrar puntos viejos. Sin Callable: siempre activa.
var zona: Callable
const CORTE := 0.25

var _halo: Line2D
var _nucleo: Line2D
var _chispas: GPUParticles2D
var _cola: PackedVector2Array = PackedVector2Array()
var _cabeza := Vector2.ZERO
var _vis: float = 0.0


func _ready() -> void:
	z_index = 2900
	if textura == null and ResourceLoader.exists(TEXTURA_DEFECTO):
		textura = load(TEXTURA_DEFECTO)
	var aditivo := CanvasItemMaterial.new()
	aditivo.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo = _linea(ancho, color_halo, 0.55)
	_halo.material = aditivo
	if textura != null:
		_halo.texture = textura
		_halo.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	_nucleo = _linea(ancho * 0.28, color_nucleo, 0.85)
	_nucleo.material = aditivo
	add_child(_halo)
	add_child(_nucleo)
	# las chispas se omiten en el perfil de rendimiento bajo
	if Game.perf() < 2:
		_chispas = _crear_chispas(aditivo)
		add_child(_chispas)


## Cinta con extremos redondeados, más ancha en la cabeza y afilada en la cola,
## y con el alfa en degradado de la cabeza (opaca) a la cola (transparente).
func _linea(w: float, col: Color, a: float) -> Line2D:
	var l := Line2D.new()
	l.width = w
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	l.antialiased = true
	l.round_precision = 8
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 1.0))
	curva.add_point(Vector2(0.25, 0.8))
	curva.add_point(Vector2(1.0, 0.0))
	l.width_curve = curva
	var g := Gradient.new()
	g.set_color(0, Color(col, a))
	g.set_color(1, Color(col, 0.0))
	g.add_point(0.35, Color(col, a * 0.55))
	l.gradient = g
	return l


func _crear_chispas(mat: CanvasItemMaterial) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.amount = 36
	p.emitting = false
	p.lifetime = 0.7
	p.local_coords = false
	p.material = mat
	if ResourceLoader.exists(CHISPA):
		p.texture = load(CHISPA)
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 14.0
	m.direction = Vector3(-1, 0, 0)
	m.spread = 35.0
	m.initial_velocity_min = 40.0
	m.initial_velocity_max = 140.0
	m.gravity = Vector3.ZERO
	m.damping_min = 60.0
	m.damping_max = 120.0
	# el PNG del brillo es grande: chispas de unos pocos píxeles
	m.scale_min = 0.025
	m.scale_max = 0.06
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 1.0))
	sc.add_point(Vector2(1.0, 0.0))
	var sct := CurveTexture.new()
	sct.curve = sc
	m.scale_curve = sct
	var g := Gradient.new()
	g.set_color(0, Color(color_nucleo, 0.9))
	g.set_color(1, Color(color_halo, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	return p


func _process(delta: float) -> void:
	if not is_instance_valid(target):
		queue_free()
		return
	var alt: float = float(target.get("alt"))
	var dentro: bool = alt >= alt_min and (not zona.is_valid() or bool(zona.call()))
	if not dentro:
		_apagar(delta)
		return
	visible = true
	var objetivo: Vector2 = _bajo_los_pies()
	# la cabeza va pegada a los pies (sin retraso: a la velocidad del vuelo
	# guiado se despegaría); la cola solo añade un punto cada `paso` píxeles y
	# la curva la suaviza _suavizar
	_cabeza = objetivo
	if _cola.is_empty() or _cola[0].distance_to(_cabeza) >= paso:
		_cola.insert(0, _cabeza)
		if _cola.size() > puntos:
			_cola.resize(puntos)
	_vis = move_toward(_vis, 1.0, delta * 3.0)
	modulate.a = _vis
	var pts: PackedVector2Array = _suavizar(_cola)
	_halo.points = pts
	_nucleo.points = pts
	if _chispas != null:
		_chispas.global_position = to_global(_cabeza)
		_chispas.emitting = _vis > 0.5


## Fuera de la zona: corta las chispas en seco y funde la cinta; al llegar a
## cero se borra la cola y el nodo queda oculto (sin colas residuales).
func _apagar(delta: float) -> void:
	if _chispas != null and _chispas.emitting:
		_chispas.emitting = false
	if not visible:
		return
	_vis = move_toward(_vis, 0.0, delta / CORTE)
	modulate.a = _vis
	if _vis <= 0.0:
		_cola.clear()
		_halo.clear_points()
		_nucleo.clear_points()
		visible = false


## ¿Está la estela a la vista ahora mismo? (para las pruebas)
func activa() -> bool:
	return visible and _vis > 0.0


## Punto de salida de la estela: justo bajo los pies del personaje (punto medio
## de los dos pies del rig, un poco más allá en la dirección de las piernas).
## Sin rig, el centro del cuerpo como antes.
func _bajo_los_pies() -> Vector2:
	var rig: Variant = target.get("rig")
	if rig is RigBase and (rig as RigBase).is_inside_tree():
		var r: RigBase = rig
		var pies: Vector2 = (r.joint_global("l_foot") + r.joint_global("r_foot")) * 0.5
		var pierna: Vector2 = pies - r.joint_global("pelvis")
		if pierna.length() > 1.0:
			pies += pierna.normalized() * PIES_MARGEN
		return to_local(pies)
	return Vector2(float(target.get("wx")), Actor.FLOOR_Y + float(target.get("wz")) - float(target.get("alt")) - 100.0)


## Cabeza viva + cola, pasada por un Catmull-Rom (3 subdivisiones por tramo)
## para que la curva sea continua y no se vean quiebros entre puntos.
func _suavizar(src: PackedVector2Array) -> PackedVector2Array:
	var p := PackedVector2Array([_cabeza])
	p.append_array(src)
	if p.size() < 3:
		return p
	var out := PackedVector2Array()
	for i in p.size() - 1:
		var p0: Vector2 = p[maxi(i - 1, 0)]
		var p1: Vector2 = p[i]
		var p2: Vector2 = p[i + 1]
		var p3: Vector2 = p[mini(i + 2, p.size() - 1)]
		for s in 3:
			var t: float = float(s) / 3.0
			var t2: float = t * t
			var t3: float = t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(p[p.size() - 1])
	return out
