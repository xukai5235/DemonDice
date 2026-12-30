extends RefCounted

const ALL = [
	{"hp":25,"id":"ember_drake","flying":true,"title":"赤焰龙","defense":2,"tier":"王牌","element":"火","reach":"近战","role":"破阵","lore":"它总在第一块石砖落稳之前就张开双翼。角尖冒出火星时，便是冲锋的信号。"},
	{"id":"storm_griffin","flying":true,"title":"雷羽狮鹫","defense":1,"tier":"王牌","element":"雷","reach":"远程","role":"狙击","lore":"雷雨前，它会飞上浮岛最高的钟楼。双翼收拢时，羽尖之间会跳起一道电弧。"},
	{"hp":26,"id":"reef_whale","attack":7,"title":"沧浪鲸","defense":3,"tier":"王牌","element":"水","reach":"近战","role":"守护","lore":"它在云海中游弋，偶尔托起迷航的船。传说它的长鸣能让暴风平息。"},
	{"hp":22,"id":"grove_stag","attack":5,"title":"森芽白鹿","defense":2,"tier":"精英","element":"木","reach":"远程","role":"支援","lore":"鹿角上的嫩叶总朝着水源生长。沿着它的足迹走，常能找到藏在林间的泉眼。"},
	{"hp":23,"id":"stone_rhino","title":"岩甲犀","defense":3,"tier":"精英","element":"岩","reach":"近战","role":"前卫","lore":"它习惯把最坚硬的矿石磨进肩甲。只要它守住石桥，身后的同伴就能安心休息。"},
	{"id":"cinder_fox","title":"炽尾狐","defense":1,"tier":"精英","element":"火","reach":"远程","role":"游击","lore":"它喜欢在暮色中留下几簇狐火。等追兵追上最后一簇，它早已绕到了另一边。"},
	{"hp":19,"id":"tide_sprite","attack":5,"title":"潮汐灵","defense":1,"tier":"小怪","element":"水","reach":"远程","role":"辅助","lore":"潮汐灵住在清晨的露珠里。遇见口渴的旅人，它会小心地捧来一滴清水。"},
	{"hp":20,"id":"briar_hare","attack":7,"title":"荆棘兔","defense":1,"tier":"小怪","element":"木","reach":"近战","role":"牵制","lore":"一只耳朵听风，另一只耳朵贴地。它能穿过最密的荆棘丛，连一瓣花都碰不落。"},
	{"hp":19,"id":"gem_tortoise","title":"晶石龟","defense":2,"tier":"小怪","element":"岩","reach":"近战","role":"防守","lore":"它把晒过太阳的晶石背回洞穴。到了寒夜，伙伴们就围在它身边取暖。"},
	{"hp":19,"id":"bolt_cat","attack":7,"title":"闪电猫","defense":1,"tier":"小怪","element":"雷","reach":"近战","role":"突袭","lore":"它的尾巴会在起跑前闪一下。想要看清它的去向，最好盯着地上跳动的火花。"},
	{"hp":25,"id": "thorn_abbey", "title": "荆棘圣堂", "element": "木", "defense": 2, "reach": "远程", "role": "树城", "lore": "第一声钟响时，村民在门前许愿。第二声响起，圣堂连同整条街一起消失。", "tier": "王牌"},
	{"hp":25,"id": "sand_regent","attack":7, "title": "倒悬砂皇", "element": "岩", "defense": 3, "reach": "近战", "role": "征税", "lore": "他将陵墓翻了个面。从此，闯入者携带的每件宝物都成了自己的罪证。", "tier": "王牌"},
	{"id": "drum_lancer","attack":7, "title": "鸣鼓雷将", "element": "雷", "defense": 2, "reach": "近战", "role": "突袭", "lore": "第三面鼓响之前，敌人还能看见他的枪尖。第四面鼓从未响过。", "tier": "王牌"},
	{"hp":22,"id": "abyss_ship","attack":5, "title": "沉海号", "element": "水", "defense": 2, "reach": "远程", "role": "炮击", "lore": "海难簿上只有一艘船会在沉没后继续靠港。它的船票上没有返程日期。", "tier": "精英"},
	{"id": "sun_oracle", "title": "焚日神谕", "element": "火", "defense": 1, "reach": "远程", "role": "收割", "lore": "她用失落的太阳铸成面具。每收走一个名字，就有一片羽毛重燃。", "tier": "精英", "flying": true},
	{"hp":22,"id": "thorn_puppet", "title": "断契人偶", "element": "木", "defense": 2, "reach": "近战", "role": "驱散", "lore": "剪刀没有剪断提线。它剪断的是操偶师和恶魔签下的契约。", "tier": "精英"},
	{"hp":20,"id": "rook_guard","attack":6, "title": "堡垒禁卫", "element": "岩", "defense": 2, "reach": "近战", "role": "守城", "lore": "棋手遗落的最后一枚城堡，仍在守卫一座早已无人记得的王城。", "tier": "小怪"},
	{"hp":19,"id": "violet_tome","attack":5, "title": "噬咒魔典", "element": "雷", "defense": 1, "reach": "远程", "role": "延时", "lore": "它只吃咒语的最后一个音节。那些没能结束的魔法，便永远夹在书页间。", "tier": "小怪", "flying": true},
	{"id": "tide_clock", "title": "逆潮沙漏", "element": "水", "defense": 1, "reach": "远程", "role": "蓄力", "lore": "每一滴向上流的海水，都是某个人没来得及迈出的那一步。", "tier": "小怪"},
	{"hp":19,"id": "fuse_imp","attack":6, "title": "引信鬼", "element": "火", "defense": 1, "reach": "近战", "role": "反扑", "lore": "它总说引信还很长。可每次笑起来，炉膛里的火就会蹿高一截。", "tier": "小怪"},
]

