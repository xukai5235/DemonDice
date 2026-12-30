extends Control

signal closed
const UI = preload("res://shared/ui/gothic.gd")
const Room = preload("res://features/lan/room.gd")
const Firewall = preload("res://features/lan/firewall.gd")
const Catalog = preload("res://content/monsters/catalog.gd")
const Draft = preload("res://features/lan/draft.gd")
var room: Room
var draft: Draft
var page: Panel
var hosting := true
var address := LineEdit.new()
const Art = preload("res://features/board/hud_art.gd")
var nickname := LineEdit.new()
var hall: Panel
var ready_button: Button
var indicators: Array[Label] = []
var hall_title: Label
var hall_hint: Label
var password := LineEdit.new()
var info: Label
var message: Label
var launch: Button
var switcher: Button
var heading: Label
const LAN := 0
const WAN := 1
const IPV6 := 2
const VIRTUAL := 3
const TYPES := ["内网 IPv4","公网 IPv4","公网 IPv6","虚拟局域网"]
var host_rows := Control.new()
var groups := [[],[],[],[]]
var fields: Array[LineEdit] = []
var copies: Array[Button] = []
var help_overlay: Control

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	room.room_changed.connect(_show_room)
	room.preparing.connect(_prepare)
	room.lost.connect(_reset)
	if room.phase == "room" or room.returned[room.side]:
		_show_room()
		return
	page = UI.panel(self,Rect2(390,88,1140,904),UI.PAPER,UI.LINE,30)
	heading = UI.label(page,Rect2(60,32,600,78),"",42,UI.INK)
	if Firewall.available():
		UI.button(page,Rect2(518,44,208,60),"防火墙设置",func(): add_child(Firewall.new()),false,21)
	switcher = UI.button(page,Rect2(744,44,338,60),"",_switch,false,22)
	UI.panel(page,Rect2(60,129,1020,2),UI.LINE,UI.LINE,1,0)
	UI.label(page,Rect2(60,150,126,70),"玩家昵称",23,UI.TEAL)
	_field(page,nickname,150,"输入昵称，最多 8 个字符")
	nickname.position.x = 200
	nickname.size.x = 485
	nickname.max_length = 8
	UI.label(page,Rect2(701,150,382,70),"房间准备   ›   选阵   ›   猜拳",21,UI.MUTED,true)
	UI.place(page,host_rows,Rect2(60,300,1020,260))
	_build_addresses(IP.get_local_addresses())
	info = UI.label(page,Rect2(64,245,748,46),"",21,UI.MUTED)
	_field(page,address,392,"输入房主的虚拟局域网 IP、内网 IP 或公网 IP")
	address.size.x = 1020
	UI.label(page,Rect2(64,566,880,42),"房间口令    ·    8 至 32 个字符，仅用于本次连接",21,UI.MUTED)
	_field(page,password,612,"输入房间口令")
	password.max_length = 32
	password.text = Crypto.new().generate_random_bytes(8).hex_encode()
	password.text_submitted.connect(func(_text): _go())
	UI.button(page,Rect2(840,612,240,70),"显示 / 隐藏",func(): password.secret = not password.secret,false,21)
	UI.button(page,Rect2(818,245,262,47),"联机方式说明",_help,false,19)
	message = UI.label(page,Rect2(64,693,1010,66),"",20,UI.TEAL)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.button(page,Rect2(60,766,325,78),"返回主菜单",closed.emit,false,23)
	launch = UI.button(page,Rect2(416,766,664,78),"",_go,true,25)
	room.status.connect(_status)
	_refresh()

func _input(event: InputEvent) -> void:
	if is_instance_valid(help_overlay) and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		help_overlay.queue_free()

