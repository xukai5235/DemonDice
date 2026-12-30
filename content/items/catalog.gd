extends RefCounted

const EFFECTS = {"range": {"group": "进攻", "effect": "普通攻击射程增加 %d 格。"}, "power": {"group": "进攻", "effect": "攻击力增加 %d 点。"}, "armor": {"group": "防护", "effect": "防御力增加 %d 点。"}, "regen": {"group": "防护", "effect": "每个己方回合结束时恢复 %d 点生命。"}, "combo": {"group": "进攻", "effect": "每个己方回合可额外普通攻击 %d 次。"}, "haste": {"group": "机动", "effect": "下个己方回合起，每回合开始获得 %d 点移动。"}, "pierce": {"group": "进攻", "effect": "忽略目标最多 %d 点正防御。"}, "riposte": {"group": "进攻", "effect": "反击时攻击力 +%d。"}, "siege": {"group": "进攻", "effect": "攻击敌方核心时额外造成 %d 点伤害。"}, "ward": {"group": "防护", "effect": "受到相距至少 2 格的攻击时防御 +%d。"}, "mend": {"group": "防护", "effect": "每个己方回合结束时恢复 %d 点核心生命。"}}
const SITE_POOLS = {
	"volcano":["wine","shell","charm"],
	"grass":["dew","honey","herb"],
	"spring":["wine","dew","herb"],
	"crag":["shell","lens","heart"],
	"storm":["charm","feather","wing"],
	"high":["lens","feather","wing"],
	"bog":["wine","dew","herb"],
	"forest":["wine","lens","honey"],
	"ice":["lens","feather","shell"],
	"thorn":["shell","honey","heart"],
	"fort":["shell","lens","heart"],
	"fog":["wine","lens","herb"],
	"burn":["wine","charm"],
	"charge":["dew","charm","wing"],
	"garden":["dew","honey","herb"],
	"lava":["shell","wine","heart"]
}
const EVENTS = {
	"wine":{"site":"女巫小屋","story":"女巫递来一杯燃着蓝焰的酒。她说，只有让火焰在掌心熄灭的人，才能带走这瓶酒。","group":"进攻","pair":["power","pierce"],"text":"主动攻击点燃目标。搭配攻击或穿甲装备，攻击已燃烧目标时引爆，威力 +3。"},
	"lens":{"site":"猎人工坊","story":"猎人把铜铃挂在峡谷对面。透过他磨制的镜片，你能在风向改变之前射中它吗？","group":"进攻","pair":["range"],"text":"相距至少 3 格时主动普攻威力 +2。搭配射程装备时提高至 +4。"},
	"shell":{"site":"荆棘铁砧","story":"铁匠举起重锤。若你能架盾接住这一击，他就把结晶壳铆在盾上。","group":"防护","pair":["armor","ward"],"text":"受击损失生命时反伤 1。搭配防御或远防装备，反击威力再 +2。"},
	"dew":{"site":"倒影之泉","story":"水中的倒影比你先伸出了手。在它碰到水面之前，接住石壁上落下的那滴露水。","group":"防护","pair":["armor","ward"],"text":"己方回合末生命不高于一半时回复 3。搭配防御或远防装备时回复 5。"},
	"honey":{"site":"沉睡蜂巢","story":"蜂群在树洞里沉睡。老养蜂人指向最深处那块金色的蜂巢，示意你别惊动守卫。","group":"防护","pair":["regen"],"text":"己方回合未走动，回合末获得 2 点护盾。搭配回复装备时获得 4 点。"},
	"herb":{"site":"月下药圃","story":"月光草只在雾散的一瞬舒展。药师请你辨认银色叶脉，避开长得一模一样的毒草。","group":"防护","pair":["haste","range"],"text":"停在有地形的格子上，己方回合末回复 2。搭配移速或射程装备时回复 4。"},
	"feather":{"site":"风隼高塔","story":"风隼丢下一根雪白的羽毛。沿着断裂的塔梯追上它，在羽毛落入云海前将它接住。","group":"机动","pair":["haste"],"text":"行动阶段开始时获得 1 点个人移动力，移动上限 +1。搭配移速装备时两项均 +2。"},
	"charm":{"site":"雷鸣驿站","story":"驿站的信使消失在暴雨里。赶在第三声雷响之前，把他遗落的信送到对岸。","group":"进攻","pair":["power","pierce"],"text":"本回合已消耗至少 2 点移动力时，主动普攻威力 +2。搭配攻击或穿甲装备时提高至 +4。"},
	"wing":{"site":"断翼祭台","story":"一尊石像向深渊倾斜。将散落的翼骨拼回原位，让它再次迎风展开双翼。","group":"机动","pair":["range","combo"],"text":"击败敌方怪兽时回复 2 点生命。搭配射程或连击装备时额外获得 2 格追步。"},
	"heart":{"site":"守夜人的誓碑","story":"守夜人的盾牌仍抵着城门。接替他站在碑前，守住裂缝里最后一缕火光。","group":"防护","pair":["repair","armor"],"text":"己方回合末在己方核心周围八格驻守时，核心回复 2。搭配修复或防御装备时回复 4。"}
}
const ALL = {
	"lens":{"title":"鹰眼镜","effect":"distance","amount":1},
	"bow":{"title":"星轨弓","effect":"range","amount":2},
	"ring":{"title":"瞄准环","effect":"range","amount":1},
	"stone":{"title":"磨刀石","effect":"power","amount":2},
	"wine":{"title":"赤焰酒","effect":"ignite","amount":1},
	"flag":{"title":"战旗","effect":"power","amount":1},
	"mail":{"title":"龙鳞甲","effect":"armor","amount":3},
	"shield":{"title":"木盾","effect":"armor","amount":1},
	"shell":{"title":"结晶壳","effect":"thorns","amount":1},
	"dew":{"title":"生命露","effect":"rescue","amount":1},
	"potion":{"title":"大药瓶","effect":"regen","amount":3},
	"honey":{"title":"蜂蜜","effect":"hive","amount":1},
	"herb":{"title":"月光草","effect":"moon","amount":1},
	"blades":{"title":"双刃","effect":"combo","amount":1},
	"claw":{"title":"风暴爪","effect":"pierce","amount":2},
	"feather":{"title":"轻羽","effect":"glide","amount":1},
	"boots":{"title":"疾行靴","effect":"haste","amount":2},
	"drum":{"title":"战鼓","effect":"siege","amount":2},
	"order":{"title":"军令","effect":"riposte","amount":2},
	"kit":{"title":"修理箱","effect":"repair","amount":1},
	"dust":{"title":"星砂","effect":"ward","amount":2},
	"heart":{"title":"护心石","effect":"sentinel","amount":1},
	"charm":{"title":"疾风符","effect":"rush","amount":1},
	"wing":{"title":"飞翼","effect":"pursuit","amount":1}
}

static func category(id: String) -> String:
	if id in EVENTS:
		return EVENTS[id].group
	var effect: String = ALL[id].effect
	return EFFECTS[effect].group if EFFECTS.has(effect) else "防护"

static func sources(effect: String) -> Array[String]:
	var result: Array[String] = []
	for id in ALL:
		if ALL[id].effect == effect:
			result.append(id)
	return result

static func description(id: String) -> String:
	if id in EVENTS:
		return EVENTS[id].text
	var item: Dictionary = ALL[id]
	if item.effect == "repair":
		return "己方回合结束时，核心恢复 %d 点生命，上限 40 点。" % item.amount
	return EFFECTS[item.effect].effect % item.amount

static func sites_for(land: String) -> String:
	var names := PackedStringArray()
	for id in SITE_POOLS.get(land,[]):
		names.append(EVENTS[id].site)
	return "、".join(names) if names.size() else "无"
