extends Control

signal closed
const Campaign = preload("res://features/battle/campaign.gd")
const UI = preload("res://shared/ui/gothic.gd")
const Preview = preload("res://features/monster_codex/showcase.gd")
const Art = preload("res://features/board/hud_art.gd")
var profile: Campaign
var preview: Preview
var balance: Label
var title: Label
var note: Label
var draw_button: Button
var back: Button
var busy := false
var slots := {}
var rates := {}
var remaining_labels := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var page := UI.panel(self,Rect2(108,48,1704,984),UI.PAPER,UI.LINE,18)
	UI.label(page,Rect2(57,27,485,78),"怪兽召唤",42,UI.TEAL)
	balance = UI.label(page,Rect2(962,35,427,62),"",26,UI.TEAL,true)
	back = UI.button(page,Rect2(1417,33,231,66),"返回主菜单",closed.emit,false,23)
	Art.metal(page,Rect2(48,132,914,679),Color("251c26"),false,true)
	preview = Preview.new()
	UI.place(page,preview,Rect2(66,153,878,503))
	preview.prepare_die()
	title = UI.label(page,Rect2(60,657,892,68),"投出怪兽骰",36,UI.TEAL,true)
	note = UI.label(page,Rect2(60,729,892,47),"每次召唤必得一只未拥有的怪兽",21,UI.INK,true)
	UI.label(page,Rect2(1010,137,628,58),"怪兽收藏",29,UI.TEAL)
	var order := Campaign.Catalog.strength_order()
	for i in order.size():
		var id: int = order[i]
		var entry: Dictionary = Campaign.Catalog.ALL[id]
		var tile := UI.panel(page,Rect2(1010+i%5*128,208+floori(i/5.)*119,114,108),UI.WHITE,UI.TIER[entry.tier],6,2)
		UI.picture(tile,Rect2(8,5,98,98),Campaign.Catalog.portrait(entry))
		tile.mouse_filter = Control.MOUSE_FILTER_STOP
		slots[id] = tile
	var i := 0
	for tier in Campaign.WEIGHTS:
		rates[tier] = UI.label(page,Rect2(993+i*218,703,214,44),"",24,UI.TIER[tier],true)
		remaining_labels[tier] = UI.label(page,Rect2(993+i*218,754,214,42),"",19,UI.MUTED,true)
		i += 1
	draw_button = UI.button(page,Rect2(236,842,538,94),"召唤一次    ·    100 点",_draw_one,true,29)
	Art.metal(draw_button,Rect2(0,0,538,94),Color("79211c"))
	UI.label(page,Rect2(997,844,644,87),"主线首通获得抽卡点数  ·  集齐的品质自动退出召唤池",20,UI.MUTED,true)
	refresh()

func refresh() -> void:
	balance.text = "收藏 %d / 20    ·    点数 %d" % [profile.owned.size(),profile.points]
	for id in slots:
		var owned: bool = id in profile.owned
		slots[id].modulate = Color.WHITE if owned else Color("665962")
		slots[id].tooltip_text = Campaign.Catalog.ALL[id].title+(" · 已拥有" if owned else " · 未解锁")
	var pools := profile.remaining()
	var total := Campaign.total_weight(pools)
	for tier in rates:
		var left: int = pools[tier].size()
		rates[tier].text = tier+("   %s%%" % String.num(100.0*Campaign.WEIGHTS[tier]/total,2).trim_suffix(".0") if left else "")
		remaining_labels[tier].text = "剩余 %d 只" % left if left else "已集齐"
	draw_button.disabled = busy or total==0 or profile.points<Campaign.COST
	draw_button.modulate.a = .53 if draw_button.disabled else 1.
	draw_button.text = "召唤一次    ·    100 点" if profile.points>=Campaign.COST else "还差 %d 点" % (Campaign.COST-profile.points)
	if total==0:
		draw_button.text = "全部怪兽已集齐"
		note.text = "收藏完成  ·  可在资料目录查看全部怪兽"
		if not preview.piece:
			title.text = "怪兽收藏完成"
	back.disabled = busy

func _draw_one() -> void:
	if busy or profile.points<Campaign.COST or profile.owned.size()>=Campaign.Catalog.ALL.size():
		return
	var roll := profile.draw()
	if roll.is_empty():
		note.text = "进度保存失败，本次未扣点"
		return
	busy = true
	draw_button.disabled = true
	back.disabled = true
	title.add_theme_color_override("font_color",UI.TEAL)
	title.text = "召唤中…"
	note.text = ""
	await preview.summon(roll.id)
	var entry: Dictionary = Campaign.Catalog.ALL[roll.id]
	title.text = entry.tier+"    ·    "+entry.title
	title.add_theme_color_override("font_color",UI.TIER[entry.tier])
	note.text = "新怪兽已解锁   ·   已可加入出战阵容"
	busy = false
	refresh()
