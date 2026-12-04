extends Control
## Pantalla de título: cielo tormentoso, horizonte, lluvia, menú principal.

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")

var menu: VBoxContainer
var deco: Control
var fade: ColorRect
var _t: float = 0.0
var _flash: float = 0.0
var _next_flash: float = 4.0
var sky_mat: ShaderMaterial
var controls_panel: PanelContainer
var chapters_panel: PanelContainer
var chapter_desc: Label
var _starting: bool = false


func _ready() -> void:
	theme = UIKit.theme()
	GameState.in_level = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var sky := ColorRect.new()
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://scenes/shaders/sky.gdshader")
	sky_mat.set_shader_parameter("moon_pos", Vector2(0.72, 0.22))
	sky.material = sky_mat
	add_child(sky)

	deco = Control.new()
	deco.set_anchors_preset(Control.PRESET_FULL_RECT)
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deco.draw.connect(_draw_deco)
	add_child(deco)

	var rain := CPUParticles2D.new()
	rain.amount = 900
	rain.lifetime = 0.8
	rain.preprocess = 1.0
	rain.position = Vector2(1000, -60)
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(1300, 10)
	rain.direction = Vector2(-0.15, 1.0)
	rain.spread = 2.0
	rain.initial_velocity_min = 1600.0
	rain.initial_velocity_max = 2000.0
	rain.texture = FX.streak_texture()
	rain.particle_flag_align_y = true
	rain.color = Color(0.68, 0.76, 0.86, 0.3)
	add_child(rain)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 140)
	margin.add_theme_constant_override("margin_top", 220)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)
	col.add_child(UIKit.label(GameState.GAME_TITLE, 84, GOLD, UIKit.title_font()))
	col.add_child(UIKit.label("GOTHAM · 1990 — 2012", 22, STEEL, UIKit.mono_font()))
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 70)
	col.add_child(sp)
	menu = VBoxContainer.new()
	menu.custom_minimum_size = Vector2(420, 0)
	menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	menu.add_theme_constant_override("separation", 10)
	col.add_child(menu)
	var cont := _button("Continuar", _on_continue)
	cont.disabled = not CampaignManager.is_playable(CampaignManager.current_chapter)
	if not cont.disabled:
		var parts: Array = CampaignManager.chapter(CampaignManager.current_chapter).get("parts", [])
		var pi: int = clampi(CampaignManager.current_part, 0, parts.size() - 1)
		cont.text = "Continuar · Cap. %d · %s" % [CampaignManager.current_chapter, String(parts[pi][0]).get_slice(" · ", 0)]
	_button("Nueva partida", _on_new)
	_button("Capítulos", _on_chapters)
	_button("Controles", _on_controls)
	var hub := _button("Volver al Hub DC Universe", func() -> void: CampaignManager.return_to_hub())
	if not CampaignManager.can_return_to_hub():
		hub.disabled = true
		hub.tooltip_text = "Disponible en la versión web del Hub"
	if not OS.has_feature("web"):
		_button("Salir", func() -> void: get_tree().quit())
	(cont if not cont.disabled else menu.get_child(1) as Button).call_deferred("grab_focus")

	controls_panel = PanelContainer.new()
	controls_panel.visible = false
	controls_panel.position = Vector2(700, 260)
	controls_panel.custom_minimum_size = Vector2(720, 0)
	add_child(controls_panel)
	var cv := VBoxContainer.new()
	controls_panel.add_child(cv)
	cv.add_child(UIKit.label("CONTROLES", 28, GOLD, UIKit.title_font()))
	var txt := ""
	for r in [["Moverse", "move_left"], ["Saltar · mantener para planear", "jump"], ["Correr", "run"], ["Agacharse (sigilo)", "crouch_stealth"], ["Golpe", "attack_light"], ["Golpe pesado / desarme", "attack_heavy"], ["Contraataque", "counter"], ["Esquivar", "dodge"], ["Interactuar", "interact"], ["Derribo", "takedown"], ["Batgarra", "grapple"], ["Usar gadget", "gadget_use"], ["Cambiar gadget", "gadget_next"], ["Visión detective", "detective"], ["Pausa", "pause"]]:
		txt += "%-32s %s\n" % [r[0], InputSetup.label_for(String(r[1]))]
	if not OS.has_feature("web"):
		txt += "%-32s %s\n" % ["Pantalla completa", "F11 · Alt+Intro"]
	cv.add_child(UIKit.label(txt, 18, Color(0.82, 0.86, 0.9), UIKit.mono_font()))
	cv.add_child(UIKit.label("Compatible con mando (XInput).", 16, STEEL))
	_build_chapters_panel()
	if CampaignManager.title_notice != "":
		var n: Label = UIKit.label(CampaignManager.title_notice, 18, GOLD, UIKit.mono_font())
		n.position = Vector2(140, 1000)
		add_child(n)
		CampaignManager.title_notice = ""

	fade = ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0, 0, 0, 1)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	create_tween().tween_property(fade, "color:a", 0.0, 1.6)
	AudioManager.set_music_state("explore")
	AudioManager.set_rain(true, -12.0)
	if CampaignManager.try_deep_link():
		_starting = true


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 56)
	b.pressed.connect(func() -> void:
		AudioManager.play("ui_select", Vector2.INF, -4.0, 0.0)
		cb.call())
	b.focus_entered.connect(func() -> void: AudioManager.play("ui_move", Vector2.INF, -12.0, 0.0))
	menu.add_child(b)
	return b


