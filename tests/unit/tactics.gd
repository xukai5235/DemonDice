extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var State = load("res://features/battle/duel_state.gd")
	var Die = load("res://features/dice/die_result.gd")
	var audio = root.get_node("GameAudio")
	audio.enabled = false
	for sound in audio.music.values():
		sound.stop()
	for side in 2:
		var defense = State.new()
		defense.team = side
		defense.round_no = 4
		var guard = Die.new(0,9)
		guard.team = side
		guard.anchor = Vector2i(4,6)
		defense.units[guard.anchor] = guard
		defense.begin_actions()
		var core = defense.View.CORES[side]
		var places = defense.orders("home")
		assert(places.size()==8 and not defense.is_open(core))
		assert(defense.issue(places[0]) and not defense.issue(places[0]))
		assert(guard.attacked and defense.guarded(side))
		defense.next_turn()
		defense.begin_actions()
		var lancer = Die.new(0,12)
		lancer.team = 1-side
		lancer.anchor = core+Vector2i.RIGHT
		defense.units[lancer.anchor] = lancer
		var drum = Die.new(4,-1)
		drum.kind = "道具"
		drum.key = "drum"
		lancer.equip(drum,4)
		assert(defense.forecast(lancer,lancer.anchor,core).hit==0)
		assert(defense.strike(lancer,core)==0 and lancer.attacks_used==0)
		for option in defense.skills(lancer):
			assert(option.dest!=core)
		var dragon = Die.new(1,0)
		dragon.team = 1-side
		dragon.anchor = core+Vector2i.LEFT
		defense.units[dragon.anchor] = dragon
		assert(defense.strike(dragon,core)==(5 if dragon.team == defense.first_team else 11))
		defense.units.erase(guard.anchor)
		assert(defense.strike(lancer,core)>0)
		for i in 3:
			guard.refresh_turn()
			assert(guard.home_cooldown==2-i)
	print("PASS recall, garrison and siege")
	var keys := {}
	for i in 20:
		var s = State.new()
		s.set_plan(0,"arcane")
		s.round_no = 6
		var a = Die.new(0,i)
		var b = Die.new(1,2)
		a.anchor = Vector2i(4,5)
		b.team = 1
		b.anchor = Vector2i(7 if a.key=="tide_sprite" else 5,5)
		s.units[a.anchor] = a
		s.units[b.anchor] = b
		for x in range(4,8):
			s.occupied[Vector2i(x,5)] = "道路"
		s.begin_actions()
		var options = s.skills(a)
		assert(not options.is_empty(),a.key)
		assert(s.cast(options[0]) and not s.cast(options[0]),a.key)
		assert(a.cooldowns[0] == s.Tactics.SKILLS[a.key][1]-1 and not a.attacked and a.cast_this_turn)
		keys[a.key] = true
	assert(keys.size()==20)
	for i in 20:
		for index in [State.Tactics.STRIKE,State.Tactics.TECHNIQUE]:
			var s = State.new()
			s.round_no = 6
			var a = Die.new(0,i)
			var b = Die.new(1,2)
			a.anchor = Vector2i(4,5)
			b.anchor = Vector2i(5,5)
			b.team = 1
			s.units[a.anchor] = a
			s.units[b.anchor] = b
			s.begin_actions()
			var options = s.skills(a).filter(func(op): return op.index==index)
			assert(options.size()==1,a.key)
			assert(s.cast(options[0]) and not s.cast(options[0]),a.key)
			assert(a.cooldowns[s.Tactics.slot(index)]==s.Tactics.spec(a.key,index)[1] and not a.attacked and a.cast_this_turn)
			if index==State.Tactics.STRIKE:
				assert(b.hp<b.max_hp,a.key)
	var pairs := {"assault":[6,7],"wall":[4,8],"fate":[6,7],"wind":[0,7],"nature":[6,7],"forge":[5,7],"arcane":[5,6],"resolve":[7,8]}
	for code in pairs:
		var s = State.new()
		s.set_plan(0,code,pairs[code])
		assert(s.synergies[0] and not State.Tactics.linked(code,[]),code)
		var actor = Die.new(0,pairs[code][1])
		actor.anchor = Vector2i(7,7)
		s.units[actor.anchor] = actor
		s.begin_actions()
		assert(s.orders(code).is_empty(),code)
		match code:
			"fate": assert(s.movement_points>=5)
			"wind": assert(actor.move_cap(4)==5)
			"wall": assert(actor.defense==actor.base_defense+actor.innate("shell")+1)
			"resolve":
				var baseline = actor.defense
				actor.hp = 1
				assert(actor.defense==baseline+2)
			"arcane":
				actor.casts = 2
				assert(s.skill_delay(actor,10)==1)
			"forge":
				var drop = Die.new(4,-1)
				drop.kind = "道具"
				drop.key = "mail"
				var baseline = actor.attack
				actor.equip(drop,1)
				assert(actor.forged and actor.attack==baseline+1)
			"nature":
				actor.terrain = "grass"
				assert(actor.end_life()>=actor.regeneration()+3)
			"assault":
				s.preferred = 0
				actor.anchor = Vector2i(7,12)
				s.units.clear()
				s.commit(actor)
				assert(actor.shield==3)
	await create_timer(0.2).timeout
	OS.delay_msec(100)
	print("PASS 60 skills, 8 passive roster synergies")
	quit()
