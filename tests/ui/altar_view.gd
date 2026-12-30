extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func shot(key: String) -> void:
	await create_timer(0.35).timeout
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://artifacts/screenshots/game/altar_"+key+".png")

func run() -> void:
	var board = load("res://features/board/battlefield.tscn").instantiate()
	board.party.assign([6,7])
	board.difficulty = 3
	board.strategy = "wall"
	var state = board.state
	state.configure(state.SoloRules.new(4,231))
	root.add_child(board)
	board.coaching = false
	await create_timer(0.6).timeout
	var dest := Vector2i(7,7)
	assert(board.altar_pieces.size()==3)
	assert(board._inspect(dest,false) and board.detail.visible)
	await shot("locked")
	board._clear_detail()
	board.hand.hide()
	board.set_process(false)
	state.round_no = 4
	var origin := dest+Vector2i.DOWN
	var unit = board.Result.new(0,7)
	unit.anchor = origin
	unit.spent = true
	unit.hp -= 6
	state.units[origin] = unit
	state.occupied[origin] = "道路"
	state.occupied[dest] = "道路"
	board.view.settle({origin:true},null,unit.kind,unit.key,0)
	board.view.settle({dest:false},null,"空白","",0)
	for x in range(4,11):
		for y in range(5,11):
			var cell := Vector2i(x,y)
			if cell.distance_squared_to(dest)>13:
				continue
			state.occupied[cell] = "道路"
			state.territory.owners[cell] = int(y<7)
	state.movement_points = 5
	state.begin_actions()
	board.view.deployment(false)
	board._refresh()
	board._inspect(dest,true)
	assert(board.altar_pieces[dest].power==1.0)
	await shot("ready")
	board._clear_detail()
	assert(await board._move(unit,dest))
	assert(state.altar_count[0]==1 and board.altar_pieces[dest].power==0)
	board._inspect(dest,true)
	assert(board.tile_detail.visible)
	await shot("taken")
	board._clear_detail()
	state.next_turn()
	board._refresh()
	assert(board.altar_pieces[dest].power==0 and not state.can_claim(dest))
	state.next_turn()
	board._refresh()
	assert(state.rules.altars[dest].ready==8 and not state.can_claim(dest))
	state.round_no = 7
	board._refresh()
	board._inspect(dest,false)
	assert(board.altar_pieces[dest].power>0 and board.altar_pieces[dest].power<1)
	await shot("cooldown")
	var promised: String = state.rules.altars[dest].next
	state.round_no = 8
	state.rules.refresh_altars(8)
	assert(state.rules.altars[dest].effect==promised)
	board._refresh()
	assert(board.altar_pieces[dest].power==1 and state.can_claim(dest))
	state.rules = state.SoloRules.new(6,123)
	var site: Dictionary = state.rules.altars[dest]
	promised = site.next
	site.claimed = 0
	site.ready = 12
	state.rules.refresh_altars(12)
	assert(site.effect==promised and site.next!=promised)
	board.queue_free()
	await process_frame
	print("PASS altar visuals")
	quit()
