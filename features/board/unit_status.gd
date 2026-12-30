extends RefCounted

# Visual states are read from the same units as combat. Each icon tracks its
# sources separately so leaving terrain never removes an equipment effect.
const Die = preload("res://features/dice/die_result.gd")
const LAND = {
	"forest":"guard","fog":"mist","charge":"hazard",
	"mana":"magic","ruin":"magic","dragon":"magic","font":"heal"
}
const GEAR = {
	"power":"power","rage":"power","armor":"guard","divine":"guard","ward":"guard",
	"regen":"heal","range":"reach","eye":"reach","sprint":"speed","haste":"speed",
	"stealth":"mist","mirror":"guard","last":"guard","clean":"guard",
	"combo":"power","pierce":"power","break_all":"power","overload":"power",
	"through":"power","siege":"power","riposte":"power","drain":"heal","hunt":"heal","repair":"magic"
}
const STAT = {"life":"heal","power":"power","armor":"guard","range":"reach","cap":"speed","stable":"guard","burn":"power","stun":"reach"}
const NAMES = {
	"power":"攻击强化","guard":"防护","reach":"射程强化","speed":"机动强化",
	"heal":"恢复","mist":"隐蔽","magic":"战术效果","hazard":"导电风险",
	"root":"缚足","seal":"禁技","loss":"属性降低","burn":"持续失血"
}
const NEGATIVE = ["root","seal","loss","burn","hazard"]
var effects := {}

func add(key: String, source: String) -> void:
	if not effects.has(key):
		effects[key] = []
	if source not in effects[key]:
		effects[key].append(source)

static func read(unit: Die, plan: String, nearby: int):
	var status := new()
	var land := unit.terrain
	if land and unit.ground(land):
		var name: String = Die.Land.ALL[land].title
		for stat in Die.Land.stats(land,unit.monster):
			var amount := unit.terrain_stat(stat,land)
			if amount<0:
				if stat=="range" and unit.reach==unit.reach_at(""):
					continue
				status.add("burn" if stat=="life" else "loss",name)
			elif amount>0:
				status.add(STAT[stat],name)
		if LAND.has(land) and not (land=="charge" and unit.bonus("clean")):
			status.add(LAND[land],name)
	for item in unit.gear:
		var label: String = item.drop.title
		status.add(GEAR.get(item.effect,"magic"),label)
		if item.effect=="rage":
			status.add("loss",label)
	if unit.rooted:
		status.add("root","无法移动")
	if unit.sealed_skill:
		status.add("seal","无法施法")
	if unit.burning:
		status.add("burn","灼烧")
	if unit.weakened:
		status.add("loss","破防")
	if unit.shield:
		status.add("guard","护盾 %d" % unit.shield)
	if unit.guard or unit.forged or unit.synergy=="wall" or (unit.synergy=="resolve" and unit.hp*2<=unit.max_hp):
		status.add("guard","防御提升")
	if plan=="assault":
		status.add("power","交叉火力")
	if unit.surge or unit.boost or unit.resolve or (unit.synergy=="forge" and unit.count_kind("道具")>0):
		status.add("power","攻击提升")
	if unit.haste_cap or unit.free_steps or unit.personal or (unit.synergy=="wind" and not unit.Monsters.flying(unit.monster)):
		status.add("speed","额外移动")
	if nearby:
		status.add("heal","友军光环")
	if unit.extra_cast:
		status.add("magic","龙魂加施")
	return status

func describe() -> String:
	var lines := PackedStringArray()
	for key in effects:
		lines.append("%s · %s" % [NAMES[key],"、".join(effects[key])])
	return "\n".join(lines)

func icons() -> Array:
	# Show control effects first. Keep two slots for each sign if crowded.
	var bad := []
	var good := []
	for key in NEGATIVE:
		if effects.has(key):
			bad.append(key)
	for key in effects:
		if key not in NEGATIVE:
			good.append(key)
	var count := mini(bad.size(),4-mini(2,good.size()))
	return bad.slice(0,count)+good.slice(0,4-count)
