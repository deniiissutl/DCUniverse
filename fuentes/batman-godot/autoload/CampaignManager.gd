extends Node
## CampaignManager — estructura oficial de la campaña de BATMAN: BEGINS
## (8 capítulos de la biblia DCU NV), progreso guardado, selector de capítulos
## y transiciones a negro entre escenas jugables.

signal chapter_started(number: int)
signal chapter_completed(number: int)
signal progress_changed

## Progreso persistente (en Web, user:// vive en IndexedDB; además se replica en
## localStorage por si el navegador vacía la base de datos).
const SAVE_PATH := "user://campaign_save.cfg"
const LEGACY_SAVE_PATH := "user://campana.json"
const WEB_STORAGE_KEY := "batman_gotham2012_campaign"
const TITLE_SCENE := "res://scenes/ui/Title.tscn"
const EAST_END_SCENE := "res://scenes/levels/EastEnd_Demo.tscn"
## Modo Libre (se desbloquea al completar el Capítulo 8): Batcueva y Mansión Wayne.
const FREE_ROAM_SCENE := "res://scenes/levels/FreeRoam.tscn"
## true cuando lo último que se jugó fue el Modo Libre (o se acaba de terminar
## la historia): «Continuar» vuelve a la Mansión y la Batcueva.
var in_free_roam: bool = false
## Zona de entrada del Modo Libre: "manor" (portada) o "cave" (tras los créditos).
var free_roam_start: String = "manor"
## Credits.tscn: true tras completar el Capítulo 8 (panel Modo Libre / Menú);
## false si se abren desde la portada (solo «Volver al menú»).
const CREDITS_SCENE := "res://scenes/ui/Credits.tscn"
var credits_after_story: bool = false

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
		"desc": "Infiltración depredadora en el Muelle 14, combate contra Oswald Cobblepot, la policía corrupta que lo deja libre y el pacto con Jim Gordon junto a la Bat-señal.",
		"parts": [["Muelle 14 · Infiltración en el puerto", "res://scenes/chapters/Chapter4_Docks.tscn"],
			["Muelle 14 · Enfrentamiento con Oswald Cobblepot", "res://scenes/chapters/Chapter4_Cobblepot.tscn"],
			["Comisaría central · Pacto en la azotea con Jim Gordon", "res://scenes/chapters/Chapter4_GordonRooftop.tscn"]]},
	{"n": 5, "title": "El hackeo de Enygma y el Museo de Gotham", "era": "2012",
		"desc": "Edward Nygma vulnera la red de WayneTech y deja un acertijo cifrado en la Batcueva. Acertijos, láseres y mercenarios en el Museo de Gotham, y un enfrentamiento en la Sala Central.",
		"parts": [["Batcueva · Intrusión en la red WayneTech", "res://scenes/chapters/Chapter5_Batcave.tscn"],
			["Museo de Gotham · Acertijos en las galerías", "res://scenes/chapters/Chapter5_Museum.tscn"],
			["Sala Central · Enfrentamiento con Enygma", "res://scenes/chapters/Chapter5_Rotunda.tscn"]]},
	{"n": 6, "title": "El gran giro bajo la comisaría", "era": "2012",
		"desc": "La señal maestra de Enygma lleva al subsuelo del GCPD. Túneles del viejo metro, la guarida secreta de Edward Nygma y la revelación: sabe que Bruce Wayne es Batman.",
		"parts": [["Comisaría central · Acceso subterráneo", "res://scenes/chapters/Chapter6_Precinct.tscn"],
			["Guarida de Enygma · Servidores y trampas de voltaje", "res://scenes/chapters/Chapter6_Lair.tscn"],
			["Guarida de Enygma · La trampa explosiva", "res://scenes/chapters/Chapter6_Escape.tscn"]]},
	{"n": 7, "title": "El clímax en Ace Chemicals", "era": "2012",
		"desc": "Edward Nygma toma Ace Chemicals para revelar a medianoche quién es Batman. Cuatro pistas forenses bajo la lluvia, la sobrecarga de la Torre de Mezclas y el enfrentamiento final en la pasarela central.",
		"parts": [["Ace Chemicals · Perímetro industrial", "res://scenes/chapters/Chapter7_Perimeter.tscn"],
			["Ace Chemicals · La Torre de Mezclas", "res://scenes/chapters/Chapter7_Tower.tscn"],
			["Ace Chemicals · Enfrentamiento definitivo", "res://scenes/chapters/Chapter7_Showdown.tscn"]]},
	{"n": 8, "title": "Epílogo en la Batcueva", "era": "2012",
		"desc": "Batman vuelve a la Batcueva tras entregar a Edward Nygma al GCPD. El ego de Enygma como candado del secreto de Bruce Wayne, el expediente cerrado y un amanecer con Alfred en la Mansión Wayne.",
		"parts": [["Batcueva · Regreso y reflexión", "res://scenes/chapters/Chapter8_Epilogue.tscn"],
			["Mansión Wayne · Amanecer en Gotham", "res://scenes/chapters/Chapter8_Dawn.tscn"]]},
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
## Último capítulo desbloqueado en ESTE equipo (1 en un ordenador o navegador
## nuevo). Completar el capítulo n abre el n + 1; el 8 abre el Modo Libre.
var unlocked_upto: int = 1
## Solo para pruebas automáticas (pruebas/runner.gd): todo abierto. No se
## guarda nunca en disco, así que no altera el progreso del jugador.
var dev_unlock_all: bool = false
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


