extends CanvasLayer
## HUD del Anillo: salud, voluntad, construcción activa (selector de 6, se
## puede tocar en móvil), objetivo, avisos de amenaza fuera de pantalla,
## comunicaciones de Kilowog, combo, anillos del circuito y barra del jefe.
## Interfaz visual y con el mínimo texto.

var level: Node
var boss: Node2D = null
var objective: String = ""
## Texto del punto de interés cercano («Investigar los restos»…).
var prompt: String = ""
## Nombre del jefe en la barra (si no es el Coloso).
var boss_name: String = ""
var _root: Control
var _lines: Array = []          # cola de [quién, texto, duración]
var _line_t: float = 0.0
var _cur: Array = []
var _hint: String = ""
var _hint_t: float = 0.0
var _adapt_t: float = 0.0
var _t: float = 0.0
var _font: Font
var _mono: Font
var _icons: Texture2D
var _shown_will: float = 100.0
var _shown_hp: float = 100.0
var _portraits: Dictionary = {}

## Retrato de cada interlocutor (PNG 512x512 generado en herramientas/).
const PORTRAITS := {"KILOWOG": "kilowog", "HAL": "hal", "ABIN SUR": "abin_sur", "TORRE DE CONTROL": "torre", "ANILLO": "anillo"}

const G := Color(0.35, 1.0, 0.55)
const G_DIM := Color(0.02, 0.14, 0.07, 0.8)
const SLOT := 86.0


func _ready() -> void:
	layer = 10
	_font = load("res://fonts/Inter-Bold.otf")
	_mono = load("res://fonts/JetBrainsMono.ttf")
	_icons = load("res://assets/art/simbolo.png")
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.draw.connect(_draw_hud)
	add_child(_root)


func say(who: String, text: String, dur: float) -> void:
	_lines.append([who, text, dur])


func hint(key: String) -> void:
	_hint = key
	_hint_t = 7.0


## Vacía las comunicaciones pendientes (y la pista, si `hint`): al reintentar
## una sección o al empezar una cinemática no se arrastran mensajes viejos.
func clear_comms(hint_too: bool = true) -> void:
	_lines.clear()
	_cur = []
	_line_t = 0.0
	if hint_too:
		_hint_t = 0.0


## Cómo cambiar de construcción según el dispositivo en uso.
func switch_text() -> String:
	if Game.touch_visible() and not Controls.using_gamepad:
		return "Toca un icono o el botón de anillo para cambiar"
	if Controls.using_gamepad:
		return "Cruceta ← →: cambiar construcción"
	return "%s, rueda o 1-6: cambiar construcción" % Controls.label_for("construct_next")


func flash_adapt(_c: int) -> void:
	_adapt_t = 2.0


func _process(delta: float) -> void:
	_t += delta
	_adapt_t = maxf(0.0, _adapt_t - delta)
	var hal: Hal = level.hal
	_shown_hp = lerpf(_shown_hp, hal.hp, clampf(delta * 6.0, 0, 1))
	_shown_will = lerpf(_shown_will, hal.will, clampf(delta * 10.0, 0, 1))
	_root.queue_redraw()
	# en cinemáticas no se dibujan ni la radio ni las pistas: quedan en espera
	if level.cine.active:
		return
	_hint_t = maxf(0.0, _hint_t - delta)
	if _line_t > 0.0:
		_line_t -= delta
	elif not _lines.is_empty():
		_cur = _lines.pop_front()
		_line_t = float(_cur[2])
	else:
		_cur = []


func _input(event: InputEvent) -> void:
	# tocar un icono del selector cambia de construcción
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		var p: Vector2 = (event as InputEventScreenTouch).position
		p = _root.get_global_transform_with_canvas().affine_inverse() * p
		if not level.hal.has_ring or level.cine.active:
			return
		var un: Array = level.hal.unlocked
		for k in un.size():
			if _slot_rect(k, un.size()).grow(10).has_point(p):
				level.hal.set_construct(int(un[k]))
				get_viewport().set_input_as_handled()
				return


