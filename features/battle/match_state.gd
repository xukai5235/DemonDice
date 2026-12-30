extends "res://features/dice/placement.gd"

enum Phase { PICK, ROLL, UNFOLD, ACTION, FINISHED }
const DIRECTIONS := [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]
const Tactics = preload("res://features/battle/tactics.gd")
const SoloRules = preload("res://features/battle/solo_rules.gd")
var rules := SoloRules.new()
var encounters := preload("res://features/battle/encounters.gd").new()
var pending := [{},{}]
var offered := [0,0]
var altar_count := [0,0]
var boss_enraged := false
var field_event := ""

func configure(mode: SoloRules) -> void:
	rules = mode
	encounters.rng.seed = mode.rnd.seed
	field.size = Vector2i.ONE*mode.size
	cores = [Vector2i(mode.size/2,mode.size-2),Vector2i(mode.size/2,1)]
	health.assign([mode.hp,mode.hp])
	deployment_rounds = 1 if mode.level==1 else DEPLOY_ROUNDS
	bans = mode.pool(bans)
	_draw_slot()

func _paintable(die: Result, cell: Vector2i) -> bool:
	return not encounters.sites.has(cell) and super._paintable(die,cell)

func is_open(cell: Vector2i) -> bool:
	return not encounters.sites.has(cell) and super.is_open(cell)

func reward_open() -> bool:
	return winner<0 and phase==Phase.PICK and rules.offers.has(round_no) and offered[team]!=round_no

func reward_target(slot: int) -> bool:
	if slot<0 or slot>=rules.capacity:
		return false
	if not summoned[team].has(slot):
		return pending[team].get(slot,[]).size()<2
	for unit: Result in units.values():
		if unit.team==team and unit.slot==slot:
			return unit.has_slot("道具")
	return false

func equip_reward(index: int, slot: int) -> bool:
	if not reward_open():
		return false
	if index==-1:
		offered[team] = round_no
		return true
	if index not in range(3) or not reward_target(slot):
		return false
	var item := Result.new(2,-1)
	item.kind = "道具"
	item.key = rules.offers[round_no][index]
	item.title = Result.Items.ALL[item.key].title
	if summoned[team].has(slot):
		for unit: Result in units.values():
			if unit.team==team and unit.slot==slot:
				unit.equip(item,round_no)
	else:
		if not pending[team].has(slot):
			pending[team][slot] = []
		pending[team][slot].append(item)
	offered[team] = round_no
	return true

var plans: Array[String] = ["",""]
var synergies: Array[bool] = [false,false]
var time_credit := [0,0]
var phase := Phase.PICK
var first_team := 0

func set_plan(side: int, key: String, lineup: Array = []) -> void:
	if round_no == 1 and phase == Phase.PICK and plans[side].is_empty() and rules.allows_plan(key):
		plans[side] = key
		synergies[side] = Tactics.linked(key,lineup)

func refresh_passives() -> void:
	for unit: Result in units.values():
		unit.territory = territory
		var plan := plans[unit.team]
		unit.affinity_boost = plan == "nature"
		unit.smith = plan == "forge"
		unit.resolve = 2 if plan == "resolve" and health[unit.team]*2 < rules.hp else 0
		unit.synergy = plan if synergies[unit.team] else ""
		if unit.smith and unit.count_kind("道具")>0:
			unit.forged = true

func commit(die: Result) -> Dictionary:
	var changed := super.commit(die)
	if die.kind=="场地" and rules.enabled(3) and not changed.is_empty():
		encounters.spawn(self,die,changed.keys().filter(func(cell): return changed[cell]))
	if die.monster >= 0 and not changed.is_empty():
		last_summon[die.team] = round_no
		die.home_cell = cores[die.team]
		die.night = 3 in rules.modifiers
		if 2 in rules.modifiers:
			die.base_attack += 2
			die.base_defense -= 1
		if rules.level==6 and die.team==1:
			die.max_hp += mini(10,rules.streak)
			die.hp = die.max_hp
			die.base_attack += mini(3,rules.streak/3)
		if rules.level==5 and die.team==1 and die.slot==0:
			die.title = "深渊魔王"
			die.max_hp = 36
			die.hp = die.max_hp
		if plans[team]=="assault" and synergies[team] and Result.Monsters.ALL[die.monster].reach=="近战":
			die.shield += 3
		for item in pending[die.team].get(die.slot,[]):
			die.equip(item,round_no)
		pending[die.team].erase(die.slot)
		if die.team != first_team:
			die.shield += 3
		check_thorns(die,die.terrain)
		refresh_passives()
	return changed

