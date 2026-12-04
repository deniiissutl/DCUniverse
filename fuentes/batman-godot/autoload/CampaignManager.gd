extends Node
## CampaignManager — estructura oficial de la campaña de BATMAN: GOTHAM 2012
## (8 capítulos de la biblia DCU NV), progreso guardado, selector de capítulos
## y transiciones a negro entre escenas jugables.

signal chapter_started(number: int)
signal chapter_completed(number: int)

const SAVE_PATH := "user://campana.json"
const TITLE_SCENE := "res://scenes/ui/Title.tscn"
const EAST_END_SCENE := "res://scenes/levels/EastEnd_Demo.tscn"

## Los 8 capítulos de la biblia. "parts": escenas jugables en orden
## ([título de la parte, ruta]); vacío = capítulo aún en desarrollo.
const CHAPTERS := [
	{"n": 1, "title": "El origen del trauma y la montaña", "era": "1990 · Flashback previo a 2012",
		"desc": "El asesinato de Thomas y Martha Wayne a manos de Joe Chill y el entrenamiento con Henri Ducard / Ra's al Ghul en el Himalaya.",
		"parts": [["Callejón del Crimen · 1990", "res://scenes/chapters/Chapter1_CrimeAlley.tscn"],
			["Santuario del Himalaya · Flashback", "res://scenes/chapters/Chapter1_RasTraining.tscn"]]},
	{"n": 2, "title": "El regreso a Gotham", "era": "2012",
		"desc": "Bruce Wayne vuelve como heredero corporativo calculador. Primera patrulla sin traje y una bala del .38 en el hombro.",
		"parts": [["Mansión Wayne · El regreso del heredero", "res://scenes/chapters/Chapter2_WayneManor.tscn"],
			["East End · Primera patrulla sin traje", "res://scenes/chapters/Chapter2_FirstPatrol.tscn"],
			["Retirada herido · La Batcueva", "res://scenes/chapters/Chapter2_BatcaveWounded.tscn"]]},
	{"n": 3, "title": "Forjando la leyenda en Torre Wayne", "era": "2012",
		"desc": "Contabilidad fantasma con Lucius Fox, el traje de Kevlar y fibra de carbono y la prueba del Batmóvil de grado militar.",
		"parts": [["Torre Wayne · Lucius Fox y la contabilidad fantasma", "res://scenes/chapters/Chapter3_WayneTower.tscn"],
			["Ciencias Aplicadas · El traje y el campo de pruebas", "res://scenes/chapters/Chapter3_AppliedSciences.tscn"],
			["Túneles de Gotham · Prueba del Batmóvil", "res://scenes/chapters/Chapter3_BatmobileTest.tscn"]]},
	{"n": 4, "title": "Los muelles de Cobblepot y la alianza con Jim Gordon", "era": "2012",
		"desc": "Infiltración en el Almacén 14 contra el tráfico de armas de Oswald Cobblepot. Una azotea frente al GCPD.", "parts": []},
	{"n": 5, "title": "El hackeo de Enygma y el Museo de Gotham", "era": "2012",
		"desc": "Edward Nygma secuestra las pantallas de Gotham. Acertijos, trampas y bombas en el museo.", "parts": []},
	{"n": 6, "title": "El gran giro bajo la comisaría", "era": "2012",
		"desc": "Triangulación satelital de WayneTech y la guarida secreta bajo el GCPD.", "parts": []},
	{"n": 7, "title": "El clímax en Ace Chemicals", "era": "2012",
		"desc": "Deducción forense, infiltración industrial y jaque mate al narcisista.", "parts": []},
	{"n": 8, "title": "Epílogo en la Batcueva", "era": "Finales de 2012",
		"desc": "El ego de Nygma como candado de la identidad de Bruce Wayne.", "parts": []},
]

## Misiones jugables fuera del orden de capítulos.
const MISSIONS := {
	"east_end": {"title": "Misión East End · Cargamentos de Cobblepot", "era": "2012 · Primera noche con el traje",
		"desc": "Batman sigue la pista de las armas de Oswald Cobblepot por la calle Grant, con Alfred Pennyworth en la radio.",
		"scene": EAST_END_SCENE},
}

var current_chapter: int = 0
var current_part: int = 0
var completed: Array = []
## Aviso para la pantalla de título (p. ej. capítulo siguiente en desarrollo).
var title_notice: String = ""

var _fade_layer: CanvasLayer
var _fade: ColorRect
var _busy: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 60
	add_child(_fade_layer)
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade)
	_load()


# ------------------------------------------------------------------ consultas

func chapter(n: int) -> Dictionary:
	for c in CHAPTERS:
		if int(c["n"]) == n:
			return c
	return {}


func is_playable(n: int) -> bool:
	return not (chapter(n).get("parts", []) as Array).is_empty()


func is_completed(n: int) -> bool:
	return n in completed


func has_save() -> bool:
	return current_chapter > 0 or FileAccess.file_exists(SAVE_PATH)


func chapter_label(n: int) -> String:
	return "CAPÍTULO %d · %s" % [n, String(chapter(n).get("title", "")).to_upper()]


# ------------------------------------------------------------------ flujo