## Casilla k de n del selector (solo se muestran las construcciones desbloqueadas).
func _slot_rect(k: int, n: int = 6) -> Rect2:
	var vp: Vector2 = _root.get_viewport_rect().size
	var total: float = n * SLOT + (n - 1) * 14.0
	var x0: float = vp.x * 0.5 - total * 0.5
	return Rect2(x0 + k * (SLOT + 14.0), vp.y - SLOT - 34.0, SLOT, SLOT)


func portrait(who: String) -> Texture2D:
	var key: String = String(PORTRAITS.get(who, ""))
	if key == "hal" and level != null and level.hal != null and not level.hal.suited:
		key = "hal_piloto"
	if key == "":
		return null
	if not _portraits.has(key):
		var path: String = "res://assets/art/retratos/%s.png" % key
		_portraits[key] = load(path) if ResourceLoader.exists(path) else null
		if _portraits[key] == null and OS.is_debug_build():
			print("RETRATO PENDIENTE: ", path, " (ver docs/RETRATOS.md)")
	return _portraits[key]


## Retrato de `who` en un marco cuadrado (mismo contenedor que en Batman: PNG
## de 512 px, fondo oscuro, luz marcada y marco integrado), en verde del Cuerpo.
## `c` es el centro y `half` la mitad del lado. Si falta el PNG se dibuja un
## hueco marcado «RETRATO PENDIENTE». Las caras no se dibujan por código.
func _draw_portrait(c: Vector2, half: float, who: String, a: float = 1.0) -> void:
	var r := _root
	var rect := Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0)
	var bw: float = 3.0 if half >= 60.0 else 2.0
	# sombra y fondo
	r.draw_rect(rect.grow(6.0), Color(0, 0, 0, 0.5 * a))
	r.draw_rect(rect, Color(0.008, 0.035, 0.02, a))
	var inner: Rect2 = rect.grow(-(bw + 2.0))
	var tex: Texture2D = portrait(who)
	if tex != null:
		r.draw_texture_rect(tex, inner, false, Color(1, 1, 1, a))
		# luz verde marcada desde arriba y viñeta abajo, sobre la imagen
		var top := Color(0.35, 1.0, 0.55, 0.16 * a)
		var clear := Color(0.35, 1.0, 0.55, 0.0)
		var y_mid: float = inner.position.y + inner.size.y * 0.45
		r.draw_polygon(PackedVector2Array([inner.position, Vector2(inner.end.x, inner.position.y), Vector2(inner.end.x, y_mid), Vector2(inner.position.x, y_mid)]), PackedColorArray([top, top, clear, clear]))
		var dark := Color(0, 0.02, 0.01, 0.6 * a)
		var none := Color(0, 0.02, 0.01, 0.0)
		var y_low: float = inner.position.y + inner.size.y * 0.7
		r.draw_polygon(PackedVector2Array([Vector2(inner.position.x, y_low), Vector2(inner.end.x, y_low), inner.end, Vector2(inner.position.x, inner.end.y)]), PackedColorArray([none, none, dark, dark]))
	else:
		_draw_missing(inner, who, a)
	# marco: borde, filete interior y esquinas reforzadas
	r.draw_rect(rect, Color(G, a), false, bw)
	r.draw_rect(rect.grow(-(bw + 1.0)), Color(0.35, 1.0, 0.55, 0.25 * a), false, 1.0)
	var k: float = half * 0.28
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var p0: Vector2 = c + Vector2(sx * (half + 4.0), sy * (half + 4.0))
			r.draw_line(p0, p0 - Vector2(sx * k, 0), Color(0.75, 1.0, 0.82, a), bw)
			r.draw_line(p0, p0 - Vector2(0, sy * k), Color(0.75, 1.0, 0.82, a), bw)


