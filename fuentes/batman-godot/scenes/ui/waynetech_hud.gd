class_name GameHUD
extends CanvasLayer
## UIManager del juego — interfaz Dark-OS: discreta durante el juego.
## Salud segmentada, miedo, inteligencia, gadget activo, indicador de sigilo,
## combo, objetivos, subtítulos de radio, avisos, análisis forense,
## deducciones, decisiones, transiciones y letterbox cinematográfico.

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const RED := Color("#DC2626")
const NIGHT := Color("#070B12")

## Contador del visor (p. ej. «PISTAS: 2/4»): se muestra bajo «VISOR ANALÍTICO».
var det_counter: String = ""
var player: PlayerController
var canvas: Control
var post_rect: ColorRect
var post_mat: ShaderMaterial
var fade_rect: ColorRect
var bars_top: ColorRect
var bars_bot: ColorRect
var modal_root: Control

var _sub_speaker: String = ""
var _sub_text: String = ""
var _sub_color: Color = Color.WHITE
var _sub_radio: bool = false
var _sub_alpha: float = 0.0
var _obj_title: String = ""
var _obj_detail: String = ""
var _obj_flash: float = 0.0
var _hint: String = ""
var _hint_t: float = 0.0
var _toasts: Array = []
var _card_title: String = ""
var _card_sub: String = ""
var _card_t: float = 0.0
var _type_title: String = ""
var _type_sub: String = ""
var _type_t: float = -1.0
var _analysis_title: String = ""
var _analysis_text: String = ""
var _analysis_t: float = 0.0
var _detective_k: float = 0.0
var _damage_k: float = 0.0
var _last_health: int = 100
var _combo_pop: float = 0.0
var _last_combo: int = 0
var _hp_display: float = 100.0
var _t: float = 0.0
var _modal: bool = false
## En vehículo (Cap 3C) el panel del coche sustituye a los indicadores a pie.
var vehicle_mode: bool = false
## Barra de vida de jefe (arriba, centrada): nombre, marcadores de fase,
## rótulo de la fase actual y rastro del daño reciente.
var _boss_on: bool = false
var _boss_name: String = ""
var _boss_marks: Array = []
var _boss_frac: float = 1.0
var _boss_trail: float = 1.0
var _boss_label: String = ""
var _boss_alert: float = 0.0
var _boss_hit: float = 0.0
var hud_logo: HBoxContainer
## Altura de los vitales cuando el mando táctil ocupa las esquinas inferiores.
const TOUCH_VITALS_Y := 300.0
var _hunted: bool = false
var _hunted_next: float = 0.0


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	# post-proceso (por debajo del HUD)
	var post_layer := CanvasLayer.new()
	post_layer.layer = 2
	add_child(post_layer)
	post_rect = ColorRect.new()
	post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_mat = ShaderMaterial.new()
	post_mat.shader = load("res://scenes/shaders/post.gdshader")
	post_rect.material = post_mat
	post_layer.add_child(post_rect)

	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_hud)
	add_child(canvas)

	# icono de Batman con marco dorado y emblema, sobre el panel de integridad
	# (solo con el traje: antes del Capítulo 3 Bruce todavía no es Batman)
	hud_logo = HBoxContainer.new()
	hud_logo.add_theme_constant_override("separation", 12)
	hud_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_logo.add_child(UIKit.batman_icon(Vector2(72, 72)))
	var emb: TextureRect = UIKit.logo(Vector2(76, 38), Color(GOLD.r, GOLD.g, GOLD.b, 0.85))
	emb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud_logo.add_child(emb)
	hud_logo.position = Vector2(36, 1080 - 236)
	hud_logo.visible = false
	add_child(hud_logo)

	bars_top = _bar(true)
	bars_bot = _bar(false)

	modal_root = Control.new()
	modal_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_root.theme = UIKit.theme()
	add_child(modal_root)

	fade_rect = ColorRect.new()
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade_rect)

	GameState.detective_changed.connect(func(_on: bool) -> void: pass)
	GameState.toast.connect(toast_msg)
	MissionManager.objective_updated.connect(_on_objective)
	DialogueManager.line_started.connect(_on_line)
	DialogueManager.line_ended.connect(func() -> void: _sub_text = "")
	DialogueManager.choice_requested.connect(_on_choice)
	_obj_title = MissionManager.current_title
	_obj_detail = MissionManager.current_detail
	_last_health = GameState.health
	_hp_display = GameState.health