var opening_ward := true
var health: Array[int] = [40,40]
var preferred := -1
var last_summon: Array[int] = [0,0]
var last_counter := -1
var hit_events: Array[Dictionary] = []
var exchanges := {}
var replays := 0
var portal_used := false
var pickup_note := ""
const LIMIT := 40
const DRAW := 2
var winner := -1
var finish_reason := ""
var damage: Array[int] = [0,0]
var kills: Array[int] = [0,0]
var walked: Array[int] = [0,0]

func _finish(side: int, reason_text: String) -> void:
	winner = side
	finish_reason = reason_text
	phase = Phase.FINISHED

func _fallen(unit: Result) -> void:
	units.erase(unit.anchor)
	kills[1-unit.team] += 1
	if summoned[unit.team].size() < rules.capacity:
		return
	for survivor: Result in units.values():
		if survivor.team == unit.team:
			return
	_finish(1-unit.team,"全部怪兽退场")


const SUMMON_INTERVAL := 5
const UNIT_MOVE_CAP := 4

func _init() -> void:
	_draw_slot()

func avoid_previous_opener(lineup: Array[int], previous_id: String) -> void:
	if rules.capacity==1 or (rules.level==5 and team==1) or round_no != 1 or preferred < 0 or previous_id.is_empty():
		return
	if Result.Monsters.ALL[lineup[preferred]].id == previous_id:
		_draw_slot(preferred)

func summon_chance(side: int, at_round: int) -> int:
	if summoned[side].size() >= rules.capacity:
		return 0
	for unit: Result in units.values():
		if unit.team == side and unit.hp > 0:
			return clampi(at_round-last_summon[side],0,SUMMON_INTERVAL)*100/SUMMON_INTERVAL
	return 100

func summon_round() -> bool:
	return preferred >= 0

func locked(slot: int) -> bool:
	return slot < ordinary_slot or round_no == 1 or preferred < 0

func initial_picks() -> Array[int]:
	if preferred >= 0:
		return [preferred,ordinary_slot]
	return [ordinary_slot,ordinary_slot+1]

func _draw_slot(excluded := -1) -> void:
	ordinary_slot = maxi(2,rules.capacity)
	preferred = -1
	var chance := summon_chance(team,round_no)
	if chance == 0 or (chance < 100 and randi_range(1,100) > chance):
		return
	var available: Array[int] = []
	for i in rules.capacity:
		if i != excluded and not summoned[team].has(i):
			available.append(i)
	if not available.is_empty():
		preferred = 0 if rules.level==5 and team==1 and round_no==1 else available.pick_random()

func valid_picks(slots: Array[int]) -> bool:
	if phase != Phase.PICK or slots.size() != 2:
		return false
	for slot in slots:
		if slot < 0 or slot > ordinary_slot+1 or slots.count(slot) != 1:
			return false
		if slot < ordinary_slot and (not summon_round() or slot != preferred or summoned[team].has(slot)):
			return false
	if round_no == 1:
		return slots == initial_picks()
	return preferred < 0 or preferred in slots

func reason(die: Result) -> String:
	if die.monster >= 0 and (not summon_round() or die.team != team or die.slot != preferred or summoned[team].has(die.slot)):
		return "本轮无法召唤该怪兽"
	if die.monster >= 0:
		var lineup: Array[int] = []
		lineup.assign(summoned[team].values())
		if lineup.size() >= rules.capacity or not Result.Monsters.fits(lineup,lineup.size(),die.monster):
			return "阵容超限，王牌最多一只、精英最多两只"
	return super.reason(die)

func passive_move_bonus() -> int:
	var amount: int = time_credit[team]+int(plans[team]=="wind")
	if plans[team]=="fate":
		amount += maxi(0,(5 if synergies[team] else 3)-movement_points)
	return amount

func begin_actions() -> void:
	if phase == Phase.ACTION:
		return
	phase = Phase.ACTION
	refresh_passives()
	movement_points += passive_move_bonus()
	time_credit[team] = 0
	for unit: Result in units.values():
		if unit.team == team:
			movement_points += unit.mobility()+unit.banked+int(unit.terrain=="mana")
			unit.banked = 0
			unit.personal = unit.glide_steps()+3*unit.bonus("sprint")