func _draw_missing(inner: Rect2, who: String, a: float) -> void:
	var r := _root
	var c: Vector2 = inner.get_center()
	var half: float = inner.size.x * 0.5
	var dim := Color(0.35, 1.0, 0.55, 0.14 * a)
	# silueta de busto neutra, sin rasgos
	r.draw_circle(c + Vector2(0, -half * 0.22), half * 0.3, dim)
	var sh := PackedVector2Array()
	for i in 17:
		var t: float = PI + PI * float(i) / 16.0
		sh.append(c + Vector2(cos(t) * half * 0.66, half + sin(t) * half * 0.52))
	r.draw_colored_polygon(sh, dim)
	var ini: String = ""
	for w in who.split(" ", false):
		if w.length() > 2 or ini == "":
			ini += w.substr(0, 1)
	ini = ini.substr(0, 2)
	var fs: int = int(half * 0.5)
	var iw: float = _mono.get_string_size(ini, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	r.draw_string(_mono, c + Vector2(-iw * 0.5, fs * 0.1), ini, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.75, 1.0, 0.82, 0.8 * a))
	if half >= 55.0:
		var tag := "RETRATO PENDIENTE"
		var tw: float = _mono.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		r.draw_rect(Rect2(Vector2(c.x - tw * 0.5 - 6.0, inner.end.y - 24.0), Vector2(tw + 12.0, 18.0)), Color(0, 0, 0, 0.75 * a))
		r.draw_string(_mono, Vector2(c.x - tw * 0.5, inner.end.y - 11.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.8, 0.35, a))


func _draw_hud() -> void:
	if level == null or level.finished:
		return
	var hal: Hal = level.hal
	var vp: Vector2 = _root.get_viewport_rect().size
	var r := _root
	var cine: Cinematic = level.cine
	if cine.bars > 0.0:
		var bh: float = 110.0 * cine.bars
		r.draw_rect(Rect2(0, 0, vp.x, bh), Color(0, 0, 0, 0.92))
		r.draw_rect(Rect2(0, vp.y - bh, vp.x, bh), Color(0, 0, 0, 0.92))
	if cine.active:
		if cine.cur_text != "":
			_dialog(vp, cine)
		return
	if not hal.has_ring:
		_draw_civil(vp)
		return
	# ---- salud y voluntad (arriba a la izquierda)
	var ox := Vector2(36, 30)
	if _icons != null:
		r.draw_circle(ox + Vector2(44, 44), 46.0, Color(0.95, 1.0, 0.96))
		r.draw_arc(ox + Vector2(44, 44), 46.0, 0, TAU, 40, Color(0.35, 1.0, 0.55, 0.4 + 0.4 * clampf(hal.rig.ring_glow, 0.0, 1.0)), 4.0, true)
		r.draw_texture_rect(_icons, Rect2(ox + Vector2(4, 4), Vector2(80, 80)), false, Color(0.1, 0.62, 0.28))
	var bx: float = ox.x + 104.0
	_bar(Vector2(bx, ox.y + 16), 380.0, 20.0, _shown_hp / hal.max_hp, Color(0.95, 0.97, 0.95) if hal.hp > 30.0 else Color(1.0, 0.35, 0.3), "+")
	_bar(Vector2(bx, ox.y + 50), 340.0, 16.0, _shown_will / hal.max_will, G, "o")
	if hal.flight_disabled:
		r.draw_string(_mono, Vector2(bx, ox.y + 96), "VUELO INHIBIDO", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.85, 0.3, 0.6 + 0.4 * sin(_t * 6.0)))
	# ---- objetivo (arriba centro)
	if objective != "" and (boss == null or not is_instance_valid(boss)):
		var w: float = _font.get_string_size(objective, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		r.draw_rect(Rect2(vp.x * 0.5 - w * 0.5 - 24, 26, w + 48, 44), Color(0.0, 0.06, 0.03, 0.55))
		r.draw_rect(Rect2(vp.x * 0.5 - w * 0.5 - 24, 26, 4, 44), G)
		r.draw_string(_font, Vector2(vp.x * 0.5 - w * 0.5, 57), objective, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.9, 1.0, 0.93))
	# ---- jefe
	if boss != null and is_instance_valid(boss) and not boss.dead and boss.state != "intro":
		if boss is Coloso:
			_boss_bar(vp)
		else:
			_simple_boss_bar(vp)
	# ---- circuito: anillos
	if hal.guided:
		var txt: String = "%d / %d" % [level.rings_taken, level.rings_total]
		r.draw_arc(Vector2(vp.x - 230, 64), 22.0, 0, TAU, 24, G, 6.0, true)
		r.draw_string(_font, Vector2(vp.x - 196, 76), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0.9, 1.0, 0.93))
	# ---- combo
	if level.combo >= 3:
		var cs: String = "x%d" % level.combo
		var k: float = clampf(level.combo_t / 1.6, 0.0, 1.0)
		r.draw_string(_font, Vector2(vp.x - 250, 200), cs, HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Color(0.75, 1.0, 0.8, 0.4 + 0.6 * k))
		r.draw_rect(Rect2(vp.x - 250, 214, 160 * k, 5), G)
	# ---- selector de construcciones
	if not hal.guided:
		var un: Array = hal.unlocked
		for k in un.size():
			var i: int = int(un[k])
			var rc: Rect2 = _slot_rect(k, un.size())
			var on: bool = i == hal.construct
			var adapted: bool = is_instance_valid(boss) and boss is Coloso and (boss as Coloso).adapted == i
			r.draw_rect(rc, Color(0.1, 0.55, 0.28, 0.55) if on else G_DIM)
			r.draw_rect(rc, Color(G, 1.0 if on else 0.35), false, 3.0 if on else 1.5)
			draw_construct_icon(r, i, rc.get_center(), 26.0 if on else 22.0, Color(0.92, 1.0, 0.94, 1.0 if on else 0.55))
			r.draw_string(_mono, rc.position + Vector2(6, 18), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(G, 0.5))
			if adapted:
				r.draw_line(rc.position + Vector2(8, 8), rc.end - Vector2(8, 8), Color(0.8, 0.5, 1.0), 5.0)
		var cname: String = Hal.CONSTRUCTS[hal.construct]
		var nw: float = _font.get_string_size(cname, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		r.draw_string(_font, Vector2(vp.x * 0.5 - nw * 0.5, _slot_rect(0, un.size()).position.y - 12), cname, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.85, 1.0, 0.9))
	if prompt != "":
		_draw_prompt(vp)
	# ---- amenazas fuera de pantalla
	_threats(vp)
	# ---- comunicaciones
	if not _cur.is_empty():
		_comms(vp)
	# ---- pista de controles
	if _hint_t > 0.0:
		_draw_hint(vp)


