extends ChapterLevel
## CAPÍTULO 5 · ACTO 5A — INTRUSIÓN EN LA RED WAYNETECH (LA BATCUEVA, 01:15 HRS).
## Tres noches después del pacto con Jim Gordon, Edward Nygma vulnera una
## terminal secundaria de WayneTech, salta a la Batcomputadora por el enlace de
## la contabilidad fantasma de Lucius Fox y deja un acertijo cifrado en verde
## mientras rastrea los movimientos financieros de Bruce Wayne.
##   1. Aislar la Batcomputadora: la Visión Detective revela el cable de fibra
##      hasta el servidor aislado, en una cornisa de la cueva (Batgarra).
##   2. Triangulación: sintoniza la señal de Enygma en tres repetidores de
##      Gotham antes de que termine de rastrear las cuentas de Bruce Wayne.
##   3. Descifrado: gira la rueda de cifrado hasta leer el acertijo y deduce el
##      lugar. Bruce y Alfred analizan el patrón del ataque y sale hacia el museo.

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const GREEN := Color("#00FF66")
const RED := Color("#DC2626")
const CaveScript := preload("res://scenes/chapters/chapter2_batcave_wounded.gd")

const COMPUTER_X := 1900.0
const LEDGE_X := 2780.0
const LEDGE_Y := -540.0
const CAR_X := 430.0
const LEVEL_R := 3300.0

var stage: int = 0   # 0 intro · 1 aislar · 2 triangular · 3 deducción · 4 salida
var alfred: StoryActor
var computer: Batcomputer
var breaker: ServerBreaker
var terminal: StoryPoint
var trace_ui: TraceUI
var _checkpoint := Vector2(COMPUTER_X - 260.0, 0)


func _ready() -> void:
	area_name = "LA BATCUEVA · MANSIÓN WAYNE"
	setup_base(-100.0, LEVEL_R, Color(0.42, 0.47, 0.58))
	build_storm_sky(Vector2(0.5, -0.5))
	var cave := CaveScript.CaveArt.new()
	cave.position = Vector2(-200.0, 0)
	world.add_child(cave)
	var cave2 := CaveScript.CaveArt.new()
	cave2.position = Vector2(4200.0, 0)
	cave2.scale = Vector2(-1, 1)
	world.add_child(cave2)
	build_ground(Color("#161a20"), Color("#020305"), false)
	_build_cave()
	build_player("batman", _checkpoint)
	player.armor_mul = 0.6
	camera.limit_top = -1300
	add_snow(70, Color(0.7, 0.78, 0.9, 0.12), -3, 0.6)   # polvo en suspensión bajo los focos
	build_ui()
	GameState.usable_gadgets = ["disco", "humo"]
	GameState.gadget_index = 0
	AudioManager.set_rain(false)
	AudioManager.set_music_state("tension")
	if int(GameState.flags.get("ch5a_cp", 0)) >= 2:
		_quick_start()
	else:
		_play_intro()


# =================================================================== escenario

func _build_cave() -> void:
	# el Batmóvil aparcado en la plataforma de entrada
	var car := CaveCar.new()
	car.position = Vector2(CAR_X, 0)
	world.add_child(car)
	# la Batcomputadora: plataforma metálica con siete monitores
	computer = Batcomputer.new()
	computer.position = Vector2(COMPUTER_X, 0)
	world.add_child(computer)
	var lamp := WorldPieces.lamp(world, COMPUTER_X - 40.0, -520, 560.0, true)
	lamp.color = Color(0.75, 0.85, 1.0)
	# cornisa del servidor aislado (se sube con la Batgarra)
	WorldPieces.platform(world, LEDGE_X - 160.0, LEDGE_Y, 360.0, "metal")
	WorldPieces.hook(world, LEDGE_X - 120.0, LEDGE_Y)
	WorldPieces.hook(world, LEDGE_X + 150.0, LEDGE_Y)
	WorldPieces.platform(world, 1180.0, -300.0, 260.0, "metal")
	WorldPieces.hook(world, 1240.0, -300.0)
	breaker = ServerBreaker.new()
	breaker.position = Vector2(LEDGE_X + 40.0, LEDGE_Y)
	breaker.enabled = false
	breaker.cable = PackedVector2Array([Vector2(COMPUTER_X + 150.0, -30), Vector2(LEDGE_X - 60.0, -8), Vector2(LEDGE_X - 40.0, LEDGE_Y + 30.0),
		Vector2(LEDGE_X + 40.0, LEDGE_Y - 20.0)])
	breaker.used.connect(_on_isolated)
	world.add_child(breaker)
	terminal = StoryPoint.new()
	terminal.label = "Rastrear la señal de Enygma"
	terminal.position = Vector2(COMPUTER_X, 0)
	terminal.reach = 170.0
	terminal.enabled = false
	terminal.marker_offset = Vector2(0, -330)
	terminal.used.connect(_open_trace)
	world.add_child(terminal)
	alfred = actor("alfred", Vector2(COMPUTER_X - 420.0, 0), 1)
	alfred.set_pose("upright")


