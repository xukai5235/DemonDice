extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func shot(key: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://artifacts/screenshots/game/"+key+".png")

func run() -> void:
	var audio = root.get_node("GameAudio")
	audio.enabled = false
	for sound in audio.music.values():
		sound.stop()
	var board = load("res://features/board/battlefield.tscn").instantiate()
	board.party.assign([0,3])
	root.add_child(board)
	var view = board.view
	var units := []
	for id in board.Catalog.ALL.size():
		if board.Catalog.ALL[id].tier != "王牌":
			continue
		var slot := units.size()
		var unit = board.Result.new(0,id)
		unit.team = slot%2
		unit.anchor = Vector2i(5+slot*2,15)
		unit.spent = true
		board.state.units[unit.anchor] = unit
		view.settle({unit.anchor:true},unit.artwork(),unit.kind,unit.key,unit.team)
		units.append(unit)
	board._update_health()
	await create_timer(0.51).timeout
	await shot("aces_board")
	var actor = units[0]
	var target = units[1]
	var origin = actor.anchor
	var attacker = view.fighters[origin]
	var victim = view.fighters[target.anchor]
	actor.anchor += Vector2i.RIGHT
	view.walk(origin,[actor.anchor])
	assert(attacker.animator.current_animation=="Move")
	await create_timer(0.2).timeout
	assert(attacker.animator.current_animation=="Idle")
	view.combat_camera(actor.anchor,true,target.anchor)
	await view.motion.finished
	await shot("aces_duel")
	view.hit(actor,target.anchor,target,3)
	assert(attacker.animator.current_animation=="Attack")
	await create_timer(0.31).timeout
	assert(victim.animator.current_animation=="Hit")
	await shot("aces_impact")
	await create_timer(0.65).timeout
	await view.hit(target,actor.anchor,actor,2,true)
	assert(attacker.animator.current_animation=="Idle")
	board.queue_free()
	await process_frame
	OS.delay_msec(180)
	print("PASS deployed aces, movement, attack, hit and counter")
	quit()
