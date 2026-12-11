class_name GhostLedger
extends CanvasLayer
## CONTABILIDAD FANTASMA (Capítulo 3A) — terminal privado de Lucius Fox.
## Cada ronda es una partida multimillonaria de I+D que hay que repartir entre
## cuentas pantalla de Empresas Wayne sin dejar rastro fiscal:
##   · el total debe cuadrar al céntimo,
##   · ninguna cuenta puede superar su umbral de auditoría,
##   · ninguna cuenta puede recibir dinero incoherente con su actividad,
##   · y la auditoría interna de la junta entra en el despacho al acabar el tiempo.
## Controles: ↑/↓ cuenta · ←/→ ajustar 0,5 M · E/Intro ejecutar. Ratón: botones.

signal finished(clean_rounds: int, strikes: int)

const ABYSS := Color("#020305")
const NIGHT := Color("#070B12")
const STEEL := Color("#8FB3C4")
const GOLD := Color("#C9A24B")
const RED := Color("#DC2626")
const STEP := 0.5
const MAX_STRIKES := 3

## Rondas: {title, item, amount, time, accounts:[{name, desc, limit, known, bad, hint}], rule}
var rounds: Array = []
var round_i: int = 0
var alloc: Array = []
var sel: int = 0
var strikes: int = 0
var total_strikes: int = 0
var clean_rounds: int = 0
var time_left: float = 0.0
var trace: float = 0.0
var flags: Array = []        # por cuenta: "" / "AUDITORÍA" / "INCOHERENCIA"
var message: String = ""
var message_col: Color = STEEL
var state: String = "play"  # play · wipe · result · done
var _wipe_t: float = 0.0
var _t: float = 0.0
var _rects: Dictionary = {}

var root: Control


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.draw.connect(_draw_ui)
	root.gui_input.connect(_on_gui)
	add_child(root)


func start(rounds_: Array) -> void:
	rounds = rounds_
	round_i = 0
	_begin_round()


var _prev_used: Array = []


func _begin_round() -> void:
	var r: Dictionary = rounds[round_i]
	if bool(r.get("halve_used", false)) and not bool(r.get("_halved", false)):
		r["_halved"] = true
		for a in r["accounts"]:
			if String(a["name"]) in _prev_used:
				a["limit"] = float(a["limit"]) * 0.5
				a["desc"] = "VIGILADA POR CUMPLIMIENTO · umbral reducido a la mitad"
				if bool(a.get("known", false)) == false:
					a["hint"] = "la mitad que antes"
	alloc = []
	flags = []
	for _a in r["accounts"]:
		alloc.append(0.0)
		flags.append("")
	sel = 0
	strikes = 0
	trace = 0.0
	time_left = float(r.get("time", 120.0))
	state = "play"
	message = String(r.get("rule", ""))
	message_col = GOLD
	AudioManager.play("hack", Vector2.INF, -10.0)


func _account(i: int) -> Dictionary:
	return rounds[round_i]["accounts"][i]


func _sum() -> float:
	var s: float = 0.0
	for a in alloc:
		s += float(a)
	return s


func _amount() -> float:
	return float(rounds[round_i]["amount"])


# ------------------------------------------------------------------ bucle

func _process(delta: float) -> void:
	if state == "done":
		return
	_t += delta
	if state == "play":
		time_left -= delta
		if time_left <= 0.0:
			_fail_round("LA AUDITORÍA INTERNA ENTRA EN EL DESPACHO · SESIÓN CONGELADA")
		_keys()
	elif state == "wipe":
		_wipe_t += delta
		if int(_wipe_t * 30.0) % 2 == 0:
			AudioManager.play("keys", Vector2.INF, -14.0, 0.2)
		if _wipe_t > 2.4:
			state = "result"
			_wipe_t = 0.0
	elif state == "result":
		_wipe_t += delta
		if _wipe_t > 1.4 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept") or _wipe_t > 4.0):
			_next_round()
	root.queue_redraw()


func _keys() -> void:
	var n: int = alloc.size()
	if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("ui_up"):
		sel = (sel - 1 + n) % n
		AudioManager.play("ui_move", Vector2.INF, -10.0, 0.0)
	if Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("ui_down"):
		sel = (sel + 1) % n
		AudioManager.play("ui_move", Vector2.INF, -10.0, 0.0)
	if Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("ui_right"):
		_adjust(sel, STEP)
	if Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("ui_left"):
		_adjust(sel, -STEP)
	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		_execute()


