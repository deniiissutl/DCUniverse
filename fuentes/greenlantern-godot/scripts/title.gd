extends Node2D
## Menú principal de GREEN LANTERN (2012):
## 1. Campaña · 2. Modo libre · 3. Desafíos · 4. Archivo del Cuerpo · 5. Opciones

const FILES := [
	{"name": "Hal Jordan", "key": "hal", "sub": "Green Lantern · Sector 2814", "text": "Piloto de pruebas humano elegido por el anillo de Abin Sur. Impulsivo, creativo con el anillo y leal hasta el final. Llega a Oa en 2007 para empezar su formación.\n\nReparto: Chris Pine.", "lock": false},
	{"name": "Abin Sur", "key": "abin_sur", "sub": "Green Lantern · Sector 2814", "text": "Veterano del Cuerpo y guardián del Sector 2814. Herido de muerte en una emboscada en el espacio, se estrelló en la Tierra. Su anillo buscó a alguien capaz de superar un gran miedo y eligió a Hal Jordan.", "lock": true, "req": "cap1_done"},
	{"name": "Kilowog", "key": "kilowog", "sub": "Instructor del Cuerpo", "text": "Veterano de Bolovax Vik y responsable de convertir reclutas en Linternas. Exigente en el entrenamiento, leal fuera de él. A los novatos los llama «poozer».", "lock": false},
	{"name": "Sinestro", "key": "sinestro", "sub": "Green Lantern · Korugar", "text": "Disciplinado, perfeccionista y respetado como uno de los mejores Linternas del Cuerpo. Mentor de Hal Jordan en Oa.\n\nReparto: Mark Strong.", "lock": false},
	{"name": "Tomar-Re", "key": "tomar_re", "sub": "Consejero veterano", "text": "Reflexivo y paciente. Prefiere entender un problema antes de golpearlo. Aliado cercano de Hal.", "lock": false},
	{"name": "Salaak", "key": "salaak", "sub": "Coordinación operativa de Oa", "text": "Metódico y fiel al protocolo. Asigna patrullas y operaciones desde Oa, y choca a menudo con la improvisación de Hal.", "lock": false},
	{"name": "Los Guardianes", "key": "guardianes", "sub": "Guardianes del Universo", "text": "Dirigen el Cuerpo desde la Cámara de los Guardianes, en Oa. Cinco voces destacan entre ellos: Reformista, Tradicionalista, Pragmático, Investigador y Mediador.", "lock": false},
	{"name": "Arisia Rrab", "key": "arisia", "sub": "Expediente reservado", "text": "", "lock": true},
	{"name": "Ch'p", "key": "chp", "sub": "Expediente reservado", "text": "", "lock": true},
	{"name": "Katma Tui", "key": "katma_tui", "sub": "Expediente reservado", "text": "", "lock": true},
	{"name": "G'nort", "key": "gnort", "sub": "Expediente reservado", "text": "", "lock": true},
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

## PNG opcionales (con transparencia) que se pueden colocar a mano; si faltan,
## se usa el respaldo dibujado. Lista completa en docs/IMAGENES_MENU.md.
const UI_LOGO := "res://assets/ui/gl_logo.png"        # emblema (cuadrado) o logotipo ancho
const UI_RING := "res://assets/ui/gl_ring.png"        # elemento circular de la cabecera
const ICON_DIR := "res://assets/ui/icons/%s.png"
const SECTIONS := [
	["campana", "Campaña", "_show_campaign"],
	["libre", "Modo libre", "_show_free"],
	["desafios", "Desafíos", "_show_challenges"],
	["archivo", "Archivo del Cuerpo", "_show_archive"],
	["opciones", "Opciones", "_show_options"],
]
const MENU_TOP := 372.0
const MARGIN_X := 110.0

var _ui: Control
var _menu: VBoxContainer
var _content: VBoxContainer
var _content_panel: PanelContainer
var _scroll: ScrollContainer
var _margin: MarginContainer
var _bg: Array = []
var _t: float = 0.0
var _logo: Control
var _glow: TextureRect
var _emblem: TextureRect
var _logo_tex: Texture2D
var _ring_tex: Texture2D
var _wordmark: bool = false
var _section_btns: Array = []
var _section: int = 0


func _ready() -> void:
	_logo_tex = UI.optional_tex(UI_LOGO)
	_ring_tex = UI.optional_tex(UI_RING)
	_wordmark = _logo_tex != null and _logo_tex.get_width() > _logo_tex.get_height() * 1.6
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
	_glow.position = Vector2(MARGIN_X - 130, -60)
	_glow.size = Vector2(460, 460)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.add_child(_glow)
	_emblem = TextureRect.new()
	_emblem.texture = _logo_tex if (_logo_tex != null and not _wordmark) else load("res://assets/art/emblema.png")
	_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_emblem.position = Vector2(MARGIN_X, 70)
	_emblem.size = Vector2(200, 200)
	_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emblem.visible = not _wordmark
	_logo.add_child(_emblem)
	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_margin.add_theme_constant_override("margin_left", int(MARGIN_X))
	_margin.add_theme_constant_override("margin_top", int(MENU_TOP))
	_margin.add_theme_constant_override("margin_right", int(MARGIN_X))
	_margin.add_theme_constant_override("margin_bottom", 76)
	_ui.add_child(_margin)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 48)
	_margin.add_child(hb)
	_menu = VBoxContainer.new()
	_menu.custom_minimum_size = Vector2(500, 0)
	_menu.add_theme_constant_override("separation", 12)
	_menu.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	hb.add_child(_menu)
	_content_panel = PanelContainer.new()
	_content_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var pnl := (UI.theme().get_stylebox("panel", "PanelContainer") as StyleBoxFlat).duplicate() as StyleBoxFlat
	pnl.bg_color = Color(0.01, 0.06, 0.035, 0.86)
	pnl.border_color = Color(0.35, 1.0, 0.55, 0.35)
	pnl.border_width_top = 3
	pnl.set_content_margin_all(28)
	pnl.content_margin_left = 34
	pnl.content_margin_right = 34
	_content_panel.add_theme_stylebox_override("panel", pnl)
	hb.add_child(_content_panel)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_content_panel.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 12)
	_scroll.add_child(_content)
	for i in SECTIONS.size():
		var sec: Array = SECTIONS[i]
		var b := _menu_button(str(i + 1), sec[0], sec[1], Callable(self, sec[2]), 30)
		_section_btns.append(b)
		_menu.add_child(b)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	_menu.add_child(gap)
	if OS.has_feature("web"):
		_menu.add_child(_menu_button("", "hub", "Volver al Hub", func() -> void: JavaScriptBridge.eval("window.location.href='../../index.html'"), 24, true))
	elif not OS.has_feature("mobile"):
		_menu.add_child(_menu_button("", "salir", "Salir", func() -> void: get_tree().quit(), 24, true))
	get_viewport().size_changed.connect(_layout)
	_layout()
	_show_campaign()
	(_menu.get_child(0) as Button).grab_focus.call_deferred()
	Sfx.music("musica_menu")


