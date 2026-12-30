extends SceneTree

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://artifacts/screenshots/game")
	call_deferred("run")

func run() -> void:
	root.get_node("GameAudio").enabled = false
	for player in root.get_node("GameAudio").music.values():
		player.stop()
	var board = load("res://features/board/battlefield.tscn").instantiate()
	board.party.assign([0,3])
	root.add_child(board)
	for player in root.get_node("GameAudio").music.values():
		player.stop()
	var state = board.state
	var view = board.view
	view.center_on(Vector2i(0,0))
	var rows := ["..gggg...vvv...","...gggg...vv...","...gg.....vvv..","...sssss.......","..sss.ss..fff..","......s....ff..","......s...fff..","...............","..ccc..tttt....","..c....tt......","..ccc....hh....","....c....hhhh..",".........hh...."]
	var ids := {"g":"grass","v":"volcano","f":"forest","s":"spring","c":"crag","t":"storm","h":"high"}
	for y in rows.size():
		for x in rows[y].length():
			var cell := Vector2i(x,y)
			var key: String = rows[y][x]
			if ids.has(key):
				state.paint(cell,state.field_tile(ids[key],cell))
	view.sync_land(state)
	var origin := Vector2i(2,0)
	assert(view.regions[origin].cells.size()==10 and view.landmarks.size()==7)
	assert(view.regions[origin].surface.mesh.surface_get_array_len(0)==60)
	var gap := Vector2i(6,5)
	state.occupied[gap] = "道路"
	view.sync_land(state)
	assert(view.regions[Vector2i(5,3)]!=view.regions[Vector2i(6,6)])
	state.paint(gap,state.field_tile("spring",gap))
	view.sync_land(state)
	assert(view.regions[Vector2i(5,3)]==view.regions[Vector2i(6,6)])
	var c := Vector2i(4,1)
	var actor = board.Result.new(0,5)
	actor.anchor = c
	actor.spent = true
	actor.terrain = state.land_at(c)
	actor.boost = 3
	actor.weakened = 1
	state.units[c] = actor
	view.settle({c:true},actor.artwork(),actor.kind,actor.key,0)
	var drop = board.Result.new(4,-1)
	drop.kind = "Buff"
	drop.key = "haste"
	drop.face = 0
	drop.anchor = Vector2i(6,3)
	state.round_no = 5
	var changed = state.commit(drop)
	view.settle(changed,drop.artwork(),drop.kind,drop.key,0)
	assert(state.land_at(drop.anchor)=="spring" and view.pieces.has(drop.anchor))
	state.movement_points = 4
	state.begin_actions()
	view.deployment(false)
	view.fighters[c].set_health(actor.hp,actor.max_hp,actor.team)
	board._select_fighter(actor)
	var labels = board.detail.stat_labels
	for i in 3:
		assert(labels[i].get_theme_color("font_color")==[board.Detail.RAISED,board.Detail.LOWERED,Color.WHITE][i])
	var number = view.FX.number(view.stage,view.camera,view._point(Vector2i(10,1),0.75),12,false)
	var edge = view.FX.number(view.stage,view.camera,view._point(Vector2i(0,0),0.75),4,true)
	assert(edge.position.y>=0 and number.text=="−12")
	assert(number.get_theme_color("font_color").r>0.95)
	var start_y = number.position.y
	await create_timer(0.6).timeout
	assert(number.position.y<start_y and number.modulate.a>0.6 and number.modulate.a<1.0)
	if DisplayServer.get_name()!="headless":
		var shot = root.get_texture().get_image()
		shot.resize(1440,810)
		shot.save_png("res://artifacts/screenshots/game/board.png")
		var image = view.stage.get_texture().get_image()
		image.resize(1200,510)
		image.save_png("res://artifacts/screenshots/game/terrain.png")
	await create_timer(1.1).timeout
	assert(not is_instance_valid(number) and not is_instance_valid(edge))
	view.combat_camera(c,true,c+Vector2i.RIGHT)
	await view.motion.finished
	# process_frame fires before the minimap runs _process. Allow that update to complete.
	await process_frame
	await process_frame
	assert(board.minimap.last_zoom > 0.99)
	view.combat_camera(c,false)
	await view.motion.finished
	# process_frame fires before the minimap runs _process. Allow that update to complete.
	await process_frame
	await process_frame
	assert(is_zero_approx(board.minimap.last_zoom))
	print("PASS connected terrain, fading damage and minimap combat zoom")
	board.queue_free()
	await process_frame
	OS.delay_msec(160)
	quit()
