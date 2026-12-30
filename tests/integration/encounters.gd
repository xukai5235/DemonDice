extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func shot(name: String) -> void:
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://artifacts/screenshots/game/event_"+name+".png")

func equip(unit, id: String) -> void:
	var item = unit.get_script().new(2,-1)
	item.kind = "道具"
	item.key = id
	item.title = unit.Items.ALL[id].title
	assert(not unit.equip(item,1).is_empty())

func run() -> void:
	root.get_node("GameAudio").enabled = false
	var board = load("res://features/board/battlefield.tscn").instantiate()
	var state = board.state
	board.difficulty = 2
	board.party.assign([6,7])
	state.configure(state.SoloRules.new(3,231))
	root.add_child(board)
	board.set_process(false)
	var e = state.encounters
	print("MAX ",e.strongest," DICE ",e.dice_count)
	var catalog = board.Result.Items
	var events := {}
	for pool in catalog.SITE_POOLS.values():
		for id in pool:
			assert(id in catalog.EVENTS)
			events[id] = true
	assert(events.size()==10)
	for group in state.SoloRules.FULL:
		assert(group.size()>=4)
		for id in group:
			assert(id not in events and id in catalog.ALL)
	for id in events:
		assert(ResourceLoader.exists("res://assets/items/"+id+".png"))
		var actor = board.Result.new(0,6)
		equip(actor,id)
		var mate = catalog.sources(catalog.EVENTS[id].pair[0])[0]
		assert(mate not in events)
		equip(actor,mate)
		assert(actor.paired(id))
		match id:
			"lens":
				var trial = board.MatchState.new()
				trial.opening_ward = false
				var core = trial.cores[1]
				assert(trial.forecast(actor,core+Vector2i.DOWN*3,core).hit==trial.forecast(actor,core+Vector2i.DOWN*2,core).hit+4)
			"shell":
				var trial = board.MatchState.new()
				var attacker = board.Result.new(0,7)
				attacker.team = 1
				trial._impact_hit(attacker,actor,1)
				assert(attacker.hp==attacker.max_hp-1)
			"dew":
				actor.hp = 1
				assert(actor.end_life()==actor.regeneration()+5)
			"herb":
				actor.terrain = "high"
				assert(actor.end_life()==actor.regeneration()+4)
			"heart":
				actor.home_cell = Vector2i.ONE
				actor.anchor = Vector2i.ZERO
				assert(actor.repair()==actor.bonus("repair")+actor.specialty("mend")+4)
			"feather":
				assert(actor.move_cap(4)==6)
			"honey":
				var trial = board.MatchState.new()
				trial.units[actor.anchor] = actor
				trial.next_turn()
				assert(actor.shield==4)
			"charm":
				var trial = board.MatchState.new()
				trial.opening_ward = false
				var core = trial.cores[1]
				assert(trial.forecast(actor,actor.anchor,core,2).hit==trial.forecast(actor,actor.anchor,core,0).hit+4)
			"wing":
				var trial = board.MatchState.new()
				actor.hp = 1
				var target = board.Result.new(0,7)
				target.team = 1
				trial._impact_hit(actor,target,100)
				assert(actor.free_steps==2 and actor.hp==3)
	var origin := Vector2i(5,8)
	var dest := Vector2i(6,8)
	state.round_no = 6
	state.begin_actions()
	state.movement_points = 5
	var unit = board.Result.new(0,7)
	unit.anchor = origin
	unit.spent = true
	state.units[origin] = unit
	state.occupied[origin] = "道路"
	board.view.settle({origin:true},null,unit.kind,unit.key,0)
	board.view.deployment(false)
	for cell in state.throw_cells():
		assert(state.distance(cell,origin)<=3)
	assert(not state.can_land(origin+Vector2i(2,2)))
	for land in unit.Items.SITE_POOLS:
		var tile = state.field_tile(land,dest)
		state.paint(dest,tile,false)
		var seen := {}
		for i in 100:
			e.sites.clear()
			e.spawn(state,tile,tile.terrain_cells)
			if e.sites.has(dest):
				assert(e.sites[dest] in unit.Items.SITE_POOLS[land])
				seen[e.sites[dest]] = true
		assert(seen.size()==unit.Items.SITE_POOLS[land].size())
	state.paint(dest,state.field_tile("forest",dest),false)
	e.sites[dest] = "wine"
	assert(state.paths(unit).has(dest) and e.sites.has(dest) and e.last.is_empty())
	board.view.sync_land(state)
	equip(unit,"stone")
	board._refresh()
	await create_timer(.6).timeout
	await shot("map")
	board._move(unit,dest)
	while not board.encounter_panel:
		await process_frame
	var panel = board.encounter_panel
	assert(not e.last.has("rolls") and unit.gear.size()==1)
	await shot("story")
	panel.button.pressed.emit()
	while panel.button.disabled:
		await process_frame
	await shot("result")
	panel.button.pressed.emit()
	assert(e.sites.is_empty() and e.last.rolls.size()==e.dice_count)
	assert(e.last.success==(e.last.total<e.last.threshold))
	assert(not e.resolve(unit,"wine",[5,3,1,4],[3,3,3,4],6).success)
	assert(e.resolve(unit,"wine",[5,3,1,4],[3,3,3,3],6).paired)
	var foe = board.Result.new(1,8)
	foe.team = 1
	foe.anchor = dest+Vector2i.UP
	state.units[foe.anchor] = foe
	var first = state.forecast(unit,dest,foe.anchor)
	state.strike(unit,foe.anchor)
	assert(foe.burning==2)
	assert(state.forecast(unit,dest,foe.anchor).raw>first.raw)
	for pair in [["bow","lens"],["mail","shell"]]:
		var actor = board.Result.new(0,6)
		equip(actor,pair[0])
		equip(actor,"stone")
		assert(e.resolve(actor,pair[1],[5,3,1,4],[3,3,3,3],6).paired)
		assert(actor.gear.size()==2 and actor.gear[0].drop.key==pair[0])
	board.queue_free()
	await process_frame
	var menu = load("res://app/bootstrap.tscn").instantiate()
	root.add_child(menu)
	var home = menu.get_node("ScreenHost/MainMenu")
	home._open_codex()
	home.overlay.select(1)
	var guide = home.overlay.guide
	guide._filter("事件道具")
	assert(guide.cards.size()==10)
	guide._select("wine")
	await shot("catalog")
	guide._filter("系统选择")
	assert(guide.cards.size()==14)
	menu.queue_free()
	await process_frame
	print("PASS terrain pools, trigger, strict roll, limited slots, combo")
	quit()
