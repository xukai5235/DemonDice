extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if OS.get_name()=="Windows":
		var legacy := OS.get_environment("APPDATA").path_join("Godot/app_userdata/DiceGame")
		assert(OS.get_user_data_dir().replace("\\","/").to_lower()==legacy.replace("\\","/").to_lower())
	var entry := str(ProjectSettings.get_setting("application/run/main_scene"))
	if entry != "res://app/bootstrap.tscn" or change_scene_to_file(entry) != OK:
		push_error("Cannot load application entry: " + entry)
		quit(1)
		return
	await scene_changed
	await process_frame
	var host := current_scene.get_node_or_null("%ScreenHost") as Control
	if not host or host.size != current_scene.get_viewport_rect().size:
		push_error("ScreenHost must fill the viewport")
		quit(1)
		return
	for path in current_scene.scene_file_path.get_base_dir().split("/"):
		if path == "prototypes":
			push_error("Unexpected prototype entry")
			quit(1)
			return
	var audio = root.get_node("GameAudio")
	if audio.active_track != "sky" or audio.ambience != "isles" or not audio.music.sky.stream or not audio.music.isles.stream:
		push_error("Menu audio failed to initialize")
		quit(1)
		return
	audio.enabled = false
	for player in audio.music.values():
		player.stop()
	await create_timer(0.2).timeout
	OS.delay_msec(100)
	print("PASS bootstrap")
	quit(0)
