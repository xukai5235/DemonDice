extends RefCounted

const Monsters = preload("res://content/monsters/catalog.gd")
const ELEMENTS = ["volcano","grass","spring","crag","storm"]
const TACTICAL = ["high","bog","forest","ice","thorn","fort","fog"]
const SPECIAL = ["mana","font","gate","ruin","dragon"]
# Exposure is independent of the dice pool. Fusion and direct placement share the same IDs.
const SURFACE_ONLY = ["volcano","grass","spring","crag","high","bog","forest","ice","thorn","fort","burn","charge","garden","lava"]
const AIR_AND_SURFACE = ["fog","storm"]
const MIX = {"grass+volcano":"burn","spring+volcano":"fog","spring+storm":"charge","grass+spring":"garden","crag+volcano":"lava","crag+grass":"thorn"}
const ALL = {
	"volcano":{"title":"火山","element":"火","tint":Color("ff8554"),"text":"火攻击+3，命中附灼烧（回合末扣2）。木回合末扣3。"},
	"grass":{"title":"草地","element":"木","tint":Color("93d87e"),"text":"木回合末回复4，岩防御−2。"},
	"spring":{"title":"潮汐泉","element":"水","tint":Color("75d8ed"),"text":"水回合末回复2、移动上限+2，火攻击−3。"},
	"storm":{"title":"雷晶区","element":"雷","tint":Color("c6adff"),"text":"雷射程+1，造成生命伤害时缚足敌人。水移动上限−2。"},
	"crag":{"title":"岩石区","element":"岩","tint":Color("e7bd80"),"text":"岩防御+3、免疫牵引，雷射程−1（最低1）。"},
	"high":{"title":"高地","element":"战","tint":Color("f2ca76"),"text":"射程+1，远程怪兽攻击+2。"},
	"bog":{"title":"沼泽","element":"战","tint":Color("808756"),"text":"进入每格消耗2点移动。"},
	"forest":{"title":"森林","element":"战","tint":Color("299d60"),"text":"受到相隔至少2格的战斗伤害降低40%。"},
	"ice":{"title":"冰面","element":"战","tint":Color("a5edff"),"text":"移动停在冰上时沿原方向免费滑行1格，遇阻停止。"},
	"thorn":{"title":"荆棘地","element":"战","tint":Color("b34e81"),"text":"每轮首次进入时失去2点生命，最低保留1点。"},
	"fort":{"title":"要塞","element":"战","tint":Color("7991bf"),"text":"防御+2，反击威力提高50%。"},
	"fog":{"title":"迷雾","element":"战","tint":Color("b9b9d9"),"text":"两格外的敌人无法锁定此处的怪兽。"},
	"mana":{"title":"魔力祭坛","element":"特","tint":Color("9363eb"),"text":"驻守至己方行动阶段开始时，全队移动点 +1。"},
	"font":{"title":"治愈圣泉","element":"特","tint":Color("38e3cd"),"text":"己方回合结束回复25%最大生命。"},
	"gate":{"title":"传送门","element":"特","tint":Color("576aff"),"text":"在战术指令中免费传送至另一扇空门，每方每轮一次。"},
	"ruin":{"title":"召唤遗迹","element":"特","tint":Color("b89e79"),"text":"己方回合结束时主动技能冷却额外减少1。"},
	"dragon":{"title":"龙魂祭坛","element":"特","tint":Color("ffbb27"),"text":"连续两次在此结束己方回合，获得一次额外施法，可忽略冷却。"},
	"burn":{"title":"燃烧地","element":"战","tint":Color("fc7044"),"text":"草地与火山相遇。回合末失去3点生命。"},
	"charge":{"title":"导电水域","element":"战","tint":Color("55b4ff"),"text":"水与雷相遇。站在此处的怪兽被命中时缚足。"},
	"garden":{"title":"治愈森林","element":"战","tint":Color("44dd92"),"text":"木与水相遇。回合末恢复4点生命。"},
	"lava":{"title":"熔岩","element":"战","tint":Color("eb4238"),"text":"岩与火相遇。攻击+3，回合末扣3点生命。"},
}

const GOOD = {"volcano":{"power":3,"burn":1},"grass":{"life":4},"spring":{"life":2,"cap":2},"storm":{"range":1,"stun":1},"crag":{"armor":3,"stable":1}}
const BAD = {"volcano":{"life":-3},"grass":{"armor":-2},"spring":{"power":-3},"storm":{"cap":-2},"crag":{"range":-1}}
const BASE = {"fort":{"armor":2},"high":{"range":1},"burn":{"life":-3},"garden":{"life":4},"lava":{"life":-3,"power":3}}
const LABEL = {"power":"攻击","life":"回合末生命","cap":"移动上限","armor":"防御","range":"射程"}

static func flight_immune(id: String, monster: int) -> bool:
	return id in SURFACE_ONLY and monster>=0 and Monsters.flying(monster)

static func stats(id: String, monster: int) -> Dictionary:
	if id.is_empty() or monster < 0 or flight_immune(id,monster):
		return {}
	if id not in ELEMENTS:
		if id == "high" and Monsters.ALL[monster].reach == "远程":
			return {"range":1,"power":2}
		return BASE.get(id,{})
	var element: String = Monsters.ALL[monster].element
	var field: String = ALL[id].element
	if element == field:
		return GOOD[id]
	return BAD[id] if element == Monsters.STRONG_AGAINST[field] else {}

static func effect(id: String, monster: int) -> Array:
	var changes := stats(id,monster)
	for key in changes:
		return [key,changes[key]]
	return []

static func preview(id: String, monster: int) -> String:
	if id in SPECIAL:
		return ALL[id].text
	if flight_immune(id,monster):
		return "飞行免疫"
	if id not in ELEMENTS:
		return ALL[id].text
	var values := stats(id,monster)
	var parts := PackedStringArray()
	for key in values:
		if LABEL.has(key):
			parts.append("%s %+d" % [LABEL[key],values[key]])
		else:
			parts.append({"burn":"灼烧","stable":"稳固","stun":"麻痹"}[key])
	return "无影响" if parts.is_empty() else " / ".join(parts)

static func describe(id: String) -> String:
	if id in SPECIAL:
		return ALL[id].text+" 飞行也生效，无法覆盖。"
	if id in AIR_AND_SURFACE:
		return ALL[id].text+" 空地均生效。"
	return ALL[id].text+" 飞行免疫。"+("地形扣血最低留1。" if id in ["volcano","thorn","burn","lava"] else "")
