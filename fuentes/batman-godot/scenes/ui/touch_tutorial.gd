class_name TouchTutorial
extends CanvasLayer
## Mini tutorial del mando táctil (primera partida en móvil/tablet o con el
## mando táctil activado). Pausa el juego y, paso a paso, señala con flechas
## animadas cada control de TouchControls con una etiqueta breve.
##
## · TouchControls lo crea, lo arranca y oscurece la escena resaltando el
##   control señalado (capa 48). Este nodo (capa 49) dibuja solo las flechas y
##   la etiqueta, que se colocan siempre fuera de los botones señalados.
## · Avanza con «Siguiente» (o Intro / Espacio con el foco en él) o tocando el
##   control señalado; «Saltar tutorial», Esc o Pausa lo cierran.
## · Al terminar o saltarlo se guarda en user://ajustes.json
##   (settings.touch_tutorial_done) y no vuelve a salir; se puede repetir
##   desde Configuración → Mando táctil.

signal closed

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const INK := Color("#020305")

## ids: controles de TouchControls.BUTTONS («stick» = palanca de movimiento).
const STEPS := [
	{"ids": ["stick"], "t": "Moverse", "s": "Arrastra el pulgar · a fondo, corres · abajo, te agachas"},
	{"ids": ["sneak"], "t": "Sigilo", "s": "Quedas agachado sin mantener el pulgar"},
	{"ids": ["jump"], "t": "Saltar y planear", "s": "Mantén pulsado para planear con la capa"},
	{"ids": ["attack", "heavy"], "t": "Golpe y golpe fuerte", "s": ""},
	{"ids": ["counter", "dodge"], "t": "Contraataque y esquiva", "s": "Contraataca cuando un enemigo vaya a golpear"},
	{"ids": ["gadget", "gnext"], "t": "Batarang y cambio de gadget", "s": ""},
	{"ids": ["grapple"], "t": "Batgarra", "s": "Engánchate a cornisas lejanas"},
	{"ids": ["detective"], "t": "Visión Detective", "s": "Revela pistas y enemigos"},
	{"ids": ["interact"], "t": "Acción y derribo", "s": "Se ilumina cuando hay algo cerca"},
	{"ids": ["pause"], "t": "Pausa", "s": "En las escenas, mantenla para saltarlas"},
]

var active: bool = false
var step: int = 0

var _fx: Control
var _box: PanelContainer
var _count: Label
var _title: Label
var _sub: Label
var _next: Button
var _skip: Button
var _t: float = 0.0
var _font_px: int = 0
var _layout_key: String = ""


func _ready() -> void:
	layer = 49   # sobre el mando táctil (48), bajo el menú de pausa (50)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_fx = Control.new()
	_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_arrows)
	add_child(_fx)
	_box = PanelContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_box)
	var m := MarginContainer.new()
	_box.add_child(m)
	var v := VBoxContainer.new()
	m.add_child(v)
	_count = UIKit.label("", 16, Color(STEEL.r, STEEL.g, STEEL.b, 0.8), UIKit.mono_font())
	v.add_child(_count)
	_title = UIKit.label("", 30, GOLD, UIKit.title_font())
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_title)
	_sub = UIKit.label("", 20, Color(0.86, 0.89, 0.92))
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_sub)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(row)
	_skip = _button("Saltar tutorial", false)
	_skip.pressed.connect(finish)
	row.add_child(_skip)
	_next = _button("Siguiente", true)
	_next.pressed.connect(next)
	row.add_child(_next)


