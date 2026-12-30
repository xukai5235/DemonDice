extends Control

signal leave
signal start
var bans := {}
const Rules = preload("res://features/battle/solo_rules.gd")
var rules := Rules.new()
var full_pool := {}
var twist_roll := 0
var pool_view := Control.new()
var plan_heading: Label
var rules_box: Panel
var stage_name: Label
var stage_body: Label
var stage_tip: Label
var stage_icon: TextureRect
var recap: Control
var recap_text: Label
var stage_note: Label
var plan_choice := ""
const Campaign = preload("res://features/battle/campaign.gd")
var profile := Campaign.new()
var level := 0
var training := false
var lesson: Control
var reward: Label
var lists := {}
var list_button: Button
var available := false
const UI = preload("res://shared/ui/gothic.gd")
const Room = preload("res://features/lan/room.gd")
const Catalog = Room.Monsters
const Plans = Room.Tactics.PLANS
const Icons = preload("res://shared/ui/effect_icons.gd")
const Art = preload("res://features/board/hud_art.gd")
const EMBLEMS := {"assault":"blades","wall":"shield","fate":"lens","wind":"boots","nature":"herb","forge":"mail","arcane":"charm","resolve":"heart"}
var plan_title: Label
var plan_detail: Label
var plan_emblem: TextureRect
var selection: Array[TextureRect] = []
var tier_limit: Label
var marks := {}
var room: Room
var party: Array[int] = []
var strategy := ""
var cards := {}
var plans := {}
var roster: Panel
var duel: Panel
var summary: Label
var peer_label: Label
var confirm: Button
var moves: Array[Button] = []
const Glyph = preload("res://shared/ui/menu_icons.gd")
const SYMBOLS := ["rock","scissors","paper"]
var hand_icons: Array[TextureRect] = []
var revealed: Array[Label] = []
var acknowledge: Button
var round_label: Label
var result: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if room:
		bans = room.bans
	roster = UI.panel(self,Rect2(108,48,1704,984),UI.PAPER,UI.LINE,28)
	UI.label(roster,Rect2(48,20,485,64),"出战准备",39,UI.INK)
	peer_label = UI.label(roster,Rect2(1110,28,520,50),"",22,UI.TEAL,true)
	tier_limit = UI.label(roster,Rect2(48,90,580,46),"",20,UI.TEAL)
	var order := Catalog.strength_order()
	for i in order.size():
		var id: int = order[i]
		var entry: Dictionary = Catalog.ALL[id]
		var owned: bool = id in profile.owned
		var card := UI.button(roster,Rect2(48+i%5*118,145+floori(i/5.0)*143,110,135),"",_toggle.bind(id))
		var hue: Color = UI.TINT[entry.element]
		var disc := UI.panel(card,Rect2(6,5,98,96),hue,hue,4,0)
		var portrait := UI.picture(disc,Rect2(3,3,92,90),Catalog.portrait(entry))
		if not owned:
			portrait.modulate = Color("756d70")
		UI.label(card,Rect2(0,101,110,31),entry.title if owned else "未解锁",17,UI.TIER[entry.tier] if owned else UI.MUTED,true)
		var badge := UI.panel(card,Rect2(4,4,30,30),Color("6d2019"),UI.TEAL,4,0)
		marks[id] = UI.label(badge,Rect2(0,0,30,30),"",17,UI.INK,true)
		card.accessibility_name = entry.title
		card.tooltip_text = "%s · %s · %s · %s\n生命 %d   攻击 %d   防御 %d\n%s" % [entry.title,entry.tier,entry.element,entry.reach,Catalog.base_health(entry),Catalog.base_power(entry),entry.defense,Room.Tactics.skill_text(entry.id)]
		if not owned:
			card.tooltip_text += "\n通过主菜单的怪兽召唤解锁"
		cards[id] = card
	UI.place(roster,pool_view,Rect2(0,0,1704,834))
	pool_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list_button = UI.button(pool_view,Rect2(655,85,373,56),"",_switch_list,false,21)
	for category in (["场地"] if room else ["场地","Buff","道具"]):
		var y := 157+lists.size()*190
		var heading := {"场地":"地形","Buff":"增益","道具":"道具"}[category] as String
		if not room and category=="Buff":
			heading = "祭坛" if level>=2 else "本关无祭坛"
		if not room and category=="场地" and level<2:
			heading = "普通骰仅铺路"
		UI.label(pool_view,Rect2(659,y,364,34),heading,20,UI.TEAL)
		var grid := Control.new()
		UI.place(pool_view,grid,Rect2(655,y+38,373,110))
		lists[category] = grid
	if room:
		_update_list()
	plan_heading = UI.label(roster,Rect2(1074,89,536,46),"被动策略   ·   八选一",22,UI.TEAL)
	for key in Plans:
		var spec: Array = Plans[key]
		var n := plans.size()
		var button := UI.button(roster,Rect2(1074+n%4*147,148+floori(n/4.)*171,134,157),"",_plan.bind(key))
		UI.picture(button,Rect2(15,7,104,104),Icons.icon(EMBLEMS[key],UI.TEAL))
		UI.label(button,Rect2(0,111,134,37),spec[0],21,UI.INK,true)
		button.accessibility_name = spec[0]
		button.mouse_entered.connect(_preview.bind(key))
		button.focus_entered.connect(_preview.bind(key))
		button.mouse_exited.connect(_restore_plan)
		button.focus_exited.connect(_restore_plan)
		plans[key] = button
	Art.metal(roster,Rect2(1074,507,575,211),Color("251e1d"),false,true)
	plan_emblem = UI.picture(roster,Rect2(1097,557,110,110),null)
	plan_title = UI.label(roster,Rect2(1227,530,400,50),"",26,UI.TEAL)
	plan_detail = UI.label(roster,Rect2(1227,582,392,115),"",19,UI.INK)
	plan_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.button(roster,Rect2(48,863,204,77),"离开房间" if room else "返回",leave.emit,false,23)
	for i in (3 if not room and level==5 else 2):
		var slot := Rect2(385+90*i,863,78,78)
		Art.metal(roster,slot,Color("312626"),true,true)
		selection.append(UI.picture(roster,slot.grow(-8),null))
	summary = UI.label(roster,Rect2(658,865,383,72),"",23,UI.INK,true)
	confirm = UI.button(roster,Rect2(1074,854,575,90),"",_lock,true,29)
	Art.metal(confirm,Rect2(0,0,575,90),Color("79211c"))
	if not room:
		level = clampi(level,0,mini(profile.cleared,Campaign.LEVELS.size()))
		full_pool = bans if not bans.is_empty() else Room.Pool.draw(randi())
		_build_rules()
		_stage()
		peer_label.text = "收藏 %d / 20    ·    抽卡点数 %d" % [profile.owned.size(),profile.points]
		reward = UI.label(roster,Rect2(48,715,584,40),"",20,UI.TEAL,true)
		refresh()
		if training:
			_teach(0)
		return
	duel = UI.panel(self,Rect2(410,250,1100,580),UI.PAPER,UI.LINE,28)
	UI.label(duel,Rect2(0,36,1100,80),"猜拳定先手",42,UI.INK,true)
	round_label = UI.label(duel,Rect2(0,123,1100,56),"",23,UI.TEAL,true)
	for i in 3:
		var card := UI.button(duel,Rect2(72+i*326,207,304,145),"",room.choose_hand.bind(i),false,34)
		card.accessibility_name = Room.HANDS[i]
		UI.picture(card,Rect2(44,35,75,75),Glyph.glyph(SYMBOLS[i]))
		UI.label(card,Rect2(127,22,138,101),Room.HANDS[i],32,UI.INK,true)
		moves.append(card)
	result = UI.label(duel,Rect2(30,376,1040,56),"",24,UI.INK,true)
	UI.button(duel,Rect2(73,470,260,66),"离开房间",leave.emit,false,21)
	for i in 2:
		var panel := UI.panel(duel,Rect2(72+i*530,199,426,161),Color("1d191b"),UI.LINE)
		var player := room.side if i==0 else 1-room.side
		UI.label(panel,Rect2(10,8,406,51),room.nicknames[player]+("  ·  我" if i==0 else ""),25,UI.INK,true)
		hand_icons.append(UI.picture(panel,Rect2(104,65,72,72),null))
		revealed.append(UI.label(panel,Rect2(183,56,150,89),"",42,UI.TEAL,true))
	UI.label(duel,Rect2(498,220,104,111),"VS",32,UI.TEAL,true).name = "Versus"
	acknowledge = UI.button(duel,Rect2(625,462,401,84),"确认",room.confirm_result,true,24)
	Art.metal(acknowledge,Rect2(0,0,401,84),Color("79211c"))
	room.setup_changed.connect(refresh)
	refresh()

