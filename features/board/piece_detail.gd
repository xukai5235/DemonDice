extends Panel

const Art = preload("res://features/board/hud_art.gd")
const Icons = preload("res://shared/ui/effect_icons.gd")
const UI = preload("res://shared/ui/tabletop.gd")
const Frame = preload("res://features/board/table_frame.gd")
const Result = preload("res://features/dice/die_result.gd")
const Items = preload("res://content/items/catalog.gd")
const Buffs = preload("res://content/buffs/catalog.gd")
const Monsters = preload("res://content/monsters/catalog.gd")
const PALE = Color("ded3c6")
const RAISED := Color("ff7575")
const LOWERED := Color("69baff")
var plans: Array[String] = ["",""]
var stat_labels: Array[Label] = []
var changes: Array[Label] = []

static func stat_color(delta: int) -> Color:
	return RAISED if delta>0 else (LOWERED if delta<0 else Color.WHITE)

func readings(data: Result) -> Array:
	var power := data.attack+data.surge+int(plans[data.team]=="assault")
	var cap := preload("res://features/battle/match_state.gd").UNIT_MOVE_CAP
	return [
		["攻击",power,data.base_attack],
		["防御",data.defense,data.base_defense],
		["射程",data.reach,data.base_reach],
		["移动上限",data.move_cap(cap),cap]
	]

func compact(data: Result) -> String:
	var parts := PackedStringArray()
	var values := readings(data)
	for i in 3:
		var row: Array = values[i]
		var delta: int = row[1]-row[2]
		parts.append("%s[color=#%s]%d%s[/color]" % [["攻","防","射"][i],stat_color(delta).to_html(false),row[1],"(%+d)" % delta if delta else ""])
	return "  ".join(parts)

var portrait: TextureRect
var name_label: Label
var subtitle: Label
var location: Label
var affinity: Label
var body: VBoxContainer
var stats := Control.new()
var slots: Array[Panel] = []
var footer: Label
var plate: Control
var rim: ShaderMaterial
var portrait_frame: Control
var divider: Panel
var accent := Frame.JADE
var crest := Control.new()

func _trim() -> void:
	if not stats.visible:
		return
	# Match the gems and forged rails of the top and bottom HUD.
	for y in [12.0,size.y-12.0]:
		for side in [-1,1]:
			var x := 195.0
			var start := Vector2(x+side*13,y)
			crest.draw_line(start,Vector2(x+side*165,y),Frame.BRASS,2,true)
			crest.draw_line(start,Vector2(x+side*62,y+signf(320-y)*5),Frame.GOLD,1.5,true)
		var c := Vector2(195,y)
		var diamond := PackedVector2Array([c+Vector2.UP*10,c+Vector2.RIGHT*9,c+Vector2.DOWN*10,c+Vector2.LEFT*9])
		crest.draw_colored_polygon(diamond,accent.darkened(.37))
		crest.draw_colored_polygon(PackedVector2Array([diamond[0],diamond[3],c,diamond[1]]),accent)
		diamond.append(diamond[0])
		crest.draw_polyline(diamond,Frame.GOLD,2,true)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel",UI.style(Frame.SHADOW,Frame.BRASS,4,5))
	rim = Art.metal(self,Rect2(0,0,390,640),Frame.SHADOW,false,true)
	plate = get_child(-1)
	UI.place(self,crest,Rect2(0,0,390,640))
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crest.draw.connect(_trim)
	Art.metal(self,Rect2(16,16,116,116),Frame.SEA,true,true)
	portrait_frame = get_child(-1)
	portrait = UI.picture(self,Rect2(22,21,104,104),null)
	name_label = UI.label(self,Rect2(142,18,230,49),"",28,Frame.GOLD)
	subtitle = UI.label(self,Rect2(143,69,226,34),"",18,PALE)
	location = UI.label(self,Rect2(22,132,344,40),"",19,Frame.JADE,true)
	affinity = UI.label(self,Rect2(15,141,360,30),"",18,Frame.GOLD,true)
	divider = UI.panel(self,Rect2(25,177,339,2),Frame.BRASS,Frame.BRASS,0,0)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UI.place(self,scroll,Rect2(23,192,347,383))
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",8)
	scroll.add_child(body)
	UI.place(self,stats,Rect2(23,192,344,388))
	footer = UI.label(self,Rect2(5,588,380,40),"",17,PALE,true)