# =================================================================== guion

func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	player.global_position = Vector2(COMPUTER_X - 90.0, 0)
	player.facing = 1
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(COMPUTER_X - 150.0, -420.0), 0.62)
	C.caption("LA BATCUEVA · MANSIÓN WAYNE", "01:15 HRS · Tres noches después del pacto")
	await C.fade_in(2.4)
	await C.camera_to(Vector2(COMPUTER_X - 60.0, -260.0), 0.9, 2.6)
	await C.line("ALFRED_CUEVA", "Té, señor. Y el informe del teniente Gordon, que lleva tres noches mirando como si fuera a confesar algo.", "neutral")
	await C.line("BATMAN_TRAJE", "Doce detenciones anuladas en un año. Las mismas tres firmas en cada una. Cobblepot no compró a un sargento: compró la comisaría.", "analiza")
	await C.line("ALFRED_CUEVA", "Y mientras tanto, el señor Fox sigue escondiendo sus juguetes entre las partidas de Ciencias Aplicadas. Espero que nadie lea esas cuentas con lupa.", "sarcastico")
	# el ataque: los monitores se tiñen de verde
	C.sfx("hack", -2.0)
	computer.hacked = 1.0
	C.shake(3.0, 0.3)
	await C.wait(0.6)
	C.sfx("zap", -6.0)
	await C.camera_to(Vector2(COMPUTER_X, -380.0), 1.05, 1.4)
	await C.line("ENYGMA_TV", "Buenas noches, Gotham. O buenos días, según lo poco que duermas. ¿Sabes qué tienen en común una terminal secundaria de WayneTech y un niño rico?", "sonrisa")
	await C.line("ENYGMA_TV", "Que los dos creen que nadie los está mirando.", "sonrisa")
	await C.line("BATMAN_TRAJE", "Alfred. ¿De dónde sale esto?", "serio")
	await C.line("ALFRED_CUEVA", "De Torre Wayne, señor: una terminal de mantenimiento de la planta 52. Ha saltado por el enlace que usa el señor Fox para la contabilidad fantasma.", "preocupado")
	await C.line("ENYGMA_TV", "Te he dejado un regalo en pantalla. Cifrado, por supuesto: no le hablo a cualquiera. Mientras lo piensas, yo repasaré las cuentas de Bruce Wayne. Tantos ceros… y tan bien escondidos.", "sonrisa")
	C.sfx("type", -6.0)
	await C.line("VISOR", "RASTREO EXTERNO ACTIVO · CUENTAS DE EMPRESAS WAYNE · CIENCIAS APLICADAS", "neutral")
	await C.line("BATMAN_TRAJE", "Está siguiendo el dinero del traje y del Batmóvil. Si llega al final, llega a la cueva.", "ira")
	await C.line("ALFRED_CUEVA", "Entonces córtele el paso. El servidor aislado está en la cornisa del fondo: la fibra va por debajo de la roca, no la verá a simple vista.", "preocupado")
	C.hide_dialogue()
	await C.camera_to(Vector2(LEDGE_X - 100.0, -420.0), 0.75, 1.8)
	await C.wait(0.5)
	await C.camera_to(player.global_position + Vector2(160, -170), 1.05, 1.4)
	await C.end()
	busy = false
	_start_isolation()


func _start_isolation() -> void:
	stage = 1
	breaker.enabled = true
	computer.trace_on = true
	AudioManager.set_music_state("tension")
	MissionManager.set_objective("Intrusión en la red", "Aísla la Batcomputadora: sigue la fibra hasta el servidor aislado")
	hud.hint("%s Visión Detective · %s Batgarra" % [InputSetup.label_for("detective"), InputSetup.label_for("grapple")])
	_save_cp(1)


func _on_isolated() -> void:
	if stage != 1:
		return
	MissionManager.complete_current()
	AudioManager.play("scan_done", Vector2.INF, -4.0)
	computer.isolated = true
	computer.hacked = 0.55
	flash_sky(0.0)
	DialogueManager.say("ALFRED", "Batcomputadora aislada. Ya no puede entrar más… pero el rastreo que lanzó sigue corriendo desde fuera. Tiene que encontrarle antes de que él le encuentre a usted.")
	_start_trace_stage()


func _start_trace_stage() -> void:
	stage = 2
	_checkpoint = Vector2(COMPUTER_X - 160.0, 0)
	terminal.enabled = true
	terminal.done = false
	MissionManager.set_objective("Intrusión en la red", "Triangula la señal de Enygma desde la Batcomputadora")
	_save_cp(2)