func _lock() -> void:
	if room:
		room.lock_party(party,strategy)
	elif party.size()==rules.capacity and (not rules.enabled(4) or rules.allows_plan(strategy)) and profile.unlocked(level) and not lesson:
		for id in party:
			if id not in profile.owned:
				return
		start.emit()

func _build_rules() -> void:
	rules_box = UI.panel(roster,Rect2(655,91,380,628),UI.WHITE,UI.LINE,12)
	stage_note = UI.label(rules_box,Rect2(12,16,356,48),"",21,UI.TEAL,true)
	stage_icon = UI.picture(rules_box,Rect2(126,74,128,128),null)
	stage_name = UI.label(rules_box,Rect2(10,212,360,60),"",31,UI.TEAL,true)
	stage_body = UI.label(rules_box,Rect2(27,282,326,173),"",22,UI.INK)
	stage_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.label(rules_box,Rect2(27,460,320,40),"实战提示",19,UI.TEAL)
	stage_tip = UI.label(rules_box,Rect2(27,500,326,112),"",20,UI.INK)
	stage_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recap = UI.panel(roster,Rect2(1074,148,575,340),UI.WHITE,UI.LINE,12)
	recap_text = UI.label(recap,Rect2(28,18,519,305),"",22,UI.INK)
	recap_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _stage() -> void:
	rules = Rules.new(level+1,twist_roll,profile.streak)
	if level==0 and (training or profile.cleared==0):
		var target: String = Catalog.ALL[rules.enemies[0]].element
		for id in profile.owned:
			if Catalog.matchup(Catalog.ALL[id].element,target)>1.0:
				party.assign([id])
				break
	if party.size()>rules.capacity:
		party.resize(rules.capacity)
	elif party.size()<rules.capacity:
		for id in profile.saved_party + profile.owned:
			if party.size()<rules.capacity and Catalog.fits(party,party.size(),id):
				party.append(id)
	bans = rules.pool(full_pool)
	pool_view.visible = false
	if rules.enabled(2):
		available = true
		_update_list()
		list_button.show()
		if list_button.get_parent()!=roster:
			list_button.reparent(roster,false)
		list_button.position = Vector2(660,742)
		list_button.text = "查看本局可用内容"
	else:
		list_button.hide()
	rules_box.show()
	stage_name.text = rules.title()
	stage_note.text = "%d × %d    ·    核心 %d" % [rules.size,rules.size,rules.hp]
	stage_body.add_theme_font_size_override("font_size",18 if level==5 else 21)
	stage_body.text = rules.text()
	var info := PackedStringArray()
	for id in rules.enemies:
		info.append("深渊魔王" if level==4 and id==rules.enemies[0] else Catalog.ALL[id].title)
	if rules.enemy_plan:
		info.append(Plans[rules.enemy_plan][0])
	var enemy := UI.label(roster,Rect2(1050,742,610,62),"敌方  ·  "+" / ".join(info),20,UI.TEAL,true)
	if level==5:
		var names := PackedStringArray()
		for altar in rules.altars.values():
			names.append(Room.Pool.Buffs.ALL[altar.effect].title)
		UI.label(roster,Rect2(1050,797,610,47),"祭坛   "+"   /   ".join(names),18,UI.MUTED,true)
	stage_tip.text = Rules.LESSONS[level][2]
	stage_icon.texture = Icons.icon(["flag","blades","mail","heart","herb","charm","shield","boots","lens","blades"][level],UI.TEAL)
	recap.visible = not rules.enabled(4)
	plan_heading.text = "本局玩法" if recap.visible else "被动策略   ·   八选一"
	recap_text.text = "击破敌方核心，或击败全部敌方怪兽。\n\n本关每方出战 %d 只怪兽，核心生命 %d。" % [rules.capacity,rules.hp]
	for key in plans:
		plans[key].visible = rules.allows_plan(key)
		var n: int = Plans.keys().find(key)
		plans[key].position = Vector2(1074+n%4*147,148+floori(n/4.)*171)
	strategy = plan_choice if rules.allows_plan(plan_choice) else ""
	for id in cards:
		var card: Button = cards[id]
		card.tooltip_text = card.tooltip_text.get_slice("\n",0)+"\n"+card.tooltip_text.get_slice("\n",1)
		if rules.enabled(4):
			card.tooltip_text += "\n"+Room.Tactics.skill_text(Catalog.ALL[id].id)
		if id not in profile.owned:
			card.tooltip_text += "\n通过主菜单的怪兽召唤解锁"