## Botón del menú lateral con hueco de icono a la izquierda: el PNG de
## assets/ui/icons si existe, si no una insignia con el número.
func _menu_button(num: String, icon: String, text: String, cb: Callable, size: int, ghost: bool = false) -> Button:
	var b := UI.button(text, cb, size)
	b.add_theme_font_override("font", UI.bold())
	b.custom_minimum_size = Vector2(0, 70 if not ghost else 56)
	UI.style_menu_button(b, false, ghost)
	var tex: Texture2D = UI.optional_tex(ICON_DIR % icon)
	var slot := Control.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.position = Vector2(22, 0)
	slot.size = Vector2(52, 70 if not ghost else 56)
	slot.draw.connect(func() -> void:
		var on: bool = b.has_focus() or b.is_hovered() or _section_btns.find(b) == _section
		var col: Color = Color.WHITE if on else Color(0.55, 0.95, 0.68, 0.85)
		var c := Vector2(26, slot.size.y * 0.5)
		if tex != null:
			slot.draw_texture_rect(tex, Rect2(c - Vector2(20, 20), Vector2(40, 40)), false, col)
		elif num != "":
			slot.draw_circle(c, 19.0, Color(0.35, 1.0, 0.55, 0.28 if on else 0.1))
			slot.draw_arc(c, 19.0, 0, TAU, 32, col, 2.0, true)
			var f: Font = UI.bold()
			var w: float = f.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			slot.draw_string(f, c + Vector2(-w * 0.5, 8), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, col)
		else:
			# flecha de «volver / salir»
			slot.draw_polyline(PackedVector2Array([c + Vector2(6, -10), c + Vector2(-6, 0), c + Vector2(6, 10)]), col, 3.0, true)
			slot.draw_line(c + Vector2(-6, 0), c + Vector2(16, 0), col, 3.0, true))
	b.add_child(slot)
	b.focus_entered.connect(slot.queue_redraw)
	b.focus_exited.connect(slot.queue_redraw)
	b.mouse_entered.connect(slot.queue_redraw)
	b.mouse_exited.connect(slot.queue_redraw)
	if num == "2" and not Game.progress.get("campaign_done", false):
		# Modo libre: se puede abrir para leer, pero se marca como bloqueado
		b.draw.connect(func() -> void: UI.draw_lock(b, Vector2(b.size.x - 34.0, b.size.y * 0.5 + 2.0), 22.0, Color(1.0, 0.78, 0.4, 0.7)))
	return b


