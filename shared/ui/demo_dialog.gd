extends ColorRect

signal chosen(action: String)
const UI = preload("res://shared/ui/gothic.gd")
const Glyph = preload("res://shared/ui/menu_icons.gd")
const Firewall = preload("res://features/lan/firewall.gd")
const Catalog = preload("res://content/monsters/catalog.gd")
const Campaign = preload("res://features/battle/campaign.gd")
const LEVELS = Campaign.LEVELS
var payout := ""
var online := false
var nicknames := ["我方","对手"]
var local_side := 0
var mode := "pause"
var panel: Panel
var origin := ""
const Tactics = preload("res://features/battle/tactics.gd")
var strategy := "assault"
var level := 1
var state
var party: Array[int] = []
var prior: Control
var active := false

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	color = Color("080608d9")
	prior = get_viewport().gui_get_focus_owner()
	get_tree().paused = true
	active = true
	origin = mode
	render(mode)

func _exit_tree() -> void:
	if active:
		get_tree().paused = false

func finish(action: String) -> void:
	if not active:
		return
	active = false
	get_tree().paused = false
	hide()
	queue_free()
	if is_instance_valid(prior):
		prior.grab_focus()
	chosen.emit(action)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()

func back() -> void:
	if mode != origin:
		render(origin)
	elif mode != "result":
		finish("resume")

func render(next: String) -> void:
	mode = next
	if panel:
		panel.hide()
		panel.queue_free()
	panel = UI.panel(self,Rect2(480,148,960,784),UI.PAPER,Color("dfba73"),30)
	var titles := {"strategy":"选择本局策略","pause":"对局暂停","settings":"游戏设置","restart":"重新开始？","leave":"离开本局？","prepare":"出战准备","result":"对局结算"}
	UI.label(panel,Rect2(40,34,880,76),"本机暂停 · 好友仍可行动" if online and mode=="pause" else titles[mode],40,UI.INK,true)
	UI.panel(panel,Rect2(76,124,808,2),UI.LINE,UI.LINE,0,0)
	match mode:
		"pause":
			UI.label(panel,Rect2(50,147,860,48),"第 %d / 40 轮    ·    %s对手" % [state.round_no,("联机" if online else ("无限挑战" if level==5 else LEVELS[level]))],24,UI.TEAL,true)
			for i in 4:
				if online and i==2:
					continue
				var action := ["resume","settings","restart","leave"][i] as String
				var caption: String = ["继续","设置","重开","离开"][i]
				var target := Rect2(115+378*(i%2),230+242*floori(i/2.),352,212)
				if online and i==3:
					target.position.x = 304
				var b := UI.button(panel,target,"",finish.bind(action) if i==0 else render.bind(action),i==0)
				b.accessibility_name = caption
				UI.picture(b,Rect2(128,29,96,96),Glyph.glyph(action if i!=3 else "exit"))
				UI.label(b,Rect2(0,136,352,50),caption,29,UI.INK,true)
				if i == 0:
					b.grab_focus()
		"restart","leave":
			UI.label(panel,Rect2(40,260,880,88),"中途离开将断开连接并结束本局。正常结算后可返回房间。" if online else "当前对局进度将丢失，已保存的阵容不受影响。",27,UI.INK,true)
			UI.button(panel,Rect2(138,490,320,80),"取消",back,true).grab_focus()
			UI.button(panel,Rect2(502,490,320,80),"确认重新开始" if mode == "restart" else "确认离开",finish.bind(mode))
		"settings":
			settings()
		"prepare":
			setup_party()
		"strategy":
			setup_strategy()
		"result":
			results()

func settings() -> void:
	var options: Array = []
	var labels := ["音乐音量","音效音量","显示模式","窗口分辨率","对手演出速度"]
	for i in labels.size():
		var y := 168+i*94
		UI.label(panel,Rect2(92,y,252,62),labels[i],24)
		if i < 2:
			var slider := HSlider.new()
			var rail := UI.style(UI.LINE,UI.LINE,5)
			rail.set_content_margin_all(5)
			slider.add_theme_stylebox_override("slider",rail)
			for key in ["grabber_area","grabber_area_highlight"]:
				slider.add_theme_stylebox_override(key,UI.style(UI.TEAL,UI.TEAL,5))
			slider.value = GameAudio.music_level if i == 0 else GameAudio.effects_level
			UI.place(panel,slider,Rect2(364,y+9,370,44))
			var value := UI.label(panel,Rect2(754,y,110,62),"%d%%" % slider.value,23,UI.TEAL,true)
			slider.value_changed.connect(func(v: float): value.text = "%d%%" % v)
			options.append(slider)
		else:
			var pick := OptionButton.new()
			for key in ["normal","hover","pressed","disabled"]:
				var face := UI.style(UI.WHITE if key == "normal" else Color("483332"),UI.LINE,12)
				face.content_margin_left = 18
				pick.add_theme_stylebox_override(key,face)
			for key in ["font_color","font_pressed_color","font_hover_color","font_focus_color","font_hover_pressed_color","font_disabled_color"]:
				pick.add_theme_color_override(key,UI.INK)
			pick.add_theme_constant_override("modulate_arrow",1)
			pick.add_theme_font_size_override("font_size",22)
			for item in [["窗口","全屏"],["1280 × 720","1600 × 900","1920 × 1080"],["1 倍","2 倍","3 倍"]][i-2]:
				pick.add_item(item)
			pick.selected = [int(GameAudio.fullscreen),GameAudio.resolution,GameAudio.ai_speed-1][i-2]
			UI.place(panel,pick,Rect2(364,y,480,60))
			options.append(pick)
	options[3].disabled = options[2].selected == 1
	options[2].item_selected.connect(func(i: int): options[3].disabled = i == 1)
	UI.button(panel,Rect2(92,658,190,76),"取消",back).grab_focus()
	if Firewall.available():
		UI.button(panel,Rect2(302,658,252,76),"防火墙设置",func(): add_child(Firewall.new()),false,22)
	UI.button(panel,Rect2(574,658,272,76),"应用并保存",apply.bind(options),true)

