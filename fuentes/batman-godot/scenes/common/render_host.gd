class_name RenderHost
extends Node
## Anfitrión de renderizado de los niveles.
##
## El mundo del nivel (escenario, personajes, luces, niebla, lluvia y sus capas
## de cielo) se dibuja dentro de un SubViewport cuya resolución depende del
## perfil gráfico: nativa en Alto, 1280×720 en Medio y 960×540 en Aula. La
## imagen se reescala a pantalla completa con filtrado lineal, mientras que el
## HUD, el menú de pausa, los diálogos y las cinemáticas se cuelgan fuera, en el
## viewport principal, y conservan la nitidez del texto a resolución nativa.
## El cambio de perfil se aplica en caliente (también desde el menú de pausa).

const SCENE := "res://scenes/common/RenderHost.tscn"

## Ruta del nivel que se instanciará al entrar en el árbol.
static var pending_path: String = ""

var level_path: String = ""
var level: Node
var view: SubViewportContainer
var viewport: SubViewport


func _ready() -> void:
	name = "RenderHost"
	level_path = pending_path
	pending_path = ""
	GameState.ui_host = self
	var root: Window = get_tree().root
	view = SubViewportContainer.new()
	view.name = "WorldView"
	view.stretch = false
	view.mouse_filter = Control.MOUSE_FILTER_PASS
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	view.focus_mode = Control.FOCUS_NONE
	add_child(view)
	viewport = SubViewport.new()
	viewport.name = "WorldViewport"
	viewport.size_2d_override_stretch = true
	viewport.audio_listener_enable_2d = true
	viewport.handle_input_locally = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.canvas_item_default_texture_filter = root.canvas_item_default_texture_filter
	viewport.canvas_item_default_texture_repeat = root.canvas_item_default_texture_repeat
	viewport.snap_2d_transforms_to_pixel = root.snap_2d_transforms_to_pixel
	viewport.snap_2d_vertices_to_pixel = root.snap_2d_vertices_to_pixel
	viewport.msaa_2d = root.msaa_2d
	viewport.use_hdr_2d = root.use_hdr_2d
	view.add_child(viewport)
	_layout()
	root.size_changed.connect(_layout)
	GameState.graphics_changed.connect(_on_graphics)
	if level_path != "":
		var ps: PackedScene = load(level_path)
		if ps != null:
			level = ps.instantiate()
			viewport.add_child(level)


func _on_graphics(_low: bool) -> void:
	if viewport != null:
		viewport.msaa_2d = get_tree().root.msaa_2d
	_layout()


func _exit_tree() -> void:
	if GameState.ui_host == self:
		GameState.ui_host = null


## Tamaño lógico (2D) idéntico al del viewport principal y resolución física
## reducida según el perfil gráfico (altura interna 720 o 540 px).
func _layout() -> void:
	if viewport == null or not is_inside_tree():
		return
	var root: Window = get_tree().root
	var vis: Rect2 = root.get_visible_rect()
	var fs: Vector2 = root.get_final_transform().get_scale()
	var px: Vector2 = vis.size * Vector2(maxf(fs.x, 0.01), maxf(fs.y, 0.01))
	var k: float = GameState.world_render_scale(px.y)
	var sz := Vector2i(maxi(64, int(round(px.x * k))), maxi(64, int(round(px.y * k))))
	viewport.size = sz
	viewport.size_2d_override = Vector2i(int(round(vis.size.x)), int(round(vis.size.y)))
	view.position = vis.position
	view.size = Vector2(sz)
	view.scale = vis.size / Vector2(sz)


## Transformación de un punto del mundo a coordenadas de la interfaz.
func world_to_ui(p: Vector2) -> Vector2:
	return viewport.get_canvas_transform() * p
