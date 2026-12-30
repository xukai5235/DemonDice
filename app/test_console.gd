extends CanvasLayer

const UI = preload("res://shared/ui/gothic.gd")
const Campaign = preload("res://features/battle/campaign.gd")
const HELP = """points 3000       设置抽卡点数，范围 0–9999999
unlock 3            解锁到第 3 关，保留已解锁关卡
unlock all         解锁全部关卡和无限挑战
streak 5            设置无限挑战当前连胜，范围 0–9999
status                显示当前数值
reset                 退出临时测试并恢复原进度
help                   查看帮助          clear   清屏          ↑ / ↓   历史命令"""
var original: Campaign
@onready var menu = $"../ScreenHost/MainMenu"
var output: RichTextLabel
var entry: LineEdit
var notice: Label
var history: Array[String] = []
var cursor := 0
var previous: Control

func _ready() -> void:
	hide()
	if not OS.is_debug_build():
		set_process_input(false)
		return
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color("09080bc4")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := UI.panel(shade,Rect2(310,168,1300,744),UI.PAPER,UI.LINE,14)
	UI.label(box,Rect2(40,20,720,60),"恶魔骰子   /   测试控制台",32,UI.TEAL)
	UI.button(box,Rect2(1080,24,176,52),"关闭   F8",close,false,19)
	notice = UI.label(box,Rect2(40,83,1210,40),"",19,Color("ffc27a"))
	output = RichTextLabel.new()
	UI.place(box,output,Rect2(44,138,1212,480))
	output.add_theme_font_size_override("normal_font_size",21)
	output.add_theme_constant_override("line_separation",7)
	output.selection_enabled = true
	output.scroll_following = true
	output.bbcode_enabled = false
	entry = LineEdit.new()
	UI.place(box,entry,Rect2(40,644,1020,64))
	entry.add_theme_font_size_override("font_size",23)
	entry.placeholder_text = "输入命令后按 Enter，例如 status"
	entry.max_length = 128
	entry.text_submitted.connect(submit)
	UI.button(box,Rect2(1080,644,176,64),"执行",func(): submit(entry.text),true,21)
	write(HELP)

func write(message: String) -> void:
	output.add_text(message+"\n")
	while output.get_paragraph_count()>200:
		output.remove_paragraph(0)

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	if not visible and (not menu.home.is_visible_in_tree() or menu.room or get_tree().paused):
		return
	if event.keycode==KEY_F8:
		get_viewport().set_input_as_handled()
		if event.echo:
			return
		if visible:
			close()
		else:
			previous = get_viewport().gui_get_focus_owner()
			get_tree().paused = true
			show()
			update_notice()
			write(status())
			entry.grab_focus()
		return
	if not visible:
		return
	if event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
	elif event.keycode in [KEY_UP,KEY_DOWN]:
		get_viewport().set_input_as_handled()
		cursor = clampi(cursor+(-1 if event.keycode==KEY_UP else 1),0,history.size())
		entry.text = history[cursor] if cursor<history.size() else ""
		entry.caret_column = entry.text.length()

func close() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = false
	if is_instance_valid(previous) and previous.is_visible_in_tree():
		previous.grab_focus()

func update_notice() -> void:
	notice.text = "临时测试模式已开启。本次运行后续进度不写入存档，输入 reset 或重启恢复。" if original else "修改数据会暂停本次运行的进度保存，重启恢复原存档。只读查询不影响保存。"

func submit(raw: String) -> void:
	var line := raw.strip_edges()
	if line.is_empty():
		return
	history.append(line)
	if history.size()>50:
		history.pop_front()
	cursor = history.size()
	entry.clear()
	entry.grab_focus()
	if line=="clear":
		output.clear()
		return
	write("› "+line)
	write(execute(line))
	update_notice()

func status() -> String:
	var p: Campaign = menu.profile
	return "抽卡点数 %d    ·    通关 %d / %d    ·    %s    ·    连胜 %d" % [
		p.points,p.cleared,Campaign.LEVELS.size(),
		"无限挑战已解锁" if p.cleared>=Campaign.LEVELS.size() else "可挑战第 %d 关" % (p.cleared+1),p.streak]

func enable_test() -> void:
	if original:
		return
	original = menu.profile
	var temp := Campaign.new("")
	temp.points = original.points
	temp.cleared = original.cleared
	temp.streak = original.streak
	temp.best = original.best
	temp.trained = original.trained
	temp.legacy = original.legacy
	temp.owned.assign(original.owned)
	temp.saved_party.assign(original.saved_party)
	temp.rng.state = original.rng.state
	menu.profile = temp

func execute(raw: String) -> String:
	if not OS.is_debug_build() or menu.room or not menu.home.is_visible_in_tree():
		return "仅限调试版主菜单。"
	var line := raw.strip_edges().to_lower()
	match line:
		"help","?": return HELP
		"status": return status()
		"reset":
			if original:
				menu.profile = original
				original = null
			return "已恢复原进度。"+status()
	var args := line.split(" ",false)
	if args.size()!=2:
		return "输入 help 查看命令和示例。"
	var last := Campaign.LEVELS.size()+1
	var value := -1
	if args[1].length()<=8 and args[1].is_valid_int():
		value = int(args[1])
	match args[0]:
		"unlock":
			if args[1] in ["all","levels"]:
				value = last
			if value<1 or value>last:
				return "请输入 unlock 1–%d 或 unlock all。" % last
			enable_test()
			menu.profile.cleared = maxi(menu.profile.cleared,value-1)
			menu.profile.trained = true
		"points":
			if value<0 or value>9999999:
				return "抽卡点数范围为 0–9999999。"
			enable_test()
			menu.profile.points = value
		"streak":
			if value<0 or value>9999:
				return "连胜范围为 0–9999。"
			enable_test()
			menu.profile.streak = value
			menu.profile.best = maxi(menu.profile.best,value)
		_:
			return "未知命令，请输入 help。"
	return "✓ "+status()