func _bar(top: bool) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0, 0, 0, 1)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.anchor_left = 0.0
	r.anchor_right = 1.0
	if top:
		r.anchor_top = 0.0
		r.anchor_bottom = 0.0
		r.offset_bottom = 0.0
	else:
		r.anchor_top = 1.0
		r.anchor_bottom = 1.0
		r.offset_top = 0.0
	add_child(r)
	return r


func bind_player(p: PlayerController) -> void:
	player = p


func modal_open() -> bool:
	return _modal


# ------------------------------------------------------------------ API

func set_letterbox(on: bool) -> void:
	var h: float = 120.0 if on else 0.0
	var t := create_tween().set_parallel(true)
	t.tween_property(bars_top, "offset_bottom", h, 0.8).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(bars_bot, "offset_top", -h, 0.8).set_trans(Tween.TRANS_CUBIC)


func set_black(a: float) -> void:
	fade_rect.color = Color(0, 0, 0, a)


func fade_to_black(dur: float) -> void:
	var t := create_tween()
	t.tween_property(fade_rect, "color:a", 1.0, dur)
	await t.finished


func fade_from_black(dur: float) -> void:
	var t := create_tween()
	t.tween_property(fade_rect, "color:a", 0.0, dur)


func boss_show(boss_name: String, marks: Array = []) -> void:
	_boss_on = true
	_boss_name = boss_name
	_boss_marks = marks
	_boss_frac = 1.0
	_boss_trail = 1.0


func boss_set(frac: float, label: String = "") -> void:
	frac = clampf(frac, 0.0, 1.0)
	if frac < _boss_frac:
		_boss_hit = 1.0
	_boss_frac = frac
	if label != "" and label != _boss_label:
		_boss_label = label
		_boss_alert = 1.0


func boss_hide() -> void:
	_boss_on = false


func hint(text: String) -> void:
	_hint = text
	_hint_t = 7.0


func toast_msg(text: String) -> void:
	_toasts.append([text, 3.4])
	if _toasts.size() > 3:
		_toasts.pop_front()


func title_card(title: String, sub: String) -> void:
	_card_title = title
	_card_sub = sub
	_card_t = 4.0


func typewriter(title: String, sub: String) -> void:
	_type_title = title
	_type_sub = sub
	_type_t = 0.0


func show_analysis(title: String, text: String) -> void:
	_analysis_title = title
	_analysis_text = text
	_analysis_t = 7.5


# ------------------------------------------------------------------ señales

func _on_objective(title: String, detail: String) -> void:
	if title != _obj_title:
		_obj_flash = 1.0
		AudioManager.play("ui_select", Vector2.INF, -10.0, 0.0)
	_obj_title = title
	_obj_detail = detail


func _on_line(speaker: String, text: String, color: Color, is_radio: bool) -> void:
	_sub_speaker = speaker
	_sub_text = text
	_sub_color = color
	_sub_radio = is_radio
	_sub_alpha = 0.0


# ------------------------------------------------------------------ bucle

func _process(delta: float) -> void:
	_t += delta
	_hint_t = maxf(0.0, _hint_t - delta)
	_card_t = maxf(0.0, _card_t - delta)
	_analysis_t = maxf(0.0, _analysis_t - delta)
	_obj_flash = maxf(0.0, _obj_flash - delta * 0.8)
	_combo_pop = maxf(0.0, _combo_pop - delta * 4.0)
	_boss_alert = maxf(0.0, _boss_alert - delta * 0.6)
	_boss_hit = maxf(0.0, _boss_hit - delta * 4.0)
	_boss_trail = move_toward(_boss_trail, _boss_frac, delta * 0.3) if _boss_trail > _boss_frac else _boss_frac
	if _type_t >= 0.0:
		_type_t += delta
		if _type_t > 7.0:
			_type_t = -1.0
	_sub_alpha = minf(1.0, _sub_alpha + delta * 5.0)
	for t in _toasts:
		t[1] = float(t[1]) - delta
	_toasts = _toasts.filter(func(x): return float(x[1]) > 0.0)
	_detective_k = move_toward(_detective_k, 1.0 if GameState.detective_mode else 0.0, delta * 4.0)
	if GameState.health < _last_health:
		_damage_k = 1.0
	_last_health = GameState.health
	_damage_k = maxf(0.0, _damage_k - delta * 1.8)
	var low: float = 0.35 * (1.0 - float(GameState.health) / GameState.max_health) if GameState.health < 35 else 0.0
	var dmg: float = maxf(_damage_k * 0.7, low + sin(_t * 4.0) * low * 0.3)
	post_mat.set_shader_parameter("detective", _detective_k * 0.92)
	post_mat.set_shader_parameter("damage", dmg)
	# Aula / Sin GPU: la viñeta a pantalla completa solo se dibuja cuando
	# transmite algo (Visión Detective o daño)
	post_rect.visible = not GameState.aula_gfx() or _detective_k > 0.01 or dmg > 0.01
	_hp_display = move_toward(_hp_display, GameState.health, delta * 60.0)
	if GameState.combo_count != _last_combo:
		if GameState.combo_count > _last_combo:
			_combo_pop = 1.0
		_last_combo = GameState.combo_count
	canvas.queue_redraw()


