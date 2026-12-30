extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func capture(key: String) -> void:
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://artifacts/screenshots/game/aces_"+key+".png")

func run() -> void:
	var audio = root.get_node("GameAudio")
	audio.enabled = false
	for sound in audio.music.values():
		sound.stop()
	var Piece = load("res://features/board/table_piece.gd")
	var Catalog = load("res://content/monsters/catalog.gd")
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.65
	camera.position = Vector3(0,1.85,10)
	camera.look_at(Vector3(0,0.84,0))
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("1d1b25")
	root.add_child(world)
	var pieces := []
	for entry in Catalog.ALL:
		if entry.tier != "王牌":
			continue
		var i := pieces.size()
		var piece = Piece.new()
		root.add_child(piece)
		piece.build(null,"召唤",entry.id,i,i%2)
		piece.position = Vector3((i%3-1)*2.05,0.90-1.78*floorf(i/3.),0)
		piece.pose(1.0)
		piece.crown.rotation = Vector3(0.0,-0.23,0)
		pieces.append(piece)
		var player: AnimationPlayer = piece.animator
		print(entry.id," ",player.get_animation_list())
		for clip in ["Idle","Move","Attack","Hit"]:
			var anim := player.get_animation(clip)
			assert(anim and anim.length > 0.3 and anim.get_track_count() >= 2)
		assert(player.current_animation == "Idle")
	assert(pieces.size()==6)
	await create_timer(0.49).timeout
	await capture("idle")
	if "movie" in OS.get_cmdline_user_args():
		await record(pieces,Catalog)
		for piece in pieces:
			piece.animator.speed_scale = 1.0
	for piece in pieces:
		piece.animate("Attack")
	await create_timer(0.20).timeout
	await capture("strike")
	await create_timer(0.55).timeout
	for piece in pieces:
		assert(piece.animator.current_animation=="Idle")
		piece.animate("Move")
	await create_timer(0.16).timeout
	for piece in pieces:
		assert(piece.animator.current_animation=="Move")
		piece.animate("Hit")
	await create_timer(0.51).timeout
	for piece in pieces:
		assert(piece.animator.current_animation=="Idle")
		piece.queue_free()
	camera.queue_free()
	world.queue_free()
	await process_frame
	OS.delay_msec(160)
	print("PASS six Blender rigs and 24 clips")
	quit()

func record(pieces: Array, catalog) -> void:
	var directory := "res://artifacts/ace_frames"
	DirAccess.make_dir_recursive_absolute(directory)
	var ui = load("res://shared/ui/gothic.gd")
	var overlay := Control.new()
	root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var heading: Label = ui.label(overlay,Rect2(0,5,1920,56),"",30,ui.TEAL,true)
	var names := []
	for entry in catalog.ALL:
		if entry.tier=="王牌":
			names.append(entry.title)
	for i in 6:
		var x := 960+(i%3-1)*607
		var y := 491+int(i/3.0)*524
		ui.label(overlay,Rect2(x-180,y,360,48),names[i],26,ui.INK,true)
		for s in [-1,1]:
			ui.panel(overlay,Rect2(x+108*s-35,y+24,70,2),ui.LINE,ui.LINE,0,0)
	for i in 2:
		ui.panel(overlay,Rect2(656+i*607,95,1,908),Color("45383b"),Color("45383b"),0,0)
	var index := 0
	for segment in [["Idle","待机",144],["Move","移动",72],["Attack","攻击",72],["Hit","受击",44]]:
		heading.text = "恶魔骰子     /     王牌怪兽     ·     "+segment[1]
		for piece in pieces:
			piece.animator.speed_scale = 0.0
			piece.animator.play(segment[0],0.0)
		for j in segment[2]:
			var t: float = float(j)/segment[2]
			for piece in pieces:
				piece.crown.rotation.y = -0.23+TAU*(t*t*(3-2*t)) if segment[0]=="Idle" else -0.23+0.44*sin(TAU*t)
				var player: AnimationPlayer = piece.animator
				var duration := player.get_animation(segment[0]).length
				var time: float = j/30.0 if segment[0] in ["Idle","Move"] else j/20.0
				player.seek(fmod(time,duration),true)
			await process_frame
			await RenderingServer.frame_post_draw
			if index==0:
				root.get_texture().get_image().save_png("res://artifacts/screenshots/game/ace_roster.png")
			root.get_texture().get_image().save_jpg(directory+"/%04d.jpg" % index,0.96)
			index += 1
	overlay.queue_free()
	print("FRAMES ",index)
