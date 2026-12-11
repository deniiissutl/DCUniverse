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
var chapter_selector: ChapterSelector
var settings_panel: PanelContainer
var _gfx_button: GraphicsToggle
var _starting: bool = false
var sound_button: Button
var _sound_refresh: float = 0.0


func _ready() -> void:
	theme = UIKit.theme()
	GameState.in_level = false
	get_tree().paused = false
	GameState.reset_time()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var sky := ColorRect.new()
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://scenes/shaders/sky.gdshader")
	sky_mat.set_shader_parameter("moon_pos", Vector2(0.955, 0.36))   # fuera del panel de capítulos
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
	margin.add_theme_constant_override("margin_top", 110)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)
	# solo el emblema dorado sobre el título (2,3:1, algo más ancho que el PNG)
	col.add_child(UIKit.emblem(Vector2(200, 86)))
	var sp0 := Control.new()
	sp0.custom_minimum_size = Vector2(0, 18)
	col.add_child(sp0)
	col.add_child(UIKit.label(GameState.GAME_TITLE, 58, GOLD, UIKit.title_font()))
	col.add_child(UIKit.label("GOTHAM · 1990 — 2012", 15, STEEL, UIKit.mono_font()))
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 60)
	col.add_child(sp)
	menu = VBoxContainer.new()
	menu.custom_minimum_size = Vector2(560, 0)
	menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	menu.add_theme_constant_override("separation", 6)
	col.add_child(menu)
	var cont := _button("Continuar", _on_continue)
	var target: Vector2i = CampaignManager.continue_target()
	cont.disabled = target.x <= 0
	if not cont.disabled:
		var parts: Array = CampaignManager.chapter(target.x).get("parts", [])
		cont.text = "Continuar · Cap. %d · %s" % [target.x, String(parts[target.y][0]).get_slice(" · ", 0)]
	if CampaignManager.in_free_roam and CampaignManager.is_free_roam_unlocked():
		cont.disabled = false
		cont.text = "Continuar · Modo Libre"
	_button("Nueva partida", _on_new)
	_button("Capítulos", _on_chapters)
	# Modo Libre: visible siempre; se abre al completar el Capítulo 8
	var free := _button("Modo Libre · Mansión y Batcueva", func() -> void:
		_go(func() -> void: CampaignManager.start_free_roam()))
	if not CampaignManager.is_free_roam_unlocked():
		free.disabled = true
		free.text = "Modo Libre · Completa el Capítulo 8"
	_button("Configuración", _on_settings)
	_button("Controles", _on_controls)
	_button("Créditos", func() -> void:
		_go(func() -> void: CampaignManager.show_credits(false)))
	var hub := _button("Volver al Hub DC Universe", func() -> void: CampaignManager.return_to_hub())
	if not CampaignManager.can_return_to_hub():
		hub.disabled = true
		hub.tooltip_text = "Disponible en la versión web del Hub"
	if not OS.has_feature("web"):
		_button("Salir", func() -> void: AudioManager.quit_game())
	(cont if not cont.disabled else menu.get_child(1) as Button).call_deferred("grab_focus")

	controls_panel = PanelContainer.new()
	controls_panel.visible = false
	controls_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	controls_panel.position = Vector2(1040, 120)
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
	_build_settings_panel()
	var ver: Label = UIKit.label("Juego fan sin ánimo de lucro · Fase 1 · Godot 4 · v" + GameState.version(), 15, Color(STEEL.r, STEEL.g, STEEL.b, 0.55), UIKit.mono_font())
	add_child(ver)
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 28)
	# aviso breve bajo el menú (lo de «próximamente» ya lo dice el panel de capítulos)
	if CampaignManager.title_notice != "":
		var short: String = CampaignManager.title_notice.get_slice(". ", 0).trim_suffix(".")
		var n: Label = UIKit.label(short.to_upper(), 16, Color(GOLD.r, GOLD.g, GOLD.b, 0.8), UIKit.mono_font())
		n.add_theme_constant_override("line_spacing", 0)
		var sp2 := Control.new()
		sp2.custom_minimum_size = Vector2(0, 8)
		col.add_child(sp2)
		col.add_child(n)
		CampaignManager.title_notice = ""

	fade = ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0, 0, 0, 1)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	create_tween().tween_property(fade, "color:a", 0.0, 1.6)
	AudioManager.set_music_state("explore")
	AudioManager.set_rain(true, -12.0)
	_build_sound_button()
	if CampaignManager.try_deep_link():
		_starting = true


