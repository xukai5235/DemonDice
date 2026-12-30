extends "res://features/battle/match_state.gd"

# Choices contain only coordinates, indices and strings. Rebuild before spending
# so stale targets, wrong-side actions and double spending cannot mutate a turn.
const NONE := Vector2i(-1,-1)
const SUPPORT := ["reef_whale","grove_stag","thorn_abbey","rook_guard","tide_clock"]
const AREA := ["ember_drake","stone_rhino","abyss_ship","fuse_imp"]

static func coord(cell: Vector2i) -> String:
	return Result.column(cell.x)+str(cell.y+1)

func _option(code: String, label: String, cell := NONE, dest := NONE, index := -1) -> Dictionary:
	return {"code":code,"label":label,"cell":cell,"dest":dest,"index":index}

func _road(cell: Vector2i) -> bool:
	return is_open(cell) and occupied.has(cell) and not ground_at(cell)

func orders(code: String) -> Array:
	var result := []
	if phase != Phase.ACTION or winner >= 0:
		return result
	if code!="again" and not rules.enabled(9) and not (code=="home" and rules.enabled(4)):
		return result
	if code=="home":
		var core: Vector2i = cores[team]
		for unit: Result in units.values():
			if not can_act(unit) or unit.attacked or unit.attacks_used or unit.cast_this_turn or unit.home_cooldown or unit.sealed_skill or unit.rooted:
				continue
			for y in range(core.y-1,core.y+2):
				for x in range(core.x-1,core.x+2):
					var dest := Vector2i(x,y)
					if is_open(dest):
						result.append(_option(code,"回城  ·  "+coord(dest),unit.anchor,dest))
		return result
	if code=="swap":
		for cell: Vector2i in exchanges:
			var actor: Result = exchanges[cell]
			var drop := drop_at(cell)
			if not drop or not actor.hp or actor.team!=team or (units.has(cell) and units[cell]!=actor):
				continue
			var duplicate := false
			for entry in actor.gear:
				if entry.drop.kind=="Buff" and entry.drop.key==drop.key:
					duplicate = true
			for i in actor.gear.size():
				var old: Result = actor.gear[i].drop
				if old.kind=="Buff" and (not duplicate or old.key==drop.key):
					result.append(_option(code,actor.title+" · "+old.title+" → "+drop.title,actor.anchor,cell,i))
		return result
	if code not in ["again","gate"]:
		return result
	for unit: Result in units.values():
		if unit.team != team:
			continue
		var c := unit.anchor
		var target := "%s  ·  %s" % [coord(c),unit.title]
		match code:
			"again":
				if replays and (unit.attacked or unit.attacks_used or unit.cast_this_turn):
					result.append(_option(code,target,c))
			"gate":
				if unit.terrain=="gate" and not portal_used and can_act(unit) and not unit.rooted:
					for dest: Vector2i in occupied:
						if accessible(dest) and not loot.has(dest) and land_at(dest)=="gate":
							result.append(_option(code,target+" → "+coord(dest),c,dest))
	return result

func _shift(unit: Result, dest: Vector2i) -> void:
	units.erase(unit.anchor)
	unit.altar = 0
	unit.anchor = dest
	units[dest] = unit
	unit.terrain = land_at(dest)
	check_thorns(unit,unit.terrain)

func issue(choice: Dictionary) -> bool:
	var code: String = choice.get("code","")
	if choice not in orders(code):
		return false
	if code=="home":
		var traveler: Result = units[choice.cell]
		if not occupied.has(choice.dest):
			occupied[choice.dest] = "道路"
		_shift(traveler,choice.dest)
		traveler.home_cooldown = Result.HOME_DELAY
		traveler.recalled = true
		traveler.free_steps = 0
		refresh_passives()
		return true
	var unit: Result = units.get(choice.cell)
	match code:
		"swap":
			var drop := drop_at(choice.dest)
			unit.gear.remove_at(choice.index)
			unit.equip(drop,round_no)
			exchanges.erase(choice.dest)
			loot.erase(choice.dest)
		"again":
			replays -= 1
			unit.cast_this_turn = false
			unit.recalled = false
			unit.attacks_used = 0
			unit.steps_taken = 0
			unit.free_steps = 0
		"gate":
			portal_used = true
			_shift(unit,choice.dest)
	refresh_passives()
	return true