## Continuar la partida con la cueva ya aislada.
func _quick_start() -> void:
	breaker.enabled = false
	breaker.done = true
	computer.hacked = 0.55
	computer.isolated = true
	computer.trace_on = true
	player.global_position = Vector2(COMPUTER_X - 160.0, 0)
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("PUNTO DE CONTROL · BATCOMPUTADORA AISLADA")
	_start_trace_stage()


func _open_trace() -> void:
	if stage != 2 or trace_ui != null:
		return
	busy = true
	player.lock(true)
	var layer := CanvasLayer.new()
	layer.layer = 45
	add_ui(layer)
	trace_ui = TraceUI.new()
	trace_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(trace_ui)
	trace_ui.traced.connect(_on_traced)
	trace_ui.relay_locked.connect(func(n: int) -> void:
		AudioManager.play("scan_done", Vector2.INF, -6.0)
		if n == 1:
			DialogueManager.say("ALFRED", "Primer repetidor: Torre Wayne. Era de esperar.")
		elif n == 2:
			DialogueManager.say("ALFRED", "El segundo está en el puente de la calle Grant. Se está acercando al centro, señor."))
	trace_ui.decoded.connect(_on_decoded)
	MissionManager.update_detail("Sintoniza la señal en los tres repetidores antes de que termine el rastreo")


func _on_traced() -> void:
	# Enygma termina de rastrear un tramo de las cuentas: el triangulado se pierde
	AudioManager.play("alarm", Vector2.INF, -10.0)
	DialogueManager.say("ENYGMA", "¿Demasiado lento? Acabo de leer otro trimestre entero. Vuelve a empezar, detective.")
	DialogueManager.say("ALFRED", "Ha cambiado la ruta de la señal. Hay que volver a fijar los repetidores, señor. Más deprisa, si es tan amable.")


func _on_decoded() -> void:
	var t := trace_ui.create_tween()
	t.tween_property(trace_ui, "modulate:a", 0.0, 0.5)
	await t.finished
	trace_ui.get_parent().queue_free()
	trace_ui = null
	stage = 3
	computer.hacked = 0.3
	hud.show_deduction(
		"DEDUCCIÓN · El acertijo apunta al Distrito Cultural. ¿Qué lugar describe?",
		PackedStringArray([
			"El Ayuntamiento de Gotham: archivos antiguos tras el cristal y un reloj que nadie mira.",
			"El Museo de Gotham: aviones que ya no vuelan, huesos sin carne y el pasado en vitrinas.",
			"El Observatorio de Robinson Park: cristal, alas mecánicas y estrellas muertas.",
		]),
		1,
		_on_deduction)


var _tries: int = 0


func _on_deduction(correct: bool) -> void:
	_tries += 1
	if not correct:
		hud.show_analysis("No encaja", "Relee el acertijo: alas que no vuelan, huesos sin carne y un pasado guardado tras el cristal.")
		get_tree().create_timer(2.6).timeout.connect(_on_decoded_retry)
		return
	GameState.add_intelligence(2 if _tries == 1 else 1)
	GameState.flags["ch5_acertijo"] = true
	MissionManager.complete_current()
	_play_closing()


func _on_decoded_retry() -> void:
	hud.show_deduction(
		"DEDUCCIÓN · El acertijo apunta al Distrito Cultural. ¿Qué lugar describe?",
		PackedStringArray([
			"El Ayuntamiento de Gotham: archivos antiguos tras el cristal y un reloj que nadie mira.",
			"El Museo de Gotham: aviones que ya no vuelan, huesos sin carne y el pasado en vitrinas.",
			"El Observatorio de Robinson Park: cristal, alas mecánicas y estrellas muertas.",
		]),
		1,
		_on_deduction)