func _button(text: String, cb: Callable) -> Button:
	var b := MenuEntry.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 52)
	b.pressed.connect(func() -> void:
		_ensure_audio()
		AudioManager.play("ui_select", Vector2.INF, -4.0, 0.0)
		cb.call())
	b.focus_entered.connect(func() -> void: AudioManager.play("ui_move", Vector2.INF, -12.0, 0.0))
	menu.add_child(b)
	return b


## Cualquier botón del menú reanuda el AudioContext del navegador y lanza
## explícitamente la música y la lluvia (el clic es un gesto del usuario).
func _ensure_audio() -> void:
	AudioManager.unlock_audio()
	AudioManager.set_music_state("explore")
	AudioManager.set_rain(true, -12.0)
	_refresh_sound()


## Indicador / botón de sonido (esquina superior derecha).
func _build_sound_button() -> void:
	sound_button = Button.new()
	sound_button.focus_mode = Control.FOCUS_NONE
	sound_button.custom_minimum_size = Vector2(330, 44)
	sound_button.add_theme_font_override("font", UIKit.mono_font())
	sound_button.add_theme_font_size_override("font_size", 17)
	sound_button.anchor_left = 1.0
	sound_button.anchor_right = 1.0
	sound_button.offset_left = -390.0
	sound_button.offset_right = -48.0
	sound_button.offset_top = 40.0
	sound_button.offset_bottom = 86.0
	sound_button.tooltip_text = "Activar / silenciar el sonido"
	for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		sound_button.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	sound_button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sound_button.pressed.connect(func() -> void:
		# el mismo clic que desbloquea el audio no debe silenciarlo
		if Time.get_ticks_msec() - AudioManager.unlocked_msec < 700:
			_ensure_audio()
			return
		AudioManager.toggle_mute()
		if not AudioManager.muted:
			_ensure_audio())
	add_child(sound_button)
	AudioManager.audio_state_changed.connect(_refresh_sound)
	_refresh_sound()


func _refresh_sound() -> void:
	if sound_button == null:
		return
	var st: String = AudioManager.status_text()
	sound_button.text = "SONIDO: " + st
	var c: Color = STEEL
	if st == "ACTIVO":
		c = GOLD
	elif st == "BLOQUEADO POR EL NAVEGADOR":
		c = Color("#DC2626")
	sound_button.add_theme_color_override("font_color", c)
	sound_button.add_theme_color_override("font_hover_color", c.lightened(0.2))


func _on_continue() -> void:
	_go(func() -> void: CampaignManager.continue_campaign())


## «Nueva partida» empieza la campaña por el Capítulo 1 (Gotham, 1990).
func _on_new() -> void:
	_go(func() -> void: CampaignManager.new_campaign())


## Un solo panel a la derecha: Capítulos por defecto, o Controles / Configuración.
func _show_panel(p: Control) -> void:
	var target: Control = chapters_panel if p.visible and p != chapters_panel else p
	for q in [chapters_panel, controls_panel, settings_panel]:
		(q as Control).visible = q == target


func _on_controls() -> void:
	_show_panel(controls_panel)


func _on_settings() -> void:
	_show_panel(settings_panel)
	if settings_panel.visible:
		_gfx_button.call_deferred("grab_focus")


