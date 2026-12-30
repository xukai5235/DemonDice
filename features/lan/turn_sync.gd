extends RefCounted

const Rules = preload("res://features/battle/duel_state.gd")
const Result = preload("res://features/dice/die_result.gd")
var running := false
var expected: Array = []
var pending: bool:
	get: return not expected.is_empty()
var extra: Array = []

# Only the host may commit a request. One reliable sequence includes both sides.
func request(board, intent: Array) -> bool:
	if board.local_side==0 or running:
		return false
	if not pending and board.state.team==1:
		expected = intent.duplicate(true)
		board.busy = true
		board._refresh()
		board.caption.text = "等待房主确认…"
		board.room.submit(intent)
	return true

func command(board, intent: Array, public_data := []) -> bool:
	if request(board,intent):
		return true
	if board.local_side==0:
		board.room.submit(intent+[public_data])
	return false

func action(choice: Dictionary) -> Array:
	return ["act",choice.code,choice.cell,choice.dest,choice.index]

func content(die: Result) -> Array:
	return [die.face,die.kind,die.key] if die.monster<0 else []

func _reveal(die: Result, data: Array) -> bool:
	if die.monster>=0:
		return data.is_empty()
	if data.size()!=3 or not data[0] is int or not data[1] is String or not data[2] is String:
		return false
	if data[0]==-1:
		die.face = -1
		die.kind = "空白"
		die.key = ""
		die.title = "仅铺路"
		return true
	var catalogs := {"场地":Result.TERRAIN,"Buff":Result.Buffs.ALL}
	if data[0] not in range(6) or not catalogs.has(data[1]) or not catalogs[data[1]].has(data[2]):
		return false
	if data[2] in die.bans.get(data[1],[]):
		return false
	die.face = data[0]
	die.kind = data[1]
	die.key = data[2]
	die.title = catalogs[die.kind][die.key].title
	return true

func publish_landing(board) -> void:
	var dice := []
	for die: Result in board.state.batch:
		dice.append([die.points,die.net_index,die.kind=="场地"])
	board.room.submit(["land",dice])

func _decode(board) -> Array:
	var msg: Array = board.room.inbox.pop_front()
	if msg[1]!=board.room.revision:
		return []
	if board.local_side==1:
		board.room.revision += 1
	return msg[2]

func _valid_roll(monster: bool, values: Array) -> bool:
	if values.size()!=3 or not values[2] is bool or (monster and values[2]) or not values[0] is int or not values[1] is int:
		return false
	if values[1] not in range(Result.NETS.size()) or (values[0]!=0 if monster else values[0] not in range(1,7)):
		return false
	return true

func _roll_values(die: Result, values: Array) -> void:
	die.points = values[0]
	die.net_index = values[1]
	die.terrain_hint = values[2]
	if die.monster<0:
		_reveal(die,[-1,"",""])

func land(board) -> bool:
	var cmd := _decode(board)
	if cmd.size()!=2 or cmd[0]!="land" or not cmd[1] is Array or cmd[1].size()!=2:
		return false
	for i in 2:
		var row: Variant = cmd[1][i]
		if not row is Array or not _valid_roll(board.state.batch[i].monster>=0,row):
			return false
	for i in 2:
		_roll_values(board.state.batch[i],cmd[1][i])
	board.state.record_points()
	return true

# Gameplay-only checksum. Do not include presentation, instance IDs or hidden rolls.
func checkpoint(state: Rules) -> int:
	var snapshot := [state.round_no,state.team,state.first_team,state.bans,state.health,state.summoned,state.last_summon,state.opening_ward,state.plans,
		state.synergies,state.time_credit,state.damage,state.kills,state.walked,state.movement_points,
		state.portal_used,state.replays,state.offered,state.encounters.sites,state.encounters.rng.state]
	for side in 2:
		for slot in 2:
			for reserved in state.pending[side].get(slot,[]):
				snapshot.append([side,slot,reserved.key])
	var cells := state.occupied.keys()
	cells.sort()
	for cell in cells:
		var tile: Result = state.ground_at(cell)
		if state.loot.has(cell):
			snapshot.append([cell,state.loot[cell].kind,state.loot[cell].key])
		snapshot.append([cell,state.territory.owners.get(cell,-1),tile.key if tile else "",tile.team if tile else -1])
	var locations := state.units.keys()
	locations.sort()
	for cell in locations:
		var unit: Result = state.units[cell]
		var gear := []
		for entry in unit.gear:
			gear.append([entry.drop.kind,entry.drop.key,entry.amount,entry.get("expires",-1)])
		snapshot.append([cell,unit.team,unit.monster,unit.hp,unit.terrain,unit.home_cooldown,unit.cooldowns,unit.recalled,
			unit.casts,unit.cast_this_turn,unit.steps_taken,unit.attacks_used,unit.banked,
			unit.shield,unit.guard,unit.boost,unit.surge,unit.free_steps,unit.haste_cap,
			unit.forged,unit.rooted,unit.sealed_skill,unit.weakened,unit.personal,unit.burning,unit.scratched,unit.altar,unit.extra_cast,gear])
	for cell: Vector2i in state.exchanges:
		snapshot.append([cell,state.exchanges[cell].anchor])
	return hash(snapshot)

