class_name Viaje
extends RefCounted
## Transición entre planetas, común a toda la campaña (nació en el cierre del Capítulo 5).
##   despegar   · salida: Hal despega, la cámara sube y funde a negro
##   rumbo_a    · viaje: Hal cruza el espacio hacia el planeta mientras hablan; la cámara abre
##                hasta encuadrarlo entero, Hal se pierde en él y cierra a negro. Con la pantalla
##                en negro monta lo siguiente y abre: nunca se ve el cambio de escenario
## Un planeta nuevo es una entrada en `PLANETAS`. Guía de uso: docs/ARQUITECTURA_SISTEMAS.md.
##
## Audio: aquí no suena nada propio. La música y el ambiente son los de cada fase
## (`MapaMusical.FASES`), así que no se arranca dos veces la misma pista.

## cielo: el de `ChapterBase.sky` · tono: tinte del disco · halo: atmósfera · luz: ciudades de
## la cara nocturna (alfa 0 = sin ciudades). El disco es verde de origen: para llevarlo a un
## color cálido, el rojo del tinte pasa de 1.
const PLANETAS := {
	"oa": {"cielo": "space", "tono": Color(0.85, 1.0, 0.92), "halo": Color(0.3, 1.0, 0.55), "luz": Color(0.6, 1.0, 0.75)},
	"korugar": {"cielo": "korugar_space", "tono": Color(1.0, 0.5, 0.42), "halo": Color(1.0, 0.35, 0.28), "luz": Color(1.0, 0.78, 0.5)},
	"qward": {"cielo": "space", "tono": Color(3.4, 0.85, 0.3), "halo": Color(1.0, 0.75, 0.2), "luz": Color(1.0, 0.95, 0.6)},
}

const SALIDA := Vector2(780.0, 330.0)      # Hal al empezar (x, altura)
const TOPE_X := 1400.0                     # con diálogos largos, Hal no llega a pisar el planeta
const PLANETA := Vector2(1980.0, -330.0)   # centro del disco (x, y desde el suelo)
const RADIO := 400.0
const PLANO_VIAJE := Vector3(1120.0, 440.0, 1.0)      # x, y, zoom
const PLANO_PLANETA := Vector3(1560.0, 400.0, 0.62)
const GIRO := 1.25


## Salida del escenario actual. `entonces` (por defecto, la fase siguiente) se monta en negro.
static func despegar(level: ChapterBase, entonces: Callable = Callable()) -> void:
	level.leave("fly", "", entonces)


## Viaje completo hasta `planeta` (clave de `PLANETAS`). Se llama desde la `_ph_` de una fase
## propia del viaje, sin montar antes ningún escenario.
##   dialogo    pasos de `Cinematic` que se oyen por el camino
##   al_llegar  monta el destino, una sola vez y en negro (por defecto, la fase siguiente);
##              si lo que hace es cerrar el capítulo, la pantalla se queda en negro
##   rotulo     nombre del lugar, sobre el negro, antes de abrir
static func rumbo_a(level: ChapterBase, planeta: String, dialogo: Array = [], al_llegar: Callable = Callable(), rotulo: String = "") -> Trayecto:
	if not PLANETAS.has(planeta):
		push_error("Viaje: planeta desconocido «%s»" % planeta)
		planeta = "oa"
	var datos: Dictionary = PLANETAS[planeta]
	level.goal("", Callable(), Callable())   # lo que quedara a medias no sigue durante el viaje
	level.stage(String(datos["cielo"]), 4000.0, SALIDA.x, 150.0)
	level.set_bg_visible(ChapterBase.BG_PLANET, false)
	level.decor(Trazos.new(), 0.0, -61)
	var mundo := Mundo.new()
	mundo.tono = datos["tono"]
	mundo.halo = datos["halo"]
	mundo.luz = datos["luz"]
	level.decor(mundo, PLANETA.x, -62)
	mundo.position.y += PLANETA.y
	var t := Trayecto.new()
	t.level = level
	t.planeta = planeta
	t.al_llegar = al_llegar if al_llegar.is_valid() else level.next_phase
	t.rotulo = rotulo
	level.decor(t, 0.0)
	t.empezar(dialogo)
	return t


