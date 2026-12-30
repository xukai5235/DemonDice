extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var audio = root.get_node("GameAudio")
	audio.enabled = false
	for sound in audio.music.values():
		sound.stop()
	var State = load("res://features/battle/match_state.gd")
	var Die = load("res://features/dice/die_result.gd")
	for score in [39,40]:
		var tied = State.new()
		tied.team = 1
		tied.round_no = 40
		tied.health[1] = score
		tied.next_turn()
		assert(tied.winner == (2 if score == 40 else 0))
	var root_scene = load("res://app/bootstrap.tscn").instantiate()
	root.add_child(root_scene)
	var home = root_scene.get_node("ScreenHost/MainMenu")
	home.profile = home.Campaign.new("")
	home.profile.cleared = 2
	home.profile.trained = true
	var lineup: Array[int] = [0,3]
	var dialog = load("res://shared/ui/demo_dialog.gd").new()
	dialog.mode = "prepare"
	dialog.party.assign(lineup)
	home.add_child(dialog)
	dialog.choose_level(2)
	assert(paused and dialog.level == 2)
	dialog.render("strategy")
	dialog.finish("resume")
	home._start_board(lineup,2)
	var board = home.overlay
	assert(board.bot.rank_index == 2)
	board.pause_match()
	dialog = board.get_child(-1)
	dialog.render("settings")
	await process_frame
	dialog.back()
	dialog.render("leave")
	dialog.back()
	dialog.back()
	assert(not paused)
	while board.busy:
		await process_frame
	board.active = -1
	assert(not board.busy)
	var state = board.state
	state.round_no = 6
	state.summoned[1] = {0:1,1:2,2:5,3:7}
	var a = Die.new(0,0)
	var b = Die.new(2,5)
	b.team = 1
	b.hp = 1
	a.anchor = Vector2i(7,6)
	b.anchor = Vector2i(7,5)
	for unit in [a,b]:
		state.units[unit.anchor] = unit
		unit.spent = true
		board.view.settle({unit.anchor:true},unit.artwork(),unit.kind,unit.key,unit.team)
	await board._summon(a)
	state.begin_actions()
	if "--skill" in OS.get_cmdline_user_args():
		board._select_fighter(a)
		board._open_tactic(0)
		assert(board.drawer.visible)
		board.drawer.rows.get_child(0).pressed.emit()
		board.drawer.rows.get_child(0).pressed.emit()
		for i in 64:
			await process_frame
	else:
		await board._attack(a,b.anchor)
	assert(state.winner == 0 and state.damage[0] == 1 and state.kills[0] == 1)
	assert(paused and board.result_shown)
	dialog = board.get_child(-1)
	dialog.finish("restart")
	await process_frame
	await process_frame
	assert(home.overlay != board and not paused)
	var draft = home.overlay
	assert(draft.cards.size()==20 and draft.level==2)
	for id in draft.cards:
		if not draft.cards[id].disabled and id not in draft.party and draft.party.size()<2:
			draft.cards[id].pressed.emit()
	draft.plans["wind"].pressed.emit()
	draft.confirm.pressed.emit()
	assert(home.overlay.bot.party.size()==2)
	for id in home.overlay.bot.party+home.overlay.party:
		assert(id not in home.overlay.state.bans["召唤"])
	home.overlay.pause_match()
	dialog = home.overlay.get_child(-1)
	dialog.render("leave")
	dialog.finish("leave")
	await process_frame
	assert(home.home.visible and not paused)
	root_scene.queue_free()
	await process_frame
	print("PASS demo flow")
	quit()