## Progresión bloqueada: en un equipo nuevo solo el Capítulo 1 está abierto;
## cada capítulo completado desbloquea el siguiente.
func is_unlocked(n: int) -> bool:
	return is_playable(n) and (dev_unlock_all or n <= unlocked_upto or is_completed(n))


## "completado" (rejugable), "disponible", "bloqueado" (falta superar el
## anterior) o "desarrollo" (sin escena jugable todavía).
func chapter_status(n: int) -> String:
	if not is_playable(n):
		return "desarrollo"
	if is_completed(n):
		return "completado"
	if not is_unlocked(n):
		return "bloqueado"
	return "disponible"


## Abre el capítulo siguiente al completado «n».
func _unlock_after(n: int) -> void:
	unlocked_upto = clampi(maxi(unlocked_upto, n + 1), 1, CHAPTERS.size())


## El Modo Libre se abre al terminar la historia (Capítulo 8) o con el atajo QA.
func is_free_roam_unlocked() -> bool:
	return is_completed(8) or dev_unlock_all


func start_free_roam(zone: String = "manor") -> void:
	if not is_free_roam_unlocked():
		return
	free_roam_start = zone
	in_free_roam = true
	_save()
	GameState.new_game()
	_restore_stats()
	goto(FREE_ROAM_SCENE)


func toggle_dev_unlock() -> void:
	dev_unlock_all = not dev_unlock_all
	_save()
	progress_changed.emit()


func has_save() -> bool:
	return current_chapter > 0 or not completed.is_empty()


func chapter_label(n: int) -> String:
	return "CAPÍTULO %d · %s" % [n, String(chapter(n).get("title", "")).to_upper()]


# ------------------------------------------------------------------ flujo

## «Nueva partida»: empieza la campaña desde el Capítulo 1 con estadísticas
## limpias. Los capítulos ya desbloqueados en este equipo se conservan: para
## volver a bloquearlos está «Borrar progreso local» (con confirmación).
func new_campaign() -> void:
	GameState.new_game()
	start_chapter(1)


## Borra el progreso guardado en ESTE equipo (disco local / IndexedDB y la
## copia de localStorage en la web) y vuelve a dejar solo el Capítulo 1.
func reset_progress() -> void:
	completed = []
	unlocked_upto = 1
	current_chapter = 0
	current_part = 0
	in_free_roam = false
	title_notice = ""
	_saved = {}
	GameState.new_game()
	for path in [SAVE_PATH, LEGACY_SAVE_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	GameState.delete_save()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.removeItem('%s');}catch(e){}" % WEB_STORAGE_KEY, true)
	progress_changed.emit()


