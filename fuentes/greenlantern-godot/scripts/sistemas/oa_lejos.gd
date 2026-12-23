class_name OaLejos
extends Node2D
## Lo que hay detrás de la ciudad de Oa: arcos planetarios, agujas de kilómetros y carriles de luz
## que se pierden en la niebla. Da la escala. Va entre el cielo y las capas de torres, casi pegado
## al encuadre; se redibuja 20 veces por segundo, no en cada fotograma.

const PAR := 0.93
const S := Actor.FLOOR_Y

## [aire, silueta, luz] por hora
const HORAS := {
	"oa": [Color(0.12, 0.3, 0.3), Color(0.045, 0.12, 0.13), Color(0.5, 1.0, 0.8)],
	"dusk": [Color(0.17, 0.26, 0.4), Color(0.06, 0.1, 0.17), Color(0.62, 0.86, 1.0)],
	"night": [Color(0.07, 0.13, 0.22), Color(0.03, 0.055, 0.1), Color(0.5, 0.82, 1.0)],
}

var hora: String = "oa"
var t: float = 0.0
var _espera: float = 0.0
var _x_dib: float = INF


## Capas de torres con volumen y niebla del color de la hora.
static func vestir(capas: Array) -> Array[ShaderMaterial]:
	var ms: Array[ShaderMaterial] = []
	if Game.perf() >= 2:
		return ms
	for i in capas.size():
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/ciudad_oa.gdshader")
		m.set_shader_parameter("ruido", preload("res://assets/art/flashback/ruido.png"))
		m.set_shader_parameter("lejos", 0.62 - 0.3 * i)
		((capas[i] as Node).get_child(0) as Sprite2D).material = m
		ms.append(m)
	return ms


func poner(h: String, ms: Array[ShaderMaterial]) -> void:
	hora = h if HORAS.has(h) else "oa"
	_espera = 0.0
	for m: ShaderMaterial in ms:
		m.set_shader_parameter("aire", HORAS[hora][0])


func _process(delta: float) -> void:
	if not visible:
		return
	t += delta
	var c := get_viewport().get_camera_2d()
	if c != null:
		position = Vector2(c.get_screen_center_position().x * PAR, (c.get_screen_center_position().y - 560.0) * 0.85)
	_espera -= delta
	if _espera <= 0.0 or absf(position.x - _x_dib) > 400.0:
		_espera = 0.05
		_x_dib = position.x
		queue_redraw()


func _draw() -> void:
	var aire: Color = HORAS[hora][0]
	var sil: Color = HORAS[hora][1]
	var luz: Color = HORAS[hora][2]
	var cx: float = position.x / PAR * (1.0 - PAR)
	var x0: float = cx - 1500.0
	var x1: float = cx + 1500.0
	# resplandor de la ciudad que no se ve
	draw_primitive(PackedVector2Array([Vector2(x0, S - 760), Vector2(x1, S - 760), Vector2(x1, S + 20), Vector2(x0, S + 20)]),
		PackedColorArray([Color(aire, 0.0), Color(aire, 0.0), Color(aire, 0.85), Color(aire, 0.85)]), PackedVector2Array())
	# bajo la ciudad no hay espacio: la niebla sigue hacia abajo (se ve en los tramos de vuelo)
	draw_primitive(PackedVector2Array([Vector2(x0, S + 20), Vector2(x1, S + 20), Vector2(x1, S + 520), Vector2(x0, S + 520)]),
		PackedColorArray([Color(aire, 0.97), Color(aire, 0.97), sil, sil]), PackedVector2Array())
	draw_rect(Rect2(x0, S + 520, x1 - x0, 900), sil)
	# anillo planetario: dos arcos concéntricos con costillas
	var c := Vector2(260, S + 520)
	for a: Array in [[1500.0, 30.0, 0.55], [1424.0, 9.0, 0.35]]:
		draw_arc(c, a[0], -PI * 0.93, -PI * 0.07, 96, Color(sil.lerp(aire, 0.35), 0.9 * float(a[2]) + 0.2), a[1], true)
		draw_arc(c, float(a[0]) + float(a[1]) * 0.5, -PI * 0.93, -PI * 0.07, 96, Color(luz, 0.24 * float(a[2])), 2.0, true)
	for i in 23:
		var an: float = lerpf(-PI * 0.93, -PI * 0.07, float(i) / 22.0)
		var u: Vector2 = Vector2.from_angle(an)
		draw_line(c + u * 1424.0, c + u * 1500.0, Color(sil.lerp(aire, 0.35), 0.6), 7.0, true)
		var late: float = 0.4 + 0.6 * pow(maxf(0.0, sin(t * 0.5 - i * 0.42)), 6.0)
		RigBase.mancha(self, c + u * 1500.0, 11.0, Color(luz, 0.4 * late))
	# agujas colosales: cuerpo en degradado hacia la niebla, cornisas y una línea de luz
	for d: Array in [[-1130.0, 150.0, 640.0], [-690.0, 96.0, 480.0], [-250.0, 190.0, 760.0], [420.0, 120.0, 560.0], [900.0, 210.0, 820.0], [1330.0, 110.0, 520.0]]:
		_aguja(float(d[0]), float(d[1]), float(d[2]), sil.lerp(aire, 0.28), aire, luz)
	# carriles de luz: el tráfico del Cuerpo, siempre en el mismo sentido
	for k in 3:
		var y: float = S - 420.0 - k * 92.0
		draw_line(Vector2(x0, y), Vector2(x1, y + 30.0), Color(luz, 0.045), 2.0, true)
		for j in 7:
			var px: float = x0 + fposmod(j * 431.0 + k * 170.0 + t * (46.0 + k * 21.0), 3000.0)
			var py: float = y + 30.0 * (px - x0) / 3000.0
			draw_line(Vector2(px - 22.0, py), Vector2(px, py), Color(luz, 0.32), 2.0, true)


func _aguja(x: float, w: float, h: float, col: Color, aire: Color, luz: Color) -> void:
	var y: float = S - h
	var alto: Color = Color(col, 0.95)
	var pie: Color = Color(aire, 0.7)
	for l: float in [-1.0, 1.0]:
		var cara: Color = alto if l > 0.0 else alto.lightened(0.1)
		draw_polygon(PackedVector2Array([Vector2(x, y - w * 0.9), Vector2(x + l * w * 0.16, y), Vector2(x + l * w * 0.3, y + h * 0.35), Vector2(x + l * w * 0.5, S), Vector2(x, S)]),
			PackedColorArray([cara, cara, cara, pie, pie]))
	for k in 4:
		var yy: float = y + h * (0.12 + 0.17 * k)
		var ww: float = w * (0.2 + 0.09 * k)
		draw_line(Vector2(x - ww, yy), Vector2(x + ww, yy), Color(col.lightened(0.12), 0.7 - 0.13 * k), 5.0, true)
		draw_line(Vector2(x - ww, yy + 5.0), Vector2(x + ww, yy + 5.0), Color(luz, 0.2 - 0.04 * k), 1.5, true)
	draw_line(Vector2(x, y - w * 0.9), Vector2(x, y + h * 0.5), Color(luz, 0.2), 2.0, true)
	RigBase.mancha(self, Vector2(x, y - w * 0.9), 12.0, Color(luz, 0.35 + 0.25 * sin(t * 0.9 + x)))
