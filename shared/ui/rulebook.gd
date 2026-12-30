extends ColorRect

const UI = preload("res://shared/ui/gothic.gd")
const Monsters = preload("res://content/monsters/catalog.gd")
const PAGES = [
	["开局与目标","击破对手的核心",0,
		["胜利条件","单机玩家先手，联机猜拳定先手，平局重猜。击破上方核心，或击败对手全部怪兽即可获胜。第 40 轮结束时核心生命高者胜，相同则平局。"],
		["五关冒险","首关一只，第二至五关两只，无限挑战三只。第二关开放装备三选一，第三关加入地形和祭坛，第四关开启策略和技能。击败第五关后解锁无限挑战。其余页面为完整规则，随机拾取物仅在好友对战出现。"],
		["后手保护","每只后手怪兽登场获得 3 点盾，下个己方回合开始时清除。后手核心首次受击减伤 6 点，至少受 1 点伤害。"]],
	["投掷与展开","把骰子铺成道路",1,
		["自动投掷","每回合自动投出双骰，停稳收入骰槽。有装备时先选装备。以回合开始时的友军为中心，空场以核心为准，横纵距离之和 3 格内选青格。新召唤不扩圈。"],
		["手动部署","点击骰槽或 Tab 换骰。移到青格，滚轮或 R 旋转，F 镜像，左键或空格展开，右键取消预览。"],
		["优先连通道路","让新地块与旧路上下左右相接。展开可重叠或越界，普通地形可以覆盖或融合，越界部分舍弃。部署期仅用己方半场。首关第 2 轮开放全图，其余第 4 轮开放。"]],
	["召唤与移动","让怪兽走到前线",3,
		["召唤时机","首轮必出。召唤后每轮概率依次为 20%、40%、60%、80%、100%，出怪后重置。空场下轮必出，出战名额用尽后停抽。登场当轮可行动。"],
		["计算移动点","普通骰点数直接相加，全队共享。例如 2 + 3 提供 5 点移动力。怪兽骰不计入，加成另算。"],
		["点击蓝格移动","蓝格试走，右键撤回。再点落点或按空格确认。通常每格 1 点，每只每轮通常最多走 4 格。双方道路都能走，不能穿过棋子或核心。部署期后可跨线移动。"]],
	["攻击与克制","先看射程，再看反击",4,
		["红色准星","选中怪兽后，红虚线表示射程。悬停准星查看伤害、反击和克制倍率，点击攻击。距离按横纵格数相加。前三轮也能跨线远攻。属性值红升蓝降，白色为基础值。"],
		["反击条件","防守怪兽存活且攻击者在它的射程内，就会反击一次。反击不消耗主动攻击次数。核心不会反击。通常攻击一次就结束行动，连击可追加攻击。"],
		["火 → 木 → 岩 → 雷 → 水 → 火","箭头指向被克制的属性。顺向伤害 ×2，逆向 ×0.5，其余 ×1。例如火打木翻倍，火打水减半。"]],
	["道具与增益","系统选择与事件道具",6,
		["普通骰的秘密","联机仅禁用部分地形。普通骰 35% 只铺路、25% 出增益、40% 出地形。第 2、5、8、11 轮从三件装备中选一件。"],
		["金色装备格","停在带感叹号的地形上可触发一次事件。4 颗骰子总点数低于攻、防、射程、移动上限之和即获装备。满槽优先保留组合组件，替换最早的其他装备。"],
		["紫色 Buff 格","路过即生效，最多两个。同名刷新，满槽时从互动选择替换。魔力涌动和再行动不占槽。点击怪兽固定面板，悬停图标查看效果。"]],
	["战场地形","让对手走进不利地形",8,
		["元素地形 · 4–6 格","火山助火攻、草地养木、潮汐泉助水移动、雷晶区加雷射程、岩石区加岩防御。逆属性受罚。重叠会融合，例如水加火生成迷雾。"],
		["战术地形 · 3–5 格","高地利远攻，森林减远伤，迷雾防锁定，要塞强化反击。沼泽每格 2 点，冰面滑行 1 格，荆棘首次进入扣 2 血。飞行受迷雾和雷晶区影响，免疫其余普通地形。"],
		["特殊地形 · 1–2 格","魔力祭坛加移动，治愈圣泉回血，遗迹减冷却，龙魂祭坛驻守两轮可额外施法。站在传送门上可从互动免费传送。飞行也能受益。"]],
	["操作速查","常用按键",9,
		["D  ·  根据阶段执行","试走时确认移动，行动时结束回合。部署时使用左键或空格确认。"],
		["移动视野与查看","贴边或方向键移图，Home 定位己方核心。点击右上小地图或拖动视野框，V 显示或隐藏。对手回合也能查看，点击固定详情，右键收起。"],
		["F1  ·  游戏说明","在主菜单或己方操作时打开说明。Esc 关闭说明。对战按 Esc 暂停、调整设置或离开。M 切换声音。"]],
	["策略与技能","搭配阵容，掌握出手时机",1,
		["开局八选一","策略全程自动生效。出战时满足阵容条件，额外效果整局有效。例：群星指引搭配两只小怪，普通骰移动点保底由 3 升至 5。"],
		["普攻与技能","每轮可普攻和施法各一次，顺序自由。三个技能各自冷却，施法后还能普攻。对怪兽的直接技能伤害按 70% 结算，范围攻击不触发反击。"],
		["回城与驻防","选中怪兽后点回城，选择己方核心周围八格之一，结束该怪兽行动。回城独立冷却 3 轮。八格内有守军时核心免伤，赤焰龙的焚城可以直击核心。"]],
	["双骰规则","每回合投两颗骰子",9,
		["召唤轮","一颗怪兽骰和一颗普通骰。怪兽骰负责召唤，普通骰提供移动点。"],
		["普通轮","两颗普通骰。两颗点数之和是全队基础移动点。"],
		["出战上限","首关一只，无限挑战三只，其他模式两只。阵容不重复，最多一只王牌和两只精英。退场后不再抽到。"]]
]
var pages: Array = PAGES

