extends SceneTree



func _initialize() -> void:
	_check.call_deferred()

func _check() -> void:
	var Firewall = load("res://features/lan/firewall.gd")
	var dialog
	if DisplayServer.get_name() != "headless" and OS.get_name() == "Windows":
		assert(Firewall.available())
		var settings = load("res://shared/ui/demo_dialog.gd").new()
		settings.mode = "settings"
		root.add_child(settings)
		for button in settings.panel.find_children("*","Button",false,false):
			if button.text == "防火墙设置":
				button.pressed.emit()
		dialog = settings.get_child(-1)
	else:
		dialog = Firewall.new()
		root.add_child(dialog)
	await process_frame
	await process_frame
	assert(dialog.visible and not dialog.public_network.button_pressed)
	if not OS.has_feature("template"):
		assert(dialog.shared_engine.visible and dialog.allow.disabled)
		dialog.shared_engine.button_pressed = true
		assert(not dialog.allow.disabled)
	for profile in ["Private","Private,Public"]:
		var command = Firewall.build_command(1234,"test",profile)
		assert(command.contains("-Profile " + profile + " |"))
		assert(command.contains("-Program $exe -Direction Inbound -Action Allow -Protocol UDP -LocalPort 24862"))
		assert(command.contains("-Verb RunAs"))
		print("MOCK ",command)
	dialog._result(3)
	assert(dialog.message.text.contains("重试"))
	dialog.queue_free()
	paused = false
	var audio = root.get_node("GameAudio")
	audio.enabled = false
	for player in audio.music.values():
		player.stop()
	await create_timer(0.2).timeout
	OS.delay_msec(100)
	print("PASS firewall prompt")
	quit()
