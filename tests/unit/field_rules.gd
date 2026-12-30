extends SceneTree

var Rules
var Die

func _initialize() -> void:
	call_deferred("run")

func buff(id: String):
	var drop = Die.new(4,-1)
	drop.kind = "Buff"
	drop.key = id
	drop.title = Die.Buffs.ALL[id].title
	return drop

func add_unit(s, index: int, x: int, side := 0):
	var a = Die.new(0,index)
	a.team = side
	a.anchor = Vector2i(x,5)
	s.units[a.anchor] = a
	s.occupied[a.anchor] = "道路"
	return a

func state():
	var s = Rules.new()
	s.round_no = 6
	s.begin_actions()
	s.movement_points = 8
	return s

func run() -> void:
	for player in root.get_node("GameAudio").music.values():
		player.stop()
	Rules = load("res://features/battle/duel_state.gd")
	Die = Rules.Result
	movement()
	flight()
	pool_and_pickups()
	fields()
	combat()
	dice()
	OS.delay_msec(120)
	print("PASS field rules")
	quit()

func movement() -> void:
	var s = state()
	var a = add_unit(s,5,1)
	for i in 3:
		s.occupied[Vector2i(i+2,5)] = "道路"
		s.loot[Vector2i(i+2,5)] = buff(["haste","range","clean"][i])
	assert(s.move(a,Vector2i(4,5)).size()==3)
	assert(a.personal==3 and a.count_kind("Buff")==2 and a.reach==a.base_reach+2)
	a.burning = 2
	a.rooted = true
	var swap = s.orders("swap")[1]
	assert(s.issue(swap) and not s.issue(swap))
	assert(not a.rooted and not a.burning and a.bonus("clean") and a.reach==a.base_reach)
	s.occupied[Vector2i(5,5)] = "道路"
	s.occupied[Vector2i(6,5)] = "道路"
	s.loot[Vector2i(5,5)] = buff("again")
	s.loot[Vector2i(6,5)] = buff("reset")
	a.cooldowns.fill(3)
	assert(s.move(a,Vector2i(6,5)).size()==2 and a.cooldowns.max()==0 and a.count_kind("Buff")==2)
	a.attacks_used = 1
	assert(s.issue(s.orders("again")[0]) and not a.attacked)
	var actor = add_unit(s,4,8)
	for x in [9,10,11]:
		var c := Vector2i(x,5)
		s.paint(c,s.field_tile(["bog","ice","thorn"][x-9],c))
	var hp = actor.hp
	assert(s.move(actor,Vector2i(10,5)).size()==3)
	assert(actor.anchor.x==11 and actor.steps_taken==3 and actor.hp==hp-2)

func fields() -> void:
	for pair in Die.Land.MIX:
		var s = state()
		var a = add_unit(s,5,2)
		for id in pair.split("+"):
			s.paint(a.anchor,s.field_tile(id,a.anchor))
		assert(a.terrain==Die.Land.MIX[pair] and s.land_at(a.anchor)==a.terrain)
	for code in ["spread","change","clear","gate"]:
		var s = state()
		var a = add_unit(s,5,2)
		var dest := Vector2i(3,5)
		s.occupied[dest] = "道路"
		var id := "gate" if code=="gate" else "grass"
		s.paint(a.anchor,s.field_tile(id,a.anchor))
		if code=="gate":
			s.paint(dest,s.field_tile(id,dest))
		if code!="gate":
			assert(s.orders(code).is_empty())
			continue
		assert(s.issue(s.orders(code)[0]))
		match code:
			"spread": assert(s.land_at(dest)=="grass")
			"change": assert(a.terrain=="volcano")
			"clear": assert(a.terrain=="")
			"gate": assert(a.anchor==dest and s.orders(code).is_empty())
	var altar = state()
	var caster = add_unit(altar,2,5)
	caster.terrain = "dragon"
	caster.cooldowns.fill(6)
	for i in 4:
		altar.next_turn()
	altar.begin_actions()
	assert(caster.extra_cast and altar.cast(altar.skills(caster)[0]))
	assert(not caster.extra_cast and altar.can_cast(caster))

func combat() -> void:
	var s = state()
	var a = add_unit(s,5,2)
	var b = add_unit(s,3,3,1)
	b.equip(buff("armor"),6)
	a.equip(buff("combo"),6)
	a.terrain = "volcano"
	assert(s.strike(a,b.anchor)==0 and a.attacks_used==1 and not b.bonus("divine"))
	b.equip(buff("last"),6)
	b.hp = 2
	assert(s.strike(a,b.anchor)==1 and b.hp==1 and b.burning==2)
	var duel = state()
	var archer = add_unit(duel,5,2)
	var foe = add_unit(duel,4,5,1)
	var rear = add_unit(duel,4,6,1)
	archer.base_reach = 4
	foe.terrain = "fog"
	assert(rear.anchor in duel.targets(archer,archer.anchor) and foe.anchor not in duel.targets(archer,archer.anchor))
	foe.terrain = "forest"
	archer.equip(buff("through"),6)
	archer.equip(buff("pierce"),6)
	foe.equip(buff("mirror"),6)
	var hit = duel.strike(archer,foe.anchor)
	assert(hit>0 and archer.hp<archer.max_hp and rear.hp==rear.max_hp-ceili(hit*0.5))
	var sk = state()
	var hero = add_unit(sk,0,2)
	add_unit(sk,4,3,1)
	hero.equip(buff("overload"),6)
	assert(sk.cast(sk.skills(hero)[0]))
	assert(not hero.bonus("overload") and hero.cooldowns[0]==sk.Tactics.SKILLS[hero.key][1]+1)