func _button(text: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", UIKit.bold_font())
	var st := StyleBoxFlat.new()
	st.bg_color = GOLD if primary else Color(INK.r, INK.g, INK.b, 0.0)
	st.border_color = GOLD if primary else Color(STEEL.r, STEEL.g, STEEL.b, 0.5)
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.content_margin_left = 18
	st.content_margin_right = 18
	for s in ["normal", "hover", "pressed", "focus"]:
		var sx: StyleBoxFlat = st.duplicate()
		if s != "normal":
			sx.bg_color = GOLD.lightened(0.15) if primary else Color(STEEL.r, STEEL.g, STEEL.b, 0.15)
		b.add_theme_stylebox_override(s, sx)
	var fc: Color = INK if primary else STEEL.lightened(0.2)
	for k in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(k, fc)
	return b


# ------------------------------------------------------------------ flujo

func start() -> void:
	if active:
		return
	active = true
	step = 0
	_t = 0.0
	visible = true
	get_tree().paused = true
	_show_step()
	AudioManager.play("ui_select", Vector2.INF, -6.0, 0.0)


func next() -> void:
	if not active:
		return
	AudioManager.play("ui_select", Vector2.INF, -8.0, 0.0)
	step += 1
	if step >= STEPS.size():
		finish()
	else:
		_show_step()


## Termina (o se salta): queda guardado y el juego se reanuda.
func finish() -> void:
	if not active:
		return
	active = false
	visible = false
	GameState.settings["touch_tutorial_done"] = true
	GameState.save_settings()
	get_tree().paused = false
	closed.emit()


func targets() -> Array:
	return STEPS[step]["ids"] if active else []


## El toque cae sobre uno de los controles señalados.
func hits_target(p: Vector2) -> bool:
	for id in targets():
		var cr: Array = TouchControls.target_rect(String(id))
		if not cr.is_empty() and p.distance_to(cr[0]) <= float(cr[1]) * 1.25:
			return true
	return false


func _show_step() -> void:
	var s: Dictionary = STEPS[step]
	_count.text = "%d / %d" % [step + 1, STEPS.size()]
	_title.text = String(s["t"])
	var sub: String = String(s["s"])
	var locked: bool = true
	for id in s["ids"]:
		if TouchControls.is_available(String(id)):
			locked = false
	if locked:
		sub = (sub + " · " if sub != "" else "") + "Se desbloquea más adelante"
	_sub.text = sub
	_sub.visible = sub != ""
	_next.text = "¡A jugar!" if step == STEPS.size() - 1 else "Siguiente"
	_font_px = 0   # fuerza a recalcular tamaños
	_layout_key = ""
	_next.call_deferred("grab_focus")


func _unhandled_input(event: InputEvent) -> void:
	if not active or not (event is InputEventKey or event is InputEventJoypadButton):
		return
	if not event.is_pressed() or event.is_echo():
		return
	# Intro / Espacio / A del mando ya pulsan el botón con el foco («Siguiente»)
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		finish()
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ disposición

func _process(delta: float) -> void:
	if not active:
		return
	_t += delta
	_layout()
	_fx.queue_redraw()
	TouchControls.redraw()


func _view_size() -> Vector2:
	return get_viewport().get_visible_rect().size


## Tamaños proporcionales al píxel CSS del dispositivo: legible en un móvil
## de 5" y sin ocupar media pantalla en una tablet o un monitor.
func _apply_sizes(u: float) -> void:
	var f: int = clampi(roundi(15.0 * u), 18, 60)
	if f == _font_px:
		return
	_font_px = f
	_count.add_theme_font_size_override("font_size", roundi(f * 0.8))
	_title.add_theme_font_size_override("font_size", roundi(f * 1.45))
	_sub.add_theme_font_size_override("font_size", f)
	_sub.custom_minimum_size = Vector2(f * 14.0, 0)
	_title.custom_minimum_size = Vector2(f * 14.0, 0)
	for b in [_next, _skip]:
		b.add_theme_font_size_override("font_size", f)
		b.custom_minimum_size = Vector2(0, f * 2.4)   # dianas táctiles cómodas
	var st: StyleBoxFlat = UIKit.panel_style(Color(GOLD.r, GOLD.g, GOLD.b, 0.7), 0.94)
	st.set_corner_radius_all(roundi(f * 0.6))
	_box.add_theme_stylebox_override("panel", st)
	var m: MarginContainer = _box.get_child(0)
	for k in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		m.add_theme_constant_override(k, roundi(f * 0.9))
	(m.get_child(0) as VBoxContainer).add_theme_constant_override("separation", roundi(f * 0.45))
	(_next.get_parent() as HBoxContainer).add_theme_constant_override("separation", roundi(f * 0.7))
	_box.reset_size()


## La etiqueta se busca en una rejilla de posiciones: nunca tapa un control
## señalado, deja sitio para una flecha larga si cabe, evita tapar los demás
## controles y, entre las válidas, queda lo más cerca posible del grupo
## señalado. Siempre dentro de la pantalla. Se recalcula solo al cambiar de
## paso o de tamaño de pantalla, así que no «salta».
func _layout() -> void:
	var u: float = TouchControls.unit()
	_apply_sizes(u)
	var vs: Vector2 = _view_size()
	var bs: Vector2 = _box.get_combined_minimum_size()
	_box.size = bs
	var key: String = "%d|%s|%s" % [step, str(vs), str(bs)]
	if key == _layout_key:
		return
	_layout_key = key
	var anchor: Vector2 = _anchor()
	var margin: float = 16.0 * u
	var lo := Vector2(margin, margin)
	var hi := Vector2(maxf(margin, vs.x - bs.x - margin), maxf(margin, vs.y - bs.y - margin))
	var best: Vector2 = lo
	var best_score: float = INF
	const NX := 24
	const NY := 16
	for ix in NX + 1:
		for iy in NY + 1:
			var pos := Vector2(lerpf(lo.x, hi.x, float(ix) / NX), lerpf(lo.y, hi.y, float(iy) / NY))
			var r := Rect2(pos, bs)
			if _box_covers_targets(r, u, 18.0):
				continue
			var score: float = r.get_center().distance_to(anchor)
			if _box_covers_targets(r, u, 95.0):
				score += 900.0 * u   # flecha demasiado corta
			score += 600.0 * u * _others_covered(r, u)
			if score < best_score:
				best_score = score
				best = pos
	_box.position = best


## Controles no señalados (y la palanca) que quedarían bajo la etiqueta.
func _others_covered(r: Rect2, u: float) -> int:
	var n: int = 0
	var tg: Array = targets()
	for b in TouchControls.BUTTONS:
		var id: String = String(b["id"])
		if tg.has(id):
			continue
		var cr: Array = TouchControls.target_rect(id)
		if not cr.is_empty() and _hits(r, cr[0], float(cr[1]) + 6.0 * u):
			n += 1
	if not tg.has("stick"):
		var sr: Array = TouchControls.target_rect("stick")
		if _hits(r, sr[0], float(sr[1]) + 6.0 * u):
			n += 1
	return n


func _hits(r: Rect2, c: Vector2, rad: float) -> bool:
	var closest := Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y))
	return closest.distance_to(c) < rad


