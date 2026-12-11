class_name CreditsRoll
extends Control
## Créditos finales de BATMAN: BEGINS (Capítulo 8B). Texto que sube sobre
## negro con el emblema dorado; se saltan manteniendo Interactuar, Esc o clic.

signal finished

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const SPEED := 74.0
const SKIP_HOLD := 0.7

## [tipo, texto]: "logo", "title", "role", "name", "text", "gap"
const LINES := [
	["logo", ""],
	["title", "BATMAN: BEGINS"],
	["role", "DCU NV · FASE 1"],
	["gap", ""],
	["role", "UNA HISTORIA DE"],
	["name", "deniiissutl"],
	["gap", ""],
	["role", "IDEA, GUION Y DIRECCIÓN"],
	["name", "deniiissutl"],
	["gap", ""],
	["role", "PROGRAMACIÓN, ARTE Y DESARROLLO"],
	["name", "Claude (Anthropic)"],
	["text", "codo con codo con deniiissutl"],
	["gap", ""],
	["role", "AYUDA CON LOS GUIONES Y EL TRASFONDO DE DC"],
	["name", "Gemini (Google)"],
	["text", "escritura de guiones e inspiración para la historia"],
	["gap", ""],
	["role", "MOTOR"],
	["name", "Godot Engine 4"],
	["gap", ""],
	["role", "INSPIRADO EN"],
	["name", "Batman Begins"],
	["text", "Christopher Nolan, 2005"],
	["name", "The Batman"],
	["text", "Matt Reeves, 2022"],
	["gap", ""],
	["role", "REPARTO"],
	["text", "Bruce Wayne / Batman · Alfred Pennyworth · Jim Gordon"],
	["text", "Lucius Fox · Oswald Cobblepot · Edward Nygma"],
	["text", "Thomas Wayne · Martha Wayne · Joe Chill · Henri Ducard"],
	["gap", ""],
	["role", "AVISO"],
	["text", "Batman y todos los personajes, nombres y lugares relacionados"],
	["text", "son propiedad de DC Comics y Warner Bros. Discovery."],
	["text", "No nos pertenecen. Este es un proyecto sin ánimo de lucro:"],
	["text", "la historia de un fan de DC que quería contar la suya."],
	["text", "Juego fan no oficial: no está afiliado a DC, a Warner Bros."],
	["text", "ni a la película «Batman Begins» de Christopher Nolan."],
	["gap", ""],
	["gap", ""],
	["title", "Gracias por jugar."],
]

var _y: float = 0.0
var _hold: float = 0.0
var _done: bool = false
var _t: float = 0.0
var _total_h: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_total_h = 0.0
	for l in LINES:
		_total_h += _line_h(String(l[0]))
	_y = get_viewport_rect().size.y + 40.0


func _line_h(kind: String) -> float:
	match kind:
		"logo":
			return 150.0
		"title":
			return 76.0
		"role":
			return 34.0
		"name":
			return 50.0
		"gap":
			return 56.0
	return 32.0


func skip() -> void:
	if _done:
		return
	_done = true
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.5)
	await t.finished
	finished.emit()


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_y -= SPEED * delta
	var pressing: bool = Input.is_action_pressed("interact") or Input.is_action_pressed("ui_cancel") or \
		Input.is_action_pressed("pause") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_hold = _hold + delta if pressing else 0.0
	if _hold >= SKIP_HOLD or _y + _total_h < get_viewport_rect().size.y * 0.42:
		skip()
	queue_redraw()


func _draw() -> void:
	var vs: Vector2 = get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vs), Color("#020305"))
	var cx: float = vs.x * 0.5
	var y: float = _y
	for l in LINES:
		var kind: String = String(l[0])
		var text: String = String(l[1])
		var h: float = _line_h(kind)
		if y > -160.0 and y < vs.y + 60.0:
			match kind:
				"logo":
					var tex: Texture2D = load("res://assets/batman_logo.png")
					if tex != null:
						var sz := Vector2(240, 125)
						draw_texture_rect_region(tex, Rect2(Vector2(cx - sz.x * 0.5, y), sz), Rect2(64, 22, 896, 468), GOLD)
					else:
						_bat(Vector2(cx, y + 60.0))
				"title":
					_centered(text, y + 52.0, 52, GOLD, UIKit.title_font())
				"role":
					_centered(text, y + 22.0, 16, STEEL, UIKit.mono_font())
				"name":
					_centered(text, y + 36.0, 32, Color(0.92, 0.93, 0.95), UIKit.title_font())
				"text":
					_centered(text, y + 22.0, 20, Color(0.72, 0.76, 0.8), null)
		y += h
	# indicación de salto (discreta)
	var k: float = clampf(_hold / SKIP_HOLD, 0.0, 1.0)
	draw_string(UIKit.mono_font(), Vector2(vs.x - 260, vs.y - 40), "MANTÉN %s · SALTAR" % InputSetup.label_for("interact"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(STEEL.r, STEEL.g, STEEL.b, 0.4 + 0.5 * k))
	if k > 0.0:
		draw_rect(Rect2(vs.x - 260, vs.y - 30, 200.0 * k, 3), GOLD)


func _centered(text: String, baseline: float, size: int, col: Color, font: Font) -> void:
	var f: Font = font if font != null else get_theme_default_font()
	var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(f, Vector2(get_viewport_rect().size.x * 0.5 - w * 0.5, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _bat(c: Vector2) -> void:
	var pts := PackedVector2Array([Vector2(0, -20), Vector2(10, -30), Vector2(12, -14), Vector2(44, -24), Vector2(88, -6), Vector2(68, 10),
		Vector2(52, 6), Vector2(38, 20), Vector2(20, 10), Vector2(0, 32), Vector2(-20, 10), Vector2(-38, 20), Vector2(-52, 6), Vector2(-68, 10),
		Vector2(-88, -6), Vector2(-44, -24), Vector2(-12, -14), Vector2(-10, -30)])
	for i in pts.size():
		pts[i] = c + pts[i] * 1.2
	draw_colored_polygon(pts, GOLD)
