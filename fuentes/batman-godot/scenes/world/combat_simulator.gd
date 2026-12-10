class_name CombatSimulator
extends Node2D
## Simulador holográfico de la Batcueva (Capítulo 8 y Modo Libre).
## Proyecta rondas de sparring con mercenarios recreados en luz a partir de lo
## que Batman vio en Ace Chemicals. Combate real (combos, contraataques,
## esquivas y gadgets), sin riesgo: si la integridad cae por debajo del 30 %, la
## simulación se aborta y el traje se restablece.

signal round_started(n: int)
signal round_cleared(n: int)
signal finished(completed: bool)

const HALF_W := 520.0
const HOLO := Color(0.5, 0.88, 1.0, 0.78)

var level: ChapterLevel
var active: bool = false
var rounds_total: int = 2
var round_n: int = 0
var foes: Array = []
var _glow: float = 0.0
var _t: float = 0.0
var _next_round_t: float = -1.0
var _serial: int = 0


func _ready() -> void:
	z_index = -1


func start(n_rounds: int = 2) -> void:
	if active:
		return
	active = true
	rounds_total = n_rounds
	round_n = 0
	_next_round_t = 0.6
	AudioManager.play("scan_done", Vector2.INF, -6.0)


## Corta la simulación: los hologramas se desvanecen.
func stop(completed: bool = false) -> void:
	if not active:
		return
	active = false
	_next_round_t = -1.0
	for e in foes:
		if is_instance_valid(e):
			(e as Thug).dissolve()
			(e as Thug).get_tree().create_timer(0.8).timeout.connect((e as Thug).queue_free)
	foes.clear()
	if level != null and level.director != null:
		level.director.clear()
	finished.emit(completed)


func _spawn_round() -> void:
	round_n += 1
	var count: int = 2 + round_n
	for i in count:
		_serial += 1
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var x: float = global_position.x + side * (180.0 + 90.0 * float(i / 2))
		var e: Thug = level.enemy("holo_%d" % _serial, "", x, global_position.x - HALF_W, global_position.x + HALF_W, false, -int(side), "Holograma de mercenario")
		if round_n >= 2 and i == 0:
			e.weapon = "pipe"
			e.rig.weapon = "pipe"
		e.modulate = HOLO
		e.add_to_group("holo")
		e.barks = {}
		foes.append(e)
		e.call_deferred("go_combat", false)
	round_started.emit(round_n)
	AudioManager.play("zap", Vector2.INF, -10.0)


func _process(delta: float) -> void:
	_t += delta
	_glow = move_toward(_glow, 1.0 if active else 0.0, delta * 2.0)
	if active:
		if _next_round_t >= 0.0:
			_next_round_t -= delta
			if _next_round_t < 0.0:
				_spawn_round()
		elif not foes.is_empty():
			var all_down: bool = true
			for e in foes:
				if is_instance_valid(e) and not (e as Thug).is_down():
					all_down = false
				elif is_instance_valid(e) and (e as Thug).visible and (e as Thug).modulate.a > 0.99:
					(e as Thug).dissolve()
			if all_down:
				for e in foes:
					if is_instance_valid(e):
						(e as Thug).get_tree().create_timer(0.8).timeout.connect((e as Thug).queue_free)
				foes.clear()
				round_cleared.emit(round_n)
				AudioManager.play("scan_done", Vector2.INF, -4.0)
				if round_n >= rounds_total:
					active = false
					finished.emit(true)
				else:
					_next_round_t = 1.4
		# sin riesgo: por debajo del 30 % la simulación se aborta
		if active and GameState.health < int(GameState.max_health * 0.3):
			GameState.heal_full()
			stop(false)
	if _glow > 0.0 or int(_t * 4.0) % 2 == 0:
		queue_redraw()


func _draw() -> void:
	# plataforma circular con proyectores
	draw_rect(Rect2(-HALF_W - 40, -20, 2 * HALF_W + 80, 20), Color("#11161d"))
	draw_line(Vector2(-HALF_W - 40, -20), Vector2(HALF_W + 40, -20), Color(0.4, 0.75, 1.0, 0.25 + 0.4 * _glow), 2.0)
	var ring := PackedVector2Array()
	for i in 33:
		var a: float = TAU * float(i) / 32.0
		ring.append(Vector2(cos(a) * HALF_W, -10.0 + sin(a) * 12.0))
	draw_polyline(ring, Color(0.4, 0.8, 1.0, 0.2 + 0.5 * _glow), 2.0)
	for sx in [-1.0, 1.0]:
		var p := Vector2(sx * (HALF_W + 20.0), -20)
		draw_rect(Rect2(p - Vector2(16, 120), Vector2(32, 120)), Color("#1a2029"))
		draw_circle(p + Vector2(0, -126), 10.0, Color(0.4, 0.8, 1.0, 0.35 + 0.6 * _glow))
		if _glow > 0.05:
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -126), p + Vector2(-sx * HALF_W * 0.9, -360), p + Vector2(-sx * HALF_W * 0.9, -20)]), Color(0.4, 0.8, 1.0, 0.04 * _glow))
	# rejilla holográfica
	if _glow > 0.05:
		var k: float = fposmod(_t * 0.5, 1.0)
		for i in 6:
			var y: float = -20.0 - fposmod(float(i) / 6.0 + k, 1.0) * 320.0
			draw_line(Vector2(-HALF_W, y), Vector2(HALF_W, y), Color(0.4, 0.8, 1.0, 0.06 * _glow), 1.0)
	draw_string(UIKit.mono_font(), Vector2(-HALF_W, -150), "SIMULADOR · SPARRING", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.56, 0.7, 0.77, 0.6))