const TRAITS = {
	"ember_drake":{"name":"焚城","stat":"siege","amount":3,"text":"无视驻防，攻击核心时额外造成 %d 点伤害。"},
	"storm_griffin":{"name":"高空狙击","stat":"snipe","amount":2,"text":"与目标相距至少 3 格时，攻击力 +%d。"},
	"reef_whale":{"name":"潮汐屏障","stat":"ward","amount":2,"text":"受到来自 2 格及以外的攻击时，防御 +%d。"},
	"grove_stag":{"name":"林间祝福","stat":"aura","amount":2,"text":"己方回合结束时，相邻四格的友军恢复 %d 点生命。"},
	"stone_rhino":{"name":"冲锋","stat":"charge","amount":1,"text":"己方回合累计移动 2 格后，攻击力 +%d 至回合结束。"},
	"cinder_fox":{"name":"熔甲","stat":"pierce","amount":2,"text":"攻击怪兽时忽略最多 %d 点正防御。"},
	"tide_sprite":{"name":"泉心","stat":"mend","amount":1,"text":"己方回合结束时，己方核心恢复 %d 点生命。"},
	"briar_hare":{"name":"新芽","stat":"renew","amount":2,"text":"己方回合结束时，自身恢复 %d 点生命。"},
	"gem_tortoise":{"name":"晶甲","stat":"shell","amount":2,"text":"自身防御永久 +%d。"},
	"bolt_cat":{"name":"疾步","stat":"stride","amount":1,"text":"己方行动阶段开始时，共享移动点 +%d。"},
	"thorn_abbey":{"name": "静默祷钟", "stat": "abbey", "amount": 2, "text": "本回合未移动时，回合末为两格内其他友军恢复 %d 点生命。"},
	"sand_regent":{"name": "黄金贡税", "stat": "tax", "amount": 1, "text": "主动攻击时，目标每装备一件道具，攻击力 +%d。"},
	"drum_lancer":{"name": "三响绝袭", "stat": "silence", "amount": 3, "text": "本回合累计移动至少 %d 格后，主动攻击不会被反击。"},
	"abyss_ship":{"name": "舷侧齐射", "stat": "broadside", "amount": 2, "text": "主动攻击同一行或列的目标时，攻击力 +%d。"},
	"sun_oracle":{"name": "献祭余辉", "stat": "harvest", "amount": 4, "text": "主动击倒敌方怪兽后，自身恢复 %d 点生命。"},
	"thorn_puppet":{"name": "剪断契约", "stat": "sever", "amount": 1, "text": "主动攻击后移除目标的 %d 个 Buff，装备不受影响。"},
	"rook_guard":{"name": "王城壁垒", "stat": "rook", "amount": 3, "text": "与己方核心相邻时，防御 +%d。"},
	"violet_tome":{"name": "缺失终章", "stat": "extend", "amount": 1, "text": "吸收的 Buff 延长 %d 个己方回合。"},
	"tide_clock":{"name": "封存余刻", "stat": "bank", "amount": 3, "text": "保留最多 %d 点未用移动点，下个己方行动阶段返还。"},
	"fuse_imp":{"name": "临界引爆", "stat": "fury", "amount": 4, "text": "生命不高于一半时，攻击力 +%d。"}
}

