class_name CinematicLayer
extends CanvasLayer
## Interfaz de las cinemáticas (instanciada por CinematicManager desde
## CinematicLayer.tscn): franjas negras animadas, panel de diálogo de novela
## gráfica con retrato y texto a máquina de escribir, rótulos de ubicación y de
## capítulo, marcadores tácticos sobre el mundo, barrido del visor y fundidos.

const ABYSS := Color("#020305")
const NIGHT := Color("#070B12")
const STEEL := Color("#8FB3C4")
const GOLD := Color("#C9A24B")
const RED := Color("#DC2626")

const BAR_H := 128.0
const CHARS_PER_SEC := 46.0

var root: Control
var bar_top: ColorRect
var bar_bot: ColorRect
var overlay: Control
var panel: Control
var portrait: CinePortrait
var name_label: Label
var role_label: Label
var text_label: Label
var fade: ColorRect

var _bar_k: float = 0.0
var _panel_k: float = 0.0
var _panel_goal: float = 0.0
var _type_pos: float = 0.0
var _type_pause: float = 0.0
var _total_chars: int = 0
var _tick: int = 0
var _accent: Color = GOLD
var _t: float = 0.0

var skip_progress: float = 0.0
var scan_k: float = 0.0
var _scan_goal: float = 0.0

# rótulo de ubicación (máquina de escribir)
var _cap_title: String = ""
var _cap_sub: String = ""
var _cap_t: float = -1.0
var _cap_dur: float = 6.0

# rótulo de capítulo
var _card: Array = []      # [antetítulo, título, subtítulo]
var _card_a: float = 0.0
var _card_goal: float = 0.0

# marcadores tácticos: {target, pos, text, color, t}
var _marks: Array = []

# decisiones
var choice_index: int = 0
var _choice_opts: PackedStringArray = PackedStringArray()
var _choice_rects: Array = []


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	overlay = Control.new()
	overlay.name = "Overlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	root.add_child(overlay)

	bar_top = _make_bar("LetterboxTop", true)
	bar_bot = _make_bar("LetterboxBottom", false)
	_build_panel()

	fade = ColorRect.new()
	fade.name = "Fade"
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)

	# los rótulos de capítulo van sobre el fundido
	var card_layer := Control.new()
	card_layer.name = "ChapterCard"
	card_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_layer.draw.connect(_draw_card.bind(card_layer))
	root.add_child(card_layer)
	visible = false


func _make_bar(n: String, top: bool) -> ColorRect:
	var r := ColorRect.new()
	r.name = n
	r.color = ABYSS
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.anchor_right = 1.0
	if top:
		r.anchor_top = 0.0
		r.anchor_bottom = 0.0
	else:
		r.anchor_top = 1.0
		r.anchor_bottom = 1.0
	root.add_child(r)
	return r


func _build_panel() -> void:
	panel = Control.new()
	panel.name = "DialoguePanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -680.0
	panel.offset_right = 680.0
	panel.offset_top = -292.0
	panel.offset_bottom = -52.0
	panel.draw.connect(_draw_panel)
	root.add_child(panel)

	portrait = CinePortrait.new()
	portrait.name = "Portrait"
	portrait.position = Vector2(22, 20)
	portrait.size = Vector2(200, 200)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(portrait)

	name_label = Label.new()
	name_label.name = "Speaker"
	name_label.position = Vector2(256, 20)
	name_label.add_theme_font_override("font", UIKit.title_font())
	name_label.add_theme_font_size_override("font_size", 30)
	name_label.add_theme_color_override("font_color", GOLD)
	panel.add_child(name_label)

	role_label = Label.new()
	role_label.name = "Role"
	role_label.position = Vector2(258, 62)
	role_label.add_theme_font_override("font", UIKit.mono_font())
	role_label.add_theme_font_size_override("font_size", 15)
	role_label.add_theme_color_override("font_color", Color(STEEL.r, STEEL.g, STEEL.b, 0.85))
	panel.add_child(role_label)

	text_label = Label.new()
	text_label.name = "Text"
	text_label.position = Vector2(256, 96)
	text_label.size = Vector2(1060, 120)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.add_theme_font_override("font", UIKit.body_font())
	text_label.add_theme_font_size_override("font_size", 25)
	text_label.add_theme_color_override("font_color", Color(0.92, 0.93, 0.94))
	text_label.add_theme_constant_override("line_spacing", 6)
	text_label.visible_characters = 0
	panel.add_child(text_label)
	panel.modulate.a = 0.0


