extends Control

const Dialog = preload("res://shared/ui/demo_dialog.gd")
const Rulebook = preload("res://shared/ui/rulebook.gd")
const UI = preload("res://shared/ui/gothic.gd")
const Library = preload("res://features/main_menu/library.gd")
const Campaign = preload("res://features/battle/campaign.gd")
const Summoning = preload("res://features/main_menu/summoning.gd")
var profile := Campaign.new()
var summon_button: Button
const Board = preload("res://features/board/battlefield.tscn")
const INFO = {
	"棋盘加载失败": "对战场景未能加载，请返回主菜单并查看游戏日志。",
	"退出游戏": "确定要退出恶魔骰子吗？"
}
@onready var home: Control = $Home
const Room = preload("res://features/lan/room.gd")
const Firewall = preload("res://features/lan/firewall.gd")
const Lobby = preload("res://features/lan/lobby.gd")
var room: Room
var overlay: Control
var previous: Control
var codex_button: Button
var board_button: Button
const Art = preload("res://features/board/hud_art.gd")
const Icons = preload("res://shared/ui/effect_icons.gd")
const Glyph = preload("res://shared/ui/menu_icons.gd")
var audio_button: Button
var audio_glyph: TextureRect

# The menu and catalogues share the original 1600 × 960 design canvas.
func _fit_page(page: Control) -> void:
	page.set_anchors_preset(Control.PRESET_TOP_LEFT)
	page.size = Vector2(1600,960)
	page.scale = Vector2.ONE*1.125
	page.position = Vector2(60,0)

func _ready() -> void:
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var castle := AtlasTexture.new()
	castle.atlas = preload("res://assets/ui/main_menu_gothic.png")
	var extent := castle.atlas.get_size()
	castle.region = Rect2(extent*Vector2(.34,.02),extent*Vector2(.65,.87))
	var mural := UI.picture($Paper,Rect2(0,0,1920,1080),castle)
	mural.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mural.modulate = Color("453937")
	var backdrop := UI.picture(home,Rect2(0,0,1920,1080),preload("res://assets/ui/main_menu_gothic.png"))
	backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://features/main_menu/backdrop.gdshader")
	backdrop.material = paint
	_title()
	var sword := Icons.icon("blades",UI.TEAL)
	board_button = _entry(Rect2(56,363,448,94),"单人冒险",_adventure,sword)
	_entry(Rect2(56,471,448,94),"好友联机",_online,Icons.icon("flag",UI.TEAL))
	codex_button = _entry(Rect2(56,579,448,94),"资料目录",_open_codex,Icons.icon("order",UI.TEAL))
	summon_button = _entry(Rect2(56,687,448,94),"怪兽召唤",_summon_menu,Icons.icon("dust",UI.TEAL))
	_entry(Rect2(56,795,448,94),"无限挑战",_endless,Icons.icon("lens",UI.TEAL))
	audio_button = _utility(0,"声音  M",GameAudio.toggle,"on")
	audio_glyph = audio_button.get_node("Glyph")
	_utility(1,"游戏说明  F1",_manual,"book")
	_utility(2,"游戏设置",_settings,"settings")
	_utility(3,"退出游戏",_notice.bind("退出游戏"),"exit")
	GameAudio.sound_changed.connect(_sound_label)
	_sound_label(GameAudio.enabled)
	UI.label(home,Rect2(1770,987,145,66),"v"+str(ProjectSettings.get_setting("application/config/version")),23,Color("bca994"),true)
	board_button.grab_focus()
	if Firewall.available() and not FileAccess.file_exists(Firewall.marker()):
		add_child(Firewall.new())

func _title() -> void:
	# Only the bilingual crest is artwork. All controls and the version remain live.
	var crest := AtlasTexture.new()
	crest.atlas = preload("res://assets/ui/demon_dice_menu.png")
	crest.region = Rect2(Vector2.ZERO,crest.atlas.get_size()*Vector2(.36,.32))
	crest.filter_clip = true
	var logo := UI.picture(home,Rect2(0,0,1920*.36,1080*.32),crest)
	logo.stretch_mode = TextureRect.STRETCH_SCALE
	logo.name = "GameTitle"
	logo.accessibility_name = "DEMON DICE · "+str(ProjectSettings.get_setting("application/config/name"))
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://features/main_menu/title.gdshader")
	logo.material = surface