func _play_closing() -> void:
	stage = 4
	var C = CinematicManager
	busy = true
	await C.begin(camera, player)
	player.lock(false)
	player.global_position = Vector2(COMPUTER_X - 90.0, 0)
	player.facing = 1
	alfred.teleport(COMPUTER_X - 260.0)
	alfred.face(1)
	await C.camera_to(Vector2(COMPUTER_X - 120.0, -300.0), 1.0, 1.6)
	await C.line("BATMAN_TRAJE", "El Museo de Gotham. La señal sale del ala este: la exposición de aviación y la sala de los fósiles.", "analiza")
	await C.line("ALFRED_CUEVA", "Un acertijo, un rastreo y una invitación. Para ser un ladrón, se le da francamente mal pasar desapercibido.", "sarcastico")
	await C.line("BATMAN_TRAJE", "No es un ladrón. No ha robado un dólar: ha leído cada cuenta y ha dejado su firma en cada pantalla.", "analiza")
	await C.line("BATMAN_TRAJE", "Las intrusiones caen siempre a la hora en punto, siempre por el camino más difícil, y siempre terminan con una pregunta. Quiere que alguien vea lo listo que es.", "analiza")
	await C.line("ALFRED_CUEVA", "Un narcisista con un módem. Lo peor de los dos mundos. ¿Y si lo que ha visto en las cuentas le basta para atar cabos?", "preocupado")
	await C.line("BATMAN_TRAJE", "Entonces necesito saber qué ha visto antes de que se lo cuente a alguien.", "serio")
	await C.line("ALFRED_CUEVA", "Hay mercenarios en la frecuencia del museo y el sistema de seguridad lleva una hora haciendo cosas que ningún museo hace. Tenga cuidado con las vitrinas: él lo tendrá.", "neutral")
	C.hide_dialogue()
	computer.hacked = 1.0
	C.sfx("hack", -6.0)
	await C.line("ENYGMA_TV", "¿Lo has resuelto? Vaya, vaya. Te espero en el museo. Ven solo… aunque tú siempre vienes solo, ¿verdad?", "sonrisa")
	computer.hacked = 0.0
	C.hide_dialogue()
	await C.camera_to(Vector2(CAR_X + 120.0, -260.0), 0.8, 2.2)
	C.sfx("engine", -8.0)
	await C.wait(0.6)
	await C.fade_out(1.4)
	GameState.flags.erase("ch5a_cp")
	CampaignManager.cover()
	await C.end()
	finish_part()


func _save_cp(n: int) -> void:
	GameState.flags["ch5a_cp"] = n
	CampaignManager.save_checkpoint()


# =================================================================== piezas

## Batcomputadora: consola sobre una plataforma con siete monitores. «hacked»
## tiñe las pantallas del verde de Enygma con un «?» y ruido de señal.
class Batcomputer:
	extends Node2D
	var hacked: float = 0.0
	var isolated: bool = false
	var trace_on: bool = false
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		# plataforma y consola
		draw_rect(Rect2(-260, -24, 520, 24), Color("#1c2027"))
		draw_line(Vector2(-260, -24), Vector2(260, -24), Color(0.56, 0.7, 0.77, 0.35), 2.0)
		draw_rect(Rect2(-180, -118, 360, 22), Color("#20252d"))
		draw_rect(Rect2(-40, -96, 80, 72), Color("#15181d"))
		for i in 7:
			var col: int = i - 3
			var w: float = 150.0 if col == 0 else 120.0
			var h: float = 96.0 if col == 0 else 80.0
			var x: float = col * 132.0 - w * 0.5
			var y: float = -300.0 - (0.0 if absi(col) == 3 else 30.0) - (26.0 if col == 0 else 0.0)
			draw_rect(Rect2(x - 6, y - 6, w + 12, h + 12), Color("#0d0f12"))
			var r := Rect2(x, y, w, h)
			var base := Color(0.07, 0.12, 0.17)
			draw_rect(r, base)
			# contenido normal: cuadrícula táctica y gráficos
			var green_k: float = clampf(hacked * (1.0 if (i + int(_t * 7.0)) % 5 != 0 else 0.6), 0.0, 1.0)
			for k in 5:
				var yy: float = y + 12.0 + k * (h - 20.0) / 4.0
				draw_line(Vector2(x + 6, yy), Vector2(x + w - 6, yy), Color(0.56, 0.7, 0.77, 0.12 * (1.0 - green_k)), 1.0)
			var pts := PackedVector2Array()
			for k in 12:
				pts.append(Vector2(x + 8 + k * (w - 16) / 11.0, y + h * 0.6 - sin(_t * 1.3 + k * 0.8 + i) * h * 0.18))
			draw_polyline(pts, Color(0.56, 0.7, 0.77, 0.6 * (1.0 - green_k)), 1.5, true)
			if green_k > 0.01:
				draw_rect(r, Color(0.0, 1.0, 0.4, 0.22 * green_k))
				for k in 6:
					var yy2: float = y + fposmod(_t * 60.0 + k * 17.0 + i * 9.0, h)
					draw_line(Vector2(x, yy2), Vector2(x + w, yy2), Color(0.0, 1.0, 0.4, 0.18 * green_k), 1.0)
				# signo de interrogación de Enygma
				var f: Font = UIKit.title_font()
				var fs: int = 64 if col == 0 else 46
				draw_string(f, Vector2(x + w * 0.5 - fs * 0.2, y + h * 0.5 + fs * 0.36), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.0, 1.0, 0.4, 0.85 * green_k))
			if trace_on and col == 2:
				var m: Font = UIKit.mono_font()
				draw_string(m, Vector2(x + 6, y + 16), "RASTREO", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.86, 0.15, 0.15, 0.8))
				draw_rect(Rect2(x + 6, y + 24, (w - 12) * fposmod(_t * 0.05, 1.0), 4), Color(0.86, 0.15, 0.15, 0.7))
			draw_rect(r, Color(0.56, 0.7, 0.77, 0.25), false, 1.0)
		# resplandor de las pantallas sobre la plataforma
		var glow := Color(0.0, 1.0, 0.4, 0.1 * hacked) if hacked > 0.05 else Color(0.56, 0.7, 0.77, 0.06)
		draw_rect(Rect2(-300, -360, 600, 340), glow)
		if isolated:
			draw_circle(Vector2(168, -108), 5.0, Color(0.3, 1.0, 0.4, 0.8 if int(_t * 2.0) % 2 == 0 else 0.3))


