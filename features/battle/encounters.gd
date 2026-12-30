extends RefCounted

const Die = preload("res://features/dice/die_result.gd")
const CHANCE := 35
var sites := {}
var rng := RandomNumberGenerator.new()
var dice_count := 0
var strongest := 0
var last := {}

func _init() -> void:
	for i in Die.Monsters.ALL.size():
		var unit := Die.new(0,i)
		strongest = maxi(strongest,unit.attack+unit.defense+unit.reach+unit.move_cap(4))
	# The maximum unassisted score should be around the upper quartile of the roll.
	dice_count = maxi(2,roundi(strongest/4.25))

func spawn(state, _die: Die, painted: Array) -> void:
	if painted.is_empty() or rng.randi_range(1,100)>CHANCE:
		return
	var valid := []
	for cell in painted:
		if cell in sites or cell in state.rules.altars or cell in state.units or cell in state.loot:
			continue
		if not Die.Items.SITE_POOLS.has(state.land_at(cell)):
			continue
		valid.append(cell)
	if not valid.is_empty():
		var cell: Vector2i = valid[rng.randi_range(0,valid.size()-1)]
		var pool: Array = Die.Items.SITE_POOLS[state.land_at(cell)]
		sites[cell] = pool[rng.randi_range(0,pool.size()-1)]

func visit(state, unit: Die, defer_roll: bool) -> void:
	last = {}
	if not sites.has(unit.anchor):
		return
	var id: String = sites[unit.anchor]
	sites.erase(unit.anchor)
	var power := unit.attack+unit.surge+int(state.plans[unit.team]=="assault")
	var stats := [power,unit.defense,unit.reach,unit.move_cap(state.UNIT_MOVE_CAP)]
	last = {"id":id,"stats":stats,"threshold":stats.reduce(func(a,b): return a+b,0)}
	if not defer_roll:
		roll(unit,state.round_no)

func roll(unit: Die, turn: int) -> void:
	if last.is_empty() or last.has("rolls"):
		return
	var rolls := []
	for i in dice_count:
		rolls.append(rng.randi_range(1,6))
	last = resolve(unit,last.id,last.stats,rolls,turn)

func resolve(unit: Die, id: String, stats: Array, rolls: Array, turn: int) -> Dictionary:
	var threshold: int = stats.reduce(func(a,b): return a+b,0)
	var total: int = rolls.reduce(func(a,b): return a+b,0)
	var result := {"id":id,"stats":stats,"rolls":rolls,"total":total,"threshold":threshold,
		"success":total<threshold,"replaced":"","paired":false}
	if total>=threshold:
		return result
	# Keep the matching component whenever possible. Never evict a buff.
	var replace := -1
	for i in unit.gear.size():
		var entry: Dictionary = unit.gear[i]
		if entry.drop.kind!="道具":
			continue
		if entry.drop.key==id:
			result.paired = unit.paired(id)
			result.repeated = true
			return result
		if replace<0 or (unit.gear[replace].effect in Die.Items.EVENTS[id].pair and entry.effect not in Die.Items.EVENTS[id].pair):
			replace = i
	if not unit.has_slot("道具"):
		result.replaced = unit.gear[replace].drop.title
		unit.gear.remove_at(replace)
	var drop := Die.new(2,-1)
	drop.kind = "道具"
	drop.key = id
	drop.title = Die.Items.ALL[id].title
	unit.equip(drop,turn)
	result.paired = unit.paired(id)
	return result