# ------------------------------------------------------------------ API

func reset() -> void:
	_bar_k = 0.0
	_panel_k = 0.0
	_panel_goal = 0.0
	panel.modulate.a = 0.0
	skip_progress = 0.0
	scan_k = 0.0
	_scan_goal = 0.0
	_cap_t = -1.0
	_card_a = 0.0
	_card_goal = 0.0
	_marks.clear()
	fade.color.a = 0.0
	_apply_bars()


func letterbox(on: bool, dur: float) -> Tween:
	var t := create_tween()
	t.tween_method(_set_bar_k, _bar_k, 1.0 if on else 0.0, maxf(dur, 0.01)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	return t


func _set_bar_k(v: float) -> void:
	_bar_k = v
	_apply_bars()


func _apply_bars() -> void:
	bar_top.offset_bottom = BAR_H * _bar_k
	bar_bot.offset_top = -BAR_H * _bar_k


func fade_to(alpha: float, dur: float) -> Tween:
	var t := create_tween()
	t.tween_property(fade, "color:a", alpha, maxf(dur, 0.01))
	return t


func show_line(cast: Dictionary, text: String, expression: String) -> void:
	_accent = cast.get("color", GOLD)
	name_label.text = String(cast.get("name", "")).to_upper()
	name_label.add_theme_color_override("font_color", _accent)
	role_label.text = String(cast.get("role", ""))
	portrait.setup(String(cast.get("portrait", "system")), expression, bool(cast.get("radio", false)), _accent)
	text_label.text = text
	text_label.visible_characters = 0
	_total_chars = text_label.get_total_character_count()
	_type_pos = 0.0
	_type_pause = 0.0
	_panel_goal = 1.0
	portrait.talking = true


func show_choice(cast: Dictionary, prompt: String, options: PackedStringArray) -> void:
	show_line(cast, prompt, "neutral")
	finish_typing()
	_choice_opts = options
	choice_index = 0


func hide_choice() -> void:
	_choice_opts = PackedStringArray()
	_choice_rects.clear()


func option_at(screen_pos: Vector2) -> int:
	for i in _choice_rects.size():
		if (_choice_rects[i] as Rect2).has_point(screen_pos):
			return i
	return -1


func hide_line() -> void:
	_panel_goal = 0.0
	portrait.talking = false


func is_typing() -> bool:
	return text_label.visible_characters >= 0 and text_label.visible_characters < _total_chars


func finish_typing() -> void:
	text_label.visible_characters = -1
	portrait.talking = false


func caption(title: String, sub: String, dur: float = 6.5) -> void:
	_cap_title = title
	_cap_sub = sub
	_cap_dur = dur
	_cap_t = 0.0


func chapter_card(kicker: String, title: String, sub: String) -> void:
	_card = [kicker, title, sub]
	_card_goal = 1.0


func hide_card() -> void:
	_card_goal = 0.0


func set_scan(on: bool) -> void:
	_scan_goal = 1.0 if on else 0.0


func add_mark(target: Variant, text: String, color: Color, row: int = 0, box: Vector2 = Vector2(70, 190)) -> void:
	_marks.append({"target": target, "text": text, "color": color, "t": 0.0, "row": row, "box": box})


func clear_marks() -> void:
	_marks.clear()


# ------------------------------------------------------------------ bucle

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_panel_k = move_toward(_panel_k, _panel_goal, delta * 5.0)
	panel.modulate.a = _panel_k
	panel.offset_top = -292.0 + (1.0 - _panel_k) * 24.0
	panel.offset_bottom = -52.0 + (1.0 - _panel_k) * 24.0
	scan_k = move_toward(scan_k, _scan_goal, delta * 2.5)
	_card_a = move_toward(_card_a, _card_goal, delta * 1.4)
	if _cap_t >= 0.0:
		_cap_t += delta
		if _cap_t > _cap_dur:
			_cap_t = -1.0
	for m in _marks:
		m["t"] = float(m["t"]) + delta
	# máquina de escribir con pausas en la puntuación
	if is_typing():
		if _type_pause > 0.0:
			_type_pause -= delta
		else:
			_type_pos += delta * CHARS_PER_SEC
			var n: int = mini(int(_type_pos), _total_chars)
			if n != text_label.visible_characters:
				text_label.visible_characters = n
				var ch: String = text_label.text.substr(n - 1, 1) if n > 0 else ""
				if ch in [".", "?", "!", "…", ":"]:
					_type_pause = 0.22
				elif ch in [",", ";"]:
					_type_pause = 0.09
				_tick += 1
				if _tick % 3 == 0 and ch != " ":
					AudioManager.play("type", Vector2.INF, -26.0, 0.15)
			if n >= _total_chars:
				text_label.visible_characters = -1
				portrait.talking = false
	overlay.queue_redraw()
	panel.queue_redraw()
	for c in root.get_children():
		if c.name == "ChapterCard":
			(c as Control).queue_redraw()


# ------------------------------------------------------------------ dibujo

func _draw_panel() -> void:
	var s: Vector2 = panel.size
	var a: float = 1.0
	# sombra, fondo y marco dorado con esquinas biseladas
	panel.draw_rect(Rect2(Vector2(10, 14), s), Color(0, 0, 0, 0.45 * a))
	var cut: float = 18.0
	var frame := PackedVector2Array([
		Vector2(cut, 0), Vector2(s.x - cut, 0), Vector2(s.x, cut), Vector2(s.x, s.y - cut),
		Vector2(s.x - cut, s.y), Vector2(cut, s.y), Vector2(0, s.y - cut), Vector2(0, cut),
	])
	panel.draw_colored_polygon(frame, Color(ABYSS.r, ABYSS.g, ABYSS.b, 0.95))
	var closed := frame.duplicate()
	closed.append(frame[0])
	panel.draw_polyline(closed, Color(GOLD.r, GOLD.g, GOLD.b, 0.9), 2.0, true)
	# filete interior y textura de trama
	var inner := Rect2(Vector2(8, 8), s - Vector2(16, 16))
	panel.draw_rect(inner, Color(GOLD.r, GOLD.g, GOLD.b, 0.16), false, 1.0)
	var y: float = 12.0
	while y < s.y - 12.0:
		panel.draw_line(Vector2(240, y), Vector2(s.x - 14, y), Color(1, 1, 1, 0.012), 1.0)
		y += 4.0
	# marco del retrato (dorado envejecido; doble filete e insignia para Batman / Bruce Wayne)
	var hero: bool = portrait.who == "batman" or portrait.who.begins_with("bruce")
	panel.draw_rect(Rect2(Vector2(18, 16), Vector2(208, 208)), Color(GOLD.r, GOLD.g, GOLD.b, 0.95 if hero else 0.55), false, 3.0 if hero else 1.0)
	# escuadras doradas en las esquinas del retrato (Dark-OS)
	for k in [[Vector2(12, 10), Vector2(1, 1)], [Vector2(232, 10), Vector2(-1, 1)], [Vector2(12, 230), Vector2(1, -1)], [Vector2(232, 230), Vector2(-1, -1)]]:
		var c0: Vector2 = k[0]
		var dd: Vector2 = k[1]
		panel.draw_polyline(PackedVector2Array([c0 + Vector2(0, 22 * dd.y), c0, c0 + Vector2(22 * dd.x, 0)]), GOLD, 3.0)
	if hero:
		panel.draw_rect(Rect2(Vector2(13, 11), Vector2(218, 218)), Color(GOLD.r, GOLD.g, GOLD.b, 0.4), false, 1.0)
		for c in [Vector2(13, 11), Vector2(231, 11), Vector2(13, 229), Vector2(231, 229)]:
			panel.draw_rect(Rect2(c - Vector2(4, 4), Vector2(8, 8)), GOLD)
		var logo: Texture2D = UIKit.logo_texture()
		if logo != null:
			var br := Rect2(Vector2(164, 192), Vector2(50, 25))
			panel.draw_rect(br.grow(3.0), Color(ABYSS.r, ABYSS.g, ABYSS.b, 0.95))
			panel.draw_rect(br.grow(3.0), Color(GOLD.r, GOLD.g, GOLD.b, 0.8), false, 1.0)
			panel.draw_texture_rect(logo, br, false, GOLD)
	panel.draw_line(Vector2(240, 88), Vector2(s.x - 40, 88), Color(_accent.r, _accent.g, _accent.b, 0.35), 1.0)
	panel.draw_rect(Rect2(Vector2(240, 22), Vector2(4, 54)), _accent)
	# opciones de decisión (sobre el panel)
	_choice_rects.clear()
	if not _choice_opts.is_empty():
		var bf: Font = UIKit.body_font()
		var oh: float = 58.0
		var top: float = -(oh + 10.0) * _choice_opts.size() - 14.0
		for i in _choice_opts.size():
			var r := Rect2(Vector2(240, top + i * (oh + 10.0)), Vector2(s.x - 260, oh))
			var sel: bool = i == choice_index
			panel.draw_rect(r, Color(ABYSS.r, ABYSS.g, ABYSS.b, 0.94))
			panel.draw_rect(r, Color(GOLD.r, GOLD.g, GOLD.b, 0.95 if sel else 0.35), false, 2.0 if sel else 1.0)
			if sel:
				panel.draw_rect(Rect2(r.position, Vector2(5, oh)), GOLD)
			panel.draw_string(UIKit.mono_font(), r.position + Vector2(20, 36), "%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(STEEL.r, STEEL.g, STEEL.b, 0.8))
			panel.draw_string(bf, r.position + Vector2(52, 37), _choice_opts[i], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 70, 21, Color(1, 1, 1, 1.0 if sel else 0.7))
			_choice_rects.append(Rect2(panel.global_position + r.position, r.size))
		return
	# indicador de continuar
	if not is_typing() and _panel_k > 0.9:
		var bob: float = sin(_t * 5.0) * 3.0
		var p := Vector2(s.x - 54, s.y - 34 + bob)
		panel.draw_colored_polygon(PackedVector2Array([p, p + Vector2(16, 0), p + Vector2(8, 10)]), GOLD)
		var hint: String = "CONTINUAR · %s / CLIC" % InputSetup.label_for("jump").to_upper()
		var f: Font = UIKit.mono_font()
		var w: float = f.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		panel.draw_string(f, Vector2(s.x - 66 - w, s.y - 22), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(STEEL.r, STEEL.g, STEEL.b, 0.7))


func _draw_overlay() -> void:
	var vs: Vector2 = overlay.size
	var mono: Font = UIKit.mono_font()
	var body: Font = UIKit.body_font()
	# barrido del visor de WayneTech
	if scan_k > 0.01:
		overlay.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.25, 0.45, 0.6, 0.12 * scan_k))
		var gx: float = 0.0
		while gx < vs.x:
			overlay.draw_line(Vector2(gx, 0), Vector2(gx, vs.y), Color(STEEL.r, STEEL.g, STEEL.b, 0.035 * scan_k), 1.0)
			gx += 64.0
		var sy: float = fmod(_t * 420.0, vs.y + 200.0) - 100.0
		overlay.draw_rect(Rect2(0, sy - 2, vs.x, 4), Color(0.6, 0.9, 1.0, 0.35 * scan_k))
		overlay.draw_rect(Rect2(0, sy - 60, vs.x, 58), Color(0.6, 0.9, 1.0, 0.04 * scan_k))
		overlay.draw_string(mono, Vector2(80, BAR_H + 52), "VISOR WAYNETECH · ANÁLISIS TÁCTICO", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(STEEL.r, STEEL.g, STEEL.b, 0.9 * scan_k))
		overlay.draw_string(mono, Vector2(80, BAR_H + 78), "LAT 40.71 · LON -74.00 · CALLE GRANT · LLUVIA 92%", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(STEEL.r, STEEL.g, STEEL.b, 0.6 * scan_k))
	# marcadores tácticos proyectados desde el mundo
	var xf: Transform2D = overlay.get_viewport().get_canvas_transform()
	if GameState.camera != null and is_instance_valid(GameState.camera) and GameState.camera.is_inside_tree():
		xf = GameState.camera.get_viewport().get_canvas_transform()
	for m in _marks:
		var tgt: Variant = m["target"]
		var wp: Vector2
		if tgt is Node2D:
			if not is_instance_valid(tgt):
				continue
			wp = (tgt as Node2D).global_position
		else:
			wp = tgt
		var sp: Vector2 = xf * wp
		var zoom: float = xf.get_scale().x
		var k: float = clampf(float(m["t"]) * 2.5, 0.0, 1.0)
		var col: Color = m["color"]
		var box: Vector2 = m.get("box", Vector2(70, 190))
		var bw: float = box.x * zoom
		var bh: float = box.y * zoom
		var rect := Rect2(sp + Vector2(-bw * 0.5, -bh), Vector2(bw, bh)).grow((1.0 - k) * 40.0)
		var c: float = 16.0
		var ca := Color(col.r, col.g, col.b, k)
		for corner in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
			var cv: Vector2 = corner
			var dx: float = c if cv.x == rect.position.x else -c
			var dy: float = c if cv.y == rect.position.y else -c
			overlay.draw_line(cv, cv + Vector2(dx, 0), ca, 2.5)
			overlay.draw_line(cv, cv + Vector2(0, dy), ca, 2.5)
		var lp := Vector2(rect.end.x + 8, rect.position.y + 10 - int(m.get("row", 0)) * 40.0)
		overlay.draw_line(Vector2(rect.end.x, rect.position.y + 14), lp + Vector2(26, -14), ca, 1.5)
		var txt: String = String(m["text"])
		var shown: String = txt.substr(0, int(float(m["t"]) * 40.0))
		var w: float = mono.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		overlay.draw_rect(Rect2(lp + Vector2(26, -34), Vector2(w + 16, 28)), Color(ABYSS.r, ABYSS.g, ABYSS.b, 0.8 * k))
		overlay.draw_string(mono, lp + Vector2(34, -14), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ca)
	# rótulo de ubicación a máquina de escribir
	if _cap_t >= 0.0:
		var a: float = clampf(_cap_dur - _cap_t, 0.0, 1.0)
		var n1: int = clampi(int(_cap_t * 20.0), 0, _cap_title.length())
		var n2: int = clampi(int((_cap_t - 1.2) * 32.0), 0, _cap_sub.length())
		var cursor: String = "_" if int(_t * 3.0) % 2 == 0 else ""
		var base := Vector2(110, BAR_H + 96)
		overlay.draw_rect(Rect2(base + Vector2(-24, -40), Vector2(4, 84)), Color(GOLD.r, GOLD.g, GOLD.b, a))
		overlay.draw_string(mono, base, _cap_title.substr(0, n1) + cursor, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(STEEL.r, STEEL.g, STEEL.b, a))
		overlay.draw_string(body, base + Vector2(0, 40), _cap_sub.substr(0, n2), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.85, 0.85, 0.85, a))
	# saltar escena (mantener)
	if _bar_k > 0.5:
		var lbl: String = "Mantén %s · Saltar escena" % InputSetup.label_for("pause")
		var lw: float = mono.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var lpos := Vector2(vs.x - lw - 70, BAR_H * _bar_k - 46)
		var la: float = 0.45 + 0.55 * skip_progress
		overlay.draw_string(mono, lpos, lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(STEEL.r, STEEL.g, STEEL.b, la))
		var cc := Vector2(vs.x - 46, lpos.y - 5)
		overlay.draw_arc(cc, 11.0, 0, TAU, 24, Color(STEEL.r, STEEL.g, STEEL.b, 0.3), 2.0, true)
		if skip_progress > 0.0:
			overlay.draw_arc(cc, 11.0, -PI * 0.5, -PI * 0.5 + TAU * skip_progress, 24, GOLD, 3.0, true)


