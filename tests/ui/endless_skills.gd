extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func shot(id: String) -> void:
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://artifacts/screenshots/game/"+id+".png")

func run() -> void:
	root.get_node("GameAudio").enabled = false
	var menu = load("res://app/bootstrap.tscn").instantiate()
	root.add_child(menu)
	var home = menu.get_node("ScreenHost/MainMenu")
	home.profile = home.Campaign.new("")
	home.profile.cleared = 5
	home.profile.trained = true
	await create_timer(.4).timeout
	home._open_board(5,false,6142)
	var draft = home.overlay
	draft._plan("fate")
	assert(draft.party.size()==3 and draft.selection.size()==3 and draft.rules.enemies.size()==3)
	assert(not draft.confirm.disabled)
	await shot("endless_party")
	draft.confirm.pressed.emit()
	var board = home.overlay
	var state = board.state
	state.preferred = board.party.find(7)
	assert(board.bot.party.size()==3 and board.faces.size()==6)
	while board.busy:
		await process_frame
	assert(state.batch.size()==2 and state.batch[1].monster==-1)
	for i in 2:
		state.batch[i].anchor = state.centers()[0]
		await board._expand()
	var actor = state.units.values()[0]
	assert(actor.key=="briar_hare")
	state.paint(actor.anchor,state.field_tile("volcano",actor.anchor),false)
	actor.terrain = state.land_at(actor.anchor)
	board.view.sync_land(state)
	board._select_fighter(actor)
	assert(board.tile_detail.visible and actor.terrain=="volcano")
	board._open_tactic(0)
	assert(board.drawer.visible and not board.tile_detail.visible and board.detail.visible)
	await shot("endless_spells")
	board.drawer.rows.get_child(4).pressed.emit()
	assert(board.drawer.page=="skill_targets" and not board.tile_detail.visible)
	board.drawer.back()
	assert(board.drawer.visible and not board.tile_detail.visible)
	board.drawer.back()
	assert(board.tile_detail.visible and board.detail.visible)
	for index in [1,3]:
		board._open_tactic(index)
		assert(board.drawer.visible and not board.tile_detail.visible and board.detail.visible)
		board.drawer.back()
		assert(board.tile_detail.visible)
	board._deselect()

	state.round_no = 2
	state.phase = state.Phase.PICK
	board.begin_roll_turn()
	assert(board.reward_panel)
	await shot("endless_items")
	home._board_closed()
	await process_frame
	for i in 64:
		var simulation = load("res://features/battle/duel_state.gd").new()
		var rules = simulation.SoloRules.new(6,i)
		simulation.configure(rules)
		assert(simulation.Tactics.linked(rules.enemy_plan,rules.enemies))
		var party: Array[int] = [6,7,8]
		for slot in [2,0,1]:
			simulation.round_no += 1
			simulation.preferred = slot
			simulation.zone_ready = false
			var picks = simulation.initial_picks()
			assert(simulation.valid_picks(picks))
			simulation.prepare(picks,party)
			var die = simulation.batch[0]
			assert(die.monster==party[slot] and simulation.batch[1].monster==-1)
			die.anchor = simulation.centers()[0]
			simulation.commit(die)
			assert(die.spent and simulation.summoned[0].has(slot))
		assert(simulation.units.size()==3 and simulation.summon_chance(0,20)==0)
		var living = simulation.units.values()
		for n in 3:
			simulation._hurt(living[n],100)
			assert(simulation.winner==(1 if n==2 else -1))
	print("PASS endless draft, HUD, equipment, 64 enemy teams, three unique summons and defeat")
	quit()