func can_act(unit: Result) -> bool:
	if not super.can_act(unit):
		return false
	return not unit.attacked or unit.free_steps>0 or not skills(unit).is_empty()

func _pull(unit: Result, foe: Result) -> Vector2i:
	var pos := foe.anchor
	if foe.bonus("clean") or foe.terrain_stat("stable",foe.terrain):
		return pos
	for i in 2:
		for step: Vector2i in DIRECTIONS:
			var cell := pos+step
			if _road(cell) and distance(cell,unit.anchor)<distance(pos,unit.anchor):
				pos = cell
				break
	return pos

func skills(unit: Result) -> Array:
	var out := primary_skills(unit)
	if not can_cast(unit):
		return out
	var strike := Tactics.spec(unit.key,Tactics.STRIKE)
	for enemy: Result in units.values():
		var gap := distance(unit.anchor,enemy.anchor)
		if (unit.cooldowns[1] and not unit.extra_cast) or enemy.team==team or gap>strike[3] or concealed(enemy,gap):
			continue
		out.append(_option("skill",coord(enemy.anchor)+" · "+enemy.title,unit.anchor,enemy.anchor,Tactics.STRIKE))
	if unit.extra_cast or unit.cooldowns[2]==0:
		out.append(_option("skill",Tactics.spec(unit.key,Tactics.TECHNIQUE)[0]+" · 发动",unit.anchor,unit.anchor,Tactics.TECHNIQUE))
	return out

func primary_skills(unit: Result) -> Array:
	var out := []
	if not can_cast(unit) or (not unit.extra_cast and unit.cooldowns[0]>0):
		return out
	var c := unit.anchor
	if unit.key in SUPPORT:
		return [_option("skill",Tactics.SKILLS[unit.key][0]+" · 发动",c,c)]
	for other: Result in units.values():
		var cell := other.anchor
		var gap := distance(c,cell)
		var line := cell.x == c.x or cell.y == c.y
		var label := coord(cell)+"  "+other.title+"  "+str(other.hp)+" HP"
		if other.team == team:
			if unit.key == "gem_tortoise" and gap <= 2:
				out.append(_option("skill",label,c,cell))
			continue
		if concealed(other,gap) or (unit.key=="briar_hare" and other.bonus("clean")):
			continue
		var valid := gap <= unit.reach
		match unit.key:
			"ember_drake": valid = line and gap <= 3
			"stone_rhino","fuse_imp","bolt_cat": valid = gap == 1
			"drum_lancer": valid = line and gap <= 2
			"storm_griffin":
				valid = false
				if gap <= 4 and not unit.rooted:
					for i in DIRECTIONS.size():
						var pos: Vector2i = cell+DIRECTIONS[i]
						if _road(pos):
							out.append(_option("skill",label+" → "+coord(pos),c,cell,i))
			"tide_sprite": valid = gap <= 4 and _pull(unit,other) != cell
			"briar_hare","sand_regent","thorn_puppet": valid = gap <= 2
		if valid:
			out.append(_option("skill",label,c,cell))
	var core: Vector2i = cores[1-team]
	if unit.key == "drum_lancer" and can_hit_core(unit) and distance(core,c)<=2 and (core.x == c.x or core.y == c.y):
		out.append(_option("skill","敌方核心",c,core))
	return out

