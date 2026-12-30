extends SceneTree

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://artifacts/screenshots/rules")
	call_deferred("_verify")

func _verify() -> void:
	root.get_node("GameAudio").enabled = false
	for player in root.get_node("GameAudio").music.values():
		player.stop()
	var menu = load("res://app/bootstrap.tscn").instantiate()
	root.add_child(menu)
	var home = menu.get_node("ScreenHost/MainMenu")
	home._manual()
	var book = home.get_child(-1)
	assert(paused and book.tabs.size() == 9)
	for i in book.tabs.size():
		book.select(i)
		await process_frame
		await process_frame
		var count := 0
		for row in book.page.get_children():
			if row is Panel:
				count += 1
				for label in row.get_children():
					if label is Label:
						var bounds: Rect2 = label.get_rect()
						if bounds.end.x > row.size.x-20 or bounds.end.y > row.size.y-8:
							print("OVERFLOW ",i+1," ",bounds," ",label.text.left(10))
						assert(bounds.end.x <= row.size.x-20 and bounds.end.y <= row.size.y-8)
						assert(label.get_minimum_size().y <= bounds.size.y)
		assert(count == 3)
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://artifacts/screenshots/rules/rules_%02d.png" % (i+1))
	book.dismiss()
	assert(not paused)
	menu.queue_free()
	await process_frame
	var board = load("res://features/board/battlefield.tscn").instantiate()
	board.party.assign([0,3])
	root.add_child(board)
	board.coaching = true
	board._refresh()
	await board.begin_roll_turn()
	assert(board.coach_title.text.begins_with("02"))
	board._manual()
	assert(paused and board.get_child(-1).index == 1)
	var esc := InputEventKey.new()
	esc.pressed = true
	esc.keycode = KEY_ESCAPE
	Input.parse_input_event(esc)
	await process_frame
	await process_frame
	assert(not paused and board.active==0)
	var unit = board.state.batch[0]
	unit.anchor = board.view.CORES[0]+Vector2i.UP*2
	var changed = board.state.commit(unit)
	board.view.settle(changed,unit.artwork(),unit.kind,unit.key,0)
	board.active = -1
	board.state.movement_points = 3
	board._after_player_roll()
	assert(board.coach_title.text.begins_with("04"))
	board._select_fighter(unit)
	board.state.movement_points = 0
	board._select_fighter(unit)
	assert(board.coach_title.text.begins_with("05"))
	board.queue_free()
	await process_frame
	print("PASS rulebook")
	quit()
