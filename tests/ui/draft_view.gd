extends SceneTree

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://artifacts/screenshots/game")
	call_deferred("run")

func run() -> void:
	root.get_node("GameAudio").enabled = false
	for player in root.get_node("GameAudio").music.values():
		player.stop()
	var menu = load("res://app/bootstrap.tscn").instantiate()
	root.add_child(menu)
	var home = menu.get_node("ScreenHost/MainMenu")
	home.profile = home.Campaign.new("")
	home.profile.trained = true
	home.profile.cleared = 5
	home._endless()
	var draft = home.overlay
	draft._plan("nature")
	await create_timer(0.4).timeout
	for category in draft.lists:
		var line = draft.lists[category]
		assert(line.size.y<=116)
		assert(line.get_child_count()=={"场地":7,"Buff":6,"道具":12}[category])
		if category=="Buff":
			continue
		for box in line.get_children():
			assert(box.get_child(0).texture and not box.tooltip_text.is_empty())
			assert(Rect2(Vector2.ZERO,line.size).encloses(box.get_rect()))
	if DisplayServer.get_name()!="headless":
		var image = root.get_texture().get_image()
		image.resize(1152,648)
		image.save_png("res://artifacts/screenshots/game/draft.png")
	draft._switch_list()
	assert(draft.available)
	for category in draft.lists:
		assert(draft.lists[category].get_child_count()=={"场地":7,"Buff":6,"道具":12}[category])
	assert(draft.plan_title.text.contains("自然共鸣"))
	draft._preview("wind")
	assert(draft.plan_title.text.contains("疾风") and draft.strategy=="nature")
	draft._restore_plan()
	assert(draft.plan_title.text.contains("自然共鸣"))
	menu.queue_free()
	await process_frame
	OS.delay_msec(160)
	print("PASS draft screen")
	quit()
