extends ColorRect

const UI = preload("res://shared/ui/gothic.gd")
const Art = preload("res://features/board/hud_art.gd")
const Icons = preload("res://shared/ui/effect_icons.gd")
var allow: Button
var skip: Button
var prior: Control
var was_paused := false
var modal := false

const Room = preload("res://features/lan/room.gd")
var message := Label.new()
var public_network := CheckBox.new()
var shared_engine := CheckBox.new()
var worker := Thread.new()

static func available() -> bool:
	return OS.get_name() == "Windows" and not Engine.is_editor_hint() and DisplayServer.get_name() != "headless"

static func marker() -> String:
	return "user://firewall_%s.seen" % (OS.get_executable_path().to_lower() + "|24862").sha256_text()

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	color = Color("060408c9")
	prior = get_viewport().gui_get_focus_owner()
	was_paused = get_tree().paused
	get_tree().paused = true
	modal = true
	var shared := not OS.has_feature("template")
	var height := 650 if shared else 532
	var panel := UI.panel(self,Rect2(460,(1080-height)*0.5,1000,height),UI.PAPER,UI.LINE)
	Art.metal(panel,Rect2(56,42,98,98),Color("451f17"),true,true)
	UI.picture(panel,Rect2(72,58,66,66),Icons.icon("shield",UI.TEAL))
	UI.label(panel,Rect2(182,38,740,61),"好友联机   ·   防火墙授权",36,UI.TEAL)
	UI.label(panel,Rect2(184,99,742,40),"Windows     /     UDP %d     /     入站连接" % Room.PORT,19,UI.MUTED)
	UI.panel(panel,Rect2(56,160,888,2),UI.LINE,UI.LINE,0,0)
	UI.place(panel,message,Rect2(62,182,876,126))
	message.add_theme_font_size_override("font_size",22)
	message.add_theme_color_override("font_color",UI.INK)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.text = "要允许好友加入你创建的房间吗？单机或只加入好友房间可以跳过。\n默认仅为当前程序在专用网络上开放 UDP %d 入站连接。\n选择允许后，Windows 会请求确认 PowerShell 管理员权限。" % Room.PORT
	_option(panel,public_network,323,"同时允许公用网络（虚拟网卡被标为公用时可选）")
	_option(panel,shared_engine,433,"同意为共享程序 %s 添加规则" % OS.get_executable_path().get_file())
	shared_engine.visible = shared
	if shared:
		UI.label(shared_engine,Rect2(0,-54,876,52),"当前由 Godot 启动，此规则也适用于使用同一程序的其他项目。仅授权本游戏请使用导出版。",18,UI.TEAL)
	skip = UI.button(panel,Rect2(62,height-117,371,74),"跳过",_close,false,24)
	allow = UI.button(panel,Rect2(454,height-117,484,74),"允许开房",_authorize,true,25)
	Art.metal(allow,Rect2(0,0,484,74),Color("79211c"))
	allow.disabled = shared
	allow.modulate.a = 0.48 if shared else 1.0
	shared_engine.toggled.connect(func(enabled: bool):
		allow.disabled = not enabled
		allow.modulate.a = 1.0 if enabled else 0.48)
	skip.grab_focus()
	set_process(false)

func _option(panel: Panel, box: CheckBox, y: int, text: String) -> void:
	UI.place(panel,box,Rect2(62,y,876,53))
	box.text = text
	box.add_theme_constant_override("h_separation",13)
	for checked in [false,true]:
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="26" height="26"><rect x="2" y="2" width="22" height="22" rx="3" fill="#281817" stroke="#d4a571" stroke-width="2"/>'
		if checked:
			svg += '<path d="M6 13 L11 19 L21 7" fill="none" stroke="#fff0ad" stroke-width="3"/>'
		var image := Image.new()
		if image.load_svg_from_string(svg+"</svg>")==OK:
			box.add_theme_icon_override("checked" if checked else "unchecked",ImageTexture.create_from_image(image))
	box.add_theme_font_size_override("font_size",20)
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		box.add_theme_color_override(key,UI.TEAL)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()

func _close() -> void:
	if worker.is_started():
		return
	var file := FileAccess.open(marker(),FileAccess.WRITE)
	if file:
		file.close()
	queue_free()

func _authorize() -> void:
	if not available() or worker.is_started() or (shared_engine.visible and not shared_engine.button_pressed):
		return
	var profile := "Private,Public" if public_network.button_pressed else "Private"
	var key := OS.get_executable_path().to_lower().sha256_text().left(16)
	var command := build_command(OS.get_process_id(),key,profile)
	public_network.hide()
	shared_engine.hide()
	allow.disabled = true
	skip.disabled = true
	message.text = "等待 Windows 授权…"
	if worker.start(_run.bind(command)) == OK:
		set_process(true)
	else:
		_result(-1)

# Only the firewall operation runs elevated. Resolve the path as data, never shell code.
static func build_command(pid: int, key: String, profile: String) -> String:
	var body := """
$ErrorActionPreference = 'Stop'
try {
    $exe = (Get-Process -Id %d).Path
    if (-not $exe) { exit 1 }
    $name = 'DiceGame-UDP-%d-%s-%s'
    if (Get-NetFirewallRule -Name $name -ErrorAction SilentlyContinue) { exit 2 }
    New-NetFirewallRule -Name $name -DisplayName 'DiceGame UDP %d (%s)' -Program $exe -Direction Inbound -Action Allow -Protocol UDP -LocalPort %d -Profile %s | Out-Null
    exit 0
} catch { exit 1 }
""" % [pid,Room.PORT,key,profile.replace(",","-"),Room.PORT,profile,Room.PORT,profile]
	# Start-Process joins its arguments into one command line.
	var args := "-NoProfile -NonInteractive -Command " + body.strip_edges().replace("\n","; ").replace("{; ","{ ").replace("'","''")
	return "try { $p = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -WindowStyle Hidden -Verb RunAs -ArgumentList '%s' -Wait -PassThru -ErrorAction Stop; exit $p.ExitCode } catch { exit 3 }" % args

static func _run(command: String) -> int:
	var shell := OS.get_environment("SystemRoot").path_join("System32/WindowsPowerShell/v1.0/powershell.exe")
	return OS.execute(shell,["-NoProfile","-NonInteractive","-Command",command])

func _process(_delta: float) -> void:
	if not worker.is_alive():
		set_process(false)
		_result(worker.wait_to_finish())

func _result(code: int) -> void:
	allow.hide()
	skip.disabled = false
	skip.text = "返回游戏"
	skip.position.x = (1000-skip.size.x)*0.5
	skip.grab_focus()
	match code:
		0: message.text = "已为当前游戏添加 UDP %d 入站规则。" % Room.PORT
		2: message.text = "该规则已存在。若仍无法开房，请在 Windows 防火墙中检查 DiceGame 规则。"
		3: message.text = "Windows 授权已取消或无法启动管理员进程。请从防火墙设置重试。"
		_: message.text = "设置失败（代码 %d）。请检查 Windows 防火墙服务和管理员权限。" % code
	if not visible:
		_close()

func _exit_tree() -> void:
	if modal:
		get_tree().paused = was_paused
		if is_instance_valid(prior) and prior.is_visible_in_tree():
			prior.grab_focus()
	if worker.is_started():
		worker.wait_to_finish()