func _bar(p: Vector2, w: float, h: float, k: float, col: Color, icon: String) -> void:
	var r := _root
	k = clampf(k, 0.0, 1.0)
	var skew: float = h * 0.6
	var bg := PackedVector2Array([p, p + Vector2(w, 0), p + Vector2(w - skew, h), p + Vector2(-skew, h)])
	r.draw_colored_polygon(bg, Color(0.0, 0.05, 0.02, 0.7))
	var fw: float = w * k
	if fw > 2.0:
		var fg := PackedVector2Array([p, p + Vector2(fw, 0), p + Vector2(fw - skew, h), p + Vector2(-skew, h)])
		r.draw_colored_polygon(fg, col)
		r.draw_line(p + Vector2(2, 2), p + Vector2(fw - 2, 2), Color(1, 1, 1, 0.35), 2.0)
	r.draw_polyline(bg + PackedVector2Array([bg[0]]), Color(col, 0.5), 1.5, true)
	var ic: Vector2 = p + Vector2(-26 - skew, h * 0.5)
	if icon == "+":
		r.draw_rect(Rect2(ic - Vector2(9, 3), Vector2(18, 6)), col)
		r.draw_rect(Rect2(ic - Vector2(3, 9), Vector2(6, 18)), col)
	else:
		r.draw_arc(ic, 8.0, 0, TAU, 20, col, 3.5, true)


