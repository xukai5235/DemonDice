extends RefCounted

const Catalog = preload("res://content/monsters/catalog.gd")
# Name, always-on effect, roster condition, additional effect.
const PLANS = {
	"assault":["交叉火力","主动攻击 +1","近战与远程搭配","近战登场获得 3 护盾"],
	"wall":["不动要塞","核心每次受伤 −1","至少 2 只怪兽基础防御 ≥ 2","全队防御 +1"],
	"fate":["群星指引","普通骰合计不足 3 时补至 3","至少两只小怪","保底提升至 5 点"],
	"wind":["驭风突袭","每轮共享移动 +1","飞行与地面搭配","地面怪移动上限 +1"],
	"nature":["元素共生","有利元素地形数值 +1","至少两种属性","站在有利元素地形上每轮回血 2"],
	"forge":["武装大师","首次装备后永久防御 +1","小怪与精英或王牌搭配","携带道具时攻击 +1"],
	"arcane":["奥术回路","首次施法冷却 −1","至少 2 只远程怪兽","改为每次施法冷却 −1"],
	"resolve":["背水同盟","核心低于半血时全队攻击 +2","至少 2 只近战怪兽","生命不高于一半时自身防御 +2"]
}

static func linked(key: String, lineup: Array) -> bool:
	var ranged := 0
	var flight := 0
	var armored := 0
	var common := 0
	var elements := {}
	for id in lineup:
		var entry: Dictionary = Catalog.ALL[id]
		ranged += int(entry.reach=="远程")
		flight += int(Catalog.flying(id))
		armored += int(entry.defense>=2)
		common += int(entry.tier=="小怪")
		elements[entry.element] = true
	match key:
		"assault": return ranged>0 and ranged<lineup.size()
		"wall": return armored>=2
		"fate": return common>=2
		"wind": return flight>0 and flight<lineup.size()
		"nature": return elements.size()>=2
		"forge": return common>0 and common<lineup.size()
		"arcane": return ranged>=2
		"resolve": return lineup.size()-ranged>=2
	return false

static func describe(key: String, synergy: bool) -> String:
	var spec: Array = PLANS[key]
	return "%s\n%s  %s\n额外加成  %s" % [spec[1],"✓" if synergy else "需要",spec[2],spec[3]]

