extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for player in root.get_node("GameAudio").music.values():
		player.stop()
	var state = load("res://features/battle/duel_state.gd").new()
	var die = state.Result
	var pairs := 0
	var kills := [0,0,0]
	for i in die.Monsters.ALL.size():
		for j in die.Monsters.ALL.size():
			var a = die.new(0,i)
			var b = die.new(0,j)
			if a.multiplier(b)!=2.0:
				continue
			pairs += 1
			a.anchor = Vector2i(3,5)
			b.anchor = a.anchor+Vector2i.RIGHT*a.reach
			b.team = 1
			state.units = {a.anchor:a,b.anchor:b}
			for k in 3:
				var hit = state.forecast(a,a.anchor,b.anchor,0,[0,3,4][k])
				kills[k] += int(hit.hit>=b.hp)
	print("Favored pairs ",pairs," lethal at base / +3 / +4: ",kills)
	assert(pairs==80 and kills[0]==0 and kills[1]<=8 and kills[2]<=16)
	OS.delay_msec(160)
	quit()
