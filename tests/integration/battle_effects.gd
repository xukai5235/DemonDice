extends SceneTree

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	root.get_node("GameAudio").enabled = false
	for player in root.get_node("GameAudio").music.values():
		player.stop()
	var State = load("res://features/battle/match_state.gd")
	var Die = load("res://features/dice/die_result.gd")
	var Bot = load("res://features/battle/opponent.gd")
	var menu = load("res://features/main_menu/main_menu.gd")
	assert(menu.can_instantiate())
	for sound in ["slash","bolt","strike","equip","absorb"]:
		assert(root.get_node("GameAudio").effects[sound].get_length() > 0)
	_check_catalog_balance(Die,State,Bot)
	_check_movement(Die,State,Bot)
	_check_expansion(Die,State)
	_check_pieces(Die)
	var guide = load("res://features/item_codex/field_guide.gd").new()
	root.add_child(guide)
	for id in Die.Items.ALL:
		guide._select(id)
	guide.select_section(true)
	for id in Die.Buffs.ALL:
		guide._select(id)
	guide.queue_free()
	var sample: Array[int] = [0,3,4,6]
	assert(not Die.Monsters.fits(sample,3,1))
	assert(not Die.Monsters.fits(sample,3,5))
	assert(Die.Monsters.fits(sample,0,1))
	assert(Die.Monsters.fits(sample,1,5))
	for element in Die.Monsters.STRONG_AGAINST:
		var prey = Die.Monsters.STRONG_AGAINST[element]
		assert(Die.Monsters.matchup(element,prey) == 2.0)
		assert(Die.Monsters.matchup(prey,element) == 0.5)
		assert(Die.Monsters.matchup(element,element) == 1.0)
	for attempt in 32:
		var party = Bot.new(sample).party
		assert(party.size() == 2)
		var opening = State.new()
		if attempt % 2:
			opening.next_turn()
		var previous = opening.preferred
		opening.avoid_previous_opener(party,Die.Monsters.ALL[party[previous]].id)
		assert(opening.preferred != previous and opening.preferred >= 0)
		assert(opening.valid_picks(opening.initial_picks()))
		opening.prepare(opening.initial_picks(),party)
		assert(opening.batch[0].monster == party[opening.preferred])
		for i in party.size():
			assert(party[i] not in sample and Die.Monsters.fits(party,i,party[i]))
	_check_land(State,Die)
	for i in Die.Monsters.ALL.size():
		var naked = Die.new(0,i)
		assert(naked.base_defense > 0)
		assert(naked.defense == naked.base_defense+naked.innate("shell"))
	var match_state = State.new()
	var bot = Bot.new()
	var ordinary: Array[int] = [2,3]
	for turn in 42:
		var picks = bot.choose(match_state)
		var due = match_state.preferred >= 0
		assert(match_state.valid_picks(picks))
		assert(match_state.valid_picks(ordinary) == (not due))
		assert((picks[0] < 2) == due)
		for slot in 2:
			var other: Array[int] = [slot,2]
			assert(match_state.valid_picks(other) == (due and slot == picks[0]))
		if due:
			var unit = Die.new(picks[0],sample[picks[0]])
			unit.team = match_state.team
			var y = 8 if unit.team == 0 else 6
			unit.anchor = Vector2i(1+match_state.summoned[unit.team].size()*3,y)
			assert(not match_state.commit(unit).is_empty())
			assert(not match_state.valid_picks(picks))
			if match_state.round_no == 1:
				match_state.begin_actions()
				match_state.movement_points = 3
				var middle = Vector2i(1,7)
				match_state.occupied[middle] = "道路"
				assert(match_state.move(unit,middle).is_empty())
				assert(match_state.move(unit,Vector2i(2,y)).size() == 1)
				assert(match_state.attack_radius(unit,unit.anchor) == unit.reach)
		match_state.next_turn()
	assert(match_state.units.size() == 4)
	# A fallen opener cannot return even when both slots are empty.
	var duel = State.new()
	var first = Die.new(duel.preferred,0)
	first.anchor = Vector2i(5,8)
	first.hp = 1
	assert(not duel.commit(first).is_empty())
	duel.next_turn()
	var ranged = Die.new(duel.preferred,1)
	ranged.team = 1
	ranged.anchor = Vector2i(5,6)
	assert(not duel.commit(ranged).is_empty())
	duel.begin_actions()
	assert(duel.strike(ranged,first.anchor) == 1 and not duel.units.has(first.anchor))
	var used := [first.slot]
	while duel.round_no < 21:
		duel.next_turn()
		if duel.team != 0 or not duel.summon_round() or duel.round_no >= 21:
			continue
		assert(duel.preferred not in used and duel.preferred >= 0)
		var next = Die.new(duel.preferred,[3,4,6][used.size()-1])
		next.anchor = first.anchor
		assert(not duel.commit(next).is_empty())
		used.append(next.slot)
		duel.units.erase(next.anchor)
	assert(used.size() == 2 and duel.preferred == -1 and duel.valid_picks(ordinary))
	var state = State.new()
	state.round_no = 6
	var actor = Die.new(0,0)
	actor.anchor = Vector2i(0,4)
	state.units[actor.anchor] = actor
	state.begin_actions()
	state.movement_points = 5
	var x = 0
	for id in ["bow","stone","power","armor","mail","volcano","grass"]:
		x += 1
		if x == 4:
			state.next_turn()
			state.next_turn()
			state.movement_points = 5
			state.begin_actions()
		var drop = Die.new(4,-1)
		drop.key = id
		drop.kind = "场地" if id in Die.TERRAIN else ("道具" if id in Die.Items.ALL else "Buff")
		drop.spent = true
		state.occupied[Vector2i(x,4)] = drop if drop.kind=="场地" else "道路"
		if drop.kind!="场地":
			state.loot[Vector2i(x,4)] = drop
		assert(state.move(actor,Vector2i(x,4)).size() == 1)
		if x == 6:
			assert(actor.attack == 15)
	assert(actor.attack == 15 and actor.reach == 3 and actor.gear.size() == 4)
	assert(state.occupied[Vector2i(1,4)] is String)
	assert(not state.loot.has(Vector2i(4,4)) and state.loot.has(Vector2i(5,4)))
	var piece = load("res://features/board/table_piece.gd").new()
	var detail = load("res://features/board/piece_detail.gd").new()
	root.add_child(piece)
	root.add_child(detail)
	actor.spent = true
	piece.show_gear(actor.gear)
	assert(piece.get_child_count() == 4)
	detail.display(actor,actor.anchor,state.round_no,state.team)
	assert(detail.stats.visible and not detail.body.get_parent().visible)
	assert(detail.affinity.visible and detail.affinity.text == Die.Monsters.affinity("火"))
	assert(detail.slots.size() == 4)
	assert("常驻" in detail.slots[0].tooltip_text and "常驻" in detail.slots[1].tooltip_text)
	assert("剩余" in detail.slots[2].tooltip_text)
	var empty = Die.new(1,1)
	empty.spent = true
	detail.display(empty,Vector2i.ZERO)
	assert(detail.slots.size() == 4 and "自动吸收" in detail.slots[2].tooltip_text)
	detail.display(actor.gear[0].drop,actor.anchor)
	assert(not detail.stats.visible and detail.body.get_parent().visible)
	assert(not detail.affinity.visible)
	piece.queue_free()
	detail.queue_free()
	actor.hp = 10
	state.next_turn()
	assert(actor.hp == 10)
	state.next_turn()
	assert(actor.bonus("divine")==1 and actor.bonus("rage")==0)
	actor.consume_buff("armor")
	assert(actor.gear.size() == 2 and actor.reach == 3 and actor.count_kind("Buff") == 0)
	state.movement_points = 10
	state.begin_actions()
	var road = Vector2i(8,4)
	state.occupied[road] = "道路"
	assert(state.move(actor,road).size() == 1 and actor.terrain.is_empty())
	var combo = Die.new(4,-1)
	combo.key = "combo"
	combo.kind = "Buff"
	state.occupied[Vector2i(9,4)] = "道路"
	state.loot[Vector2i(9,4)] = combo
	assert(state.move(actor,Vector2i(9,4)).size() == 1)
	var defender = Die.new(0,2)
	defender.team = 1
	defender.anchor = Vector2i(10,4)
	state.units[defender.anchor] = defender
	state.occupied[defender.anchor] = "道路"
	var armor = Die.new(5,-1)
	armor.kind = "道具"
	armor.key = "mail"
	defender.equip(armor,state.round_no)
	assert(defender.damage_against(actor,8) == 12)
	var exchange = state.forecast(actor,actor.anchor,defender.anchor)
	assert(exchange.hit == 2 and exchange.counter == actor.hp)
	assert(state.strike(actor,defender.anchor) == 2)
	assert(actor.hp == 0 and not state.units.has(actor.anchor))
	assert(state.strike(actor,defender.anchor) == 0)
	assert(defender.attacks_used == 0)
	_check_combat(State,Die)
	var layer = load("res://features/board/action_overlay.gd").new()
	root.add_child(layer)
	var start = Vector2i(4,4)
	var step = Vector2i(4,5)
	var blocked = Vector2i(4,6)
	var enemies: Array[Vector2i] = [Vector2i(3,4)]
	layer.present(start,{start:[],step:[step],blocked:[step,blocked]},1,enemies,1,Die.BOARD_SIZE,Vector2(40,40),65.0)
	layer.focus_cell(step)
	assert(layer.paths.size() == 1 and layer.paths[step].size() == 1)
	assert(layer.targets == enemies)
	await process_frame
	await process_frame
	layer.clear()
	assert(not layer.visible and layer.paths.is_empty() and layer.targets.is_empty())
	layer.queue_free()
	print("PASS battle effects")
	quit()

