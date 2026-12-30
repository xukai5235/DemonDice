extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func capture(key: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://artifacts/screenshots/game/"+key+".png")

func run() -> void:
	var menu = load("res://features/main_menu/main_menu.tscn").instantiate()
	root.add_child(menu)
	var Firewall = load("res://features/lan/firewall.gd")
	var prompt = menu.get_child(-1)
	if prompt.get_script()!=Firewall:
		prompt = Firewall.new()
		menu.add_child(prompt)
	await capture("online_firewall")
	prompt.queue_free()
	await process_frame
	menu._online()
	var lobby = menu.overlay
	var room = menu.room
	for field in lobby.fields:
		field.text = ""
	lobby.password.text = "DEMO-ONLY"
	lobby.nickname.text = "暮色骑士"
	await capture("online_connect")
	room.nicknames = ["暮色骑士","远方的旅人"]
	room.phase = "room"
	room._mark_ready(0)
	await capture("online_hall")
	room._mark_ready(1)
	await capture("online_ready")
	while not lobby.draft:
		await process_frame
	var draft = lobby.draft
	room.phase = "guess"
	room.setup_changed.emit()
	await capture("online_guess")
	room.phase = "reveal"
	room.guesses = [0,1]
	room.first_team = 0
	room.setup_changed.emit()
	await capture("online_reveal")
	room.guesses = [2,2]
	room.first_team = -1
	room.setup_changed.emit()
	await capture("online_tie")
	room.parties = [[0,3],[1,5]]
	room.plans = ["wall","wind"]
	room.opener = 0
	room.first_team = 0
	room.guesses = [0,1]
	room._begin()
	await create_timer(2.4).timeout
	await capture("online_board")
	menu.queue_free()
	await process_frame
	print("PASS online screens")
	quit()