func _line(value: String, heading := false) -> void:
	var line := Label.new()
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size",18 if heading else 20)
	line.add_theme_color_override("font_color",Frame.GOLD if heading else UI.PAPER)
	line.text = value
	body.add_child(line)

func _section(label: String, value: String) -> void:
	_line(label,true)
	_line(value)

var rules := preload("res://features/battle/solo_rules.gd").new()
var local_side := 0
var first_team := 0

func display(data: Result, cell: Vector2i, round_no := 1, current_team := 0, nearby := 0) -> void:
	if not data.spent:
		return
	slots.clear()
	stat_labels.clear()
	changes.clear()
	footer.tooltip_text = ""
	for parent: Control in [body,stats]:
		for old in parent.get_children():
			parent.remove_child(old)
			old.queue_free()
	stats.visible = data.monster >= 0
	affinity.visible = stats.visible
	var unit := stats.visible
	accent = Frame.JADE if data.team==local_side else Frame.ROSE
	var top := 204 if affinity.visible else 161
	var height := top+344
	if rules.enabled(2):
		height += 126
	if rules.enabled(3):
		height += 40
	size = Vector2(390,height if unit else 640)
	plate.size = size
	rim.set_shader_parameter("extent",size)
	rim.set_shader_parameter("enamel",Color("141318") if unit else Frame.SHADOW)
	crest.size = size
	crest.queue_redraw()
	divider.visible = not unit
	portrait_frame.position = Vector2(21,31) if unit else Vector2(16,16)
	portrait_frame.material.set_shader_parameter("enamel",accent.darkened(.68) if unit else Frame.SEA)
	portrait.position = portrait_frame.position+Vector2(6,5)
	name_label.position = Vector2(152,55) if unit else Vector2(142,18)
	name_label.add_theme_font_size_override("font_size",31 if unit and data.title.length()<7 else 27)
	subtitle.position = Vector2(153,26) if unit else Vector2(143,69)
	subtitle.add_theme_color_override("font_color",accent if unit else PALE)
	location.position = Vector2(153,102) if unit else Vector2(22,132)
	location.size.x = 220 if unit else 344
	location.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if unit else HORIZONTAL_ALIGNMENT_CENTER
	location.add_theme_color_override("font_color",PALE if unit else Frame.JADE)
	location.add_theme_font_size_override("font_size",18 if unit else 19)
	affinity.position.y = 158
	affinity.add_theme_font_size_override("font_size",19)
	stats.position.y = top
	stats.size.y = height-top-61
	footer.position.y = size.y-62 if unit else 588
	footer.add_theme_color_override("font_color",Frame.GOLD if unit and rules.enabled(4) else PALE)
	footer.add_theme_font_size_override("font_size",20 if unit and rules.enabled(4) else 17)
	body.get_parent().visible = not stats.visible
	footer.text = "固定后悬停查看装备  ·  右键收起" if stats.visible else "点击固定  ·  右键收起"
	(body.get_parent() as ScrollContainer).scroll_vertical = 0
	portrait.texture = data.artwork()
	name_label.text = data.title
	location.text = "%s%d    ·    " % [Result.column(cell.x),cell.y+1]
	if data.monster >= 0:
		location.text = "%s属性  ·  %s  ·  %s" % [Monsters.ALL[data.monster].element,"飞行" if Monsters.flying(data.monster) else "地面",Monsters.ALL[data.monster].reach]
	else:
		location.text += "普通骰 %d    ·    %d 点" % [data.slot-1,data.points] if data.points else ("战场地形" if data.kind=="场地" else "战场拾取")
	match data.kind:
		"召唤":
			_monster(data,round_no,current_team,nearby)
		"道具":
			subtitle.text = "道具  ·  "+Items.category(data.key)
			_section("自动装备  ·  每只限两件","装备后常驻至退场，满槽时留在原格。同类效果取最高值。")
			_section("装备效果",Items.description(data.key))
		"Buff":
			var buff: Dictionary = Buffs.ALL[data.key]
			subtitle.text = "增益  ·  "+buff.group
			_section("路过自动吸收  ·  "+Buffs.duration_label(data.key),buff.effect)
			var sources := Items.sources(data.key)
			_section("战术提示",buff.hint)
			_section("计时与叠加",Buffs.timing(data.key)+"。"+Buffs.STACKING)
			var names := PackedStringArray()
			for id in sources:
				names.append(Items.ALL[id].title)
			if not names.is_empty():
				_section("关联道具","、".join(names))
			for entry in Monsters.ALL:
				if entry.id == buff.partner:
					_section("推荐搭配",entry.title+"  ·  "+entry.role)
					break
		"场地":
			subtitle.text = "场地  ·  覆盖 %d 格" % data.terrain_cells.size()
			var coords := PackedStringArray()
			for p in data.terrain_cells:
				coords.append("%s%d" % [Result.column(p.x),p.y+1])
			_section("场地效果",Result.Land.describe(data.key))
			_section("可遇事件",Items.sites_for(data.key))
			_section("相连区域","、".join(coords))
			_section("扩展规则","元素地形 4–6 格，战术地形 3–5 格，特殊地形 1–2 格。遇阻缩小，重叠时可覆盖或融合。")
	show()

