class_name Cosmos
extends ColorRect
## Cielo del espacio profundo (`cosmos.gdshader`), pegado al encuadre. Sustituye a la capa
## `espacio.png` mientras está activo; en el perfil Bajo no se crea y queda la capa de siempre.
## `k` lo funde con el cielo anterior (ascenso del Capítulo 1).

var level: Node2D = null
var k: float = 1.0
var _m: ShaderMaterial = null


static func crear(lv: Node2D, z: int) -> Cosmos:
	if Game.perf() >= 2:
		return null
	var c := Cosmos.new()
	c.level = lv
	c.z_index = z
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c._m = ShaderMaterial.new()
	c._m.shader = preload("res://shaders/cosmos.gdshader")
	c._m.set_shader_parameter("nebulosa", preload("res://assets/art/flashback/espacio.webp"))
	c._m.set_shader_parameter("ruido", preload("res://assets/art/flashback/ruido.png"))
	c.material = c._m
	c.process_priority = 5
	lv.add_child(c)
	return c


## Color general y brillo de la nebulosa (Korugar la vuelve cobriza).
func tono(t: Color, f: float = 1.0) -> void:
	_m.set_shader_parameter("tinte", t)
	_m.set_shader_parameter("fuerza", f)


func _process(_delta: float) -> void:
	if not visible or level == null:
		return
	var vr: Rect2 = level._visible_rect().grow(4.0)
	position = vr.position
	size = vr.size
	color = Color(1, 1, 1, k)
	_m.set_shader_parameter("lienzo", vr.size)
	_m.set_shader_parameter("mira", vr.get_center())
