class_name PauseMenu
extends CanvasLayer
## Menú de pausa Dark-OS: Continuar, Mapa, Inventario, Gadgets, Expedientes,
## Misiones, Personajes, Configuración, Guardar y salir.

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")

var root: Control
var content: VBoxContainer
var buttons: Array[Button] = []
var is_open: bool = false
var _section: String = ""
var _t: float = 0.0
var _scan: Control


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UIKit.theme()
	root.visible = false
	add_child(root)

	var bg := ColorRect.new()
	bg.color = Color(0.008, 0.012, 0.02, 0.88)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	_scan = Control.new()
	_scan.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scan.draw.connect(_draw_deco)
	root.add_child(_scan)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 90)
	margin.add_theme_constant_override("margin_right", 90)
	margin.add_theme_constant_override("margin_top", 90)
	margin.add_theme_constant_override("margin_bottom", 80)
	root.add_child(margin)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 50)
	margin.add_child(h)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(380, 0)
	left.add_theme_constant_override("separation", 8)
	h.add_child(left)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	left.add_child(head)
	head.add_child(UIKit.batman_icon(Vector2(108, 108)))
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 0)
	head.add_child(hv)
	var logo: TextureRect = UIKit.logo(Vector2(112, 56), GOLD)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	hv.add_child(logo)
	hv.add_child(UIKit.label("DARK-OS", 34, GOLD, UIKit.title_font()))
	left.add_child(UIKit.label("TERMINAL TÁCTICA · v" + GameState.version(), 15, STEEL, UIKit.mono_font()))
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 24)
	left.add_child(sp)
	var items := [
		["Continuar", "continue"], ["Mapa de Gotham", "map"], ["Inventario", "inventory"],
		["Gadgets", "gadgets"], ["Expedientes", "files"], ["Misiones", "missions"],
		["Capítulos", "chapters"], ["Configuración", "settings"], ["Guardar y salir", "quit"],
		["Volver al Hub DC Universe", "hub"],
	]
	var n: int = 1
	for it in items:
		var b := Button.new()
		b.text = "%d   %s" % [n, it[0]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 52)
		var key: String = it[1]
		b.pressed.connect(func() -> void: _select(key))
		b.focus_entered.connect(func() -> void:
			AudioManager.play("ui_move", Vector2.INF, -12.0, 0.0)
			if key != "continue" and key != "quit" and key != "hub":
				_show(key))
		if key == "hub" and not CampaignManager.can_return_to_hub():
			b.disabled = true
			b.tooltip_text = "Disponible en la versión web del Hub"
		left.add_child(b)
		buttons.append(b)
		n += 1
	# selector rápido del perfil gráfico (también en Configuración)
	var gsp := Control.new()
	gsp.custom_minimum_size = Vector2(0, 10)
	left.add_child(gsp)
	var gfx := GraphicsToggle.new()
	gfx.compact = true
	left.add_child(gfx)

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(right_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_panel.add_child(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)


func open() -> void:
	if is_open:
		return
	is_open = true
	root.visible = true
	get_tree().paused = true
	AudioManager.play("ui_select", Vector2.INF, -6.0, 0.0)
	_show("map")
	buttons[0].call_deferred("grab_focus")


func close() -> void:
	is_open = false
	root.visible = false
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if is_open and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


func _process(delta: float) -> void:
	if is_open:
		_t += delta
		_scan.queue_redraw()


func _draw_deco() -> void:
	var s: Vector2 = _scan.size
	var y: float = fmod(_t * 120.0, s.y)
	_scan.draw_line(Vector2(0, y), Vector2(s.x, y), Color(0.56, 0.7, 0.77, 0.05), 2.0)
	_scan.draw_line(Vector2(60, 60), Vector2(s.x - 60, 60), Color(0.79, 0.63, 0.29, 0.35), 1.0)
	_scan.draw_line(Vector2(60, s.y - 50), Vector2(s.x - 60, s.y - 50), Color(0.79, 0.63, 0.29, 0.35), 1.0)
	_scan.draw_string(UIKit.mono_font(), Vector2(s.x - 520, s.y - 22), "SESIÓN %s · INT %d · MIEDO %d%%" % [GameState.format_time(float(GameState.stats["time"])), GameState.intelligence, int(GameState.fear_level)], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.56, 0.7, 0.77, 0.7))


func _select(key: String) -> void:
	AudioManager.play("ui_select", Vector2.INF, -6.0, 0.0)
	match key:
		"continue":
			close()
		"hub":
			var lvl3: Node = GameState.level
			if lvl3 != null and lvl3.get("is_chapter") != true:
				GameState.save_game()
			CampaignManager.return_to_hub()
		"quit":
			var lvl2: Node = GameState.level
			var chapter_lvl: bool = lvl2 != null and lvl2.get("is_chapter") == true
			if not chapter_lvl:
				GameState.save_game()
			close()
			GameState.in_level = false
			if chapter_lvl:
				CampaignManager.goto(CampaignManager.TITLE_SCENE)
			else:
				get_tree().change_scene_to_file(GameState.TITLE_SCENE)
		_:
			_show(key)