func _switch_list() -> void:
	if not room:
		pool_view.visible = not pool_view.visible
		rules_box.visible = not pool_view.visible
		list_button.text = "返回本关规则" if pool_view.visible else "查看本局可用内容"
		return
	available = not available
	_update_list()

func _update_list() -> void:
	list_button.text = "本局可用  ⇄" if available else "本局禁用  ⇄"
	list_button.tooltip_text = "切换至禁用池" if available else "切换至可用池"
	var tables := {"场地":Room.Pool.Land.ALL,"Buff":Room.Pool.Buffs.ALL,"道具":Room.Pool.Items.ALL}
	for category in lists:
		var grid: Control = lists[category]
		for child in grid.get_children():
			grid.remove_child(child)
			child.queue_free()
		if not room and category=="Buff":
			var n := 0
			for altar in rules.altars.values():
				var icon := Icons.icon(altar.effect,UI.TEAL)
				UI.picture(grid,Rect2(20+117*n,0,68,68),icon)
				UI.label(grid,Rect2(117*n,68,108,34),Room.Pool.Buffs.ALL[altar.effect].title,19,UI.INK,true)
				n += 1
			continue
		var data: Variant = tables[category]
		var ids: Array = data.keys()
		for id in ids:
			if not room and category=="场地" and id not in rules.fields:
				continue
			if not room and category=="道具" and not rules.offers.values().any(func(group): return id in group):
				continue
			if room and category!="场地":
				continue
			if (id in bans[category])==available:
				continue
			var entry: Dictionary = data[id]
			var image := Icons.icon(id,entry.get("tint",Color("b291ed")))
			var i := grid.get_child_count()
			var box := UI.panel(grid,Rect2(i%7*53, floori(i/7.)*53,49,49),Color("191619"),Color("786548") if available else Color("794239"),3,0)
			UI.picture(box,Rect2(3,3,43,43),image)
			box.mouse_filter = Control.MOUSE_FILTER_STOP
			box.tooltip_text = entry.title+" · "+("可用" if available else "禁用")

