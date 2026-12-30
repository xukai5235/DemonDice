extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for stage in [1,2,3]:
		var board = load("res://features/board/battlefield.tscn").instantiate()
		board.party.assign([7] if stage==1 else [7,6])
		board.difficulty = stage-1
		var state = board.state
		state.configure(state.SoloRules.new(stage,41))
		root.add_child(board)
		await create_timer(0.7).timeout
		board.set_process(false)
		board.coaching = true
		state.round_no = 4
		board.view.deployment(false)
		var middle := Vector2i.ONE*int(state.rules.size/2)
		var start := middle+Vector2i.DOWN
		var target := middle+Vector2i.UP
		var rabbit = board.Result.new(0,7)
		rabbit.anchor = start
		rabbit.spent = true
		state.units[start] = rabbit
		state.occupied[start] = "道路"
		board.view.settle({start:true},null,rabbit.kind,rabbit.key,0)
		state.movement_points = 3
		state.begin_actions()
		board._refresh()
		assert(board.coach_title.text=="结束回合" and board.guide_cell==board.NONE)
		state.occupied[middle] = "道路"
		board.view.settle({middle:false},null,"空白","",0)
		if stage!=3:
			var foe = board.Result.new(0,8)
			foe.anchor = target
			foe.team = 1
			foe.spent = true
			state.units[target] = foe
			state.occupied[target] = "道路"
			board.view.settle({target:true},null,foe.kind,foe.key,1)
		board._refresh()
		assert(board.guide_cell==start)
		board._select_fighter(rabbit)
		assert(board.guide_cell==middle)
		assert(board.coach_title.text==("争夺祭坛" if stage==3 else "移动后可以攻击"))
		board._preview_move(middle)
		assert("撤回" in board.coach_text.text and rabbit.anchor==start)
		board._cancel_move()
		assert(board.guide_cell==middle and state.altar_count[0]==0)
		if stage!=3:
			board._preview_move(middle)
			await board._confirm_move()
			assert(board.guide_cell==target and "克制" in board.coach_text.text)
			assert(("预计受到" in board.coach_text.text)==(stage==2))
		board.coaching = false
		board._update_guide()
		assert(not board.tutorial.visible and board.guide_cell==board.NONE)
		board.queue_free()
		await process_frame
		print("PASS action hints stage ",stage)
	quit()
