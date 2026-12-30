extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func shot(key: String) -> void:
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://artifacts/screenshots/game/core_"+key+".png")

func run() -> void:
	var audio = root.get_node("GameAudio")
	audio.enabled = false
	for sound in audio.music.values():
		sound.stop()
	var board = load("res://features/board/battlefield.tscn").instantiate()
	board.party.assign([0,3])
	root.add_child(board)
	var view = board.view
	for side in 2:
		var cell = view.CORES[side]
		var keep = view.core_sprites[cell]
		var player = keep.foot.find_child("AnimationPlayer",true,false)
		assert(player.current_animation=="Idle" and player.is_playing())
		view.center_on(cell)
		for x in range(-1,2):
			for y in range(-1,2):
				if x==0 and y==0:
					continue
				var unit = board.Result.new(0,3+(x+1)*3+y+1)
				unit.team = side
				unit.anchor = cell+Vector2i(x,y)
				view.settle({unit.anchor:true},unit.artwork(),unit.kind,unit.key,side)
		await create_timer(0.48).timeout
		await shot("guarded"+str(side))
		view.combat_camera(cell,true,cell+Vector2i.RIGHT)
		await view.motion.finished
		await shot("combat"+str(side))
		view.combat_camera(cell,false)
		await view.motion.finished
	board.queue_free()
	await process_frame
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.44
	camera.position = Vector3(0,3.3,7)
	camera.look_at(Vector3(0,.39,0))
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("191822")
	root.add_child(world)
	var Piece = load("res://features/board/table_piece.gd")
	for side in 2:
		var tower = Piece.new()
		root.add_child(tower)
		tower.build_core(side)
		tower.pose(1.0)
		tower.foot.scale.y = tower.foot.scale.x
		tower.position.x = -.62 if side==0 else .62
	await create_timer(.33).timeout
	await shot("pair")
	for n in root.get_children():
		if n is Node3D or n is WorldEnvironment:
			n.queue_free()
	await process_frame
	OS.delay_msec(140)
	print("PASS core models")
	quit()
