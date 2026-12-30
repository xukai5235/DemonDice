extends SceneTree


const Die = preload("res://features/dice/die_result.gd")
const Center := Vector2i(7,7)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var state = load("res://features/battle/duel_state.gd").new()
	state.round_no = 4
	var territory = state.territory
	var unit := Die.new(state.preferred,7)
	unit.anchor = Center
	unit.face = 0
	assert("防御 +1" in state.territory_preview(unit))
	assert(territory.owners.is_empty())
	state.commit(unit)
	assert(unit.defense==unit.base_defense+1)
	assert(territory.count(Center,0)==6,str(territory.owners))
	var terrain := Center+Vector2i.RIGHT
	state.paint(terrain,state.field_tile("fog",terrain))
	var die := Die.new(2,-1)
	die.anchor = terrain
	state.team = 1
	die.team = 1
	var preview: String = state.territory_preview(die)
	assert("夺取 3 格" in preview,preview)
	state.commit(die)
	assert(territory.owners[Center]==1 and unit.defense==unit.base_defense)
	assert(state.land_at(terrain)=="fog" and state.ground_at(terrain).team==0)
	state.team = 0
	state.begin_actions()
	state.movement_points = 5
	assert(state.paths(unit).has(terrain))
	state.commit(die)
	assert(territory.owners[Center]==1)
	territory.owners.clear()
	var n := 0
	for x in range(-3,4):
		for y in range(-3,4):
			var cell := Center+Vector2i(x,y)
			territory.owners[cell] = 0
			if absi(x)+absi(y)<=3:
				n += 1
			assert(territory.count(Center,0)==n)
			assert(unit.attack==unit.base_attack+int(n>=11)+int(n>=21))
			assert(unit.defense==unit.base_defense+int(n>=6)+int(n>=16))
	assert(n==25 and territory.count(Center,1)==0)
	var foe := Die.new(1,7)
	foe.team = 1
	foe.anchor = Center+Vector2i.DOWN*2
	state.units[foe.anchor] = foe
	state.occupied[foe.anchor] = "道路"
	state.refresh_passives()
	var end := Center+Vector2i.DOWN
	territory.owners.clear()
	for x in range(-2,3):
		for y in range(1,5):
			territory.owners[Center+Vector2i(x,y)] = 0
	assert(unit.home_bonus()!=unit.home_bonus(end))
	var estimate = state.forecast(unit,end,foe.anchor,1)
	assert(not state.move(unit,end).is_empty())
	var hp := unit.hp
	var enemy_hp := foe.hp
	state.strike(unit,foe.anchor)
	assert(enemy_hp-foe.hp==estimate.hit and hp-unit.hp==estimate.counter and estimate.counter>0)
	print("PASS territory thresholds, capture, terrain, enemy roads, forecast and counter")
	quit()