## «Nueva partida»: empieza la campaña desde el Capítulo 1.
func new_campaign() -> void:
	completed.clear()
	GameState.new_game()
	start_chapter(1)


## carry = true conserva inteligencia, miedo y decisiones (paso natural de capítulo).
func start_chapter(n: int, part: int = 0, carry: bool = false) -> void:
	if not is_playable(n):
		return
	var parts: Array = chapter(n)["parts"]
	current_chapter = n
	current_part = clampi(part, 0, parts.size() - 1)
	if carry:
		var fear: float = GameState.fear_level
		var intel: int = GameState.intelligence
		var flags: Dictionary = GameState.flags.duplicate(true)
		GameState.new_game()
		GameState.fear_level = fear
		GameState.intelligence = intel
		GameState.flags = flags
	else:
		GameState.new_game()
	_save()
	chapter_started.emit(n)
	goto(String(parts[current_part][1]))


func start_mission(id: String) -> void:
	var m: Dictionary = MISSIONS.get(id, {})
	if m.is_empty():
		return
	GameState.new_game()
	goto(String(m["scene"]))


## Continúa la campaña donde se dejó.
func continue_campaign() -> void:
	if current_chapter > 0 and is_playable(current_chapter):
		var parts: Array = chapter(current_chapter)["parts"]
		GameState.new_game()
		_restore_stats()
		goto(String(parts[clampi(current_part, 0, parts.size() - 1)][1]))
	else:
		goto(TITLE_SCENE)


## Pasa a la siguiente parte del capítulo o, si no quedan, lo completa.
func advance() -> void:
	var parts: Array = chapter(current_chapter).get("parts", [])
	if current_part + 1 < parts.size():
		current_part += 1
		_save()
		goto(String(parts[current_part][1]))
	else:
		complete_chapter(current_chapter)


func complete_chapter(n: int) -> void:
	if not n in completed:
		completed.append(n)
	chapter_completed.emit(n)
	var next: int = n + 1
	if next <= CHAPTERS.size() and is_playable(next):
		start_chapter(next, 0, true)
		return
	current_chapter = next if next <= CHAPTERS.size() else n
	current_part = 0
	_save()
	if next <= CHAPTERS.size():
		title_notice = "Capítulo %d completado. Desbloqueado: %s (en desarrollo)." % [n, chapter_label(next)]
	goto(TITLE_SCENE)


## Ruta del Hub DC Universe relativa a la exportación web (juegos/batman/index.html).
const HUB_URL := "../../index.html"


## El botón «Volver al Hub DC Universe» solo funciona dentro del navegador.
func can_return_to_hub() -> bool:
	return OS.has_feature("web")


func return_to_hub() -> void:
	if not can_return_to_hub():
		return
	GameState.in_level = false
	get_tree().paused = false
	JavaScriptBridge.eval("window.location.href = '%s'" % HUB_URL)


## Enlace directo en la versión web: index.html?capitulo=2&parte=2 abre esa
## parte (1 = primera). Solo se usa una vez, al llegar a la pantalla de título.
var _deep_link_done: bool = false


func try_deep_link() -> bool:
	if _deep_link_done or not OS.has_feature("web"):
		return false
	_deep_link_done = true
	var q: Variant = JavaScriptBridge.eval("(function(){var u=new URLSearchParams(window.location.search);return (u.get('capitulo')||'')+'|'+(u.get('parte')||'1');})()", true)
	if typeof(q) != TYPE_STRING or String(q).begins_with("|"):
		return false
	var bits: PackedStringArray = String(q).split("|")
	var n: int = int(bits[0])
	if not is_playable(n):
		return false
	start_chapter(n, maxi(0, int(bits[1]) - 1))
	return true


## Cubre la pantalla de negro al instante (antes de cambiar de escena desde una cinemática).
func cover() -> void:
	_fade.color.a = 1.0


func goto(path: String) -> void:
	if _busy:
		return
	_busy = true
	get_tree().paused = false
	Engine.time_scale = 1.0
	if _fade.color.a < 0.99:
		var t := create_tween()
		t.tween_property(_fade, "color:a", 1.0, 0.6)
		await t.finished
	DialogueManager.clear()
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var t2 := create_tween()
	t2.tween_property(_fade, "color:a", 0.0, 0.8)
	_busy = false


# ------------------------------------------------------------------ guardado

func _save() -> void:
	var data := {
		"version": 1,
		"chapter": current_chapter,
		"part": current_part,
		"completed": completed,
		"fear": GameState.fear_level,
		"intelligence": GameState.intelligence,
		"flags": GameState.flags,
	}
	_saved = data.duplicate(true)
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	current_chapter = int(d.get("chapter", 0))
	current_part = int(d.get("part", 0))
	completed = []
	for c in d.get("completed", []):
		completed.append(int(c))
	_saved = d


var _saved: Dictionary = {}


## Recupera inteligencia, miedo y decisiones guardadas al continuar la campaña.
func _restore_stats() -> void:
	if _saved.is_empty():
		return
	GameState.fear_level = float(_saved.get("fear", 0.0))
	GameState.intelligence = int(_saved.get("intelligence", 10))
	var fl: Variant = _saved.get("flags", {})
	if typeof(fl) == TYPE_DICTIONARY:
		GameState.flags = (fl as Dictionary).duplicate(true)
