extends Node2D
## Menú principal de GREEN LANTERN (2012):
## 1. Campaña · 2. Modo libre · 3. Desafíos · 4. Archivo del Cuerpo · 5. Opciones

const FILES := [
	{"name": "Hal Jordan", "sub": "Green Lantern · Sector 2814", "text": "Piloto de pruebas humano elegido por el anillo de Abin Sur. Impulsivo, creativo con el anillo y leal hasta el final. Llega a Oa en 2007 para empezar su formación.\n\nReparto: Chris Pine.", "lock": false},
	{"name": "Abin Sur", "sub": "Green Lantern · Sector 2814", "text": "Veterano del Cuerpo y guardián del Sector 2814. Herido de muerte en una emboscada en el espacio, se estrelló en la Tierra. Su anillo buscó a alguien capaz de superar un gran miedo y eligió a Hal Jordan.", "lock": true, "req": "cap1_done"},
	{"name": "Kilowog", "sub": "Instructor del Cuerpo", "text": "Veterano de Bolovax Vik y responsable de convertir reclutas en Linternas. Exigente en el entrenamiento, leal fuera de él. A los novatos los llama «poozer».", "lock": false},
	{"name": "Sinestro", "sub": "Green Lantern · Korugar", "text": "Disciplinado, perfeccionista y respetado como uno de los mejores Linternas del Cuerpo. Mentor de Hal Jordan en Oa.\n\nReparto: Mark Strong.", "lock": false},
	{"name": "Tomar-Re", "sub": "Consejero veterano", "text": "Reflexivo y paciente. Prefiere entender un problema antes de golpearlo. Aliado cercano de Hal.", "lock": false},
	{"name": "Salaak", "sub": "Coordinación operativa de Oa", "text": "Metódico y fiel al protocolo. Asigna patrullas y operaciones desde Oa, y choca a menudo con la improvisación de Hal.", "lock": false},
	{"name": "Los Guardianes", "sub": "Guardianes del Universo", "text": "Dirigen el Cuerpo desde la Cámara de los Guardianes, en Oa. Cinco voces destacan entre ellos: Reformista, Tradicionalista, Pragmático, Investigador y Mediador.", "lock": false},
	{"name": "Arisia Rrab", "sub": "Expediente reservado", "text": "", "lock": true},
	{"name": "Ch'p", "sub": "Expediente reservado", "text": "", "lock": true},
	{"name": "Katma Tui", "sub": "Expediente reservado", "text": "", "lock": true},
	{"name": "G'nort", "sub": "Expediente reservado", "text": "", "lock": true},
]
const TECH := [
	["Voluntad", "La energía del anillo nace de la voluntad de su portador. Cada construcción la consume; se recupera con calma y con cada golpe certero."],
	["Puño · Martillo", "Golpes rápidos encadenados. El ataque pesado crea un martillo que rompe guardias, blindajes y barreras."],
	["Espada", "Cortes muy rápidos y una estocada larga. Más eficaz contra enemigos ágiles como los drones."],
	["Escudo", "Golpe de escudo que aturde. Mantén el pesado para levantar una cúpula que bloquea y devuelve disparos; al soltarla tras un bloqueo, contraataca."],
	["Cañón", "Disparos de energía con puntería asistida y una ráfaga cargada que explota en área."],
	["Plataforma · Gancho", "Crea apoyos temporales para cruzar donde no se puede volar. El pesado lanza un gancho que atrae al enemigo."],
	["Propulsor", "Construcción de vehículo: embestida rápida y un avión de luz que arrasa en línea recta."],
	["Batería Central", "El corazón de Oa. Recarga los anillos del Cuerpo y domina el horizonte del planeta."],
]
const CHAPTERS := ["El último vuelo", "Voluntad es poder", "Bienvenido a Oa", "El maestro y el alumno", "El guardián del sector", "El mundo de Sinestro",
	"Orden absoluto", "La traición", "La caída de Oa", "El universo de antimateria", "La luz contra el miedo", "El último juramento"]

var _ui: Control
var _menu: VBoxContainer
var _content: VBoxContainer
var _content_panel: PanelContainer
var _bg: Array = []
var _t: float = 0.0
var _logo: Control
var _glow: TextureRect