func _manual() -> void:
	GameAudio.accent("page")
	add_child(Rulebook.new())

func _sound_label(enabled: bool) -> void:
	audio_glyph.texture = Glyph.glyph("on" if enabled else "off")
	audio_button.tooltip_text = "关闭声音  M" if enabled else "开启声音  M"
	audio_button.accessibility_name = audio_button.tooltip_text

func _settings() -> void:
	var dialog := Dialog.new()
	dialog.mode = "settings"
	add_child(dialog)

func _online() -> void:
	GameAudio.scene_music("menu")
	room = Room.new()
	add_child(room)
	room.started.connect(_start_online)
	_show_lobby()

func _show_lobby() -> void:
	var lobby := Lobby.new()
	lobby.room = room
	lobby.closed.connect(_back)
	previous = board_button
	home.hide()
	overlay = lobby
	add_child(lobby)

func _start_online() -> void:
	overlay.hide()
	overlay.queue_free()
	var slots: Array[int] = []
	slots.assign(room.parties[room.side])
	_start_board(slots,1,room.plans[room.side])
	room.lost.connect(_dropped)

func _board_closed() -> void:
	if not room or not overlay.result_shown or not room.peer:
		_back()
		return
	room.lost.disconnect(_dropped)
	overlay.hide()
	overlay.queue_free()
	room.return_to_room()
	if not room.peer:
		_back()
		return
	GameAudio.scene_music("menu")
	_show_lobby()

func _dropped(reason: String) -> void:
	if not room or not overlay or overlay.result_shown or overlay.state.winner>=0:
		return
	get_tree().paused = false
	_back()
	_notice("联机已结束",reason)

const Draft = preload("res://features/lan/draft.gd")

func _summon_menu() -> void:
	GameAudio.scene_music("menu")
	previous = summon_button
	home.hide()
	var altar := Summoning.new()
	altar.profile = profile
	altar.closed.connect(_back)
	overlay = altar
	add_child(altar)

func _adventure() -> void:
	var route := preload("res://features/main_menu/adventure_map.gd").new()
	route.profile = profile
	route.leave.connect(_back)
	route.choose.connect(func(index: int):
		route.hide()
		route.queue_free()
		_open_board(maxi(0,index),index<0,route.seed_value))
	previous = board_button
	home.hide()
	overlay = route
	add_child(route)

func _endless() -> void:
	if profile.unlocked(5):
		_open_board(5)
	else:
		_notice("无限挑战","通关第五关深渊魔王后解锁。")

func _open_board(level := -1, teach := false, run_seed := -1) -> void:
	GameAudio.scene_music("deploy")
	var draft := Draft.new()
	draft.profile = profile
	draft.twist_roll = randi() if run_seed<0 else run_seed
	draft.bans = Room.Pool.draw(randi())
	draft.level = mini(4,profile.cleared) if level<0 else level
	draft.training = teach or (draft.level==0 and not profile.trained)
	if draft.training:
		draft.level = 0
	draft.party.assign(profile.saved_party)
	draft.leave.connect(_back)
	draft.start.connect(_start_solo.bind(draft))
	previous = board_button
	home.hide()
	overlay = draft
	add_child(draft)

func _start_solo(draft: Draft) -> void:
	if not profile.unlocked(draft.level):
		return
	if draft.party.size()>=2:
		profile.saved_party.assign(draft.party)
	else:
		var candidates := profile.saved_party + profile.owned
		profile.saved_party.assign(draft.party)
		for id in candidates:
			if Campaign.Catalog.fits(profile.saved_party,1,id):
				profile.saved_party.append(id)
				break
	profile.trained = true
	if not profile.save():
		draft.summary.text = "无法保存，请检查存档目录"
		return
	draft.hide()
	draft.queue_free()
	_start_board(draft.party,draft.level,draft.strategy,draft.bans,draft.training,draft.rules)

