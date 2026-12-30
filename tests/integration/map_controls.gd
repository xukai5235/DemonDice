extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var audio = root.get_node("GameAudio")
	audio.enabled = false
	for sound in audio.music.values():
		sound.stop()
	var board = load("res://features/board/battlefield.tscn").instantiate()
	board.party.assign([0,3])
	root.add_child(board)
	var state = board.state
	var view = board.view
	assert(view.GRID == Vector2i(15,15) and view.CORES == [Vector2i(7,13),Vector2i(7,1)])
	var rect := Rect2(view.position,view.size)
	for side in 2:
		state.team = side
		var available := 0
		for row in view.GRID.y:
			for col in view.GRID.x:
				var pos := Vector2i(col,row)
				assert(view.world_cell(view._point(pos))==pos)
				if state.allowed(pos):
					assert(row>7 if side==0 else row<7)
					available += 1
		assert(available==104)
		state.round_no = 4
		for col in view.GRID.x:
			assert(state.allowed(Vector2i(col,7)))
		state.round_no = 1
	state.team = 0
	for x in range(-1,2):
		for y in range(-1,2):
			var dir := Vector2(x,y)
			if dir == Vector2.ZERO:
				continue
			board._set_scroll_cursor(dir*0.12)
			assert(board.scroll_direction == dir)
			var arrow = board.Art.scroll_arrow(dir)
			assert(arrow.get_size() == Vector2(44,44))
			var tip := (Vector2(22,22)+dir.normalized()*18).round()
			assert(arrow.get_image().get_pixelv(Vector2i(tip)).a > 0.5)
	board._set_scroll_cursor(Vector2.ZERO)
	assert(board.scroll_direction == Vector2.ZERO)
	for screen in [Vector2(1280,720),Vector2(1920,1080),Vector2(2560,1440)]:
		for dir in [Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2.RIGHT]:
			var pixel = screen*0.5+(screen*0.5-Vector2.ONE*25)*dir
			var speed = board.edge_velocity(pixel,screen,pixel*1080/screen.y,rect,false)
			assert(speed.dot(dir)>7)
			assert(board.edge_velocity(pixel+dir*23,screen,pixel*1080/screen.y,rect,false).dot(dir)>speed.dot(dir))
	assert(board.edge_velocity(Vector2(900,853),Vector2(1920,1080),Vector2(900,853),rect,false).y>0)
	assert(board.edge_velocity(Vector2(900,300),Vector2(1920,1080),Vector2(900,300),rect,false)==Vector2.ZERO)
	for side in 2:
		view.perspective = 1 if side==0 else -1
		assert(board.minimap.marker(view.CORES[side]).y > board.minimap.MAP.get_center().y)
		for cell in [Vector2i.ZERO,Vector2i(0,14),Vector2i(14,0),Vector2i(14,14)]:
			view.center_on(cell)
			var mouse = view.camera.unproject_position(view._point(cell))
			assert(Rect2(Vector2.ZERO,view.size).has_point(mouse) and view.pick_cell(mouse)==cell)
	view.perspective = 1
	var cell := Vector2i(9,12)
	view.center_on(cell)
	state.prepare(board.picks,board.party)
	var unit = state.batch[0]
	unit.anchor = cell
	var changed = state.commit(unit)
	view.settle(changed,unit.artwork(),unit.kind,unit.key,0)
	board._update_health()
	assert("/" in board.marks[unit.slot].text)
	assert(state.summon_chance(0,2)==20 and state.summon_chance(0,6)==100)
	seed(120)
	for round_no in range(2,7):
		state.round_no = round_no
		var hits := 0
		for trial in 2000:
			state._draw_slot()
			if state.preferred>=0:
				assert(state.preferred!=unit.slot)
				hits += 1
		assert(abs(hits-400*(round_no-1))<90)
		print("round ",round_no," summons ",hits,"/2000")
	var saved_view = view.pan
	state.team = 1
	board._frame_turn()
	assert(view.pan.z < 0)
	board._follow_opponent(Vector2i(10,14))
	assert(view.pan.z > 0 and view.pan.x>0)
	board._follow_opponent(Vector2i(1,2),Vector2i(1,6))
	assert(view.pan.z < 0 and view.pan.x<0)
	board._follow_opponent(Vector2i(1,2),Vector2i(7,13))
	assert(view.pan.z > 0)
	state.team = 0
	board._frame_turn()
	board._follow_opponent(Vector2i(0,0))
	assert(view.pan.is_equal_approx(saved_view))
	state.team = 1
	board.busy = true
	var before = board.sync.checkpoint(state)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = board._screen_point(cell)
	board._input(event)
	assert(board.pinned and board.detail.visible and board.inspected == cell)
	assert(board.sync.checkpoint(state)==before)
	var mini = board.minimap
	var center = mini.get_global_rect().get_center()
	event.position = center
	board._input(event)
	assert(mini.dragging and board.pinned and board.detail.visible)
	event.pressed = false
	board._input(event)
	assert(not mini.dragging and view.pan.is_zero_approx())
	assert(mini.frame_rect().size.is_equal_approx(Vector2(view.stage.size)*view.overview/view.stage.size.y*mini.pitch()))
	event.position = center+Vector2(30,10)
	event.pressed = true
	board._input(event)
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = event.position+Vector2(0.5,-2)*mini.pitch()*mini.scale
	board._input(motion)
	assert(view.pan.is_equal_approx(Vector3(0.5,0,-2)))
	motion.position = center-Vector2(300,300)
	board._input(motion)
	event.position = motion.position
	event.pressed = false
	board._input(event)
	assert(not mini.dragging and mini.frame_rect().position.is_equal_approx(mini.MAP.position))
	assert(board.sync.checkpoint(state)==before)
	state.team = 0
	board.busy = false
	state.phase = state.Phase.UNFOLD
	event.position = center
	event.pressed = true
	board._input(event)
	event.pressed = false
	board._input(event)
	assert(board.active==-1 and not board.hand.held and view.pan.is_zero_approx())
	state.phase = state.Phase.PICK
	print("PASS minimap mirrored markers, click, offset drag, bounds and input isolation")
	state.units.erase(cell)
	board._update_health()
	assert(board.marks[unit.slot].text=="死亡")
	assert(state.summon_chance(0,2)==100)
	state.summoned[0]={0:0,1:3}
	assert(state.summon_chance(0,2)==0)
	board.queue_free()
	await process_frame
	OS.delay_msec(170)
	print("PASS edge scroll, perspective, roster, summon odds and opponent inspection")
	quit()
