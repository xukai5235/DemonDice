extends SceneTree

var board
var side := 0
var room
var done := false

func _initialize() -> void:
	call_deferred("run")

func check_lost(reason: String) -> void:
	if not done:
		printerr("LOST ",reason)
		quit(1)

func _process(_delta: float) -> bool:
	if is_instance_valid(board) and board.encounter_panel and board.encounter_panel.button.visible and not board.encounter_panel.button.disabled:
		board.encounter_panel.button.pressed.emit()
	return false

func idle() -> void:
	await process_frame
	while board.busy or board.sync.running or board.sync.pending:
		await process_frame

func run() -> void:
	var audio = root.get_node("GameAudio")
	audio.enabled = false
	for sound in audio.music.values():
		sound.stop()
	var scene = load("res://app/bootstrap.tscn").instantiate()
	root.add_child(scene)
	var home = scene.get_node("ScreenHost/MainMenu")
	var lineup: Array[int] = [0,3]
	side = int(OS.get_cmdline_user_args().has("guest"))
	if side:
		lineup.assign([1,5])
	home._online()
	var lobby = home.overlay
	assert(lobby.host_rows.visible and not lobby.address.visible)
	for ip in ["10.0.0.2","172.16.0.1","172.31.255.254","192.168.10.1"]:
		assert(lobby.address_type(ip)==lobby.LAN,ip)
	for ip in ["100.64.0.1","100.127.255.255","fd00::1"]:
		assert(lobby.address_type(ip)==lobby.VIRTUAL)
	assert(lobby.virtual_adapter({"friendly":"ZeroTier One"}))
	lobby._validate("10.45.1.7",lobby.VIRTUAL)
	assert(not lobby.copies[lobby.VIRTUAL].disabled)
	for ip in ["127.0.0.1","169.254.1.2","::1","fe80::1","invalid","192.168.1.1:24862"]:
		assert(lobby.address_type(ip)==-1,ip)
	assert(lobby.address_type("1.1.1.1")==lobby.WAN)
	assert(lobby.address_type("2409::1")==lobby.IPV6)
	lobby._validate("192.168.0.7",lobby.WAN)
	assert(lobby.copies[lobby.WAN].disabled)
	lobby._validate("1.1.1.1",lobby.WAN)
	assert(not lobby.copies[lobby.WAN].disabled)
	print("PASS address categories")
	room = home.room
	assert(not room.valid_name("  ") and not room.valid_name("abc\ndef") and not room.valid_name("123456789"))
	lobby.nickname.text = ["青焰","赤月"][side]
	room.status.connect(func(msg): print(msg))
	if side:
		lobby._switch()
		assert(not lobby.host_rows.visible and lobby.address.visible)
		lobby.address.text = "::1" if "v6" in OS.get_cmdline_user_args() else "127.0.0.1"
	assert(lobby.draft==null)
	if side and "retry" in OS.get_cmdline_user_args():
		lobby.password.text = "not-correct"
		lobby._go()
		var why = await room.lost
		print("REJECT ",why)
		assert(room.phase=="idle")
		OS.delay_msec(100)
	lobby.password.text = "test-only"
	lobby._go()
	print("start ",room.phase)
	room.lost.connect(check_lost)
	while room.phase!="room":
		await process_frame
	assert(room.nicknames==["青焰","赤月"] and lobby.hall.visible and not lobby.draft)
	lobby.ready_button.pressed.emit()
	assert(room.ready_flags[side] and lobby.ready_button.disabled)
	while room.phase!="draft" or not lobby.draft:
		await process_frame
	var draft = lobby.draft
	assert(draft.party.is_empty() and draft.confirm.disabled)
	lineup.clear()
	for id in draft.cards:
		if not draft.cards[id].disabled and lineup.size()<2:
			draft.cards[id].pressed.emit()
			lineup.append(id)
	assert(lineup.size()==2 and draft.cards.size()==20)
	assert(draft.confirm.disabled)
	draft.plans["fate"].pressed.emit()
	assert(not draft.confirm.disabled)
	draft.confirm.pressed.emit()
	while room.phase!="guess":
		await process_frame
	draft.moves[0].pressed.emit()
	while room.phase!="reveal":
		await process_frame
	assert(room.first_team==-1 and draft.revealed[0].text=="石头" and draft.revealed[1].text=="石头")
	draft.acknowledge.pressed.emit()
	while room.guess_round==1:
		await process_frame
	assert(room.last_draw=="石头" and room.phase=="guess")
	var first := int("guest_first" in OS.get_cmdline_user_args())
	draft.moves[int(side!=first)].pressed.emit()
	while room.phase!="reveal":
		await process_frame
	assert(room.first_team==first and draft.revealed[0].text!=draft.revealed[1].text)
	draft.acknowledge.pressed.emit()
	while room.phase!="playing":
		await process_frame
	board = home.overlay
	print("online ",side)
	await idle()
	var state = board.state
	assert(state.first_team==first and room.first_team==first and board.party==lineup)
	print("PASS draft, tie, first ",first)
	var view = board.view
	assert((view.pan.z > 0) == (side == first))
	assert(view._point(view.CORES[side]).z>0 and view._point(view.CORES[1-side]).z<0)
	for x in view.GRID.x:
		for y in view.GRID.y:
			var cell := Vector2i(x,y)
			var screen = view.camera.unproject_position(view._point(cell,0.15))
			assert(view.pick_cell(screen)==cell)
	print("PASS perspective ",side)
	var rounds := 16 if "long" in OS.get_cmdline_user_args() else 2
	for round_no in range(1,rounds+1):
		while state.team!=side or state.round_no!=round_no:
			await process_frame
		await idle()
		if state.reward_open():
			assert(board.reward_panel)
			board._accept_reward(0,0 if state.reward_target(0) else 1)
			await idle()
			assert(not state.reward_open())
		print("begin ",round_no," ",room.revision)
		if side and round_no==2 and "diverge" in OS.get_cmdline_user_args():
			state.health[1] -= 1
		assert(state.phase==state.Phase.UNFOLD and board.models.size()==2)
		if side and round_no==1:
			board.pause_match()
			await create_timer(0.4,true).timeout
			board.get_child(-1).finish("resume")
		print("land ",room.revision," ",state.ordinary_rolls)
		assert(board.active==0)
		while board.active>=0:
			var idx = board.active
			board._rotate()
			board._flip()
			state.batch[idx].anchor = state.centers()[0]
			await board._expand()
			if side:
				assert(board.sync.pending)
				board._action()
				assert(board.sync.pending)
			await idle()
		assert(state.phase==state.Phase.ACTION)
		if round_no==1:
			var back = state.orders("home")[0]
			board._select_fighter(state.units[back.cell])
			board._open_tactic(3)
			assert(board.drawer.visible)
			board.drawer.rows.get_child(0).pressed.emit()
			await idle()
			assert(state.guarded(side) and state.units[back.dest].home_cooldown==3)
			print("PASS recall ",side)
		assert(state.orders("march").is_empty())
		await idle()
		for unit in state.units.values():
			if unit.team!=side:
				continue
			for dest in state.paths(unit):
				if dest!=unit.anchor:
					board._select_fighter(unit)
					var revision = room.revision
					await board._action_click(dest)
					assert(not board.sync.pending and board.intended_move==dest)
					board._cancel_move()
					assert(room.revision==revision and not board.sync.pending)
					await board._action_click(dest)
					await board._confirm_move()
					if side:
						assert(board.sync.pending and board.caption.text=="等待房主确认…")
					await idle()
					break
			var skills = state.skills(unit)
			if not skills.is_empty() and (rounds==2 or unit.key in state.SUPPORT):
				await board._execute(skills.back() if rounds==2 else skills[0])
				await idle()
		if "diverge" in OS.get_cmdline_user_args() and round_no==2:
			done = true
			board._end_player_turn()
			var reason = await room.lost
			if not side:
				assert("棋盘状态不一致" in reason)
			print("PASS divergence ",side)
			quit()
			return
		print("end ",round_no," ",room.revision)
		board._end_player_turn()
		board._end_player_turn()
		if round_no<rounds:
			await idle()
	while state.round_no<=rounds:
		await process_frame
	# Hold incoming commands while the slower peer builds the same endgame fixture.
	board.set_process(false)
	await idle()
	if rounds==16:
		assert(state.summoned[0].size()==2 and state.summoned[1].size()==2)
	print("SYNC ",room.revision," ",hash(state.occupied.keys())," ",state.units.keys()," ",state.health," ",state.movement_points," ",state.preferred)
	if "drop" in OS.get_cmdline_user_args():
		done = true
		if side:
			await room.lost
			await process_frame
			assert(home.room==null and not paused)
			print("PASS disconnect")
			quit()
			return
		OS.delay_msec(230)
	else:
		# Force the same last-hit fixture on both boards after real throws.
		var winner := int("guest_win" in OS.get_cmdline_user_args())
		state.team = winner
		state.begin_actions()
		state.health[1-winner] = 1
		var striker = board.Result.new(3,0)
		striker.team = winner
		var target = board.View.CORES[1-winner]
		for step in state.DIRECTIONS:
			if state.FIELD.has_point(target+step) and not state.units.has(target+step):
				striker.anchor = target+step
				break
		striker.spent = true
		state.units[striker.anchor] = striker
		board.view.settle({striker.anchor:true},striker.artwork(),striker.kind,striker.key,winner)
		board.set_process(true)
		if side==winner:
			board._select_fighter(striker)
			await board._action_click(target)
		while not board.result_shown:
			await process_frame
		assert(state.winner==winner and state.health[1-winner]==0)
		assert(audio.active_track==("victory" if side==winner else "defeat"))
		print("PASS finish ",side)
		var socket = room.peer
		# A peer can ready again in the same network poll as the return packet.
		var reset_flags := []
		room.room_changed.connect(func():
			if room.phase=="room" and room.match_number==2 and reset_flags.is_empty():
				reset_flags.assign(room.ready_flags))
		if side:
			await create_timer(0.4,true).timeout
		board.get_child(-1).finish("leave")
		while room.phase!="room":
			await process_frame
		lobby = home.overlay
		assert(room.peer==socket and room.match_number==2 and room.revision==0 and room.inbox.is_empty())
		assert(room.plans==["",""] and reset_flags==[false,false] and not room.ready_flags[side] and lobby.hall.visible)
		lobby.ready_button.pressed.emit()
		while room.phase!="draft" or not lobby.draft:
			await process_frame
		draft = lobby.draft
		for id in draft.cards:
			if not draft.cards[id].disabled and draft.party.size()<2:
				draft.cards[id].pressed.emit()
		draft.plans["wind"].pressed.emit()
		draft.confirm.pressed.emit()
		while room.phase!="guess":
			await process_frame
		draft.moves[int(side==first)].pressed.emit()
		while room.phase!="reveal":
			await process_frame
		draft.acknowledge.pressed.emit()
		while room.phase!="playing":
			await process_frame
		board = home.overlay
		await idle()
		assert(board.state.phase==board.state.Phase.UNFOLD and board.active==0)
		assert(room.peer==socket and room.first_team!=first and board.state.round_no==1)
		assert(board.state.summoned==[{},{}] and room.nicknames[side] in board.core_labels[side].text)
		# The two local throws can finish at different times. Keep the socket alive
		# until both clients have actually reached the deployment phase.
		room.return_to_room()
		while room.phase!="room":
			await process_frame
		assert(room.match_number==3)
		print("PASS rematch ",side)
		done = true
		OS.delay_msec(250)
	print("PASS LAN ",side)
	home._back()
	await process_frame
	quit()
