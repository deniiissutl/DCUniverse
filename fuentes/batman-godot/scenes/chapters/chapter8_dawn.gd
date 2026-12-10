extends ChapterLevel
## CAPÍTULO 8 · ACTO 8B — AMANECER EN GOTHAM (MANSIÓN WAYNE, 06:40 HRS).
## Ha dejado de llover. Bruce Wayne sube por el reloj del estudio, cruza el
## vestíbulo (el retrato de Thomas y Martha Wayne), la biblioteca y sale a la
## terraza, donde Alfred le espera con el desayuno. Hablan del acertijo de
## Nygma y Alfred le propone el suyo: ¿qué crece cuanto más se comparte?
## Después, los créditos y el desbloqueo del Modo Libre.

const GOLD := Color("#C9A24B")
const OX := 0.0

var manor: Dictionary = {}
var alfred: StoryActor
var portrait_point: StoryPoint
var stage: int = 0    # 0 intro · 1 camino a la terraza · 2 final
var credits: CreditsRoll


func _ready() -> void:
	area_name = "MANSIÓN WAYNE · GOTHAM"
	setup_base(OX + ManorKit.LEFT, OX + ManorKit.RIGHT, Color(0.7, 0.64, 0.6))
	manor = ManorKit.build(self, OX, 0.75, false)
	build_ground(Color("#2a2320"), Color("#0b0908"), false)
	build_player("civilian", Vector2(OX + ManorKit.CLOCK_X - 160.0, 0))
	(player.rig as HumanRig).apply_look("bruce_suit")
	frame_street_camera()
	camera.limit_top = -1300
	build_ui()
	GameState.usable_gadgets = []
	alfred = actor("alfred", Vector2(OX + ManorKit.VISTA_X + 170.0, 0), -1)
	alfred.set_pose("upright")
	portrait_point = StoryPoint.new()
	portrait_point.position = Vector2(OX + ManorKit.PORTRAIT_X, 0)
	portrait_point.label = "Retrato de Thomas y Martha Wayne"
	portrait_point.reach = 150.0
	portrait_point.marker_offset = Vector2(0, -760)
	portrait_point.used.connect(_on_portrait)
	world.add_child(portrait_point)
	AudioManager.set_rain(false)
	AudioManager.set_music_state("explore")
	_play_intro()