func _select(i: int) -> void:
	_section = i
	for k in _section_btns.size():
		var b: Button = _section_btns[k]
		UI.style_menu_button(b, k == i)
		for c in b.get_children():
			(c as CanvasItem).queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	# atajos 1-5 como en el menú de Batman
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = (event as InputEventKey).keycode - KEY_1
		if k >= 0 and k < _section_btns.size():
			(_section_btns[k] as Button).grab_focus()
			(_section_btns[k] as Button).pressed.emit()
			get_viewport().set_input_as_handled()


func _build_bg() -> void:
	var specs := [["res://assets/art/espacio.png", 4.0], ["res://assets/art/oa_lejos.png", 12.0], ["res://assets/art/oa_cerca.png", 24.0]]
	for sp_s in specs:
		var sp := Sprite2D.new()
		sp.texture = load(sp_s[0])
		sp.centered = false
		sp.set_meta("speed", sp_s[1])
		add_child(sp)
		_bg.append(sp)


## Recoloca el fondo para cubrir TODA la ventana (con aspecto «expand» la
## pantalla puede ser más alta o ancha que 1920x1080): el cielo se escala a la
## ventana y la ciudad de Oa se apoya siempre en el borde inferior.
func _layout() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var sky: Sprite2D = _bg[0]
	var ks: float = maxf((vp.x + 360.0) / sky.texture.get_width(), (vp.y + 80.0) / sky.texture.get_height())
	sky.scale = Vector2(ks, ks)
	sky.position.y = -40.0
	var far: Sprite2D = _bg[1]
	var kf: float = maxf(1.0, (vp.x + 500.0) / far.texture.get_width())
	far.scale = Vector2(kf, kf)
	far.position.y = vp.y - far.texture.get_height() * kf + 20.0 * kf
	var near: Sprite2D = _bg[2]
	var kn: float = maxf(1.0, (vp.x + 500.0) / near.texture.get_width())
	near.scale = Vector2(kn, kn)
	near.position.y = vp.y - near.texture.get_height() * kn + 110.0 * kn
	queue_redraw()
	_fit_panel.call_deferred()


func _draw() -> void:
	# base continua bajo todas las capas: nunca queda una franja negra
	var vp: Vector2 = get_viewport_rect().size
	var top := Color(0.01, 0.04, 0.05)
	var bot := Color(0.02, 0.09, 0.05)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(vp.x, 0), Vector2(vp.x, vp.y), Vector2(0, vp.y)]), PackedColorArray([top, top, bot, bot]))


func _process(delta: float) -> void:
	_t += delta
	var vp: Vector2 = get_viewport_rect().size
	for sp in _bg:
		var spr: Sprite2D = sp
		var w: float = spr.texture.get_width() * spr.scale.x
		spr.position.x = -fmod(_t * float(spr.get_meta("speed")), maxf(1.0, w - vp.x - 40.0))
	_logo.queue_redraw()


