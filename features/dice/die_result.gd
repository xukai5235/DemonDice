extends RefCounted

const Items = preload("res://content/items/catalog.gd")
const Buffs = preload("res://content/buffs/catalog.gd")
const Monsters = preload("res://content/monsters/catalog.gd")
const Icons = preload("res://shared/ui/effect_icons.gd")
const Land = preload("res://content/terrain/catalog.gd")
const TERRAIN = Land.ALL
# Each net is rooted at the landing cell. Parents precede their children.
const NET = [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i(2,0),Vector2i.UP,Vector2i.DOWN]
const NETS = [NET,
	[Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(0,-1),Vector2i(2,0),Vector2i(3,0)],
	[Vector2i(0,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(1,1),Vector2i(0,-2),Vector2i(1,2)],
	[Vector2i(0,0),Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(-1,-1),Vector2i(0,2)],
	[Vector2i(0,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(-1,-1),Vector2i(1,1),Vector2i(0,2)],
	[Vector2i(0,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(-1,-1),Vector2i(0,2),Vector2i(1,2)],
	[Vector2i(0,0),Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(2,0),Vector2i(-1,-1)],
	[Vector2i(0,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(-1,-1),Vector2i(1,1),Vector2i(1,2)],
	[Vector2i(0,0),Vector2i(1,0),Vector2i(-1,0),Vector2i(2,0),Vector2i(1,1),Vector2i(-1,-1)],
	[Vector2i(0,0),Vector2i(1,0),Vector2i(-1,0),Vector2i(2,0),Vector2i(-1,-1),Vector2i(2,1)],
	[Vector2i(0,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),Vector2i(1,1),Vector2i(0,2)],
]
var net_index := 0
var team := 0
var home_cell := Vector2i(-1,-1)
var night := false
var hp := 0
var max_hp := 0
const Territory = preload("res://features/dice/territory.gd")
var territory: Territory
var base_attack := 0
var base_defense := 0
var base_reach := 1
var attacks_used := 0
var steps_taken := 0
const BOARD_SIZE := Vector2i(15,15)
const HOME := Vector2i(BOARD_SIZE.x >> 1,BOARD_SIZE.y-2)
const CORES := [HOME,BOARD_SIZE-Vector2i.ONE-HOME]
const HOME_DELAY := 3
var home_cooldown := 0
var cooldowns: Array[int] = [0,0,0]
var recalled := false

func tick_skills() -> void:
	for i in cooldowns.size():
		cooldowns[i] = maxi(0,cooldowns[i]-1)

func casts_left() -> int:
	if recalled or sealed_skill:
		return 0
	return int(extra_cast)+int(not cast_this_turn and (extra_cast or cooldowns.has(0)))

func cast_available() -> bool:
	return casts_left()>0

func attacks_left() -> int:
	return 0 if recalled else maxi(0,1+bonus("combo")-attacks_used)

var casts := 0
var cast_this_turn := false
var free_steps := 0
var rooted := false
var sealed_skill := false
var shield := 0
var surge := 0
var guard := 0
var haste_cap := 0
var boost := 0
var weakened := 0
var smith := false
var forged := false
var affinity_boost := false
var resolve := 0
var synergy := ""

func refresh_turn() -> void:
	home_cooldown = maxi(0,home_cooldown-1)
	tick_skills()
	recalled = false
	guard = 0
	shield = 0
	boost = 0
	surge = 0
	haste_cap = 0
	cast_this_turn = false
	free_steps = 0

var personal := 0
var burning := 0
var scratched := false
var altar := 0
var extra_cast := false
var amplified := false

func ground(id: String, land: String = terrain) -> bool:
	return land == id and not Land.flight_immune(id,monster)

func consume_buff(id: String) -> void:
	for i in gear.size():
		if gear[i].drop.kind == "Buff" and gear[i].drop.key == id:
			gear.remove_at(i)
			return

var banked := 0
var terrain := ""
var gear: Array[Dictionary] = []
var attack: int:
	get: return power_at(terrain)
var reach: int:
	get: return reach_at(terrain)
var defense: int:
	get: return defense_at(terrain)
var attacked: bool:
	get: return attacks_left()==0
var slot: int
var kind := "空白"
var title := "仅铺路"
var key := ""
var monster := -1
var face := -1
var points := 0
var terrain_cells: Array[Vector2i] = []
var terrain_hint := false
var anchor := Vector2i.ZERO
var turns := 0
var flipped := false
var spent := false

func _init(source: int, unit: int) -> void:
	slot = source
	monster = unit
	if unit >= 0:
		var entry: Dictionary = Monsters.ALL[unit]
		base_defense = entry.defense
		base_reach = 3 if entry.reach == "远程" else 1
		max_hp = Monsters.base_health(entry)
		base_attack = Monsters.base_power(entry)
		hp = max_hp
		kind = "召唤"
		title = Monsters.ALL[unit].title
		key = Monsters.ALL[unit].id
		face = 0

var bans := {}

func _draw(pool: Array) -> String:
	var excluded: Array = bans.get(kind,[])
	if excluded.is_empty():
		return pool.pick_random()
	return pool.filter(func(id): return id not in excluded).pick_random()

func roll_content() -> void:
	if monster >= 0:
		return
	var roll := randi_range(0,99)
	if bans.has("冒险"):
		if roll<60 or bans["冒险"]<3 or (roll>=85 and bans["冒险"]<4):
			return
		kind = "场地"
		face = randi_range(0,5)
		var category: Array = Land.ELEMENTS if roll<85 else Land.TACTICAL
		var allowed: Array = bans.get("可投地形",category)
		key = _draw(category.filter(func(id): return id in allowed))
		title = TERRAIN[key].title
		return
	if roll < 35:
		return
	face = randi_range(0,5)
	if roll < 60:
		kind = "Buff"
		key = _draw(Buffs.ALL.keys())
		title = Buffs.ALL[key].title
	else:
		kind = "场地"
		var pool: Array = Land.ELEMENTS if roll < 81 else (Land.TACTICAL if roll < 97 else Land.SPECIAL)
		key = _draw(pool)
		title = TERRAIN[key].title

func artwork() -> Texture2D:
	match kind:
		"召唤": return Monsters.portrait(Monsters.ALL[monster])
		"场地": return Icons.icon(key,TERRAIN[key].tint)
		"Buff": return Icons.icon(key,Color("b291ed"))
		"道具": return Icons.icon(key,Color("ffc268"))
	return null

func offsets() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for original: Vector2i in NETS[net_index]:
		var d := Vector2i(-original.x,original.y) if flipped else original
		for i in turns:
			d = Vector2i(-d.y,d.x)
		cells.append(d)
	return cells

func cells() -> Array[Vector2i]:
	var points := offsets()
	for i in points.size():
		points[i] += anchor
	return points

func terrain_stat(stat: String, land: String) -> int:
	var value: int = Land.stats(land,monster).get(stat,0)
	return value+int(affinity_boost and land in Land.ELEMENTS and value>0 and stat in Land.LABEL)

func innate(stat: String) -> int:
	if monster < 0:
		return 0
	var spec: Dictionary = Monsters.TRAITS[key]
	return spec.amount if spec.stat == stat else 0

func home_bonus(position: Vector2i = anchor) -> Vector2i:
	return territory.at(position,team) if territory else Vector2i.ZERO

func power_at(land: String, extra_steps := 0, position: Vector2i = anchor) -> int:
	var charge := innate("charge") if steps_taken+extra_steps >= 2 else 0
	var fury := innate("fury") if hp*2 <= max_hp else 0
	var total := maxi(1,base_attack + boost + resolve + int(synergy=="forge" and count_kind("道具")>0) + bonus("power") + terrain_stat("power",land) + charge + fury)
	return (ceili(total*1.5) if bonus("rage") else total)+home_bonus(position).x

func defense_at(land: String, position: Vector2i = anchor) -> int:
	var core: Vector2i = CORES[team] if home_cell.x<0 else home_cell
	var fort := innate("rook") if position.distance_squared_to(core) == 1 else 0
	return base_defense + int(synergy=="wall") + 2*int(synergy=="resolve" and hp*2<=max_hp) + home_bonus(position).y - 2*bonus("rage") + guard + int(forged) - weakened + bonus("armor") + terrain_stat("armor",land) + innate("shell") + fort

func specialty(stat: String) -> int:
	return innate(stat)+bonus(stat)

func end_life() -> int:
	var recovery := regeneration()
	if synergy=="nature" and terrain in Land.ELEMENTS:
		for stat in ["power","armor","life","cap","range"]:
			if terrain_stat(stat,terrain)>0:
				recovery += 2
				break
	if bonus("rescue") and hp*2<=max_hp:
		recovery += 5 if paired("dew") else 3
	if bonus("moon") and not terrain.is_empty():
		recovery += 4 if paired("herb") else 2
	return recovery+terrain_stat("life",terrain)-burning+(ceili(max_hp*0.25) if terrain == "font" else 0)

func regeneration() -> int:
	return bonus("regen") + innate("renew")

func glide_steps() -> int:
	return bonus("glide")*(2 if paired("feather") else 1)

func move_cap(base: int) -> int:
	return 0 if rooted else maxi(0,base+int(synergy=="wind" and not Monsters.flying(monster))+glide_steps()+haste_cap+3*bonus("sprint")+terrain_stat("cap",terrain))

func mobility() -> int:
	return bonus("haste") + innate("stride")

func repair() -> int:
	var amount := bonus("repair") + specialty("mend")
	var core: Vector2i = CORES[team] if home_cell.x<0 else home_cell
	if bonus("sentinel") and anchor.distance_squared_to(core) in [1,2]:
		amount += 4 if paired("heart") else 2
	return amount

func reach_at(land: String) -> int:
	return clampi(base_reach + bonus("range") + bonus("eye") + terrain_stat("range",land),1,2 if night else 99)

func bonus(effect: String) -> int:
	var amount := 0
	for entry in gear:
		if entry.effect == effect:
			amount = maxi(amount,entry.amount)
	return amount

func paired(id: String) -> bool:
	if not bonus(Items.ALL[id].effect):
		return false
	for item in gear:
		if item.drop.kind=="道具" and item.effect in Items.EVENTS[id].pair:
			return true
	return false

func count_kind(category: String) -> int:
	var total := 0
	for entry in gear:
		if entry.drop.kind == category:
			total += 1
	return total

func has_slot(category: String) -> bool:
	return count_kind(category) < 2

func equip(drop: RefCounted, turn: int) -> Dictionary:
	var entry := {"drop":drop}
	if drop.kind == "Buff":
		var id: String = drop.key
		if id == "reset":
			cooldowns.fill(0)
			return {}
		if id == "again":
			return {}
		var existing := false
		for old in gear:
			if old.drop.kind == "Buff" and old.drop.key == id:
				existing = true
		if not existing and not has_slot("Buff"):
			return {}
		consume_buff(id)
		entry.effect = {"power":"rage","armor":"divine","range":"eye","haste":"sprint","regen":"drain","pierce":"break_all"}.get(id,id)
		entry.amount = 2 if id == "range" else 1
		entry.duration = Buffs.ALL[id].duration + innate("extend")
		entry.expires = turn + entry.duration
		if id == "haste" and not existing:
			personal += 3
		if id == "clean":
			weakened = 0
			rooted = false
			sealed_skill = false
			burning = 0
	else:
		if not has_slot("道具"):
			return {}
		forged = forged or smith
		entry.effect = Items.ALL[drop.key].effect
		entry.amount = Items.ALL[drop.key].amount
	gear.append(entry)
	return entry

func expire(turn: int) -> void:
	for i in range(gear.size()-1,-1,-1):
		if gear[i].has("expires") and gear[i].expires <= turn:
			gear.remove_at(i)

func multiplier(foe: RefCounted) -> float:
	return Monsters.matchup(Monsters.ALL[monster].element,Monsters.ALL[foe.monster].element)

func damage_against(foe: RefCounted, power: int, gap := 1, target_land: String = "current", target_cell := Vector2i.ZERO) -> int:
	var armor: int = foe.defense if target_land == "current" else foe.defense_at(target_land,target_cell)
	if gap >= 2:
		armor += foe.specialty("ward")
	armor -= maxi(0,armor) if bonus("break_all") else mini(maxi(0,armor),specialty("pierce"))
	var normal := maxi(1,power - armor)
	var forest: bool = gap >= 2 and foe.ground("forest",foe.terrain if target_land == "current" else target_land)
	return maxi(1,floori(normal*multiplier(foe)*(0.6 if forest else 1.0)))

static func column(x: int) -> String:
	return String.chr(65+x) if x < 26 else "A"+String.chr(65+x-26)
