extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func shot(key: String) -> void:
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://artifacts/screenshots/game/move_"+key+".png")

func run() -> void:
	root.get_node("GameAudio").enabled = false
	var board = load("res://features/board/battlefield.tscn").instantiate()
	board.party.assign([5,7])
	board.state.rules = board.state.SoloRules.new(4)
	board.training = true
	seed(503)
	root.add_child(board)
	var state = board.state
	var view = board.view
	var origin := Vector2i(9,11)
	var stop := origin+Vector2i.RIGHT*2
	board.set_process(false)
	view.center_on(origin)
	state.round_no = 6
	view.deployment(false)
	for x in range(7,15):
		for y in range(9,13):
			var c := Vector2i(x,y)
			state.occupied[c] = "道路"
			view.settle({c:false},null,"空白","",int(y<11))
	for pair in [[origin,5],[Vector2i(10,10),7],[Vector2i(8,10),6],[Vector2i(9,9),8]]:
		var unit = board.Result.new(0,pair[1])
		unit.anchor = pair[0]
		unit.team = int(unit.anchor!=origin)
		unit.spent = true
		state.units[unit.anchor] = unit
		view.settle({unit.anchor:true},null,unit.kind,unit.key,unit.team)
		view.fighters[unit.anchor].set_health(unit.hp,unit.max_hp,unit.team)
	var drop = board.Result.new(4,-1)
	drop.kind = "道具"
	drop.key = "bow"
	drop.title = "星轨弓"
	drop.anchor = stop
	drop.spent = true
	state.loot[stop] = drop
	view.settle({stop:true},null,drop.kind,drop.key,0)
	state.movement_points = 4
	state.begin_actions()
	board.busy = false
	var unit = state.units[origin]
	board._select_fighter(unit)
	await create_timer(.5).timeout
	var hover := InputEventMouseMotion.new()
	hover.position = board._screen_point(stop)
	board._input(hover)
	assert(board.detail.visible and board.tile_detail.visible)
	assert(board.detail.position.x+board.detail.size.x*board.detail.scale.x<=view.position.x)
	assert(board.tile_detail.position.x>=view.position.x+view.size.x)
	await shot("sides")
	board.detail.rules = state.SoloRules.new(1)
	board.detail.display(unit,origin)
	board._place_detail()
	assert(board.detail.size.y<550 and board.detail.affinity.visible and board.detail.slots.is_empty())
	await shot("first_card")
	board.detail.rules = state.rules
	board.detail.display(unit,origin)
	board._place_detail()
	for cell in [Vector2i(9,9),Vector2i(8,10),Vector2i(10,10)]:
		var event := InputEventMouseMotion.new()
		event.position = board._screen_point(cell)
		board._input(event)
		var exchange = state.forecast(unit,origin,cell)
		var hits = exchange.hit
		if cell==Vector2i(8,10):
			assert(exchange.counter>0)
			assert(view.actions.badge.text.contains("反击 %d" % exchange.counter))
			await shot("counter")
		else:
			assert(exchange.counter==0)
			assert(not view.actions.badge.text.contains("反击") and not board.progress.text.contains("反击"))
		assert(view.actions.badge_cell==cell and view.actions.badge.text.contains("伤害 %d" % hits))
		assert(view.actions.badge.text.contains("×%s" % unit.multiplier(state.units[cell])))
	await shot("forecast")
	var actor = view.fighters[origin]
	var prior_status = view.status_layer.statuses.get(actor,{}).duplicate(true)
	for x in [11,12,13]:
		for y in [10,11,12]:
			state.territory.owners[Vector2i(x,y)] = 0
	var previous = board.sync.checkpoint(state)
	for wait in [0.04,.42]:
		board._action_click(stop)
		await create_timer(wait).timeout
		assert(unit.anchor==origin and state.loot.has(stop) and state.movement_points==4 and unit.gear.is_empty())
		assert(view.status_layer.trial_piece==actor)
		assert("落点" in board.detail.home_label.text and "9/25" in board.detail.home_label.text)
		assert(int(board.detail.stat_labels[1].text)==unit.defense+1)
		assert(view.status_layer.statuses.get(actor,{})==prior_status)
		await shot("preview")
		var undo := InputEventMouseButton.new()
		undo.button_index = MOUSE_BUTTON_RIGHT
		undo.pressed = true
		board._input(undo)
		assert(board.sync.checkpoint(state)==previous and board.selected_unit==unit)
		assert(view.status_layer.trial_piece==null)
		assert("主场" in board.detail.home_label.text and int(board.detail.stat_labels[1].text)==unit.defense)
		assert(view.pieces[stop].visible and view.actions.paths.has(stop))
		assert(view.fighters[origin].position.is_equal_approx(view._point(origin,.15)))
	board._action_click(stop)
	await board._action_click(stop)
	assert(unit.anchor==stop and unit.gear.size()==1 and state.movement_points==2)
	assert(view.fighters.has(stop) and not state.loot.has(stop))
	assert(view.status_layer.statuses.get(actor,{}).has("reach"))
	var ice := stop+Vector2i.RIGHT
	var end := ice+Vector2i.RIGHT
	state.paint(ice,state.field_tile("ice",ice))
	view.sync_land(state)
	board._select_fighter(unit)
	board._action_click(ice)
	assert(view.trial_end==end)
	await create_timer(.35).timeout
	board._cancel_move()
	assert(unit.anchor==stop and state.movement_points==2)
	board._action_click(ice)
	await shot("ice")
	board._click(view.actions.badge.get_rect().get_center())
	await create_timer(.2).timeout
	assert(unit.anchor==end and state.movement_points==1)
	print("PASS ice landing, cancel and floating confirm")
	print("PASS trial walk, undo, confirm, equipment and three matchup forecasts")
	board.queue_free()
	await process_frame
	quit()