func _adjust(i: int, d: float) -> void:
	var rest: float = _amount() - _sum()
	if d > 0.0 and rest < STEP - 0.001:
		message = "No queda saldo por asignar: retira fondos de otra cuenta."
		message_col = STEEL
		return
	alloc[i] = clampf(float(alloc[i]) + d, 0.0, _amount())
	flags[i] = ""
	AudioManager.play("keys", Vector2.INF, -6.0, 0.15)


func _execute() -> void:
	if absf(_sum() - _amount()) > 0.01:
		message = "EL TOTAL NO CUADRA · faltan %s" % _money(_amount() - _sum())
		message_col = RED
		AudioManager.play("alarm", Vector2.INF, -14.0)
		return
	trace = 0.0
	var bad: bool = false
	for i in alloc.size():
		var a: Dictionary = _account(i)
		var v: float = float(alloc[i])
		flags[i] = ""
		if v <= 0.0:
			continue
		if bool(a.get("bad", false)):
			flags[i] = "INCOHERENCIA"
			trace += 40.0
			bad = true
		elif v > float(a["limit"]) + 0.001:
			flags[i] = "AUDITORÍA"
			a["known"] = true   # el sistema de la junta delata el umbral
			trace += 35.0
			bad = true
	if not bad:
		_prev_used = []
		for i in alloc.size():
			if float(alloc[i]) > 0.0:
				_prev_used.append(String(_account(i)["name"]))
		state = "wipe"
		_wipe_t = 0.0
		if strikes == 0:
			clean_rounds += 1
		message = "TRANSFERENCIAS EJECUTADAS · BORRANDO EL RASTRO FISCAL…"
		message_col = STEEL
		AudioManager.play("scan_done", Vector2.INF, -4.0)
		return
	strikes += 1
	total_strikes += 1
	AudioManager.play("alarm", Vector2.INF, -6.0)
	GameState.shake(4.0, 0.2)
	if strikes >= MAX_STRIKES:
		_fail_round("TRES ALERTAS · EL DEPARTAMENTO DE CUMPLIMIENTO BLOQUEA LA SESIÓN")
		return
	message = "RASTRO FISCAL %d%% · Alerta %d/%d · Lucius anula las órdenes antes de que lleguen a la junta." % [int(trace), strikes, MAX_STRIKES]
	message_col = RED


func _fail_round(why: String) -> void:
	AudioManager.play("alarm", Vector2.INF, -4.0)
	_begin_round()
	message = why + " · Lucius reinicia el terminal."
	message_col = RED
	# lo aprendido se conserva (umbrales delatados)


func _next_round() -> void:
	if round_i + 1 >= rounds.size():
		state = "done"
		finished.emit(clean_rounds, total_strikes)
		queue_free()
		return
	round_i += 1
	_begin_round()


# ------------------------------------------------------------------ ratón

func _on_gui(ev: InputEvent) -> void:
	if state != "play":
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = ev.position
		for k in _rects.keys():
			if (_rects[k] as Rect2).has_point(p):
				var key: String = k
				if key == "exec":
					_execute()
				elif key.begins_with("plus"):
					sel = int(key.substr(4))
					_adjust(sel, STEP)
				elif key.begins_with("minus"):
					sel = int(key.substr(5))
					_adjust(sel, -STEP)
				elif key.begins_with("row"):
					sel = int(key.substr(3))
				return


# ------------------------------------------------------------------ dibujo

func _money(v: float) -> String:
	return "%.1f M$" % v