## Configuración: perfil gráfico, subtítulos y volúmenes.
func _build_settings_panel() -> void:
	settings_panel = PanelContainer.new()
	settings_panel.visible = false
	settings_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	settings_panel.position = Vector2(1040, 120)
	settings_panel.custom_minimum_size = Vector2(760, 0)
	add_child(settings_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	settings_panel.add_child(v)
	v.add_child(UIKit.label("CONFIGURACIÓN", 28, GOLD, UIKit.title_font()))
	_gfx_button = GraphicsToggle.new()
	v.add_child(_gfx_button)
	var info: Label = UIKit.label("Alto · PC con GPU     Medio · portátil     Aula · sin GPU", 16, Color(0.62, 0.67, 0.72))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(700, 0)
	v.add_child(info)
	var sub := CheckButton.new()
	sub.text = "Subtítulos"
	sub.button_pressed = bool(GameState.settings["subtitles"])
	sub.toggled.connect(func(on: bool) -> void:
		GameState.settings["subtitles"] = on
		GameState.save_settings())
	v.add_child(sub)
	for s in [["Música", "music"], ["Efectos", "sfx"], ["Ambiente (lluvia)", "ambience"], ["Temblor de cámara", "shake"]]:
		var row := HBoxContainer.new()
		var l: Label = UIKit.label(String(s[0]), 19)
		l.custom_minimum_size = Vector2(260, 0)
		row.add_child(l)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		var key: String = s[1]
		sl.value = float(GameState.settings[key])
		sl.custom_minimum_size = Vector2(380, 30)
		sl.value_changed.connect(func(val: float) -> void:
			GameState.settings[key] = val
			GameState.save_settings())
		row.add_child(sl)
		v.add_child(row)
	var ts := TouchSettings.new()
	ts.slider_width = 380.0
	v.add_child(ts)
	_build_reset_progress(v)


## «Borrar progreso local»: con confirmación. Solo afecta a este equipo o
## navegador; deja únicamente el Capítulo 1 desbloqueado.
func _build_reset_progress(v: VBoxContainer) -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 18)
	v.add_child(gap)
	var reset := ChapterSelector.GhostButton.new()
	reset.text = "Borrar progreso local"
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(reset)
	var confirm := VBoxContainer.new()
	confirm.add_theme_constant_override("separation", 12)
	confirm.visible = false
	v.add_child(confirm)
	confirm.add_child(UIKit.label("¿Borrar el progreso de este equipo? Volverás al Capítulo 1.", 17, Color("#E6E1D3")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	confirm.add_child(row)
	var yes := Button.new()
	yes.text = "Sí, borrar"
	yes.custom_minimum_size = Vector2(180, 50)
	var red := StyleBoxFlat.new()
	red.bg_color = Color("#DC2626")
	red.set_corner_radius_all(2)
	yes.add_theme_stylebox_override("normal", red)
	var red_hi: StyleBoxFlat = red.duplicate()
	red_hi.bg_color = Color("#EF4444")
	for st in ["hover", "focus", "pressed"]:
		yes.add_theme_stylebox_override(st, red_hi)
	yes.add_theme_color_override("font_color", Color.WHITE)
	yes.add_theme_color_override("font_hover_color", Color.WHITE)
	yes.add_theme_color_override("font_focus_color", Color.WHITE)
	row.add_child(yes)
	var no := ChapterSelector.GhostButton.new()
	no.text = "Cancelar"
	row.add_child(no)
	reset.pressed.connect(func() -> void:
		AudioManager.play("ui_select", Vector2.INF, -4.0, 0.0)
		reset.visible = false
		confirm.visible = true
		no.call_deferred("grab_focus"))
	no.pressed.connect(func() -> void:
		confirm.visible = false
		reset.visible = true
		reset.call_deferred("grab_focus"))
	yes.pressed.connect(func() -> void:
		AudioManager.play("ui_select", Vector2.INF, -4.0, 0.0)
		CampaignManager.reset_progress()
		# la portada se rehace: «Continuar» y el Modo Libre vuelven a su estado inicial
		get_tree().reload_current_scene())


func _on_chapters() -> void:
	_show_panel(chapters_panel)
	chapter_selector.focus_first()


func _center_chapters() -> void:
	if chapters_panel == null or not is_inside_tree():
		return
	var vh: float = get_viewport().get_visible_rect().size.y
	chapters_panel.reset_size()
	var h: float = chapters_panel.get_combined_minimum_size().y
	chapters_panel.position.y = maxf(48.0, round((vh - h) * 0.5))


func _build_chapters_panel() -> void:
	# sin caja: el selector flota sobre el cielo, a la derecha, abierto por defecto
	chapters_panel = PanelContainer.new()
	chapters_panel.visible = true
	chapters_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	chapters_panel.position = Vector2(1040, 120)
	chapters_panel.custom_minimum_size = Vector2(740, 0)
	chapters_panel.size = Vector2(740, 0)
	add_child(chapters_panel)
	chapter_selector = ChapterSelector.new()
	chapter_selector.show_missions = true
	chapters_panel.add_child(chapter_selector)
	# centrado vertical: lista, sinopsis y «JUGAR CAPÍTULO» nivelados en pantalla
	chapter_selector.resized.connect(_center_chapters)
	get_viewport().size_changed.connect(_center_chapters)
	_center_chapters.call_deferred()
	chapter_selector.chapter_chosen.connect(func(n: int) -> void:
		_go(func() -> void: CampaignManager.start_chapter(n, 0)))
	chapter_selector.mission_chosen.connect(func(id: String, resume: bool) -> void:
		if resume:
			_go(func() -> void:
				if GameState.load_game():
					GameState.continue_requested = true
				CampaignManager.goto(CampaignManager.EAST_END_SCENE))
		else:
			_go(func() -> void: CampaignManager.start_mission(id)))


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
	_sound_refresh -= delta
	if _sound_refresh <= 0.0:
		_sound_refresh = 1.0
		_refresh_sound()


func _draw_deco() -> void:
	var s: Vector2 = deco.size
	_draw_bat_signal(s)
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
	var c := Vector2(s.x * 0.94, s.y * 0.7)   # en el borde derecho, sin tapar el selector
	deco.draw_rect(Rect2(c.x - 80, c.y + 8, 200, 30), Color("#06080c"))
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



## Bat-señal sutil en el cielo, entre el menú y el panel derecho: haz de luz
## que sube desde la ciudad y se difumina en la niebla con la lluvia delante.
func _draw_bat_signal(s: Vector2) -> void:
	var tex: Texture2D = UIKit.logo_texture()
	var k: float = 0.85 + 0.15 * sin(_t * 0.7) + _flash * 0.25   # respira y se aviva con los relámpagos
	var src := Vector2(s.x * 0.5, s.y * 0.82)
	var c := Vector2(s.x * 0.415, s.y * 0.135)   # hueco entre el emblema/menú y el panel, sobre el título
	var rad := Vector2(118.0, 70.0)
	# haz: triángulo con alfa que se desvanece hacia la base
	var dir: Vector2 = (c - src).normalized()
	var nrm := Vector2(-dir.y, dir.x)
	var beam := PackedVector2Array([src - nrm * 14.0, src + nrm * 14.0, c + nrm * rad.x * 0.8, c - nrm * rad.x * 0.8])
	var bc := PackedColorArray([Color(0.75, 0.8, 0.85, 0.0), Color(0.75, 0.8, 0.85, 0.0), Color(0.78, 0.83, 0.88, 0.045 * k), Color(0.78, 0.83, 0.88, 0.045 * k)])
	deco.draw_polygon(beam, bc)
	# halo difuso por capas en la niebla
	for i in 6:
		var f: float = 1.0 + i * 0.22
		_ellipse(c, rad * f, Color(0.8, 0.84, 0.88, 0.028 * k / f))
	_ellipse(c, rad, Color(0.82, 0.86, 0.9, 0.07 * k))
	# murciélago recortado dentro del óvalo
	if tex != null:
		var w: float = rad.x * 1.5
		var h: float = w * 468.0 / 896.0
		deco.draw_texture_rect_region(tex, Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h)), Rect2(64, 22, 896, 468), Color(0.02, 0.03, 0.05, 0.28 * k))


func _ellipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 40:
		var a: float = TAU * float(i) / 40.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	deco.draw_colored_polygon(pts, col)


## Entrada del menú principal: solo texto; la activa (foco o ratón) en dorado
## con un trazo corto delante. Sin cajas ni fondos.
class MenuEntry:
	extends Button
	var _k: float = 0.0

	func _ready() -> void:
		for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			var e := StyleBoxEmpty.new()
			e.content_margin_left = 38
			add_theme_stylebox_override(st, e)
		add_theme_font_size_override("font_size", 21)
		add_theme_color_override("font_color", Color("#B9C2CA"))
		for st in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			add_theme_color_override(st, Color("#C9A24B"))
		add_theme_color_override("font_disabled_color", Color("#4A545E"))
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func() -> void:
			if not disabled:
				grab_focus())

	func _process(delta: float) -> void:
		var on: bool = has_focus() and not disabled
		var k: float = move_toward(_k, 1.0 if on else 0.0, delta * 8.0)
		if k != _k:
			_k = k
			queue_redraw()

	func _draw() -> void:
		if _k > 0.0:
			draw_rect(Rect2(0, size.y * 0.5 - 1.0, 22.0 * _k, 2.0), Color(0.79, 0.64, 0.29, _k))
