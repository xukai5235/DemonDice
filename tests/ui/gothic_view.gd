extends SceneTree
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://artifacts/screenshots/game")
	run.call_deferred()

func capture(key: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://artifacts/screenshots/game/"+key+".png")

func run() -> void:
	var menu = load("res://features/main_menu/main_menu.tscn").instantiate()
	root.add_child(menu)
	for child in menu.get_children():
		if child.get_script() == load("res://features/lan/firewall.gd"):
			child.queue_free()
	await process_frame
	var title = menu.home.get_node("GameTitle")
	assert(title.accessibility_name == "DEMON DICE · 恶魔骰子")
	assert(title.get_rect().end.y < menu.board_button.position.y)
	menu.board_button.grab_focus()
	await capture("gothic_menu")
	menu.codex_button.pressed.emit()
	var library = menu.overlay
	for i in 3:
		library.tabs[i].pressed.emit()
		assert(library.monsters.visible == (i==0))
		assert(library.guide.visible == (i!=0))
		if i!=0:
			assert(library.guide.show_buffs == (i==2))
		await capture(["library_monsters","library_items","library_buffs"][i])
	library.guide._link("potion")
	assert(not library.guide.show_buffs)
	library.back()
	assert(library.guide.show_buffs)
	library.back()
	assert(menu.overlay==null and menu.codex_button.has_focus())
	menu._online()
	for field in menu.overlay.fields:
		field.text = ""
	menu.overlay.password.text = "DEMO-ONLY"
	await capture("gothic__online")
	menu._back()
	await process_frame
	menu.board_button.pressed.emit()
	await capture("gothic_draft")
	menu._back()
	var party: Array[int] = [0,3]
	menu._start_board(party,1)
	await create_timer(2.5).timeout
	await capture("gothic_play")
	var board = menu.overlay
	board.pause_match()
	await capture("gothic_pause")
	board.get_child(-1).back()
	await process_frame
	assert(board.view.size.y==816)
	assert(board.view.get_global_rect().get_center().is_equal_approx(Vector2(960,474)))
	while board.busy:
		await process_frame
	board._preview_at(board._screen_point(board.state.cores[0]+Vector2i.UP)-board.view.position)
	assert(board.guides.get_global_rect() == board.view.get_global_rect())
	await capture("gothic_unfold")
	await board._expand()
	var cell = board.state.units.keys()[0]
	assert(board._inspect(cell,true))
	assert(board.detail.position.x < board._screen_point(cell).x)
	await capture("gothic_detail")
	print("PASS menu, lobby, draft, deployment and unfold HUD")
	for player in root.get_node("GameAudio").music.values():
		player.stop()
	menu.queue_free()
	await process_frame
	OS.delay_msec(180)
	quit()
