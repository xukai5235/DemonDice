extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func shot(key: String) -> void:
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://artifacts/screenshots/game/bastion_"+key+".png")

func run() -> void:
	var audio = root.get_node("GameAudio")
	audio.enabled = false
	for sound in audio.music.values():
		sound.stop()
	var board = load("res://features/board/battlefield.tscn").instantiate()
	board.party.assign([0,3])
	root.add_child(board)
	var view = board.view
	assert(view.road_mesh != null)
	assert(view.divider.get_child_count()==1)
	await create_timer(.35).timeout
	view.pan_by(Vector2(-20,20))
	await shot("corner")
	view.pan_by(-Vector2(view.pan.x,view.pan.z))
	await shot("center")
	view.center_on(view.CORES[0])
	await shot("base")
	view.combat_camera(view.CORES[0],true,view.CORES[0]+Vector2i.RIGHT)
	await view.motion.finished
	await shot("combat")
	view.camera.size = 23.0
	view.camera.position = Vector3(-7,24,22)
	view.camera.look_at(Vector3.ZERO)
	await shot("full")
	if DisplayServer.get_name() != "headless":
		view.stage.get_texture().get_image().save_png("res://artifacts/screenshots/game/bastion_model.png")
	board.queue_free()
	await process_frame
	print("PASS board model")
	quit()