func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	var clock: ManorKit.GrandClock = manor["clock"]
	clock.open = 1.0
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(OX + ManorKit.CLOCK_X - 200.0, -300.0), 1.1)
	C.caption("MANSIÓN WAYNE", "06:40 HRS · Ha dejado de llover")
	await C.fade_in(1.6)
	C.sfx("elevator", -10.0)
	var t := create_tween()
	t.tween_property(clock, "open", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	await C.wait(1.8)
	await C.end()
	busy = false
	stage = 1
	MissionManager.set_objective("Amanecer en Gotham", "Sal a la terraza con Alfred")
	hud.hint("%s/%s  caminar · %s  examinar" % [InputSetup.label_for("move_left"), InputSetup.label_for("move_right"), InputSetup.label_for("interact")])


func _on_portrait() -> void:
	busy = true
	var C = CinematicManager
	await C.begin(camera, player)
	await C.camera_to(Vector2(OX + ManorKit.PORTRAIT_X, -520.0), 1.3, 1.2)
	await C.line("BRUCE_MANSIÓN", "Papá decía que Gotham merecía que alguien creyera en ella. Durante doce años pensé que se equivocaba.", "serio")
	await C.line("BRUCE_MANSIÓN", "Diecinueve noches después… empiezo a entenderle.", "neutral")
	await C.end()
	busy = false


func level_process(_delta: float) -> void:
	if stage == 1 and not busy and player.global_position.x < OX + ManorKit.VISTA_X + 420.0:
		stage = 2
		_play_finale()


func _play_finale() -> void:
	var C = CinematicManager
	busy = true
	await C.begin(camera, player)
	player.facing = 1
	alfred.face(-1)
	await C.camera_to(Vector2(OX + ManorKit.VISTA_X + 160.0, -330.0), 1.0, 1.6)
	await C.line("ALFRED_TERRAZA", "Ha dejado de llover, señor. Hacía tres semanas que no veía amanecer desde esta terraza. Usted, desde luego, tampoco.", "sarcastico")
	await C.line("BRUCE_MANSIÓN", "Nygma pasó tres semanas haciéndome preguntas. Ninguna era la importante.", "neutral")
	await C.line("ALFRED_TERRAZA", "¿Y cuál era la respuesta? El acertijo de verdad, me refiero. El que le ha tenido tres semanas sin dormir.", "neutral")
	await C.line("BRUCE_MANSIÓN", "Él cree que el secreto es quién soy. Se equivoca. Lo que importa no es quién está debajo de la capucha, sino que alguien vuelva a ponérsela cada noche.", "serio")
	await C.line("ALFRED_TERRAZA", "Una respuesta muy poco práctica para un acertijo. Permítame proponerle uno mío, para variar.", "sarcastico")
	await C.line("ALFRED_TERRAZA", "¿Qué es lo que, cuanto más se comparte, más crece?", "neutral")
	var tries: int = 0
	while true:
		var pick: int = await C.choice("BRUCE_MANSIÓN", "¿Qué crece cuanto más se comparte?", PackedStringArray(["Un secreto", "El miedo", "La esperanza"]))
		if pick == 2 or C.skipping:
			break
		tries += 1
		if pick == 0:
			await C.line("ALFRED_TERRAZA", "Eso es lo que piensa el señor Nygma, y por eso está en una celda. Un secreto compartido se muere.", "sarcastico")
		else:
			await C.line("ALFRED_TERRAZA", "El miedo se contagia, señor, que no es lo mismo. Y ese ya lo reparte usted de sobra.", "sarcastico")
		if tries >= 2:
			break
	if tries < 2:
		await C.line("BRUCE_MANSIÓN", "La esperanza.", "neutral")
		await C.line("ALFRED_TERRAZA", "Vaya. Y yo que pensaba que era el té.", "sarcastico")
	else:
		await C.line("ALFRED_TERRAZA", "La esperanza, señor. Se la regalo: anoche, catorce operarios volvieron a casa porque alguien la compartió con ellos.", "neutral")
	GameState.flags["ch8_acertijo"] = tries
	await C.line("BRUCE_MANSIÓN", "Gotham no necesita saber quién soy. Necesita saber que la noche ya no es solo de ellos.", "serio")
	await C.line("ALFRED_TERRAZA", "Entonces quizá Bruce Wayne pueda permitirse un desayuno. La ciudad sobrevivirá a unos huevos revueltos.", "sarcastico")
	await C.line("BRUCE_MANSIÓN", "Diecinueve noches, Alfred. Esto solo es el principio.", "neutral")
	await C.line("ALFRED_TERRAZA", "Lo sé, señor. Por eso he comprado más hilo de sutura.", "sarcastico")
	C.hide_dialogue()
	await C.camera_to(Vector2(OX + ManorKit.VISTA_X + 260.0, -520.0), 0.75, 3.0)
	await C.fade_out(0.6)
	await _roll_credits()
	await C.fade_in(0.6)
	GameState.add_document("doc_ace_emision")
	await C.chapter_card("BATMAN: GOTHAM 2012 · HISTORIA COMPLETADA", "MODO LIBRE DESBLOQUEADO", "Mansión Wayne y Batcueva", 3.0)
	CampaignManager.cover()
	await C.end()
	finish_part()


func _roll_credits() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 55
	add_ui(layer)
	credits = CreditsRoll.new()
	layer.add_child(credits)
	await credits.finished
	layer.queue_free()
	credits = null