func for_stage(rules) -> void:
	index = 0
	pages = [["本关规则",rules.title(),0,
		["本关重点",rules.text()],["实战提示",rules.LESSONS[rules.level-1][2]],
		["获胜条件","击破敌方核心或消灭全部敌方怪兽。第 40 轮结束时比较核心生命。核心周围八格有守军时，先清除守军。"]],
		["投骰行动","从投掷到攻击",1,
		["自动投掷","双骰停稳收入下方骰槽，点槽或 Tab 换骰。中心限回合开始时友军 3 格内，空场以核心为准。部署期只用己方半场。"],
		["铺路","移到青格，滚轮或 R 旋转，F 镜像，左键或空格展开。右键取消预览。普通骰点数提供共享移动力。"],
		["行动","选中怪兽，点击蓝格试走，右键可以撤回。确认移动后点击红色准星发起攻击。"]]]
	if rules.enabled(2):
		pages.append(["装备反击","选择装备与目标",2,
			["三选一","第 2、5、8、11 轮双方独立选取。每只最多两件，持续到退场，可预留或跳过。"],
			["克制","火克木，木克岩，岩克雷，雷克水，水克火。悬停准星查看实际伤害。"],
			["反击","目标存活且射程足够时会反击一次。"]])
	if rules.enabled(3):
		pages.append(["地形祭坛","中线资源",3,
			["争夺","第 4 轮开放。先铺路，再确认移动停在祭坛上。双方每轮各可领取一次，轮末进入 3 轮冷却。"],
			["增益","战争增加 2 攻击，疾风增加 2 个人移动点及上限，均持续两个己方回合，相互覆盖。生命立即回复 5。"],
			["地形","普通骰有 25% 概率生成属性地形。"+("另有 15% 概率生成战术地形，部分地形可融合。" if rules.enabled(4) else "本关不能融合。")]])
		pages.append(["地形事件","试炼与组合",6,
			["前往事件格","展开地形时有 35% 机会在符合条件的格子生成一个事件。地点由最终地形决定，确认移动并停在感叹号上才触发一次。"],
			["严格小于","4 颗普通骰点数之和小于当前攻击、防御、射程、移动上限的总和时获得道具。满槽保留搭配组件，优先替换最早的其他装备。"],
			["装备搭配","14 件系统装备与 10 件事件装备可组合。赤焰酒配攻击或穿甲可引爆，鹰眼镜配射程强化远射，结晶壳配防御或远防强化反击。"]])
	if rules.enabled(4):
		pages.append(["技能策略","战术选择",4,
			["策略","所选策略自动生效。阵容满足要求时，还能获得额外加成。点击底栏的被动策略查看详情。"],["技能","三项技能独立冷却。每轮可普攻、施法各一次，先后顺序自由。"],["回城","选择回城返回己方核心附近，保护核心。"]])

var tabs: Array[Button] = []
var page := Control.new()
var index := 0
var previous: Control
var paused_before := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	paused_before = get_tree().paused
	get_tree().paused = true
	previous = get_viewport().gui_get_focus_owner()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("0d0909cf")
	var book := UI.panel(self,Rect2(230,96,1460,888),UI.PAPER,UI.LINE,28)
	UI.label(book,Rect2(55,32,400,70),"游戏说明",42)
	UI.button(book,Rect2(1190,42,212,56),"关闭   Esc",dismiss,false,21)
	for i in pages.size():
		tabs.append(UI.button(book,Rect2(50,136+i*72,285,60),"%02d    %s" % [i+1,pages[i][0]],select.bind(i),false,23))
	UI.place(book,page,Rect2(375,121,1035,660))
	UI.button(book,Rect2(1000,790,180,58),"上一页",turn.bind(-1),false,21)
	UI.button(book,Rect2(1200,790,200,58),"下一页",turn.bind(1),true,21)
	UI.label(book,Rect2(52,790,850,58),"←  →   翻页      ·      F1 / Esc   关闭说明",20,UI.MUTED)
	select(index)

func select(which: int) -> void:
	GameAudio.accent("page",-3.0)
	index = which
	for child in page.get_children():
		page.remove_child(child)
		child.queue_free()
	for i in tabs.size():
		tabs[i].add_theme_stylebox_override("normal",UI.style(Color("62332b") if i == index else UI.WHITE,UI.TEAL if i == index else UI.LINE,16))
	tabs[index].grab_focus()
	var data: Array = pages[index]
	UI.label(page,Rect2(24,14,850,72),data[1],36,UI.TEAL)
	UI.picture(page,Rect2(886,0,116,110),Monsters.portrait(Monsters.ALL[data[2]]))
	for i in 3:
		var row := UI.panel(page,Rect2(0,114+i*179,1026,166),UI.WHITE,Color("806854"),18,0)
		UI.label(row,Rect2(28,10,974,45),data[i+3][0],24,UI.TEAL)
		# Set wrapping before text so the initial unwrapped width cannot expand the label.
		var body := UI.label(row,Rect2(28,53,970,102),"",22,UI.INK)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.text = data[i+3][1]

func turn(delta: int) -> void:
	select(posmod(index+delta,pages.size()))

func dismiss() -> void:
	get_tree().paused = paused_before
	if is_instance_valid(previous):
		previous.grab_focus()
	queue_free()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE, KEY_F1: dismiss()
			KEY_LEFT: turn(-1)
			KEY_RIGHT: turn(1)
			_: return
		get_viewport().set_input_as_handled()
