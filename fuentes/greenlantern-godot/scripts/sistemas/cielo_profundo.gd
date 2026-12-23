class_name CieloProfundo
extends RefCounted
## Cielos de los capítulos 2 a 8: espacio profundo (`Cosmos`), lo que hay tras la ciudad de Oa
## (`OaLejos`) y la piedra de sus torres. `poner` recibe el mismo nombre que `ChapterBase.sky`.
## En el perfil Bajo quedan las capas de parallax de siempre, con `OaLejos` detrás.

const ESPACIO := ["space", "korugar_space", "hull"]
const TONOS := {
	"space": [Color(0.86, 0.94, 1.0), 1.0], "hull": [Color(0.86, 0.94, 1.0), 1.0], "korugar_space": [Color(1.0, 0.62, 0.66), 0.85],
	"oa": [Color(0.72, 0.95, 0.92), 0.7], "dusk": [Color(0.8, 0.86, 1.0), 0.8], "night": [Color(0.72, 0.8, 1.0), 0.6],
}

var cosmos: Cosmos = null
var lejos: OaLejos = null
var _torres: Array[ShaderMaterial] = []
var _espacio: CanvasItem = null


## `espacio`: capa de parallax a la que releva; `torres`: las dos de la ciudad de Oa.
func _init(level: Node2D, espacio: CanvasItem, torres: Array) -> void:
	_espacio = espacio
	cosmos = Cosmos.crear(level, -100)
	if cosmos != null:
		cosmos.visible = false
	lejos = OaLejos.new()
	lejos.z_index = -99
	lejos.visible = false
	level.add_child(lejos)
	_torres = OaLejos.vestir(torres)


func poner(cual: String) -> void:
	lejos.visible = OaLejos.HORAS.has(cual)
	if lejos.visible:
		lejos.poner(cual, _torres)
	if cosmos == null:
		return
	cosmos.visible = TONOS.has(cual)
	if cosmos.visible:
		_espacio.visible = false
		cosmos.tono(TONOS[cual][0], TONOS[cual][1])
