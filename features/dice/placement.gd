extends RefCounted

const Result = preload("res://features/dice/die_result.gd")
const View = preload("res://features/board/board_view.gd")
const FIELD = Rect2i(Vector2i.ZERO,View.GRID)
const MIDDLE = View.CENTER
var field := FIELD
var cores := View.CORES.duplicate()
var deployment_rounds := DEPLOY_ROUNDS
var territory := Result.Territory.new()
var occupied := {} # Base layer: roads and terrain.
var loot := {} # Independent, neutral pickups.
var bans := {}
var ordinary_slot := 2
var batch: Array[Result] = []
var units := {}
# Keep spent slots after defeat. Each side owns a separate roster.
var summoned: Array[Dictionary] = [{},{}]
var movement_points := 0
var ordinary_rolls: Array[int] = []
var team := 0
var round_no := 1
const DEPLOY_ROUNDS := 3

func deploying() -> bool:
	return round_no <= deployment_rounds

func allowed(cell: Vector2i) -> bool:
	if not field.has_point(cell) or cell in cores:
		return false
	return not deploying() or (cell.y > field.size.y/2 if team == 0 else cell.y < field.size.y/2)

func is_open(cell: Vector2i) -> bool:
	var value: Variant = occupied.get(cell,"道路")
	return allowed(cell) and not units.has(cell) and not loot.has(cell) and (value=="道路" if value is String else value is Result and value.kind=="场地")

const THROW_RADIUS := 3
var landing_zone: Array[Vector2i] = []

func throw_origins() -> Array[Vector2i]:
	var origins: Array[Vector2i] = []
	for unit: Result in units.values():
		if unit.team==team and unit.hp>0:
			origins.append(unit.anchor)
	if origins.is_empty():
		origins.append(cores[team])
	return origins

func throw_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for origin in throw_origins():
		for x in range(-THROW_RADIUS,THROW_RADIUS+1):
			var extent := THROW_RADIUS-absi(x)
			for y in range(-extent,extent+1):
				var cell := origin+Vector2i(x,y)
				if is_open(cell) and cell not in cells:
					cells.append(cell)
	return cells

var zone_ready := false

func snapshot_zone() -> void:
	if not zone_ready:
		landing_zone = throw_cells()
		zone_ready = true

func centers() -> Array[Vector2i]:
	var legal: Array[Vector2i] = []
	for cell in landing_zone:
		if is_open(cell):
			legal.append(cell)
	return legal

func can_land(cell: Vector2i) -> bool:
	return is_open(cell) and cell in (landing_zone if zone_ready else throw_cells())

func can_anchor(_die: Result, cell: Vector2i) -> bool:
	return is_open(cell)

func has_space() -> bool:
	return not (centers() if zone_ready else throw_cells()).is_empty()

func record_points() -> void:
	ordinary_rolls.clear()
	var total := 0
	for die in batch:
		if die.monster < 0:
			ordinary_rolls.append(die.points)
			total += die.points
	movement_points = total

func prepare(picks: Array[int], party: Array[int], generate := true) -> void:
	batch.clear()
	snapshot_zone()
	for slot in picks:
		var die := Result.new(slot,party[slot] if slot<ordinary_slot else -1)
		die.anchor = Vector2i(-1,-1)
		die.team = team
		die.bans = bans
		if generate:
			die.net_index = randi_range(0,Result.NETS.size()-1)
		batch.append(die)

func reason(die: Result) -> String:
	if die.monster in bans.get("召唤",[]) or die.key in bans.get(die.kind,[]):
		return "本局已禁用"
	if die.spent or die.team!=team:
		return "该骰子不可用"
	if not field.has_point(die.anchor):
		return "请选择棋盘内的中心"
	if die.anchor in cores:
		return "不能在核心上部署"
	if not allowed(die.anchor):
		return "部署期不能越过中线"
	if not is_open(die.anchor):
		return "中心已被占用"
	if die in batch and die.anchor not in landing_zone:
		return "中心须在回合开始时的己方怪兽或空场核心 3 格内"
	return ""

func _paintable(_die: Result, cell: Vector2i) -> bool:
	if not allowed(cell):
		return false
	var old: Variant = occupied.get(cell)
	if old is Result:
		return old.kind=="场地" and old.key not in Result.Land.SPECIAL
	return not units.has(cell)

func paint(cell: Vector2i, tile: Result, mix := true) -> void:
	var old: Variant = occupied.get(cell)
	if old is Result:
		var pair := [old.key,tile.key]
		pair.sort()
		var combo: String = Result.Land.MIX.get("+".join(pair),"") if mix else ""
		old.terrain_cells.erase(cell)
		if combo and combo not in bans.get("场地",[]):
			tile.terrain_cells.erase(cell)
			tile = field_tile(combo,cell)
	occupied[cell] = tile
	if units.has(cell):
		units[cell].terrain = tile.key

