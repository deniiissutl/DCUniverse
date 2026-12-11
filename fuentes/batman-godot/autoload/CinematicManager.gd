extends Node
## CinematicManager — escenas cinematográficas reutilizables dentro del motor.
##
## Uso típico desde un nivel (cada paso se puede esperar con await):
##     await CinematicManager.begin(camera, player)
##     CinematicManager.camera_to(Vector2(1200, -600), 0.7, 4.0, false)
##     await CinematicManager.line("ALFRED", "Buenas noches, señor.", "sonrisa")
##     await CinematicManager.end()
##
## Mientras dura: franjas negras, control del jugador bloqueado, enemigos en
## pausa y cámara bajo control manual. Espacio/Clic avanza el texto; mantener
## Esc (o Start) salta la escena: todos los pasos restantes terminan al instante.

signal started
signal finished(skipped: bool)

const LAYER_SCENE := "res://scenes/ui/CinematicLayer.tscn"
const SKIP_HOLD := 0.7
## Tope de los fundidos a/desde negro: los saltos entre escenas y capítulos
## deben ser ágiles (0,4-0,6 s), aunque el guion pida uno más largo.
const MAX_FADE := 0.6
## Tope del tiempo que un rótulo de capítulo se queda en pantalla.
const MAX_CARD_HOLD := 2.6

