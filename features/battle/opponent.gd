extends RefCounted

const MatchState = preload("res://features/battle/match_state.gd")
const Die = preload("res://features/dice/die_result.gd")
const View = preload("res://features/board/board_view.gd")
var difficulty := 1
var party: Array[int] = []
var rank_index := -1

# Campaign ranks refine the three tactical styles without changing combat stats.
func configure(level: int) -> void:
	rank_index = level
	difficulty = 0 if level<3 else (1 if level<7 else 2)


func _init(excluded: Array[int] = [], level := -1) -> void:
	var pool := range(Die.Monsters.ALL.size())
	pool.shuffle()
	if level>=0:
		configure(level)
		# Introduce elites before the first ace. The four starters cannot exhaust the small pool.
		var elites := 0
		for id in pool.duplicate():
			if id in excluded:
				continue
			var tier: String = Die.Monsters.ALL[id].tier
			if tier=="王牌" and level<3:
				pool.erase(id)
			elif tier=="精英":
				elites += 1
				if elites>level:
					pool.erase(id)
		if level>=7:
			pool.sort_custom(func(a,b): return Die.Monsters.base_health(Die.Monsters.ALL[a])>Die.Monsters.base_health(Die.Monsters.ALL[b]))
	for id in pool:
		if id not in excluded and Die.Monsters.fits(party,party.size(),id):
			party.append(id)
		if party.size() == 2:
			break

func choose(state: MatchState) -> Array[int]:
	return state.initial_picks()

# Only public geometry is scored. The hidden face and contents are never queried.
func orient(state: MatchState, die: Die) -> void:
	var centers := state.centers()
	if centers.is_empty():
		return
	var best_center: Vector2i = centers.pick_random()
	die.anchor = best_center
	if (difficulty == 0 and rank_index<=0) or (rank_index>=1 and randi_range(1,100)>mini(100,rank_index*16)):
		die.turns = randi_range(0,3)
		return
	var best := -INF
	var choice := Vector2i.ZERO
	for center in centers:
		die.anchor = center
		for mirror in 2:
			die.flipped = mirror == 1
			for i in 4:
				die.turns = i
				var value := 0.0
				for cell in die.cells():
					if not state.allowed(cell):
						value -= 6.0
						continue
					if state.occupied.has(cell):
						value += 5.0 if state.territory.owners.get(cell,-1)==1-state.team else -1.0
						continue
					value += 4.0+absi(cell.y-state.cores[state.team].y)*0.14
					for step: Vector2i in MatchState.DIRECTIONS:
						if state.occupied.has(cell+step):
							value += 1.2
				if value > best:
					best = value
					choice = Vector2i(i,mirror)
					best_center = center
	die.anchor = best_center
	die.turns = choice.x
	die.flipped = choice.y == 1

