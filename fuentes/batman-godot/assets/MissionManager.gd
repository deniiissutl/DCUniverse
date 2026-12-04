extends Node
## MissionManager — objetivos activos, contadores y registro de misiones.

signal objective_updated(title: String, detail: String)
signal mission_completed(summary: String)
signal log_changed

var current_title: String = ""
var current_detail: String = ""
var optional_detail: String = ""
var log_entries: Array = []   # [{title, detail, done}]

var _tracked: Array = []
var _tracked_label: String = ""
var _on_tracked_done: Callable


func set_objective(title: String, detail: String, optional: String = "") -> void:
	if current_title != "" and current_title != title:
		_mark_done(current_title)
	current_title = title
	current_detail = detail
	optional_detail = optional
	var found: bool = false
	for e in log_entries:
		if e["title"] == title:
			e["detail"] = detail
			found = true
	if not found:
		log_entries.append({"title": title, "detail": detail, "done": false})
	objective_updated.emit(title, detail)
	log_changed.emit()


func update_detail(detail: String) -> void:
	current_detail = detail
	for e in log_entries:
		if e["title"] == current_title:
			e["detail"] = detail
	objective_updated.emit(current_title, detail)


func _mark_done(title: String) -> void:
	for e in log_entries:
		if e["title"] == title:
			e["done"] = true


func complete_current() -> void:
	_mark_done(current_title)
	log_changed.emit()


## Vigila un grupo de enemigos y actualiza el contador del objetivo.
func track_enemies(enemies: Array, label: String, on_done: Callable) -> void:
	_tracked = enemies.duplicate()
	_tracked_label = label
	_on_tracked_done = on_done
	for e in _tracked:
		if not e.enemy_neutralized.is_connected(_on_enemy_neutralized):
			e.enemy_neutralized.connect(_on_enemy_neutralized)
	_refresh_tracked()


func _on_enemy_neutralized(_silent: bool) -> void:
	_refresh_tracked()


func _refresh_tracked() -> void:
	if _tracked.is_empty():
		return
	var down: int = 0
	for e in _tracked:
		if not is_instance_valid(e) or e.is_down():
			down += 1
	update_detail("%s (%d/%d)" % [_tracked_label, down, _tracked.size()])
	if down >= _tracked.size():
		_tracked = []
		if _on_tracked_done.is_valid():
			var cb: Callable = _on_tracked_done
			_on_tracked_done = Callable()
			cb.call()


func finish(summary: String) -> void:
	complete_current()
	mission_completed.emit(summary)


func reset() -> void:
	current_title = ""
	current_detail = ""
	optional_detail = ""
	log_entries = []
	_tracked = []
