extends RefCounted

const Monsters = preload("res://content/monsters/catalog.gd")
const Land = preload("res://content/terrain/catalog.gd")
const Items = preload("res://content/items/catalog.gd")
const Buffs = preload("res://content/buffs/catalog.gd")
static func _sample(pool: Array, count: int, rng: RandomNumberGenerator) -> Array:
	var bag := pool.duplicate()
	var result := []
	for i in count:
		result.append(bag.pop_at(rng.randi_range(0,bag.size()-1)))
	return result

# Both peers derive the same exclusions without consuming gameplay randomness.
static func draw(match_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = match_seed
	var fields := []
	var fusion_only := []
	for id in Land.ALL:
		if id not in Land.ELEMENTS and id not in Land.TACTICAL and id not in Land.SPECIAL:
			fusion_only.append(id)
	# Keep at least one playable recipe.
	while true:
		fields = _sample(Land.ELEMENTS,2,rng)+_sample(Land.TACTICAL,4,rng)+_sample(Land.SPECIAL,3,rng)+_sample(fusion_only,2,rng)
		for recipe in Land.MIX:
			var pair: PackedStringArray = recipe.split("+")
			if pair[0] not in fields and pair[1] not in fields and Land.MIX[recipe] not in fields:
				return {"召唤":[],"场地":fields,"Buff":[],"道具":[]}
	return {}

static func names(bans: Dictionary, category: String, available: bool) -> String:
	var data: Variant = {"召唤":Monsters.ALL,"场地":Land.ALL,"Buff":Buffs.ALL,"道具":Items.ALL}[category]
	var ids: Array = range(data.size()) if category=="召唤" else data.keys()
	var titles := PackedStringArray()
	for id in ids:
		if (id in bans[category])!=available:
			titles.append(data[id].title)
	return "、".join(titles)