func _check_land(state_type, die_type) -> void:
	var model = load("res://features/board/table_piece.gd")
	for id in die_type.TERRAIN:
		var board = state_type.new()
		board.round_no = 4
		var tile = die_type.new(4,-1)
		tile.kind = "场地"
		tile.key = id
		tile.face = 0
		tile.anchor = Vector2i(5,5)
		board.commit(tile)
		var expected := 4 if id in die_type.Land.ELEMENTS else 3
		if id in die_type.Land.SPECIAL:
			expected = 2 if id=="gate" else 1
		assert(tile.terrain_cells.size()==expected)
		for cell in tile.terrain_cells:
			assert(board.land_at(cell)==id)
		if id=="gate":
			assert(tile.terrain_cells[0].distance_squared_to(tile.terrain_cells[1])==9)
		else:
			assert(board.land_at(tile.anchor)==id)
		assert(not die_type.Land.describe(id).is_empty())
		assert(tile.artwork() != null)
		var piece = model.new()
		root.add_child(piece)
		piece.build(tile.artwork(),tile.kind,id,1,0)
		piece.queue_free()
		for index in die_type.Monsters.ALL.size():
			if die_type.Monsters.flying(index):
				var changes = die_type.Land.stats(id,index)
				if id=="storm" and die_type.Monsters.ALL[index].element=="雷":
					assert(changes=={"range":1,"stun":1})
				else:
					assert(changes.is_empty())
	var fox = die_type.new(0,5)
	assert(fox.power_at("volcano") == fox.base_attack+3)
	var stag = die_type.new(1,3)
	assert(stag.terrain_stat("life","volcano")==-3)
	var rhino = die_type.new(2,4)
	var cat = die_type.new(3,9)
	rhino.terrain = "crag"
	cat.terrain = "crag"
	assert(rhino.defense == 6 and cat.defense == 1)
	assert(cat.reach_at("storm") == 2)
	var whale = die_type.new(0,2)
	assert(whale.terrain_stat("cap","storm")==-2)
	var state = state_type.new()
	state.round_no = 4
	stag.hp = 5
	rhino.hp = 2
	stag.terrain = "grass"
	rhino.terrain = "grass"
	state.units[Vector2i(2,2)] = stag
	state.units[Vector2i(3,2)] = rhino
	state.next_turn()
	assert(stag.hp == 9 and rhino.hp == 2 and rhino.defense==1)
	state.next_turn()
	assert(stag.hp == 9)
	for actor in [whale,fox]:
		var pool = state_type.new()
		pool.round_no = 4
		pool.movement_points = 5
		actor.anchor = Vector2i(4,4)
		actor.terrain = "spring"
		pool.units[actor.anchor] = actor
		var spring = die_type.new(4,-1)
		spring.kind = "场地"
		spring.key = "spring"
		pool.occupied[actor.anchor] = spring
		pool.occupied[Vector2i(4,5)] = "道路"
		pool.begin_actions()
		var budget := 5
		assert(pool.movement_left(actor)==(5 if actor==whale else 4))
		assert(pool.movement_points == budget)
		assert(pool.move(actor,Vector2i(4,5)).size() == 1 and actor.terrain == "")
		assert(pool.move(actor,Vector2i(4,4)).size() == 1)
		pool.begin_actions()
		assert(pool.movement_points == budget-2)

