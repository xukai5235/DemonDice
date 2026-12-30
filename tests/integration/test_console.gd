extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame

func run() -> void:
	root.get_node("GameAudio").enabled = false
	var game = load("res://app/bootstrap.tscn").instantiate()
	root.add_child(game)
	var menu = game.get_node("ScreenHost/MainMenu")
	var c = game.get_node("TestConsole")
	var original = menu.Campaign.new("")
	menu.profile = original
	await process_frame
	await key(KEY_F8)
	assert(c.visible and paused and c.entry.has_focus())
	assert(not c.execute("points -1").begins_with("✓") and menu.profile==original)
	c.entry.text = "points 500"
	await key(KEY_ENTER)
	assert(menu.profile.points==500 and original.points==0 and menu.profile.path=="")
	await key(KEY_UP)
	assert(c.entry.text=="points 500")
	assert(not c.execute("hp @ 2").begins_with("✓"))
	assert(not c.execute("unlock monsters").begins_with("✓"))
	c.submit("unlock 3")
	assert(menu.profile.cleared==2 and not menu.profile.unlocked(3))
	await key(KEY_ESCAPE)
	assert(not paused and not c.visible)
	menu._open_board()
	var draft = menu.overlay
	assert(draft.level==2 and not draft.profile.unlocked(3))
	await key(KEY_F8)
	assert(not paused and not c.visible)
	menu._back()
	await process_frame
	await key(KEY_F8)
	c.submit("unlock all")
	c.submit("streak 5")
	assert(menu.profile.cleared==5 and menu.profile.streak==5)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://artifacts/screenshots/game/test_console.png")
	await key(KEY_F8)
	menu._adventure()
	assert(menu.overlay.nodes.size()==5)
	menu._back()
	for i in 6:
		menu._open_board(i)
		draft = menu.overlay
		assert(draft.roster.is_visible_in_tree() and draft.level==i)
		assert(draft.party.size()==draft.rules.capacity)
		menu._back()
	await process_frame
	await key(KEY_F8)
	c.submit("reset")
	assert(menu.profile==original and original.cleared==0 and original.streak==0)
	await key(KEY_F8)
	assert(not paused and not c.visible)
	print("PASS menu F8, points, unlock, streak, history, reset and draft")
	quit()