func dice() -> void:
	var s = state()
	s.phase = s.Phase.UNFOLD
	var die = Die.new(4,-1)
	die.points = 2
	s.batch.append(die)
	assert(s.orders("fate").is_empty())
	var counts := {"空白":0,"道具":0,"Buff":0,"元素":0,"战术":0,"特殊":0}
	seed(769)
	for i in 10000:
		var roll = Die.new(4,-1)
		roll.roll_content()
		var category: String = roll.kind
		if category == "场地":
			category = "元素" if roll.key in Die.Land.ELEMENTS else ("战术" if roll.key in Die.Land.TACTICAL else "特殊")
		counts[category] += 1
	for key in counts:
		assert(abs(counts[key]-{"空白":3500,"道具":0,"Buff":2500,"元素":2100,"战术":1600,"特殊":300}[key])<180)
	print(counts)

func pool_and_pickups() -> void:
	var pool = load("res://features/battle/match_pool.gd")
	for i in 128:
		var bans = pool.draw(200+i)
		assert(bans==pool.draw(200+i) and bans!=pool.draw(201+i))
		assert(bans["召唤"].is_empty() and bans["场地"].size()==11 and bans["Buff"].is_empty() and bans["道具"].is_empty())
		for j in 60:
			var die = Die.new(4,-1)
			die.bans = bans
			die.roll_content()
			assert(die.key not in bans.get(die.kind,[]))
	for side in 2:
		for kind in ["道具","Buff"]:
			var s = state()
			s.team = side
			var c := Vector2i(5,5)
			s.paint(c,s.field_tile("spring",c))
			var die = Die.new(4,-1)
			die.team = side
			die.kind = kind
			die.key = "power" if kind=="Buff" else "stone"
			die.anchor = c
			die.face = 0
			assert(s.commit(die)[c])
			assert(s.drop_at(c)==die and s.land_at(c)=="spring")
			s.team = 1-side
			var actor = add_unit(s,2,4,1-side)
			assert(s.move(actor,c).size()==1)
			assert(actor.count_kind(kind)==1 and actor.terrain=="spring")
			assert(s.loot.is_empty() and s.land_at(c)=="spring")
	print("PASS match bans, neutral pickups on terrain")

func flight() -> void:
	var land = Die.Land
	var zones = land.SURFACE_ONLY+land.AIR_AND_SURFACE+land.SPECIAL
	assert(zones.size()==land.ALL.size() and land.SURFACE_ONLY.size()==14)
	for key in land.ALL:
		assert(zones.count(key)==1)
		for id in Die.Monsters.ALL.size():
			var unit = Die.new(0,id)
			unit.terrain = key
			var immune: bool = Die.Monsters.flying(id) and key in land.SURFACE_ONLY
			assert(unit.ground(key)==not immune)
			assert((land.preview(key,id)=="飞行免疫")==immune)
			if immune:
				assert(land.stats(key,id).is_empty())
	var fused = state()
	var flying = add_unit(fused,1,5)
	fused.paint(flying.anchor,fused.field_tile("spring",flying.anchor))
	fused.paint(flying.anchor,fused.field_tile("volcano",flying.anchor))
	assert(flying.terrain=="fog" and fused.concealed(flying,3))
	for id in [0,1,14,17]:
		var s = state()
		var archer = add_unit(s,5,2)
		var foe = add_unit(s,id,5,1)
		assert(foe.anchor in s.targets(archer,archer.anchor) and not s.skills(archer).is_empty())
		foe.terrain = "fog"
		assert(foe.anchor not in s.targets(archer,archer.anchor) and not s.skills(archer).any(func(op): return op.dest==foe.anchor))
		assert(not s.concealed(foe,2))
		foe.terrain = "charge"
		s.strike(archer,foe.anchor)
		assert(not foe.rooted)
		foe.terrain = "font"
		assert(foe.end_life()>=ceili(foe.max_hp*.25))
	for id in [1,17]:
		var s = state()
		var bird = add_unit(s,id,2)
		var enemy = add_unit(s,5,5,1)
		bird.terrain = "fog"
		assert(s.forecast(bird,bird.anchor,enemy.anchor).counter==0)
		s.strike(bird,enemy.anchor)
		assert(bird.hp==bird.max_hp)
		var field = state()
		var thunder = add_unit(field,id,2)
		var target = add_unit(field,4,6,1)
		assert(target.anchor not in field.targets(thunder,thunder.anchor))
		thunder.terrain = "storm"
		assert(thunder.reach==4 and target.anchor in field.targets(thunder,thunder.anchor))
		assert(field.strike(thunder,target.anchor)>0 and target.rooted)
	print("PASS flight matrix, fog targeting, counters, lightning and surface immunity")