func _check_combat(state_type, die_type) -> void:
	var game = state_type.new()
	game.round_no = 6
	var a = die_type.new(0,4)
	var b = die_type.new(0,4)
	a.anchor = Vector2i(2,4)
	b.anchor = Vector2i(5,4)
	b.team = 1
	for fighter in [a,b]:
		game.units[fighter.anchor] = fighter
	for x in range(2,6):
		game.occupied[Vector2i(x,4)] = "道路"
	game.movement_points = 5
	game.begin_actions()
	assert(game.move(a,Vector2i(4,4)).size() == 2 and a.attack == 8)
	assert(b.anchor in game.targets(a,a.anchor))
	assert(game.strike(a,b.anchor) > 0)
	game.next_turn()
	assert(a.attack == 7)
	game.begin_actions()
	var bot = load("res://features/battle/opponent.gd").new()
	assert(bot.order(game).target == a.anchor)
	game.next_turn()
	game.begin_actions()
	var combo = die_type.new(4,-1)
	combo.kind = "Buff"
	combo.key = "combo"
	a.equip(combo,game.round_no)
	a.hp = 9
	b.hp = 9
	assert(game.strike(a,b.anchor) == 4 and a.hp == 5 and b.hp == 5)
	assert(game.strike(a,b.anchor) == 4 and a.hp == 1 and b.hp == 1)
	assert(b.attacks_used == 0 and game.strike(a,b.anchor) == 0)
	game.next_turn()
	game.begin_actions()
	assert(game.strike(b,a.anchor) == 1 and b.hp == 1)
	assert(not game.units.has(a.anchor))

	var duel = state_type.new()
	duel.round_no = 7
	var griffin = die_type.new(0,1)
	var whale = die_type.new(0,2)
	whale.team = 1
	griffin.anchor = Vector2i(1,5)
	whale.anchor = Vector2i(4,5)
	duel.units[griffin.anchor] = griffin
	duel.units[whale.anchor] = whale
	duel.begin_actions()
	var shot = duel.forecast(griffin,griffin.anchor,whale.anchor)
	assert(shot.hit == 6 and shot.counter == 0)
	assert(duel.strike(griffin,whale.anchor) == 6 and griffin.hp == griffin.max_hp)
	var dragon = die_type.new(1,0)
	dragon.anchor = duel.View.CORES[1]+Vector2i.DOWN
	duel.units[dragon.anchor] = dragon
	assert(duel.strike(dragon,duel.View.CORES[1]) == 5 and dragon.hp == dragon.max_hp)
	var fox = die_type.new(0,5)
	var turtle = die_type.new(1,8)
	assert(turtle.defense == 4 and fox.damage_against(turtle,5) == 3)
	var storm = state_type.new()
	storm.round_no = 4
	storm.begin_actions()
	fox.anchor = Vector2i(1,6)
	var guard = die_type.new(0,9)
	guard.anchor = Vector2i(3,6)
	guard.team = 1
	storm.units[guard.anchor] = guard
	storm.units[fox.anchor] = fox
	assert(storm.forecast(fox,fox.anchor,guard.anchor).counter == 0)
	guard.terrain = "storm"
	assert(storm.forecast(fox,fox.anchor,guard.anchor).counter == 6)
	assert(storm.strike(fox,guard.anchor) == 5 and fox.hp == fox.max_hp-6)
	var support = state_type.new()
	support.round_no = 4
	support.health[0] = 36
	var stag = die_type.new(0,3)
	var rabbit = die_type.new(1,7)
	var sprite = die_type.new(2,6)
	var cat = die_type.new(3,9)
	for ally in [stag,rabbit,sprite,cat]:
		ally.anchor = Vector2i(ally.slot,8)
		support.units[ally.anchor] = ally
	rabbit.hp = 4
	cat.hp = 4
	support.movement_points = 3
	support.begin_actions()
	assert(support.movement_points == 4)
	support.next_turn()
	assert(rabbit.hp == 8 and cat.hp == 4 and support.health[0] == 37)