func _boss_bar(vp: Vector2) -> void:
	var r := _root
	var w: float = minf(980.0, vp.x * 0.55)
	var x: float = vp.x * 0.5 - w * 0.5
	var y: float = 46.0
	var title: String = "COLOSO DE ENTRENAMIENTO"
	var tw: float = _font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	r.draw_string(_font, Vector2(vp.x * 0.5 - tw * 0.5, y - 10), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.95, 0.9, 1.0))
	r.draw_rect(Rect2(x, y, w, 16), Color(0, 0, 0, 0.6))
	var k: float = clampf(boss.hull.hp / boss.hull.max_hp, 0.0, 1.0)
	var shielded: bool = boss.components_down() < 2
	r.draw_rect(Rect2(x, y, w * k, 16), Color(0.75, 0.45, 1.0) if not shielded else Color(0.55, 0.5, 0.65))
	r.draw_rect(Rect2(x, y, w, 16), Color(0.85, 0.7, 1.0, 0.6), false, 1.5)
	# componentes: reactor (naranja) y núcleo (violeta)
	var comps := [[boss.reactor, Color(1.0, 0.55, 0.2)], [boss.core, Color(0.7, 0.4, 1.0)]]
	for i in 2:
		var prt: Coloso.Part = comps[i][0]
		var col: Color = comps[i][1]
		var c := Vector2(x + w * 0.5 + (i * 2 - 1) * 70.0, y + 46.0)
		var kk: float = clampf(prt.hp / prt.max_hp, 0.0, 1.0)
		r.draw_circle(c, 18.0, Color(0, 0, 0, 0.6))
		if kk > 0.0:
			r.draw_arc(c, 18.0, -PI * 0.5, -PI * 0.5 + TAU * kk, 32, col, 6.0, true)
			r.draw_circle(c, 8.0, col)
		else:
			r.draw_line(c - Vector2(10, 10), c + Vector2(10, 10), Color(col, 0.5), 4.0)
			r.draw_line(c + Vector2(-10, 10), c + Vector2(10, -10), Color(col, 0.5), 4.0)
	if boss.adapted >= 0:
		var ac := Vector2(x + w + 50.0, y + 8.0)
		var pulse: float = 0.6 + 0.4 * sin(_t * 8.0)
		r.draw_circle(ac, 34.0, Color(0.35, 0.15, 0.55, 0.8))
		draw_construct_icon(r, boss.adapted, ac, 20.0, Color(1, 1, 1, pulse))
		r.draw_line(ac - Vector2(24, 24), ac + Vector2(24, 24), Color(0.9, 0.6, 1.0), 5.0)
		var tk: float = clampf(boss.adapt_t / 12.0, 0.0, 1.0)
		r.draw_arc(ac, 38.0, -PI * 0.5, -PI * 0.5 + TAU * tk, 32, Color(0.9, 0.7, 1.0), 4.0, true)


func _threats(vp: Vector2) -> void:
	var cam_c: Vector2 = level.cam.get_screen_center_position()
	var half: Vector2 = vp * 0.5
	for e in level.enemies:
		if not is_instance_valid(e):
			continue
		var a: Actor = e
		var sp: Vector2 = Vector2(a.wx, Actor.screen_y(a.wz, a.alt + 100.0)) - cam_c + half
		if sp.x > 0.0 and sp.x < vp.x and sp.y > 0.0 and sp.y < vp.y:
			continue
		var c := Vector2(clampf(sp.x, 40.0, vp.x - 40.0), clampf(sp.y, 130.0, vp.y - 160.0))
		var d: Vector2 = (sp - c).normalized()
		var n: Vector2 = d.orthogonal()
		var col := Color(1.0, 0.4, 0.3, 0.85) if (e.state == "windup") else Color(1.0, 0.8, 0.3, 0.7)
		r_tri(c + d * 16.0, c - d * 10.0 + n * 14.0, c - d * 10.0 - n * 14.0, col)


func r_tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	_root.draw_colored_polygon(PackedVector2Array([a, b, c]), col)


