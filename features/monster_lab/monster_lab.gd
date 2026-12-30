extends Control

signal closed

const UI = preload("res://shared/ui/gothic.gd")
const Catalog = preload("res://content/monsters/catalog.gd")
const Roster = preload("res://features/monster_lab/dice_roster.gd")
const Die = preload("res://features/monster_lab/folding_die.gd")
const STAGE = Rect2(771,169,720,415)
const PURPLE = Color("c69dda")

var roster := Roster.new()
var die := Die.new()
var selected := 0
var slot := 0
var busy := false
var replaying := false
var picked_new := false
var cards: Array[Button] = []
var slots: Array[Button] = []
var status: Label
var nameplate: Label
var count_label: Label
var load_button: Button
var remove_button: Button
var back: Button

func _ready() -> void:
	UI.label(self,Rect2(60,32,440,78),"怪兽实验室",46)
	UI.label(self,Rect2(365,52,830,50),"装入两只不同的怪兽，王牌最多 1 只，精英最多 2 只。",22,UI.MUTED)
	back = UI.button(self,Rect2(1344,40,190,60),"返回主菜单",_close,false,22)
	UI.panel(self,Rect2(741,131,793,568))
	var shelf := UI.card_list(self,Rect2(52,124,686,508),995)
	var order := Catalog.strength_order()
	cards.resize(order.size())
	for rank in order.size():
		var i := order[rank]
		var e: Dictionary = Catalog.ALL[i]
		var card := UI.button(shelf,Rect2(5+rank%5*133,6+floori(rank/5.0)*246,122,230),"",_pick.bind(i))
		card.accessibility_name = e.title
		card.tooltip_text = Catalog.TRAITS[e.id].name+" · "+Catalog.trait_text(e.id)+"\n"+preload("res://features/battle/tactics.gd").skill_text(e.id)
		UI.label(card,Rect2(0,12,122,30),e.tier,17,UI.TIER[e.tier],true)
		UI.picture(card,Rect2(5,47,112,112),Catalog.portrait(e))
		UI.label(card,Rect2(0,163,122,34),e.title,21,UI.INK,true)
		UI.label(card,Rect2(0,197,122,23),"",15,PURPLE,true).name = "Badge"
		cards[i] = card
	count_label = UI.label(self,Rect2(60,637,530,52),"",28)
	for i in Roster.CAPACITY:
		var b := UI.button(self,Rect2(60+i*373,733,354,150),"",_slot.bind(i))
		UI.panel(b,Rect2(20,21,108,108),Color("382a3d"),PURPLE,18,3)
		UI.picture(b,Rect2(25,26,98,98),null).name = "Art"
		UI.label(b,Rect2(20,20,108,108),"＋",38,PURPLE,true).name = "Plus"
		UI.label(b,Rect2(151,27,188,37),"骰位  0%d" % (i+1),19,PURPLE)
		UI.label(b,Rect2(151,68,195,52),"",26).name = "Monster"
		slots.append(b)
	nameplate = UI.label(self,Rect2(758,144,757,52),"",26,UI.INK,true)
	status = UI.label(self,Rect2(752,531,768,52),"",20,UI.MUTED,true)
	remove_button = UI.button(self,Rect2(836,600,197,65),"取出怪兽",_remove,false,22)
	load_button = UI.button(self,Rect2(1055,600,360,65),"",_load_die,true)
	UI.place(self,die,STAGE)
	die.sealed.connect(_arrive)
	slot = maxi(0,roster.slots.find(-1))
	_pick(roster.slots[slot] if roster.slots[slot] >= 0 else order[0])
	cards[selected].grab_focus()

func _pick(index: int) -> void:
	if busy:
		return
	selected = index
	var existing := roster.slots.find(index)
	picked_new = existing < 0
	if existing >= 0:
		slot = existing
	_refresh()

func _slot(index: int) -> void:
	if busy:
		return
	slot = index
	if roster.slots[slot] >= 0 and not picked_new:
		selected = roster.slots[slot]
	elif selected in roster.slots:
		for i in Catalog.strength_order():
			if Catalog.fits(roster.slots,slot,i):
				selected = i
				break
	_refresh()

