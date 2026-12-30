extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var State = load("res://features/battle/duel_state.gd")
	var Bot = load("res://features/battle/opponent.gd")
	for sound in root.get_node("GameAudio").music.values():
		sound.stop()
	var Rules = load("res://features/battle/solo_rules.gd")
	var state_check = State.new()
	state_check.configure(Rules.new(3,45))
	state_check.round_no = 4
	state_check.begin_actions()
	state_check.movement_points = 4
	var start_cell := Vector2i(3,7)
	var target := Vector2i(3,6)
	var fighter = state_check.Result.new(0,6)
	fighter.anchor = start_cell
	state_check.units[start_cell] = fighter
	state_check.occupied[start_cell] = "道路"
	state_check.occupied[target] = "道路"
	var site: Dictionary = state_check.rules.altars[target]
	site.effect = "combo"
	var promised: String = site.next
	assert(state_check.paths(fighter).has(target) and not fighter.bonus("combo"))
	assert(not state_check.move(fighter,target).is_empty())
	assert(fighter.bonus("combo")==1 and site.ready==8 and not state_check.can_claim(target))
	state_check.next_turn()
	assert(not state_check.can_claim(target))
	state_check.next_turn()
	assert(not state_check.can_claim(target) and fighter.bonus("combo")==1)
	for n in 6:
		state_check.next_turn()
	assert(not fighter.bonus("combo") and state_check.can_claim(target) and site.effect==promised)
	var boss = State.new()
	boss.configure(Rules.new(5,4))
	var enemy_boss = boss.Result.new(0,11)
	enemy_boss.team = 1
	enemy_boss.max_hp = 36
	enemy_boss.hp = 36
	var power: int = enemy_boss.base_attack
	boss._hurt(enemy_boss,18)
	assert(not boss.boss_enraged)
	boss._hurt(enemy_boss,1)
	boss._hurt(enemy_boss,1)
	assert(boss.boss_enraged and enemy_boss.base_attack==power+2 and enemy_boss.shield==4)
	var first = State.new()
	first.configure(Rules.new(1))
	first.summoned[0][0] = 6
	first._hurt(fighter,100)
	assert(first.winner==1)
	for level in range(1,7):
		var rounds := 0
		var wins := 0
		for n in 8:
			seed(6100+n)
			var rules = Rules.new(level,6100+n)
			var state = State.new()
			state.configure(rules)
			assert(state.field.size.x==[9,11,13,15,15,15][level-1])
			var items := {}
			for offer in rules.offers.values():
				for id in offer:
					assert(not items.has(id) and id in state.Result.Items.ALL)
					items[id] = true
			assert(items.size()==(0 if level==1 else 12))
			var empty: Array[int] = []
			var player = Bot.new(empty,4)
			player.party.assign([7] if level==1 else ([6,7,8] if level==6 else [6,7]))
			var enemy = Bot.new(empty,[0,2,4,7,9,6][level-1])
			enemy.party.assign(rules.enemies)
			if level>=4:
				state.set_plan(0,"wall",player.party)
				state.set_plan(1,rules.enemy_plan,enemy.party)
			while state.winner<0:
				var bot = enemy if state.team else player
				if state.reward_open():
					bot.equip(state)
					assert(not state.reward_open())
				if level==5 and state.team==1 and state.round_no==1:
					assert(state.preferred==0)
				play_turn(state,bot)
				state.next_turn()
			rounds += state.round_no
			wins += int(state.winner==0)
		print("PASS stage ",level," wins ",wins," / 8 avg rounds ",rounds/8.)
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
