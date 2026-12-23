class_name LinternaRig
extends VecinoRig
## Linterna anónimo de Oa, por piezas PNG (`herramientas/cuerpo_piezas.py`). Nueve especies
## (`ESPECIES`), cada una con su silueta, su uniforme y su manera de estar de pie. Se elige con
## `especie`; `uniforme` cambia solo el traje. El esqueleto y las poses son los de siempre.

const CARPETA_CUERPO := PiezasCuerpo.CARPETA
## especie → [talla, grosor de los miembros, ancho del torso, uniforme, postura, piel, rasgo]
const ESPECIES := {
	"escamado": [1.0, 1.0, 1.0, "chaleco", "jarra", Color("#d07a3a"), Color("#9c3a2e")],
	"pez": [0.97, 0.98, 1.0, "clasico", "suelto", Color("#7fb6a0"), Color("#d98f6a")],
	"velada": [0.99, 0.86, 1.0, "entallado", "jarra", Color("#8fa0d8"), Color("#5a62b0")],
	"roca": [1.1, 1.28, 1.06, "coraza", "suelto", Color("#b9ab84"), Color("#6fb8a8")],
	"anciano": [0.96, 0.9, 1.0, "tunica", "espalda", Color("#c8a0b0"), Color("#c8a0b0")],
	"insecto": [1.06, 0.76, 0.86, "clasico", "manos", Color("#9a8fc8"), Color("#6a5c9e")],
	"felino": [1.0, 0.98, 1.0, "clasico", "suelto", Color("#d0968a"), Color("#8a4038")],
	"vegetal": [0.97, 0.84, 1.0, "entallado", "manos", Color("#8fcf9c"), Color("#3f8a4e")],
	"anfibio": [0.92, 0.98, 1.0, "chaleco", "jarra", Color("#7aa8c8"), Color("#d07a90")],
}
const SIN_MANGAS := ["chaleco", "coraza"]
const LARGO_TUNICA := 56.0

var especie: String = "escamado": set = _set_especie
var uniforme: String = "chaleco": set = _set_uniforme
var _rasgo := Color.WHITE
var _aura_piezas: Array = []      # [textura, transformación]: silueta del halo


func _init() -> void:
	super()
	look = "alien"
	suited = true
	suit_k = 1.0
	wears_ring = true
	_dir = CARPETA_CUERPO
	_anclas = PiezasCuerpo.ANCLAS
	especie = "escamado"


func _set_especie(v: String) -> void:
	especie = v if ESPECIES.has(v) else "escamado"
	var e: Array = ESPECIES[especie]
	_talla = e[0]
	skin = e[5]
	skin_dk = skin.darkened(0.45)
	hand_col = skin
	_rasgo = e[6]
	_g = ["cara_" + especie, e[0], e[1], Color.WHITE, Color.WHITE, 0.0, e[4]]
	uniforme = e[3]


func _set_uniforme(v: String) -> void:
	uniforme = v
	_g[5] = LARGO_TUNICA if v == "tunica" else 0.0


## Lo que hace con las manos de pie (`VecinoRig.POSTURA`).
var postura: String:
	get:
		return _g[6]
	set(v):
		_g[6] = v


## Las poses de guardia bajan el cuerpo más de lo que doblan las rodillas: se sube lo que se hunden los pies.
func _compute_joints() -> void:
	super._compute_joints()
	var hunde: float = maxf((J["l_foot"] as Vector2).y, (J["r_foot"] as Vector2).y)
	if hunde > 0.0:
		body_xf = body_xf * Transform2D(0.0, Vector2(0.0, -hunde))


func _update_extra(delta: float) -> void:
	super._update_extra(delta)
	outline.a = 0.0


## Halo del anillo con la silueta de estas piezas; en el perfil bajo queda solo el brillo de detrás.
func _update_halo() -> void:
	if Game.perf() >= 2 or not is_inside_tree():
		if _halo != null:
			_halo.visible = false
		return
	if _halo == null:
		_halo = HaloPiezas.new()
		_halo.rig = self
		_halo.show_behind_parent = true
		_halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/halo_piezas.gdshader")
		_halo.material = mat
		add_child(_halo)
	_halo_a = (0.1 + 0.04 * sin(_t * 5.0) + ring_glow * 0.45) * aura
	_halo.visible = true
	_halo.queue_redraw()


func dibujar_halo(ci: CanvasItem) -> void:
	var m := Color(0.3, 1.0, 0.5, _halo_a)
	var g: float = HALO_MARGEN
	for e: Array in _aura_piezas:
		var t: Texture2D = e[0]
		var r := Rect2(-g, -g, t.get_width() + g * 2.0, t.get_height() + g * 2.0)
		ci.draw_set_transform_matrix(e[1])
		ci.draw_texture_rect_region(t, r, r, m)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_body() -> void:
	super._draw_body()
	if not outline_pass:
		_aura_piezas = _puestas.duplicate()


func _cabeza(h: Vector2, b: Vector2) -> void:
	if _anclas.has("rasgo_" + especie):
		_pon("rasgo_" + especie, h, b, 1.0, _tinte(_rasgo))
	_pon("cara_" + especie, h, b, 1.0, _tinte(skin, PIEL_K))
	if especie != "pez" and _anclas.has("capa_" + especie):
		_pon("capa_" + especie, h, b)


func _busto(ch: Vector2, pel: Vector2) -> void:
	_pon("torso_" + uniforme, ch, pel, 1.0, Color.WHITE, ESPECIES[especie][2])
	# por encima del cuello del traje: la barba y la escafandra
	var h: Vector2 = J["head"]
	var b: Vector2 = h - (J["head_up"] as Vector2) * head_r
	if especie == "anciano":
		_pon("barba_anciano", h, b, 1.0, _tinte(skin, PIEL_K))
	elif especie == "pez":
		_pon("capa_pez", h, b)


## Lo que lleva en la mano: el cristal de memoria flota sobre la palma.
func _sujeta(_ch: Vector2, mano: Vector2) -> void:
	if postura == "cristal" and _de_pie > 0.5:
		var c: Vector2 = mano + Vector2(3.0, -17.0 + sin(_t * 2.0) * 1.5)
		_pon("cristal", c, c + Vector2(0.0, 7.0))


func _brazo(s: Vector2, e: Vector2, m: Vector2, luz: float, w: float) -> void:
	_pon("tapa", e, e + Vector2(0.0, 6.6), luz, Color.WHITE, w)
	var lado: String = "" if luz > 0.9 else "_l"
	if uniforme in SIN_MANGAS:
		var piel: Color = _tinte(skin, PIEL_K)
		_pon("upper_arm_piel", s, e, luz, piel, w)
		_pon("forearm_piel", e, m, luz, piel, w)
		_pon("guante" + lado, e, m, luz, Color.WHITE, w)
		_pon("hombrera", s, e, luz, Color.WHITE, w)
		return
	_pon("upper_arm", s, e, luz, Color.WHITE, w)
	_pon("forearm" + lado, e, m, luz, Color.WHITE, w)


## Pantalón y botas ya llevan su color.
func _tinta_pierna() -> Color:
	return Color.WHITE


func _tex_falda() -> Texture2D:
	return RigBase.sprite(CARPETA_CUERPO + "falda_tunica.png")