func _restore_plan() -> void:
	if not rules.enabled(4):
		plan_emblem.texture = Icons.icon("flag",UI.TEAL)
		plan_title.text = "下一关   ·   "+Rules.LESSONS[level+1][0]
		plan_detail.text = Rules.LESSONS[level+1][1]
		return
	_preview(strategy)

func _preview(key: String) -> void:
	if key.is_empty():
		plan_emblem.texture = Icons.icon("flag",UI.TEAL)
		plan_title.text = "选择策略"
		plan_detail.text = "悬停查看效果"
		return
	var spec: Array = Plans[key]
	plan_emblem.texture = Icons.icon(EMBLEMS[key],UI.TEAL)
	plan_title.text = spec[0]+("   ✓" if strategy==key else "")
	plan_detail.text = Room.Tactics.describe(key,Room.Tactics.linked(key,party))

func _toggle(id: int) -> void:
	if id not in profile.owned or id not in cards or (room and room.plans[room.side]!=""):
		return
	if id in party:
		party.erase(id)
	elif party.size()<rules.capacity and Catalog.fits(party,party.size(),id):
		party.append(id)
	refresh()

func _plan(key: String) -> void:
	if rules.allows_plan(key) and (not room or room.plans[room.side]==""):
		plan_choice = key
		strategy = key
	refresh()

func _mark(button: Button, chosen: bool, locked: bool) -> void:
	button.disabled = locked
	var style := UI.style(Color("633127") if chosen else UI.WHITE,UI.TEAL if chosen else UI.LINE,16,3 if chosen else 1)
	for state in ["normal","disabled"]:
		button.add_theme_stylebox_override(state,style)
	button.add_theme_stylebox_override("focus",UI.style(Color.TRANSPARENT,UI.TEAL,4))
	button.modulate.a = 0.53 if locked and not chosen else 1.0

