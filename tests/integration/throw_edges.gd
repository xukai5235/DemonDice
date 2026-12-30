extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	root.get_node("GameAudio").enabled = false
	for level in [1,2,3,4]:
		var board = load("res://features/board/battlefield.tscn").instantiate()
		board.difficulty = level-1
		board.party.assign([6] if level==1 else [6,7])
		var state = board.state
		state.configure(state.SoloRules.new(level))
		root.add_child(board)
		if level==1:
			board.coaching = true
		var origin: Vector2i = state.cores[0]
		var center := origin+Vector2i.UP
		if level==2 or level==3:
			for cell in state.throw_cells():
				if level==2 or cell!=center:
					state.loot[cell] = board.Result.new(2,-1)
		await board.begin_roll_turn()
		var points: int = state.batch[1].points
		assert(points>0 and state.movement_points==points)
		assert(state.units.is_empty() and state.territory.owners.is_empty())
		if level==2:
			assert(state.phase==state.Phase.ACTION and state.batch[0].spent and state.batch[1].spent)
		else:
			assert(board.active==0 and state.phase==state.Phase.UNFOLD)
			var snapshot = state.landing_zone.duplicate()
			var first = state.batch[0]
			if level==1 and DisplayServer.get_name()!="headless":
				board._preview_at(board._screen_point(center)-board.view.position)
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://artifacts/screenshots/game/deploy_slots.png")
			board._preview_at(board._screen_point(origin)-board.view.position)
			assert(first.anchor==origin and not state.reason(first).is_empty())
			await board._expand()
			assert(not first.spent and not board.busy)
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_RIGHT
			click.pressed = true
			board._input(click)
			assert(board.active==-1 and first.anchor==board.NONE)
			var key := InputEventKey.new()
			key.keycode = KEY_TAB
			key.pressed = true
			board._input(key)
			assert(board.active==0)
			if level==1:
				board._input(key)
				assert(board.active==1)
				board._preview_at(board._screen_point(center)-board.view.position)
				key.keycode = KEY_SPACE
				board._input(key)
				board._input(key)
				while board.busy:
					await process_frame
				assert(board.active==0 and state.batch[1].spent and center in state.centers())
				board._choose(1)
				assert(board.active==0)
			board._preview_at(board._screen_point(center)-board.view.position)
			assert(first.anchor==center)
			if DisplayServer.get_name()!="headless" and level==1:
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://artifacts/screenshots/game/deployment.png")
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = board.view.get_global_transform_with_canvas()*(board._screen_point(center)-board.view.position)
			board._input(click)
			assert(board.busy)
			while board.busy:
				await process_frame
			assert(first.spent and state.units[center]==first and state.landing_zone==snapshot)
			assert(center not in state.centers() and state.movement_points==points)
			if level==3:
				assert(state.batch[1].spent and state.phase==state.Phase.ACTION)
			if level==4:
				var second = state.batch[1]
				second.anchor = center+Vector2i.UP*3
				assert(second.anchor not in snapshot and not state.reason(second).is_empty())
				second.anchor = center
				assert(not state.reason(second).is_empty())
				second.anchor = origin+Vector2i.DOWN
				second.net_index = 0
				assert(board.NONE in board._preview_cells(second))
				await board._expand()
				assert(second.spent and state.phase==state.Phase.ACTION)
		if level==4:
			state.units.clear()
			state.loot.clear()
			state.occupied.clear()
			state.team = 1
			state.round_no = 6
			state.zone_ready = false
			for pos in [Vector2i(4,7),Vector2i(10,7)]:
				var fighter = board.Result.new(0,6)
				fighter.team = 1
				fighter.anchor = pos
				state.units[pos] = fighter
			state.snapshot_zone()
			assert(state.centers().size()==47)
			assert(Vector2i(7,7) in state.centers() and Vector2i(7,8) not in state.centers())
			state.phase = state.Phase.UNFOLD
			state.preferred = -1
			state.prepare(state.initial_picks(),board.party)
			var slot = state.batch[0]
			for invalid in [Vector2i(4,7),Vector2i(7,8),state.cores[1],Vector2i(-1,7)]:
				assert(not await board.sync._apply(board,["unfold",0,invalid,0,false]))
				assert(slot.anchor==board.NONE and not slot.spent)
			slot.team = 0
			assert(not await board.sync._apply(board,["unfold",0,Vector2i(7,7),0,false]))
			slot.team = 1
			slot.spent = true
			assert(not await board.sync._apply(board,["unfold",0,Vector2i(7,7),0,false]))
		board.queue_free()
		await process_frame
		print("PASS deployment stage ",level)
	quit()