func _help() -> void:
	var cover := ColorRect.new()
	help_overlay = cover
	cover.color = Color("071825ad")
	UI.place(self,cover,Rect2(0,0,1920,1080))
	var page := UI.panel(cover,Rect2(430,195,1060,690),UI.PAPER,UI.LINE,26)
	UI.label(page,Rect2(52,32,960,74),"好友直连   ·   UDP 24862",34,UI.TEAL)
	var tips := [
		"双方使用同一版本。房主创建房间，把地址和随机口令私发给好友。好友选择加入，输入地址和口令。同一局域网可以使用房主的内网地址。",
		"公网 IPv6　双方均有 IPv6 时，优先尝试房主电脑上以 2 或 3 开头的公网 IPv6。房主的路由器和电脑防火墙须允许这款游戏接收 UDP 24862。",
		"公网 IPv4　房主在路由器将 UDP 24862 转发到电脑的内网 IPv4 同一端口，把路由器的公网 IPv4 发给好友。若电脑没有公网 IPv4，可手填路由器的公网地址供复制。",
		"虚拟局域网　双方先加入同一个虚拟网络。复制房主的虚拟 IP，核对组网软件中的地址，再用口令加入。共享地址未必来自虚拟网卡，请勿当作公网 IP。"
	]
	for i in tips.size():
		var line := UI.label(page,Rect2(54,111+111*i,950,103),"",22,UI.INK)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.text = tips[i]
	UI.button(page,Rect2(360,581,340,68),"返回房间",cover.queue_free,true,22).grab_focus()

func _field(parent: Control, field: LineEdit, y: int, hint: String) -> void:
	UI.place(parent,field,Rect2(60,y,752,70))
	field.placeholder_text = hint
	field.max_length = 48
	field.add_theme_font_size_override("font_size",25)
	field.add_theme_color_override("font_color",UI.INK)
	field.add_theme_color_override("font_uneditable_color",UI.TEAL)
	field.add_theme_color_override("font_placeholder_color",UI.MUTED)
	field.add_theme_color_override("caret_color",UI.TEAL)
	for style in ["normal","read_only","focus"]:
		var box := UI.style(UI.WHITE,UI.TEAL if style=="focus" else UI.LINE,14)
		box.content_margin_left = 20
		field.add_theme_stylebox_override(style,box)

func _status(text: String) -> void:
	message.text = text

func _reset(text: String) -> void:
	if not page:
		closed.emit()
		return
	if hall:
		hall.hide()
		hall.queue_free()
		hall = null
		indicators.clear()
	if is_instance_valid(draft):
		draft.hide()
		draft.queue_free()
		draft = null
	page.show()
	_refresh()
	_status(text)

# Display and sharing only. Hosting still listens on all supported interfaces.
static func address_type(ip: String) -> int:
	if not ip.is_valid_ip_address():
		return -1
	if ":" in ip:
		var first := ip.get_slice(":",0).hex_to_int()
		if first>=0xfc00 and first<=0xfdff:
			return VIRTUAL
		if first<0x2000 or first>=0x4000 or ip.to_lower().begins_with("2001:db8:") or ip.to_lower().begins_with("2001:0db8:"):
			return -1
		return IPV6
	var parts := ip.split(".")
	if parts.size()!=4:
		return -1
	var a := int(parts[0])
	var b := int(parts[1])
	var c := int(parts[2])
	if a==10 or (a==172 and b>=16 and b<=31) or (a==192 and b==168):
		return LAN
	# Never offer loopback, link-local, shared carrier, test or multicast addresses as public.
	if a==100 and b>=64 and b<=127:
		return VIRTUAL
	if a==0 or a==127 or a>=224 or (a==169 and b==254):
		return -1
	if (a==192 and b==0 and c in [0,2]) or (a==198 and b in [18,19]):
		return -1
	if (a==198 and b==51 and c==100) or (a==203 and b==0 and c==113):
		return -1
	return WAN

static func virtual_adapter(adapter: Dictionary) -> bool:
	var label := (str(adapter.get("name",""))+" "+str(adapter.get("friendly",""))).to_lower()
	for tag in ["tailscale","zerotier","wireguard","radmin","hamachi","easytier","wintun","netbird","openvpn","tap-windows"]:
		if label.contains(tag):
			return true
	return false