func _on_continue() -> void:
	_go(func() -> void: CampaignManager.continue_campaign())


## «Nueva partida» empieza la campaña por el Capítulo 1 (Gotham, 1990).
func _on_new() -> void:
	_go(func() -> void: CampaignManager.new_campaign())


func _on_controls() -> void:
	chapters_panel.visible = false
	controls_panel.visible = not controls_panel.visible


func _on_chapters() -> void:
	controls_panel.visible = false
	chapters_panel.visible = not chapters_panel.visible
	if chapters_panel.visible:
		var first: Button = chapters_panel.find_child("Cap1", true, false)
		if first != null:
			first.call_deferred("grab_focus")


func _build_chapters_panel() -> void:
	chapters_panel = PanelContainer.new()
	chapters_panel.visible = false
	chapters_panel.position = Vector2(990, 150)
	chapters_panel.custom_minimum_size = Vector2(870, 0)
	add_child(chapters_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	chapters_panel.add_child(v)
	v.add_child(UIKit.label("CAPÍTULOS", 28, GOLD, UIKit.title_font()))
	for c in CampaignManager.CHAPTERS:
		var n: int = int(c["n"])
		var parts: Array = c["parts"]
		var done: String = "  ✓" if CampaignManager.is_completed(n) else ""
		if parts.is_empty():
			var b := _list_button(v, "%d · %s  —  en desarrollo" % [n, c["title"]], String(c["era"]) + " · " + String(c["desc"]), Callable())
			b.disabled = true
			continue
		for i in parts.size():
			var part_i: int = i
			var label: String = "%d · %s%s" % [n, c["title"], done] if i == 0 else ""
			var b2 := _list_button(v, (label + "
" if label != "" else "") + "      ▸ " + String(parts[i][0]), String(c["era"]) + " · " + String(c["desc"]), func() -> void: _go(func() -> void: CampaignManager.start_chapter(n, part_i)))
			if n == 1 and i == 0:
				b2.name = "Cap1"
	v.add_child(UIKit.label("MISIONES", 22, GOLD, UIKit.title_font()))
	var m: Dictionary = CampaignManager.MISSIONS["east_end"]
	var info: String = String(m["era"]) + " · " + String(m["desc"])
	_list_button(v, String(m["title"]) + " · nueva", info, func() -> void:
		_go(func() -> void: CampaignManager.start_mission("east_end")))
	if GameState.has_save():
		_list_button(v, String(m["title"]) + " · continuar", info, func() -> void:
			_go(func() -> void:
				if GameState.load_game():
					GameState.continue_requested = true
				CampaignManager.goto(CampaignManager.EAST_END_SCENE)))
	chapter_desc = UIKit.label("", 17, Color(0.7, 0.75, 0.8))
	chapter_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chapter_desc.custom_minimum_size = Vector2(830, 70)
	v.add_child(chapter_desc)


func _list_button(parent: Control, text: String, desc: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 40)
	b.add_theme_font_size_override("font_size", 19)
	if cb.is_valid():
		b.pressed.connect(func() -> void:
			AudioManager.play("ui_select", Vector2.INF, -4.0, 0.0)
			cb.call())
	b.focus_entered.connect(func() -> void:
		AudioManager.play("ui_move", Vector2.INF, -12.0, 0.0)
		chapter_desc.text = desc)
	b.mouse_entered.connect(func() -> void: chapter_desc.text = desc)
	parent.add_child(b)
	return b


func _go(action: Callable) -> void:
	if _starting:
		return
	_starting = true
	for b in menu.get_children():
		(b as Button).disabled = true
	var t := create_tween()
	t.tween_property(fade, "color:a", 1.0, 0.8)
	await t.finished
	CampaignManager.cover()
	action.call()


func _start() -> void:
	for b in menu.get_children():
		(b as Button).disabled = true
	var t := create_tween()
	t.tween_property(fade, "color:a", 1.0, 1.0)
	await t.finished
	get_tree().change_scene_to_file(GameState.LEVEL_SCENE)


func _process(delta: float) -> void:
	_t += delta
	_next_flash -= delta
	if _next_flash <= 0.0:
		_next_flash = randf_range(6.0, 14.0)
		_flash = 1.0
		get_tree().create_timer(0.8).timeout.connect(func() -> void: AudioManager.play("thunder", Vector2.INF, -6.0))
	_flash = maxf(0.0, _flash - delta * 2.5)
	sky_mat.set_shader_parameter("flash", _flash * (0.6 + 0.4 * sin(_t * 40.0)))
	sky_mat.set_shader_parameter("cam_x", _t * 30.0)
	deco.queue_redraw()


func _draw_deco() -> void:
	var s: Vector2 = deco.size
	var r := RandomNumberGenerator.new()
	r.seed = 77
	# dos capas de horizonte
	for layer in 2:
		var col: Color = Color("#0a0d14") if layer == 0 else Color("#05070b")
		var base: float = s.y * (0.78 if layer == 0 else 0.9)
		var x: float = -40.0
		while x < s.x + 40.0:
			var w: float = r.randf_range(60.0, 170.0)
			var h: float = r.randf_range(120.0, 420.0) * (1.0 if layer == 0 else 0.7)
			deco.draw_rect(Rect2(x, base - h, w, s.y), col)
			if r.randf() < 0.25:
				deco.draw_colored_polygon(PackedVector2Array([Vector2(x + w * 0.5 - 6, base - h), Vector2(x + w * 0.5, base - h - 90), Vector2(x + w * 0.5 + 6, base - h)]), col)
			if layer == 0:
				var wy: float = base - h + 16.0
				while wy < base:
					if r.randf() < 0.08:
						deco.draw_rect(Rect2(x + r.randf_range(8, w - 14), wy, 6, 9), Color(0.85, 0.62, 0.32, 0.35))
					wy += 20.0
			x += w + r.randf_range(-10.0, 20.0)
	# silueta original del protagonista sobre una cornisa
	var c := Vector2(s.x * 0.78, s.y * 0.66)
	deco.draw_rect(Rect2(c.x - 200, c.y + 8, 400, 30), Color("#06080c"))
	var sway: float = sin(_t * 1.3) * 6.0
	var cape := PackedVector2Array([c + Vector2(-14, -150), c + Vector2(18, -150), c + Vector2(40 + sway, 0), c + Vector2(-60 + sway * 1.4, 4), c + Vector2(-34 + sway, -40)])
	deco.draw_colored_polygon(cape, Color("#04060a"))
	deco.draw_colored_polygon(PackedVector2Array([c + Vector2(-22, -150), c + Vector2(22, -150), c + Vector2(16, -60), c + Vector2(-16, -60)]), Color("#070a0f"))
	deco.draw_rect(Rect2(c + Vector2(-16, -62), Vector2(12, 64)), Color("#070a0f"))
	deco.draw_rect(Rect2(c + Vector2(4, -62), Vector2(12, 64)), Color("#070a0f"))
	deco.draw_circle(c + Vector2(0, -170), 17.0, Color("#070a0f"))
	deco.draw_colored_polygon(PackedVector2Array([c + Vector2(-4, -186), c + Vector2(-26, -172), c + Vector2(-12, -160)]), Color("#070a0f"))
	var g: float = 0.7 + 0.3 * sin(_t * 2.0)
	deco.draw_line(c + Vector2(2, -172), c + Vector2(15, -173), Color(0.56, 0.7, 0.77, 0.25 * g), 7.0)
	deco.draw_line(c + Vector2(2, -172), c + Vector2(15, -173), Color(0.7, 0.85, 0.95, g), 2.0)
	deco.draw_string(UIKit.mono_font(), Vector2(s.x - 470, s.y - 30), "Prototipo · Fase 1 · Godot 4", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.56, 0.7, 0.77, 0.6))
