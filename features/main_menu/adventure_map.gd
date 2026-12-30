extends Control

signal leave
signal choose(index: int)
const UI = preload("res://shared/ui/gothic.gd")
const Icons = preload("res://shared/ui/effect_icons.gd")
const Rules = preload("res://features/battle/solo_rules.gd")
const Campaign = preload("res://features/battle/campaign.gd")
const Art = preload("res://assets/ui/adventure.png")
var profile: Campaign
var details: Panel
var nodes: Array[Button] = []
var index := 0
var seed_value := 0

func scene(i: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = Art
	var h := Art.get_height()/5.0
	atlas.region = Rect2(0,h*i+3,Art.get_width(),h-6)
	return atlas

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	seed_value = randi()
	UI.label(self,Rect2(128,38,750,77),"单人冒险    ·    %d / 5" % profile.cleared,38,UI.INK)
	UI.button(self,Rect2(1300,43,238,61),"重看首关引导",choose.emit.bind(-1),false,22)
	UI.button(self,Rect2(1576,43,202,61),"返回",leave.emit,false,23)
	for i in 5:
		var rect := Rect2(143+(i%2)*85,843-177*i,766,146)
		var node := UI.button(self,rect,"",select.bind(i))
		nodes.append(node)
		node.disabled = not profile.unlocked(i)
		var picture := UI.picture(node,Rect2(6,6,754,134),scene(i))
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.modulate = Color("43414e") if node.disabled else Color.WHITE
		UI.panel(node,Rect2(9,82,363,56),Color("120f14ee"),UI.LINE)
		UI.label(node,Rect2(22,81,342,56),"%02d   %s    %s" % [i+1,Campaign.LEVELS[i],"未解锁" if node.disabled else ("已通关" if i<profile.cleared else "")],23,UI.MUTED if node.disabled else UI.TEAL)
		if node.disabled:
			for j in 15:
				var chain := UI.panel(node,Rect2(350+j*27,43+j*5,38,17),Color.TRANSPARENT,Color("807a77"),8,2)
				chain.rotation = .19
		if i<4:
			UI.panel(self,Rect2(552,rect.position.y-31,7,31),UI.TEAL if profile.cleared>i else UI.LINE,2,0)
	select(mini(4,profile.cleared))

func select(i: int) -> void:
	if not profile.unlocked(i) or i>=5:
		return
	index = i
	if details:
		details.hide()
		details.queue_free()
	var mode := Rules.new(i+1,seed_value)
	details = UI.panel(self,Rect2(1080,135,690,850),UI.PAPER,UI.LINE,18)
	UI.label(details,Rect2(39,23,605,70),mode.title(),38,UI.TEAL)
	UI.label(details,Rect2(40,103,615,52),"%d × %d    ·    核心 %d    ·    每方 %d 只" % [mode.size,mode.size,mode.hp,mode.capacity],22,UI.INK)
	for j in mode.enemies.size():
		var entry: Dictionary = Campaign.Catalog.ALL[mode.enemies[j]]
		UI.picture(details,Rect2(50+297*j,178,115,115),Campaign.Catalog.portrait(entry))
		UI.label(details,Rect2(168+297*j,196,165,75),"深渊魔王" if i==4 and not j else entry.title,24,UI.INK)
	UI.picture(details,Rect2(44,334,67,67),Icons.icon(["flag","mail","herb","charm","blades"][i],UI.TEAL))
	UI.label(details,Rect2(129,332,500,70),["铺路与攻击","反击与装备","地形与祭坛","技能与策略","魔王与全局规则"][i],27,UI.TEAL)
	var body := UI.label(details,Rect2(46,417,593,160),"",23,UI.INK)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.text = mode.text()
	UI.label(details,Rect2(44,605,595,64),"首通奖励已领取" if i<profile.cleared else "首通奖励   +%d 抽卡点" % Campaign.prize(i),25,UI.TEAL,true)
	UI.button(details,Rect2(46,702,595,95),"开始挑战",choose.emit.bind(i),true,31)
	for j in nodes.size():
		nodes[j].modulate = Color.WHITE if i==j or nodes[j].disabled else Color("c4b9a9")
