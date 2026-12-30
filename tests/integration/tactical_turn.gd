extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var audio = root.get_node("GameAudio")
	audio.enabled = false
	audio.ai_speed = 3
	for sound in audio.music.values():
		sound.stop()
	var board = load("res://features/board/battlefield.tscn").instantiate()
	board.party.assign([6,7])
	board.strategy = "fate"
	root.add_child(board)
	board.state.round_no = 6
	board.view.deployment(false)
	await board.begin_roll_turn()
	assert(board.active == 0)
	board.state.batch[board.active].anchor = board.state.centers()[0]
	await board._expand()
	assert(board.active==1 and not board.busy)
	board.state.batch[board.active].anchor = board.state.centers()[0]
	await board._expand()
	assert(not board.tactic_buttons[2].visible)
	assert(board.state.synergies[0] and board.state.movement_points>=5)
	assert(board.state.orders("fate").is_empty())
	var actor = board.state.units.values()[0]
	board._select_fighter(actor)
	board._open_tactic(0)
	assert(board.drawer.rows.get_child_count()==6)
	board.drawer.rows.get_child(4).pressed.emit()
	assert(board.drawer.page=="skill_targets")
	board.drawer.rows.get_child(0).pressed.emit()
	while board.busy:
		await process_frame
	assert(actor.cooldowns[2]>0 and actor.cast_this_turn)
	assert(board.selected_unit==actor and actor.attacks_left()==1)
	assert(board.caption.text.contains("普攻 × 1") and board.caption.text.contains("施法 × 0"))
	board._open_tactic(0)
	assert(board.drawer.rows.get_child(4).disabled and "冷却剩" in board.drawer.rows.get_child(4).text)
	board.drawer.back()
	for code in ["march","heal","guard","road","awaken"]:
		assert(board.state.orders(code).is_empty())
	assert(board.state.units.size() == 1)
	assert(board.state.phase == board.MatchState.Phase.ACTION)
	await board._end_player_turn()
	assert(board.state.round_no == 7 and board.state.team == 0)
	assert(Engine.time_scale == 1 and board.state.summoned[1].size() == 1)
	board.queue_free()
	await process_frame
	print("PASS tactical turn")
	quit()