## Servidor aislado en la cornisa: solo se ve el cable de fibra (y el panel)
## con la Visión Detective.
class ServerBreaker:
	extends StoryPoint
	var cable: PackedVector2Array = PackedVector2Array()

	func _init() -> void:
		label = "Conmutar al servidor aislado"
		hold = 0.8
		reach = 130.0
		needs_detective = false
		marker_offset = Vector2(0, -190)

	func _ready() -> void:
		super._ready()
		z_index = 2

	func _draw() -> void:
		# armario de servidor
		draw_rect(Rect2(-40, -170, 80, 170), Color("#191c22"))
		draw_rect(Rect2(-40, -170, 80, 170), Color("#2f353e"), false, 2.0)
		for i in 7:
			draw_rect(Rect2(-32, -160 + i * 22, 64, 14), Color("#111317"))
			draw_circle(Vector2(24, -153 + i * 22), 2.0, Color(0.3, 1.0, 0.4, 0.7) if (i + int(_t * 3.0)) % 3 == 0 else Color(0.56, 0.7, 0.77, 0.3))
		if GameState.detective_mode:
			draw_rect(Rect2(-46, -176, 92, 182), Color(1.0, 0.62, 0.15, 0.85), false, 2.0)
			for i in range(1, cable.size()):
				var a: Vector2 = to_local(cable[i - 1])
				var b: Vector2 = to_local(cable[i])
				draw_dashed_line(a, b, Color(1.0, 0.62, 0.15, 0.55), 3.0, 14.0)
				# pulso de datos que recorre la fibra
				var k: float = fposmod(_t * 0.6 + i * 0.3, 1.0)
				draw_circle(a.lerp(b, k), 4.0, Color(1.0, 0.75, 0.3, 0.9))
		super._draw()


## Batmóvil aparcado en la plataforma de la cueva (silueta).
## El Batmóvil militar del Capítulo 3 (mismos sprites de chasis y ruedas),
## aparcado sobre su plataforma de carga con los faros apagados.
class CaveCar:
	extends Node2D

	func _ready() -> void:
		z_index = -1
		var wt: Texture2D = RigBase.sprite("res://assets/sprites/props/wheel.png")
		for w in [[Vector2(-200, -64), 0.46], [Vector2(200, -56), 0.4]]:
			var s := Sprite2D.new()
			s.texture = wt
			s.position = w[0]
			s.scale = Vector2.ONE * float(w[1])
			add_child(s)
		var body := Sprite2D.new()
		body.texture = RigBase.sprite("res://assets/sprites/props/batmobile.png")
		body.offset = Vector2(0, -200)
		body.scale = Vector2(0.5, 0.5)
		add_child(body)

	func _draw() -> void:
		# plataforma de carga improvisada y cable de recarga
		draw_rect(Rect2(-380, -10, 760, 10), Color("#1a1e24"))
		draw_rect(Rect2(-380, -12, 760, 2), Color(0.56, 0.7, 0.77, 0.18))
		draw_line(Vector2(-340, -40), Vector2(-420, -4), Color("#101317"), 4.0)


