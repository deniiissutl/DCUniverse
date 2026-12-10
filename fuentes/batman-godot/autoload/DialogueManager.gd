extends Node
## DialogueManager — cola de líneas (radio, escenas) y decisiones con consecuencias.
## La interfaz (HUD) escucha las señales y dibuja subtítulos y elecciones.

signal line_started(speaker: String, text: String, color: Color, is_radio: bool)
signal line_ended
signal queue_finished
signal choice_requested(prompt: String, options: PackedStringArray)
signal choice_made(index: int)

const SPEAKERS := {
	"ALFRED": Color("#C9A24B"),
	"ENYGMA": Color("#00FF66"),
	"MERCENARIO": Color("#a9a9a9"),
	"BATMAN": Color("#8FB3C4"),
	"COBBLEPOT": Color("#DC2626"),
	"MATÓN": Color("#a9a9a9"),
	"SISTEMA": Color("#8FB3C4"),
	"BRUCE": Color("#8FB3C4"),
	"THOMAS": Color("#C9A24B"),
	"MARTHA": Color("#C9A24B"),
	"CHILL": Color("#DC2626"),
	"DUCARD": Color("#5fbf8a"),
	"DISCÍPULO": Color("#a9a9a9"),
	"ALFRED PENNYWORTH": Color("#C9A24B"),
	"BRUCE WAYNE": Color("#8FB3C4"),
	"PANDILLERO": Color("#a9a9a9"),
	"INFORMANTE": Color("#a9a9a9"),
	"CABECILLA": Color("#DC2626"),
	"VECINA": Color("#d8d8d8"),
	"GCPD": Color("#5b8fd6"),
	"ESCOLTA": Color("#a9a9a9"),
	"GORDON": Color("#C9A24B"),
}
const RADIO_SPEAKERS := ["ALFRED", "SISTEMA", "GCPD", "ENYGMA"]

var _queue: Array = []
var _time_left: float = 0.0
var _active: bool = false
var _waiting_choice: bool = false


func say(speaker: String, text: String, duration: float = -1.0) -> void:
	var d: float = duration
	if d <= 0.0:
		d = clampf(1.4 + text.length() * 0.052, 2.2, 8.0)
	_queue.append([speaker, text, d])
	if not _active:
		_next()


func say_lines(lines: Array) -> void:
	for l in lines:
		say(String(l[0]), String(l[1]))


func clear() -> void:
	_queue.clear()
	_active = false
	_time_left = 0.0
	line_ended.emit()


func is_busy() -> bool:
	return _active or _waiting_choice


func skip_line() -> void:
	if _active:
		_time_left = 0.0


func ask(prompt: String, options: PackedStringArray) -> void:
	_waiting_choice = true
	choice_requested.emit(prompt, options)


func choose(index: int) -> void:
	if not _waiting_choice:
		return
	_waiting_choice = false
	choice_made.emit(index)


func _process(delta: float) -> void:
	if not _active:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_next()


func _next() -> void:
	if _queue.is_empty():
		if _active:
			_active = false
			line_ended.emit()
			queue_finished.emit()
		return
	var l: Array = _queue.pop_front()
	_active = true
	_time_left = float(l[2])
	var speaker: String = l[0]
	var col: Color = SPEAKERS.get(speaker, Color("#d8d8d8"))
	line_started.emit(speaker, String(l[1]), col, speaker in RADIO_SPEAKERS)
	if speaker in RADIO_SPEAKERS:
		AudioManager.play("detect", Vector2.INF, -18.0, 0.0)