# Re-evaluate after every action, including kills which open a blocked path.
func order(state: MatchState) -> Dictionary:
	var best := 0.0
	var choice := {}
	var core: Vector2i = state.cores[1-state.team]
	for unit: Die in state.units.values():
		if not state.can_act(unit):
			continue
		var budget := state.movement_left(unit)
		var routes := state.paths(unit,true)
		var reachable := state.paths(unit)
		var advance := unit.anchor
		var shortest := INF
		for cell: Vector2i in routes:
			var steps: int = routes[cell].size()
			var land := state.land_at(cell)
			var gap := maxi(0,MatchState.distance(cell,core)-unit.reach_at(land))
			if not state.can_hit_core(unit):
				gap = state.field.size.x+state.field.size.y
				for guard: Die in state.units.values():
					if guard.team!=unit.team and guard.anchor.distance_squared_to(core)<=2:
						gap = mini(gap,maxi(0,MatchState.distance(cell,guard.anchor)-unit.reach_at(land)))
			var value_of_land := _land_score(unit,land) if difficulty > 0 else 0.0
			if rank_index>=0:
				value_of_land *= 0.4+rank_index*0.13
			var home := unit.home_bonus(cell)
			value_of_land += 0.7*(home.x+home.y)
			if cell in state.encounters.sites and cell in reachable and unit.has_slot("道具"):
				value_of_land += 7.0
			if state.can_claim(cell) and cell in reachable:
				value_of_land += 6.0
			var remaining := gap*3.0+steps-value_of_land
			if difficulty == 2 and steps < budget and state.round_no > 3:
				# Avoid stopping just outside melee range when an enemy can shoot back.
				for threat: Die in state.units.values():
					if threat.team != unit.team and MatchState.distance(cell,threat.anchor) <= threat.reach:
						remaining += 3.0 if rank_index<0 else float(rank_index-5)
			if remaining < shortest:
				advance = cell
				shortest = remaining
			if not reachable.has(cell) or (steps and state.landing(unit,routes[cell])!=cell):
				continue
			var drop := state.drop_at(cell)
			if difficulty > 0 and steps > 0 and drop and drop.kind in ["道具","Buff"] and unit.has_slot(drop.kind):
				var loot_score := 93.0-steps-MatchState.distance(cell,core)
				if difficulty == 2:
					var detour := steps+MatchState.distance(cell,core)-MatchState.distance(unit.anchor,core)
					loot_score -= detour*14.0
				if loot_score > best:
					best = loot_score
					choice = {"unit":unit,"destination":cell}
			for target in state.targets(unit,cell):
				var exchange := state.forecast(unit,cell,target,steps)
				var value: float = 150.0+exchange.hit-steps+value_of_land*0.5-exchange.counter*1.5
				if difficulty == 2:
					if target == core and exchange.hit >= state.health[1-state.team]:
						return _attack_order(state,unit,cell,target)
					# Spend the fewest shared steps on attacks, leaving allies room to advance.
					value -= 2.0*steps
					if target == core:
						value += exchange.hit*3
					if rank_index>=8:
						value -= exchange.counter*(rank_index-7)*2
					if target != core and MatchState.distance(target,state.cores[state.team]) <= state.units[target].reach:
						value += 84.0
					for guard: Die in state.units.values():
						if guard.team == unit.team or (guard.anchor == target and exchange.hit >= guard.hp+guard.shield):
							continue
						if MatchState.distance(guard.anchor,cell) <= guard.reach:
							value -= 9.0
					if target != core and state.units[target].hp+state.units[target].shield <= exchange.hit:
						value += 32.0
				if difficulty > 0 and exchange.counter >= unit.hp+unit.shield:
					continue
				if target == core:
					value += 200.0 if state.health[1-state.team]<=exchange.hit else 40.0
				else:
					var foe: Die = state.units[target]
					if foe.hp+foe.shield <= exchange.hit:
						value += 25.0
					if MatchState.distance(foe.anchor,state.cores[state.team]) <= foe.reach+1:
						value += 38.0
				if value > best:
					best = value
					choice = _attack_order(state,unit,cell,target)
		if budget > 0 and advance != unit.anchor:
			var path: Array = routes[advance]
			while not path.is_empty() and not reachable.has(path.back()):
				path = path.slice(0,-1)
			if path.is_empty():
				continue
			var value := 80.0-shortest
			if value > best:
				best = value
				choice = {"unit":unit,"destination":path.back()}
	return choice

func _attack_order(state: MatchState, unit: Die, cell: Vector2i, target: Vector2i) -> Dictionary:
	# Re-evaluate reach after a reward can replace a bow or an existing blessing.
	if cell!=unit.anchor and (cell in state.encounters.sites or state.can_claim(cell)):
		return {"unit":unit,"destination":cell}
	return {"unit":unit,"destination":cell,"target":target}

func _land_score(unit: Die, land: String) -> float:
	if land in Die.Land.SPECIAL:
		return 3.0 if land!="gate" else 0.0
	if unit.ground("thorn",land) or unit.ground("charge",land):
		return -2.0
	if unit.ground("forest",land) or unit.ground("fog",land):
		return 1.5
	var change := Die.Land.effect(land,unit.monster)
	if change.is_empty():
		return 0.0
	var amount: int = change[1]
	if change[0] == "life" and amount > 0:
		amount = mini(amount,unit.max_hp-unit.hp)
	return float(amount) * (1.0 if amount > 0 else 2.0)

