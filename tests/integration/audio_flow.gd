extends SceneTree

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var sound = root.get_node("GameAudio")
	sound.enabled = true
	sound.music_level = 100
	sound.effects_level = 100
	sound._start_layers()
	assert(sound.music.size() == 10 and sound.effects.size() == 33)
	for key in sound.music:
		var track = sound.music[key].stream
		assert(track.get_length() > 10 and track.loop == (key not in sound.ENDINGS))
	var menu_lengths := {"sky":69.0,"menu":56.25,"atelier":60.8}
	for track_id in menu_lengths:
		var expected := float(menu_lengths[track_id])
		assert(absf(sound.music[track_id].stream.get_length()-expected)<0.05)
	for fx in sound.effects.values():
		assert(fx.get_length() > 0)
	assert(sound.hit_id(0)=="hit_guard" and sound.hit_id(1)=="hit_light" and sound.hit_id(3)=="hit_light")
	assert(sound.hit_id(4)=="hit_solid" and sound.hit_id(7)=="hit_solid" and sound.hit_id(8)=="hit_heavy")
	for element in sound.ELEMENTS:
		sound.launch_attack(element)
		assert(sound.voices[0].stream==sound.effects[sound.ELEMENTS[element]])
		for voice in sound.voices:
			voice.stop()
	assert(sound.active_track == "sky" and sound.ambience == "isles")
	sound.scene_music("atelier")
	sound.scene_music("menu")
	sound._process(2.0)
	assert(sound.music.menu.playing and not sound.music.atelier.playing)
	sound.start_match()
	sound.battle_phase(3,40)
	assert(sound.active_track == "deploy" and sound.ambience == "arena")
	sound.battle_phase(3,40,true)
	assert(sound.active_track == "board")
	sound._process(2.0)
	paused = true
	sound._process(0.5)
	assert(sound.music.board.volume_db < sound.MUSIC_DB-6.9)
	paused = false
	sound.battle_phase(5,10)
	sound.battle_phase(6,12)
	assert(sound.active_track == "climax")
	for outcome in 3:
		sound.finish_match(outcome)
		assert(sound.active_track == ["victory","defeat","menu"][outcome])
	sound.start_match()
	sound.battle_phase(4,40)
	assert(sound.active_track == "board")
	sound.accent("ace")
	assert(sound.voices[0].playing)
	sound._process(0.2)
	assert(sound.quiet <= -4.0)
	await create_timer(0.35).timeout
	for player in sound.music.values()+sound.voices:
		player.stop()
	await create_timer(0.35).timeout
	print("PASS audio flow")
	quit()