func _monster(data: Result, round_no: int, current_team: int, nearby: int) -> void:
	var entry: Dictionary = Monsters.ALL[data.monster]
	affinity.text = Monsters.affinity(entry.element)
	subtitle.text = ("我方怪兽" if data.team == local_side else "敌方怪兽")+"  ·  "+entry.tier+"  "+Result.column(data.anchor.x)+str(data.anchor.y+1)
	var life := data.end_life()+nearby
	# Recessed health gauge with a separate highlight and a readable value at low HP.
	Art.metal(stats,Rect2(0,0,344,44),Color("130f13"),false,true)
	var fill := (Color("138387") if data.team==local_side else Color("a73127")) if data.hp*3>data.max_hp else Color("c53625")
	var width := 328.0*clampf(float(data.hp)/data.max_hp,0.,1.)
	if width>0:
		for band in [[8,28,fill.darkened(.32)],[9,21,fill],[10,3,fill.lightened(.45)],[14,6,fill.lightened(.12)]]:
			UI.panel(stats,Rect2(8,band[0],width,band[1]),band[2],band[2],0,0)
	UI.picture(stats,Rect2(10,3,38,38),Icons.icon("heart",Frame.ROSE))
	var hp := UI.label(stats,Rect2(54,0,224,44),"%d / %d" % [data.hp,data.max_hp],24,Color.WHITE,true)
	hp.add_theme_constant_override("outline_size",5)
	hp.add_theme_color_override("font_outline_color",Color("130e10"))
	if life:
		var regen := UI.label(stats,Rect2(244,1,90,42),"%+d/回合" % life,17,stat_color(life),true)
		regen.add_theme_constant_override("outline_size",4)
		regen.add_theme_color_override("font_outline_color",Color.BLACK)
	var values := readings(data)
	for i in values.size():
		var x := i*86
		Art.metal(stats,Rect2(x+3,55,80,95),Color("282329"),false,true)
		var row: Array = values[i]
		var delta: int = row[1]-row[2]
		var icon := UI.picture(stats,Rect2(x+21,62,44,44),Icons.icon(["blades","shield","bow","boots"][i],Frame.GOLD))
		icon.mouse_filter = Control.MOUSE_FILTER_STOP
		icon.tooltip_text = row[0]
		var value := UI.label(stats,Rect2(x+6,103,43 if delta else 74,37),str(row[1]),27,stat_color(delta),true)
		stat_labels.append(value)
		value.mouse_filter = Control.MOUSE_FILTER_STOP
		value.tooltip_text = "%s  ·  基础 %d  ·  变化 %+d" % [row[0],row[2],delta]
		if i==0:
			value.tooltip_text += "（主动出击，未计目标与距离）"
		changes.append(UI.label(stats,Rect2(x+45,106,34,30),"%+d" % delta if delta else "",18,stat_color(delta),true))

	var status := "待命"
	if data.team == current_team:
		status = "普攻 %d" % data.attacks_left()
		if rules.enabled(4):
			status += "  施法 %d" % data.casts_left()
		if data.recalled:
			status = "已回城"
	UI.label(stats,Rect2(5,161,70,34),"行动",19,accent)
	if data.free_steps:
		status += "  追步 %d 格" % data.free_steps
	if data.shield:
		status += "  盾%d" % data.shield
	if data.rooted:
		status += "  缚足"
	if data.sealed_skill:
		status += "  禁咒"
	if data.burning:
		status += "  灼烧"
	if data.extra_cast:
		status += "  龙魂"
	if data.surge:
		status += "  强攻+%d" % data.surge
	var status_label := UI.label(stats,Rect2(67,161,273,34),"",16 if status.length()>13 else 19,UI.PAPER)
	status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status_label.mouse_filter = Control.MOUSE_FILTER_STOP
	var sources: String = preload("res://features/board/unit_status.gd").read(data,plans[data.team],nearby).describe()
	status_label.tooltip_text = status+("\n"+sources if sources else "")
	status_label.text = status
	if rules.enabled(3):
		UI.label(stats,Rect2(5,201,70,34),"地形",19,accent)
	var land := "普通道路"
	if data.terrain:
		land = Result.TERRAIN[data.terrain].title
		if Result.Land.flight_immune(data.terrain,data.monster):
			land += "（飞行免疫）"
		elif data.terrain in Result.Land.AIR_AND_SURFACE:
			land += "（空地生效）"
	var field := UI.label(stats,Rect2(67,201,273,34),land,18,UI.PAPER)
	field.visible = rules.enabled(3)
	if data.terrain:
		field.mouse_filter = Control.MOUSE_FILTER_STOP
		field.tooltip_text = Result.Land.describe(data.terrain)
		if data.terrain in Result.Land.ELEMENTS:
			field.tooltip_text += "\n当前怪兽 · "+Result.Land.preview(data.terrain,data.monster)
		if data.terrain=="dragon":
			field.text += "  ·  驻守 %d/2" % data.altar
	var timers := PackedStringArray()
	for turns in data.cooldowns:
		timers.append("%d轮" % turns if turns else "就绪")
	footer.text = "技能   "+"  /  ".join(timers)
	footer.mouse_filter = Control.MOUSE_FILTER_STOP
	footer.tooltip_text = preload("res://features/battle/tactics.gd").skill_text(data.key)
	if not rules.enabled(4):
		footer.text = "点击固定  ·  右键收起"
		footer.tooltip_text = ""
	var bar_y := stats.size.y-72
	home_label = UI.label(stats,Rect2(0,bar_y,218,33),"",18,Frame.GOLD)
	home_gain = UI.label(stats,Rect2(210,bar_y,134,33),"",17,UI.PAPER,true)
	segments.clear()
	for i in 25:
		var segment := ColorRect.new()
		segment.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(stats,segment,Rect2(2+i*13.6,bar_y+36,10 if i%5==4 else 12,11))
		segments.append(segment)
	show_control(data,data.anchor)
	UI.panel(stats,Rect2(0,stats.size.y-8,344,2),Frame.BRASS,Frame.BRASS,0,0)
	if not rules.enabled(2):
		return
	var gear_y := 241 if rules.enabled(3) else 201
	UI.label(stats,Rect2(0 if rules.enabled(3) else 87,gear_y,168,34),"装备",19,Frame.GOLD,true)
	if rules.enabled(3):
		UI.label(stats,Rect2(176,gear_y,168,34),"祭坛" if rules.level else "增益",19,Color("cfafff"),true)
	var gear := [{},{},{},{}]
	var buff_index := 2
	var next := 0
	for item in data.gear:
		if item.drop.kind == "Buff":
			gear[buff_index] = item
			buff_index += 1
		else:
			gear[next] = item
			next += 1
	for i in (4 if rules.enabled(3) else 2):
		_slot(i,gear[i],round_no,int(data.team != first_team and current_team == first_team))
		if not gear[i].is_empty() and gear[i].drop.key in Items.EVENTS:
			var paired := data.paired(gear[i].drop.key)
			slots[i].tooltip_text += "\n"+("组合已激活" if paired else "尚未配对")
			if paired:
				UI.label(slots[i],Rect2(50,48,28,30),"◆",20,Frame.JADE,true)

