extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var State = load("res://features/battle/duel_state.gd")
	var Bot = load("res://features/battle/opponent.gd")
	for sound in root.get_node("GameAudio").music.values():
		sound.stop()
	var args := OS.get_cmdline_user_args()
	var games := int(args[0]) if args else 60
	var start := int(args[1]) if args.size()>1 else 4100
	for difficulty in 10:
		var outcomes := [0,0,0]
		var rounds := 0
		var first := 0
		var seats := [0,0]
		var openers := {}
		var causes := {}
		for n in games:
			for seat in 2:
				seed(start+n)
				var bans = preload("res://features/battle/match_pool.gd").draw(start+n)
				var excluded: Array[int] = []
				excluded.assign(bans["召唤"])
				var player = Bot.new(excluded)
				excluded.append_array(player.party)
				var enemy = Bot.new(excluded,difficulty)
				assert(player.party.size()==2 and enemy.party.size()==2)
				assert(enemy.rank_index==difficulty)
				if difficulty==0:
					for unit in enemy.party:
						assert(Bot.Die.Monsters.ALL[unit].tier=="小怪")
				var state = State.new()
				state.bans = bans
				state.set_plan(seat,player.choose_strategy(),player.party)
				state.set_plan(1-seat,enemy.choose_strategy(),enemy.party)
				while state.winner < 0:
					var side = int(state.team!=seat)
					seed((start+n)*100+state.round_no*2+side)
					play_turn(state,player if side==0 else enemy)
					state.next_turn()
				outcomes[2 if state.winner==2 else int(state.winner!=seat)] += 1
				first += int(state.winner==0)
				seats[1-seat] += int(state.winner==1-seat)
				rounds += state.round_no
				causes[state.finish_reason] = causes.get(state.finish_reason,0)+1
				if difficulty==1:
					for team in 2:
						var id = state.summoned[team].values()[0]
						if not openers.has(id):
							openers[id] = [0,0]
						openers[id][0] += int(state.winner==team)
						openers[id][1] += 1
		print(difficulty," W/L/D ",outcomes," AI wins by seat ",seats," first ",first," rounds ",float(rounds)/(games*2)," ",causes)
		if difficulty==1:
			openers.sort()
			print("Opening W/total ",openers)
	print("PASS demo balance")
	quit()

# The bot chooses from the same centers as a human after each reveal.
func play_turn(state, bot) -> void:
	if state.has_space():
		state.prepare(bot.choose(state),bot.party)
		for die in state.batch:
			die.points = randi_range(1,6)
			die.roll_content()
		state.record_points()
		state.phase = state.Phase.UNFOLD
		for index in state.batch.size():
			var die = state.batch[index]
			if die.spent or not state.has_space():
				continue
			bot.orient(state,die)
			var changed = state.commit(die)
			assert(die.spent)
	state.begin_actions()
	for i in 30:
		var tactical = bot.tactic(state)
		if not tactical.is_empty():
			var success = state.cast(tactical) if tactical.code=="skill" else state.issue(tactical)
			assert(success)
			if state.winner >= 0:
				return
			continue
		var plan = bot.order(state)
		if plan.is_empty():
			return
		var unit = plan.unit
		if unit.anchor != plan.destination:
			var budget = state.movement_left(unit)
			var expected = state.paths(unit)[plan.destination]
			var cost = state.route_cost(unit,expected)
			var path = state.move(unit,plan.destination)
			assert(not path.is_empty() and cost <= budget and state.movement_points >= 0)
		if plan.has("target"):
			assert(plan.target in state.targets(unit,unit.anchor))
			var forecast = state.forecast(unit,unit.anchor,plan.target)
			var hit = state.strike(unit,plan.target)
			assert(hit==forecast.hit and (hit>0 or forecast.has("raw")))
		if state.winner >= 0:
			return
	assert(false,"AI failed to terminate")
