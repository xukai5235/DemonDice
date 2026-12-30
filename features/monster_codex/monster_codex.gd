extends Control


const UI = preload("res://shared/ui/gothic.gd")
const Catalog = preload("res://content/monsters/catalog.gd")
const Showcase = preload("res://features/monster_codex/showcase.gd")
var profile := preload("res://features/battle/campaign.gd").new()
var preview: Showcase
const FILTERS = ["全部","王牌","精英","小怪"]
var tabs: Array[Button] = []
var cards: Array[Button] = []
var selected := 0
var detail: Panel
var shelf: Control

func _ready() -> void:
	for i in FILTERS.size():
		var count := 0
		for entry in Catalog.ALL:
			if i == 0 or entry.tier == FILTERS[i]:
				count += 1
		tabs.append(UI.button(self,Rect2(70+i*173,150,157,58),"%s  %d" % [FILTERS[i],count],_filter.bind(i),false,22))
	shelf = UI.card_list(self,Rect2(65,231,959,589),1120)
	for i in Catalog.ALL.size():
		var entry: Dictionary = Catalog.ALL[i]
		var card := UI.button(shelf,Rect2(0,0,175,254),"",_select.bind(i))
		card.accessibility_name = entry.title
		card.tooltip_text = "已拥有" if i in profile.owned else "未解锁 · 可在怪兽召唤获得"
		card.focus_entered.connect(_select.bind(i))
		UI.label(card,Rect2(15,9,145,34),"%02d   ·   %s" % [i+1,entry.tier],17,UI.TIER[entry.tier],true)
		UI.picture(card,Rect2(12,44,151,151),Catalog.portrait(entry))
		UI.label(card,Rect2(0,199,175,42),entry.title,23,UI.INK,true)
		cards.append(card)
	UI.label(self,Rect2(70,838,905,44),"等级优先，同级按基础攻防之和排序    ·    方向键切换    ·    Esc 返回",20,UI.MUTED)
	_filter(0)
	cards[selected].grab_focus()

func _filter(index: int) -> void:
	for i in tabs.size():
		tabs[i].add_theme_stylebox_override("normal",UI.style(Color("62332b") if i==index else UI.WHITE,UI.TEAL if i==index else UI.LINE,16,2))
	var visible_ids: Array[int] = []
	for i in Catalog.strength_order():
		var card := cards[i]
		card.visible = index == 0 or Catalog.ALL[i].tier == FILTERS[index]
		if card.visible:
			var slot := visible_ids.size()
			card.position = Vector2(4+slot%5*188,8+floori(slot/5.0)*279)
			visible_ids.append(i)
	shelf.custom_minimum_size.y = ceilf(visible_ids.size()/5.0)*279
	(shelf.get_parent() as ScrollContainer).scroll_vertical = 0
	_select(visible_ids[0])

func _select(index: int) -> void:
	GameAudio.accent("page",-3.0)
	if detail and selected == index:
		return
	cards[selected].remove_theme_stylebox_override("normal")
	cards[selected].add_theme_stylebox_override("normal",UI.style(UI.WHITE,UI.LINE,16,4))
	selected = index
	cards[index].add_theme_stylebox_override("normal",UI.style(Color("62332b"),UI.TEAL,16,4))
	if detail:
		detail.hide()
		detail.queue_free()
	var entry: Dictionary = Catalog.ALL[index]
	detail = UI.panel(self,Rect2(1034,147,480,720))
	var tint: Color = UI.TINT[entry.element]
	UI.panel(detail,Rect2(24,24,432,267),tint,tint,18,0)
	preview = Showcase.new()
	UI.place(detail,preview,Rect2(25,25,430,218))
	preview.display(index)
	preview.tooltip_text = "按住左键拖动旋转"
	for i in 4:
		var act := UI.button(detail,Rect2(30+106*i,243,100,43),["待机","移动","攻击","技能"][i],preview.play_action.bind(["Idle","Move","Attack","Skill"][i]),false,17)
		if i==3:
			act.tooltip_text = preload("res://features/battle/tactics.gd").skill_text(entry.id)
	UI.label(detail,Rect2(323,352,129,50),"已拥有" if index in profile.owned else "未解锁",18,UI.TEAL,true)
	UI.label(detail,Rect2(32,303,416,40),"NO. %02d    /    %s    ·    基础防御 %d" % [index+1,entry.tier,entry.defense],20,UI.TIER[entry.tier])
	UI.label(detail,Rect2(32,345,416,65),entry.title,42)
	var traits := UI.label(detail,Rect2(32,419,416,42),"%s属性  ·  %s  ·  %s  ·  %s" % [entry.element,entry.reach,entry.role,"飞行" if Catalog.flying(index) else "地面"],20,UI.TEAL)
	if Catalog.flying(index):
		traits.mouse_filter = Control.MOUSE_FILTER_STOP
		traits.tooltip_text = "飞行免疫地面接触效果，仍受迷雾、雷晶区和特殊地形影响。须沿道路移动。"
	UI.label(detail,Rect2(32,459,416,36),Catalog.affinity(entry.element),19,UI.INK)
	var passive := UI.label(detail,Rect2(32,496,416,77),"",18,UI.TEAL)
	passive.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	passive.text = "【%s】%s" % [Catalog.TRAITS[entry.id].name,Catalog.trait_text(entry.id)]
	var skill := UI.label(detail,Rect2(32,564,416,65),"",17,UI.INK)
	skill.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var spells := preload("res://features/battle/tactics.gd").skill_text(entry.id)
	skill.mouse_filter = Control.MOUSE_FILTER_STOP
	skill.tooltip_text = spells
	var titles := PackedStringArray()
	for line in spells.split("\n"):
		titles.append(line.get_slice(" · ",0))
	skill.text = " / ".join(titles)+"\n悬停查看三项技能 · 独立冷却"
	# Enable wrapping before assigning text so a single line cannot widen the label.
	var lore := UI.label(detail, Rect2(32, 634, detail.size.x - 64, 82), "", 16, UI.MUTED)
	lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lore.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	lore.add_theme_constant_override("line_spacing",2)
	lore.text = entry.lore