func _draw_logo() -> void:
	var vp: Vector2 = _logo.get_viewport_rect().size
	var f: Font = UI.bold()
	var fr: Font = UI.regular()
	_glow.modulate = Color(0.3, 1.0, 0.5, 0.4 * (0.75 + 0.25 * sin(_t * 2.0)))
	# degradado inferior suave para dar contraste a los paneles (no es una franja)
	var g0 := Color(0.0, 0.03, 0.02, 0.0)
	var g1 := Color(0.0, 0.03, 0.02, 0.55)
	_logo.draw_polygon(PackedVector2Array([Vector2(0, vp.y - 320), Vector2(vp.x, vp.y - 320), Vector2(vp.x, vp.y), Vector2(0, vp.y)]), PackedColorArray([g0, g0, g1, g1]))
	var tx: float = MARGIN_X + 240.0
	var title_end: float = tx
	if _wordmark:
		var h: float = 190.0
		var w: float = h * _logo_tex.get_width() / _logo_tex.get_height()
		_logo.draw_texture_rect(_logo_tex, Rect2(MARGIN_X, 60, w, h), false)
		title_end = MARGIN_X + w
	else:
		_logo.draw_string_outline(f, Vector2(tx, 196), "GREEN LANTERN", HORIZONTAL_ALIGNMENT_LEFT, -1, 116, 12, Color(0.0, 0.1, 0.04, 0.9))
		_logo.draw_string(f, Vector2(tx, 196), "GREEN LANTERN", HORIZONTAL_ALIGNMENT_LEFT, -1, 116, Color(0.6, 1.0, 0.72))
		title_end = tx + f.get_string_size("GREEN LANTERN", HORIZONTAL_ALIGNMENT_LEFT, -1, 116).x
	# subtítulo con la misma familia (Inter), espaciado y en verde atenuado
	var sub := "2012   ·   DCU NV   ·   SECTOR 2814"
	var sx: float = tx + 6.0 if not _wordmark else MARGIN_X + 6.0
	var sy: float = 254.0
	_logo.draw_string(fr, Vector2(sx, sy), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(0.75, 1.0, 0.84, 0.88))
	var sub_end: float = sx + fr.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	# elemento circular: núcleo de energía alineado con el bloque del título y
	# unido a él por una línea de luz, para que forme parte de la cabecera
	var rad: float = 104.0
	var rc := Vector2(clampf(vp.x - MARGIN_X - rad, title_end + rad + 70.0, vp.x - rad - 20.0), 170.0)
	var line_y: float = sy - 9.0
	var lx0: float = sub_end + 28.0
	var lx1: float = rc.x - rad - 18.0
	if lx1 > lx0 + 40.0:
		_logo.draw_line(Vector2(lx0, line_y), Vector2(lx1, line_y), Color(0.35, 1.0, 0.55, 0.35), 2.0, true)
		_logo.draw_line(Vector2(lx1 - 8, line_y), Vector2(lx1, line_y), Color(0.6, 1.0, 0.72, 0.9), 3.0, true)
		_logo.draw_line(Vector2(lx1, line_y), rc + Vector2(-rad, 0).rotated(0.45), Color(0.35, 1.0, 0.55, 0.35), 2.0, true)
	_draw_core(rc, rad)
	_logo.draw_string(fr, Vector2(vp.x - 760, vp.y - 30), "Prototipo v%s  ·  proyecto fan sin ánimo de lucro" % Game.version(), HORIZONTAL_ALIGNMENT_RIGHT, 730, 18, Color(0.6, 0.85, 0.7, 0.7))


