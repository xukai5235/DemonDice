extends Control

signal closed
signal section_changed

const UI = preload("res://shared/ui/gothic.gd")
const Icons = preload("res://shared/ui/effect_icons.gd")
const Items = preload("res://content/items/catalog.gd")
const Buffs = preload("res://content/buffs/catalog.gd")
const BuffDetail = preload("res://features/buff_codex/buff_detail.gd")
const COLORS = {"进攻":Color("fb9075"),"防护":Color("7fc3d9"),"机动":Color("76cead")}
var show_buffs := false
var category := "全部"
var current := ""
var page: Control
var detail: Panel
var cards := {}
var origin := {}

func _ready() -> void:
	_build()

func _entries() -> Dictionary:
	return Buffs.ALL if show_buffs else Items.ALL

func _group(id: String) -> String:
	if show_buffs:
		return Buffs.ALL[id].group
	return Items.category(id)

func _matches(id: String, group: String) -> bool:
	if group=="事件道具":
		return id in Items.EVENTS
	if group=="系统选择":
		return id not in Items.EVENTS
	return group=="全部" or group==_group(id)

func _build() -> void:
	if page:
		page.hide()
		page.queue_free()
		detail = null
	page = Control.new()
	UI.place(self,page,Rect2(0,0,1600,960))
	cards.clear()
	section_changed.emit()
	var groups := ["全部","进攻","防护","机动"]
	if not show_buffs:
		groups = ["全部","系统选择","事件道具","进攻","防护","机动"]
	var entries := _entries()
	for i in groups.size():
		var group: String = groups[i]
		var count := 0
		for id in entries:
			if _matches(id,group):
				count += 1
		UI.button(page,Rect2(62+158*i,140,150,55),"%s   %d" % [group,count],_filter.bind(group),category==group,18)
	var first := ""
	for id in entries:
		var group := _group(id)
		if not _matches(id,category):
			continue
		if first.is_empty():
			first = id
		var n := cards.size()
		var rect := Rect2(62+(n%7)*134,221+floori(n/7.0)*164,128,150)
		if show_buffs:
			rect = Rect2(62+(n%4)*235,221+floori(n/4.0)*164,219,153)
		var card := UI.button(page,rect,"",_select.bind(id))
		card.accessibility_name = entries[id].title
		var color: Color = COLORS[group]
		if show_buffs:
			UI.panel(card,Rect2(71,4,78,78),color.darkened(0.68),color.darkened(0.68),68,0)
			UI.picture(card,Rect2(76,9,68,68),Icons.icon(id,color))
			UI.label(card,Rect2(0,80,219,36),entries[id].title,25,UI.INK,true)
			UI.label(card,Rect2(0,116,219,31),"%s  ·  %s" % [group,Buffs.duration_label(id)],17,UI.MUTED,true)
		else:
			UI.picture(card,Rect2(25,12,78,78),Icons.icon(id,color))
			UI.label(card,Rect2(0,88,128,32),entries[id].title,21,UI.INK,true)
			var text := ("事件 · " if id in Items.EVENTS else "系统 · ")+Items.category(id)
			UI.label(card,Rect2(0,120,128,23),text,15,UI.MUTED,true)
		cards[id] = card
		card.focus_entered.connect(_select.bind(id))
	UI.label(page,Rect2(62,883,930,42),"方向键选择    ·    点击详情中的关联条目可切换图鉴    ·    Esc 返回",18,UI.MUTED)
	if not origin.is_empty():
		UI.button(page,Rect2(1039,903,490,43),"返回「%s」" % origin.title,back,false,18)
	var target := current if cards.has(current) else first
	current = ""
	_select(target)
	if is_visible_in_tree():
		cards[target].grab_focus()

func _select(id: String) -> void:
	GameAudio.accent("page",-3.0)
	if current == id:
		return
	if cards.has(current):
		cards[current].add_theme_stylebox_override("normal",UI.style(UI.WHITE,UI.LINE,16,4))
	current = id
	cards[id].add_theme_stylebox_override("normal",UI.style(Color("62332b"),UI.TEAL,16,4))
	if is_instance_valid(detail):
		detail.hide()
		detail.queue_free()
	detail = UI.panel(page,Rect2(1036,137,494,752))
	var entries := _entries()
	var entry: Dictionary = entries[id]
	var group := _group(id)
	var color: Color = COLORS[group]
	UI.panel(detail,Rect2(28,30,134,134),color.darkened(0.68),color.darkened(0.68),27,0)
	UI.picture(detail,Rect2(40,42,110,110),Icons.icon(id,color))
	UI.label(detail,Rect2(188,43,280,38),"NO. %02d   /   %s" % [entries.keys().find(id)+1,group],19,UI.TEAL)
	UI.label(detail,Rect2(185,84,280,68),entry.title,38)
	if show_buffs:
		BuffDetail.render(detail,id,_link)
	else:
		_item(entry)

func _item(item: Dictionary) -> void:
	var target := "己方核心" if item.effect in ["repair","sentinel"] else ("己方队伍" if item.effect == "haste" else "装备怪兽")
	var rows := [["作用目标",target],["获取途径",Items.EVENTS[current].site if current in Items.EVENTS else "定期三选一"],["持续时间","常驻至怪兽退场"]]
	for i in rows.size():
		UI.label(detail,Rect2(32,195+i*58,140,48),rows[i][0],20,UI.MUTED)
		UI.label(detail,Rect2(192,195+i*58,280,48),rows[i][1],22)
	UI.panel(detail,Rect2(30,386,434,196),UI.PAPER,UI.PAPER,16,0)
	UI.label(detail,Rect2(51,402,390,38),"事件判定 · 组合效果" if current in Items.EVENTS else "系统选择 · 使用效果",19,UI.TEAL)
	var description := UI.label(detail,Rect2(51,443,390,116),"",20)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.text = Items.description(current)
	if current in Items.EVENTS:
		var lands := PackedStringArray()
		var partners := PackedStringArray()
		for land in Items.SITE_POOLS:
			if current in Items.SITE_POOLS[land]:
				lands.append(preload("res://content/terrain/catalog.gd").ALL[land].title)
		for effect in Items.EVENTS[current].pair:
			for id in Items.sources(effect):
				partners.append(Items.ALL[id].title)
		for i in 2:
			var line := UI.label(detail,Rect2(35,590+i*72,423,68),"",18,UI.TEAL if i==0 else UI.MUTED)
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.text = ("搭配   "+"、".join(partners)) if i==0 else ("地形   "+"、".join(lands))
	else:
		UI.label(detail,Rect2(30,598,434,42),"同类效果取最高值，道具独立于 Buff 槽",18,UI.MUTED,true)
	if item.effect in Buffs.ALL:
		UI.button(detail,Rect2(30,655,434,62),"查看 Buff · "+Buffs.ALL[item.effect].title,_link.bind(item.effect),true,22)

func _filter(group: String) -> void:
	category = group
	_build()

func select_section(buffs: bool) -> void:
	if show_buffs!=buffs:
		origin.clear()
		_change("")

func _link(id: String) -> void:
	origin = {"category":category, "id":current, "title":_entries()[current].title}
	_change(id)

func _change(id: String) -> void:
	show_buffs = not show_buffs
	category = "全部"
	current = id
	_build()

func back() -> void:
	if origin.is_empty():
		_close()
		return
	show_buffs = not show_buffs
	category = origin.category
	current = origin.id
	origin.clear()
	_build()

func _close() -> void:
	closed.emit()
