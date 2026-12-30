extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var State = load("res://features/battle/duel_state.gd")
	var Die = State.Result
	check_turns(State,Die)
	for boost in [0,3]:
		var kills := 0
		var favored := 0
		var total := 0.0
		for i in 20:
			for j in 20:
				var best := 0.0
				for first in [true,false]:
					for slot in [-1,10,11]:
						var s = State.new()
						s.round_no = 6
						var a = Die.new(0,i)
						var b = Die.new(0,j)
						a.anchor = Vector2i(5,5)
						b.anchor = a.anchor+Vector2i.RIGHT
						a.boost = boost
						b.team = 1
						s.units = {a.anchor:a,b.anchor:b}
						for x in range(4,8):
							s.occupied[Vector2i(x,5)] = "道路"
						s.begin_actions()
						if not first:
							s.strike(a,b.anchor)
						if a.hp>0 and b.hp>0:
							for op in s.skills(a):
								if (op.index if op.index>=10 else -1)==slot:
									s.cast(op)
									break
						if first and a.hp>0 and b.hp>0:
							s.strike(a,b.anchor)
						best = maxf(best,1.0-float(b.hp)/b.max_hp)
				total += best
				if best>=1.0:
					kills += 1
					favored += int(Die.new(0,i).multiplier(Die.new(0,j))>1)
		assert(kills<=(0 if boost==0 else 10))
		print("PASS Combo boost ",boost," kills ",kills,"/400 favored ",favored,"/80 mean damage % ",total/4)
	quit()

func check_turns(State,Die) -> void:
	for attack_first in [true,false]:
		var state = State.new()
		state.round_no = 6
		var actor = Die.new(0,2)
		var target = Die.new(0,2)
		actor.anchor = Vector2i(5,5)
		target.anchor = Vector2i(6,5)
		target.team = 1
		state.units = {actor.anchor:actor,target.anchor:target}
		state.movement_points = 4
		state.begin_actions()
		var primary = state.primary_skills(actor)[0]
		if attack_first:
			assert(state.strike(actor,target.anchor)>0)
			assert(state.movement_left(actor)==0 and state.can_act(actor))
		assert(state.cast(primary))
		assert(actor.cooldowns==[3,0,0] and state.skills(actor).is_empty())
		assert(state.orders("home").is_empty())
		if not attack_first:
			assert(state.strike(actor,target.anchor)>0)
		assert(state.strike(actor,target.anchor)==0 and not state.can_act(actor))
		state.next_turn()
		state.next_turn()
		state.begin_actions()
		assert(actor.cooldowns==[2,0,0] and state.primary_skills(actor).is_empty())
		var strike = state.skills(actor).filter(func(op): return op.index==10)[0]
		assert(state.cast(strike) and actor.cooldowns==[2,3,0])
		assert(not state.cast(strike) and actor.attacks_left()==1)
		state.next_turn()
		state.next_turn()
		state.begin_actions()
		var choices = state.skills(actor)
		assert(choices.size()==1 and choices[0].index==11)
		assert(state.cast(choices[0]) and actor.cooldowns==[1,2,2])
		state.replays = 1
		assert(state.issue(state.orders("again")[0]))
		assert(actor.cooldowns==[1,2,2] and state.skills(actor).is_empty())
		actor.tick_skills()
		assert(actor.cooldowns==[0,1,1] and state.primary_skills(actor).size()==1)
	print("PASS attack-first, spell-first, separate cooldowns and replay")
