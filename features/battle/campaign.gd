extends RefCounted

const Catalog = preload("res://content/monsters/catalog.gd")
const START := ["tide_sprite","briar_hare","gem_tortoise","bolt_cat"]
const LEVELS := ["初临魔域","试炼之地","元素裂谷","恶魔契约","深渊魔王"]
const PRIZES := [100,150,200,250,500]
var legacy := 0
var streak := 0
var best := 0
var data := ConfigFile.new()
const COST := 100
const WEIGHTS := {"王牌":5,"精英":15,"小怪":80}
const FILE := "user://campaign.cfg"
var path: String
var load_failed := false
var points := 0
var cleared := 0
var trained := false
var owned: Array[int] = []
var saved_party: Array[int] = []
var rng := RandomNumberGenerator.new()

func _init(file := FILE) -> void:
	path = file
	if not path.is_empty() and FileAccess.file_exists(path):
		if data.load(path)!=OK:
			load_failed = true
			push_warning("无法读取单人进度，已暂停写入以保留原存档")
	var ids: Array = data.get_value("player","collection",[])
	points = maxi(0,int(data.get_value("player","points",0)))
	legacy = clampi(int(data.get_value("player","cleared",0)),0,10)
	cleared = clampi(int(data.get_value("adventure","cleared",legacy/2)),0,5)
	streak = maxi(0,int(data.get_value("adventure","streak",0)))
	best = maxi(streak,int(data.get_value("adventure","best",0)))
	trained = data.get_value("player","trained",false)
	for i in Catalog.ALL.size():
		if Catalog.ALL[i].id in START or Catalog.ALL[i].id in ids:
			owned.append(i)
	for key in data.get_value("player","party",START.slice(0,2)):
		for i in owned:
			if Catalog.ALL[i].id==key and saved_party.size()<3 and Catalog.fits(saved_party,saved_party.size(),i):
				saved_party.append(i)
	if saved_party.size()<2:
		saved_party.clear()
		for i in owned:
			if saved_party.size()<2 and Catalog.ALL[i].id in START:
				saved_party.append(i)

func _ids(indices: Array[int]) -> Array:
	var ids := []
	for i in indices:
		ids.append(Catalog.ALL[i].id)
	return ids

func save() -> bool:
	if load_failed:
		return false
	if path.is_empty():
		return true
	data.set_value("player","points",points)
	data.set_value("adventure","cleared",cleared)
	data.set_value("adventure","streak",streak)
	data.set_value("adventure","best",best)
	data.set_value("player","trained",trained)
	data.set_value("player","collection",_ids(owned))
	data.set_value("player","party",_ids(saved_party))
	if data.save(path+".tmp")!=OK:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))==OK

func unlocked(level: int) -> bool:
	return level>=0 and level<=LEVELS.size() and level<=cleared

static func prize(level: int) -> int:
	return PRIZES[level] if level>=0 and level<5 else 0

func finish(level: int, winner: int) -> String:
	if not unlocked(level) or winner not in [0,1,2]:
		return ""
	if level==5:
		var previous := Vector2i(streak,best)
		streak = streak+1 if winner==0 else 0
		best = maxi(streak,best)
		if not save():
			streak = previous.x
			best = previous.y
			return "连胜保存失败"
		return "当前连胜 %d    ·    最高连胜 %d" % [streak,best]
	var earned := prize(level) if winner==0 and level==cleared else 0
	var old := cleared
	if winner==0:
		cleared = maxi(cleared,level+1)
	points += earned
	if not save():
		points -= earned
		cleared = old
		return "保存失败，奖励未写入，请检查存档目录"
	var line := "抽卡点数 +%d    ·    余额 %d" % [earned,points]
	if cleared>old:
		line += "    ·    "+("已解锁无限挑战" if cleared==LEVELS.size() else "已解锁"+LEVELS[cleared])
	return line

func remaining() -> Dictionary:
	var pools := {}
	for tier in WEIGHTS:
		pools[tier] = []
	for id in Catalog.ALL.size():
		if id not in owned:
			pools[Catalog.ALL[id].tier].append(id)
	return pools

static func total_weight(pools: Dictionary) -> int:
	var total := 0
	for tier in WEIGHTS:
		if not pools[tier].is_empty():
			total += WEIGHTS[tier]
	return total

static func tier_for(roll: int, pools: Dictionary) -> String:
	for tier in WEIGHTS:
		if pools[tier].is_empty():
			continue
		roll -= WEIGHTS[tier]
		if roll<0:
			return tier
	return ""

func draw() -> Dictionary:
	if points<COST:
		return {}
	var pools := remaining()
	var total := total_weight(pools)
	if total==0:
		return {}
	var tier := tier_for(rng.randi_range(0,total-1),pools)
	var pool: Array = pools[tier]
	var id: int = pool[rng.randi_range(0,pool.size()-1)]
	owned.append(id)
	points -= COST
	if not save():
		points += COST
		owned.pop_back()
		return {}
	return {"id":id}