func _draw_core(c: Vector2, rad: float) -> void:
	var pulse: float = 0.75 + 0.25 * sin(_t * 2.2)
	for i in 6:
		_logo.draw_circle(c, rad * (1.55 - i * 0.09), Color(0.2, 1.0, 0.45, 0.025 * pulse))
	if _ring_tex != null:
		_logo.draw_texture_rect(_ring_tex, Rect2(c - Vector2(rad, rad) * 1.15, Vector2(rad, rad) * 2.3), false)
		return
	# respaldo dibujado: núcleo de energía (sin personajes ni logotipos)
	_logo.draw_circle(c, rad, Color(0.01, 0.08, 0.04, 0.85))
	_logo.draw_circle(c, rad * 0.62, Color(0.12, 0.62, 0.3, 0.35 + 0.15 * pulse))
	_logo.draw_circle(c, rad * 0.4, Color(0.45, 1.0, 0.62, 0.55 + 0.2 * pulse))
	_logo.draw_circle(c, rad * 0.2, Color(0.9, 1.0, 0.92, 0.9))
	_logo.draw_arc(c, rad, 0, TAU, 64, Color(0.35, 1.0, 0.55, 0.85), 3.0, true)
	_logo.draw_arc(c, rad * 0.8, 0, TAU, 64, Color(0.35, 1.0, 0.55, 0.3), 1.5, true)
	# arcos que giran a distintas velocidades
	for k in 3:
		var a0: float = _t * (0.5 + k * 0.35) * (1.0 if k % 2 == 0 else -1.0) + k * 2.1
		_logo.draw_arc(c, rad * (0.9 - k * 0.07), a0, a0 + 1.1, 18, Color(0.6, 1.0, 0.72, 0.8 - k * 0.2), 4.0 - k, true)
	# órbita inclinada
	var orb := PackedVector2Array()
	for i in 49:
		var t: float = TAU * float(i) / 48.0
		orb.append(c + Vector2(cos(t) * rad * 1.32, sin(t) * rad * 0.34).rotated(-0.35))
	_logo.draw_polyline(orb, Color(0.35, 1.0, 0.55, 0.4), 2.0, true)
	var ot: float = _t * 0.9
	_logo.draw_circle(c + Vector2(cos(ot) * rad * 1.32, sin(ot) * rad * 0.34).rotated(-0.35), 6.0, Color(0.8, 1.0, 0.86))


func _clear() -> void:
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()


## Cabecera del panel derecho: icono o barra, título, subtítulo y separador.
func _title(t: String, sub: String = "") -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	var icon: String = String(SECTIONS[_section][0])
	var tex: Texture2D = UI.optional_tex(ICON_DIR % icon)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(52, 52)
		head.add_child(tr)
	else:
		var bar := ColorRect.new()
		bar.color = UI.GREEN
		bar.custom_minimum_size = Vector2(6, 52)
		head.add_child(bar)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	var tl := UI.label(t, 38, UI.GREEN)
	tl.add_theme_font_override("font", UI.bold())
	v.add_child(tl)
	if sub != "":
		var sl := UI.label(sub, 20, UI.DIM)
		sl.add_theme_font_override("font", UI.regular())
		v.add_child(sl)
	head.add_child(v)
	_content.add_child(head)
	var sep := ColorRect.new()
	sep.color = Color(0.35, 1.0, 0.55, 0.25)
	sep.custom_minimum_size = Vector2(0, 2)
	_content.add_child(sep)


func _body(text: String, size: int = 22, col: Color = Color(0.8, 0.95, 0.85)) -> Label:
	var l := UI.label(text, size, col)
	l.add_theme_font_override("font", UI.regular())
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(l)
	return l


## Ajusta el panel derecho a su contenido: al menos tan alto como el menú
## lateral (las dos columnas acaban a la vez) y como mucho hasta el pie.
func _fit_panel() -> void:
	if _scroll == null:
		return
	var vp: Vector2 = get_viewport_rect().size
	var avail: float = vp.y - MENU_TOP - 76.0 - 56.0
	var want: float = _content.get_combined_minimum_size().y
	var menu_h: float = _menu.get_combined_minimum_size().y - 56.0
	_scroll.custom_minimum_size.y = clampf(maxf(want, menu_h), 120.0, maxf(120.0, avail))


func _rank(key: String) -> String:
	var b: Dictionary = (Game.progress["best"] as Dictionary).get(key, {})
	return "RANGO %s" % b["rank"] if not b.is_empty() else ""


# ---------------------------------------------------------------- secciones

func _show_campaign() -> void:
	_select(0)
	_clear()
	_title("CAMPAÑA", "12 capítulos  ·  2007 → 2012  ·  se desbloquean en orden")
	_content.add_child(UI.card("Prueba técnica  ·  Centro de entrenamiento de Oa", "Kilowog pone a prueba al recluta Hal Jordan: combate, construcciones del anillo, vuelo libre y guiado, y un Coloso de máquina pesada.", func() -> void: _launch("sim"), _rank("sim")))
	_content.add_child(UI.card("Capítulo 1  ·  %s" % CHAPTERS[0], "2007, la Tierra. Un vuelo de pruebas, una nave caída en el desierto y un anillo que elige a Hal Jordan.", func() -> void: _launch("cap1"), _rank("cap1")))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for i in range(1, CHAPTERS.size()):
		var c := UI.card("%02d  ·  %s" % [i + 1, CHAPTERS[i]], "", func() -> void: pass, "", false)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(c)
	_content.add_child(grid)
	_fit_panel.call_deferred()