func _draw_ui() -> void:
	if state == "done" or round_i >= rounds.size():
		return
	var vs: Vector2 = root.size
	var k: float = vs.y / 1080.0
	_rects.clear()
	var title_f: Font = UIKit.title_font()
	var mono: Font = UIKit.mono_font()
	var body_f: Font = UIKit.body_font()
	root.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.0, 0.0, 0.0, 0.78))
	var pw: float = 1500.0 * k
	var ph: float = 900.0 * k
	var o := Vector2((vs.x - pw) * 0.5, (vs.y - ph) * 0.5)
	root.draw_rect(Rect2(o, Vector2(pw, ph)), Color(NIGHT, 0.97))
	root.draw_rect(Rect2(o, Vector2(pw, ph)), Color(GOLD, 0.7), false, 2.0)
	# líneas de barrido de monitor
	var y: float = o.y
	while y < o.y + ph:
		root.draw_line(Vector2(o.x, y), Vector2(o.x + pw, y), Color(1, 1, 1, 0.015), 1.0)
		y += 4.0 * k
	if rounds.is_empty():
		return
	var r: Dictionary = rounds[mini(round_i, rounds.size() - 1)]
	root.draw_string(mono, o + Vector2(36, 50) * k, "WAYNETECH DARK-OS v6.18 · TERMINAL PRIVADO · LUCIUS FOX · PLANTA 52", HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * k), Color(STEEL, 0.8))
	root.draw_string(title_f, o + Vector2(36, 108) * k, "CONTABILIDAD FANTASMA · PARTIDA %d/%d" % [round_i + 1, rounds.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, int(40 * k), GOLD)
	# temporizador de la auditoría
	var tcol: Color = RED if time_left < 20.0 and int(_t * 4.0) % 2 == 0 else STEEL
	root.draw_string(mono, o + Vector2(pw / k - 380, 60) * k, "AUDITORÍA INTERNA EN %02d:%02d" % [int(maxf(time_left, 0.0)) / 60, int(maxf(time_left, 0.0)) % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, int(24 * k), tcol)
	root.draw_string(mono, o + Vector2(pw / k - 380, 96) * k, "ALERTAS  %s" % ("■ ".repeat(strikes) + "□ ".repeat(MAX_STRIKES - strikes)), HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * k), RED if strikes > 0 else Color(STEEL, 0.6))
	# partida
	var bx := o + Vector2(36, 140) * k
	root.draw_rect(Rect2(bx, Vector2(pw - 72 * k, 110 * k)), Color(ABYSS, 0.9))
	root.draw_rect(Rect2(bx, Vector2(pw - 72 * k, 110 * k)), Color(STEEL, 0.35), false, 1.0)
	root.draw_string(mono, bx + Vector2(20, 34) * k, "PARTIDA DE I+D A OCULTAR", HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * k), Color(STEEL, 0.7))
	root.draw_string(body_f, bx + Vector2(20, 76) * k, String(r["item"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(28 * k), Color(1, 1, 1, 0.95))
	var rest: float = _amount() - _sum()
	root.draw_string(title_f, bx + Vector2(pw / k - 72 - 360, 60) * k, _money(_amount()), HORIZONTAL_ALIGNMENT_LEFT, -1, int(40 * k), GOLD)
	root.draw_string(mono, bx + Vector2(pw / k - 72 - 360, 94) * k, "SIN ASIGNAR: %s" % _money(rest), HORIZONTAL_ALIGNMENT_LEFT, -1, int(20 * k), RED if rest < -0.01 else (STEEL if rest > 0.01 else Color("#7fdc9a")))
	# cabecera de la tabla
	var ty: float = 290.0
	var cols: Array = [60.0, 640.0, 900.0, 1180.0]
	for h in [["CUENTA PANTALLA", cols[0]], ["UMBRAL DE AUDITORÍA", cols[1]], ["ASIGNADO", cols[2]], ["ESTADO", cols[3]]]:
		root.draw_string(mono, o + Vector2(float(h[1]), ty) * k, String(h[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * k), Color(STEEL, 0.6))
	var accs: Array = r["accounts"]
	var rh: float = 78.0 if accs.size() <= 5 else 64.0
	for i in accs.size():
		var a: Dictionary = accs[i]
		var ry: float = ty + 20.0 + i * rh
		var row := Rect2(o + Vector2(36, ry) * k, Vector2(pw - 72 * k, (rh - 8.0) * k))
		_rects["row%d" % i] = row
		var is_sel: bool = i == sel and state == "play"
		root.draw_rect(row, Color(GOLD, 0.12) if is_sel else Color(1, 1, 1, 0.025))
		if is_sel:
			root.draw_rect(row, Color(GOLD, 0.8), false, 2.0)
		root.draw_string(body_f, o + Vector2(cols[0], ry + 28) * k, String(a["name"]), HORIZONTAL_ALIGNMENT_LEFT, 560 * k, int(22 * k), Color(1, 1, 1, 0.92))
		root.draw_string(body_f, o + Vector2(cols[0], ry + rh - 18.0) * k, String(a.get("desc", "")), HORIZONTAL_ALIGNMENT_LEFT, 560 * k, int(15 * k), Color(STEEL, 0.65) if not bool(a.get("bad", false)) else Color(RED, 0.75))
		var lim: String = _money(float(a["limit"])) if bool(a.get("known", false)) else String(a.get("hint", "¿?"))
		root.draw_string(mono, o + Vector2(cols[1], ry + rh * 0.5 + 6.0) * k, lim, HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * k), Color(1, 1, 1, 0.85) if bool(a.get("known", false)) else Color(STEEL, 0.6))
		# botones − / +
		var mr := Rect2(o + Vector2(cols[2] - 10, ry + rh * 0.5 - 25.0) * k, Vector2(42, 42) * k)
		var pr := Rect2(o + Vector2(cols[2] + 200, ry + rh * 0.5 - 25.0) * k, Vector2(42, 42) * k)
		_rects["minus%d" % i] = mr
		_rects["plus%d" % i] = pr
		for b in [[mr, "−"], [pr, "+"]]:
			root.draw_rect(b[0], Color(STEEL, 0.15))
			root.draw_rect(b[0], Color(STEEL, 0.5), false, 1.0)
			root.draw_string(title_f, (b[0] as Rect2).position + Vector2(11, 33) * k, String(b[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(28 * k), Color(1, 1, 1, 0.9))
		root.draw_string(mono, o + Vector2(cols[2] + 50, ry + rh * 0.5 + 6.0) * k, _money(float(alloc[i])), HORIZONTAL_ALIGNMENT_LEFT, -1, int(24 * k), GOLD if float(alloc[i]) > 0.0 else Color(1, 1, 1, 0.4))
		var fl: String = String(flags[i])
		if fl != "":
			root.draw_string(mono, o + Vector2(cols[3], ry + rh * 0.5 + 6.0) * k, "⚠ " + fl, HORIZONTAL_ALIGNMENT_LEFT, -1, int(20 * k), RED)
		elif state == "wipe" or state == "result":
			if float(alloc[i]) > 0.0:
				var pct: int = clampi(int(_wipe_t / 2.4 * 100.0), 0, 100) if state == "wipe" else 100
				root.draw_string(mono, o + Vector2(cols[3], ry + rh * 0.5 + 6.0) * k, "SIN RASTRO %d%%" % pct, HORIZONTAL_ALIGNMENT_LEFT, -1, int(20 * k), Color("#7fdc9a"))
		else:
			root.draw_string(mono, o + Vector2(cols[3], ry + rh * 0.5 + 6.0) * k, "LIMPIA", HORIZONTAL_ALIGNMENT_LEFT, -1, int(20 * k), Color(STEEL, 0.4))
	# mensaje y botón de ejecución
	var my: float = ty + 30.0 + accs.size() * rh + 14.0
	root.draw_string(body_f, o + Vector2(60, my + 10) * k, message, HORIZONTAL_ALIGNMENT_LEFT, pw - 120 * k, int(20 * k), message_col)
	var ex := Rect2(o + Vector2(pw / k - 420, ph / k - 96) * k, Vector2(380, 62) * k)
	_rects["exec"] = ex
	var ready_: bool = absf(_sum() - _amount()) < 0.01 and state == "play"
	root.draw_rect(ex, Color(GOLD, 0.85) if ready_ else Color(GOLD, 0.2))
	root.draw_string(title_f, ex.position + Vector2(26, 42) * k, "EJECUTAR TRANSFERENCIAS", HORIZONTAL_ALIGNMENT_LEFT, -1, int(24 * k), ABYSS if ready_ else Color(1, 1, 1, 0.5))
	var help: String = "%s/%s cuenta · %s/%s ajustar 0,5 M$ · %s ejecutar · también con el ratón" % [
		InputSetup.label_for("move_up"), InputSetup.label_for("move_down"), InputSetup.label_for("move_left"),
		InputSetup.label_for("move_right"), InputSetup.label_for("interact")]
	root.draw_string(mono, o + Vector2(60, ph / k - 54) * k, help, HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * k), Color(STEEL, 0.6))
	if state == "result":
		var bw: float = 820.0 * k
		var br := Rect2(Vector2((vs.x - bw) * 0.5, vs.y * 0.5 - 90 * k), Vector2(bw, 180 * k))
		root.draw_rect(br, Color(ABYSS, 0.96))
		root.draw_rect(br, Color("#7fdc9a"), false, 2.0)
		root.draw_string(title_f, br.position + Vector2(40, 74) * k, "PARTIDA INVISIBLE PARA EL FISCO", HORIZONTAL_ALIGNMENT_LEFT, -1, int(36 * k), Color("#7fdc9a"))
		root.draw_string(mono, br.position + Vector2(40, 124) * k, "Rastro fiscal 0 %% · alertas en esta partida: %d · %s continuar" % [strikes, InputSetup.label_for("interact")], HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * k), STEEL)