func nearby_healing(unit: Result) -> int:
	var amount := 0
	for step: Vector2i in DIRECTIONS:
		var ally: Result = units.get(unit.anchor+step)
		if ally and ally.team == unit.team:
			amount += ally.innate("aura")
	for ally: Result in units.values():
		if ally != unit and ally.team == unit.team and ally.steps_taken == 0 and distance(ally.anchor,unit.anchor) <= 2:
			amount += ally.innate("abbey")
	return amount

func next_turn() -> void:
	if winner >= 0:
		return
	for unit: Result in units.values():
		if unit.team == team:
			var heal := unit.end_life()+nearby_healing(unit)
			unit.hp = clampi(unit.hp+heal,1,unit.max_hp)
			if unit.bonus("hive") and unit.steps_taken==0:
				unit.shield += 4 if unit.paired("honey") else 2
			unit.burning = 0
			unit.scratched = false
			unit.personal = 0
			match unit.terrain:
				"ruin": unit.tick_skills()
				"dragon":
					unit.altar += 1
					if unit.altar >= 2:
						unit.extra_cast = true
						unit.altar = 0
			health[team] = mini(rules.hp,health[team]+unit.repair())
			unit.banked = mini(unit.innate("bank"),movement_points)
	for unit: Result in units.values():
		if unit.team == team:
			unit.steps_taken = 0
			unit.free_steps = 0
			unit.weakened = 0
			unit.rooted = false
			unit.sealed_skill = false
	if team != first_team:
		if round_no >= LIMIT:
			_finish(DRAW if health[0] == health[1] else int(health[1]>health[0]),"轮次上限 · 核心生命相同" if health[0] == health[1] else "轮次上限 · 比较核心生命")
			return
		round_no += 1
		rules.refresh_altars(round_no)
		_field_change()
	exchanges.clear()
	replays = 0
	portal_used = false
	team = 1-team
	refresh_passives()
	batch.clear()
	zone_ready = false
	landing_zone.clear()
	movement_points = 0
	ordinary_rolls.clear()
	for unit: Result in units.values():
		if unit.team == team:
			unit.refresh_turn()
			unit.attacks_used = 0
			unit.expire(round_no)
	_draw_slot()
	phase = Phase.PICK

func content(cell: Vector2i) -> Variant:
	return units.get(cell,loot.get(cell,occupied.get(cell,"空格")))

func active_unit(unit: Result) -> bool:
	return phase==Phase.ACTION and unit!=null and unit.team==team and unit.hp>0 and not unit.recalled and units.get(unit.anchor)==unit

func can_cast(unit: Result) -> bool:
	return rules.enabled(4) and active_unit(unit) and unit.cast_available()

func can_act(unit: Result) -> bool:
	return active_unit(unit) and (not unit.attacked or unit.free_steps>0 or can_cast(unit))

static func distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x-b.x)+absi(a.y-b.y)

func movement_left(unit: Result) -> int:
	if not can_act(unit) or unit.rooted or (unit.attacked and not unit.free_steps):
		return 0
	if unit.free_steps:
		return unit.free_steps
	return mini(movement_points+unit.personal,maxi(0,unit.move_cap(UNIT_MOVE_CAP)-unit.steps_taken))

func cost(unit: Result, cell: Vector2i) -> int:
	return 2 if unit.ground("bog",land_at(cell)) else 1

func route_cost(unit: Result, path: Array) -> int:
	var total := 0
	for cell: Vector2i in path:
		total += cost(unit,cell)
	return total

func accessible(cell: Vector2i) -> bool:
	return allowed(cell) and occupied.has(cell) and not units.has(cell)

func landing(unit: Result, path: Array) -> Vector2i:
	var dest: Vector2i = path.back()
	if unit.ground("ice",land_at(dest)):
		var last: Vector2i = unit.anchor if path.size()==1 else path[-2]
		var slide := dest+dest-last
		if accessible(slide):
			return slide
	return dest

func paths(unit: Result, plan_ahead := false) -> Dictionary:
	var routes := {}
	if not can_act(unit):
		return routes
	var budget := movement_left(unit)
	routes[unit.anchor] = []
	var costs := {unit.anchor:0}
	var queue: Array[Vector2i] = [unit.anchor]
	var index := 0
	while index < queue.size():
		var source := queue[index]
		index += 1
		if not plan_ahead and costs[source] >= budget:
			continue
		for step: Vector2i in DIRECTIONS:
			var cell := source+step
			if not accessible(cell):
				continue
			var total: int = costs[source]+cost(unit,cell)
			if total >= costs.get(cell,999) or (not plan_ahead and total > budget):
				continue
			costs[cell] = total
			routes[cell] = routes[source]+[cell]
			queue.append(cell)
	return routes