func _ready() -> void:
	_build_bg()
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.theme = UI.theme()
	layer.add_child(_ui)
	_logo = Control.new()
	_logo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.draw.connect(_draw_logo)
	_ui.add_child(_logo)
	_glow = TextureRect.new()
	_glow.texture = load("res://assets/art/glow.png")
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.position = Vector2(0, -20)
	_glow.size = Vector2(460, 460)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.add_child(_glow)
	var em := TextureRect.new()
	em.texture = load("res://assets/art/emblema.png")
	em.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	em.position = Vector2(115, 95)
	em.size = Vector2(230, 230)
	em.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.add_child(em)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 110)
	margin.add_theme_constant_override("margin_top", 400)
	margin.add_theme_constant_override("margin_right", 110)
	margin.add_theme_constant_override("margin_bottom", 70)
	_ui.add_child(margin)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 60)
	margin.add_child(hb)
	_menu = VBoxContainer.new()
	_menu.custom_minimum_size = Vector2(520, 0)
	_menu.add_theme_constant_override("separation", 14)
	hb.add_child(_menu)
	_content_panel = PanelContainer.new()
	_content_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_child(_content_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content_panel.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 14)
	scroll.add_child(_content)
	var items := [["1   Campaña", _show_campaign], ["2   Modo libre", _show_free], ["3   Desafíos", _show_challenges],
		["4   Archivo del Cuerpo", _show_archive], ["5   Opciones", _show_options]]
	for it in items:
		_menu.add_child(UI.button(it[0], it[1], 32))
	if OS.has_feature("web"):
		_menu.add_child(UI.button("Volver al Hub", func() -> void: JavaScriptBridge.eval("window.location.href='../../index.html'"), 24))
	elif not OS.has_feature("mobile"):
		_menu.add_child(UI.button("Salir", func() -> void: get_tree().quit(), 24))
	_show_campaign()
	(_menu.get_child(0) as Button).grab_focus.call_deferred()
	Sfx.music("musica_menu")


func _build_bg() -> void:
	var specs := [["res://assets/art/espacio.png", Vector2(-80, -40), 1.4, 4.0], ["res://assets/art/planeta.png", Vector2(1380, 60), 0.55, 0.0],
		["res://assets/art/oa_lejos.png", Vector2(-240, 330), 1.0, 12.0], ["res://assets/art/oa_cerca.png", Vector2(-300, 560), 1.0, 24.0]]
	for s in specs:
		var sp := Sprite2D.new()
		sp.texture = load(s[0])
		sp.centered = false
		sp.position = s[1]
		sp.scale = Vector2(s[2], s[2])
		sp.set_meta("speed", s[3])
		sp.set_meta("x0", (s[1] as Vector2).x)
		add_child(sp)
		_bg.append(sp)


func _process(delta: float) -> void:
	_t += delta
	for sp in _bg:
		var spd: float = float(sp.get_meta("speed"))
		var w: float = (sp as Sprite2D).texture.get_width() * (sp as Sprite2D).scale.x
		if spd > 0.0:
			(sp as Sprite2D).position.x = float(sp.get_meta("x0")) - fmod(_t * spd, maxf(1.0, w - 2200.0))
	_logo.queue_redraw()


func _draw_logo() -> void:
	var vp: Vector2 = _logo.get_viewport_rect().size
	var f: Font = load("res://fonts/Inter-Bold.otf")
	var mono: Font = load("res://fonts/JetBrainsMono.ttf")
	var c := Vector2(110 + 120, 210)
	_glow.modulate = Color(0.3, 1.0, 0.5, 0.45 * (0.75 + 0.25 * sin(_t * 2.0)))
	var tx: float = c.x + 160.0
	_logo.draw_string_outline(f, Vector2(tx, 220), "GREEN LANTERN", HORIZONTAL_ALIGNMENT_LEFT, -1, 120, 14, Color(0.0, 0.1, 0.04, 0.9))
	_logo.draw_string(f, Vector2(tx, 220), "GREEN LANTERN", HORIZONTAL_ALIGNMENT_LEFT, -1, 120, Color(0.55, 1.0, 0.68))
	_logo.draw_string(mono, Vector2(tx + 6, 280), "(2012)  ·  DCU NV  ·  SECTOR 2814", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.85, 1.0, 0.9, 0.85))
	_logo.draw_string(mono, Vector2(vp.x - 760, vp.y - 30), "Prototipo v%s · proyecto fan sin ánimo de lucro" % Game.version(), HORIZONTAL_ALIGNMENT_RIGHT, 730, 18, Color(0.6, 0.85, 0.7, 0.7))