## carry = true conserva inteligencia, miedo y decisiones (paso natural de capítulo).
func start_chapter(n: int, part: int = 0, carry: bool = false) -> void:
	if not is_playable(n) or not is_unlocked(n):
		return
	var parts: Array = chapter(n)["parts"]
	current_chapter = n
	current_part = clampi(part, 0, parts.size() - 1)
	in_free_roam = false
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
## Dónde retoma «Continuar»: (capítulo, parte). El capítulo en curso si es
## jugable; si no (p. ej. el siguiente aún está en desarrollo), el último
## capítulo jugable completado o empezado, desde su principio. (0, 0) = nada.
func continue_target() -> Vector2i:
	if current_chapter > 0 and is_playable(current_chapter):
		var parts: Array = chapter(current_chapter)["parts"]
		return Vector2i(current_chapter, clampi(current_part, 0, parts.size() - 1))
	var best: int = 0
	for n in completed:
		if is_playable(int(n)):
			best = maxi(best, int(n))
	if best == 0 and current_chapter > 0:
		for n in range(mini(current_chapter, CHAPTERS.size()), 0, -1):
			if is_playable(n):
				best = n
				break
	return Vector2i(best, 0)


func continue_campaign() -> void:
	if in_free_roam and is_free_roam_unlocked():
		start_free_roam()
		return
	var tg: Vector2i = continue_target()
	if tg.x > 0:
		if tg.x != current_chapter:
			start_chapter(tg.x, 0)
			return
		var parts: Array = chapter(tg.x)["parts"]
		GameState.new_game()
		_restore_stats()
		goto(String(parts[tg.y][1]))
	else:
		goto(TITLE_SCENE)


## Punto de control dentro de una parte: guarda ya el progreso y las marcas
## de GameState.flags (p. ej. la fase alcanzada contra Cobblepot).
func save_checkpoint() -> void:
	_save()


## Pasa a la siguiente parte del capítulo o, si no quedan, lo completa.
func advance() -> void:
	var parts: Array = chapter(current_chapter).get("parts", [])
	if current_part + 1 < parts.size():
		current_part += 1
		_save()
		goto(String(parts[current_part][1]))
	else:
		complete_chapter(current_chapter)


## Cierre del Capítulo 8: guarda YA en disco la campaña completada y el Modo
## Libre desbloqueado, antes de los créditos (no se pierde aunque se cierre el
## navegador a mitad de ellos).
func mark_story_complete() -> void:
	var n: int = CHAPTERS.size()
	if not n in completed:
		completed.append(n)
	_unlock_after(n)
	current_chapter = n
	current_part = 0
	in_free_roam = true
	_save()
	chapter_completed.emit(n)
	progress_changed.emit()


## Abre Credits.tscn: after_story = true tras completar la historia.
func show_credits(after_story: bool) -> void:
	credits_after_story = after_story
	goto(CREDITS_SCENE)


func complete_chapter(n: int) -> void:
	if not n in completed:
		completed.append(n)
	_unlock_after(n)
	_save()
	chapter_completed.emit(n)
	progress_changed.emit()
	var next: int = n + 1
	if next <= CHAPTERS.size() and is_playable(next):
		start_chapter(next, 0, true)
		return
	current_chapter = next if next <= CHAPTERS.size() else n
	current_part = 0
	_save()
	if next <= CHAPTERS.size():
		title_notice = "Capítulo %d completado. Próximamente: %s (en desarrollo)." % [n, chapter_label(next)]
	elif n == CHAPTERS.size():
		in_free_roam = true   # «Continuar» lleva ya a la Mansión y la Batcueva
		_save()
		title_notice = "Historia completada. Modo Libre desbloqueado: Mansión Wayne y Batcueva."
	goto(TITLE_SCENE)


## Ruta del Hub DC Universe relativa a la exportación web (juegos/batman/index.html).
const HUB_URL := "../../index.html"
## Hub publicado (cuando el juego va incrustado en otra web, p. ej. itch.io).
const HUB_URL_PUBLIC := "https://dcuniverse.esteveabietardenis.workers.dev/"


## El botón «Volver al Hub DC Universe» solo funciona dentro del navegador.
func can_return_to_hub() -> bool:
	return OS.has_feature("web")


func return_to_hub() -> void:
	if not can_return_to_hub():
		return
	GameState.in_level = false
	get_tree().paused = false
	# Dentro de un iframe (itch.io u otra web que lo incruste) la ruta relativa no
	# existe: se abre el Hub publicado en otra pestaña.
	JavaScriptBridge.eval("(function(){var inFrame=false;try{inFrame=window.top!==window.self;}catch(e){inFrame=true;}if(inFrame){window.open('%s','_blank','noopener');}else{window.location.href='%s';}})()" % [HUB_URL_PUBLIC, HUB_URL])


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
	if not is_playable(n) or not is_unlocked(n):
		return false
	start_chapter(n, maxi(0, int(bits[1]) - 1))
	return true