## Reparto: nombre visible, rol bajo el nombre, retrato, color y si habla por radio.
const CAST := {
	"BATMAN": {"name": "Batman", "role": "BRUCE WAYNE", "portrait": "batman", "color": Color("#8FB3C4"), "radio": false},
	"BRUCE": {"name": "Bruce Wayne", "role": "EMPRESAS WAYNE", "portrait": "bruce", "color": Color("#8FB3C4"), "radio": false},
	"ALFRED": {"name": "Alfred Pennyworth", "role": "◉ CANAL SEGURO · BATCUEVA", "portrait": "alfred", "color": Color("#C9A24B"), "radio": true},
	"COBBLEPOT": {"name": "Oswald Cobblepot", "role": "◉ LLAMADA ENTRANTE · MUELLE 14", "portrait": "cobblepot", "color": Color("#DC2626"), "radio": true},
	"MATÓN": {"name": "Matón de Cobblepot", "role": "EAST END", "portrait": "thug", "color": Color("#a9a9a9"), "radio": false},
	"VISOR": {"name": "Visor WayneTech", "role": "ANÁLISIS TÁCTICO · DARK-OS v6.19", "portrait": "system", "color": Color("#8FB3C4"), "radio": false},
	# Capítulo 1 — 1990 y flashback en el Himalaya
	"BRUCE_NIÑO": {"name": "Bruce Wayne", "role": "8 AÑOS · GOTHAM, 1990", "portrait": "bruce_child", "color": Color("#8FB3C4"), "radio": false},
	"THOMAS": {"name": "Thomas Wayne", "role": "GOTHAM, 1990", "portrait": "thomas", "color": Color("#C9A24B"), "radio": false},
	"MARTHA": {"name": "Martha Wayne", "role": "GOTHAM, 1990", "portrait": "martha", "color": Color("#C9A24B"), "radio": false},
	"CHILL": {"name": "Joe Chill", "role": "ATRACADOR · REVÓLVER CALIBRE .38", "portrait": "chill", "color": Color("#DC2626"), "radio": false},
	"BRUCE_JOVEN": {"name": "Bruce Wayne", "role": "SANTUARIO DEL HIMALAYA · ANTES DE 2012", "portrait": "bruce_young", "color": Color("#8FB3C4"), "radio": false},
	"DUCARD": {"name": "Henri Ducard", "role": "MAESTRO · LIGA DE LAS SOMBRAS", "portrait": "ducard", "color": Color("#5fbf8a"), "radio": false},
	"RAS": {"name": "Ra's al Ghul", "role": "LÍDER DE LA LIGA DE LAS SOMBRAS", "portrait": "ducard", "color": Color("#DC2626"), "radio": false},
	"DISCÍPULO": {"name": "Discípulo de la Liga", "role": "SANTUARIO DEL HIMALAYA", "portrait": "league", "color": Color("#a9a9a9"), "radio": false},
	# Capítulo 2 — El regreso a Gotham, 2012
	"BRUCE_2012": {"name": "Bruce Wayne", "role": "30 AÑOS · HEREDERO DE EMPRESAS WAYNE", "portrait": "bruce", "color": Color("#8FB3C4"), "radio": false},
	"BRUCE_CIVIL": {"name": "Bruce Wayne", "role": "PRIMERA PATRULLA · SIN TRAJE", "portrait": "bruce_civil", "color": Color("#8FB3C4"), "radio": false},
	"ALFRED_M": {"name": "Alfred Pennyworth", "role": "MANSIÓN WAYNE", "portrait": "alfred", "color": Color("#C9A24B"), "radio": false},
	"ALFRED_TEL": {"name": "Alfred Pennyworth", "role": "◉ TELÉFONO · MANSIÓN WAYNE", "portrait": "alfred", "color": Color("#C9A24B"), "radio": true},
	"ALFRED_CUEVA": {"name": "Alfred Pennyworth", "role": "LA BATCUEVA · MESA MÉDICA", "portrait": "alfred", "color": Color("#C9A24B"), "radio": false},
	"INFORMANTE": {"name": "Informante", "role": "EAST END · RED DE EXTORSIÓN", "portrait": "thug", "color": Color("#a9a9a9"), "radio": false},
	"PANDILLERO": {"name": "Pandillero", "role": "EAST END · 2012", "portrait": "thug", "color": Color("#a9a9a9"), "radio": false},
	"LÍDER": {"name": "Cabecilla de la banda", "role": "EXTORSIÓN · EAST END", "portrait": "thug", "color": Color("#DC2626"), "radio": false},
	"ATRACADOR": {"name": "Atracador", "role": "REVÓLVER CALIBRE .38", "portrait": "thug", "color": Color("#DC2626"), "radio": false},
	"VECINA": {"name": "Vecina del East End", "role": "VÍCTIMA DEL ATRACO", "portrait": "civil_f", "color": Color("#d8d8d8"), "radio": false},
	# Capítulo 3 — Forjando la leyenda (Torre Wayne)
	"LUCIUS": {"name": "Lucius Fox", "role": "CEO · EMPRESAS WAYNE", "portrait": "lucius", "color": Color("#C9A24B"), "radio": false},
	"LUCIUS_RADIO": {"name": "Lucius Fox", "role": "◉ CANAL SEGURO · CIENCIAS APLICADAS", "portrait": "lucius", "color": Color("#C9A24B"), "radio": true},
	"BRUCE_HERIDO": {"name": "Bruce Wayne", "role": "TORRE WAYNE · HOMBRO IZQUIERDO VENDADO", "portrait": "bruce", "color": Color("#8FB3C4"), "radio": false},
	"BATMAN_TRAJE": {"name": "Batman", "role": "TRAJE DE KEVLAR Y FIBRA DE CARBONO", "portrait": "batman", "color": Color("#8FB3C4"), "radio": false},
	"BATMÓVIL": {"name": "Batmóvil", "role": "SISTEMA DE A BORDO · WAYNETECH", "portrait": "system", "color": Color("#8FB3C4"), "radio": false},
	"EJECUTIVO": {"name": "Ejecutivo de la junta", "role": "EMPRESAS WAYNE · PLANTA 52", "portrait": "executive", "color": Color("#a9a9a9"), "radio": false},
	"RECEPCIÓN": {"name": "Recepción", "role": "TORRE WAYNE · VESTÍBULO", "portrait": "civil_f", "color": Color("#d8d8d8"), "radio": false},
	"COBBLEPOT_MUELLE": {"name": "Oswald Cobblepot", "role": "EL PINGÜINO · MUELLE 14", "portrait": "cobblepot", "color": Color("#DC2626"), "radio": false},
	"GORDON": {"name": "Jim Gordon", "role": "TENIENTE · GCPD", "portrait": "gordon", "color": Color("#C9A24B"), "radio": false},
	"SARGENTO": {"name": "Sargento del GCPD", "role": "COMISARÍA CENTRAL", "portrait": "gcpd", "color": Color("#5b8fd6"), "radio": false},
	"AGENTE": {"name": "Agente del GCPD", "role": "PATRULLA DEL PUERTO", "portrait": "gcpd", "color": Color("#5b8fd6"), "radio": false},
	"ESCOLTA": {"name": "Escolta de Cobblepot", "role": "MUELLE 14", "portrait": "thug", "color": Color("#a9a9a9"), "radio": false},
	"GCPD": {"name": "Radio del GCPD", "role": "◉ FRECUENCIA POLICIAL", "portrait": "gcpd", "color": Color("#5b8fd6"), "radio": true},
	# Capítulo 5 — El hackeo de Enygma y el Museo de Gotham
	"ENYGMA": {"name": "Edward Nygma", "role": "ENYGMA · MUSEO DE GOTHAM", "portrait": "nygma", "color": Color("#00FF66"), "radio": false},
	"ENYGMA_TV": {"name": "Enygma", "role": "◉ SEÑAL PIRATA · PANTALLAS DE GOTHAM", "portrait": "nygma", "color": Color("#00FF66"), "radio": true},
	"MERCENARIO": {"name": "Mercenario de Enygma", "role": "MUSEO DE GOTHAM", "portrait": "thug", "color": Color("#a9a9a9"), "radio": false},
	# Capítulo 6 — El gran giro bajo la comisaría
	"GORDON_RADIO": {"name": "Jim Gordon", "role": "◉ LÍNEA SEGURA · COMISARÍA CENTRAL", "portrait": "gordon", "color": Color("#C9A24B"), "radio": true},
	"GORDON_SÓTANO": {"name": "Jim Gordon", "role": "TENIENTE · SÓTANO DE LA COMISARÍA CENTRAL", "portrait": "gordon", "color": Color("#C9A24B"), "radio": false},
	"ENYGMA_GUARIDA": {"name": "Enygma", "role": "◉ MONITORES DE LA GUARIDA", "portrait": "nygma", "color": Color("#00FF66"), "radio": true},
	"ENYGMA_ACE": {"name": "Enygma", "role": "◉ MEGAFONÍA · ACE CHEMICALS", "portrait": "nygma", "color": Color("#00FF66"), "radio": true},
	"NYGMA_ACE": {"name": "Edward Nygma", "role": "ENYGMA · ACE CHEMICALS", "portrait": "nygma", "color": Color("#00FF66"), "radio": false},
	"GORDON_ACE_RADIO": {"name": "Jim Gordon", "role": "◉ LÍNEA SEGURA · PERÍMETRO DE ACE CHEMICALS", "portrait": "gordon", "color": Color("#C9A24B"), "radio": true},
	"GORDON_ACE": {"name": "Jim Gordon", "role": "TENIENTE · PUERTA DE ACE CHEMICALS", "portrait": "gordon", "color": Color("#C9A24B"), "radio": false},
	"AGENTE_ACE": {"name": "Agente del GCPD", "role": "DISPOSITIVO DE ACE CHEMICALS", "portrait": "gcpd", "color": Color("#5b8fd6"), "radio": false},
	"MERCENARIO_ACE": {"name": "Mercenario de Enygma", "role": "ACE CHEMICALS", "portrait": "thug", "color": Color("#a9a9a9"), "radio": false},
	"AGENTE_COMISARÍA": {"name": "Agente del GCPD", "role": "COMISARÍA CENTRAL · TURNO DE NOCHE", "portrait": "gcpd", "color": Color("#5b8fd6"), "radio": false},
	# Capítulo 8 — Epílogo en la Batcueva y Modo Libre
	"BRUCE_CUEVA": {"name": "Bruce Wayne", "role": "LA BATCUEVA · SIN CAPUCHA", "portrait": "bruce", "color": Color("#8FB3C4"), "radio": false},
	"ALFRED_BATCUEVA": {"name": "Alfred Pennyworth", "role": "LA BATCUEVA", "portrait": "alfred", "color": Color("#C9A24B"), "radio": false},
	"BRUCE_MANSIÓN": {"name": "Bruce Wayne", "role": "MANSIÓN WAYNE", "portrait": "bruce", "color": Color("#8FB3C4"), "radio": false},
	"ALFRED_TERRAZA": {"name": "Alfred Pennyworth", "role": "MANSIÓN WAYNE · TERRAZA", "portrait": "alfred", "color": Color("#C9A24B"), "radio": false},
	"SIMULADOR": {"name": "Simulador WayneTech", "role": "SPARRING HOLOGRÁFICO · BATCUEVA", "portrait": "system", "color": Color("#8FB3C4"), "radio": false},
}