func _build_addresses(addresses: PackedStringArray) -> void:
	for adapter in IP.get_local_interfaces():
		if virtual_adapter(adapter):
			for ip in adapter.addresses:
				if address_type(ip)>=0 and ip not in groups[VIRTUAL]:
					groups[VIRTUAL].append(ip)
	for ip in addresses:
		var kind := address_type(ip)
		if kind>=0 and ip not in groups[kind] and ip not in groups[VIRTUAL]:
			groups[kind].append(ip)
	var hints := ["未检测到内网 IPv4","可手填路由器公网 IPv4，供复制","未检测到公网 IPv6","可手填组网软件分配的本机 IP"]
	for kind in TYPES.size():
		var y := kind*65
		var options: Array = groups[kind]
		UI.label(host_rows,Rect2(2,y,147,54),TYPES[kind],22,UI.INK)
		var field := LineEdit.new()
		_field(host_rows,field,y,hints[kind])
		field.position.x = 151
		field.size = Vector2(605 if options.size()>1 else 730,54)
		field.add_theme_font_size_override("font_size",21)
		field.editable = kind in [WAN,VIRTUAL]
		if not options.is_empty():
			field.text = options[0]
		fields.append(field)
		if options.size()>1:
			UI.button(host_rows,Rect2(769,y,112,54),"切换",_cycle_ip.bind(kind),false,19)
		var button := UI.button(host_rows,Rect2(896,y,124,54),"复制",_copy.bind(kind),false,20)
		button.add_theme_stylebox_override("disabled",UI.style(Color("292326"),UI.LINE,15))
		button.add_theme_color_override("font_disabled_color",UI.MUTED)
		copies.append(button)
		field.text_changed.connect(_validate.bind(kind))
		_validate(field.text,kind)

func _validate(value: String, kind: int) -> void:
	var category := address_type(value.strip_edges())
	copies[kind].disabled = category<0 if kind==VIRTUAL else category!=kind
	if kind==WAN and not value.is_empty() and copies[kind].disabled:
		_status("请输入公网 IPv4。内网、运营商共享地址和带端口的地址无法用于此栏。")
	elif kind==WAN and fields[kind].has_focus():
		_status("公网 IPv4 仅供复制，开房仍需将 UDP 24862 转发至房主电脑。")

func _cycle_ip(kind: int) -> void:
	var options: Array = groups[kind]
	var index := (options.find(fields[kind].text)+1)%options.size()
	fields[kind].text = options[index]
	_validate(fields[kind].text,kind)
	_status("%s    ·    地址 %d / %d" % [TYPES[kind],index+1,options.size()])

func _copy(kind: int) -> void:
	var ip := fields[kind].text.strip_edges()
	if address_type(ip)<0 or (kind!=VIRTUAL and address_type(ip)!=kind):
		return
	DisplayServer.clipboard_set(ip)
	_status("已复制%s。%s" % [TYPES[kind],["仅供同一局域网内的好友使用。","请确认已配置 UDP 24862 端口转发。","双方需支持 IPv6，并允许游戏接收入站连接。","请核对组网软件中的地址，双方须在同一虚拟网络内。"][kind]])

func _refresh() -> void:
	var idle := room.phase=="idle"
	heading.text = "创建好友房间" if hosting else "加入好友房间"
	switcher.text = "切换到加入房间" if hosting else "切换到创建房间"
	switcher.disabled = not idle
	info.text = "使用虚拟局域网时，请核对组网软件中的 IP    ·    UDP 24862" if hosting else "房主 IP    ·    IPv4 或 IPv6    ·    仅输入地址，无需端口"
	host_rows.visible = hosting
	address.visible = not hosting
	address.editable = not hosting and idle
	password.editable = idle
	nickname.editable = idle
	launch.text = ("创建房间，等待好友" if hosting else "加入房间") if idle else "关闭房间" if hosting else "取消连接"
	_status("房主执青方，好友执红方。双方准备后选择阵容，猜拳获胜方先手。仅与可信好友共享口令。")

