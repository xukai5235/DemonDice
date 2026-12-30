extends Panel

signal picked(option: Dictionary)
signal cancelled
signal focus(cells: Array[Vector2i])

const UI = preload("res://shared/ui/gothic.gd")
const Frame = preload("res://features/board/table_frame.gd")
const Rules = preload("res://features/battle/duel_state.gd")
const Tactics = Rules.Tactics
var state: Rules
var rows: VBoxContainer
var scroll: ScrollContainer
var heading: Label
var help: Label
var page := ""
var caster: Rules.Result

func _ready() -> void:
	add_theme_stylebox_override("panel",UI.style(Frame.SHADOW,Frame.BRASS,20))
	heading = UI.label(self,Rect2(12,22,366,53),"",28,Frame.GOLD,true)
	help = UI.label(self,Rect2(26,74,338,125),"",19,UI.INK)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll = ScrollContainer.new()
	UI.place(self,scroll,Rect2(18,211,356,619))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",11)
	scroll.add_child(rows)
	UI.button(self,Rect2(48,850,294,58),"返回   ·   右键",back,false,20)
	hide()

func back() -> void:
	if page=="skill_targets":
		skill(caster)
	elif page == "targets":
		commands()
	else:
		cancelled.emit()

func _start(title: String, tip: String, category := "") -> void:
	show()
	page = category
	heading.text = title
	help.text = tip
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0

func _row(label: String, action: Callable, enabled := true) -> Button:
	var button := UI.button(rows,Rect2(),"",action,false,19)
	button.custom_minimum_size.y = 66
	button.add_theme_stylebox_override("normal",UI.style(Frame.SEA,Frame.BRASS,12))
	button.add_theme_stylebox_override("hover",UI.style(Color("753827"),Frame.JADE,12))
	button.add_theme_stylebox_override("disabled",UI.style(Frame.SHADOW,Frame.SEA,12))
	button.add_theme_color_override("font_color",UI.INK)
	button.add_theme_color_override("font_disabled_color",Color("95aebb"))
	button.disabled = not enabled
	button.text = label
	return button

func commands() -> void:
	_start("地格互动","选择当前可用的互动。")
	for code in Tactics.COMMANDS:
		if not state.orders(code).is_empty():
			var info: Array = Tactics.COMMANDS[code]
			var button := _row(info[0],orders.bind(code))
			button.tooltip_text = info[2]

func orders(code: String) -> void:
	if code in Tactics.PLANS:
		_start(Tactics.PLANS[code][0]+" · 被动",Tactics.describe(code,state.synergies[state.team]))
		_row("已自动生效 · 返回",back)
		return
	var info: Array = Tactics.COMMANDS[code]
	_start(info[0],info[2],"targets")
	_options(state.orders(code))

func skill(actor: Rules.Result) -> void:
	caster = actor
	_start(actor.title+" · 技能","每轮可普攻和施法各一次，顺序自由。各技能独立冷却。对怪兽的直接技能伤害按 70% 结算。")
	if actor.sealed_skill:
		help.text = "本轮被封印，无法施法。"
	elif actor.extra_cast:
		help.text = "龙魂就绪，本次忽略冷却且不消耗施法次数。"
	elif actor.cast_this_turn:
		help.text = "本轮已施法。普攻剩余 %d 次。" % actor.attacks_left()
	var options := state.skills(actor)
	for index in [-1,Tactics.STRIKE,Tactics.TECHNIQUE]:
		var info := Tactics.spec(actor.key,index)
		var valid := options.any(func(op): return (op.index if op.index>=Tactics.STRIKE else -1)==index)
		var remaining: int = actor.cooldowns[Tactics.slot(index)]
		var timing := "冷却剩 %d 轮" % remaining if remaining and not actor.extra_cast else "冷却 %d 轮" % state.skill_delay(actor,index)
		var button := _row(info[0]+"  ·  "+timing,_targets.bind(index),valid)
		button.tooltip_text = info[2]
		var text := Label.new()
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_theme_font_size_override("font_size",17)
		text.text = info[2]+("  无目标" if not valid and actor.cast_available() and remaining==0 else "")
		rows.add_child(text)

func _targets(index: int) -> void:
	var info := Tactics.spec(caster.key,index)
	_start(info[0],info[2],"skill_targets")
	var choices := state.skills(caster).filter(func(op): return (op.index if op.index>=Tactics.STRIKE else -1)==index)
	_options(choices)

func _options(options: Array) -> void:
	if options.is_empty():
		_row("暂无可用目标或次数",back,false)
	for choice in options:
		var b := _row(choice.label,picked.emit.bind(choice))
		b.mouse_entered.connect(_highlight.bind(choice))
		b.focus_entered.connect(_highlight.bind(choice))

func _highlight(choice: Dictionary) -> void:
	var cells: Array[Vector2i] = []
	if choice.cell != Rules.NONE:
		cells.append(choice.cell)
	if choice.dest != Rules.NONE:
		cells.append(choice.dest)
	if choice.code == "skill" and choice.index<Tactics.STRIKE:
		var actor: Rules.Result = state.units[choice.cell]
		if actor.key in Rules.AREA:
			cells = state.affected(actor,choice.dest)
		if actor.key == "storm_griffin":
			cells.append(choice.dest+Rules.DIRECTIONS[choice.index])
	focus.emit(cells)

func home(actor: Rules.Result) -> void:
	_start("回城  ·  "+actor.title,"选择核心周围的落点，空地将铺成道路。回城后本轮行动结束，冷却 3 轮。驻防可保护核心，焚城除外。")
	var options := []
	for choice in state.orders("home"):
		if choice.cell==actor.anchor:
			options.append(choice)
	if actor.rooted or actor.sealed_skill:
		help.text = "被缠绕或禁技时无法回城。"
	elif actor.attacks_used or actor.attacked or actor.cast_this_turn:
		help.text = "本轮已攻击或发动技能，无法回城。"
	_options(options)