func refresh() -> void:
	roster.visible = not room or room.phase=="draft"
	if room:
		duel.visible = not roster.visible
	if room and duel.visible:
		var show_hands := room.phase in ["reveal","resolved"]
		for move in moves:
			move.visible = not show_hands
		acknowledge.visible = show_hands
		duel.get_node("Versus").visible = show_hands
		for i in 2:
			revealed[i].get_parent().visible = show_hands
		if show_hands:
			for i in 2:
				var player := room.side if i==0 else 1-room.side
				revealed[i].text = Room.HANDS[room.guesses[player]]
				hand_icons[i].texture = Glyph.glyph(SYMBOLS[room.guesses[player]])
			round_label.text = "第 %d 次出拳   ·   双方已揭晓" % room.guess_round
			result.text = "平局   ·   双方确认后重新出拳" if room.first_team<0 else "%s 获胜   ·   %s先手" % [room.nicknames[room.first_team],"我方" if room.first_team==room.side else "对方"]
			acknowledge.disabled = room.confirmed[room.side]
			acknowledge.text = "已确认，等待对方" if acknowledge.disabled else ("确认重猜" if room.first_team<0 else "确认开战")
			if room.confirmed[1-room.side]:
				result.text += "    ·    对方已确认"
			return
		var mine: int = room.guesses[room.side]
		round_label.text = "第 %d 次出拳    ·    " % room.guess_round+("上次同出%s，平局重猜" % room.last_draw if room.last_draw else "胜者先行动，平局重猜")
		for i in 3:
			_mark(moves[i],mine==i,mine>=0)
		result.text = "已选%s，等待对方揭晓" % Room.HANDS[mine] if mine>=0 else "双方锁定后同时揭晓"
		return
	var locked: bool = room!=null and room.plans[room.side]!=""
	for id in cards:
		var unavailable: bool = id not in party and (party.size()==rules.capacity or not Catalog.fits(party,party.size(),id))
		_mark(cards[id],id in party,locked or unavailable or id not in profile.owned)
		marks[id].get_parent().visible = id in party
		marks[id].text = str(party.find(id)+1)
	for key in plans:
		_mark(plans[key],key==strategy,locked)
		var linked := Room.Tactics.linked(key,party)
		plans[key].tooltip_text = Room.Tactics.describe(key,linked)
	if room:
		peer_label.text = room.nicknames[1-room.side]+(" 已就绪" if room.plans[1-room.side]!="" else " 正在选择…")
	var counts := {"王牌":0,"精英":0,"小怪":0}
	for i in selection.size():
		selection[i].visible = i<rules.capacity
		selection[i].texture = Catalog.portrait(Catalog.ALL[party[i]]) if i<party.size() else null
		if i<party.size():
			counts[Catalog.ALL[party[i]].tier] += 1
	tier_limit.text = "阵容   %d / %d       王牌   %d / 1       精英   %d / 2" % [party.size(),rules.capacity,counts["王牌"],counts["精英"]]
	summary.text = Plans[strategy][0] if strategy else ("未选策略" if rules.enabled(4) else "第 %d 关   ·   %s" % [level+1,rules.title()])
	_restore_plan()
	confirm.disabled = locked or party.size()!=rules.capacity or (rules.enabled(4) and strategy=="")
	confirm.modulate = Color("928987") if confirm.disabled else Color.WHITE
	confirm.text = "已锁定，等待好友…" if locked else "锁定阵容"
	if not room:
		confirm.text = "开始对战"
		if level==0 and not party.is_empty():
			var source: String = Catalog.ALL[party[0]].element
			var target: String = Catalog.ALL[rules.enemies[0]].element
			var ratio := Catalog.matchup(source,target)
			var relation := "克制" if ratio>1.0 else ("被克制" if ratio<1.0 else "无克制")
			summary.text = "%s对%s · %s · 伤害 ×%s" % [source,target,relation,ratio]
		reward.text = "连胜 %d    ·    最高 %d" % [profile.streak,profile.best] if level==5 else ("首通奖励已领取" if level<profile.cleared else "首通 +%d 抽卡点" % Campaign.prize(level))

func _teach(step: int) -> void:
	if lesson:
		lesson.hide()
		lesson.queue_free()
		lesson = null
	if step>=3:
		if rules.enabled(4):
			_plan("wall")
		confirm.grab_focus()
		return
	lesson = Control.new()
	UI.place(roster,lesson,Rect2(0,0,1704,984))
	var areas := [Rect2(40,86,602,625),Rect2(645,83,400,647),Rect2(39,715,606,119)]
	var titles := ["选择出战怪兽","本关规则","赢得首战"]
	var lines := ["首关已选荆棘兔。木克岩，打晶石龟造成双倍伤害。点击已选怪兽可换人。","用普通骰铺路，移动到晶石龟旁边。悬停准星查看克制和伤害，再点击攻击。本关没有反击。","从第 1 关开始。摧毁对方核心或在 40 轮结束时领先。首次通关解锁下一关，100 点可召唤一次。"]
	var focus := UI.panel(lesson,areas[step],Color.TRANSPARENT,UI.TEAL,8,3)
	focus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := UI.panel(lesson,Rect2(8 if step==1 else 987,253,633,326),UI.PAPER,UI.TEAL,12,3)
	UI.label(box,Rect2(34,22,560,54),"新手引导   %d / 3     %s" % [step+1,titles[step]],29,UI.TEAL)
	var body := UI.label(box,Rect2(34,80,565,135),"",23,UI.INK)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.text = lines[step]
	UI.button(box,Rect2(34,234,197,62),"跳过引导",_skip,false,20)
	UI.button(box,Rect2(267,234,330,62),"下一步" if step<2 else "准备出战",_teach.bind(step+1),true,21).grab_focus()

func _skip() -> void:
	training = false
	profile.trained = true
	profile.save()
	lesson.hide()
	lesson.queue_free()
	lesson = null