func _clear() -> void:
	for c in _content.get_children():
		c.queue_free()


func _title(t: String, sub: String = "") -> void:
	_content.add_child(UI.label(t, 40, UI.GREEN))
	if sub != "":
		_content.add_child(UI.label(sub, 20, UI.DIM, true))


# ---------------------------------------------------------------- secciones

func _show_campaign() -> void:
	_clear()
	_title("CAMPAÑA", "12 capítulos · 2007 → 2012 · se desbloquean en orden")
	var best: Dictionary = (Game.progress["best"] as Dictionary).get("sim", {})
	var play := UI.button("PRUEBA TÉCNICA  ·  Centro de entrenamiento de Oa" + ("   [%s]" % best["rank"] if not best.is_empty() else ""), func() -> void: _launch("sim"), 28)
	_content.add_child(play)
	_content.add_child(UI.label("Kilowog pone a prueba al recluta Hal Jordan: combate contra varios enemigos, construcciones del anillo, vuelo libre y guiado, y un Coloso de máquina pesada.", 22, UI.DIM))
	for i in CHAPTERS.size():
		if i == 0:
			var b1: Dictionary = (Game.progress["best"] as Dictionary).get("cap1", {})
			var c1 := UI.button("Capítulo 1  ·  %s%s" % [CHAPTERS[0], ("   [%s]" % b1["rank"]) if not b1.is_empty() else ""], func() -> void: _launch("cap1"), 26)
			_content.add_child(c1)
			_content.add_child(UI.label("2007, la Tierra. Un vuelo de pruebas, una nave caída en el desierto y un anillo que elige a Hal Jordan.", 22, UI.DIM))
			continue
		var b := UI.button("Capítulo %d  ·  %s" % [i + 1, CHAPTERS[i]], func() -> void: pass, 24)
		b.disabled = true
		b.tooltip_text = "En desarrollo"
		_content.add_child(b)


func _show_free() -> void:
	_clear()
	_title("MODO LIBRE", "Oa y el Sector 2814")
	_content.add_child(UI.label("Se desbloquea al completar el Capítulo 12: Oa en reconstrucción, patrullas por los 6 sistemas del Sector 2814, la reconstrucción de Korugar e historias personales de los Linternas.", 24))
	var b := UI.button("Bloqueado", func() -> void: pass, 26)
	b.disabled = true
	_content.add_child(b)


func _show_challenges() -> void:
	_clear()
	_title("DESAFÍOS", "Pruebas sueltas del simulador de Oa")
	var bv: Dictionary = (Game.progress["best"] as Dictionary).get("vuelo", {})
	var bc: Dictionary = (Game.progress["best"] as Dictionary).get("coloso", {})
	_content.add_child(UI.button("Circuito de vuelo" + ("   [%s]" % bv["rank"] if not bv.is_empty() else ""), func() -> void: _launch("vuelo"), 28))
	_content.add_child(UI.label("Vuelo guiado: anillos, minas y formaciones de interceptores (persecución, cerco, dispersión y concentración).", 22, UI.DIM))
	_content.add_child(UI.button("Coloso de entrenamiento" + ("   [%s]" % bc["rank"] if not bc.is_empty() else ""), func() -> void: _launch("coloso"), 28))
	_content.add_child(UI.label("Jefe por componentes: reactor, núcleo de antimateria y adaptación a tus construcciones.", 22, UI.DIM))
	var b := UI.button("Desafíos de construcciones", func() -> void: pass, 26)
	b.disabled = true
	_content.add_child(b)