func _valid_next_slot(state: Rules, slot: int) -> bool:
	if state.team!=state.first_team and state.round_no>=Rules.LIMIT:
		return slot==state.preferred
	var next_round := state.round_no+int(state.team!=state.first_team)
	var used := state.summoned[1-state.team]
	var chance := state.summon_chance(1-state.team,next_round)
	if slot == -1:
		return chance < 100
	return chance > 0 and slot in range(2) and not used.has(slot)

func end_turn(board) -> void:
	var state: Rules = board.state
	if board.busy or state.phase!=Rules.Phase.ACTION or state.winner>=0:
		return
	if not running and state.team!=board.local_side:
		return
	var intent := ["end",checkpoint(state)]
	if request(board,intent):
		return
	board._deselect()
	board._handoff()
	if board.local_side==0:
		command(board,intent,[state.preferred])
	else:
		state.preferred = extra[0]
	if state.winner<0:
		board.throw_origin.rotation.y = PI if state.team!=board.local_side else 0.0
		board.view.deployment(state.deploying())
		var mine: bool = state.team==board.local_side
		var label := "我方回合" if mine else "好友回合"
		board._banner(label,board.Frame.JADE if mine else board.Frame.ROSE)
		if not mine:
			board._seal(label,"等待好友投掷")
		board.begin_roll_turn()
	else:
		board._refresh()

func receive(board) -> void:
	running = true
	var cmd := _decode(board)
	var ok: bool = await _apply(board,cmd)
	if not is_instance_valid(board):
		return
	running = false
	if not ok:
		board.room.fail("行动与当前回合不匹配，请重新开房。")

func _apply(board, cmd: Array) -> bool:
	var state: Rules = board.state
	var guest: bool = board.local_side==1
	if state.winner>=0 or (not guest and state.team!=1) or cmd.is_empty() or not cmd[0] is String:
		return false
	if guest:
		if cmd.size()<2 or not cmd.back() is Array or (state.team==1 and not pending):
			return false
		extra = cmd.pop_back()
		if pending and cmd!=expected:
			return false
		expected.clear()
		board.busy = false
	if state.reward_open() and cmd[0]!="equip":
		return false
	match cmd[0]:
		"equip":
			if cmd.size()!=3 or not cmd[1] is int or not cmd[2] is int:
				return false
			return board._accept_reward(cmd[1],cmd[2])
		"unfold":
			if state.phase!=Rules.Phase.UNFOLD or cmd.size()!=5 or not cmd[1] is int or cmd[1] not in range(state.batch.size()) or not cmd[2] is Vector2i or not cmd[3] is int or cmd[3] not in range(4) or not cmd[4] is bool:
				return false
			var die: Result = state.batch[cmd[1]]
			var previous := die.anchor
			die.anchor = cmd[2]
			if not state.reason(die).is_empty() or (guest and not _reveal(die,extra)):
				die.anchor = previous
				return false
			die.turns = cmd[3]
			die.flipped = cmd[4]
			board.active = cmd[1]
			await board._expand()
		"act":
			if cmd.size()!=5 or not cmd[1] is String or not cmd[2] is Vector2i or not cmd[3] is Vector2i or not cmd[4] is int:
				return false
			var options: Array
			if state.phase!=Rules.Phase.ACTION:
				return false
			if cmd[1]=="skill":
				options = state.skills(state.units.get(cmd[2]))
			else:
				options = state.orders(cmd[1])
			for choice in options:
				if action(choice)!=cmd:
					continue
				await board._execute(choice)
				return true
			return false
		"move","attack":
			if cmd.size()!=3 or not cmd[1] is Vector2i or not cmd[2] is Vector2i or not state.field.has_point(cmd[2]):
				return false
			var actor: Result = state.units.get(cmd[1])
			if not state.can_act(actor):
				return false
			board._deselect()
			if cmd[0]=="move":
				if not await board._move(actor,cmd[2]):
					return false
			else:
				if cmd[2] not in state.targets(actor,actor.anchor):
					return false
				await board._attack(actor,cmd[2])
			if state.team==board.local_side and state.can_act(actor):
				board._select_fighter(actor)
			else:
				board._refresh()
		"end":
			if cmd.size()!=2 or not cmd[1] is int or state.phase!=Rules.Phase.ACTION or (guest and (extra.size()!=1 or not extra[0] is int or not _valid_next_slot(state,extra[0]))):
				return false
			if cmd[1]!=checkpoint(state):
				board.room.fail("双方棋盘状态不一致，已停止本局。")
				return false
			end_turn(board)
		_:
			return false
	return true
