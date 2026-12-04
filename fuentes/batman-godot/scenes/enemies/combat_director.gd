class_name CombatDirector
extends Node
## Coordina los combates en grupo: como mucho dos atacantes a la vez; el resto
## rodea al jugador manteniendo huecos a ambos lados.

const MAX_ATTACKERS := 2

var combatants: Array = []
var attackers: Array = []


func _clean() -> void:
	combatants = combatants.filter(func(e): return is_instance_valid(e) and e.is_in_combat())
	attackers = attackers.filter(func(e): return is_instance_valid(e) and e.is_in_combat())


func register(e: Node) -> void:
	if not e in combatants:
		combatants.append(e)


func unregister(e: Node) -> void:
	combatants.erase(e)
	attackers.erase(e)


func request_token(e: Node) -> bool:
	_clean()
	if e in attackers:
		return true
	var limit: int = MAX_ATTACKERS
	if GameState.fear_level > 70.0:
		limit = 1
	if attackers.size() < limit:
		attackers.append(e)
		return true
	return false


func release(e: Node) -> void:
	attackers.erase(e)


func slot_offset(e: Node2D, player_x: float) -> float:
	_clean()
	var side: float = signf(e.global_position.x - player_x)
	if side == 0.0:
		side = 1.0
	var idx: int = 0
	for o in combatants:
		var on: Node2D = o
		if on == e or on in attackers:
			continue
		if signf(on.global_position.x - player_x) == side and absf(on.global_position.x - player_x) < absf(e.global_position.x - player_x):
			idx += 1
	return side * (215.0 + 85.0 * idx)


func in_combat() -> bool:
	_clean()
	return not combatants.is_empty()


func clear() -> void:
	combatants.clear()
	attackers.clear()