func _slot(index: int, item: Dictionary, round_no: int, pending: int) -> void:
	var buff := index >= 2
	var edge := Color("b78aec") if buff else Frame.GOLD
	var slot := UI.panel(stats,Rect2([0,86,176,262][index]+(0 if rules.enabled(3) else 87),276 if rules.enabled(3) else 236,80,80),Color("06131e"),
		Frame.SEA if item.is_empty() else edge,10,2)
	Art.metal(slot,Rect2(0,0,80,80),Color("2b1937") if buff else Color("30251e"),false,true)
	slots.append(slot)
	slot.mouse_filter = Control.MOUSE_FILTER_STOP
	if item.is_empty():
		UI.picture(slot,Rect2(16,16,48,48),Icons.icon("mana" if buff else "ring",edge)).modulate.a = 0.22
		slot.tooltip_text = ("停在祭坛上领取祝福" if rules.level else "路过增益格自动吸收") if buff else ("三选一装备" if rules.level else "停在道具格自动装备")
		return
	var drop: Result = item.drop
	UI.picture(slot,Rect2(5,5,74,74),drop.artwork())
	if buff:
		var turns := clampi(item.expires-round_no+pending,0,item.duration)
		UI.panel(slot,Rect2(52,52,31,31),Color("362051"),edge,7,0)
		UI.label(slot,Rect2(52,52,31,31),str(turns),18,UI.WHITE,true)
		var effect: Dictionary = Buffs.ALL[drop.key]
		slot.tooltip_text = "%s  ·  剩余 %d 回合\n%s" % [effect.title,turns,effect.effect]
	else:
		slot.tooltip_text = "%s  ·  常驻\n%s" % [Items.ALL[drop.key].title,Items.description(drop.key)]