func concealed(foe: Result, gap: int) -> bool:
	return gap > 2 and (foe.bonus("stealth") or foe.ground("fog"))

func attack_radius(unit: Result, origin: Vector2i) -> int:
	if not can_act(unit) or unit.attacked:
		return 0
	return unit.reach if origin == unit.anchor else unit.reach_at(land_at(origin))

func guarded(side: int) -> bool:
	var core: Vector2i = cores[side]
	for defender: Result in units.values():
		if defender.team==side and defender.hp>0 and defender.anchor.distance_squared_to(core) in [1,2]:
			return true
	return false

func can_hit_core(unit: Result) -> bool:
	return unit.innate("siege")>0 or not guarded(1-unit.team)

func targets(unit: Result, origin: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var reach := attack_radius(unit,origin)
	if reach == 0:
		return result
	var core: Vector2i = cores[1-team]
	if distance(origin,core) <= reach and can_hit_core(unit):
		result.append(core)
	for foe: Result in units.values():
		if foe.team != team and distance(origin,foe.anchor) <= reach and not concealed(foe,distance(origin,foe.anchor)):
			result.append(foe.anchor)
	return result

func check_thorns(unit: Result, land: String) -> bool:
	if unit.ground("thorn",land) and not unit.scratched:
		unit.scratched = true
		unit.hp = maxi(1,unit.hp-2)
		return true
	return false

func move(unit: Result, destination: Vector2i, defer_event := false) -> Array:
	var path: Array = paths(unit).get(destination,[])
	if path.is_empty():
		return []
	var price := route_cost(unit,path)
	if unit.free_steps > 0:
		unit.free_steps -= price
	else:
		var paid := mini(price,unit.personal)
		unit.personal -= paid
		movement_points -= price-paid
	var dest := landing(unit,path)
	if dest != destination:
		path.append(dest)
	unit.steps_taken += price
	walked[team] += path.size()
	units.erase(unit.anchor)
	unit.altar = 0
	pickup_note = ""
	var notes := PackedStringArray()
	for cell: Vector2i in path:
		var drop := drop_at(cell)
		if check_thorns(unit,land_at(cell)):
			notes.append("荆棘 −2")
		if not drop or drop.kind == "场地":
			continue
		if drop.kind == "道具" and cell != dest:
			continue
		if drop.kind == "Buff" and drop.key == "again":
			replays += 1
			notes.append("再行动 · 互动选人")
		elif drop.kind == "Buff" and drop.key == "reset":
			unit.cooldowns.fill(0)
			notes.append("技能已就绪")
		elif unit.equip(drop,round_no).is_empty():
			if drop.kind == "Buff" and rules.enabled(9):
				exchanges[cell] = unit
				notes.append("满槽 · 互动可替换")
			else:
				notes.append("增益已满" if drop.kind=="Buff" else "道具已满")
			continue
		else:
			notes.append(("装备 " if drop.kind=="道具" else "吸收 ")+drop.title)
		loot.erase(cell)
		exchanges.erase(cell)
	pickup_note = " · ".join(notes)
	unit.terrain = land_at(dest)
	unit.anchor = dest
	units[dest] = unit
	if can_claim(dest):
		var altar: Dictionary = rules.altars[dest]
		var blessing := Result.new(2,-1)
		blessing.kind = "Buff"
		blessing.key = altar.effect
		blessing.title = Result.Buffs.ALL[blessing.key].title
		blessing.spent = true
		if blessing.key=="again":
			replays += 1
		elif blessing.key!="reset" and not unit.has_slot("Buff"):
			var active := unit.gear.filter(func(entry): return entry.drop.kind=="Buff")
			if not active.any(func(entry): return entry.drop.key==blessing.key):
				var oldest: String = active[0].drop.key
				unit.consume_buff(oldest)
				if oldest=="haste":
					unit.personal = maxi(0,unit.personal-3)
		unit.equip(blessing,round_no)
		altar.claimed = team
		altar.ready = round_no+4
		altar_count[team] += 1
		pickup_note = "祭坛 · "+blessing.title
	encounters.visit(self,unit,defer_event)
	return path

func can_claim(cell: Vector2i) -> bool:
	var altar: Dictionary = rules.altars.get(cell,{})
	return not altar.is_empty() and round_no>=altar.ready

var collapsed := Vector2i(-1,-1)

func _field_change() -> void:
	field_event = ""
	collapsed = Vector2i(-1,-1)
	for event in [0,4]:
		if event not in rules.modifiers or round_no%(3 if event==0 else 4):
			continue
		var choices := []
		for cell: Vector2i in occupied:
			if units.has(cell) or loot.has(cell) or rules.altars.has(cell) or occupied[cell] is Result:
				continue
			if event==4:
				var neighbors := 0
				for d in DIRECTIONS:
					if occupied.has(cell+d) or cell+d in cores:
						neighbors += 1
				if neighbors>1:
					continue
			choices.append(cell)
		if choices.is_empty():
			continue
		var point: Vector2i = choices[rules.rnd.randi_range(0,choices.size()-1)]
		if event==0:
			paint(point,field_tile("volcano",point))
		else:
			collapsed = point
			occupied.erase(point)
			territory.owners.erase(point)
		field_event += rules.TWISTS[event][0]+" "+Result.column(point.x)+str(point.y+1)+" "


# Evaluate both hits from the proposed attack square without mutating the board.
# A counter never calls strike again or spends an active attack.
func forecast(unit: Result, origin: Vector2i, cell: Vector2i, steps := 0, extra := 0, area := false, skill := false) -> Dictionary:
	var gap := distance(origin,cell)
	var land := unit.terrain if origin == unit.anchor else land_at(origin)
	var power := unit.power_at(land,steps,origin)+int(plans[unit.team] == "assault")+unit.surge+extra
	if not area and unit.bonus("rush") and unit.steps_taken+steps>=2:
		power += 4 if unit.paired("charm") else 2
	if origin.x == cell.x or origin.y == cell.y:
		power += unit.innate("broadside")
	if gap >= 3:
		power += unit.innate("snipe")
		if not area and unit.bonus("distance"):
			power += 4 if unit.paired("lens") else 2
	if cell == cores[1-unit.team]:
		if unit.amplified:
			power = ceili(power*1.5)
		if not can_hit_core(unit):
			return {"hit":0,"counter":0}
		if unit.team == first_team and opening_ward:
			power -= 6
		return {"hit":mini(health[1-unit.team],maxi(1,power+unit.specialty("siege")-int(plans[1-unit.team]=="wall"))),"counter":0}
	var foe: Result = units[cell]
	power += unit.innate("tax")*foe.count_kind("道具")
	if unit.amplified:
		power = ceili(power*1.5)
	if not area and foe.burning and unit.paired("wine"):
		power += 3
	var raw := unit.damage_against(foe,power,gap)
	if skill:
		raw = maxi(1,roundi(raw*0.70))
	raw = soften_hit(foe,raw)
	var hit := _received(foe,raw)
	var reverse := 0
	var counter := 0
	var silent := unit.innate("silence") > 0 and unit.steps_taken+steps >= unit.innate("silence")
	if rules.enabled(2) and not area and not silent and hit < foe.hp+foe.shield and gap <= foe.reach and not (gap>2 and (unit.bonus("stealth") or unit.ground("fog",land))):
		var retaliation := foe.attack + foe.specialty("riposte") + (foe.innate("snipe") if gap >= 3 else 0)
		if foe.hp*2 > foe.max_hp and (foe.hp-maxi(0,hit-foe.shield))*2 <= foe.max_hp:
			retaliation += foe.innate("fury")
		if rules.level==5 and not boss_enraged and foe.team==1 and foe.slot==0 and (foe.hp-maxi(0,hit-foe.shield))*2<foe.max_hp:
			retaliation += 2
		if foe.paired("shell"):
			retaliation += 2
		if foe.ground("fort"):
			retaliation = ceili(retaliation*1.5)
		reverse = soften_hit(unit,foe.damage_against(unit,retaliation,gap,land,origin))
		counter = _received(unit,reverse)
	return {"hit":hit,"counter":counter,"raw":raw,"reverse":reverse}

# Keep the value of advantage and equipment while tempering burst damage.
static func soften_hit(target: Result, amount: int) -> int:
	var threshold := ceili(target.max_hp/3.0)
	return amount if amount<=threshold else threshold+floori((amount-threshold)*0.4)

func _received(unit: Result, amount: int) -> int:
	if unit.bonus("divine"):
		return 0
	return mini(amount,unit.hp+unit.shield-unit.bonus("last"))

func strike(unit: Result, cell: Vector2i) -> int:
	if cell not in targets(unit,unit.anchor):
		return 0
	hit_events.clear()
	last_counter = -1
	unit.attacks_used += 1
	var hit := _resolve_hit(unit,cell,0,false)
	unit.surge = 0
	return hit

func _hurt(unit: Result, amount: int) -> int:
	if amount <= 0 or unit.hp <= 0:
		return 0
	var dealt := _received(unit,amount)
	if unit.bonus("divine"):
		unit.consume_buff("armor")
	elif amount >= unit.hp+unit.shield and unit.bonus("last"):
		unit.consume_buff("last")
	var blocked := mini(dealt,unit.shield)
	unit.shield -= blocked
	unit.hp -= dealt-blocked
	damage[1-unit.team] += dealt
	if not unit.hp:
		_fallen(unit)
	elif rules.level==5 and unit.team==1 and unit.slot==0 and not boss_enraged and unit.hp*2<unit.max_hp:
		boss_enraged = true
		unit.base_attack += 2
		unit.shield += 5
	return dealt-blocked

func _impact_hit(source: Result, victim: Result, raw: int) -> void:
	var loss := _hurt(victim,raw)
	if loss > 0:
		if source.bonus("drain"):
			source.hp = mini(source.max_hp,source.hp+ceili(loss*0.5))
		if victim.bonus("thorns") and winner<0:
			_hurt(source,1)
		if victim.bonus("mirror") and winner<0:
			_hurt(source,ceili(loss*0.4))
		if not victim.bonus("clean"):
			if source.terrain_stat("burn",source.terrain):
				victim.burning = 2
			if source.terrain_stat("stun",source.terrain) or victim.ground("charge"):
				victim.rooted = true
	if victim.hp == 0 and source.hp > 0:
		source.hp = mini(source.max_hp,source.hp+source.innate("harvest")+5*source.bonus("hunt")+2*source.bonus("pursuit"))
		if source.paired("wing") and source.team==team:
			source.free_steps += 2
		if source.bonus("hunt") and source.team == team:
			source.free_steps += 2

func _resolve_hit(unit: Result, cell: Vector2i, extra: int, area: bool, skill := false) -> int:
	var exchange := forecast(unit,unit.anchor,cell,0,extra,area,skill)
	hit_events.append({"counter":false,"element":Result.Monsters.ALL[unit.monster].element,"damage":exchange.hit})
	if cell == cores[1-team]:
		if team == first_team:
			opening_ward = false
		damage[team] += exchange.hit
		health[1-team] -= exchange.hit
		if health[1-team] == 0:
			_finish(team,"核心被击破")
	else:
		var foe: Result = units[cell]
		var ignite := not area and unit.bonus("ignite")>0 and not foe.bonus("clean")
		var detonate := ignite and foe.burning>0 and unit.paired("wine")
		var before := foe.hp
		_impact_hit(unit,foe,exchange.raw)
		if ignite and foe.hp>0 and foe.hp<before:
			foe.burning = 0 if detonate else 2
		if foe.hp and unit.innate("sever") > 0:
			for i in foe.gear.size():
				if foe.gear[i].drop.kind == "Buff":
					foe.gear.remove_at(i)
					break
		var line := (cell-unit.anchor).sign()
		var behind: Result = units.get(cell+line)
		if winner<0 and unit.hp and unit.bonus("through") and not skill and (line.x==0 or line.y==0) and behind and behind.team!=team:
			_impact_hit(unit,behind,ceili(exchange.hit*0.5))
		if unit.hp and foe.hp and exchange.reverse:
			last_counter = _received(unit,exchange.reverse)
			hit_events.append({"counter":true,"element":Result.Monsters.ALL[foe.monster].element,"damage":last_counter})
			_impact_hit(foe,unit,exchange.reverse)
	if 1 in rules.modifiers and exchange.hit>0 and unit.hp>0:
		unit.hp = mini(unit.max_hp,unit.hp+2)
	refresh_passives()
	return exchange.hit

func ground_at(cell: Vector2i) -> Result:
	var value: Variant = occupied.get(cell)
	return value if value is Result else null

func drop_at(cell: Vector2i) -> Result:
	return loot.get(cell,ground_at(cell))

func land_at(cell: Vector2i) -> String:
	var tile := ground_at(cell)
	return tile.key if tile else ""