var active: bool = false
var skipping: bool = false

var layer: CinematicLayer
var camera: Camera2D
var player: Node
var _frozen: Array = []
var _cam_tween: Tween
var _advance: bool = false
## true mientras una ventana de la interfaz (periódico, deducción…) está abierta
## encima de la cinemática: los clics y Enter son para sus botones, no para
## avanzar el diálogo.
var ui_modal: bool = false
var _skip_hold: float = 0.0
var _choosing: bool = false
var _choice_index: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = (load(LAYER_SCENE) as PackedScene).instantiate()
	add_child(layer)


# ------------------------------------------------------------------ ciclo

## Abre la cinemática. opts: {"black": true} empieza en negro;
## {"freeze": false} deja a los enemigos activos.
func begin(cam: Camera2D, ply: Node = null, opts: Dictionary = {}) -> void:
	if active:
		push_warning("CinematicManager: ya hay una cinemática en curso")
		return
	active = true
	skipping = false
	_skip_hold = 0.0
	_advance = false
	camera = cam
	player = ply
	layer.reset()
	layer.visible = true
	DialogueManager.clear()
	if player != null and player.has_method("lock"):
		player.call("lock", true)
	if opts.get("freeze", true):
		_freeze(true)
	if is_instance_valid(camera):
		if "manual" in camera:
			camera.set("manual", true)
	if opts.get("black", false):
		layer.fade.color.a = 1.0
		layer.letterbox(true, 0.01)
	else:
		await layer.letterbox(true, 0.7).finished
	started.emit()