func _comms(vp: Vector2) -> void:
	var r := _root
	var who: String = _cur[0]
	var text: String = _cur[1]
	var w: float = minf(760.0, vp.x * 0.5)
	var p := Vector2(36, 150)
	var a: float = clampf(_line_t * 4.0, 0.0, 1.0) * clampf((float(_cur[2]) - _line_t) * 6.0, 0.0, 1.0)
	var lines: PackedStringArray = _wrap(text, w - 130.0, 24)
	var h: float = 54.0 + lines.size() * 30.0
	r.draw_rect(Rect2(p, Vector2(w, h)), Color(0.0, 0.06, 0.03, 0.72 * a))
	r.draw_rect(Rect2(p, Vector2(5, h)), Color(G, a))
	# retrato-emblema
	var pc: Vector2 = p + Vector2(54, h * 0.5)
	_draw_portrait(pc, 34.0, who, a)
	r.draw_string(_mono, p + Vector2(104, 34), who, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(G, a))
	for i in lines.size():
		r.draw_string(_font, p + Vector2(104, 66 + i * 30), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.94, 1.0, 0.95, a))


## Cuadro de diálogo de las cinemáticas: retrato grande, nombre y texto que
## se escribe poco a poco.
func _dialog(vp: Vector2, cine: Cinematic) -> void:
	var r := _root
	var w: float = minf(1320.0, vp.x - 120.0)
	var x: float = vp.x * 0.5 - w * 0.5
	var lines: PackedStringArray = _wrap(cine.cur_text, w - 260.0, 30)
	var h: float = maxf(170.0, 74.0 + lines.size() * 38.0)
	var y: float = vp.y - h - 40.0
	r.draw_rect(Rect2(x, y, w, h), Color(0.0, 0.05, 0.03, 0.88))
	r.draw_rect(Rect2(x, y, w, 3), Color(G, 0.8))
	var pc := Vector2(x + 105, y + h * 0.5)
	_draw_portrait(pc, 76.0, cine.cur_who)
	r.draw_string(_mono, Vector2(x + 210, y + 44), cine.cur_who, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, G)
	var total: int = int(cine.cur_text.length() * cine.cur_shown)
	var used: int = 0
	for i in lines.size():
		var ln: String = lines[i]
		var take: int = clampi(total - used, 0, ln.length())
		used += ln.length() + 1
		r.draw_string(_font, Vector2(x + 210, y + 88 + i * 38), ln.substr(0, take), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.95, 1.0, 0.96))
	var touch: bool = Game.touch_visible() and not Controls.using_gamepad
	var hint: String = ("Toca: continuar  ·  ESQUIVA: saltar escena" if touch else "%s / %s: continuar  ·  mantén %s: saltar escena" % [Controls.label_for("ascend"), Controls.label_for("attack_light"), Controls.label_for("pause")])
	var hw: float = _mono.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	r.draw_string(_mono, Vector2(x + w - hw - 20, y + h - 16), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.7, 0.95, 0.8, 0.55 + 0.25 * sin(_t * 3.0)))
	if cine.skip_progress > 0.0:
		r.draw_rect(Rect2(x + w - hw - 20, y + h - 8, hw * cine.skip_progress, 3), G)


## HUD de Hal sin anillo (piloto): solo objetivo, salud y diálogos.
func _draw_civil(vp: Vector2) -> void:
	var r := _root
	var hal: Hal = level.hal
	_bar(Vector2(140, 46), 300.0, 18.0, _shown_hp / hal.max_hp, Color(0.95, 0.95, 0.92) if hal.hp > 30.0 else Color(1.0, 0.35, 0.3), "+")
	if objective != "":
		var w: float = _font.get_string_size(objective, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		r.draw_rect(Rect2(vp.x * 0.5 - w * 0.5 - 24, 26, w + 48, 44), Color(0.03, 0.03, 0.02, 0.55))
		r.draw_rect(Rect2(vp.x * 0.5 - w * 0.5 - 24, 26, 4, 44), Color(1.0, 0.8, 0.5))
		r.draw_string(_font, Vector2(vp.x * 0.5 - w * 0.5, 57), objective, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.97, 0.92))
	if prompt != "":
		_draw_prompt(vp)
	if not _cur.is_empty():
		_comms(vp)
	if _hint_t > 0.0:
		_draw_hint(vp)


