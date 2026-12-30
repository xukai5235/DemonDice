extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for level in [1,2,3,4,5,6]:
		var board = load("res://features/board/battlefield.tscn").instantiate()
		board.party.assign([7] if level==1 else ([7,6,8] if level==6 else [7,6]))
		board.difficulty = level-1
		board.state.configure(board.state.SoloRules.new(level,231))
		root.add_child(board)
		board.set_process(false)
		await create_timer(0.35).timeout
		var view = board.view
		var mini = board.minimap
		var pitch: float = board._screen_point(Vector2i.RIGHT).distance_to(board._screen_point(Vector2i.ZERO))
		print("stage ",level," pitch ",pitch," size ",view.size," pan ",view.pan)
		assert(absf(pitch-816.0/10.54)<0.01)
		assert(view.size==Vector2(view.stage.size) and view.position.x+view.size.x/2==960)
		assert(mini.visible==(level>1))
		assert(view.position.x>=board.left_x+board.info_width and view.position.x+view.size.x<=board.right_x)
		assert(mini.marker(Vector2i(view.origin_cell)).is_equal_approx(mini.MAP.get_center()))
		if DisplayServer.get_name()!="headless" and level<=4:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://artifacts/screenshots/game/map_size_%d.png" % view.grid.x)
		for cell in [Vector2i.ZERO,view.grid-Vector2i.ONE]:
			mini._jump(mini.marker(cell))
			var point = board._screen_point(cell)-view.position
			assert(Rect2(Vector2.ZERO,view.size).has_point(point) and view.pick_cell(point)==cell)
			assert(mini.frame_rect().has_point(mini.marker(cell)))
		if level>1:
			var press := InputEventMouseButton.new()
			press.button_index = MOUSE_BUTTON_LEFT
			press.pressed = true
			press.position = mini.get_global_transform_with_canvas()*mini.frame_rect().get_center()
			var old_pan: Vector3 = view.pan
			assert(mini.navigate(press))
			var drag := InputEventMouseMotion.new()
			drag.button_mask = MOUSE_BUTTON_MASK_LEFT
			drag.position = press.position-Vector2.DOWN*mini.pitch()*mini.scale
			assert(mini.navigate(drag))
			assert(is_equal_approx(view.pan.z,old_pan.z-1))
			press.pressed = false
			press.position = drag.position
			assert(mini.navigate(press))
			assert(not mini.dragging)
			var key := InputEventKey.new()
			key.keycode = KEY_HOME
			key.pressed = true
			board._input(key)
			assert(is_zero_approx(view.pan.x) and view.pan.z>0)
		view.pan_by(Vector2(-100,-100))
		assert((view.pan.z<0)==(level>1))
		assert((view.pan.x<0)==(level>=4))
		board.queue_free()
		await process_frame
	print("PASS six stages, fixed pitch, map bounds, HUD rails, picking")
	quit()