func affected(unit: Result, dest: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for foe: Result in units.values():
		if foe.team == unit.team:
			continue
		var cell := foe.anchor
		match unit.key:
			"ember_drake":
				if (cell-unit.anchor).sign() == (dest-unit.anchor).sign() and distance(cell,unit.anchor)<=3:
					cells.append(cell)
			"fuse_imp","stone_rhino":
				if distance(cell,unit.anchor) == 1:
					cells.append(cell)
			"abyss_ship":
				if distance(cell,dest)<=1:
					cells.append(cell)
	if unit.key not in AREA:
		cells.append(dest)
	return cells

func skill_delay(unit: Result, index: int) -> int:
	var info := Tactics.spec(unit.key,index)
	var arcane: bool = plans[unit.team]=="arcane" and (unit.casts==0 or synergies[unit.team])
	return maxi(1,info[1]-int(arcane)-int(5 in rules.modifiers))

func cast(choice: Dictionary) -> bool:
	var unit: Result = units.get(choice.get("cell",NONE))
	if not unit or choice not in skills(unit):
		return false
	hit_events.clear()
	var dest: Vector2i = choice.dest
	var target: Result = units.get(dest)
	var spec := Tactics.spec(unit.key,choice.index)
	var slot := Tactics.slot(choice.index)
	unit.cooldowns[slot] = skill_delay(unit,choice.index)
	var dragon := unit.extra_cast
	unit.extra_cast = false
	var damaging: bool = choice.index==Tactics.STRIKE or (choice.index!=Tactics.TECHNIQUE and unit.key not in SUPPORT+["gem_tortoise","briar_hare","tide_sprite"])
	unit.amplified = unit.bonus("overload")>0 and damaging
	if unit.amplified:
		unit.cooldowns[slot] += 1
		unit.consume_buff("overload")
	unit.casts += 1
	unit.cast_this_turn = true
	if choice.index==Tactics.STRIKE:
		_strike_skill(unit,target,spec[4])
	elif choice.index==Tactics.TECHNIQUE:
		_technique(unit)
	else:
		_primary(unit,target,dest,choice)
	unit.amplified = false
	if dragon:
		unit.cooldowns[slot] = 0
		unit.cast_this_turn = false
	refresh_passives()
	return true

func _primary(unit: Result, target: Result, dest: Vector2i, choice: Dictionary) -> void:
	match unit.key:
		"reef_whale","grove_stag","thorn_abbey","tide_clock":
			for ally: Result in units.values():
				if ally.team != team:
					continue
				if unit.key == "tide_clock":
					if ally != unit:
						ally.tick_skills()
				elif unit.key == "thorn_abbey":
					ally.hp = mini(ally.max_hp,ally.hp+2)
				elif distance(unit.anchor,ally.anchor)<=2:
					if unit.key == "reef_whale":
						ally.shield += 4
					else:
						ally.hp = mini(ally.max_hp,ally.hp+4)
			if unit.key == "tide_clock":
				movement_points += 2
			if unit.key == "thorn_abbey":
				health[team] = mini(rules.hp,health[team]+3)
		"rook_guard":
			health[team] = mini(rules.hp,health[team]+4)
			unit.shield += 2
		"gem_tortoise": target.shield += 5
		"briar_hare": target.rooted = true
		"tide_sprite": _shift(target,_pull(unit,target))
		_:
			var extra := 0
			match unit.key:
				"storm_griffin":
					_shift(unit,dest+DIRECTIONS[choice.index])
					extra = 2
				"fuse_imp":
					unit.hp = maxi(1,unit.hp-2)
					extra = 3
				"drum_lancer": extra = 3
				"cinder_fox": extra = 2
				"abyss_ship": extra = -1
				"sand_regent":
					extra = 1+target.count_kind("道具")
				"sun_oracle": extra = 4 if target.hp*2<=target.max_hp else 0
				"thorn_puppet": extra = 1
			for cell in affected(unit,dest):
				if unit.hp<=0 or winner>=0:
					break
				_resolve_hit(unit,cell,extra,unit.key in AREA,true)
				if unit.key == "stone_rhino" and units.has(cell) and not units[cell].bonus("clean"):
					units[cell].weakened = 2
			unit.surge = 0
			if unit.hp > 0:
				match unit.key:
					"bolt_cat": unit.free_steps = 2 if not unit.rooted else 0
					"cinder_fox": unit.shield += 2
					"thorn_puppet": unit.hp = mini(unit.max_hp,unit.hp+2)
			if unit.key == "violet_tome" and target.hp > 0 and not target.bonus("clean"):
				target.sealed_skill = true

func _strike_skill(unit: Result, target: Result, extra: int) -> void:
	match unit.key:
		"stone_rhino": extra += mini(3,unit.steps_taken)
		"cinder_fox": extra += 3 if target.burning else 0
		"briar_hare": extra += 3 if target.rooted else 0
		"gem_tortoise": extra += 3 if unit.shield else 0
		"bolt_cat": extra += 3 if unit.steps_taken>=2 else 0
		"thorn_puppet": extra += 3 if target.count_kind("Buff") else 0
		"rook_guard": extra += 3 if unit.anchor.distance_squared_to(cores[team]) in [1,2] else 0
		"violet_tome": extra += 2 if target.cooldowns.max()>0 else 0
		"fuse_imp": extra += 3 if unit.hp*2<=unit.max_hp else 0
	_resolve_hit(unit,target.anchor,extra,false,true)
	unit.surge = 0
	if unit.hp>0:
		if unit.key=="storm_griffin" and not unit.rooted:
			unit.free_steps = 2
		if unit.key=="grove_stag":
			unit.hp = mini(unit.max_hp,unit.hp+3)
	if target.hp<=0 or target.bonus("clean"):
		return
	match unit.key:
		"ember_drake","sand_regent","abyss_ship": target.weakened = maxi(target.weakened,2)
		"tide_sprite": target.weakened = maxi(target.weakened,1)
		"reef_whale","thorn_abbey": target.rooted = true
		"drum_lancer": target.sealed_skill = true
		"sun_oracle": target.burning = maxi(target.burning,3)
		"tide_clock":
			for i in target.cooldowns.size():
				if target.cooldowns[i]>0:
					target.cooldowns[i] += 1

func _cleanse(ally: Result) -> void:
	ally.burning = 0
	ally.sealed_skill = false
	ally.rooted = false
	ally.weakened = 0

func _technique(unit: Result) -> void:
	match unit.key:
		"ember_drake": unit.shield += 4
		"storm_griffin","drum_lancer": movement_points += 2
		"reef_whale": unit.hp = mini(unit.max_hp,unit.hp+4)
		"stone_rhino": unit.guard += 3
		"cinder_fox": unit.free_steps = 0 if unit.rooted else 2
		"briar_hare":
			unit.hp = mini(unit.max_hp,unit.hp+2)
			unit.free_steps = 0 if unit.rooted else 3
		"bolt_cat":
			unit.shield += 3
			movement_points += 3
		"sand_regent","abyss_ship","violet_tome": unit.shield += 2
		"thorn_puppet": unit.shield += 3
		"tide_clock": time_credit[team] += 2
		"fuse_imp": unit.hp = maxi(1,unit.hp-2)
	for other: Result in units.values():
		var gap := distance(unit.anchor,other.anchor)
		if other.team!=team:
			if unit.key=="sand_regent" and gap<=3:
				unit.shield += other.count_kind("道具")*2
			if other.bonus("clean"):
				continue
			if unit.key=="cinder_fox" and gap<=3:
				other.burning = maxi(other.burning,2)
			if gap<=2:
				match unit.key:
					"ember_drake":
						if gap==1:
							other.burning = maxi(other.burning,3)
					"abyss_ship": other.rooted = true
					"violet_tome": other.sealed_skill = true
					"fuse_imp":
						other.burning = maxi(other.burning,4)
						other.weakened = maxi(other.weakened,1)
			continue
		if unit.key=="rook_guard" and (other==unit or other.anchor.distance_squared_to(cores[team]) in [1,2]):
			other.shield += 4
		if gap>2:
			continue
		match unit.key:
			"storm_griffin","tide_clock": other.shield += 2
			"reef_whale": _cleanse(other)
			"grove_stag":
				other.guard += 2
				other.rooted = false
			"stone_rhino":
				if gap==1:
					other.shield += 3
			"tide_sprite":
				_cleanse(other)
				other.hp = mini(other.max_hp,other.hp+3)
			"gem_tortoise":
				if gap<=1:
					other.guard += 2
					other.hp = mini(other.max_hp,other.hp+2)
			"thorn_abbey":
				other.shield += 3
				other.burning = 0
			"drum_lancer":
				if other!=unit:
					other.surge += 2
			"sun_oracle":
				other.hp = mini(other.max_hp,other.hp+(5 if other.hp*2<=other.max_hp else 2))
			"thorn_puppet":
				if gap==1:
					_cleanse(other)
					other.hp = mini(other.max_hp,other.hp+3)