func _check_expansion(die_type, state_type) -> void:
	assert(die_type.NETS.size() == 11)
	var bot = load("res://features/battle/opponent.gd").new()
	var match_state = state_type.new()
	match_state.team = 1
	var die = die_type.new(4,-1)
	var stage = load("res://features/dice/roll_stage.gd").new()
	root.add_child(stage)
	stage.setup(die)
	for net in 11:
		die.net_index = net
		die.anchor = Vector2i(7,3)
		bot.orient(match_state,die)
		assert(die.net_index == net)
		for flip in [false,true]:
			die.flipped = flip
			for turn in 4:
				die.turns = turn
				stage.align_to(true)
				var used := {}
				for plate in stage.plates:
					assert(plate >= 0 and not used.has(plate))
					used[plate] = true
					var leaf = stage.leaves[plate]
					assert(leaf.position.is_equal_approx(Vector3.UP*0.5-leaf.basis.y*0.5))
				assert(used.size() == 6)
				stage._folding(1.0)
				for i in 6:
					var offset = die.offsets()[i]
					var center = stage.basis*stage.leaves[stage.plates[i]].position
					assert(center.is_equal_approx(Vector3(offset.x,0,offset.y)))
	stage.queue_free()
	assert(die_type.Monsters.ALL.size() == 20 and die_type.Buffs.ALL.size() == 16)
	var codex = load("res://features/monster_codex/monster_codex.gd").new()
	root.add_child(codex)
	var lab = load("res://features/monster_lab/monster_lab.gd").new()
	root.add_child(lab)
	var ordered = die_type.Monsters.strength_order()
	assert(ordered.size() == 20)
	var last := 99999
	for rank in ordered.size():
		var index = ordered[rank]
		var sample = die_type.new(0,index)
		var score: int = sample.max_hp*100+sample.base_attack+sample.base_defense
		assert(score <= last)
		last = score
		assert(codex.cards[index].position == Vector2(4+rank%5*188,8+floori(rank/5.0)*279))
		assert(lab.cards[index].position == Vector2(5+rank%5*133,6+floori(rank/5.0)*246))
	for i in 20:
		codex._select(i)
		lab._pick(i)
		assert(die_type.new(0,i).artwork() != null)
	codex.queue_free()
	lab.queue_free()
	var detail = load("res://features/board/piece_detail.gd").new()
	root.add_child(detail)
	for key in die_type.Buffs.ALL:
		var drop = die_type.new(4,-1)
		drop.kind = "Buff"
		drop.key = key
		drop.spent = true
		assert(drop.artwork() != null)
		detail.display(drop,Vector2i.ZERO)
		var tome = die_type.new(0,17)
		var slot = tome.equip(drop,4)
		if die_type.Buffs.ALL[key].duration:
			assert(slot.duration == die_type.Buffs.ALL[key].duration+1 and tome.bonus(slot.effect)>0)
		else:
			assert(slot.is_empty())
	detail.queue_free()
	var board = state_type.new()
	board.round_no = 7
	var samurai = die_type.new(0,12)
	var ship = die_type.new(0,13)
	ship.team = 1
	samurai.anchor = Vector2i(4,4)
	ship.anchor = Vector2i(5,4)
	board.units[samurai.anchor] = samurai
	board.units[ship.anchor] = ship
	board.begin_actions()
	assert(board.forecast(samurai,samurai.anchor,ship.anchor).counter > 0)
	samurai.steps_taken = 3
	assert(board.forecast(samurai,samurai.anchor,ship.anchor).counter == 0)
	var clock = die_type.new(1,18)
	clock.anchor = Vector2i(1,3)
	board.units[clock.anchor] = clock
	board.movement_points = 6
	board.next_turn()
	board.next_turn()
	board.begin_actions()
	assert(board.movement_points == 3 and clock.banked == 0)