func display_altar(state, cell: Vector2i) -> void:
	const Site = preload("res://features/board/altar_piece.gd")
	var altar: Dictionary = state.rules.altars[cell]
	var cooling: bool = altar.claimed>=0
	var id: String = altar.next if cooling else altar.effect
	var entry: Dictionary = Buffs.ALL[id]
	var data := Result.new(2,-1)
	data.kind = "祭坛"
	data.spent = true
	data.title = entry.title+"祭坛"
	display(data,cell)
	portrait.texture = Icons.icon(id,Site.COLORS[Site.style_for(id)])
	subtitle.text = "第 4 轮开放" if state.round_no<4 else "可争夺 · "+entry.group
	if cooling:
		subtitle.text = "公共冷却 · 第 %d 轮开放" % altar.ready
	location.text = "%s%d    ·    %s" % [Result.column(cell.x),cell.y+1,"已铺路" if cell in state.occupied else "需要铺路"]
	_section(("下次祝福" if cooling else "当前祝福")+" · "+Buffs.duration_label(id),entry.effect)
	if cooling:
		_section("我方已领取" if altar.claimed==local_side else "敌方已领取",Buffs.ALL[altar.effect].title+" · 双方还需等待 %d 轮" % (altar.ready-state.round_no))
	else:
		_section("下次刷新 · "+Buffs.ALL[altar.next].title+" · "+Buffs.duration_label(altar.next),Buffs.ALL[altar.next].effect)
	_section("争夺规则","铺路后确认移动停在此格。先到先得，双方立即冷却，间隔 3 个完整轮次。同名刷新，满槽替换最早增益。")
	var land: String = state.land_at(cell)
	if land:
		_section("脚下地形 · "+Result.Land.ALL[land].title,Result.Land.describe(land))

var home_label: Label
var home_gain: Label
var segments: Array[ColorRect] = []

func show_control(unit: Result, cell: Vector2i, terrain := "", steps := 0) -> void:
	if segments.is_empty() or not stats.visible:
		return
	var count := unit.territory.count(cell,unit.team) if unit.territory else 0
	var land := unit.terrain if cell==unit.anchor else terrain
	var projected := [unit.power_at(land,steps,cell)+unit.surge+int(plans[unit.team]=="assault"),unit.defense_at(land,cell)]
	for index in 2:
		var base := unit.base_attack if index==0 else unit.base_defense
		var value: int = projected[index]
		var change := value-base
		stat_labels[index].text = str(value)
		stat_labels[index].size.x = 43 if change else 74
		stat_labels[index].add_theme_color_override("font_color",stat_color(change))
		stat_labels[index].tooltip_text = "%s · 基础 %d · 变化 %+d" % ["攻击" if not index else "防御",base,change]
		changes[index].text = "%+d" % change if change else ""
		changes[index].add_theme_color_override("font_color",stat_color(change))
	var tier := Result.Territory.tier(count)
	var buff := Result.Territory.bonus(count)
	var tint := Frame.JADE if unit.team==local_side else Frame.ROSE
	home_label.text = "%s · %s  %d/25" % ["主场" if cell==unit.anchor else "落点",Result.Territory.NAMES[tier],count]
	home_gain.text = "攻 +%d  防 +%d" % [buff.x,buff.y]
	home_gain.add_theme_color_override("font_color",tint)
	for i in segments.size():
		segments[i].color = tint if i<count else Color("40393b")