const COMMANDS = {
	"swap":["替换增益",0,"本轮路过的增益，选择要替换的旧效果。"],
	"again":["再行动",0,"使用拾取的再行动，刷新一名已行动友军。"],
	"gate":["传送门",0,"每轮可传送一次。"],

}
const LAND = {"火":"volcano","水":"spring","岩":"crag","木":"grass","雷":"storm"}
# Name, cooldown, description. Area and support spells do not provoke counters.
const SKILLS = {
	"ember_drake":["灼天龙息",3,"直线 3 格，对沿途全部敌怪造成攻击伤害。"],
	"storm_griffin":["雷霆俯冲",3,"飞至 4 格内敌怪旁的空路，攻击 +2 打击。"],
	"reef_whale":["沧海壁障",3,"自身及两格内友军获得 4 点护盾。"],
	"grove_stag":["万物复苏",3,"自身及两格内友军恢复 4 点生命。"],
	"stone_rhino":["大地震击",3,"震击相邻敌怪，幸存者防御 −2，持续到其回合结束。"],
	"cinder_fox":["追魂狐火",2,"射程内攻击 +2，随后获得 2 点护盾。"],
	"tide_sprite":["潮汐牵引",2,"把 4 格内敌怪沿道路拉近最多 2 格。"],
	"briar_hare":["荆棘缚足",2,"两格内缠绕敌怪，下次行动不能行走。"],
	"gem_tortoise":["晶甲庇护",2,"自身或两格内一名友军获得 5 点护盾。"],
	"bolt_cat":["电光一闪",2,"打击相邻目标，随后可免费移动 2 格。"],
	"thorn_abbey":["圣堂祷告",3,"全队恢复 2 点生命，核心恢复 3 点。"],
	"sand_regent":["王权征收",3,"两格内攻击 +1，每件敌方装备再加 1。"],
	"drum_lancer":["破阵雷枪",3,"直线 2 格内突刺，攻击 +3，可攻击核心。"],
	"abyss_ship":["深海齐射",3,"炮击射程内敌怪及其相邻敌怪，攻击 −1。"],
	"sun_oracle":["焚日裁决",3,"射程内攻击，目标生命不超过一半时攻击 +4。"],
	"thorn_puppet":["断契夺魂",2,"两格内攻击 +1，清除敌方增益，恢复自身 2 点生命。"],
	"rook_guard":["王城修筑",3,"核心恢复 4 点，自身获得 2 点护盾。"],
	"violet_tome":["禁咒封印",3,"射程内攻击，目标下次行动不能使用技能。"],
	"tide_clock":["时流回溯",3,"其他友军各技能冷却 −1，全队移动点 +2。"],
	"fuse_imp":["引信爆破",2,"消耗最多 2 点生命，轰击相邻敌怪，攻击 +3，自身至少保留 1 点。"]
}
# Each pair consists of a targeted strike and a self-centered technique.
# Fields are name, individual cooldown, effect, target radius and attack modifier.
const EXTRAS = {
	"ember_drake":[["熔甲爪",2,"2 格内攻击，削防 2。",2,0],["龙焰护体",3,"自身护盾 +4，相邻敌人灼烧 3。"]],
	"storm_griffin":[["霹雳掠击",2,"3 格内攻击 −1，随后免费移动 2 格。",3,-1],["风翼护航",3,"两格内全队护盾 +2，共享移动 +2。"]],
	"reef_whale":[["暗流重压",3,"2 格内攻击 −2，缠绕目标。",2,-2],["退潮归海",2,"自身恢复 4 生命，净化两格内全队。"]],
	"grove_stag":[["枯荣汲取",2,"3 格内攻击 −1，自身恢复 3 生命。",3,-1],["林间庇护",3,"两格内全队防御 +2，解除缠绕。"]],
	"stone_rhino":[["冲角",2,"相邻攻击，每走 1 格攻击 +1，至多 +3。",1,0],["岩垒",3,"自身防御 +3，相邻友军获得 3 护盾。"]],
	"cinder_fox":[["余烬追猎",2,"3 格内攻击，目标灼烧时攻击 +3。",3,0],["狐火迷阵",2,"三格内敌人灼烧 2，自身免费移动 2 格。"]],
	"tide_sprite":[["冰潮",2,"3 格内攻击 −1，削防 1。",3,-1],["涤浪",3,"净化两格内全队，并恢复 3 生命。"]],
	"briar_hare":[["刺藤穿心",2,"2 格内攻击，缠绕目标额外 +3 攻击。",2,0],["草径疾行",2,"自身恢复 2 生命，免费移动 3 格。"]],
	"gem_tortoise":[["晶盾反撞",2,"相邻攻击，有护盾时攻击 +3。",1,0],["龟甲阵",3,"相邻友军及自身防御 +2，恢复 2 生命。"]],
	"bolt_cat":[["奔雷爪",2,"相邻攻击，已移动至少 2 格时攻击 +3。",1,0],["蓄电",2,"自身获得 3 护盾，共享移动 +3。"]],
	"thorn_abbey":[["荆棘审判",3,"3 格内攻击 −2，缠绕目标。",3,-2],["圣堂结界",3,"两格内全队护盾 +3，清除灼烧。"]],
	"sand_regent":[["流沙埋葬",2,"2 格内攻击 −1，削防 2。",2,-1],["黄金征税",3,"获得 2 护盾，三格内敌人每件装备再加 2。"]],
	"drum_lancer":[["雷鼓破魔",3,"2 格内攻击 −1，封印技能。",2,-1],["进军鼓",3,"共享移动 +2，两格内其他友军本轮主动攻击 +2。"]],
	"abyss_ship":[["穿甲重炮",3,"4 格内攻击，削防 2。",4,0],["封港水雷",3,"两格内敌人缠绕，自身获得 2 护盾。"]],
	"sun_oracle":[["日蚀烙印",2,"3 格内攻击 −1，灼烧 3。",3,-1],["晨星赐福",3,"两格内全队恢复 2 生命，半血及以下改为 5。"]],
	"thorn_puppet":[["噬契剪",2,"相邻攻击，目标有增益时攻击 +3。",1,0],["替身缝合",2,"自身获得 3 护盾，净化相邻友军并为其回血 3。"]],
	"rook_guard":[["护城盾击",2,"相邻攻击，驻守己方核心八邻格时攻击 +3。",1,0],["壁垒号令",3,"己方核心八邻格的友军和自身获得 4 护盾。"]],
	"violet_tome":[["蚀咒",2,"3 格内攻击，目标技能冷却中时攻击 +2。",3,0],["禁魔领域",3,"两格内敌人封技，自身护盾 +2。"]],
	"tide_clock":[["时差打击",2,"3 格内攻击 −1，目标冷却中的技能各延长 1 轮。",3,-1],["存续刻度",3,"两格内全队获得 2 护盾，下轮共享移动 +2。"]],
	"fuse_imp":[["残火反扑",2,"2 格内攻击，半血及以下时攻击 +3。",2,0],["点燃引线",2,"自身损失至多 2 生命，两格内敌人灼烧 4 并削防 1。"]]
}

const STRIKE = 10
const TECHNIQUE = 11

# Primary choices use -1 or a landing direction (0..3) for the griffin.
static func slot(index: int) -> int:
	return 1 if index==STRIKE else (2 if index==TECHNIQUE else 0)

static func spec(key: String, index: int) -> Array:
	return EXTRAS[key][index-STRIKE] if index in [STRIKE,TECHNIQUE] else SKILLS[key]

static func skill_text(key: String) -> String:
	var lines := PackedStringArray()
	for index in [-1,STRIKE,TECHNIQUE]:
		var skill := spec(key,index)
		lines.append("%s · 冷却 %d 轮　%s" % [skill[0],skill[1],skill[2]])
	return "\n".join(lines)