func _show_archive(section: String = "files") -> void:
	_clear()
	_title("ARCHIVO DEL CUERPO", "Expedientes · Tecnología")
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 12)
	tabs.add_child(UI.button("Expedientes", func() -> void: _show_archive("files"), 24))
	tabs.add_child(UI.button("Tecnología", func() -> void: _show_archive("tech"), 24))
	for n in ["Sectores", "Operaciones", "Rankings", "Historia", "Clasificados"]:
		var b := UI.button(n, func() -> void: pass, 24)
		b.disabled = true
		tabs.add_child(b)
	_content.add_child(tabs)
	if section == "files":
		for f in FILES:
			var locked: bool = bool(f["lock"]) and not (f.has("req") and bool(Game.progress.get(f["req"], false)))
			var head := UI.label(("■ " if not locked else "□ ") + f["name"] + "  —  " + f["sub"], 28, UI.TEXT if not locked else UI.DIM)
			_content.add_child(head)
			if locked:
				_content.add_child(UI.label("Se desbloquea durante la campaña.", 20, UI.DIM, true))
			else:
				_content.add_child(UI.label(f["text"], 22, Color(0.8, 0.95, 0.85)))
	else:
		for t in TECH:
			_content.add_child(UI.label(t[0], 28, UI.GREEN))
			_content.add_child(UI.label(t[1], 22, Color(0.8, 0.95, 0.85)))


func _show_options() -> void:
	_clear()
	_title("OPCIONES", "Se guardan en este dispositivo")
	var s: Dictionary = Game.settings
	var diff_names: Array = Game.DIFFICULTIES
	_content.add_child(_cycle("Dificultad", func() -> String: return diff_names[int(s["difficulty"])], func() -> void:
		var top: int = 5 if Game.absolute_unlocked() else 4
		s["difficulty"] = (int(s["difficulty"]) + 1) % top))
	_content.add_child(UI.label("Más dificultad = enemigos más listos, agresivos y coordinados, no más resistentes. «Voluntad absoluta» se desbloquea al completar la campaña.", 18, UI.DIM))
	_content.add_child(_cycle("Rendimiento", func() -> String: return Game.perf_label(), func() -> void:
		s["perf"] = (int(s["perf"]) + 2) % 4 - 1))
	_content.add_child(_cycle("Controles táctiles", func() -> String: return ["Automático", "Ocultos", "Visibles"][int(s["touch"]) + 1], func() -> void:
		s["touch"] = (int(s["touch"]) + 2) % 3 - 1))
	_content.add_child(_slider("Opacidad táctil", "touch_opacity", 0.15, 1.0))
	_content.add_child(_slider("Música", "music", 0.0, 1.0))
	_content.add_child(_slider("Efectos", "sfx", 0.0, 1.0))
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		_content.add_child(_cycle("Pantalla completa", func() -> String: return "Sí" if s["fullscreen"] else "No", func() -> void:
			s["fullscreen"] = not bool(s["fullscreen"])))
	_content.add_child(UI.button("Repetir tutorial táctil", func() -> void:
		s["touch_tutorial_done"] = false
		Game.save_game(), 24))


func _cycle(label: String, get_val: Callable, step: Callable) -> Button:
	var b := UI.button("", func() -> void: pass, 26)
	var refresh := func() -> void: b.text = "%s:  %s" % [label, get_val.call()]
	refresh.call()
	b.pressed.connect(func() -> void:
		step.call()
		Game.save_game()
		Game.apply_settings()
		refresh.call())
	return b


func _slider(label: String, key: String, lo: float, hi: float) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	var l := UI.label(label, 26)
	l.custom_minimum_size = Vector2(300, 0)
	row.add_child(l)
	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = 0.05
	sl.value = float(Game.settings[key])
	sl.custom_minimum_size = Vector2(360, 40)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.value_changed.connect(func(v: float) -> void:
		Game.settings[key] = v
		Game.apply_settings()
		Game.save_game())
	row.add_child(sl)
	return row


func _launch(mission: String) -> void:
	Game.mission = mission
	Game.go("res://scenes/Cap01.tscn" if mission == "cap1" else "res://scenes/Sim.tscn")