func _check_pieces(die_type) -> void:
	var board = load("res://features/board/battlefield.tscn").instantiate()
	board.party.assign([0,3])
	root.add_child(board)
	var view = board.view
	assert(view.core_sprites.size() == 2)
	var pieces = [die_type.new(0,0)]
	for pair in [["道具","bow"],["Buff","armor"],["场地","volcano"]]:
		var die = die_type.new(4,-1)
		die.kind = pair[0]
		die.key = pair[1]
		pieces.append(die)
	for i in pieces.size():
		var die = pieces[i]
		var cell := Vector2i(5+i,4)
		view.settle({cell:true},die.artwork(),die.kind,die.key,0)
		var piece = view.fighters[cell] if i == 0 else view.pieces[cell]
		assert(piece.foot.get_child_count() >= (1 if i==3 else 5))
		assert(piece.foot.visible and piece.foot.rotation.x < -0.5)
		if i == 0:
			piece.set_health(die.hp,die.max_hp,0)
			var bar = piece.health_bar
			assert(bar.position.y > piece.crown.position.y)
			piece.set_health(1,die.max_hp,0)
			assert(piece.health_bar == bar and piece.shown_hp == 1)
		if i == 0:
			assert(piece.animator and piece.animator.has_animation("Attack"))
		elif i < 3:
			assert(piece.crown.get_child(0).mesh.get_aabb().size.y > 0.15)
	view._camera(1.0,Vector3.ZERO)
	for piece in view.pieces.values()+view.fighters.values()+view.core_sprites.values():
		assert(piece.foot.visible and is_zero_approx(piece.foot.rotation.x))
	view._camera(0.0,Vector3.ZERO)
	for piece in view.pieces.values()+view.fighters.values()+view.core_sprites.values():
		assert(piece.foot.visible and piece.foot.rotation.x < -0.5)
	board.queue_free()