static func trait_text(id: String) -> String:
	var spec: Dictionary = TRAITS[id]
	return spec.text % spec.amount

static var _textures := {}

static func portrait(entry: Dictionary) -> Texture2D:
	return _texture("res://assets/monsters/%s.png" % entry.id)

static func _texture(path: String) -> Texture2D:
	if not _textures.has(path):
		if ResourceLoader.exists(path):
			_textures[path] = load(path)
		else:
			var source := Image.load_from_file(path)
			if source == null or source.is_empty():
				return null
			_textures[path] = ImageTexture.create_from_image(source)
	return _textures[path]

const STRONG_AGAINST = {"火":"木","木":"岩","岩":"雷","雷":"水","水":"火"}
const LIMITS = {"王牌":1,"精英":2,"小怪":4}

static func matchup(source: String, target: String) -> float:
	if STRONG_AGAINST[source] == target:
		return 2.0
	if STRONG_AGAINST[target] == source:
		return 0.5
	return 1.0

static func affinity(element: String) -> String:
	return "攻击%s属性 ×2    ·    攻击%s属性 ×0.5" % [STRONG_AGAINST[element],STRONG_AGAINST.find_key(element)]

static func fits(lineup: Array[int], slot: int, candidate: int) -> bool:
	var tier: String = ALL[candidate].tier
	var count := 0
	for i in lineup.size():
		if i == slot or lineup[i] < 0:
			continue
		if lineup[i] == candidate:
			return false
		if ALL[lineup[i]].tier == tier:
			count += 1
	return count < LIMITS[tier]

static func flying(index: int) -> bool:
	return ALL[index].get("flying",false)

# Only the display order changes. Roster and match data always use catalog IDs.
const VITALS = {"王牌":[24,8],"精英":[21,7],"小怪":[18,6]}

static func base_health(entry: Dictionary) -> int:
	var base: int = entry.get("hp",VITALS[entry.tier][0])
	return base+3+int(entry.reach=="近战")+int(entry.tier=="小怪")

static func base_power(entry: Dictionary) -> int:
	return entry.get("attack",VITALS[entry.tier][1] - (2 if entry.reach == "远程" else 0))

static func strength_order() -> Array[int]:
	var order: Array[int] = []
	var scores: Array[int] = []
	for i in ALL.size():
		var entry: Dictionary = ALL[i]
		var hp := base_health(entry)
		var stats: int = base_power(entry)+entry.defense
		scores.append(hp*100+stats)
		order.append(i)
	order.sort_custom(func(a: int,b: int) -> bool:
		return scores[a] > scores[b] if scores[a] != scores[b] else a < b)
	return order