## Aviso de interacción: icono del botón + acción.
func _draw_prompt(vp: Vector2) -> void:
	var r := _root
	var touch: bool = Game.touch_visible()
	var pad: bool = Input.get_connected_joypads().size() > 0 and not touch
	var key: String = "GOLPE" if touch else ("X" if pad else "J")
	var w: float = _font.get_string_size(prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var c := Vector2(vp.x * 0.5, vp.y * 0.62)
	var kw: float = maxf(44.0, _mono.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 20.0)
	var tw: float = kw + 16.0 + w
	var x: float = c.x - tw * 0.5
	var pulse: float = 0.75 + 0.25 * sin(_t * 5.0)
	r.draw_rect(Rect2(x - 16, c.y - 30, tw + 32, 56), Color(0.0, 0.05, 0.03, 0.7))
	r.draw_rect(Rect2(x, c.y - 21, kw, 38), Color(G, pulse), false, 2.5)
	r.draw_string(_mono, Vector2(x + kw * 0.5 - _mono.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x * 0.5, c.y + 6), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, G)
	r.draw_string(_font, Vector2(x + kw + 16, c.y + 8), prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.95, 1.0, 0.96))


## Barra de jefe genérica (enemigos jefe que no son el Coloso).
func _simple_boss_bar(vp: Vector2) -> void:
	var r := _root
	var w: float = minf(900.0, vp.x * 0.5)
	var x: float = vp.x * 0.5 - w * 0.5
	var y: float = 46.0
	var tw: float = _font.get_string_size(boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	r.draw_string(_font, Vector2(vp.x * 0.5 - tw * 0.5, y - 10), boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.92, 0.8))
	r.draw_rect(Rect2(x, y, w, 16), Color(0, 0, 0, 0.6))
	var k: float = clampf(float(boss.get("hp")) / maxf(1.0, float(boss.get("max_hp"))), 0.0, 1.0)
	r.draw_rect(Rect2(x, y, w * k, 16), Color(0.95, 0.7, 0.3))
	r.draw_rect(Rect2(x, y, w, 16), Color(1.0, 0.85, 0.6, 0.6), false, 1.5)


func _wrap(text: String, w: float, size: int) -> PackedStringArray:
	var out := PackedStringArray()
	var cur: String = ""
	for word in text.split(" "):
		var t: String = word if cur == "" else cur + " " + word
		if _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w and cur != "":
			out.append(cur)
			cur = word
		else:
			cur = t
	if cur != "":
		out.append(cur)
	return out


func _draw_hint(vp: Vector2) -> void:
	var touch: bool = Game.touch_visible() and not Controls.using_gamepad
	var K := func(a: String) -> String: return Controls.label_for(a)
	var stick: String = "Stick" if (touch or Controls.using_gamepad) else "WASD"
	var alt_keys: String = "Stick" if (touch or Controls.using_gamepad) else "W/S o %s/%s" % [K.call("ascend"), K.call("descend")]
	var txt: String = ""
	match _hint:
		"move":
			txt = "%s: moverte · %s: volar · %s: golpe · %s: fuerte · %s: esquiva · %s: construcción" % [stick, K.call("ascend"), K.call("attack_light"), K.call("attack_heavy"), K.call("dodge"), K.call("construct_next")]
		"switch":
			txt = switch_text()
		"heavy":
			txt = "PUÑO + %s = MARTILLO" % K.call("attack_heavy")
		"platform":
			txt = "PLATAFORMA + %s: crea un apoyo · o CAÑÓN contra el generador" % K.call("attack_light")
		"guided":
			txt = "%s: altura · %s: disparar · %s: ráfaga · %s: tonel" % [alt_keys, K.call("attack_light"), K.call("attack_heavy"), K.call("dodge")]
		"jet":
			txt = "%s: altura · %s: tonel" % [alt_keys, K.call("dodge")]
		"walk":
			txt = "%s: caminar · %s: rodar · %s: investigar" % [stick, K.call("dodge"), K.call("interact")]
		"fist":
			txt = "%s: puño de luz · %s: martillo" % [K.call("attack_light"), K.call("attack_heavy")]
		"shield":
			txt = "Mantén %s: escudo · bloquea y devuelve · suelta para contraatacar" % K.call("shield")
		"fly":
			txt = "%s: subir · %s: bajar" % [K.call("ascend"), K.call("descend")]
		"jetpack":
			txt = "PROPULSOR: %s acelerón · %s embestida" % [K.call("attack_light"), K.call("attack_heavy")]
	if txt == "":
		return
	var a: float = clampf(_hint_t, 0.0, 1.0)
	var w: float = _mono.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var y: float = vp.y - SLOT - 110.0
	_root.draw_rect(Rect2(vp.x * 0.5 - w * 0.5 - 18, y - 28, w + 36, 40), Color(0.0, 0.05, 0.02, 0.6 * a))
	_root.draw_string(_mono, Vector2(vp.x * 0.5 - w * 0.5, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.85, 1.0, 0.9, a))