func apply(options: Array) -> void:
	GameAudio.music_level = int(options[0].value)
	GameAudio.effects_level = int(options[1].value)
	GameAudio.fullscreen = options[2].selected == 1
	GameAudio.resolution = options[3].selected
	GameAudio.ai_speed = options[4].selected+1
	GameAudio.apply_display()
	GameAudio.save_preferences()
	back()

func setup_party() -> void:
	for i in party.size():
		var entry: Dictionary = Catalog.ALL[party[i]]
		var tile := UI.panel(panel,Rect2(268+i*216,158,204,258),UI.TINT[entry.element])
		UI.picture(tile,Rect2(16,10,172,166),Catalog.portrait(entry))
		UI.label(tile,Rect2(0,173,204,40),entry.title,22,UI.INK,true)
		UI.label(tile,Rect2(0,212,204,32),entry.tier+"  ·  "+entry.element+"属性",18,UI.MUTED,true)
	var profile := Campaign.new()
	for i in LEVELS.size():
		var choice := UI.button(panel,Rect2(66+83*i,464,75,64),str(i+1),choose_level.bind(i),i == level)
		choice.disabled = not profile.unlocked(i)
		if i == level:
			choice.grab_focus()
	UI.label(panel,Rect2(36,546,888,58),"胜利 +%d 点" % Campaign.prize(level),21,UI.MUTED,true)
	UI.button(panel,Rect2(302,652,238,76),"调整阵容",finish.bind("lab"))
	UI.button(panel,Rect2(560,652,330,76),"下一步 · 选择策略",render.bind("strategy"),true)

func choose_level(i: int) -> void:
	level = i
	render(mode)

func results() -> void:
	var outcome := "平局" if state.winner==2 else ("胜利" if state.winner==local_side else "战败")
	UI.label(panel,Rect2(20,142,920,82),outcome,54,UI.TEAL if state.winner == local_side else UI.INK,true)
	UI.label(panel,Rect2(20,233,920,50),"第 %d 轮  ·  %s  ·  %s" % [state.round_no,("联机" if online else ("无限挑战" if level==5 else LEVELS[level])),state.finish_reason],22,UI.MUTED,true)
	var rows := [[nicknames[local_side],"战绩",nicknames[1-local_side]],[state.health[local_side],"核心生命",state.health[1-local_side]],[state.damage[local_side],"造成伤害",state.damage[1-local_side]],[state.kills[local_side],"击败怪兽",state.kills[1-local_side]],[state.walked[local_side],"移动格数",state.walked[1-local_side]]]
	for i in rows.size():
		for j in 3:
			UI.label(panel,Rect2(86+266*j,306+i*60,254,58),str(rows[i][j]),24,[UI.TEAL,UI.MUTED,Color("ef8e77")][j],true)
	UI.label(panel,Rect2(32,605,896,46),payout,21,UI.TEAL,true)
	if online:
		UI.button(panel,Rect2(305,660,350,74),"返回房间",finish.bind("leave"),true).grab_focus()
		return
	UI.button(panel,Rect2(104,660,350,74),"返回主菜单",finish.bind("leave"))
	UI.button(panel,Rect2(502,660,350,74),"再来一局",finish.bind("restart"),true).grab_focus()

func setup_strategy() -> void:
	for i in Tactics.PLANS.size():
		var key: String = Tactics.PLANS.keys()[i]
		var plan: Array = Tactics.PLANS[key]
		var chosen := key == strategy
		var button := UI.button(panel,Rect2(48+i%2*442,146+floori(i/2.0)*123,422,112),"",pick_plan.bind(key),chosen)
		UI.label(button,Rect2(20,6,383,35),plan[0]+"     ·     被动",22,UI.WHITE if chosen else UI.TEAL)
		UI.label(button,Rect2(20,42,386,28),"常驻   "+plan[1],17,UI.WHITE if chosen else UI.MUTED)
		UI.label(button,Rect2(20,72,386,28),plan[2]+" · "+plan[3],17,UI.WHITE if chosen else UI.INK)
		if chosen:
			button.grab_focus()
	UI.button(panel,Rect2(52,661,255,72),"返回房间" if online else "返回阵容",back)
	UI.button(panel,Rect2(332,661,570,72),Tactics.PLANS[strategy][0]+("   ·   确定策略" if online else "   ·   开始对战"),finish.bind("start"),true)

func pick_plan(key: String) -> void:
	strategy = key
	render("strategy")
