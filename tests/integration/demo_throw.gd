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
	board.party.assign([0,3])
	root.add_child(board)
	board.state.round_no = 6
	board.view.deployment(false)
	await board.intro()
	assert(board.busy and board.state.phase==board.state.Phase.ROLL)
	var dice = board.models.duplicate()
	board.begin_roll_turn()
	assert(board.models==dice)
	while board.busy:
		await process_frame
	assert(board.active==0 and board.state.units.is_empty())
	var points = board.state.movement_points
	var zone = board.state.landing_zone.duplicate()
	board._rotate()
	board._flip()
	board._choose(1)
	board._choose(0)
	assert(board.state.batch[0].turns==1 and board.state.batch[0].flipped)
	assert(points==board.state.movement_points)
	for i in 2:
		board.state.batch[board.active].anchor = board.state.centers()[0]
		await board._expand()
		assert(zone==board.state.landing_zone)
	assert(board.state.units.size() == 1)
	assert(board.state.phase == board.MatchState.Phase.ACTION)
	var my_view = board.view.pan
	board._end_player_turn()
	assert(board.view.pan.z < 0)
	while board.state.team != board.local_side:
		await process_frame
	assert(board.busy and board.hand.visible and board.models.size()==2)
	assert(board.view.pan.z>=0)
	assert(board.state.round_no == 7 and board.state.team == 0)
	assert(Engine.time_scale == 1 and board.state.summoned[1].size() == 1)
	board.queue_free()
	await process_frame
	print("PASS demo throws")
	quit()
