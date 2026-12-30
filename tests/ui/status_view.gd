extends SceneTree

const Status = preload("res://features/board/unit_status.gd")
const Die = preload("res://features/dice/die_result.gd")

func _initialize() -> void:
	run.call_deferred()

func shot(name: String) -> void:
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://artifacts/screenshots/game/status_"+name+".png")

func run() -> void:
	root.get_node("GameAudio").enabled = false
	var board = load("res://features/board/battlefield.tscn").instantiate()
	board.party.assign([5,3])
	root.add_child(board)
	board.set_process(false)
	var view = board.view
	var state = board.state
	state.plans.assign(["wall","wall"])
	state.round_no = 6
	view.deployment(false)
	view.center_on(Vector2i(9,10))
	var layer = view.status_layer
	for id in Die.Monsters.ALL.size():
		var probe := Die.new(0,id)
		for key in Die.Land.ALL:
			probe.terrain = key
			var effects = Status.read(probe,"",0).effects
			if Die.Land.flight_immune(key,id):
				assert(effects.is_empty())
			elif key=="fog":
				assert(effects.has("mist"))
	for kind in ["道具","Buff"]:
		var catalog: Dictionary = Die.Items.ALL if kind=="道具" else Die.Buffs.ALL
		for id in catalog:
			var drop := Die.new(4,-1)
			drop.kind = kind
			drop.key = id
			drop.title = catalog[id].title
			var actor := Die.new(0,5)
			actor.equip(drop,6)
			var effects = Status.read(actor,"",0).effects
			assert(effects.is_empty()==(id in ["reset","again"]))
			if id=="power" and kind=="Buff":
				assert(effects.has("power") and effects.has("loss"))
	var roster := []
	for spec in [[5,8,11,"lava"],[3,10,11,"grass"],[1,12,11,"storm"],[8,9,11,"fort"],
			[14,9,9,"fog"],[7,11,9,"volcano"],[2,10,9,"storm"],[4,8,9,"crag"]]:
		var c := Vector2i(spec[1],spec[2])
		var unit := Die.new(roster.size()%4,spec[0])
		unit.team = int(roster.size()>=4)
		unit.anchor = c
		unit.spent = true
		unit.hp -= 3
		state.units[c] = unit
		roster.append(unit)
		state.paint(c,state.field_tile(spec[3],c))
		state.summoned[unit.team][unit.slot] = unit.monster
		view.settle({c:true},null,unit.kind,unit.key,unit.team)
	roster[5].rooted = true
	roster[7].weakened = 2
	view.sync_land(state)
	state.begin_actions()
	board._refresh()
	var fox = roster[0]
	var piece = view.fighters[fox.anchor]
	assert(layer.statuses[piece].has("burn") and layer.statuses[piece].has("power"))
	await create_timer(.47).timeout
	await shot("enter")
	await create_timer(.6).timeout
	board._update_health()
	assert(layer.pulses.is_empty())
	await shot("overview")
	view.combat_camera(Vector2i(9,10),true,Vector2i(10,10))
	await view.motion.finished
	await create_timer(.39).timeout
	await shot("near")
	view.combat_camera(fox.anchor,false)
	await view.motion.finished
	fox.terrain = ""
	board._update_health()
	assert(not layer.statuses.has(piece))
	fox.boost = 2
	fox.terrain = "lava"
	board._update_health()
	fox.terrain = ""
	board._update_health()
	assert(layer.statuses[piece].has("power") and not layer.statuses[piece].has("burn"))
	fox.boost = 0
	board._update_health()
	assert(not layer.statuses.has(piece))
	print("PASS 420 terrain combinations, gear, mixed states, removal and idle refresh")
	board.queue_free()
	await process_frame
	quit()
