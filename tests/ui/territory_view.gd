extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func shot(name: String) -> void:
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://artifacts/screenshots/game/territory_"+name+".png")

func run() -> void:
	var board = load("res://features/board/battlefield.tscn").instantiate()
	board.party.assign([6,7])
	board.difficulty = 3
	board.strategy = "wall"
	var state = board.state
	state.configure(state.SoloRules.new(4,231))
	root.add_child(board)
	await create_timer(0.7).timeout
	board.coaching = false
	board.set_process(false)
	state.round_no = 4
	board.view.deployment(false)
	var center := Vector2i(7,10)
	var home := center+Vector2i.DOWN
	var enemy := center+Vector2i.UP*2
	for side in 2:
		var actor = board.Result.new(0,7+side)
		actor.team = side
		actor.anchor = home if side==0 else enemy
		actor.spent = true
		state.units[actor.anchor] = actor
		state.occupied[actor.anchor] = "道路"
		board.view.settle({actor.anchor:true},null,actor.kind,actor.key,side)
		board.view.fighters[actor.anchor].set_health(actor.hp,actor.max_hp,side)
	state.refresh_passives()
	var road = board.Result.new(2,-1)
	road.anchor = center
	state.commit(road)
	assert(state.territory.count(home,0)==6)
	state.team = 1
	assert(state.can_land(center))
	state.phase = state.Phase.UNFOLD
	var slots: Array[int] = [2,3]
	state.prepare(slots,board.party)
	var die = state.batch[0]
	die.net_index = 0
	die.anchor = center
	die.points = 3
	state.batch[1].anchor = enemy+Vector2i.RIGHT
	state.batch[1].spent = true
	state.batch[1].points = 4
	var model = board.Die.new()
	board.view.table.add_child(model)
	model.setup(die)
	model.position = board.view._point(center,0.113)
	board.models.append(model)
	board._choose(0)
	assert(board._inspect(home,true))
	var unit = state.units[home]
	assert("6/25" in board.detail.home_label.text)
	assert(int(board.detail.stat_labels[1].text)==unit.base_defense+1)
	assert("对手预计夺取 6 格" in state.territory_preview(die,0) and "我方"+unit.title+" 防御 -1" in state.territory_preview(die,0))
	assert(board.view.borders.size()==14)
	var key := Vector4i(home.x,home.y,0,1)
	assert(not board.view.borders.has(Vector4i(home.x,home.y,0,-1)))
	assert(board.view.tile_tints[center]==board.view.TEAMS[0])
	await shot("before")
	await board._expand()
	assert(die.spent and board.pinned)
	assert(board.view.borders.size()==14)
	assert(board.view.borders[key].material_override.albedo_color.is_equal_approx(board.view.TERRITORY_COLORS[1]))
	assert("0/25" in board.detail.home_label.text)
	assert(int(board.detail.stat_labels[1].text)==unit.base_defense)
	for cell in die.cells():
		assert(state.territory.owners[cell]==1 and board.view.tile_tints[cell]==board.view.TEAMS[1])
	assert(state.units[home]==unit)
	await shot("after")
	board.view.sync_territory(state,1)
	assert(board.view.tile_tints[center]==board.view.TEAMS[0])
	assert(board.view.borders[key].material_override.albedo_color.is_equal_approx(board.view.TERRITORY_COLORS[0]))
	board.queue_free()
	await process_frame
	print("PASS six-cell enemy overlap, continuous borders, pinned stats and mirrored colors")
	quit()
