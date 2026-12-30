extends Control

signal closed

const UI = preload("res://shared/ui/gothic.gd")
const Icons = preload("res://shared/ui/effect_icons.gd")
const Catalog = preload("res://content/monsters/catalog.gd")
const Codex = preload("res://features/monster_codex/monster_codex.gd")
const Guide = preload("res://features/item_codex/field_guide.gd")
var monsters := Codex.new()
var guide := Guide.new()
const Land = preload("res://content/terrain/catalog.gd")
var terrain := Control.new()
var description: Label
var heading: Label
var tabs: Array[Button] = []

func _ready() -> void:
	add_child(monsters)
	UI.place(self,terrain,Rect2(0,140,1600,780))
	var panel := UI.panel(terrain,Rect2(1040,25,495,685))
	heading = UI.label(panel,Rect2(30,25,435,70),"",31,UI.TEAL)
	description = UI.label(panel,Rect2(30,105,435,250),"",23,UI.INK)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var help := UI.label(panel,Rect2(30,360,435,295),"",21,UI.MUTED)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.text = "冒险祭坛 · 第 4 轮开放\n铺路后确认移动，停在祭坛上抢夺随机祝福。\n领取后双方立即冷却，间隔 3 个完整轮次。\n悬停查看下次祝福，同名刷新，满槽替换最早增益。"
	for i in Land.ALL.size():
		var id: String = Land.ALL.keys()[i]
		var info: Dictionary = Land.ALL[id]
		var tile := UI.button(terrain,Rect2(65+193*(i%5),25+140*(i/5),178,125),"",_land.bind(id))
		UI.picture(tile,Rect2(54,7,70,70),Icons.icon(id,info.tint))
		UI.label(tile,Rect2(4,78,170,42),info.title,21,info.tint,true)
		tile.focus_entered.connect(_land.bind(id))
	_land("volcano")
	guide.hide()
	guide.closed.connect(closed.emit)
	guide.section_changed.connect(_highlight)
	add_child(guide)
	UI.label(self,Rect2(68,32,300,80),"资料目录",42)
	var icons := [Catalog.portrait(Catalog.ALL[0]),Icons.icon("ring",UI.TEAL),Icons.icon("haste",UI.TEAL),Icons.icon("volcano",UI.TEAL)]
	for i in 4:
		var caption: String = ["怪兽","装备","Buff","地形"][i]
		var tab := UI.button(self,Rect2(354+i*232,36,216,75),"",select.bind(i))
		tab.accessibility_name = caption+"图鉴"
		UI.picture(tab,Rect2(21,7,61,61),icons[i])
		UI.label(tab,Rect2(86,0,106,75),caption,25,UI.INK,true)
		tabs.append(tab)
	UI.button(self,Rect2(1310,43,220,60),"返回主菜单",closed.emit,false,21)
	select(0)

func select(index: int) -> void:
	monsters.visible = index==0
	terrain.visible = index==3
	guide.visible = index in [1,2]
	if guide.visible:
		guide.select_section(index==2)
	_highlight()
	tabs[index].grab_focus()

func _highlight() -> void:
	var selected := 3 if terrain.visible else 0 if monsters.visible else (2 if guide.show_buffs else 1)
	for i in tabs.size():
		var chosen := i==selected
		tabs[i].add_theme_stylebox_override("normal",UI.style(Color("72271d") if chosen else UI.WHITE,UI.TEAL if chosen else UI.LINE))

func _land(id: String) -> void:
	heading.text = Land.ALL[id].title
	var source := "好友对战特殊地形" if id in Land.SPECIAL else ("第三关起 · 属性地形" if id in Land.ELEMENTS else "第四关起 · 战术地形与融合")
	description.text = source+"\n\n"+Land.describe(id)+"\n\n可遇事件 · "+Guide.Items.sites_for(id)

func back() -> void:
	if guide.visible and not guide.origin.is_empty():
		guide.back()
	else:
		closed.emit()