# ------------------------------------------------------------------ dibujo

func _draw_hud() -> void:
	var vs: Vector2 = canvas.size
	var title_f: Font = UIKit.title_font()
	var body_f: Font = UIKit.body_font()
	var bold_f: Font = UIKit.bold_font()
	var mono_f: Font = UIKit.mono_font()
	var in_play: bool = player != null and player.state != PlayerController.S.LOCKED and not _modal
	var in_cine: bool = CinematicManager.active

	# ---- objetivo (arriba izquierda)
	if _obj_title != "" and in_play:
		var p := Vector2(48, 52)
		# el recuadro abarca el título, el detalle y el objetivo opcional (nada queda
		# fuera ni se transparenta la geometría del nivel bajo el texto)
		var w: float = maxf(360.0, body_f.get_string_size(_obj_detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 40.0)
		w = maxf(w, title_f.get_string_size(_obj_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 40.0)
		var h: float = 74.0
		if MissionManager.optional_detail != "":
			w = maxf(w, body_f.get_string_size(MissionManager.optional_detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 40.0)
			h = 96.0
		# panel Dark-OS: esquina achaflanada, filo dorado y rótulo técnico
		p.y += 22.0
		h += 22.0
		if MissionManager.optional_detail != "":
			h += 12.0
		var o: Vector2 = p - Vector2(16, 52)
		_chamfer_panel(Rect2(o, Vector2(w + 8.0, h)), 20.0, Color(NIGHT.r, NIGHT.g, NIGHT.b, 0.86))
		canvas.draw_rect(Rect2(o, Vector2(3, h)), GOLD.lerp(Color.WHITE, _obj_flash))
		canvas.draw_string(mono_f, p - Vector2(0, 26), "OBJETIVO", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(STEEL.r, STEEL.g, STEEL.b, 0.85))
		canvas.draw_string(title_f, p + Vector2(0, 2), _obj_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, GOLD)
		canvas.draw_string(body_f, p + Vector2(0, 32), _obj_detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.85, 0.88, 0.92))
		if MissionManager.optional_detail != "":
			canvas.draw_line(p + Vector2(0, 46), p + Vector2(w - 40.0, 46), Color(STEEL.r, STEEL.g, STEEL.b, 0.22), 1.0)
			var dm: Vector2 = p + Vector2(5, 66)
			canvas.draw_polyline(PackedVector2Array([dm + Vector2(0, -5), dm + Vector2(5, 0), dm + Vector2(0, 5), dm + Vector2(-5, 0), dm + Vector2(0, -5)]), STEEL, 1.2, true)
			canvas.draw_string(body_f, p + Vector2(18, 72), MissionManager.optional_detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.6, 0.66, 0.72))

	if _boss_on and in_play and not in_cine:
		_draw_boss(vs, title_f, mono_f)

	var show_vitals: bool = in_play and player.profile != "child" and not vehicle_mode
	hud_logo.visible = show_vitals and player.profile == "batman" and not player.unarmored
	# con el mando táctil en pantalla, las esquinas inferiores son de los pulgares:
	# los vitales suben bajo el objetivo y el gadget activo se ve en su botón
	var touch: bool = TouchControls.shown
	if hud_logo.visible:
		hud_logo.position = Vector2(36, (TOUCH_VITALS_Y if touch else vs.y - 120.0) - 116.0)
	if show_vitals:
		_draw_vitals(vs, mono_f, bold_f)
		if player.can("gadget") and not touch:
			_draw_gadget(vs, mono_f, bold_f)
		_draw_stealth(vs, mono_f)
		_draw_combo(vs, title_f, mono_f)

	# ---- aviso contextual del jugador
	if player != null and player.prompt != "" and not _modal and not in_cine:
		# «TECLA  acción»: la tecla va en una pastilla dorada
		var key_s: String = ""
		var act_s: String = player.prompt
		var cut: int = player.prompt.find("  ")
		if cut > 0 and cut <= 14:
			key_s = player.prompt.substr(0, cut).to_upper()
			act_s = player.prompt.substr(cut + 2)
		var kw: float = (mono_f.get_string_size(key_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 20.0) if key_s != "" else 0.0
		var tw: float = bold_f.get_string_size(act_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + kw + (14.0 if key_s != "" else 0.0)
		var pp := Vector2(vs.x * 0.5 - tw * 0.5, vs.y - 196)
		canvas.draw_rect(Rect2(pp - Vector2(20, 30), Vector2(tw + 40, 46)), Color(0.008, 0.012, 0.02, 0.8))
		canvas.draw_rect(Rect2(pp - Vector2(20, 30), Vector2(tw + 40, 2)), GOLD)
		if key_s != "":
			canvas.draw_rect(Rect2(pp - Vector2(0, 21), Vector2(kw, 28)), GOLD)
			canvas.draw_string(mono_f, pp + Vector2(10, -1), key_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#020305"))
		canvas.draw_string(bold_f, pp + Vector2(kw + (14.0 if key_s != "" else 0.0), 0), act_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.92, 0.92, 0.9))

	# ---- pista
	if _hint_t > 0.0 and not _modal and not in_cine:
		var a: float = clampf(_hint_t, 0.0, 1.0) * clampf((7.0 - _hint_t) * 3.0, 0.0, 1.0)
		var hw: float = body_f.get_string_size(_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var hp := Vector2(vs.x * 0.5 - hw * 0.5, 150.0)   # bajo la barra del jefe
		canvas.draw_rect(Rect2(hp - Vector2(20, 28), Vector2(hw + 40, 42)), Color(0.02, 0.03, 0.05, 0.7 * a))
		canvas.draw_rect(Rect2(hp - Vector2(20, 28), Vector2(2, 42)), Color(STEEL.r, STEEL.g, STEEL.b, a))
		canvas.draw_string(body_f, hp, _hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.8, 0.86, 0.9, a))

	# ---- avisos (toasts)
	var ty: float = 250.0
	for t in _toasts:
		var a2: float = clampf(float(t[1]) * 2.0, 0.0, 1.0)
		var txt: String = t[0]
		var tw2: float = mono_f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var tp := Vector2(vs.x - tw2 - 70, ty)
		canvas.draw_rect(Rect2(tp - Vector2(18, 24), Vector2(tw2 + 36, 36)), Color(0.02, 0.025, 0.04, 0.8 * a2))
		canvas.draw_rect(Rect2(tp + Vector2(tw2 + 16, -24), Vector2(2, 36)), Color(GOLD.r, GOLD.g, GOLD.b, a2))
		canvas.draw_string(mono_f, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.9, 0.85, 0.7, a2))
		ty += 46.0

	# ---- análisis forense
	if _analysis_t > 0.0:
		var a3: float = clampf(_analysis_t, 0.0, 1.0) * clampf((7.5 - _analysis_t) * 4.0, 0.0, 1.0)
		# alto según el texto real: nunca se desborda
		var text_h: float = body_f.get_multiline_string_size(_analysis_text, HORIZONTAL_ALIGNMENT_LEFT, 516.0, 19).y
		var box := Rect2(vs.x - 620, vs.y * 0.5 - 120, 560, maxf(190.0, 104.0 + text_h + 10.0))
		canvas.draw_rect(box, Color(0.02, 0.04, 0.07, 0.86 * a3))
		canvas.draw_rect(box, Color(STEEL.r, STEEL.g, STEEL.b, 0.5 * a3), false, 1.0)
		canvas.draw_rect(Rect2(box.position, Vector2(box.size.x, 3)), Color(GOLD.r, GOLD.g, GOLD.b, a3))
		canvas.draw_string(mono_f, box.position + Vector2(22, 34), "ANÁLISIS · VISOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(STEEL.r, STEEL.g, STEEL.b, a3))
		canvas.draw_string(title_f, box.position + Vector2(22, 70), _analysis_title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(GOLD.r, GOLD.g, GOLD.b, a3))
		canvas.draw_multiline_string(body_f, box.position + Vector2(22, 104), _analysis_text, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 44, 19, -1, Color(0.86, 0.9, 0.94, a3))

	# ---- subtítulos
	if _sub_text != "" and bool(GameState.settings.get("subtitles", true)):
		var max_w: float = minf(1200.0, vs.x - 200.0)
		var sz: int = 24
		var lines: int = int(ceil(body_f.get_string_size(_sub_text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x / max_w))
		var by: float = vs.y - 96.0 - (lines - 1) * 30.0
		if TouchControls.shown:
			by = 300.0   # arriba: abajo están los pulgares
		var spk: String = ("◉ " if _sub_radio else "") + _sub_speaker
		var sw: float = bold_f.get_string_size(spk, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		canvas.draw_rect(Rect2(vs.x * 0.5 - max_w * 0.5 - 24, by - 56, max_w + 48, 30.0 * lines + 52), Color(0, 0, 0, 0.55 * _sub_alpha))
		canvas.draw_string(bold_f, Vector2(vs.x * 0.5 - sw * 0.5, by - 28), spk, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(_sub_color.r, _sub_color.g, _sub_color.b, _sub_alpha))
		canvas.draw_multiline_string(body_f, Vector2(vs.x * 0.5 - max_w * 0.5, by + 2), _sub_text, HORIZONTAL_ALIGNMENT_CENTER, max_w, sz, -1, Color(0.93, 0.94, 0.95, _sub_alpha))

	# ---- rótulo de capítulo
	if _card_t > 0.0:
		var a4: float = clampf(_card_t, 0.0, 1.0) * clampf((4.0 - _card_t) * 2.0, 0.0, 1.0)
		var cw: float = title_f.get_string_size(_card_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
		canvas.draw_string(title_f, Vector2(vs.x * 0.5 - cw * 0.5, vs.y * 0.3), _card_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color(GOLD.r, GOLD.g, GOLD.b, a4))
		canvas.draw_line(Vector2(vs.x * 0.5 - 140, vs.y * 0.3 + 18), Vector2(vs.x * 0.5 + 140, vs.y * 0.3 + 18), Color(STEEL.r, STEEL.g, STEEL.b, a4 * 0.6), 1.0)
		var sw2: float = body_f.get_string_size(_card_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		canvas.draw_string(body_f, Vector2(vs.x * 0.5 - sw2 * 0.5, vs.y * 0.3 + 52), _card_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.8, 0.84, 0.88, a4))

	# ---- máquina de escribir (intro)
	if _type_t >= 0.0:
		var a5: float = clampf((7.0 - _type_t), 0.0, 1.0)
		var n1: int = clampi(int(_type_t * 18.0), 0, _type_title.length())
		var n2: int = clampi(int((_type_t - 1.6) * 30.0), 0, _type_sub.length())
		canvas.draw_string(mono_f, Vector2(120, vs.y * 0.62), _type_title.substr(0, n1) + ("_" if int(_t * 3.0) % 2 == 0 else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(STEEL.r, STEEL.g, STEEL.b, a5))
		canvas.draw_string(body_f, Vector2(120, vs.y * 0.62 + 46), _type_sub.substr(0, n2), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.85, 0.85, 0.85, a5))


## Panel con la esquina superior derecha achaflanada (estilo Dark-OS).
func _draw_boss(vs: Vector2, title_f: Font, _mono_f: Font) -> void:
	# solo el nombre y la barra: los cambios de fase se ven (muescas y destello)
	var w: float = 760.0
	var x0: float = (vs.x - w) * 0.5
	var y0: float = 84.0
	var nw: float = title_f.get_string_size(_boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	canvas.draw_string(title_f, Vector2(vs.x * 0.5 - nw * 0.5, y0 - 14), _boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, GOLD.lerp(Color.WHITE, _boss_alert * 0.5))
	var bar := Rect2(Vector2(x0, y0), Vector2(w, 12))
	canvas.draw_rect(bar.grow(3.0), Color(NIGHT.r, NIGHT.g, NIGHT.b, 0.75))
	canvas.draw_rect(bar, Color(0.1, 0.11, 0.14, 0.95))
	canvas.draw_rect(Rect2(bar.position, Vector2(w * _boss_trail, 12)), Color(0.95, 0.85, 0.7, 0.5))
	canvas.draw_rect(Rect2(bar.position, Vector2(w * _boss_frac, 12)), RED.lerp(Color.WHITE, maxf(_boss_hit * 0.5, _boss_alert * 0.35)))
	for m in _boss_marks:
		var mx: float = x0 + w * float(m)
		canvas.draw_line(Vector2(mx, y0 - 3), Vector2(mx, y0 + 15), Color("#020305"), 3.0)
	canvas.draw_rect(bar, Color(STEEL.r, STEEL.g, STEEL.b, 0.45), false, 1.0)


func _chamfer_panel(r: Rect2, cut: float, col: Color) -> void:
	var p := r.position
	var s := r.size
	canvas.draw_colored_polygon(PackedVector2Array([p, p + Vector2(s.x - cut, 0), p + Vector2(s.x, cut), p + s, p + Vector2(0, s.y)]), col)
	canvas.draw_line(p + Vector2(s.x - cut, 0), p + Vector2(s.x, cut), Color(STEEL.r, STEEL.g, STEEL.b, col.a * 0.5), 1.0, true)


func _draw_vitals(vs: Vector2, mono_f: Font, bold_f: Font) -> void:
	var base := Vector2(56, TOUCH_VITALS_Y if TouchControls.shown else vs.y - 120)
	_chamfer_panel(Rect2(base - Vector2(20, 38), Vector2(448, 112)), 18.0, Color(NIGHT.r, NIGHT.g, NIGHT.b, 0.72))
	canvas.draw_string(mono_f, base - Vector2(0, 12), "INTEGRIDAD DEL TRAJE" if player != null and not player.unarmored else "INTEGRIDAD", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(STEEL.r, STEEL.g, STEEL.b, 0.85))
	if player == null or not (player.unarmored or player.wounded):
		var hp_s: String = "%d / %d" % [GameState.health, GameState.max_health]
		var hw2: float = mono_f.get_string_size(hp_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		canvas.draw_string(mono_f, base + Vector2(396 - hw2, -12), hp_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.87, 0.9, 0.92))
	if player != null and (player.unarmored or player.wounded):
		# Capítulo 2: sin Kevlar, cada golpe cuenta
		var tag: String = "HERIDO · BALA .38 · HOMBRO IZQ." if player.wounded else "SIN BLINDAJE · DAÑO RECIBIDO ×1,6"
		var pulse: float = 0.65 + 0.35 * sin(_t * (5.0 if player.wounded else 2.0))
		canvas.draw_string(mono_f, base + Vector2(110, -10), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(RED.r, RED.g, RED.b, pulse))
	var segs: int = 10
	var sw: float = 36.0
	for i in segs:
		var frac: float = clampf((_hp_display / GameState.max_health) * segs - i, 0.0, 1.0)
		var r := Rect2(base + Vector2(i * (sw + 4.0), 0), Vector2(sw, 14))
		canvas.draw_rect(r, Color(0.12, 0.14, 0.18, 0.9))
		if frac > 0.0:
			var col: Color = STEEL if GameState.health > 35 else RED
			canvas.draw_rect(Rect2(r.position, Vector2(sw * frac, 14)), col)
	# miedo
	canvas.draw_string(mono_f, base + Vector2(0, 42), "MIEDO", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(GOLD.r, GOLD.g, GOLD.b, 0.85))
	var fw: float = 260.0
	canvas.draw_rect(Rect2(base + Vector2(64, 32), Vector2(fw, 8)), Color(0.1, 0.1, 0.08, 0.9))
	canvas.draw_rect(Rect2(base + Vector2(64, 32), Vector2(fw * GameState.fear_level / 100.0, 8)), GOLD)
	for i in range(1, 4):
		canvas.draw_line(base + Vector2(64 + fw * i / 4.0, 30), base + Vector2(64 + fw * i / 4.0, 42), Color(0.008, 0.012, 0.02, 0.9), 2.0)
	canvas.draw_string(mono_f, base + Vector2(336, 42), "INT %d" % GameState.intelligence, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.8, 0.85, 0.9))


func _draw_gadget(vs: Vector2, mono_f: Font, bold_f: Font) -> void:
	var g: String = GameState.current_gadget()
	if not GameState.GADGETS.has(g):
		return   # sin gadgets (Bruce Wayne en la mansión)
	var info: Dictionary = GameState.GADGETS[g]
	var c := Vector2(vs.x - 130, vs.y - 110)
	canvas.draw_circle(c, 56.0, Color(NIGHT.r, NIGHT.g, NIGHT.b, 0.78))
	canvas.draw_arc(c, 56.0, 0, TAU, 56, Color(STEEL.r, STEEL.g, STEEL.b, 0.4), 1.2, true)
	canvas.draw_arc(c, 49.0, 0, TAU, 56, Color(0.008, 0.012, 0.02, 0.6), 6.0, true)
	# índice del gadget activo
	var gl: Array = GameState.GADGETS.keys()
	for i in gl.size():
		var pa: float = -PI * 0.5 + (float(i) - (gl.size() - 1) * 0.5) * 0.32
		canvas.draw_arc(c, 62.0, pa - 0.12, pa + 0.12, 6, GOLD if gl[i] == g else Color(0.23, 0.27, 0.31), 3.0, true)
	if g == "disco":
		var bat := Batarang.shape(2.4)
		for i in bat.size():
			bat[i] = c + bat[i]
		canvas.draw_colored_polygon(bat, Color("#1b2230"))
		bat.append(bat[0])
		canvas.draw_polyline(bat, STEEL, 2.0, true)
	else:
		for i in 5:
			var a2: float = TAU * i / 5.0
			canvas.draw_circle(c + Vector2(cos(a2), sin(a2)) * 10.0, 13.0, Color(0.55, 0.6, 0.66, 0.5))
		canvas.draw_string(mono_f, c + Vector2(26, 40), "x%d" % GameState.smoke_charges, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)
	var name_s: String = String(info["name"]).to_upper()
	var nw: float = mono_f.get_string_size(name_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	canvas.draw_string(mono_f, c + Vector2(-nw * 0.5, 78), name_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.8, 0.84, 0.88))
	canvas.draw_string(mono_f, c + Vector2(-110, -64), "%s · %s" % [InputSetup.label_for("gadget_use"), InputSetup.label_for("gadget_next")], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.6, 0.65, 0.7, 0.8))


func _draw_stealth(vs: Vector2, mono_f: Font) -> void:
	var c := Vector2(vs.x - 110, 80)
	var v: float = GameState.visibility
	# quién nos persigue se consulta 6 veces por segundo, no en cada fotograma
	if _t >= _hunted_next:
		_hunted_next = _t + 0.16
		_hunted = false
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.call("is_in_combat"):
				_hunted = true
				break
	var hunted: bool = _hunted
	var col: Color = STEEL
	var label: String = "OCULTO"
	if hunted:
		col = RED
		label = "DETECTADO"
	elif v > 0.6:
		col = Color(0.9, 0.82, 0.6)
		label = "EXPUESTO"
	elif v > 0.25:
		col = GOLD
		label = "PENUMBRA"
	var open_k: float = clampf(v, 0.1, 1.0)
	var pts := PackedVector2Array()
	for i in 17:
		var t: float = float(i) / 16.0
		pts.append(c + Vector2(lerpf(-34, 34, t), -sin(t * PI) * 18.0 * open_k))
	for i in 17:
		var t2: float = 1.0 - float(i) / 16.0
		pts.append(c + Vector2(lerpf(-34, 34, t2), sin(t2 * PI) * 18.0 * open_k))
	canvas.draw_polyline(pts, col, 2.0, true)
	canvas.draw_circle(c, 7.0 * open_k + 2.0, col)
	var lw: float = mono_f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	canvas.draw_string(mono_f, c + Vector2(-lw * 0.5, 44), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
	var vw: float = mono_f.get_string_size("VISIBILIDAD", HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	canvas.draw_string(mono_f, c + Vector2(-vw * 0.5, -32), "VISIBILIDAD", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.44, 0.51, 0.56))
	var lvl: int = 4 if hunted else (3 if v > 0.6 else (2 if v > 0.25 else 1))
	for i in 4:
		canvas.draw_rect(Rect2(c + Vector2(-46 + i * 24.0, 56), Vector2(20, 3)), col if i < lvl else Color(0.16, 0.19, 0.22))
	if GameState.detective_mode:
		# «◈ VISOR ANALÍTICO · PISTAS: 2/4» en una sola línea (no tapa la barra del jefe)
		var head := "◈ VISOR ANALÍTICO"
		var hw: float = mono_f.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var cnt: String = ("  ·  " + det_counter) if det_counter != "" else ""
		var cw: float = mono_f.get_string_size(cnt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var x0: float = vs.x * 0.5 - (hw + cw) * 0.5
		canvas.draw_string(mono_f, Vector2(x0, 44), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, STEEL)
		if cnt != "":
			canvas.draw_string(mono_f, Vector2(x0 + hw, 44), cnt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, DetVision.AMBER)


func _draw_combo(vs: Vector2, title_f: Font, mono_f: Font) -> void:
	if GameState.combo_count < 2:
		return
	var p := Vector2(vs.x * 0.5 + 140, vs.y * 0.3) if TouchControls.shown else Vector2(vs.x - 260, vs.y * 0.42)
	var sz: int = int(64 + _combo_pop * 18.0)
	canvas.draw_string(title_f, p, "x%d" % GameState.combo_count, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, GOLD)
	var k: float = clampf(GameState.combo_timer / 2.4, 0.0, 1.0)
	canvas.draw_rect(Rect2(p + Vector2(0, 16), Vector2(150 * k, 3)), STEEL)
	if GameState.combo_count >= 6:
		canvas.draw_string(mono_f, p + Vector2(0, 44), "DERRIBO ESPECIAL · %s" % InputSetup.label_for("attack_heavy"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.9, 0.7))


# ------------------------------------------------------------------ modales

func _modal_panel(title: String, width: float) -> VBoxContainer:
	_modal = true
	CinematicManager.ui_modal = true
	for c in modal_root.get_children():
		c.queue_free()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	panel.add_theme_stylebox_override("panel", UIKit.panel_style(Color(0.79, 0.63, 0.29, 0.6), 0.95))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(UIKit.label(title, 28, GOLD, UIKit.title_font()))
	return box


func _close_modal() -> void:
	_modal = false
	_doc_open = false
	CinematicManager.ui_modal = false
	for c in modal_root.get_children():
		c.queue_free()


func show_deduction(prompt: String, options: PackedStringArray, correct: int, cb: Callable) -> void:
	var box: VBoxContainer = _modal_panel(prompt, 980.0)
	var hint_l: Label = UIKit.label("Pruebas: " + ", ".join(_clue_titles()), 17, STEEL, UIKit.mono_font())
	hint_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint_l)
	var first: Button = null
	for i in options.size():
		var b := Button.new()
		b.text = options[i]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 70)
		var idx: int = i
		b.pressed.connect(func() -> void:
			AudioManager.play("ui_select")
			_close_modal()
			if player != null:
				player.lock(false)
			cb.call(idx == correct))
		box.add_child(b)
		if first == null:
			first = b
	if first != null:
		first.call_deferred("grab_focus")


func _clue_titles() -> Array:
	var out: Array = []
	for id in GameState.clues:
		out.append(String(GameState.CLUES[id]["title"]))
	return out


func _on_choice(prompt: String, options: PackedStringArray) -> void:
	var box: VBoxContainer = _modal_panel(prompt, 820.0)
	var first: Button = null
	for i in options.size():
		var b := Button.new()
		b.text = options[i]
		b.custom_minimum_size = Vector2(0, 60)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var idx: int = i
		b.pressed.connect(func() -> void:
			AudioManager.play("ui_select")
			_close_modal()
			DialogueManager.choose(idx))
		box.add_child(b)
		if first == null:
			first = b
	if first != null:
		first.call_deferred("grab_focus")


func show_summary(title: String, sub: String, rows: Array, cb: Callable) -> void:
	var box: VBoxContainer = _modal_panel(title, 760.0)
	var s: Label = UIKit.label(sub, 20, Color(0.8, 0.84, 0.88))
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(s)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for r in rows:
		grid.add_child(UIKit.label(String(r[0]), 19, Color(0.65, 0.7, 0.76), UIKit.body_font()))
		grid.add_child(UIKit.label(String(r[1]), 19, GOLD, UIKit.mono_font()))
	var b := Button.new()
	b.text = "Volver al menú principal"
	b.pressed.connect(func() -> void:
		_close_modal()
		cb.call())
	box.add_child(b)
	b.call_deferred("grab_focus")


## Lector de documentos (periódicos, informes): texto con ajuste de línea
## por palabras dentro de márgenes y scroll solo vertical. Emite
## document_closed al cerrarse.
signal document_closed
var _doc_open: bool = false

func show_document(title: String, kicker: String, paragraphs: Array) -> void:
	var box: VBoxContainer = _modal_panel(title, 900.0)
	_doc_open = true
	if kicker != "":
		box.add_child(UIKit.label(kicker, 16, STEEL, UIKit.mono_font()))
	var rule := ColorRect.new()
	rule.color = Color(GOLD.r, GOLD.g, GOLD.b, 0.6)
	rule.custom_minimum_size = Vector2(0, 2)
	box.add_child(rule)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.custom_minimum_size = Vector2(0, 460)
	scroll.follow_focus = true
	box.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["margin_left", "margin_right"]:
		margin.add_theme_constant_override(side, 28)
	for side in ["margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 12)
	scroll.add_child(margin)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 16)
	margin.add_child(col)
	for p in paragraphs:
		var head: bool = String(p).begins_with("# ")
		var txt: String = String(p).substr(2) if head else String(p)
		var l: Label = UIKit.label(txt, 26 if head else 20, GOLD if head else Color(0.86, 0.89, 0.93), UIKit.title_font() if head else UIKit.body_font())
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size = Vector2(1, 0)
		col.add_child(l)
	var b := Button.new()
	b.text = "Dejar el periódico  ·  Esc / E"
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	b.z_index = 10
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.pressed.connect(close_document)
	box.add_child(b)
	b.call_deferred("grab_focus")
	# solo el botón (y el scroll) reciben el ratón: textos y separadores no lo tapan
	for n in [rule, margin, col]:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for l in col.get_children():
		(l as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


func close_document() -> void:
	if not _doc_open:
		return
	AudioManager.play("ui_select")
	_close_modal()
	document_closed.emit()


func _input(event: InputEvent) -> void:
	# atajos para cerrar el periódico: Esc o E (interactuar)
	if _doc_open and event.is_pressed() and not event.is_echo() 			and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause") or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		close_document()