func _clear() -> void:
	for c in content.get_children():
		c.queue_free()


func _h(text: String) -> void:
	content.add_child(UIKit.label(text, 30, GOLD, UIKit.title_font()))


func _p(text: String, color: Color = Color(0.84, 0.87, 0.9), size: int = 20) -> void:
	var l: Label = UIKit.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(700, 0)
	content.add_child(l)


func _mono(text: String, color: Color = STEEL) -> void:
	content.add_child(UIKit.label(text, 16, color, UIKit.mono_font()))


func _show(key: String) -> void:
	if _section == key and content.get_child_count() > 0:
		return
	_section = key
	_clear()
	match key:
		"map":
			var lvl: Node = GameState.level
			if lvl != null and lvl.get("free_roam") == true:
				_h(String(lvl.get("area_name")))
				_p("MODO LIBRE · MANSIÓN Y BATCUEVA", Color("#C9A24B"), 18)
				_p("Terraza · Biblioteca · Vestíbulo · Estudio  —  el reloj de pie baja a la Batcueva.", Color(0.6, 0.65, 0.7), 17)
				_p("El Bat-Ordenador de la cueva permite rejugar capítulos y consultar las fichas de personajes.", Color(0.6, 0.65, 0.7), 17)
				return
			if lvl != null and lvl.get("is_chapter") == true:
				_h(String(lvl.get("area_name")))
				_p(CampaignManager.chapter_label(CampaignManager.current_chapter), Color("#C9A24B"), 18)
				_p(String(CampaignManager.chapter(CampaignManager.current_chapter).get("desc", "")), Color(0.6, 0.65, 0.7), 17)
				return
			_h("GOTHAM · EAST END")
			var m := MapView.new()
			m.custom_minimum_size = Vector2(900, 420)
			content.add_child(m)
			_mono("◆ Posición actual    ◇ Objetivo    — Rutas de azotea")
			_p("Gotham es demasiado grande para una sola noche. Esta noche solo importa el East End y el cargamento de Cobblepot.", Color(0.6, 0.65, 0.7), 17)
		"inventory":
			_h("INVENTARIO")
			if _unsuited():
				_inventory_unsuited()
				return
			_mono("TRAJE · Kevlar y fibra de carbono (WayneTech) · Nivel %d" % GameState.suit_level)
			_mono("INTEGRIDAD · %d / %d" % [GameState.health, GameState.max_health])
			_mono("CARGAS DE HUMO · %d" % GameState.smoke_charges)
			_mono("EXPEDIENTES · %d / %d" % [GameState.documents.size(), GameState.DOCUMENTS.size()])
			_mono("PRUEBAS ANALIZADAS · %d" % GameState.clues.size())
			_p("El blindaje absorbe impactos de pistola y golpes, pero no hace milagros: cada daño queda marcado en las placas.", Color(0.6, 0.65, 0.7), 17)
		"gadgets":
			_h("GADGETS")
			if _unsuited():
				_p("Ningún gadget disponible todavía. Solo puños, sigilo y lo que haya en la calle.", Color(0.6, 0.65, 0.7))
				_p("Lucius Fox guarda en la Torre Wayne prototipos que la junta considera un despilfarro.", Color(0.6, 0.65, 0.7), 17)
				return
			for g in GameState.GADGETS.keys():
				var info: Dictionary = GameState.GADGETS[g]
				content.add_child(UIKit.label(String(info["name"]).to_upper(), 20, STEEL, UIKit.bold_font()))
				_p(String(info["desc"]), Color(0.8, 0.83, 0.86), 18)
		"files":
			_h("EXPEDIENTES")
			_mono("WAYNETECH DARK-OS · FICHAS DE PERSONAJES")
			for name_ in GameState.CHARACTERS.keys():
				_dossier(String(name_))
			content.add_child(UIKit.label("DOCUMENTOS RECUPERADOS", 22, GOLD, UIKit.title_font()))
			if GameState.documents.is_empty() and GameState.clues.is_empty():
				_p("Todavía no has encontrado nada. Busca carpetas con brillo dorado en las azoteas y pasarelas.", Color(0.6, 0.65, 0.7))
			for id in GameState.documents:
				var d: Dictionary = GameState.DOCUMENTS[id]
				content.add_child(UIKit.label(String(d["title"]), 21, GOLD, UIKit.bold_font()))
				_p(String(d["body"]), Color(0.82, 0.84, 0.86), 18)
			if not GameState.clues.is_empty():
				content.add_child(UIKit.label("PRUEBAS · CASO ALMACÉN HOLLIS", 18, STEEL, UIKit.mono_font()))
				for c in GameState.clues:
					var ci: Dictionary = GameState.CLUES[c]
					_p("• %s — %s" % [ci["title"], ci["text"]], Color(0.8, 0.83, 0.86), 17)
		"missions":
			_h("MISIONES")
			for e in MissionManager.log_entries:
				var done: bool = e["done"]
				content.add_child(UIKit.label(("COMPLETADA · " if done else "") + String(e["title"]), 21, Color(0.5, 0.55, 0.6) if done else GOLD, UIKit.bold_font()))
				_p(String(e["detail"]), Color(0.6, 0.64, 0.68) if done else Color(0.85, 0.87, 0.9), 18)
		"chapters":
			var sel := ChapterSelector.new()
			sel.list_height = 600.0
			sel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			content.add_child(sel)
			sel.chapter_chosen.connect(func(n: int) -> void:
				close()
				CampaignManager.start_chapter(n, 0))
		"settings":
			_h("CONFIGURACIÓN")
			content.add_child(GraphicsToggle.new())
			_p("Alto · PC con GPU     Medio · portátil     Aula · sin GPU", Color(0.6, 0.65, 0.7), 16)
			_slider("Música", "music")
			_slider("Efectos", "sfx")
			_slider("Ambiente (lluvia)", "ambience")
			_slider("Temblor de cámara", "shake")
			var sub := CheckButton.new()
			sub.text = "Subtítulos"
			sub.button_pressed = bool(GameState.settings["subtitles"])
			sub.toggled.connect(func(on: bool) -> void:
				GameState.settings["subtitles"] = on
				GameState.save_settings())
			content.add_child(sub)
			if not OS.has_feature("web"):
				var fs := CheckButton.new()
				fs.text = "Pantalla completa  (F11 · Alt+Intro)"
				fs.button_pressed = bool(GameState.settings.get("fullscreen", false))
				fs.toggled.connect(func(on: bool) -> void:
					GameState.settings["fullscreen"] = on
					GameState.save_settings())
				content.add_child(fs)
			var hd := CheckButton.new()
			hd.text = "Resolución completa en pantallas 4K (más nítido, menos FPS)"
			hd.button_pressed = bool(GameState.settings.get("render_full", false))
			hd.toggled.connect(func(on: bool) -> void:
				GameState.settings["render_full"] = on
				GameState.save_settings())
			content.add_child(hd)
			content.add_child(UIKit.label("CONTROLES", 20, GOLD, UIKit.bold_font()))
			var rows := [
				["Moverse", "move_left"], ["Saltar / planear (mantener)", "jump"], ["Correr", "run"],
				["Agacharse", "crouch_stealth"], ["Golpe", "attack_light"], ["Golpe pesado", "attack_heavy"],
				["Contraataque", "counter"], ["Esquivar", "dodge"], ["Interactuar", "interact"], ["Derribo", "takedown"],
				["Batgarra", "grapple"], ["Usar gadget", "gadget_use"], ["Cambiar gadget", "gadget_next"],
				["Visión detective", "detective"], ["Pausa", "pause"],
			]
			for r in rows:
				_mono("%-30s %s" % [r[0], InputSetup.label_for(String(r[1]))], Color(0.8, 0.84, 0.88))


