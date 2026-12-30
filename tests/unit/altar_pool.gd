extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var State = load("res://features/battle/duel_state.gd")
	var Rules = load("res://features/battle/solo_rules.gd")
	var pool: Array = Rules.new(4,9).blessing_pool()
	assert(pool.size()==16)
	var observed := {}
	for seed_id in 80:
		var rules = Rules.new(3,seed_id)
		for offer in rules.altars.values():
			observed[offer.effect] = true
			assert(offer.next!=offer.effect)
	assert(observed.size()==14 and not observed.has("reset") and not observed.has("overload"))
	for id in pool:
		var state = State.new()
		state.configure(Rules.new(4,18))
		state.round_no = 4
		var site := Vector2i(7,7)
		var start := site+Vector2i.DOWN
		var altar: Dictionary = state.rules.altars[site]
		altar.effect = id
		var promised: String = altar.next
		var unit = state.Result.new(0,7)
		unit.anchor = start
		unit.cooldowns.fill(3)
		state.units[start] = unit
		state.occupied[start] = "道路"
		state.occupied[site] = "道路"
		state.movement_points = 3
		state.begin_actions()
		assert(state.can_claim(site) and state.paths(unit).has(site))
		assert(not state.move(unit,site).is_empty())
		assert(not state.can_claim(site) and altar.ready==8)
		if id=="again":
			unit.attacks_used = 1
			assert(state.issue(state.orders("again")[0]) and not unit.attacked)
		elif id=="reset":
			assert(unit.cooldowns.max()==0 and unit.gear.is_empty())
		else:
			assert(unit.gear.size()==1 and unit.gear[0].drop.key==id)
		for step in 7:
			state.next_turn()
			assert(not state.can_claim(site))
		state.next_turn()
		assert(state.can_claim(site) and altar.effect==promised and altar.next!=promised)
		assert(unit.gear.is_empty() and state.altar_count==[1,0])
	print("PASS all 16 blessings, instant uses, shared cooldown, advance notice, expiry")
	quit()