func _refresh() -> void:
	var entry: Dictionary = Catalog.ALL[selected]
	nameplate.text = "%s   ·   %s属性   ·   %s" % [entry.title,entry.element,entry.reach]
	count_label.text = "怪兽骰  %d / 2     ·     强度降序 · %d 种" % [roster.count(),Catalog.ALL.size()]
	(cards[selected].get_parent().get_parent() as ScrollContainer).ensure_control_visible(cards[selected])
	for i in cards.size():
		var at := roster.slots.find(i)
		cards[i].get_node("Badge").text = "骰位 0%d" % (at+1) if at >= 0 else ""
		_mark(cards[i],i==selected)
	for i in slots.size():
		var index := roster.slots[i]
		var title: String = Catalog.ALL[index].title if index >= 0 else "空骰位"
		slots[i].get_node("Monster").text = title
		slots[i].accessibility_name = "骰位 %d %s" % [i+1,title]
		slots[i].get_node("Art").texture = Catalog.portrait(Catalog.ALL[index]) if index >= 0 else null
		slots[i].get_node("Plus").visible = index < 0
		_mark(slots[i],i==slot)
	die.preview(Catalog.portrait(entry))
	var current := roster.slots[slot]
	remove_button.disabled = current < 0
	remove_button.modulate.a = 0.45 if current < 0 else 1.0
	load_button.disabled = not Catalog.fits(roster.slots,slot,selected)
	if load_button.disabled:
		load_button.text = "已达上限"
		status.text = "王牌最多 1 只，精英最多 2 只。请选择同级骰位替换。"
	elif current == selected:
		load_button.text = "重播装填"
		status.text = "已装入骰位 0%d，选择其他怪兽可替换。" % (slot+1)
	elif current >= 0:
		load_button.text = "替换骰位 0%d" % (slot+1)
		status.text = "%s 将替换 %s" % [entry.title,Catalog.ALL[current].title]
	else:
		load_button.text = "装入骰位 0%d" % (slot+1)
		status.text = "王牌最多 1 只  ·  精英最多 2 只"

func _mark(button: Button, active: bool) -> void:
	button.add_theme_stylebox_override("normal", UI.style(Color("62332b") if active else UI.WHITE,UI.TEAL if active else UI.LINE,16,3))

func _load_die() -> void:
	if busy or load_button.disabled:
		return
	replaying = roster.slots[slot] == selected
	busy = true
	load_button.text = "装填中…"
	status.text = "%s  ·  骰面合拢" % Catalog.ALL[selected].title
	die.play()

func _arrive() -> void:
	status.text = "骰位 0%d" % (slot+1)
	var destination := slots[slot].position + Vector2(74,75)
	var motion := create_tween().set_parallel(true)
	motion.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	motion.tween_property(die,"position",destination - STAGE.size * 0.235,0.48)
	motion.tween_property(die,"scale",Vector2.ONE * 0.47,0.48)
	motion.chain().tween_callback(_commit)

func _commit() -> void:
	die.position = STAGE.position
	die.scale = Vector2.ONE
	busy = false
	var saved_slot := slot
	var result: int = OK if replaying else roster.set_slot(slot,selected)
	if result == OK:
		picked_new = false
	var title: String = Catalog.ALL[selected].title
	if result == OK and not replaying and roster.count() < Roster.CAPACITY:
		slot = roster.slots.find(-1)
		for i in Catalog.strength_order():
			if Catalog.fits(roster.slots,slot,i):
				selected = i
				break
	_refresh()
	if result != OK:
		status.text = "保存失败，原有骰组未更改。"
	elif not replaying:
		status.text = "%s 已装入骰位 0%d。%s" % [title,saved_slot+1,"两颗已集齐！返回主菜单，点击开始游戏。" if roster.count()==2 else "已选中下一空位。"]

func _remove() -> void:
	if busy or roster.slots[slot] < 0:
		return
	var result := roster.set_slot(slot,-1)
	picked_new = false
	_refresh()
	status.text = "已取出怪兽" if result == OK else "保存失败，原有骰组未更改。"

func _close() -> void:
	if not busy:
		closed.emit()