func _draw_card(ctrl: Control) -> void:
	if _card_a <= 0.01 or _card.size() < 3:
		return
	var vs: Vector2 = ctrl.size
	var a: float = _card_a
	var title_f: Font = UIKit.title_font()
	var mono: Font = UIKit.mono_font()
	var body: Font = UIKit.body_font()
	var y: float = vs.y * 0.44
	var k: String = _card[0]
	var kw: float = mono.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	ctrl.draw_string(mono, Vector2(vs.x * 0.5 - kw * 0.5, y - 70), k, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(STEEL.r, STEEL.g, STEEL.b, a))
	var t: String = _card[1]
	var tw: float = title_f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
	ctrl.draw_string(title_f, Vector2(vs.x * 0.5 - tw * 0.5, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Color(GOLD.r, GOLD.g, GOLD.b, a))
	var lw: float = 220.0 * a
	ctrl.draw_line(Vector2(vs.x * 0.5 - lw, y + 26), Vector2(vs.x * 0.5 + lw, y + 26), Color(GOLD.r, GOLD.g, GOLD.b, 0.6 * a), 1.5)
	var s: String = _card[2]
	var sw: float = body.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	ctrl.draw_string(body, Vector2(vs.x * 0.5 - sw * 0.5, y + 70), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.85, 0.87, 0.9, a))