## Duración de los fundidos del cambio de escena (ágiles: 0,4-0,6 s).
const FADE_OUT := 0.4
const FADE_IN := 0.4


var _covered: bool = false


## Cubre la pantalla de negro al instante (antes de cambiar de escena desde una cinemática).
func cover() -> void:
	_fade.color.a = 1.0
	_covered = true


## true desde cover() hasta que la escena siguiente está cargada: la escena
## actual ya terminó y su jugador no debe volver a moverse.
func is_covered() -> bool:
	return _covered


func goto(path: String) -> void:
	if _busy:
		return
	_busy = true
	get_tree().paused = false
	GameState.reset_time()
	if _fade.color.a < 0.99:
		var t := create_tween()
		t.tween_property(_fade, "color:a", 1.0, FADE_OUT)
		await t.finished
	DialogueManager.clear()
	if path.begins_with("res://scenes/chapters/") or path.begins_with("res://scenes/levels/"):
		# los niveles se dibujan dentro del RenderHost (escala del Modo Rendimiento)
		RenderHost.pending_path = path
		get_tree().change_scene_to_file(RenderHost.SCENE)
	else:
		get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	_covered = false
	var t2 := create_tween()
	t2.tween_property(_fade, "color:a", 0.0, FADE_IN)
	_busy = false


# ------------------------------------------------------------------ guardado

func _save() -> void:
	var data := {
		"version": 3,
		"chapter": current_chapter,
		"part": current_part,
		"completed": completed,
		"unlocked": unlocked_upto,
		"fear": GameState.fear_level,
		"intelligence": GameState.intelligence,
		"flags": GameState.flags,
		"free_roam": in_free_roam,
	}
	_saved = data.duplicate(true)
	var cfg := ConfigFile.new()
	for k in data.keys():
		cfg.set_value("campana", k, data[k])
	cfg.save(SAVE_PATH)
	if OS.has_feature("web"):
		var js: String = JSON.stringify(JSON.stringify(data))
		JavaScriptBridge.eval("try{localStorage.setItem('%s', %s);}catch(e){}" % [WEB_STORAGE_KEY, js], true)


func _load() -> void:
	var d: Dictionary = {}
	if FileAccess.file_exists(SAVE_PATH):
		var cfg := ConfigFile.new()
		if cfg.load(SAVE_PATH) == OK and cfg.has_section("campana"):
			for k in cfg.get_section_keys("campana"):
				d[k] = cfg.get_value("campana", k)
	if d.is_empty() and OS.has_feature("web"):
		var raw: Variant = JavaScriptBridge.eval("(function(){try{return localStorage.getItem('%s')||'';}catch(e){return '';}})()" % WEB_STORAGE_KEY, true)
		if typeof(raw) == TYPE_STRING and String(raw) != "":
			var p: Variant = JSON.parse_string(String(raw))
			if typeof(p) == TYPE_DICTIONARY:
				d = p
	if d.is_empty() and FileAccess.file_exists(LEGACY_SAVE_PATH):
		# guardado antiguo (JSON): se migra al nuevo formato
		var f := FileAccess.open(LEGACY_SAVE_PATH, FileAccess.READ)
		if f != null:
			var p2: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(p2) == TYPE_DICTIONARY:
				d = p2
	if d.is_empty():
		return
	current_chapter = int(d.get("chapter", 0))
	current_part = int(d.get("part", 0))
	in_free_roam = bool(d.get("free_roam", false))
	completed = []
	for c in d.get("completed", []):
		completed.append(int(c))
	# progreso guardado antes del desbloqueo progresivo: los capítulos ya
	# superados (anteriores al actual) cuentan como completados
	if int(d.get("version", 1)) < 2:
		for k in range(1, current_chapter):
			if not k in completed:
				completed.append(k)
	# capítulo desbloqueado: el guardado, el siguiente al último completado y,
	# en partidas de la etapa de selección libre (v < 3), el que estaba en curso
	unlocked_upto = maxi(1, int(d.get("unlocked", 1)))
	for c in completed:
		unlocked_upto = maxi(unlocked_upto, int(c) + 1)
	if int(d.get("version", 1)) < 3:
		unlocked_upto = maxi(unlocked_upto, current_chapter)
	unlocked_upto = clampi(unlocked_upto, 1, CHAPTERS.size())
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