# Both players consume the same validated options. Never inspect sealed dice.
func choose_strategy() -> String:
	var choices := MatchState.Tactics.PLANS.keys().filter(func(key): return MatchState.Tactics.linked(key,party))
	return choices.pick_random() if not choices.is_empty() else "wall"

func tactic(state) -> Dictionary:
	if rank_index>=0 and state.round_no < 1+maxi(0,6-rank_index):
		return {}
	var team: int = state.team
	for replay in state.orders("again"):
		return replay
	for gate in state.orders("gate"):
		if MatchState.distance(gate.dest,state.cores[1-team])+2 < MatchState.distance(gate.cell,state.cores[1-team]):
			return gate
	var home: Vector2i = state.cores[team]
	if difficulty>0 and not state.guarded(team):
		for enemy: Die in state.units.values():
			if enemy.team==team or enemy.innate("siege") or MatchState.distance(enemy.anchor,home)>enemy.reach:
				continue
			for choice in state.orders("home"):
				var defender: Die = state.units[choice.cell]
				if state.targets(defender,choice.cell).is_empty() and MatchState.distance(choice.dest,enemy.anchor)<=defender.reach:
					return choice
	var options: Array
	for unit: Die in state.units.values():
		if unit.team != team or not state.can_cast(unit):
			continue
		options = state.primary_skills(unit)
		var all: Array = state.skills(unit)
		if all.is_empty():
			continue
		var urgent: bool = unit.hp*2<=unit.max_hp and unit.key in ["reef_whale","gem_tortoise","briar_hare","sun_oracle","tide_sprite"]
		var technique: Dictionary = all.back() if all.back().index==state.Tactics.TECHNIQUE else {}
		if urgent and not technique.is_empty():
			return technique
		for option in all:
			if option.index==state.Tactics.STRIKE and (options.is_empty() or state.units[option.dest].hp<=unit.attack or unit.key in ["rook_guard","tide_clock","gem_tortoise"]):
				return option
		if not technique.is_empty() and options.is_empty() and state.movement_left(unit)==0 and state.targets(unit,unit.anchor).is_empty():
			for foe: Die in state.units.values():
				if foe.team!=team and MatchState.distance(foe.anchor,unit.anchor)<=2:
					return technique
		if options.is_empty():
			continue
		if difficulty > 0 and unit.key == "tide_sprite":
			# Pull a threat off the core, never pull a distant melee attacker into range.
			for option in options:
				var victim: Die = state.units[option.dest]
				if MatchState.distance(option.dest,home) <= victim.reach and MatchState.distance(unit.anchor,home) > victim.reach+1:
					return option
			continue
		if difficulty == 2:
			var goal: Vector2i = state.cores[1-team]
			if unit.key == "drum_lancer":
				for option in options:
					if option.dest == goal:
						return option
			if not unit.attacked and MatchState.distance(unit.anchor,goal) <= unit.reach+state.movement_left(unit):
				continue
			if unit.key in ["briar_hare","tide_sprite","rook_guard","thorn_abbey","grove_stag"] and state.movement_left(unit)>0:
				continue
		if unit.key in ["grove_stag","thorn_abbey","rook_guard"]:
			var wounded: bool = state.health[team]<40 and unit.key != "grove_stag"
			for ally: Die in state.units.values():
				if ally.team == team and ally.hp < ally.max_hp and unit.key != "rook_guard":
					wounded = true
			if not wounded:
				continue
		elif unit.key in ["reef_whale","tide_clock","gem_tortoise"]:
			if state.movement_left(unit)>0 or state.targets(unit,unit.anchor).size()>0:
				continue
		return options[0]
	return {}

func equip(state: MatchState) -> void:
	for unit: Die in state.units.values():
		if unit.team==state.team and state.reward_target(unit.slot):
			var index := 1 if unit.hp*2<unit.max_hp else (2 if unit.reach<=1 else 0)
			state.equip_reward(index,unit.slot)
			return
	for slot in state.rules.capacity:
		if state.reward_target(slot):
			state.equip_reward(0,slot)
			return
	state.equip_reward(-1,0)