## Minijuego de la Batcomputadora.
##   1. Triangulación: ←/→ (o arrastrar el ratón sobre la banda) ajusta la
##      frecuencia acero hasta calcar la onda verde de Enygma; mantén
##      Interactuar/Espacio para fijar el repetidor. Tres repetidores.
##   2. Descifrado: ←/→ gira la rueda; cuando el acertijo se lee, confirma.
## Mientras tanto, Enygma rastrea las cuentas de Bruce Wayne: si la barra
## roja se llena, el triangulado se pierde y hay que volver a fijarlo.
class TraceUI:
	extends Control
	signal relay_locked(n: int)
	signal traced
	signal decoded

	const RELAYS := [
		{"name": "TORRE WAYNE", "pos": Vector2(0.62, 0.3), "freq": 3.4},
		{"name": "PUENTE DE LA CALLE GRANT", "pos": Vector2(0.24, 0.62), "freq": 5.2},
		{"name": "ESTACIÓN DE METRO DE ROBINSON", "pos": Vector2(0.78, 0.78), "freq": 2.3},
	]
	const ORIGIN := Vector2(0.5, 0.56)     # Distrito Cultural
	const KEY := 7
	const PLAIN := "TENGO ALAS QUE NO VUELAN Y HUESOS SIN CARNE. GUARDO EL PASADO TRAS EL CRISTAL Y DE NOCHE NADIE ME VISITA... SALVO TU."
	const TRACE_TIME := 70.0

	var phase: int = 0      # 0 triangulación · 1 descifrado · 2 hecho
	var relay: int = 0
	var freq: float = 1.2
	var hold_k: float = 0.0
	var trace: float = 0.0
	var shift: int = 0
	var _t: float = 0.0
	var _fail: float = 0.0
	var _ok_flash: float = 0.0
	var _rep: float = 0.0
	var _drag: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		freq = 1.0

	func _cipher() -> String:
		return _shift_text(PLAIN, KEY)

	static func _shift_text(src: String, k: int) -> String:
		var out := ""
		for ch in src:
			var c: int = ch.unicode_at(0)
			if c >= 65 and c <= 90:
				out += String.chr(65 + posmod(c - 65 + k, 26))
			else:
				out += ch
		return out

	func _matched() -> bool:
		return absf(freq - float(RELAYS[relay]["freq"])) < 0.12

	func _gui_input(event: InputEvent) -> void:
		var band: Rect2 = _band_rect()
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_drag = (event as InputEventMouseButton).pressed and band.has_point((event as InputEventMouseButton).position)
		if event is InputEventMouseMotion and _drag and phase == 0:
			freq = clampf(0.6 + ((event as InputEventMouseMotion).position.x - band.position.x) / band.size.x * 6.0, 0.6, 6.6)

	func _band_rect() -> Rect2:
		var s: Vector2 = size
		return Rect2(Vector2(s.x * 0.5 + 40, s.y * 0.5 + 170), Vector2(s.x * 0.5 - 200, 26))

	func _process(delta: float) -> void:
		_t += delta
		_fail = maxf(0.0, _fail - delta)
		_ok_flash = maxf(0.0, _ok_flash - delta)
		_rep = maxf(0.0, _rep - delta)
		if phase == 0:
			trace += delta / TRACE_TIME
			if trace >= 1.0:
				trace = 0.0
				relay = 0
				hold_k = 0.0
				freq = 1.0
				_fail = 1.6
				traced.emit()
			var dir: float = Input.get_axis("move_left", "move_right")
			if absf(dir) > 0.1:
				freq = clampf(freq + dir * delta * 1.6, 0.6, 6.6)
				if _rep <= 0.0:
					_rep = 0.12
					AudioManager.play("ui_move", Vector2.INF, -22.0, 0.0)
			var press: bool = Input.is_action_pressed("interact") or Input.is_action_pressed("jump") or Input.is_action_pressed("ui_accept") or \
				(Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not _drag)
			if _matched() and press:
				hold_k += delta / 0.7
				if hold_k >= 1.0:
					hold_k = 0.0
					relay += 1
					_ok_flash = 0.8
					relay_locked.emit(relay)
					freq = 1.0 if relay % 2 == 0 else 6.2
					if relay >= RELAYS.size():
						phase = 1
						shift = 0
						AudioManager.play("hack", Vector2.INF, -6.0)
			else:
				hold_k = maxf(0.0, hold_k - delta * 2.0)
		elif phase == 1:
			if Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("ui_left"):
				shift = posmod(shift - 1, 26)
				AudioManager.play("ui_move", Vector2.INF, -12.0, 0.0)
			if Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("ui_right"):
				shift = posmod(shift + 1, 26)
				AudioManager.play("ui_move", Vector2.INF, -12.0, 0.0)
			if (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_accept")):
				if shift == KEY:
					phase = 2
					AudioManager.play("scan_done", Vector2.INF, -2.0)
					get_tree().create_timer(1.6).timeout.connect(func() -> void: decoded.emit())
				else:
					_fail = 0.6
					AudioManager.play("block", Vector2.INF, -10.0)
		queue_redraw()

	## Rueda de cifrado: clic a la izquierda o a la derecha de la rueda.
	func _input(event: InputEvent) -> void:
		if phase != 1 or not (event is InputEventMouseButton) or not (event as InputEventMouseButton).pressed:
			return
		var mb := event as InputEventMouseButton
		var c := Vector2(size.x * 0.5, size.y * 0.5 + 200)
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or (mb.button_index == MOUSE_BUTTON_LEFT and mb.position.x < c.x - 60 and mb.position.y > c.y - 140):
			shift = posmod(shift - 1, 26)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN or (mb.button_index == MOUSE_BUTTON_LEFT and mb.position.x > c.x + 60 and mb.position.y > c.y - 140):
			shift = posmod(shift + 1, 26)
		elif mb.button_index == MOUSE_BUTTON_LEFT and absf(mb.position.x - c.x) <= 60:
			if shift == KEY:
				phase = 2
				AudioManager.play("scan_done", Vector2.INF, -2.0)
				get_tree().create_timer(1.6).timeout.connect(func() -> void: decoded.emit())

	func _draw() -> void:
		var s: Vector2 = size
		var gold := Color("#C9A24B")
		var steel := Color("#8FB3C4")
		var green := Color("#00FF66")
		var mono: Font = UIKit.mono_font()
		var tf: Font = UIKit.title_font()
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.008, 0.012, 0.02, 0.97))
		if _fail > 0.0:
			draw_rect(Rect2(Vector2.ZERO, s), Color(0.86, 0.15, 0.15, 0.12 * _fail))
		# barra de rastreo de Enygma (arriba, sin texto de más)
		var tb := Rect2(Vector2(s.x * 0.5 - 360, 60), Vector2(720, 6))
		draw_rect(tb, Color(0.15, 0.05, 0.05, 0.8))
		draw_rect(Rect2(tb.position, Vector2(tb.size.x * trace, tb.size.y)), Color("#DC2626"))
		draw_string(mono, tb.position + Vector2(0, -12), "RASTREO DE CUENTAS · EMPRESAS WAYNE", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.86, 0.15, 0.15, 0.85))
		if phase == 0:
			_draw_map(Rect2(Vector2(110, 140), Vector2(s.x * 0.5 - 170, s.y - 260)), steel, gold, green, mono)
			_draw_wave(Rect2(Vector2(s.x * 0.5 + 40, s.y * 0.5 - 220), Vector2(s.x * 0.5 - 200, 360)), steel, gold, green, mono, tf)
		else:
			_draw_cipher(s, gold, steel, green, mono, tf)

	func _draw_map(r: Rect2, steel: Color, gold: Color, green: Color, mono: Font) -> void:
		draw_rect(r, Color(0.03, 0.05, 0.08))
		draw_rect(r, Color(steel.r, steel.g, steel.b, 0.3), false, 1.0)
		# manzanas y río de Gotham
		var rr := RandomNumberGenerator.new()
		rr.seed = 512
		for i in 60:
			var p := Vector2(rr.randf(), rr.randf())
			var q := Vector2(rr.randf_range(0.03, 0.08), rr.randf_range(0.03, 0.07))
			draw_rect(Rect2(r.position + p * r.size, q * r.size), Color(steel.r, steel.g, steel.b, 0.07))
		var river := PackedVector2Array()
		for i in 20:
			var k: float = float(i) / 19.0
			river.append(r.position + Vector2(k, 0.42 + sin(k * 5.0) * 0.06) * r.size)
		draw_polyline(river, Color(0.25, 0.4, 0.55, 0.5), 10.0, true)
		var org: Vector2 = r.position + ORIGIN * r.size
		for i in RELAYS.size():
			var p2: Vector2 = r.position + (RELAYS[i]["pos"] as Vector2) * r.size
			var done: bool = i < relay
			var cur: bool = i == relay and phase == 0
			var col: Color = gold if done else (steel if cur else Color(steel.r, steel.g, steel.b, 0.35))
			if done:
				# rumbo desde el repetidor hacia el origen, prolongado
				var d: Vector2 = (org - p2).normalized()
				draw_line(p2, p2 + d * r.size.length() * 0.6, Color(gold.r, gold.g, gold.b, 0.55), 2.0, true)
			draw_circle(p2, 7.0, col)
			if cur:
				draw_arc(p2, 16.0 + 6.0 * sin(_t * 4.0), 0.0, TAU, 24, Color(steel.r, steel.g, steel.b, 0.6), 2.0, true)
			draw_string(mono, p2 + Vector2(14, -10), String(RELAYS[i]["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col)
		if relay >= RELAYS.size():
			draw_arc(org, 22.0 + 8.0 * sin(_t * 5.0), 0.0, TAU, 28, green, 2.5, true)
			draw_string(mono, org + Vector2(28, 6), "DISTRITO CULTURAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, green)

	func _draw_wave(r: Rect2, steel: Color, gold: Color, green: Color, mono: Font, tf: Font) -> void:
		var idx: int = mini(relay, RELAYS.size() - 1)
		var tgt: float = float(RELAYS[idx]["freq"])
		draw_string(tf, r.position + Vector2(0, -24), "REPETIDOR %d / 3" % (idx + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, gold)
		draw_rect(r, Color(0.02, 0.04, 0.06))
		draw_line(r.position + Vector2(0, r.size.y * 0.5), r.position + Vector2(r.size.x, r.size.y * 0.5), Color(steel.r, steel.g, steel.b, 0.12), 1.0)
		var diff: float = absf(freq - tgt)
		var noise_amp: float = clampf(diff / 2.0, 0.0, 1.0)
		var gw := PackedVector2Array()
		var pw := PackedVector2Array()
		var n: int = 120
		for i in n:
			var k: float = float(i) / float(n - 1)
			var x: float = r.position.x + k * r.size.x
			var jit: float = sin(k * 91.0 + _t * 23.0) * 18.0 * noise_amp + sin(k * 37.0 - _t * 11.0) * 10.0 * noise_amp
			gw.append(Vector2(x, r.position.y + r.size.y * 0.5 - sin(k * TAU * tgt + _t * 3.0) * r.size.y * 0.3 + jit))
			pw.append(Vector2(x, r.position.y + r.size.y * 0.5 - sin(k * TAU * freq + _t * 3.0) * r.size.y * 0.3))
		draw_polyline(gw, Color(green.r, green.g, green.b, 0.75), 2.0, true)
		var m: bool = _matched()
		draw_polyline(pw, gold if m else steel, 2.5, true)
		# banda de frecuencia
		var b: Rect2 = _band_rect()
		draw_rect(b, Color(0.05, 0.07, 0.1))
		draw_rect(b, Color(steel.r, steel.g, steel.b, 0.3), false, 1.0)
		var px: float = b.position.x + (freq - 0.6) / 6.0 * b.size.x
		draw_rect(Rect2(Vector2(px - 3, b.position.y - 6), Vector2(6, b.size.y + 12)), gold if m else steel)
		# fijación
		if hold_k > 0.0:
			draw_rect(Rect2(b.position + Vector2(0, 40), Vector2(b.size.x * hold_k, 4)), gold)
		if m:
			draw_string(mono, b.position + Vector2(0, 70), "SEÑAL SINCRONIZADA · MANTÉN %s" % InputSetup.label_for("interact"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, gold)
		else:
			draw_string(mono, b.position + Vector2(0, 70), "◄ ►  SINTONIZA LA FRECUENCIA", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(steel.r, steel.g, steel.b, 0.7))
		if _ok_flash > 0.0:
			draw_rect(r, Color(gold.r, gold.g, gold.b, 0.15 * _ok_flash))

	func _draw_cipher(s: Vector2, gold: Color, steel: Color, green: Color, mono: Font, tf: Font) -> void:
		var txt: String = _shift_text(_cipher(), -shift)
		var ok: bool = shift == KEY
		var col: Color = gold if ok else green
		draw_string(tf, Vector2(s.x * 0.5 - 300, 170), "ACERTIJO CIFRADO", HORIZONTAL_ALIGNMENT_CENTER, 600, 28, Color(green.r, green.g, green.b, 0.9))
		# texto en líneas
		var words: PackedStringArray = txt.split(" ")
		var lines: Array = []
		var cur := ""
		for w in words:
			if (cur + " " + w).length() > 44:
				lines.append(cur)
				cur = w
			else:
				cur = (cur + " " + w).strip_edges()
		lines.append(cur)
		for i in lines.size():
			var jit := Vector2.ZERO if ok else Vector2(sin(_t * 30.0 + i) * 1.5, 0)
			draw_string(mono, Vector2(s.x * 0.5 - 520, 260 + i * 44) + jit, String(lines[i]), HORIZONTAL_ALIGNMENT_CENTER, 1040, 28, col)
		# rueda de cifrado
		var c := Vector2(s.x * 0.5, s.y * 0.5 + 200)
		draw_arc(c, 120.0, 0.0, TAU, 64, Color(steel.r, steel.g, steel.b, 0.4), 2.0, true)
		draw_arc(c, 84.0, 0.0, TAU, 64, Color(steel.r, steel.g, steel.b, 0.25), 1.0, true)
		for i in 26:
			var a: float = -PI * 0.5 + TAU * float(i) / 26.0
			var outer: String = String.chr(65 + i)
			var inner: String = String.chr(65 + posmod(i + shift, 26))
			var hi: bool = i == 0
			draw_string(mono, c + Vector2(cos(a), sin(a)) * 104.0 + Vector2(-6, 6), outer, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, gold if hi else Color(steel.r, steel.g, steel.b, 0.7))
			draw_string(mono, c + Vector2(cos(a), sin(a)) * 66.0 + Vector2(-5, 5), inner, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, green if hi else Color(green.r, green.g, green.b, 0.45))
		draw_string(tf, c + Vector2(-30, 12), "%02d" % shift, HORIZONTAL_ALIGNMENT_CENTER, 60, 30, col)
		draw_string(mono, c + Vector2(-200, 170), "◄ ►  GIRA LA RUEDA   ·   %s CONFIRMAR" % InputSetup.label_for("interact"), HORIZONTAL_ALIGNMENT_CENTER, 400, 14, Color(steel.r, steel.g, steel.b, 0.75))
		if _fail > 0.0:
			draw_arc(c, 128.0, 0.0, TAU, 64, Color(0.86, 0.15, 0.15, _fail), 3.0, true)
		if phase == 2:
			draw_arc(c, 132.0 + 20.0 * (1.0 - fposmod(_t, 1.0)), 0.0, TAU, 64, gold, 2.0, true)
