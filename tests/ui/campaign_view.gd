extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func shot(key: String) -> void:
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image.save_png("res://artifacts/screenshots/game/progress_"+key+".png")

func run() -> void:
	root.get_node("GameAudio").enabled = false
	var menu = load("res://app/bootstrap.tscn").instantiate()
	root.add_child(menu)
	var home = menu.get_node("ScreenHost/MainMenu")
	home.profile = home.Campaign.new("")
	var profile = home.profile
	await create_timer(.35).timeout
	await shot("home")
	home._adventure()
	await shot("route")
	assert(home.overlay.nodes[1].disabled)
	home.overlay.choose.emit(0)
	var draft = home.overlay
	assert(draft.lesson and draft.party==[7])
	assert(not profile.unlocked(1))
	assert(draft.level==0)
	await shot("guide")
	draft._teach(1)
	draft._teach(2)
	draft._teach(3)
	assert("×2" in draft.summary.text)
	draft._toggle(7)
	draft._toggle(9)
	assert("被克制" in draft.summary.text and "×0.5" in draft.summary.text)
	draft._toggle(9)
	draft._toggle(6)
	assert(draft.party==[6] and not draft.confirm.disabled)
	draft._toggle(6)
	draft._toggle(7)
	await shot("draft")
	draft.confirm.pressed.emit()
	var board = home.overlay
	await create_timer(2.6).timeout
	assert(board.training and board.coaching and board.profile==profile and board.party==[7])
	while board.busy:
		await process_frame
	assert(board.active==0 and board.models.size()==2)
	await shot("board")
	board.state.winner = 0
	board.state.phase = board.MatchState.Phase.FINISHED
	board._refresh()
	board._refresh()
	assert(profile.cleared==1 and profile.points==100)
	await shot("result")
	board.get_child(-1).finish("leave")
	await process_frame
	home._open_board(1)
	var second = home.overlay
	assert(second.level==1)
	second.confirm.pressed.emit()
	var battle = home.overlay
	await create_timer(2.6).timeout
	battle.caption.text = "对方半场"
	for widget in battle.hud.get_children():
		if widget is Button and "迎击" in widget.text:
			assert(not widget.get_rect().intersects(battle.caption.get_rect()))
	await shot("stage2")
	while battle.busy:
		await process_frame
	battle.state.phase = battle.state.Phase.PICK
	battle.active = -1
	battle.state.round_no = 2
	battle.begin_roll_turn()
	assert(battle.reward_panel)
	await shot("reward")
	battle._accept_reward(1,1)
	assert(battle.busy and battle.state.pending[0][1].size()==1)
	home._board_closed()
	await process_frame
	profile.cleared = 5
	home._endless()
	var endless = home.overlay
	await shot("endless")
	endless._switch_list()
	await shot("pool")
	endless._switch_list()
	endless._plan("wall")
	endless.confirm.pressed.emit()
	await create_timer(2.6).timeout
	assert(home.overlay.state.phase!=home.overlay.state.Phase.PICK and home.overlay.altar_pieces.size()==3)
	await shot("altars")
	home._board_closed()
	await process_frame
	home._summon_menu()
	var altar = home.overlay
	await shot("start")
	profile.rng.seed = 93
	altar._draw_one()
	altar._draw_one()
	assert(altar.busy and profile.points<100)
	await create_timer(1.5).timeout
	await shot("unfold")
	await create_timer(1.4).timeout
	assert(not altar.busy and altar.preview.piece and altar.draw_button.disabled)
	for missing in [3,0]:
		profile.owned.assign(range(20))
		profile.owned.erase(missing)
		profile.points = 300
		altar.refresh()
		var tier: String = profile.Catalog.ALL[missing].tier
		assert("100%" in altar.rates[tier].text,str(altar.rates[tier].text))
		altar._draw_one()
		await create_timer(2.0).timeout
		var glow = altar.preview.get_child(-1)
		assert(glow.rarity_flash and glow.tint==glow.SUMMON_TINT[tier])
		await shot("summon_"+str(missing))
		await create_timer(0.8).timeout
		assert(not altar.busy and altar.draw_button.disabled and "集齐" in altar.draw_button.text)
		altar._draw_one()
		assert(profile.points==200 and profile.owned.size()==20)

	await shot("draw")
	home._back()
	home._open_codex()
	home.overlay.select(3)
	assert(home.overlay.terrain.visible)
	await shot("terrain")
	home.overlay.select(0)
	var list = home.overlay.monsters
	for i in 20:
		list._select(i)
		assert(list.preview.piece.animator)
		for action in ["Idle","Move","Attack","Skill"]:
			list.preview.play_action(action)
		await process_frame
	list._select(2)
	await create_timer(.65).timeout
	await shot("codex")
	list.preview.play_action("Skill")
	await create_timer(.39).timeout
	await shot("skill")
	home._back()
	menu.queue_free()
	await process_frame
	await process_frame
	print("PASS guide, victory, draw, codex")
	quit()