## Ficha de personaje: retrato animado con marco dorado y descripción canónica.
func _dossier(name_: String) -> void:
	# ficha Dark-OS: panel oscuro con filete de acero y retrato enmarcado
	var card := PanelContainer.new()
	var st: StyleBoxFlat = UIKit.panel_style(Color(0.56, 0.7, 0.77, 0.2), 0.9)
	st.set_content_margin_all(20.0)
	card.add_theme_stylebox_override("panel", st)
	content.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	card.add_child(row)
	var who: String = String(GameState.CHARACTER_PORTRAITS.get(name_, "system"))
	row.add_child(UIKit.portrait_frame(who, Vector2(136, 136), "neutral"))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	row.add_child(v)
	v.add_child(UIKit.label(name_.to_upper(), 21, GOLD, UIKit.bold_font()))
	var l: Label = UIKit.label(String(GameState.CHARACTERS[name_]), 17, Color(0.82, 0.84, 0.86))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(1, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(l)


## Bruce aún no tiene traje ni gadgets (1990, el Himalaya o 2012 antes de Lucius Fox).
func _unsuited() -> bool:
	var lvl: Node = GameState.level
	if lvl == null or lvl.get("player") == null:
		return false
	return String((lvl.get("player") as Node).get("profile")) != "batman"


func _inventory_unsuited() -> void:
	var pl: Node = GameState.level.get("player")
	match String(pl.get("profile")):
		"child":
			_mono("BRUCE WAYNE · 8 AÑOS · GOTHAM, 1990")
			_p("Una noche de cine con sus padres. Nada en los bolsillos que pueda servir de algo.", Color(0.6, 0.65, 0.7), 17)
		"training":
			_mono("ENTRENAMIENTO · SANTUARIO DEL HIMALAYA")
			_mono("INTEGRIDAD · %d / %d" % [GameState.health, GameState.max_health])
			_p("Sin armadura ni armas. Henri Ducard enseña con el cuerpo, con el frío y con el miedo.", Color(0.6, 0.65, 0.7), 17)
		_:
			_mono("ROPA TÁCTICA CIVIL · SIN BLINDAJE")
			_mono("INTEGRIDAD · %d / %d" % [GameState.health, GameState.max_health])
			_mono("DAÑO RECIBIDO · ×1,6")
			if pl.get("wounded") == true:
				_mono("HERIDA · BALA .38 · HOMBRO IZQUIERDO", Color("#DC2626"))
			_p("Guantes, abrigo oscuro y nada más. Cada golpe que recibes se nota.", Color(0.6, 0.65, 0.7), 17)


func _slider(label_text: String, key: String) -> void:
	var row := HBoxContainer.new()
	var l: Label = UIKit.label(label_text, 19)
	l.custom_minimum_size = Vector2(260, 0)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(GameState.settings[key])
	s.custom_minimum_size = Vector2(360, 30)
	s.value_changed.connect(func(v: float) -> void:
		GameState.settings[key] = v
		GameState.save_settings())
	row.add_child(s)
	content.add_child(row)


class MapView:
	extends Control
	const ZONES := [
		["CALLEJÓN", 0.0, 1300.0],
		["PATIO HOLLIS", 1300.0, 3000.0],
		["CALLE GRANT", 3000.0, 4950.0],
		["ALMACÉN", 4950.0, 7060.0],
	]

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var s: Vector2 = size
		var x0: float = 30.0
		var w: float = s.x - 60.0
		var ground_y: float = s.y * 0.72
		var sx: float = w / 7100.0
		var sy: float = 0.22
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.03, 0.05, 0.9))
		for i in 20:
			draw_line(Vector2(x0 + i * w / 19.0, 10), Vector2(x0 + i * w / 19.0, s.y - 10), Color(0.56, 0.7, 0.77, 0.05), 1.0)
		draw_line(Vector2(x0, ground_y), Vector2(x0 + w, ground_y), Color(0.56, 0.7, 0.77, 0.6), 2.0)
		var roofs := [[700, 1300, -560], [1300, 1900, -380], [2300, 2800, -480], [3000, 3700, -420], [4200, 4900, -640], [4980, 5380, -420], [5440, 6500, -400]]
		for r in roofs:
			var a := Vector2(x0 + float(r[0]) * sx, ground_y + float(r[2]) * sy)
			var b := Vector2(x0 + float(r[1]) * sx, ground_y + float(r[2]) * sy)
			draw_line(a, b, Color(0.56, 0.7, 0.77, 0.45), 2.0)
			draw_rect(Rect2(a, Vector2(b.x - a.x, ground_y - a.y)), Color(0.56, 0.7, 0.77, 0.05))
		for z in ZONES:
			var zx: float = x0 + float(z[1]) * sx
			var zw: float = (float(z[2]) - float(z[1])) * sx
			draw_line(Vector2(zx, ground_y + 10), Vector2(zx, ground_y + 40), Color(0.79, 0.63, 0.29, 0.5), 1.0)
			draw_string(UIKit.mono_font(), Vector2(zx + 8, ground_y + 36), String(z[0]), HORIZONTAL_ALIGNMENT_LEFT, zw - 10, 14, Color(0.79, 0.63, 0.29))
		var lvl: Node = GameState.level
		if lvl != null and lvl.get("player") != null:
			var p: Node2D = lvl.get("player")
			var pp := Vector2(x0 + p.global_position.x * sx, ground_y + p.global_position.y * sy - 8)
			var blink: bool = int(Time.get_ticks_msec() / 400) % 2 == 0
			draw_colored_polygon(PackedVector2Array([pp + Vector2(0, -10), pp + Vector2(8, 0), pp + Vector2(0, 10), pp + Vector2(-8, 0)]), Color("#C9A24B") if blink else Color("#8FB3C4"))
		for e in get_tree().get_nodes_in_group("enemies"):
			var en: Node2D = e
			if GameState.detective_mode or en.call("is_down"):
				var ep := Vector2(x0 + en.global_position.x * sx, ground_y - 4)
				draw_circle(ep, 3.0, Color(0.4, 0.4, 0.4) if en.call("is_down") else Color("#DC2626"))
