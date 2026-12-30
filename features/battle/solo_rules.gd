extends RefCounted

const Pool = preload("res://features/battle/match_pool.gd")
const Tactics = preload("res://features/battle/tactics.gd")
const LESSONS = [
	["初临魔域","木克岩。荆棘兔攻击晶石龟造成双倍伤害，反向减半。击败晶石龟或击破核心即可获胜。","展开可夺地。周围 3 格内有 6 格己方领地，防御 +1。"],
	["试炼之地","本关开启反击。第 2、5、8、11 轮各选一件装备，可留给未登场的队友。","悬停准星，对比伤害和反击后再出手。"],
	["元素裂谷","普通骰有 25% 展开属性地形。第 4 轮开放中线上的三座祭坛。","先铺路，再停在祭坛上抢祝福。先到先得，双方共享冷却。"],
	["恶魔契约","解锁三选一施法、回城、被动策略和全部装备。普通骰可生成战术地形，重叠地形可融合。","留意核心周围的守军，必要时回城救援。"],
	["深渊魔王","魔王生命低于一半时进入第二阶段，攻击 +2，获得 5 点护盾。","先削弱护卫，再集中攻击魔王。"],
	["无限挑战","双方各出战三只怪兽。连胜将提高对手难度。战败或平局重置连胜。","根据本局的装备、地形和祭坛选择阵容。"]
]
const TWISTS = [
	["烈焰侵袭","每 3 轮将一处无人道路变为火山。"],
	["鲜血契约","主动攻击造成伤害后回复 2 生命。"],
	["狂暴战场","全体攻击 +2、防御 −1。"],
	["极夜降临","普通攻击与反击射程最多 2 格。"],
	["大地崩裂","每 4 轮移除一格不影响道路连通的空路。"],
	["魔力潮汐","技能冷却减少 1 轮，最低 1 轮。"]
]
const BUTTONS = [4,4,3,4]
const ENEMIES = [[8],[7,9],[5,8],[1,16],[11,16]]
const BASIC = [["stone","flag","drum","claw"],["shield","mail","dust","potion"],["bow","ring","boots","kit"]]
const FULL = [["stone","flag","drum","blades","claw","order"],BASIC[1],BASIC[2]]
const ROUNDS = [2,5,8,11]
var level := 0
var size := 15
var hp := 40
var capacity := 2
var streak := 0
var enemies: Array[int] = []
var enemy_plan := ""
var modifiers := []
var offers := {}
var altars := {}
var fields := []
var rnd := RandomNumberGenerator.new()

func _init(stage := 0, roll := 0, wins := 0) -> void:
	if not stage:
		return
	level = clampi(stage,1,6)
	streak = wins
	rnd.seed = roll
	size = mini(15,7+level*2)
	hp = [15,25,30,40,40,40][level-1]
	capacity = 1 if level==1 else (3 if level==6 else 2)
	if level==6:
		var pool := range(Pool.Monsters.ALL.size())
		while enemies.size()<capacity:
			var id: int = _pop(pool)
			if Pool.Monsters.fits(enemies,enemies.size(),id):
				enemies.append(id)
	else:
		enemies.assign(ENEMIES[level-1])
	if level>=4:
		var matched := Tactics.PLANS.keys().filter(func(key): return Tactics.linked(key,enemies))
		enemy_plan = _pop(matched) if level==6 else ("resolve" if level==5 else "wind")
	if level>=5:
		var options := range(TWISTS.size())
		modifiers.append(_pop(options))
		if level==6 and rnd.randi_range(0,1):
			modifiers.append(_pop(options))
	if level>=2:
		var groups: Array = (BASIC if level<4 else FULL).duplicate(true)
		for turn in ROUNDS:
			offers[turn] = [_pop(groups[0]),_pop(groups[1]),_pop(groups[2])]
	if level>=3:
		var mid := size>>1
		var types := blessing_pool()
		for x in [3,mid,size-4]:
			var effect: String = _pop(types)
			altars[Vector2i(x,mid)] = {"effect":effect,"next":_pop(types),"ready":4,"claimed":-1}
		fields = Pool.Land.ELEMENTS.duplicate()
		if level==6:
			_pop(fields)
			_pop(fields)
			if 0 in modifiers and "volcano" not in fields:
				fields[0] = "volcano"
		if level>=4:
			var tactical := Pool.Land.TACTICAL.duplicate()
			if level==6:
				while tactical.size()>4:
					_pop(tactical)
			fields.append_array(tactical)

func blessing_pool() -> Array:
	var pool := Pool.Buffs.ALL.keys()
	if not enabled(4):
		pool.erase("reset")
		pool.erase("overload")
	return pool

func refresh_altars(turn: int) -> void:
	for altar in altars.values():
		if altar.claimed<0 or turn<altar.ready:
			continue
		altar.effect = altar.next
		var pool := blessing_pool()
		pool.erase(altar.effect)
		altar.next = _pop(pool)
		altar.claimed = -1

func _pop(values: Array):
	return values.pop_at(rnd.randi_range(0,values.size()-1))

func enabled(stage: int) -> bool:
	return level==0 or level>=stage

func allows_plan(key: String) -> bool:
	return enabled(4) and key in Tactics.PLANS

func title() -> String:
	return LESSONS[level-1][0]

func text() -> String:
	var lines := PackedStringArray([LESSONS[level-1][1]])
	for id in modifiers:
		lines.append(TWISTS[id][0]+" · "+TWISTS[id][1])
	return "\n".join(lines)

func pool(original: Dictionary) -> Dictionary:
	if not level:
		return original
	var allowed := fields.duplicate()
	if level>=4:
		allowed.append_array(Pool.Land.MIX.values())
	return {"召唤":[],"冒险":level,"可投地形":fields.duplicate(),"场地":Pool.Land.ALL.keys().filter(func(id): return id not in allowed),
		"道具":[],"Buff":[]}
