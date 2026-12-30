extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var audio = root.get_node("GameAudio")
	audio.enabled = false
	audio.ai_speed = 3
	for sound in audio.music.values():
		sound.stop()
	await play_stage(1)
	await play_stage(5)
	print("PASS first battle, boss appearance, AI and equipment")
	quit()

func play_stage(level: int) -> void:
	var board = load("res://features/board/battlefield.tscn").instantiate()
	board.difficulty = level-1
	board.strategy = "wall"
	board.party.assign([7] if level==1 else [6,7])
	board.state.configure(board.state.SoloRules.new(level,41))
	root.add_child(board)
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
	board._end_player_turn()
	while board.state.team != board.local_side:
		await process_frame
	if level==1:
		assert(board.state.round_no==2 and board.busy and not board.state.deploying())
		assert(board.state.preferred==-1 and board.state.units.size()==2)
		var rabbit = board.state.units.values().filter(func(u): return u.team==0)[0]
		var turtle = board.state.units.values().filter(func(u): return u.team==1)[0]
		assert(rabbit.multiplier(turtle)==2.0 and turtle.multiplier(rabbit)==0.5)
		assert(rabbit.damage_against(turtle,turtle.defense+3)==6)
		assert(turtle.damage_against(rabbit,rabbit.defense+4)==2)
		assert(board.state.forecast(rabbit,turtle.anchor+Vector2i.DOWN,turtle.anchor).counter==0)
		assert(rabbit.innate("renew")==2 and turtle.innate("shell")==2)
		assert(not board.state.rules.enabled(4))
		board.queue_free()
		await process_frame
		return
	assert(board.state.round_no==2 and board.reward_panel)
	var boss = board.state.units.values().filter(func(u): return u.team==1)[0]
	assert(boss.title=="深渊魔王" and boss.max_hp==36 and board.view.fighters[boss.anchor].animator)
	board._accept_reward(1,0)
	assert(board.busy and board.models.size()==2)
	board.queue_free()
	await process_frame