func _anchor() -> Vector2:
	var sum := Vector2.ZERO
	var n: int = 0
	for id in targets():
		var cr: Array = TouchControls.target_rect(String(id))
		if not cr.is_empty():
			sum += cr[0]
			n += 1
	return sum / float(n) if n > 0 else _view_size() * 0.5


## La etiqueta queda a menos de room px CSS del anillo de algún control señalado.
func _box_covers_targets(r: Rect2, u: float, room: float = 18.0) -> bool:
	for id in targets():
		var cr: Array = TouchControls.target_rect(String(id))
		if cr.is_empty():
			continue
		var c: Vector2 = cr[0]
		if _hits(r, c, float(cr[1]) * 1.3 + room * u):
			return true
	return false


# ------------------------------------------------------------------ dibujo

## Una flecha dorada por control señalado: sale del borde de la etiqueta y se
## detiene antes del anillo del botón (no lo tapa), con un vaivén suave.
func _draw_arrows() -> void:
	if not active:
		return
	var u: float = TouchControls.unit()
	var r: Rect2 = Rect2(_box.position, _box.size)
	var bc: Vector2 = r.get_center()
	var bob: float = (sin(_t * 6.0) * 0.5 + 0.5) * 10.0 * u
	var w: float = maxf(3.0, 3.5 * u)
	var head: float = 15.0 * u
	for id in targets():
		var cr: Array = TouchControls.target_rect(String(id))
		if cr.is_empty():
			continue
		var c: Vector2 = cr[0]
		var rad: float = float(cr[1])
		var d: Vector2 = c - bc
		if d.length() < 1.0:
			continue
		var dir: Vector2 = d.normalized()
		# punto del borde de la etiqueta en la dirección del control
		var half: Vector2 = r.size * 0.5
		var tb: float = minf(half.x / maxf(absf(dir.x), 0.0001), half.y / maxf(absf(dir.y), 0.0001))
		var from: Vector2 = bc + dir * (tb + 6.0 * u)
		var tip: Vector2 = c - dir * (rad * 1.3 + 8.0 * u + bob)
		if (tip - from).dot(dir) < head * 1.5:
			from = tip - dir * head * 1.5
		var base: Vector2 = tip - dir * head
		var side: Vector2 = dir.orthogonal() * head * 0.62
		# contorno oscuro para que se lea sobre cualquier fondo
		_fx.draw_line(from, base, Color(INK.r, INK.g, INK.b, 0.85), w + 4.0 * u, true)
		_fx.draw_colored_polygon(PackedVector2Array([tip + dir * 3.0 * u, base + side * 1.25 - dir * 2.0 * u, base - side * 1.25 - dir * 2.0 * u]), Color(INK.r, INK.g, INK.b, 0.85))
		_fx.draw_line(from, base, GOLD, w, true)
		_fx.draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), GOLD)
		# pulso que recorre la flecha hacia el botón
		var k: float = fmod(_t * 0.9, 1.0)
		_fx.draw_circle(from.lerp(base, k), w * 0.9, Color(1, 0.93, 0.75, 0.9 * (1.0 - k)))