func _switch() -> void:
	hosting = not hosting
	address.clear()
	password.secret = not hosting
	password.text = Crypto.new().generate_random_bytes(8).hex_encode() if hosting else ""
	_refresh()
	if not hosting:
		address.grab_focus()

func _show_room() -> void:
	if is_instance_valid(help_overlay):
		help_overlay.queue_free()
	if page:
		page.hide()
	if not hall:
		hall = UI.panel(self,Rect2(404,202,1112,676),UI.PAPER,UI.LINE)
		hall_title = UI.label(hall,Rect2(48,31,1016,78),"",41,UI.TEAL,true)
		for player in 2:
			var y := 146+player*129
			var hue := Color("83dddd") if not player else Color("ff9480")
			Art.metal(hall,Rect2(73,y,966,112),Color("1a2429") if not player else Color("301d1f"),false,true)
			Art.orb(hall,Rect2(100,y+17,78,78),Color("087a90") if not player else Color("a01915"))
			UI.label(hall,Rect2(198,y,134,112),("房主" if player==0 else "好友")+(" · 我" if player==room.side else ""),22,hue)
			UI.label(hall,Rect2(355,y,387,112),room.nicknames[player],32,UI.INK)
			indicators.append(UI.label(hall,Rect2(746,y,253,112),"",25,UI.MUTED,true))
		hall_hint = UI.label(hall,Rect2(56,411,1000,64),"",22,UI.MUTED,true)
		UI.button(hall,Rect2(94,512,305,87),"离开房间",closed.emit,false,24)
		ready_button = UI.button(hall,Rect2(428,512,588,87),"准备",room.ready_up,true,29)
		Art.metal(ready_button,Rect2(0,0,588,87),Color("79211c"))
	hall_title.text = "好友房间    ·    第 %d 局" % (room.match_number+int(room.phase=="playing"))
	for i in 2:
		var reviewing: bool = room.phase=="playing" and not room.returned[i]
		indicators[i].text = "查看战绩中" if reviewing else ("✓ 已准备" if room.ready_flags[i] and room.phase=="room" else "未准备")
		indicators[i].add_theme_color_override("font_color",Color("8ce2ab") if room.ready_flags[i] and room.phase=="room" else UI.MUTED)
	ready_button.disabled = room.phase!="room" or room.ready_flags[room.side]
	ready_button.text = "等待好友返回" if room.phase=="playing" else ("已准备" if ready_button.disabled else "准备")
	hall_hint.text = "双方返回后即可准备下一局" if room.phase=="playing" else ("等待好友准备…" if ready_button.disabled else "双方准备后进入出战准备")

func _prepare() -> void:
	if is_instance_valid(help_overlay):
		help_overlay.queue_free()
	hall_hint.text = "双方已准备，正在进入出战准备…"
	var current_hall := hall
	await get_tree().create_timer(0.75,false).timeout
	if not is_instance_valid(current_hall) or hall != current_hall or room.phase != "draft":
		return
	hall.hide()
	draft = Draft.new()
	draft.room = room
	draft.leave.connect(closed.emit)
	add_child(draft)

func _go() -> void:
	if room.phase!="idle":
		room.close()
		_refresh()
		return
	var name_text := nickname.text.strip_edges()
	if not Room.valid_name(name_text):
		_status("请输入 1 至 8 个字符的昵称。")
		nickname.grab_focus()
		return
	var ip := address.text.strip_edges()
	if not hosting and (not ip.is_valid_ip_address() or ip in ["0.0.0.0","::"]):
		_status("请输入 IPv4 或 IPv6 地址，无需填写端口。")
		return
	if password.text.strip_edges().length()<8:
		_status("口令至少需要 8 个字符。")
		return
	var error := room.configure(password.text,"" if hosting else ip,name_text)
	if error != OK:
		_status("开房失败，请检查 UDP 24862 是否已被占用。" if hosting else "连接失败，请检查 IP 和网络。")
		return
	_refresh()
	_status("房间已开启，等待好友输入 IP 和口令加入…" if hosting else "正在连接房主…")