## Cierra la cinemática y devuelve el control al jugador. Si la pantalla ya
## está cubierta de negro para cambiar de escena (CampaignManager.cover), el
## jugador sigue bloqueado y no se espera a recoger las franjas: el cambio de
## capítulo arranca al instante y nadie puede mover a Batman tras el telón.
func end() -> void:
	if not active:
		return
	var was_skipped: bool = skipping
	if CampaignManager.is_covered():
		_end_covered(was_skipped)
		return
	layer.hide_line()
	layer.clear_marks()
	layer.set_scan(false)
	layer.hide_card()
	_kill_cam_tween()
	if is_instance_valid(camera):
		if "manual" in camera:
			camera.set("manual", false)
		if was_skipped:
			camera.zoom = Vector2.ONE
			if camera.has_method("snap_to_target"):
				camera.call("snap_to_target")
		else:
			var zt := create_tween()
			zt.tween_property(camera, "zoom", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if was_skipped:
		layer.fade_to(0.0, 0.45)
	await layer.letterbox(false, 0.6).finished
	# que la tecla que cerró la escena no dispare un salto, golpe o pausa
	while Input.is_action_pressed("jump") or Input.is_action_pressed("pause") or Input.is_action_pressed("attack_light"):
		await get_tree().process_frame
	await get_tree().create_timer(0.08).timeout
	_freeze(false)
	if is_instance_valid(player) and player.has_method("lock"):
		player.call("lock", false)
	layer.visible = false
	active = false
	skipping = false
	finished.emit(was_skipped)


func _end_covered(was_skipped: bool) -> void:
	layer.hide_line()
	layer.clear_marks()
	layer.set_scan(false)
	layer.hide_card()
	_kill_cam_tween()
	layer.letterbox(false, 0.01)
	layer.fade.color.a = 0.0
	if is_instance_valid(player):
		if player.has_method("lock"):
			player.call("lock", true)
		(player as Node).set_physics_process(false)
	_frozen.clear()
	layer.visible = false
	active = false
	skipping = false
	finished.emit(was_skipped)


# ------------------------------------------------------------------ pasos

## Línea de diálogo con retrato. Espera a que el jugador avance
## (o a un tiempo de lectura generoso, para que la escena nunca se atasque).
func line(speaker: String, text: String, expression: String = "neutral") -> void:
	if not active or skipping:
		return
	var cast: Dictionary = CAST.get(speaker, {"name": speaker, "role": "", "portrait": "system", "color": Color("#d8d8d8")})
	if bool(cast.get("radio", false)):
		AudioManager.play("radio", Vector2.INF, -16.0, 0.0)
	layer.show_line(cast, text, expression)
	_advance = false
	var read_time: float = 2.6 + text.length() * 0.06
	var waited: float = 0.0
	while active and not skipping:
		await get_tree().process_frame
		if layer.is_typing():
			if _advance:
				_advance = false
				layer.finish_typing()
		else:
			waited += get_process_delta_time()
			if _advance or waited >= read_time:
				break
	_advance = false


## Decisión dentro de la cinemática: muestra las opciones en el panel y devuelve
## el índice elegido (↑/↓ o ratón para elegir, Espacio/Clic para confirmar).
func choice(speaker: String, prompt: String, options: PackedStringArray) -> int:
	if not active or options.is_empty():
		return 0
	if skipping:
		return 0
	var cast: Dictionary = CAST.get(speaker, {"name": speaker, "role": "", "portrait": "system", "color": Color("#d8d8d8")})
	_choice_index = 0
	_choosing = true
	_advance = false
	layer.show_choice(cast, prompt, options)
	while active and not skipping:
		await get_tree().process_frame
		if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("ui_up"):
			_choice_index = posmod(_choice_index - 1, options.size())
			AudioManager.play("ui_move", Vector2.INF, -12.0, 0.0)
		elif Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("ui_down"):
			_choice_index = posmod(_choice_index + 1, options.size())
			AudioManager.play("ui_move", Vector2.INF, -12.0, 0.0)
		var hover: int = layer.option_at(layer.get_viewport().get_mouse_position())
		if hover >= 0 and Input.get_last_mouse_velocity().length() > 1.0:
			_choice_index = hover
		layer.choice_index = _choice_index
		if _advance:
			_advance = false
			break
	_choosing = false
	layer.hide_choice()
	AudioManager.play("ui_select", Vector2.INF, -6.0, 0.0)
	return _choice_index


func hide_dialogue() -> void:
	layer.hide_line()


func wait(seconds: float) -> void:
	var t: float = 0.0
	while active and not skipping and t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()


## Mueve la cámara a una posición del mundo con un zoom dado (1 = normal,
## >1 acerca, <1 aleja). Con wait=false sigue el guion mientras se mueve.
func camera_to(pos: Vector2, zoom: float, duration: float, wait_done: bool = true, trans: Tween.TransitionType = Tween.TRANS_SINE) -> void:
	if not active or not is_instance_valid(camera):
		return
	_kill_cam_tween()
	if skipping or duration <= 0.0:
		camera.global_position = pos
		camera.zoom = Vector2.ONE * zoom
		camera.reset_smoothing()
		return
	_cam_tween = create_tween().set_parallel(true)
	_cam_tween.tween_property(camera, "global_position", pos, duration).set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	_cam_tween.tween_property(camera, "zoom", Vector2.ONE * zoom, duration).set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	if wait_done:
		while active and not skipping and _cam_tween != null and _cam_tween.is_running():
			await get_tree().process_frame


## Coloca la cámara al instante (plano de apertura).
func camera_cut(pos: Vector2, zoom: float) -> void:
	await camera_to(pos, zoom, 0.0)


func shake(amount: float, duration: float) -> void:
	if skipping or not is_instance_valid(camera):
		return
	if camera.has_method("shake"):
		camera.call("shake", amount, duration)


func caption(title: String, sub: String, duration: float = 6.5) -> void:
	if not skipping:
		layer.caption(title, sub, duration)


func chapter_card(kicker: String, title: String, sub: String, hold: float = 3.5) -> void:
	if skipping:
		return
	layer.chapter_card(kicker, title, sub)
	await wait(minf(hold, MAX_CARD_HOLD))
	layer.hide_card()
	await wait(0.3)


func fade_out(duration: float) -> void:
	if skipping:
		layer.fade.color.a = 1.0
		return
	var t := layer.fade_to(1.0, minf(duration, MAX_FADE))
	while active and not skipping and t.is_running():
		await get_tree().process_frame


func fade_in(duration: float) -> void:
	if skipping:
		return
	var t := layer.fade_to(0.0, minf(duration, MAX_FADE))
	while active and not skipping and t.is_running():
		await get_tree().process_frame


func scan(on: bool) -> void:
	if not skipping:
		layer.set_scan(on)
		if on:
			AudioManager.play("hack", Vector2.INF, -10.0, 0.0)


func mark(target: Variant, text: String, color: Color = Color("#8FB3C4"), row: int = 0, box: Vector2 = Vector2(70, 190)) -> void:
	if not skipping:
		layer.add_mark(target, text, color, row, box)
		AudioManager.play("detect", Vector2.INF, -20.0, 0.05)


func clear_marks() -> void:
	layer.clear_marks()


func sfx(sound: String, volume_db: float = 0.0) -> void:
	if not skipping:
		AudioManager.play(sound, Vector2.INF, volume_db, 0.0)


# ------------------------------------------------------------------ entrada

func _input(event: InputEvent) -> void:
	if not active or skipping or ui_modal:
		return
	var adv: bool = false
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		# un toque sobre «saltar escena» del controlador táctil no avanza la línea
		var tc: Node = get_node_or_null("/root/TouchControls")
		adv = tc == null or not bool(tc.call("owns_point", (event as InputEventMouseButton).position))
	elif event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
		adv = true
	if adv:
		_advance = true
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not active:
		return
	if not skipping and not _choosing and not ui_modal and Input.is_action_pressed("pause"):
		_skip_hold += delta
		if _skip_hold >= SKIP_HOLD:
			_skip()
	else:
		_skip_hold = maxf(0.0, _skip_hold - delta * 2.0)
	layer.skip_progress = clampf(_skip_hold / SKIP_HOLD, 0.0, 1.0)


func _skip() -> void:
	skipping = true
	_skip_hold = 0.0
	_kill_cam_tween()
	layer.fade.color.a = 1.0
	layer.hide_line()
	layer.clear_marks()
	layer.hide_card()


func _kill_cam_tween() -> void:
	if _cam_tween != null and _cam_tween.is_valid():
		_cam_tween.kill()
	_cam_tween = null


func _freeze(on: bool) -> void:
	if on:
		_frozen.clear()
		for e in get_tree().get_nodes_in_group("enemies"):
			if (e as Node).is_physics_processing():
				_frozen.append(e)
				(e as Node).set_physics_process(false)
	else:
		for e in _frozen:
			if is_instance_valid(e):
				(e as Node).set_physics_process(true)
		_frozen.clear()