func _check_movement(die_type, state_type, bot_type) -> void:
	var state = state_type.new()
	state.round_no = 6
	for sample in [[[1,1],2],[[2,3],5],[[3,5],8],[[2,3,4],9],[[6,6],12],[[6,6,6],18]]:
		state.batch.clear()
		if sample[0].size() == 2:
			state.batch.append(die_type.new(0,0))
		for value in sample[0]:
			var die = die_type.new(4,-1)
			die.points = value
			state.batch.append(die)
		state.record_points()
		assert(state.ordinary_rolls == sample[0] and state.movement_points == sample[1])
	var leader = die_type.new(0,0)
	var ally = die_type.new(1,3)
	leader.anchor = Vector2i(1,5)
	ally.anchor = Vector2i(8,5)
	var haste = die_type.new(4,-1)
	haste.kind = "Buff"
	haste.key = "haste"
	leader.equip(haste,state.round_no)
	for unit in [leader,ally]:
		state.units[unit.anchor] = unit
	for x in 12:
		state.occupied[Vector2i(x,5)] = "道路"
	state.begin_actions()
	assert(state.movement_points == 18 and state.movement_left(leader)==7)
	assert(state.move(leader,Vector2i(3,5)).size()==2)
	assert(state.movement_left(leader)==5 and state.movement_points==18)
	assert(state.move(leader,Vector2i(5,5)).size()==2)
	assert(state.movement_left(leader)==3 and state.movement_points==17)
	assert(state.move(ally,Vector2i(11,5)).size()==3)
	assert(state.movement_points==14)
	for turn in 4:
		state.next_turn()
	state.team = 1
	leader.team = 1
	for y in range(6,14):
		state.occupied[Vector2i(5,y)] = "道路"
	state.movement_points = 5
	state.begin_actions()
	assert(state.movement_left(leader) == 4)
	var bot = bot_type.new()
	var order = bot.order(state)
	assert(order.unit == leader and order.destination == Vector2i(5,9))
	assert(state.move(leader,order.destination).size() == 4)
	assert(bot.order(state).is_empty())

func _check_catalog_balance(die, state_type, bot_type) -> void:
	assert(die.Items.ALL.size() == 24 and die.Items.EVENTS.size()==10)
	for id in die.Items.ALL:
		var spec = die.Items.ALL[id]
		var user = die.new(0,9)
		var drop = die.new(4,-1)
		drop.kind = "道具"
		drop.key = id
		user.equip(drop,1)
		user.expire(40)
		assert(user.bonus(spec.effect) == spec.amount and spec.amount > 0,id)
		assert(not die.Items.description(id).is_empty())
		if spec.effect in ["range","haste"]:
			assert(spec.amount <= 2)
		elif spec.effect in ["power","armor","regen"]:
			assert(spec.amount <= 3)
	for id in die.Buffs.ALL:
		var user = die.new(0,9)
		var buff = die.new(4,-1)
		buff.kind = "Buff"
		buff.key = id
		var equipped = user.equip(buff,3)
		var expiry: int = 3+die.Buffs.ALL[id].duration
		if expiry==3:
			assert(user.gear.is_empty())
			continue
		user.expire(expiry-1)
		assert(user.bonus(equipped.effect)==equipped.amount)
		user.expire(expiry)
		assert(user.gear.is_empty())
	for side in 2:
		var board = state_type.new()
		board.team = side
		board.round_no = 7
		var bot = bot_type.new()
		bot.difficulty = 2
		var attacker = die.new(0,0)
		attacker.team = side
		var core = board.View.CORES[1-side]
		attacker.anchor = core + (Vector2i.DOWN if side==0 else Vector2i.UP)
		board.units[attacker.anchor] = attacker
		board.health[1-side] = 5
		board.begin_actions()
		var plan = bot.order(board)
		assert(plan.target==core and board.strike(attacker,plan.target)==5)
		assert(board.winner==side)