func _start_board(slots: Array[int], difficulty: int, strategy := "assault", bans := {}, training := false, solo_rules = null) -> void:
	var board := Board.instantiate() as Control
	if board == null or not board.has_signal("closed"):
		if board != null:
			board.free()
		_notice("棋盘加载失败")
		return
	board.set("room",room)
	if not room:
		if solo_rules:
			board.state.configure(solo_rules)
		board.profile = profile
		board.training = training
	board.state.bans = room.bans if room else bans
	board.set("party",slots.duplicate())
	board.set("difficulty",difficulty)
	board.set("strategy",strategy)
	board.connect("restart",_restart.bind(difficulty))
	previous = board_button
	home.hide()
	overlay = board
	overlay.connect("closed", _board_closed)
	# Resolve full-rect anchors against the menu before setting any offsets.
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.call("intro")

func _restart(difficulty: int) -> void:
	_back()
	_open_board.call_deferred(difficulty)

func _entry(rect: Rect2, caption: String, action: Callable, image: Texture2D) -> Button:
	var b := UI.button(home,rect,"",action)
	b.accessibility_name = caption
	b.tooltip_text = caption
	Art.metal(b,Rect2(Vector2.ZERO,rect.size),Color("611f19"))
	var icon := UI.picture(b,Rect2(26,9,80,76),image)
	var label := UI.label(b,Rect2(109,0,279,94),caption,39,UI.INK,true)
	var font := SystemFont.new()
	font.font_names = ["STZhongsong","SimSun","Noto Serif CJK SC","Songti SC"]
	font.font_weight = 650
	label.add_theme_font_override("font",font)
	label.add_theme_constant_override("outline_size",4)
	label.add_theme_color_override("font_outline_color",Color("140908"))
	b.mouse_entered.connect(b.grab_focus)
	icon.pivot_offset = icon.size/2
	b.focus_entered.connect(func():
		label.modulate = Color("ffda96")
		icon.scale = Vector2.ONE*1.1)
	b.focus_exited.connect(func():
		label.modulate = Color.WHITE
		icon.scale = Vector2.ONE)
	return b

func _utility(index: int, caption: String, action: Callable, key: String) -> Button:
	var b := UI.button(home,Rect2(65+114*index,932,82,82),"",action)
	b.accessibility_name = caption
	b.tooltip_text = caption
	Art.metal(b,Rect2(0,0,82,82),Color("2a2220"),true)
	UI.picture(b,Rect2(20,20,42,42),Glyph.glyph(key)).name = "Glyph"
	return b

func _open_codex() -> void:
	GameAudio.scene_music("menu")
	previous = codex_button
	home.hide()
	var book := Library.new()
	overlay = book
	book.closed.connect(_back)
	_fit_page(book)
	add_child(book)

func _notice(title: String, reason := "") -> void:
	previous = get_viewport().gui_get_focus_owner()
	home.hide()
	overlay = Control.new()
	_fit_page(overlay)
	add_child(overlay)
	var page := UI.panel(overlay,Rect2(455,287,690,386))
	UI.label(page,Rect2(0,46,690,65),title,38,UI.INK,true)
	UI.label(page,Rect2(0,133,690,64),INFO.get(title,reason),22,UI.MUTED,true)
	var exit := title == "退出游戏"
	if exit:
		UI.button(page,Rect2(362,254,235,68),"确认退出",_quit)
	var back := UI.button(page,Rect2(93 if exit else 228,254,235,68),"返回主菜单",_back,true)
	back.grab_focus()

func _quit() -> void:
	get_tree().quit()

func _back() -> void:
	if room:
		room.close()
		room.queue_free()
		room = null
	GameAudio.scene_music("sky")
	overlay.hide()
	overlay.queue_free()
	overlay = null
	home.show()
	if is_instance_valid(previous):
		previous.grab_focus()
	else:
		codex_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if not overlay and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		get_viewport().set_input_as_handled()
		_manual()
		return
	if event.is_action_pressed("ui_cancel"):
		GameAudio.click()
		get_viewport().set_input_as_handled()
		if overlay:
			if overlay is Summoning and overlay.busy:
				return
			if overlay.has_signal("restart"):
				overlay.pause_match()
				return
			if overlay is Library:
				overlay.back()
				return
			_back()
		else:
			_notice("退出游戏")