func field_tile(id: String, cell: Vector2i) -> Result:
	var tile := Result.new(4,-1)
	tile.kind = "场地"
	tile.key = id
	tile.title = Result.Land.ALL[id].title
	tile.anchor = cell
	tile.spent = true
	tile.team = team
	tile.terrain_cells.append(cell)
	return tile

func _terrain(die: Result, cells: Array[Vector2i]) -> Array[Vector2i]:
	var best: Array[Vector2i] = []
	var limit := 4+die.face%3 if die.key in Result.Land.ELEMENTS else 3+die.face%3
	if die.key == "gate":
		# Put the paired exits as far apart as the clipped net permits.
		var separation := -1
		for a in cells:
			for b in cells:
				if _paintable(die,a) and _paintable(die,b) and a.distance_squared_to(b)>separation:
					separation = a.distance_squared_to(b)
					best.assign([a,b] if a!=b else [a])
		return best
	if die.key in Result.Land.SPECIAL:
		limit = 1+die.face%2
	for offset in cells.size():
		var start := cells[(die.face+offset)%cells.size()]
		if not _paintable(die,start):
			continue
		var patch: Array[Vector2i] = [start]
		var index := 0
		while index < patch.size() and patch.size() < limit:
			var current := patch[index]
			index += 1
			for cell in cells:
				if current.distance_squared_to(cell) == 1 and cell not in patch and _paintable(die,cell):
					patch.append(cell)
					if patch.size() == limit:
						return patch
		if patch.size() > best.size():
			best = patch
	return best

# Coverage includes existing roads, independent of terrain and piece placement.
func territory_changes(die: Result) -> Dictionary:
	var changes := {}
	for cell in die.cells():
		if allowed(cell) and territory.owners.get(cell,-1)!=team:
			changes[cell] = territory.owners.get(cell,-1)
	return changes

func territory_preview(die: Result, viewer: int = team) -> String:
	var changes := territory_changes(die)
	var taken := changes.values().count(1-team)
	var parts := PackedStringArray()
	if taken:
		parts.append("夺取 %d 格" % taken)
	if changes.size()>taken or not taken:
		parts.append("新增 %d 格" % (changes.size()-taken))
	var fighters := units.values()
	if die.monster>=0:
		fighters.append(die)
	for unit: Result in fighters:
		var before := territory.count(unit.anchor,unit.team)
		var after := before
		for cell: Vector2i in changes:
			var d := (unit.anchor-cell).abs()
			if d.x+d.y<=3:
				after += 1 if unit.team==team else -int(changes[cell]==unit.team)
		var delta := Result.Territory.bonus(after)-Result.Territory.bonus(before if unit!=die else 0)
		if delta!=Vector2i.ZERO:
			var label := ("我方" if unit.team==viewer else "敌方")+unit.title
			parts.append(label+(" 攻击 %+d" % delta.x if delta.x else "")+(" 防御 %+d" % delta.y if delta.y else ""))
	return ("对手预计" if viewer!=team else "")+" · ".join(parts)

func commit(die: Result) -> Dictionary:
	var changed := {}
	if die.spent or not reason(die).is_empty():
		return changed
	var cells := die.cells()
	for cell in territory_changes(die):
		territory.owners[cell] = team
	if die.kind == "场地":
		die.terrain_cells = _terrain(die,cells)
	var keep := die.kind != "场地" and die.face >= 0 and can_anchor(die,cells[die.face])
	var targets: Array[Vector2i] = []
	if keep:
		targets.append(cells[die.face])
	if die.kind in ["道具","Buff"]:
		var count := 2 if die.kind == "Buff" and die.face%2 else 1
		for cell in cells:
			if targets.size() < count and cell not in targets and can_anchor(die,cell):
				targets.append(cell)
	for i in cells.size():
		var cell := cells[i]
		if not allowed(cell):
			continue
		if cell in die.terrain_cells:
			paint(cell,die)
			changed[cell] = true
		elif cell in targets:
			if not occupied.has(cell):
				occupied[cell] = "道路"
			if die.monster < 0:
				loot[cell] = die
			changed[cell] = true
		elif not occupied.has(cell):
			occupied[cell] = "道路"
			changed[cell] = false
	die.spent = true
	if die.monster >= 0:
		var ground: Variant = occupied[die.anchor]
		die.terrain = ground.key if ground is Result else ""
		summoned[team][die.slot] = die.monster
		die.territory = territory
		units[die.anchor] = die
	return changed
