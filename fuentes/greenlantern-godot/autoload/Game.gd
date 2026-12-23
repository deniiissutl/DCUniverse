extends Node
## Estado global de GREEN LANTERN (2012): ajustes, progreso, guardado local
## (user://), dificultad, perfil de rendimiento y cambio de escena con fundido.

const SAVE_PATH := "user://greenlantern.cfg"

const DIFFICULTIES := ["Recluta", "Linterna Verde", "Veterano", "Guardián del Universo", "Voluntad absoluta"]
## Parámetros de IA por dificultad: subir la dificultad mejora la IA, la
## agresividad y la coordinación; la vida de los enemigos apenas cambia.
const AI := {
	"attackers": [1, 2, 2, 3, 4],          # atacantes simultáneos (fichas de ataque)
	"reaction": [0.95, 0.7, 0.5, 0.36, 0.26],  # retardo antes de reaccionar (s)
	"aim": [0.0, 0.35, 0.6, 0.85, 1.0],     # anticipación del disparo (0 = apunta donde estabas)
	"flank": [0.0, 0.3, 0.6, 0.85, 1.0],    # tendencia a rodear y cubrir flancos
	"cooldown": [2.6, 2.0, 1.6, 1.25, 1.0],  # pausa entre ataques del mismo enemigo
	"damage": [0.6, 0.85, 1.0, 1.1, 1.2],   # daño que recibe Hal
	"hp": [0.9, 1.0, 1.0, 1.05, 1.1],      # vida enemiga (casi igual: no son esponjas)
	"adapt": [24.0, 20.0, 16.0, 13.0, 11.0], # cada cuánto analiza el Coloso tus construcciones
}
const PERF_NAMES := ["Alto", "Medio", "Bajo / Sin GPU"]

var settings := {
	"difficulty": 1,
	"perf": -1,               # -1 = automático
	"touch": -1,              # -1 = automático, 0 = ocultos, 1 = visibles
	"touch_opacity": 0.55,
	"touch_tutorial_done": false,
	"music": 0.7,
	"sfx": 0.9,
	"fullscreen": false,
}
var progress := {
	"proto_done": false,
	"cap1_done": false,
	"cap2_done": false,
	"cap3_done": false,
	"cap4_done": false,
	"cap5_done": false,
	"cap6_done": false,
	"cap7_done": false,
	"cap8_done": false,
	"cap5_side": [],          # historias opcionales completadas en el Capítulo 5
	"expedientes": [],        # expedientes recogidos en Oa (ver scripts/expedientes.gd)
	"best": {},               # misión -> {"rank": "A", "score": 12345}
	"seen_files": [],
}
## Misión que abre la escena de juego: "sim" (prueba técnica completa),
## "vuelo" (desafío del circuito de vuelo) o "coloso" (desafío del jefe).
var mission: String = "sim"
var _perf_auto: int = 0
var _fade: ColorRect
var _fade_layer: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_game()
	_perf_auto = _detect_perf()
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100
	add_child(_fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.004, 0.03, 0.02, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	# iris con aro verde; el progreso sigue siendo «color:a»
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/transicion.gdshader")
	_fade.material = m
	_fade_layer.add_child(_fade)
	apply_settings()


func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.1.0"))


# ---------------------------------------------------------------- rendimiento

func _detect_perf() -> int:
	var adapter: String = RenderingServer.get_video_adapter_name().to_lower()
	var vendor: String = RenderingServer.get_video_adapter_vendor().to_lower()
	if adapter.contains("llvmpipe") or adapter.contains("swiftshader") or adapter.contains("software") or vendor.contains("mesa/x.org") or adapter.contains("basic render"):
		return 2
	if OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile"):
		return 1
	if adapter.contains("intel") and (adapter.contains("hd graphics") or adapter.contains("uhd")):
		return 1
	return 0


## 0 = Alto, 1 = Medio, 2 = Bajo / Sin GPU.
func perf() -> int:
	var p: int = int(settings["perf"])
	return _perf_auto if p < 0 else p


func perf_label() -> String:
	var p: int = int(settings["perf"])
	if p < 0:
		return "Automático (%s)" % PERF_NAMES[_perf_auto]
	return PERF_NAMES[p]


## Multiplicador de partículas y efectos según el perfil.
func fx_mul() -> float:
	return [1.0, 0.6, 0.3][perf()]


# ---------------------------------------------------------------- dificultad

func diff() -> int:
	return clampi(int(settings["difficulty"]), 0, 4)


func ai(key: String) -> float:
	return float(AI[key][diff()])


func absolute_unlocked() -> bool:
	# «Voluntad absoluta» se desbloquea al completar la campaña (Capítulo 12).
	return bool(progress.get("campaign_done", false))


# ---------------------------------------------------------------- táctil

func is_touch_device() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")


func touch_visible() -> bool:
	var t: int = int(settings["touch"])
	if t < 0:
		return is_touch_device()
	return t == 1


# ---------------------------------------------------------------- guardado

func save_game() -> void:
	var cf := ConfigFile.new()
	for k in settings.keys():
		cf.set_value("ajustes", k, settings[k])
	for k in progress.keys():
		cf.set_value("progreso", k, progress[k])
	cf.save(SAVE_PATH)


func load_game() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return
	for k in settings.keys():
		settings[k] = cf.get_value("ajustes", k, settings[k])
	for k in cf.get_section_keys("progreso") if cf.has_section("progreso") else []:
		progress[k] = cf.get_value("progreso", k)


func record_result(mission_id: String, rank: String, score: int) -> bool:
	var best: Dictionary = progress["best"]
	var prev: Dictionary = best.get(mission_id, {})
	var improved: bool = prev.is_empty() or score > int(prev.get("score", 0))
	if improved:
		best[mission_id] = {"rank": rank, "score": score}
	progress["best"] = best
	save_game()
	return improved


func apply_settings() -> void:
	# UI y Ambiente cuelgan de SFX: el control de efectos también los regula
	BusesAudio.volumen(BusesAudio.MUSICA, float(settings["music"]))
	BusesAudio.volumen(BusesAudio.SFX, float(settings["sfx"]))
	if not OS.has_feature("web"):
		var fs: bool = bool(settings["fullscreen"])
		var cur: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		if fs != cur:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fs else DisplayServer.WINDOW_MODE_MAXIMIZED)


# ---------------------------------------------------------------- escenas

func go(scene_path: String) -> void:
	get_tree().paused = false
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	toma_telon(tw)
	tw.tween_property(_fade, "color:a", 1.0, 0.35)
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file(scene_path))
	tw.tween_property(_fade, "color:a", 0.0, 0.45)


## Un cambio de fase se queda con el telón: corta el destello en marcha y, hasta que termine su
## tween, `flash_fade` no hace nada (si no, saltar una escena lo abría a medias).
var _telon_tw: Tween = null
var _destello_tw: Tween = null


func toma_telon(tw: Tween) -> void:
	if _destello_tw != null:
		_destello_tw.kill()
	_telon_tw = tw


func flash_fade(dur: float = 0.5) -> void:
	if _telon_tw != null and _telon_tw.is_valid():
		return
	var tw := create_tween()
	_destello_tw = tw
	tw.tween_property(_fade, "color:a", 1.0, dur * 0.4)
	tw.tween_property(_fade, "color:a", 0.0, dur * 0.6)
