extends RefCounted

const ALL = {
	"power":{"title": "狂暴", "group": "进攻", "duration": 2, "effect": "攻击提高50%，防御降低2点。", "hint": "先手抢攻，留意敌人反击。", "partner": "ember_drake", "unit": "点"},
	"armor":{"title": "圣盾", "group": "防护", "duration": 3, "effect": "完全抵挡下一次战斗伤害。", "hint": "抵挡后消失，保留数值护盾。", "partner": "stone_rhino", "unit": "点"},
	"combo":{"title": "连击", "group": "进攻", "duration": 2, "effect": "每回合多一次普通攻击。", "hint": "与同类装备取最高值。", "partner": "storm_griffin", "unit": "次"},
	"haste":{"title": "疾风", "group": "机动", "duration": 2, "effect": "个人上限+3，每回合获3点专属移动。", "hint": "优先消耗专属移动，同轮刷新不重复发放。", "partner": "briar_hare", "unit": "点"},
	"range":{"title": "鹰眼", "group": "进攻", "duration": 2, "effect": "普通攻击射程增加2格。", "hint": "反击也能打得更远。", "partner": "bolt_cat", "unit": "格"},
	"regen":{"title": "吸血", "group": "防护", "duration": 3, "effect": "回复对怪兽造成的生命伤害的50%。", "hint": "打在护盾上不回血。", "partner": "reef_whale", "unit": "点"},
	"last":{"title": "不屈", "group": "防护", "duration": 3, "effect": "抵挡一次致命攻击，保留1点生命。", "hint": "触发后消失，仍可反击。", "partner": "rook_guard", "unit": "点"},
	"pierce":{"title": "破甲", "group": "进攻", "duration": 2, "effect": "忽略目标所有正防御。", "hint": "负防御仍会增加伤害。", "partner": "thorn_puppet", "unit": "点"},
	"reset":{"title": "魔力涌动", "group": "机动", "duration": 0, "effect": "立即清除主动技能冷却。", "hint": "不刷新回城和本轮行动。", "partner": "violet_tome", "unit": "点"},
	"again":{"title": "再行动", "group": "机动", "duration": 0, "effect": "让一名已行动的友军重新行动。", "hint": "拾取后在战术指令里选择，本轮有效。", "partner": "tide_clock", "unit": "点"},
	"clean":{"title": "净化", "group": "防护", "duration": 2, "effect": "清除并免疫控制、灼烧和破防。", "hint": "可抵挡牵引、缠绕和禁技。", "partner": "grove_stag", "unit": "点"},
	"mirror":{"title": "反射", "group": "防护", "duration": 2, "effect": "返还所受生命伤害的40%。", "hint": "不会递归反弹。", "partner": "gem_tortoise", "unit": "点"},
	"stealth":{"title": "潜行", "group": "防护", "duration": 2, "effect": "两格外的敌人无法锁定自己。", "hint": "仍会受到范围攻击波及。", "partner": "abyss_ship", "unit": "点"},
	"through":{"title": "穿透", "group": "进攻", "duration": 2, "effect": "直线普攻对目标身后的敌人造成50%伤害。", "hint": "波及伤害不触发反击。", "partner": "drum_lancer", "unit": "点"},
	"hunt":{"title": "狩猎", "group": "机动", "duration": 3, "effect": "击杀回复5点生命，并获得2点移动。", "hint": "可在攻击后追击移动。", "partner": "sand_regent", "unit": "点"},
	"overload":{"title": "超载", "group": "进攻", "duration": 3, "effect": "下次伤害技能威力提升50%，冷却+1。", "hint": "范围技能对全部目标生效。", "partner": "fuse_imp", "unit": "点"},
}

const STACKING = "每只怪兽可带两件道具和两个增益。同名刷新，满槽时在战术指令中选择替换。"

static func timing(id: String) -> String:
	return "即时 · 不占槽" if ALL[id].duration == 0 else "%d 回合 · 含拾取当回合" % ALL[id].duration

static func duration_label(id: String) -> String:
	return "即时" if ALL[id].duration == 0 else "%d 回合" % ALL[id].duration