## Lleva a Hal y la cámara durante el viaje. Es decorado de la fase: si se salta a otra a mitad
## de camino, `clear_stage` lo libera, no se monta el destino y el telón se retira solo.
class Trayecto extends Node2D:
	const CIERRE := 2.0
	const CIERRE_SALTADO := 0.15   # cabe en el fundido de `Cinematic.skip`
	const ESPERA := 0.35
	const APERTURA := 1.0

	var level: ChapterBase
	var planeta: String = ""
	var al_llegar: Callable
	var rotulo: String = ""
	var telon: Telon
	var _alejandose: bool = false
	var _entregado: bool = false
	var _t: float = 0.0

	func empezar(dialogo: Array) -> void:
		telon = Telon.new()
		level.add_child(telon)
		var hal: Hal = level.hal
		hal.alt = SALIDA.y
		hal.state = "cutscene"
		hal.rot_escena = GIRO
		hal.rig.set_pose(Hal.POSES["fly"], 12.0)
		hal.rig.snap_pose()
		hal.rig.root_rot = GIRO
		# encuadre puesto desde el primer fotograma: la cámara no llega arrastrándose
		level._cam_y = PLANO_VIAJE.y
		level._cam_zoom = PLANO_VIAJE.z
		level.cam.position = Vector2(PLANO_VIAJE.x, PLANO_VIAJE.y)
		level.cam.reset_smoothing()
		var pasos: Array = [["cam", PLANO_VIAJE.x, PLANO_VIAJE.y, PLANO_VIAJE.z, 6.0], ["wait", 1.6]]
		pasos.append_array(dialogo if not dialogo.is_empty() else [["wait", 1.4]])
		pasos.append_array([
			["call", _se_aleja],
			["cam", PLANO_PLANETA.x, PLANO_PLANETA.y, PLANO_PLANETA.z, 0.45],
			["wait", 3.6],
			["call", telon.cerrar.bind(CIERRE)],
			["wait", CIERRE + 0.4],
		])
		level.cine.play(pasos, _llegar)

	func _process(delta: float) -> void:
		if _alejandose or _entregado:
			return
		_t += delta
		var hal: Hal = level.hal
		hal.wx += 16.0 * clampf((TOPE_X - hal.wx) / 100.0, 0.0, 1.0) * delta
		hal.alt = SALIDA.y + sin(_t * 1.3) * 10.0

	## Hal se pierde en el planeta mientras la cámara se queda atrás. Encoge al ritmo al que
	## avanza: aún se le ve al alcanzar el disco, salga de donde salga.
	func _se_aleja() -> void:
		_alejandose = true
		level._kill_hal_tween()
		var tw := level.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		level._hal_tw = tw
		tw.tween_property(level.hal, "wx", 1900.0, 4.6)
		tw.tween_property(level.hal, "alt", 470.0, 4.6)
		tw.tween_property(level.hal.rig, "scale", Vector2(0.06, 0.06), 4.6)

	## Fin de la cinemática. Si se saltó, el telón aún no está cerrado: se cierra primero.
	func _llegar() -> void:
		level._blacking = true
		level.lock_input(CIERRE_SALTADO + 0.2)
		if telon.cerrado():
			_entregar()
			return
		telon.cerrar(CIERRE_SALTADO)
		create_tween().tween_callback(_entregar).set_delay(CIERRE_SALTADO + 0.02)

	func _entregar() -> void:
		if _entregado or is_queued_for_deletion():
			return
		_entregado = true
		level._blacking = false
		al_llegar.call()
		if level._end_card != null or level.finished:
			return
		var espera: float = ESPERA if rotulo == "" else 1.4   # el rótulo, entero y sobre negro
		level.lock_input(espera + APERTURA * 0.6)
		if rotulo != "":
			level._caption(rotulo, espera)
		telon.abrir(espera, APERTURA)

	func _exit_tree() -> void:
		if _entregado:
			return
		level._blacking = false
		if is_instance_valid(telon) and telon.is_inside_tree() and not telon.is_queued_for_deletion():
			telon.abrir(0.0, 0.3)


## Negro a pantalla completa. No es decorado: sobrevive al cambio de escenario y se libera al
## abrirse. Tapa la escena y el HUD, y queda por debajo de la pausa y de las cartelas (capa 40).
class Telon extends CanvasLayer:
	var _negro := ColorRect.new()
	var _tw: Tween = null

	func _init() -> void:
		layer = 39
		_negro.color = Color(0, 0, 0, 0)
		_negro.set_anchors_preset(Control.PRESET_FULL_RECT)
		_negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_negro)

	func opacidad() -> float:
		return _negro.color.a

	func cerrado() -> bool:
		return _negro.color.a >= 0.999

	func cerrar(t: float) -> void:
		_nuevo().tween_property(_negro, "color:a", 1.0, t)

	func abrir(espera: float, t: float) -> void:
		var tw := _nuevo()
		tw.tween_interval(espera)
		tw.tween_property(_negro, "color:a", 0.0, t)
		tw.tween_callback(queue_free)

	func _nuevo() -> Tween:
		if _tw != null:
			_tw.kill()
		_tw = create_tween()
		return _tw


## Planeta lejano con atmósfera.
class Mundo extends Node2D:
	const TEX := preload("res://assets/art/planeta.png")
	var tono := Color.WHITE
	var halo := Color.WHITE
	var luz := Color.WHITE
	var radio: float = RADIO
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		RigBase.mancha(self, Vector2.ZERO, radio * 1.75, Color(halo, 0.34 + 0.03 * sin(_t * 0.8)))
		draw_texture_rect(TEX, Rect2(-Vector2(radio, radio) * 1.05, Vector2(radio, radio) * 2.1), false, tono)
		if luz.a <= 0.0:
			return
		# ciudades en la cara nocturna
		var g := RandomNumberGenerator.new()
		g.seed = 1417
		for i in 46:
			var a: float = g.randf_range(-0.9, 1.1)
			var r: float = radio * g.randf_range(0.35, 0.86)
			var p := Vector2(cos(a), sin(a)) * r
			draw_circle(p, g.randf_range(1.4, 3.2), Color(luz, 0.35 + 0.3 * sin(_t * 1.5 + i)))


## Trazos de luz que pasan: velocidad de crucero.
class Trazos extends Node2D:
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var cx: float = get_viewport().get_camera_2d().get_screen_center_position().x
		for i in (16 if Game.perf() >= 2 else 34):
			var v: float = 500.0 + float((i * 137) % 900)
			var x: float = cx + 1500.0 - fposmod(t * v + i * 311.0, 3000.0)
			var y: float = -900.0 + float((i * 263) % 1300)
			draw_line(Vector2(x, y), Vector2(x + v * 0.12, y), Color(0.8, 0.95, 1.0, 0.05 + v * 0.00016), 2.0, true)