func _show_free() -> void:
	_select(1)
	_clear()
	_title("MODO LIBRE", "Oa y el Sector 2814")
	_body("Se desbloquea al completar el Capítulo 12: Oa en reconstrucción, patrullas por los 6 sistemas del Sector 2814, la reconstrucción de Korugar e historias personales de los Linternas.", 24)
	_content.add_child(UI.card("Oa  ·  patrullas del Sector 2814", "Completa la campaña para abrirlo.", func() -> void: pass, "BLOQUEADO", false))
	_fit_panel.call_deferred()


func _show_challenges() -> void:
	_select(2)
	_clear()
	_title("DESAFÍOS", "Pruebas sueltas del simulador de Oa")
	_content.add_child(UI.card("Circuito de vuelo", "Vuelo guiado: anillos, minas y formaciones de interceptores (persecución, cerco, dispersión y concentración).", func() -> void: _launch("vuelo"), _rank("vuelo")))
	_content.add_child(UI.card("Coloso de entrenamiento", "Jefe por componentes: reactor, núcleo de antimateria y adaptación a tus construcciones.", func() -> void: _launch("coloso"), _rank("coloso")))
	_content.add_child(UI.card("Desafíos de construcciones", "Retos con una sola construcción y tiempo límite.", func() -> void: pass, "PRÓXIMAMENTE", false))
	_fit_panel.call_deferred()


func _show_archive(section: String = "files") -> void:
	_select(3)
	_clear()
	_title("ARCHIVO DEL CUERPO", "Expedientes  ·  Tecnología")
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 10)
	tabs.add_theme_constant_override("v_separation", 10)
	for tab in [["Expedientes", "files"], ["Tecnología", "tech"]]:
		var tb := UI.button(tab[0], func() -> void: _show_archive(tab[1]), 22)
		tb.custom_minimum_size = Vector2(0, 50)
		UI.style_menu_button(tb, tab[1] == section)
		(tb.get_theme_stylebox("normal") as StyleBoxFlat).content_margin_left = 22
		for st in ["hover", "focus", "pressed", "disabled"]:
			(tb.get_theme_stylebox(st) as StyleBoxFlat).content_margin_left = 22
		tabs.add_child(tb)
	for n in ["Sectores", "Operaciones", "Rankings", "Historia", "Clasificados"]:
		var b := UI.button(n, func() -> void: pass, 22)
		b.custom_minimum_size = Vector2(0, 50)
		b.disabled = true
		UI.style_menu_button(b)
		(b.get_theme_stylebox("disabled") as StyleBoxFlat).content_margin_left = 22
		tabs.add_child(b)
	_content.add_child(tabs)
	if section == "files":
		for f in FILES:
			var locked: bool = bool(f["lock"]) and not (f.has("req") and bool(Game.progress.get(f["req"], false)))
			# ficha: retrato enmarcado a la izquierda, nombre y texto a la derecha
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 22)
			var pf := PortraitFrame.make(String(f.get("key", "")), String(f["name"]), 128.0, locked)
			pf.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(pf)
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_theme_constant_override("separation", 6)
			var head := UI.label(f["name"] + "  —  " + f["sub"], 26, UI.TEXT if not locked else UI.DIM)
			head.add_theme_font_override("font", UI.bold())
			col.add_child(head)
			var body := _body("Se desbloquea durante la campaña." if locked else String(f["text"]), 20 if locked else 22, UI.DIM if locked else Color(0.8, 0.95, 0.85))
			_content.remove_child(body)
			col.add_child(body)
			row.add_child(col)
			_content.add_child(row)
	else:
		for t in TECH:
			var hl := UI.label(t[0], 26, UI.GREEN)
			hl.add_theme_font_override("font", UI.bold())
			_content.add_child(hl)
			_body(t[1])
	_fit_panel.call_deferred()


func _show_options() -> void:
	_select(4)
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
	_fit_panel.call_deferred()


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