## Iconos vectoriales de las 6 construcciones (también los usa el menú).
static func draw_construct_icon(ci: CanvasItem, i: int, c: Vector2, s: float, col: Color) -> void:
	match i:
		0:  # puño / martillo
			ci.draw_rect(Rect2(c + Vector2(-s * 0.7, -s * 0.5), Vector2(s * 1.2, s)), col)
			ci.draw_rect(Rect2(c + Vector2(s * 0.5, -s * 0.5), Vector2(s * 0.3, s * 0.75)), col)
			ci.draw_rect(Rect2(c + Vector2(-s * 1.0, -s * 0.2), Vector2(s * 0.35, s * 0.5)), col)
		1:  # espada
			ci.draw_line(c + Vector2(-s * 0.8, s * 0.8), c + Vector2(s * 0.85, -s * 0.85), col, s * 0.22, true)
			ci.draw_line(c + Vector2(-s * 0.75, s * 0.2), c + Vector2(-s * 0.2, s * 0.75), col, s * 0.18, true)
		2:  # escudo
			var pts := PackedVector2Array([c + Vector2(-s * 0.75, -s * 0.8), c + Vector2(s * 0.75, -s * 0.8), c + Vector2(s * 0.7, s * 0.1), c + Vector2(0, s * 0.9), c + Vector2(-s * 0.7, s * 0.1)])
			ci.draw_colored_polygon(pts, col)
		3:  # cañón
			ci.draw_rect(Rect2(c + Vector2(-s * 0.9, -s * 0.3), Vector2(s * 1.5, s * 0.6)), col)
			ci.draw_circle(c + Vector2(s * 0.75, 0), s * 0.35, col)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.6, s * 0.3), Vector2(s * 0.3, s * 0.5)), col)
		4:  # plataforma / gancho
			ci.draw_rect(Rect2(c + Vector2(-s * 0.95, s * 0.25), Vector2(s * 1.9, s * 0.35)), col)
			ci.draw_line(c + Vector2(0, s * 0.2), c + Vector2(0, -s * 0.6), col, s * 0.16)
			ci.draw_arc(c + Vector2(s * 0.25, -s * 0.6), s * 0.25, PI, TAU, 10, col, s * 0.16)
		5:  # propulsor / vehículo
			var pj := PackedVector2Array([c + Vector2(s, 0), c + Vector2(-s * 0.2, -s * 0.35), c + Vector2(-s * 0.5, -s * 0.9), c + Vector2(-s * 0.7, -s * 0.9),
				c + Vector2(-s * 0.6, -s * 0.2), c + Vector2(-s * 0.95, -s * 0.2), c + Vector2(-s * 0.95, s * 0.2), c + Vector2(-s * 0.6, s * 0.2),
				c + Vector2(-s * 0.7, s * 0.9), c + Vector2(-s * 0.5, s * 0.9), c + Vector2(-s * 0.2, s * 0.35)])
			ci.draw_colored_polygon(pj, col)
