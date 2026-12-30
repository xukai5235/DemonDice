extends Control

signal closed
signal restart

const Dialog = preload("res://shared/ui/demo_dialog.gd")
const Room = preload("res://features/lan/room.gd")
const Sync = preload("res://features/lan/turn_sync.gd")
var room: Room
var local_side := 0
var sync := Sync.new()
var difficulty := 0
const Campaign = preload("res://features/battle/campaign.gd")
var profile: Campaign
var payout := ""
var training := false
var spotlight: Control
var strategy := "assault"
const Tactics = preload("res://features/battle/tactics.gd")
var drawer := preload("res://features/board/tactical_panel.gd").new()
var tactic_buttons: Array[Button] = []
var result_shown := false
var normal_ticks := Engine.physics_ticks_per_second

const UI = preload("res://shared/ui/tabletop.gd")
const Catalog = preload("res://content/monsters/catalog.gd")
const Roster = preload("res://features/monster_lab/dice_roster.gd")
const View = preload("res://features/board/board_view.gd")
const Hand = preload("res://features/dice/throw_hand.gd")
const Die = preload("res://features/dice/roll_stage.gd")
const Result = preload("res://features/dice/die_result.gd")
const Placement = preload("res://features/dice/placement.gd")
const Detail = preload("res://features/board/piece_detail.gd")
const MatchState = preload("res://features/battle/duel_state.gd")
const Opponent = preload("res://features/battle/opponent.gd")
const Art = preload("res://features/board/hud_art.gd")
const Icons = preload("res://shared/ui/effect_icons.gd")
var life_globes: Array[ShaderMaterial] = []
var minimap := preload("res://features/board/minimap.gd").new()
var tutorial: Control
var badge_labels: Array[Label] = []
const Frame = preload("res://features/board/table_frame.gd")
const PALE = Color("ded3c6")
const PURPLE = Color("85556d")

@onready var view: View = $BoardView
@onready var hud: Control = $HUD
var state := MatchState.new()
var bot: Opponent
var selected_unit: Result
var frame := Frame.new()
var core_labels: Array[Label] = []
var hp_labels: Array[Label] = []
var throw_origin := Node3D.new()
var turn_hint: Label
const OPENERS := "user://last_openers.cfg"
var openers := ConfigFile.new()
var party: Array[int] = []
var picks: Array[int] = []
var models: Array[Die] = []

var results: Array[Button] = []
var faces: Array[TextureRect] = []
var marks: Array[Label] = []

var active := -1
var busy := false
var hand := Hand.new()
var slot_shapes: Array[Control] = []
var deploy_keys: Label
var guides := Control.new()


var result_art: Array[TextureRect] = []
var cast_target := Vector2i(-1,-1)
const NONE := Vector2i(-1,-1)
var intended_move := NONE
var detail := Detail.new()
var tile_detail := Detail.new()
var tile_focus := NONE
var left_x := 10.0
var right_x := 1641.0
var info_width := 268.0
var inspected := NONE
var local_camera := Vector2.ZERO
var pinned := false
var saved_result: Result
var sealed_title := ""
var sealed_hint := ""
var phase: Label
var progress: Label
const Rulebook = preload("res://shared/ui/rulebook.gd")
const GUIDE_FILE := "user://battle_guide.cfg"
var coaching := true
var guide_toggle: Button
var coach_title: Label
var coach_text: Label
var caption: Label
var roll_button: Button
var blank_road: Control
var seal: Control
var art: TextureRect
var title: Label
var hint: RichTextLabel

func _ready() -> void:
	GameAudio.start_match(state.rules.level==5)
	tree_exiting.connect(GameAudio.scene_music.bind("sky"))
	if party.is_empty():
		party.assign(Roster.new().slots)
	if party.size() != state.rules.capacity or -1 in party:
		set_process_input(false)
		UI.label(hud,Rect2(510,480,900,80),"请先在出战准备中选择 %d 只怪兽" % state.rules.capacity,30,UI.INK,true)
		return
	if room:
		local_side = room.side
		var match_seed := hash([room.nonce,room.match_number])
		state.encounters.rng.seed = match_seed
		state.rules.offers = state.SoloRules.new(4,match_seed).offers
		detail.local_side = local_side
		frame.local_side = local_side
		view.perspective = -1 if local_side else 1
		state.first_team = room.first_team
		state.team = room.first_team
		detail.first_team = room.first_team
		throw_origin.rotation.y = PI if state.team!=local_side else 0.0
		state.preferred = room.opener
		for side in 2:
			state.set_plan(side,room.plans[side],room.parties[side])
	else:
		var excluded := party.duplicate()
		bot = Opponent.new(excluded,difficulty)
		if state.rules.level:
			bot.configure(mini(9,[0,2,4,7,9,6][difficulty]+state.rules.streak))
			bot.party.assign(state.rules.enemies)
			view.adventure(state.rules.size,state.cores)
		if state.rules.enabled(4):
			state.set_plan(0,strategy,party)
			var enemy_plan := state.rules.enemy_plan if state.rules.level else bot.choose_strategy()
			state.set_plan(1,enemy_plan if state.rules.allows_plan(enemy_plan) else "wall",bot.party)
		else:
			strategy = ""
	detail.rules = state.rules
	detail.plans = state.plans
	openers.load(OPENERS)
	_check_opener()
	$Paper.add_child(frame)
	frame.max_health = state.rules.hp
	frame.health = state.health
	picks = state.initial_picks()
	# Use the first map's vertical scale. Grow horizontally until both side panels fit.
	view.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var board_width := ceili((view.grid.x+2*view.RIM)*view.stage.size.y/view.overview)
	view.stage.size.x = mini(1160,board_width)
	view.size.x = view.stage.size.x
	view.position = Vector2((1920-view.size.x)*0.5,66)
	info_width = 336.0
	left_x = (view.position.x-info_width)*0.5
	right_x = 1920.0-left_x-info_width
	view.populate()
	if state.team != local_side:
		_frame_turn()
	view.table.add_child(throw_origin)
	throw_origin.add_child(hand)
	view.deployment(true)
	guides.clip_contents = true
	guides.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(hud,guides,Rect2(view.position,view.size))
	guides.scale = view.scale
	guides.draw.connect(_draw_guides)
	var prefs := ConfigFile.new()
	if prefs.load(GUIDE_FILE) == OK:
		coaching = prefs.get_value("tutorial","enabled",true)
	if training:
		coaching = true
	minimap.view = view
	minimap.state = state
	minimap.visible = not view.full_board
	minimap.scale = Vector2.ONE*0.9
	UI.place(hud,minimap,Rect2(Vector2(right_x,78),minimap.EXTENT))
	var navigation := UI.label(hud,Rect2(right_x+212,78,124,207),"方向键 / 贴边\n移动镜头\n\n点击定位\n拖动视野框\n\nHome 归位\nV 隐藏",16,PALE,true)
	navigation.visible = minimap.visible
	minimap.visibility_changed.connect(func(): navigation.visible = minimap.visible)
	_left_side()
	_right_side()
	if training or state.rules.level in [1,2,3]:
		spotlight = Control.new()
		spotlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(hud,spotlight,Rect2(0,0,1920,1080))
		spotlight.draw.connect(_show_step)
	for card in [detail,tile_detail]:
		UI.place(hud,card,Rect2(Vector2(right_x,854-640*info_width/390),Vector2(390,640)))
		card.hide()
		card.visibility_changed.connect(_layout_guide)
		card.scale = Vector2.ONE*(info_width/390.0)
	_tactical_ui()
	caption = UI.label(hud,Rect2(546,1016,820,46),"",18,UI.PAPER,true)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_refresh()

func _button(rect: Rect2, text: String, action: Callable, primary := false, px := 21) -> Button:
	var b := UI.button(hud,rect,text,action,primary,px)
	Art.metal(b,Rect2(Vector2.ZERO,rect.size),Color("85271a") if primary else Color("332927"))
	b.add_theme_constant_override("outline_size",4)
	b.add_theme_color_override("font_outline_color",Color("100908"))
	b.add_theme_color_override("font_disabled_color",Color("90aeb2"))
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(key,UI.PAPER)
	return b

func _left_side() -> void:
	for i in 2:
		var own := i==local_side
		var x := 394 if own else 1326
		var team_color := Frame.JADE if i==0 else Frame.ROSE
		life_globes.append(Art.orb(hud,Rect2(47 if own else 1798,1,74,74),Color("087a90") if i==0 else Color("a01915")))
		core_labels.append(UI.label(hud,Rect2(x,1,102,42),"",19,team_color))
		hp_labels.append(UI.label(hud,Rect2(x+102,1,98,42),"40 / 40",21,UI.PAPER,true))
		var lineup := _lineup(i)
		for slot in lineup.size():
			var unit: Dictionary = Catalog.ALL[lineup[slot]]
			var box := UI.panel(hud,Rect2((133 if own else 1567)+slot*56,4,50,50),Frame.SHADOW,Frame.BRASS,3,0)
			Art.metal(box,Rect2(0,0,50,50),Frame.SHADOW,false,true)
			faces.append(UI.picture(box,Rect2(4,4,42,42),Catalog.portrait(unit)))
			var mark := UI.label(box,Rect2(-2,37,54,22),"",14,UI.PAPER,true)
			mark.add_theme_constant_override("outline_size",5)
			mark.add_theme_color_override("font_outline_color",Color.BLACK)
			marks.append(mark)
			box.mouse_filter = Control.MOUSE_FILTER_STOP
			box.tooltip_text = unit.title
	phase = UI.label(hud,Rect2(655,0,228,56),"",30,Frame.GOLD,true)
	turn_hint = UI.label(hud,Rect2(877,0,430,56),"",18,Frame.GOLD,true)
	var manual := _button(Rect2(1680,1024,60,42),"?  F1",_manual,false,20)
	manual.tooltip_text = "游戏说明"
	var pause := _button(Rect2(1816,1024,84,42),"Ⅱ Esc",pause_match,false,19)
	pause.tooltip_text = "暂停与设置"

func _right_side() -> void:
	seal = Control.new()
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Art.metal(hud,Rect2(13,891,172,172),Color("250e12"),true,true)
	UI.place(hud,seal,Rect2(29,906,140,140))
	UI.picture(seal,Rect2(10,10,120,120),Icons.icon("shield",Frame.GOLD))
	blank_road = Control.new()
	blank_road.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(hud,blank_road,Rect2(27,913,146,126))
	for offset: Vector2i in Result.NET:
		UI.panel(blank_road,Rect2(Vector2(38,45)+Vector2(offset)*36,Vector2(34,34)),Frame.SEA,Frame.GOLD,6,2)
	art = UI.picture(hud,Rect2(25,900,148,148),null)
	art.hide()
	title = UI.label(hud,Rect2(168,908,374,45),"",28,Frame.GOLD,true)
	hint = RichTextLabel.new()
	hint.bbcode_enabled = true
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.scroll_active = false
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("default_color",PALE)
	hint.add_theme_font_size_override("normal_font_size",17)
	UI.place(hud,hint,Rect2(162,965,380,69))
	Art.metal(hud,Rect2(left_x,134,info_width,75),Frame.SHADOW)
	progress = UI.label(hud,Rect2(left_x+8,137,info_width-16,69),"",17,Frame.JADE,true)
	progress.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in 2:
		var result_button := _button(Rect2(693+i*269,921,262,81),"",_choose.bind(i),false,18)
		result_art.append(UI.picture(result_button,Rect2(18,11,58,58),null))
		results.append(result_button)
		var glyph := Control.new()
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(result_button,glyph,Rect2(184,6,68,68))
		glyph.draw.connect(_draw_shape.bind(glyph,i))
		slot_shapes.append(glyph)
	deploy_keys = UI.label(hud,Rect2(1365,915,247,94),"滚轮 / R 旋转   ·   F 镜像\nTab 换骰   ·   右键取消",17,Frame.GOLD,true)
	roll_button = _button(Rect2(1635,928,267,83),"自动投掷",_action,true,26)
	tutorial = Control.new()
	tutorial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(hud,tutorial,Rect2(Vector2(right_x,77 if view.full_board else 298),Vector2(335,207)))
	tutorial.scale = Vector2.ONE*(info_width/335.0)
	Art.metal(tutorial,Rect2(0,0,335,207),Frame.SHADOW)
	coach_title = UI.label(tutorial,Rect2(16,9,303,42),"",19,Frame.GOLD)
	guide_toggle = _button(Rect2(1748,1024,60,42),"",_toggle_guide,false,16)
	coach_text = UI.label(tutorial,Rect2(16,51,303,147),"",18,PALE)
	coach_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _name_of(slot: int) -> String:
	return "怪兽骰 %d" % (slot+1) if slot < state.ordinary_slot else "普通骰 %d" % (slot-state.ordinary_slot+1)

func _show_result(data: Result, animate := true) -> void:
	if not data.spent:
		return
	seal.hide()
	art.texture = data.artwork()
	art.visible = data.face >= 0
	blank_road.visible = data.face < 0
	title.text = data.title
	hint.text = data.kind + "  ·  已展开"
	if data.monster >= 0:
		hint.text = "%s · %s · 生命 [color=white]%d/%d[/color]\n%s" % ["我方" if data.team == local_side else "敌方",Catalog.ALL[data.monster].element,data.hp,data.max_hp,detail.compact(data)]
	elif data.face < 0:
		hint.text = "空白骰  ·  仅铺路"
	elif data.kind == "场地":
		hint.text = "场地  ·  覆盖 %d 格" % data.terrain_cells.size()
	elif not state.loot.values().has(data):
		hint.text = data.kind + "  ·  越界或被占用，未落盘"
	if not animate:
		art.scale = Vector2.ONE
		return
	saved_result = data
	art.pivot_offset = art.size*0.5
	art.scale = Vector2.ONE*0.45
	create_tween().tween_property(art,"scale",Vector2.ONE,0.33).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _refresh() -> void:
	minimap.queue_redraw()
	_update_guide()
	_refresh_tactics()
	var placing := state.phase==MatchState.Phase.UNFOLD
	deploy_keys.visible = placing and state.team==local_side and not busy
	phase.text = "第 %02d 轮" % state.round_no
	turn_hint.text = "%s  ·  %s" % ["我方" if state.team == local_side else "对手","部署期  %d / %d" % [state.round_no,state.deployment_rounds] if state.deploying() else "交战期"]
	if room:
		turn_hint.text = room.nicknames[state.team]+"  ·  "+turn_hint.text
	_update_health()
	if state.phase in [MatchState.Phase.ACTION,MatchState.Phase.FINISHED]:
		_action_hud()
		return
	guides.visible = placing and not busy and active>=0 and state.team==local_side
	guides.queue_redraw()
	progress.text = "全队基础移动 %d 点" % state.movement_points if placing else "自动投掷"
	if placing and state.passive_move_bonus()>0:
		progress.text += "   ·   加成 +%d" % state.passive_move_bonus()
	for i in results.size():
		var b := results[i]
		b.visible = placing and i<state.batch.size()
		if not b.visible:
			continue
		var rolled := state.batch[i]
		b.disabled = busy or state.team != local_side or rolled.spent
		b.tooltip_text = _name_of(rolled.slot)
		result_art[i].texture = Catalog.portrait(Catalog.ALL[rolled.monster]) if rolled.monster>=0 else Art.die(rolled.points)
		b.text = "%d 点" % rolled.points if rolled.monster < 0 else "召唤"
		if rolled.kind=="场地" or rolled.terrain_hint:
			b.text += "\n有地形"
		if rolled.spent:
			b.text = "已处理"
		slot_shapes[i].queue_redraw()
		b.modulate.a = 0.78 if rolled.spent else 1.0
		var face := b.get_node("Metal").material as ShaderMaterial
		face.set_shader_parameter("enamel",Color("81301e") if i==active else Frame.SHADOW)
		face.set_shader_parameter("socket",i!=active)
		b.add_theme_color_override("font_disabled_color",PALE)
	roll_button.disabled = true
	roll_button.text = "自动投掷" if not placing else "选择部署中心"
	if state.team!=local_side:
		roll_button.text = "对手行动中"
		caption.text = "等待对手展开…" if placing else "对手投掷中"
	elif placing and not busy:
		_preview_caption()

func _draw_shape(glyph: Control, index: int) -> void:
	if index>=state.batch.size():
		return
	var offsets := state.batch[index].offsets()
	var bounds := Rect2(Vector2.ZERO,Vector2.ZERO)
	for offset in offsets:
		bounds = bounds.expand(Vector2(offset))
	var pitch := minf(15,66/(bounds.size[bounds.size.max_axis_index()]+1))
	for offset in offsets:
		var center := glyph.size*0.5+(Vector2(offset)-bounds.get_center())*pitch*view.perspective
		glyph.draw_rect(Rect2(center-Vector2.ONE*(pitch-2)*0.5,Vector2.ONE*(pitch-2)),Frame.GOLD if offset==Vector2i.ZERO else Frame.JADE)

func _preview_caption() -> void:
	roll_button.disabled = true
	if active<0:
		roll_button.text = "请选择骰槽"
		caption.text = "点击下方骰槽或按 Tab 继续部署"
		return
	var data := state.batch[active]
	var reason := state.reason(data)
	roll_button.disabled = not reason.is_empty()
	roll_button.text = "确认展开  空格" if reason.is_empty() else "选择部署中心"
	if data.anchor==NONE:
		caption.text = "青格选中心 · 滚轮 / R 旋转 · F 镜像 · Tab 换骰 · 右键取消"
	elif not reason.is_empty():
		caption.text = reason
	else:
		caption.text = state.territory_preview(data,local_side)
		var outside := _preview_cells(data).count(NONE)
		if outside:
			caption.text += " · 无效 %d 格" % outside

func _seal(heading: String, message: String) -> void:
	saved_result = null
	sealed_title = heading
	sealed_hint = message
	art.hide()
	art.texture = null
	blank_road.hide()
	seal.show()
	title.text = heading
	hint.text = message

func _choose(index: int) -> void:
	if busy or state.phase!=MatchState.Phase.UNFOLD or index < 0 or index >= state.batch.size() or state.batch[index].spent:
		return
	if active>=0 and active!=index and not state.batch[active].spent:
		state.batch[active].anchor = NONE
	active = index
	if state.team==local_side:
		_clear_detail()
		_preview_at(view.get_local_mouse_position())
	_refresh()

func _preview_at(point: Vector2) -> void:
	if active<0 or busy or state.team!=local_side or state.phase!=MatchState.Phase.UNFOLD:
		return
	var cell := view.pick_cell(point) if Rect2(Vector2.ZERO,view.size).has_point(point) else NONE
	state.batch[active].anchor = cell if state.field.has_point(cell) else NONE
	guides.queue_redraw()
	_preview_caption()

func _rotate(step := 1) -> void:
	if active >= 0 and not busy:
		var data := state.batch[active]
		data.turns = posmod(data.turns+step,4)
		_refresh()

func _flip() -> void:
	if active >= 0 and not busy:
		var data := state.batch[active]
		data.flipped = not data.flipped
		_refresh()

func _action() -> void:
	if reward_panel:
		return
	if intended_move!=NONE:
		_confirm_move()
		return
	if drawer.visible:
		return
	_clear_detail()
	if state.phase == MatchState.Phase.FINISHED and not busy:
		_close()
		return
	if busy or state.team != local_side or roll_button.disabled:
		return
	if state.phase == MatchState.Phase.ACTION:
		_end_player_turn()
		return
	if active>=0:
		_expand()

func begin_roll_turn() -> void:
	if state.winner>=0 or state.phase!=MatchState.Phase.PICK or busy or reward_panel:
		return
	state.snapshot_zone()
	if state.reward_open():
		if state.team==local_side:
			_offer_reward()
		else:
			_refresh()
			caption.text = "等待好友选择装备…"
		return
	await _auto_roll()

func _auto_roll() -> void:
	if busy or state.phase!=MatchState.Phase.PICK:
		return
	picks = state.initial_picks()
	active = -1
	busy = true
	state.phase = MatchState.Phase.ROLL
	_clear_detail()
	view.marker.hide()
	_refresh()
	hand.take()
	GameAudio.cue("shake",1.03)
	state.prepare(picks,_lineup(state.team),not room or local_side==0)
	models.clear()
	for i in state.batch.size():
		var die := Die.new()
		hand.sockets[i].add_child(die)
		die.perspective = view.perspective
		die.setup(state.batch[i])
		die.show()
		models.append(die)
	var origin := state.throw_origins()[0]
	cast_target = origin+Vector2i(0,-2 if state.team==0 else 2)
	if not state.field.has_point(cast_target):
		cast_target = origin
	view.center_on(cast_target)
	_track_hand()
	await get_tree().create_timer(0.36,false).timeout
	await _animate_roll()

func _track_hand() -> void:
	hand.track(throw_origin.to_local(view._point(cast_target)),view.grid)
	if state.deploying():
		hand.target.z = maxf(4.0,hand.target.z)

func _screen_point(cell: Vector2i) -> Vector2:
	return view.position+view.camera.unproject_position(view._point(cell))

func _place_detail() -> void:
	detail.position = Vector2(left_x if detail.stats.visible else right_x,854.0-detail.size.y*detail.scale.y)

func _show_tile(cell: Vector2i) -> void:
	if tile_focus==cell:
		return
	tile_focus = cell
	if cell in state.rules.altars:
		tile_detail.display_altar(state,cell)
		return
	var data := state.drop_at(cell)
	if not data or not data.spent:
		tile_detail.hide()
		return
	_describe_tile(tile_detail,data,cell)

func _describe_tile(card: Detail, data: Result, cell: Vector2i) -> void:
	if data.kind=="场地" and view.regions.has(cell):
		var region := state.field_tile(data.key,cell)
		region.terrain_cells.assign(view.regions[cell].cells)
		region.points = data.points
		region.slot = data.slot
		data = region
	card.display(data,cell,state.round_no,state.team)
	if cell in state.encounters.sites:
		var key: String = state.encounters.sites[cell]
		card._section(Result.Items.EVENTS[key].site+" · "+Result.Items.ALL[key].title,"停在此格进行判定。满槽时优先保留组合组件，替换最早的其他装备。")
	var land := state.land_at(cell)
	if data.kind in ["道具","Buff"] and land:
		card._section("脚下地形 · "+Result.Land.ALL[land].title,Result.Land.describe(land))

# Keep a physical edge zone even with letterboxing and canvas scaling.
static func edge_velocity(pixel: Vector2, window_size: Vector2, local: Vector2, board: Rect2, over_button: bool) -> Vector2:
	if not Rect2(Vector2.ZERO,window_size).grow(1).has_point(pixel):
		return Vector2.ZERO
	var band := clampf(window_size.y*0.045,32.0,60.0)
	var distance := pixel.min(window_size-pixel)
	var velocity := Vector2.ZERO
	for axis in 2:
		if distance[axis] < band:
			velocity[axis] = signf(pixel[axis]-window_size[axis]*0.5)*lerpf(19.0,8.0,clampf(distance[axis]/band,0,1))
	# The board borders are additional triggers, so the pointer need not cross the HUD.
	if not over_button and velocity.x==0 and board.has_point(local):
		var gap := minf(local.x-board.position.x,board.end.x-local.x)
		if gap<28:
			velocity.x = signf(local.x-board.get_center().x)*lerpf(16.0,6.0,gap/28.0)
	if not over_button and velocity.y == 0 and board.grow(48).has_point(local):
		var top := local.y-board.position.y
		var bottom := board.end.y-local.y
		if minf(top,bottom) < 38:
			velocity.y = (-1 if top < bottom else 1)*lerpf(18.0,8.0,clampf(minf(top,bottom)/38.0,0,1))
	return velocity.limit_length(19.0)

var scroll_direction := Vector2.ZERO

func _set_scroll_cursor(movement: Vector2) -> void:
	var direction := movement.sign()
	if direction == scroll_direction:
		return
	scroll_direction = direction
	if DisplayServer.get_name() == "headless":
		return
	var arrow := Art.scroll_arrow(direction) if direction != Vector2.ZERO else null
	# Keep the arrowhead at the mouse position so the shaft stays inside the window.
	var tip := (Vector2(22,22)+direction.normalized()*19).round()
	for shape in [Input.CURSOR_ARROW,Input.CURSOR_POINTING_HAND]:
		Input.set_custom_mouse_cursor(arrow,shape,tip if arrow else Vector2.ZERO)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_WM_MOUSE_EXIT,NOTIFICATION_VISIBILITY_CHANGED]:
		if minimap and what != NOTIFICATION_WM_MOUSE_EXIT:
			minimap.dragging = false
		_set_scroll_cursor(Vector2.ZERO)

func _scroll_map(delta: float) -> void:
	if view.full_board or minimap.dragging or drawer.visible or get_tree().paused or not get_window().has_focus() or view.zoom > 0.0:
		_set_scroll_cursor(Vector2.ZERO)
		return
	var direction := Vector2(int(Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_LEFT)),
		int(Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_UP)))
	var speed := direction.normalized()*16.0
	if direction == Vector2.ZERO and DisplayServer.get_name() != "headless":
		if minimap.visible and minimap.get_rect().has_point(get_local_mouse_position()):
			_set_scroll_cursor(Vector2.ZERO)
			return
		var window := get_window()
		var pixel := Vector2(DisplayServer.mouse_get_position()-window.position)
		var control := get_viewport().gui_get_hovered_control()
		var over_hud := control and (control == hud or hud.is_ancestor_of(control))
		speed = edge_velocity(pixel,Vector2(window.size),get_local_mouse_position(),Rect2(view.position,view.size),over_hud)
	if speed == Vector2.ZERO:
		_set_scroll_cursor(Vector2.ZERO)
		return
	var before := view.pan
	view.pan_by(speed*minf(0.05,delta/Engine.time_scale))
	var movement := view.pan-before
	_set_scroll_cursor(Vector2(movement.x,movement.z) if direction == Vector2.ZERO else Vector2.ZERO)
	if before == view.pan:
		return
	if selected_unit:
		view.actions.focus_cell(NONE)
	_preview_at(view.get_local_mouse_position())
	if detail.visible:
		if pinned:
			_place_detail()
		else:
			_clear_detail()

func _process(_delta: float) -> void:
	if reward_panel and not sync.pending:
		return
	for cell in event_badges:
		var badge: Control = event_badges[cell]
		badge.visible = view.zoom<0.01 and Rect2(Vector2.ZERO,view.size).grow(-24).has_point(_screen_point(cell)-view.position)
		badge.position = _screen_point(cell)-Vector2(23,23)
	if not is_visible_in_tree() or not roll_button:
		return
	if spotlight:
		spotlight.queue_redraw()
	_scroll_map(_delta)
	if room and not sync.running and (not busy or sync.pending) and not room.inbox.is_empty():
		sync.receive(self)

func _draw_guides() -> void:
	if active<0 or busy:
		return
	var tile := Vector2.ONE*(view.size.y/view.overview-2)
	for cell in state.centers():
		var pos := view.camera.unproject_position(view._point(cell))
		var rect := Rect2(pos-tile*0.5,tile)
		guides.draw_rect(rect,Color("44dbcb26"))
		guides.draw_rect(rect,Color("76eddc70"),false,1.5)
	var data := state.batch[active]
	if data.anchor==NONE:
		return
	for cell in data.cells():
		var pos := view.camera.unproject_position(view._point(cell))
		var rect := Rect2(pos-tile*0.5,tile).grow(-2)
		var owner: int = state.territory.owners.get(cell,-1)
		var invalid := not state.allowed(cell) or (cell==data.anchor and not state.reason(data).is_empty())
		var color := Color("ff534d") if invalid else (Color("54aaff") if owner==state.team else (Color("ffd053") if owner>=0 else Color("52f395")))
		guides.draw_rect(rect,Color(color,0.34))
		guides.draw_rect(rect,color,false,3)
		var r := tile.x*0.14
		if invalid:
			guides.draw_line(rect.position+Vector2(0,rect.size.y),rect.position+Vector2(rect.size.x,0),color,4)
		elif owner==state.team:
			guides.draw_rect(Rect2(pos-Vector2.ONE*r,Vector2.ONE*2*r),color,false,3)
		elif owner>=0:
			guides.draw_polyline(PackedVector2Array([pos+Vector2.UP*r,pos+Vector2.RIGHT*r,pos+Vector2.DOWN*r,pos+Vector2.LEFT*r,pos+Vector2.UP*r]),color,3)
		else:
			guides.draw_line(pos-Vector2.RIGHT*r,pos+Vector2.RIGHT*r,color,3)
			guides.draw_line(pos-Vector2.UP*r,pos+Vector2.UP*r,color,3)
		if cell==data.anchor:
			guides.draw_rect(rect.grow(-5),Color("e292ff") if data.monster>=0 else Color.WHITE,false,3)

func _animate_roll() -> void:
	_seal("投掷中","静止后读取点数")
	progress.text = ""
	caption.text = "骰子落定后，选择一颗展开" if state.team == local_side else "对手投掷中"
	_follow_opponent(cast_target)
	_track_hand()
	hand.cast(view.grid,state.deploying(),Die.EDGE)
	create_tween().tween_callback(GameAudio.cue.bind("cast")).set_delay(0.11)
	await hand.released
	var aim := view._point(cast_target,0.15+Die.EDGE*0.5)
	for i in models.size():
		var spread := Vector3((i-0.5)*1.15,0,0.55 if i != 1 else -0.55)
		var target := aim+spread
		var limits := (Vector2(view.grid)-Vector2.ONE*Die.EDGE)*0.5
		target.x = clampf(target.x,-limits.x,limits.x)
		target.z = clampf(target.z,-limits.y,limits.y)
		models[i].toss(view.table,target,i,not room or local_side==0)
	var elapsed := 0.0
	var quiet := 0.0
	while quiet < 0.22:
		await get_tree().physics_frame
		if get_tree().paused:
			continue
		var dt := get_physics_process_delta_time()
		elapsed += dt
		var stable := true
		for die in models:
			if not die.at_rest():
				stable = false
				if elapsed > 4.0:
					die.body.linear_damp = 5.0
					die.body.angular_damp = 7.0
				if elapsed > 7.0:
					die.body.sleeping = true
		quiet = quiet+dt if stable else 0.0
	var remote_roll := room != null and local_side==1
	if remote_roll:
		caption.text = "正在确认点数…"
		while room.inbox.is_empty() and room.peer:
			await get_tree().process_frame
		if not room.peer or not sync.land(self):
			room.fail("投掷结果不同步，请重新开房。")
			return
	for die in models:
		die.lock_to(view.table,die.body.position,remote_roll)
	state.record_points()
	if room and local_side==0:
		sync.publish_landing(self)
	await models[models.size()-1].adjust.finished
	var collect := create_tween().set_parallel(true)
	for i in models.size():
		var die := models[i]
		die.hide()
		_fly(collect,i,view.position+view.camera.unproject_position(die.position),results[i].get_rect().get_center())
	await collect.finished
	state.phase = MatchState.Phase.UNFOLD
	_seal("自由部署","左键或空格展开 · 右键取消预览")
	await _advance_die()

func _fly(tween: Tween, index: int, start: Vector2, end: Vector2) -> void:
	var data := state.batch[index]
	var texture := Catalog.portrait(Catalog.ALL[data.monster]) if data.monster>=0 else Art.die(data.points)
	var icon := UI.picture(hud,Rect2(start-Vector2(32,32),Vector2(64,64)),texture)
	tween.tween_property(icon,"position",end-Vector2(32,32),0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.finished.connect(icon.queue_free)

func _expand() -> void:
	if busy or active<0 or state.phase!=MatchState.Phase.UNFOLD or state.batch[active].spent:
		return
	var data := state.batch[active]
	if not state.reason(data).is_empty():
		return
	if room and sync.command(self,["unfold",active,data.anchor,data.turns,data.flipped],sync.content(data)):
		return
	_follow_opponent(data.anchor)
	busy = true
	_refresh()
	_seal("展开中","六面展开后揭晓内容")
	progress.text = ""
	caption.text = "骰面正在铺开…"
	view.show_net([])
	var die := models[active]
	var flight := create_tween()
	_fly(flight,active,results[active].get_rect().get_center(),_screen_point(data.anchor))
	await flight.finished
	die.position = view._point(data.anchor,0.113)
	die.show()
	GameAudio.cue("unfold",0.97)
	die.clip_net(_preview_cells(data))
	await die.unfold()
	var captures := state.territory_changes(data).values().count(1-state.team)
	var changed := state.commit(data)
	if data.kind == "场地":
		for cell: Vector2i in changed:
			if not changed[cell]:
				view.settle({cell:false},null,"空白","",state.team)
		view.sync_land(state)
	else:
		view.settle(changed,null,data.kind,"abyss_lord" if data.title=="深渊魔王" else data.key,state.team)
	if data.monster >= 0 and data.spent:
		view.fighters[data.anchor].set_health(data.hp,data.max_hp,data.team)
		if not room and state.round_no == 1 and profile and not profile.path.is_empty():
			openers.set_value("first",str(data.team),data.key)
			if openers.save(OPENERS) != OK:
				push_warning("无法保存本局首发记录")
	_sync_coverage(captures)
	view.status_layer.refresh(state,view.fighters)
	if data.face >= 0 and data.monster < 0:
		GameAudio.cue("reveal",1.15)
	_show_result(data)
	if captures and data.face<0:
		title.text = "领地易主"
		hint.text = ("我方" if state.team==local_side else "对手")+"夺取 %d 格" % captures
	if data.monster >= 0:
		await _summon(data)
	die.queue_free()
	await _advance_die(captures)

func _sync_coverage(captures: int) -> void:
	view.sync_territory(state,local_side)
	minimap.queue_redraw()
	if captures:
		caption.text = ("我方" if state.team==local_side else "对手")+"夺取 %d 格" % captures
	# A card pinned during the opponent's roll must reflect the new territory immediately.
	if detail.visible and detail.stats.visible and inspected in state.units:
		var unit: Result = state.units[inspected]
		detail.display(unit,inspected,state.round_no,state.team,state.nearby_healing(unit))
		tile_focus = NONE
		_show_tile(inspected)
		_place_detail()

func _advance_die(captures := 0) -> void:
	var skipped := false
	for i in state.batch.size():
		var die := state.batch[i]
		if die.spent:
			continue
		if state.has_space():
			busy = false
			_choose(i)
			return
		skipped = true
		die.spent = true
		models[i].queue_free()
	active = -1
	busy = true
	_refresh()
	if skipped:
		caption.text = "没有可用中心，跳过剩余部署 · 保留移动点"
	elif not captures:
		caption.text = "本次展开完成"
	await get_tree().create_timer(0.75,false).timeout
	busy = false
	if room or state.team == local_side:
		_after_player_roll()

func _clear_detail() -> void:
	pinned = false
	inspected = NONE
	tile_focus = NONE
	tile_detail.hide()
	detail.hide()
	view.marker.hide()

func _inspect(cell: Vector2i, pin: bool) -> bool:
	var data: Variant = state.content(cell)
	var site := cell in state.rules.altars and not state.units.has(cell)
	if not site and (not (data is Result) or not data.spent):
		_clear_detail()
		return false
	if pin and pinned and cell == inspected:
		_clear_detail()
		return true
	pinned = pin
	if inspected != cell:
		inspected = cell
		tile_detail.hide()
		tile_focus = NONE
		if site:
			detail.display_altar(state,cell)
			view.inspect_cell(cell,[],true)
		else:
			if data.monster>=0:
				detail.display(data,cell,state.round_no,state.team,state.nearby_healing(data))
				_show_tile(cell)
			else:
				_describe_tile(detail,data,cell)
			view.inspect_cell(cell,view.regions[cell].cells if data.kind=="场地" and view.regions.has(cell) else data.terrain_cells)
		_place_detail()
	if pin:
		GameAudio.click()
	return true

func _click(point: Vector2) -> void:
	if intended_move!=NONE and view.actions.badge.visible and view.actions.badge.get_rect().has_point(point):
		_confirm_move()
		return
	var cell := view.pick_cell(point)
	if state.phase == MatchState.Phase.ACTION:
		_action_click(cell)
		return
	_inspect(cell,true)

func _deploy_input(event: InputEvent, mouse: Vector2, inside: bool) -> void:
	if event is InputEventMouseMotion:
		_preview_at(mouse)
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT:
			if active>=0:
				state.batch[active].anchor = NONE
			active = -1
			_refresh()
		elif not inside or active<0:
			return
		elif event.button_index==MOUSE_BUTTON_LEFT:
			_preview_at(mouse)
			_expand()
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_rotate(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
		else:
			return
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_TAB:
				for n in state.batch.size():
					var i := (active+1+n)%state.batch.size()
					if not state.batch[i].spent:
						_choose(i)
						break
			KEY_R: _rotate()
			KEY_F: _flip()
			KEY_SPACE: _expand()
			_: return
	else:
		return
	get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	if reward_panel or encounter_panel:
		return
	if drawer.visible:
		if event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
			drawer.back()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		get_viewport().set_input_as_handled()
		_manual()
		return
	if not is_visible_in_tree() or not roll_button or state.phase == MatchState.Phase.FINISHED or get_tree().paused:
		return
	if intended_move!=NONE:
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
			_cancel_move()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_D,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			_confirm_move()
			return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_V:
		minimap.dragging = false
		minimap.visible = not view.full_board and not minimap.visible
		_layout_guide()
		_preview_at(view.get_local_mouse_position())
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouse and minimap.visible and not hand.held and minimap.navigate(event):
		view.actions.focus_cell(NONE)
		_set_scroll_cursor(Vector2.ZERO)
		if not pinned:
			_clear_detail()
		_preview_at(view.get_local_mouse_position())
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_HOME:
		view.center_on(state.cores[local_side])
		if not pinned:
			_clear_detail()
		_preview_at(view.get_local_mouse_position())
		get_viewport().set_input_as_handled()
		return
	var mouse: Vector2 = view.get_global_transform_with_canvas().affine_inverse()*event.position if event is InputEventMouse else Vector2.ZERO
	var inside_map := Rect2(Vector2.ZERO,view.size).has_point(mouse)
	if event is InputEventMouse and not hand.held:
		var control := get_viewport().gui_get_hovered_control()
		if control and (control is Button or control.get_parent() is Button or control == detail or detail.is_ancestor_of(control) or control==tile_detail or tile_detail.is_ancestor_of(control)):
			if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT):
				if event is InputEventMouseMotion:
					_preview_at(mouse)
					view.actions.focus_cell(NONE)
				return
	if state.team != local_side:
		if event is InputEventMouseMotion and not pinned:
			if inside_map:
				_inspect(view.pick_cell(mouse),false)
			else:
				_clear_detail()
		elif event is InputEventMouseButton and event.pressed and inside_map:
			if event.button_index == MOUSE_BUTTON_LEFT:
				_inspect(view.pick_cell(mouse),true)
				get_viewport().set_input_as_handled()
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				_clear_detail()
		return
	if busy:
		return
	if state.phase==MatchState.Phase.UNFOLD:
		_deploy_input(event,mouse,inside_map)
		return
	if selected_unit and intended_move==NONE and event is InputEventMouseMotion:
		var hover := view.pick_cell(mouse) if inside_map else NONE
		_show_tile(hover if state.drop_at(hover) or hover in state.rules.altars else selected_unit.anchor)
		var route: Array = view.actions.paths.get(hover,[])
		if detail.visible and detail.stats.visible:
			var end: Vector2i = selected_unit.anchor if route.is_empty() else route.back()
			detail.show_control(selected_unit,end,state.land_at(end),int(view.actions.prices.get(hover,0)))
		view.actions.focus_cell(hover)
		var land := state.land_at(hover)
		if hover in view.actions.targets:
			var target: Result = state.units.get(hover)
			var exchange := state.forecast(selected_unit,selected_unit.anchor,hover)
			if target and view.actions.badge_cell!=hover:
				view.actions.forecast(hover,exchange.hit,selected_unit.multiplier(target),exchange.counter)
			var factor := "×%s" % selected_unit.multiplier(target) if target else "核心"
			var parts := PackedStringArray(["%s  伤害 %d" % [factor,exchange.hit]])
			if target and target.bonus("divine"):
				parts.append("圣盾抵挡")
			elif target and target.bonus("mirror"):
				parts.append("反射40%")
			if exchange.counter>0:
				var lethal: bool = exchange.counter >= selected_unit.hp+selected_unit.shield
				parts.append("反击 %d" % exchange.counter+("（致命）" if lethal else ""))
			progress.text = "  ·  ".join(parts)
		elif view.actions.paths.has(hover):
			var cost: int = view.actions.prices[hover]
			progress.text = "消耗 %d 点  ·  移动后还可走 %d 格" % [cost,state.movement_left(selected_unit)-cost]
			if state.loot.has(hover):
				var pickup: Result = state.loot[hover]
				progress.text = "%d 点 · %s · %s" % [cost,pickup.title,Result.Land.ALL[land].title if land else ("路过吸收" if pickup.kind=="Buff" else "停留装备")]
			elif land:
				var dest: Vector2i = view.actions.paths[hover].back()
				var effect := Result.Land.preview(land,selected_unit.monster)
				if dest!=hover:
					effect = "滑至 "+MatchState.coord(dest)
				progress.text = "%d 点 · %s" % [cost,effect]
		elif land and not state.units.has(hover):
			progress.text = "%s · %s" % [Result.TERRAIN[land].title,Result.Land.preview(land,selected_unit.monster)]
		else:
			progress.text = "可移动  %d 格" % state.movement_left(selected_unit)
	if event is InputEventMouseMotion and not pinned and not selected_unit:
		var local := mouse
		if Rect2(Vector2.ZERO,view.size).has_point(local):
			_inspect(view.pick_cell(local),false)
		elif detail.visible:
			_clear_detail()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if selected_unit:
			_deselect()
			_refresh()
		if detail.visible:
			_clear_detail()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point := mouse
		if Rect2(Vector2.ZERO,view.size).has_point(point):
			_click(point)
			get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_D: _action()
			KEY_SPACE:
				if active >= 0:
					_action()
			KEY_R: _rotate()
			KEY_F: _flip()
			_: return
		if active >= 0 and event.keycode in [KEY_R,KEY_F]:
			GameAudio.click()
		get_viewport().set_input_as_handled()

func _close() -> void:
	closed.emit()


func _preview_cells(data: Result) -> Array[Vector2i]:
	var cells := data.cells()
	for i in cells.size():
		if not state.allowed(cells[i]):
			cells[i] = NONE
	return cells

func _update_health() -> void:
	if state.boss_enraged and not rage_shown:
		rage_shown = true
		_banner("魔王狂怒 · 攻击 +2",Frame.ROSE)
	view.sync_territory(state,local_side)
	_refresh_altars()
	_refresh_sites()
	minimap.queue_redraw()
	for side in 2:
		for slot in state.rules.capacity:
			var idx := side*state.rules.capacity+slot
			var deployed: bool = state.summoned[side].has(slot)
			var alive := false
			for fighter: Result in state.units.values():
				if fighter.team == side and fighter.slot == slot and fighter.hp > 0:
					alive = true
					marks[idx].text = "%d/%d" % [fighter.hp,fighter.max_hp]
					break
			if not alive:
				marks[idx].text = "死亡" if deployed else "未出场"
			faces[idx].modulate = Color.WHITE if alive else Color("70676b" if deployed else "938a82")
			marks[idx].add_theme_color_override("font_color",Frame.JADE if alive else (Frame.ROSE if deployed else UI.PAPER))
	for unit: Result in state.units.values():
		if view.fighters.has(unit.anchor):
			view.fighters[unit.anchor].set_health(unit.hp,unit.max_hp,unit.team)
	view.status_layer.refresh(state,view.fighters)
	for i in 2:
		core_labels[i].text = ("我方" if i==local_side else "敌方")+("·驻防" if state.guarded(i) else "核心")
		if state.opening_ward and i != state.first_team and not state.guarded(i):
			core_labels[i].text = ("我方" if i==local_side else "敌方")+"·盾6"
		if room:
			var tag := " · 驻防" if state.guarded(i) else (" · 盾6" if state.opening_ward and i != state.first_team else "")
			core_labels[i].text = room.nicknames[i]+tag
			core_labels[i].size.x = 139
			core_labels[i].add_theme_font_size_override("font_size",12 if core_labels[i].text.length()>9 else 16)
			hp_labels[i].position.x = core_labels[i].position.x+139
			hp_labels[i].size.x = 70
			hp_labels[i].add_theme_font_size_override("font_size",16)
		var danger := state.health[i] <= 10
		hp_labels[i].add_theme_color_override("font_color",Frame.ROSE if danger else UI.PAPER)
		life_globes[i].set_shader_parameter("amount",clampf(float(state.health[i])/state.rules.hp,0.,1.))
		hp_labels[i].text = ("! " if danger else "")+"%d / %d" % [state.health[i],state.rules.hp]
	frame.queue_redraw()

func _action_hud() -> void:
	for group in [results]:
		for node in group:
			node.hide()
	roll_button.disabled = busy or state.team != local_side
	roll_button.text = "结束回合   D" if state.team == local_side else "对手行动中"
	progress.text = "全队移动点  %d" % state.movement_points
	if state.phase == MatchState.Phase.FINISHED:
		turn_hint.text = "对局结束"
		_speed(1)
		if not result_shown:
			result_shown = true
			if profile and not room:
				payout = profile.finish(difficulty,state.winner)
			GameAudio.finish_match(MatchState.DRAW if state.winner==MatchState.DRAW else int(state.winner!=local_side))
			_dialog("result")
		return
	if state.team != local_side:
		caption.text = "对手正在行动"
		return
	if selected_unit:
		_show_result(selected_unit,false)
		progress.text = "可移动  %d 格" % state.movement_left(selected_unit)
		caption.text = "普攻 × %d" % selected_unit.attacks_left()
		if state.rules.enabled(4):
			caption.text += "    ·    施法 × %d" % selected_unit.casts_left()
	else:
		_seal("我方行动","点击己方怪兽查看可行动范围")
		var ready_count := 0
		for unit: Result in state.units.values():
			if state.can_act(unit):
				ready_count += 1
		progress.text = "全队移动点  %d   ·   可行动怪兽  %d" % [state.movement_points,ready_count]
		if ready_count == 0:
			caption.text = "互动中可发动再行动" if state.replays else "当前没有可行动的怪兽  ·  按 D 结束回合"
			return
		if state.deploying():
			caption.text = "己方半场"
			return
		caption.text = "单体移动上限  %d" % MatchState.UNIT_MOVE_CAP

func _deselect() -> void:
	if intended_move!=NONE:
		view.stop_trial(true)
		intended_move = NONE
	selected_unit = null
	view.show_net([])
	_clear_detail()

func _select_fighter(unit: Result) -> void:
	_deselect()
	selected_unit = unit
	var routes := state.paths(unit)
	view.show_actions(unit.anchor,routes,state.movement_left(unit),state.targets(unit,unit.anchor),state.attack_radius(unit,unit.anchor))
	for pos: Vector2i in routes:
		if pos!=unit.anchor:
			view.actions.prices[pos] = state.route_cost(unit,routes[pos])
			var land := state.landing(unit,routes[pos])
			if land != pos:
				view.actions.paths[pos] = routes[pos]+[land]
	_refresh()
	_inspect(unit.anchor,true)
	view.marker.hide()

func _preview_move(cell: Vector2i) -> void:
	if not view.actions.paths.has(cell):
		caption.text = "无法到达，请选择蓝色道路或红色准星"
		return
	var end: Vector2i = view.actions.paths[cell].back()
	detail.show_control(selected_unit,end,state.land_at(end),view.actions.prices[cell])
	_show_tile(view.actions.paths[cell].back())
	intended_move = cell
	view.actions.preview_move(cell,state.units)
	view.trial_walk(selected_unit.anchor,view.actions.paths[cell])
	roll_button.text = "确认移动   D"
	for button in tactic_buttons:
		button.disabled = true
	var cost: int = view.actions.prices[cell]
	progress.text = "预计消耗 %d 点  ·  剩余 %d 格" % [cost,state.movement_left(selected_unit)-cost]
	caption.text = "再点落点或按空格确认  ·  右键撤回"
	_update_guide()

func _cancel_move() -> void:
	if intended_move!=NONE:
		_select_fighter(selected_unit)

func _confirm_move() -> void:
	if intended_move==NONE or busy or state.team!=local_side:
		return
	var actor := selected_unit
	var destination := intended_move
	if not state.paths(actor).has(destination):
		_cancel_move()
		return
	intended_move = NONE
	_clear_detail()
	view.stop_trial(false)
	view.show_net([])
	var moved := await _move(actor,destination)
	if sync.pending:
		return
	_select_fighter(actor)
	if moved:
		if state.pickup_note:
			caption.text = state.pickup_note+"  ·  详情见怪兽栏"
		elif actor.terrain:
			caption.text = "%s  ·  %s  ·  %s" % [actor.title,Result.TERRAIN[actor.terrain].title,Result.Land.preview(actor.terrain,actor.monster)]

func _action_click(cell: Vector2i) -> void:
	if intended_move!=NONE:
		if cell==intended_move or cell==view.trial_end:
			await _confirm_move()
		return
	if not state.field.has_point(cell):
		return
	if selected_unit:
		var actor := selected_unit
		if cell in state.targets(actor,actor.anchor):
			_deselect()
			await _attack(actor,cell)
			if sync.pending:
				return
			if state.can_act(actor):
				_select_fighter(actor)
			elif state.winner < 0:
				_refresh()
			return
		if cell == state.cores[1-state.team] and not state.can_hit_core(actor):
			caption.text = "敌方有驻防，先击败核心周围的守军。焚城天赋可以直击核心。"
			return
		if cell == actor.anchor:
			_deselect()
			_refresh()
			return
		if not state.units.has(cell):
			_preview_move(cell)
			return
	var fighter: Result = state.units.get(cell)
	if fighter and state.can_act(fighter):
		GameAudio.click()
		_select_fighter(fighter)
		return
	_deselect()
	_refresh()
	_inspect(cell,true)
	if fighter and fighter.team == local_side:
		caption.text = "本轮攻击次数已用完"

func _move(unit: Result, cell: Vector2i) -> bool:
	var origin := unit.anchor
	var claims: int = state.altar_count[unit.team]
	var drops := {}
	for pos in view.pieces:
		drops[pos] = state.drop_at(pos)
	if room:
		if busy or cell == origin or not state.paths(unit).has(cell):
			return false
		if sync.command(self,["move",origin,cell]):
			return false
	var before_hp := unit.hp
	var path := state.move(unit,cell,true)
	if path.is_empty():
		return false
	busy = true
	view.show_net([])
	_refresh()
	caption.text = "%s 前进 %d 格" % [unit.title,path.size()]
	_follow_opponent(origin,path.back())
	await view.walk(origin,path)
	if state.altar_count[unit.team]>claims:
		altar_pieces[unit.anchor].collect(state.rules.altars[unit.anchor].effect)
		tile_focus = NONE
	if not state.encounters.last.is_empty():
		_refresh_sites()
		encounter_panel = EncounterPanel.new()
		UI.place(hud,encounter_panel,Rect2(0,0,1920,1080))
		await encounter_panel.present(state,unit,unit.team==local_side)
		encounter_panel = null
	for pos in path:
		if drops.get(pos) and not state.loot.has(pos):
			GameAudio.cue("equip" if drops[pos].kind == "道具" else "absorb")
			if drops[pos].key in ["reset","again"]:
				view.status_layer.flash(view.fighters[unit.anchor],"magic")
			view.consume(pos,unit.team)
	if unit.anchor!=cell:
		view.status_layer.flash(view.fighters[unit.anchor],"speed")
	if path.any(func(pos): return state.cost(unit,pos)>1):
		view.status_layer.flash(view.fighters[unit.anchor],"loss")
	if before_hp>unit.hp:
		view.status_layer.flash(view.fighters[unit.anchor],"burn")
	view.fighters[unit.anchor].show_gear(unit.gear)
	_update_health()
	busy = false
	return true

func _attack(unit: Result, cell: Vector2i) -> void:
	if room:
		if busy or cell not in state.targets(unit,unit.anchor):
			return
		if sync.request(self,["attack",unit.anchor,cell]):
			return
	var victim: Result = state.units.get(cell)
	var before := unit.hp+unit.shield
	var line := (cell-unit.anchor).sign()
	var behind: Result = state.units.get(cell+line)
	var rear_hp := behind.hp+behind.shield if behind else 0
	_show_result(unit,false)
	var damage := state.strike(unit,cell)
	if damage == 0 and not victim:
		return
	if room and local_side==0:
		sync.command(self,["attack",unit.anchor,cell])
	busy = true
	roll_button.disabled = true
	var target_name: String = victim.title if victim else "核心"
	caption.text = "%s 攻击%s，造成 %d 点伤害" % [unit.title,target_name,damage]
	if victim:
		caption.text += "  ·  属性倍率 ×%s" % unit.multiplier(victim)
	if state.winner < 0:
		GameAudio.battle_phase(state.round_no,mini(state.health[0],state.health[1]),true)
	_follow_opponent(unit.anchor,cell)
	view.combat_camera(unit.anchor,true,cell)
	await view.motion.finished
	await view.hit(unit,cell,victim,damage,false,state.winner >= 0 and unit.hp > 0)
	view.status_layer.refresh(state,view.fighters)
	if victim and victim.hp > 0:
		view.fighters[cell].show_gear(victim.gear)
	if behind and rear_hp>behind.hp+behind.shield:
		view._impact(behind.anchor,Catalog.ALL[unit.monster].element,rear_hp-behind.hp-behind.shield,1.0,false,false,behind.hp==0)
	if victim and victim.bonus("mirror") and before>unit.hp+unit.shield+maxi(0,state.last_counter):
		view._impact(unit.anchor,Catalog.ALL[victim.monster].element,before-unit.hp-unit.shield-maxi(0,state.last_counter),1.0,false,false,unit.hp==0)
	if victim and victim.hp > 0 and state.last_counter>=0:
		caption.text = "%s 反击%s，造成 %d 点伤害" % [victim.title,unit.title,state.last_counter]
		if unit.hp == 0:
			caption.text += "  ·  "+unit.title+" 退场"
		_show_result(victim,false)
		await get_tree().create_timer(0.18,false).timeout
		await view.hit(victim,unit.anchor,unit,state.last_counter,true,state.winner >= 0)
		_show_result(unit,false)
	for pos: Vector2i in view.fighters.keys():
		if not state.units.has(pos):
			view.fighters[pos].queue_free()
			view.fighters.erase(pos)
			view.uncover(pos)
		else:
			view.fighters[pos].show_gear(state.units[pos].gear)
	_update_health()
	view.combat_camera(unit.anchor,false)
	await view.motion.finished
	busy = false
	if state.winner >= 0:
		_refresh()

func _after_player_roll() -> void:
	state.begin_actions()
	_refresh()

func _lineup(side: int) -> Array[int]:
	if room:
		var entries: Array[int] = []
		entries.assign(room.parties[side])
		return entries
	return party if side==0 else bot.party

func _check_opener() -> void:
	if room:
		return
	if state.round_no == 1:
		state.avoid_previous_opener(party if state.team == local_side else bot.party,
			openers.get_value("first",str(state.team),""))

# Keep the player's orientation and return to their last map position after spectating.
func _frame_turn() -> void:
	if state.team != local_side:
		local_camera = Vector2(view.pan.x,view.pan.z)
		view.center_on(state.cores[state.team])
	else:
		view.pan_by(local_camera-Vector2(view.pan.x,view.pan.z))
	_set_scroll_cursor(Vector2.ZERO)

func _follow_opponent(cell: Vector2i, destination := NONE) -> void:
	if state.team == local_side or minimap.dragging:
		return
	if not state.field.has_point(cell):
		cell = destination
	if not state.field.has_point(cell):
		return
	if not state.field.has_point(destination):
		destination = cell
	# Keep consecutive nearby rolls and steps in the same shot.
	var safe := Rect2(view.size*0.25,view.size*0.5)
	var start := view._point(cell)
	var finish := view._point(destination)
	if safe.has_point(view.camera.unproject_position(start)) and safe.has_point(view.camera.unproject_position(finish)):
		return
	var focus := start.lerp(finish,0.5)
	if absf(start.z-finish.z) > view.overview-2 or absf(start.x-finish.x) > view.overview*view.size.x/view.size.y-2:
		focus = finish
	var offset := focus-view.pan
	view.pan_by(Vector2(offset.x,offset.z))
	if detail.visible:
		if pinned:
			_place_detail()
		else:
			_clear_detail()

func _handoff() -> void:
	_clear_detail()
	state.next_turn()
	state.snapshot_zone()
	if not room and state.reward_open() and state.team!=local_side:
		bot.equip(state)
	if state.field_event:
		if view.tiles.has(state.collapsed):
			view.tiles[state.collapsed].queue_free()
			view.tiles.erase(state.collapsed)
		view.sync_land(state)
	if state.winner < 0:
		_frame_turn()
		GameAudio.battle_phase(state.round_no,mini(state.health[0],state.health[1]))
	_check_opener()
	for fighter: Result in state.units.values():
		if fighter.team == state.team:
			view.fighters[fighter.anchor].show_gear(fighter.gear)

func _end_player_turn() -> void:
	if intended_move!=NONE:
		return
	if room:
		sync.end_turn(self)
		return
	if state.team != local_side or state.winner >= 0 or busy:
		return
	_deselect()
	_handoff()
	_speed(GameAudio.ai_speed)
	_banner("对手回合",Frame.ROSE)
	throw_origin.rotation.y = PI
	picks = bot.choose(state)
	if state.valid_picks(picks):
		await _auto_roll()
		while active >= 0:
			var die := state.batch[active]
			bot.orient(state,die)
			_follow_opponent(die.anchor)
			progress.text = "对手正在展开第 %d 颗骰子" % (active+1)
			await get_tree().create_timer(0.30,false).timeout
			await _expand()
	state.begin_actions()
	_refresh()
	while state.winner < 0:
		var tactical := bot.tactic(state)
		if not tactical.is_empty():
			await _execute(tactical)
			continue
		var order := bot.order(state)
		if order.is_empty():
			break
		var unit: Result = order.unit
		if unit.anchor != order.destination:
			var moved := await _move(unit,order.destination)
			if not moved:
				break
		if order.has("target"):
			await _attack(unit,order.target)
		await get_tree().create_timer(0.20,false).timeout
	if state.winner >= 0:
		return
	_speed(1)
	_handoff()
	if state.winner >= 0:
		_refresh()
		return
	_banner(state.field_event if state.field_event else "我方回合",Frame.JADE)
	throw_origin.rotation.y = 0.0
	view.deployment(state.deploying())
	begin_roll_turn()

func _manual() -> void:
	if busy or hand.held or (state.team != local_side and state.winner < 0 and not room):
		caption.text = "请在己方操作时打开游戏说明"
		return
	var manual := Rulebook.new()
	if state.phase == MatchState.Phase.ACTION:
		manual.index = 3 if selected_unit else 2
	elif state.phase==MatchState.Phase.UNFOLD:
		manual.index = 1
	if state.rules.level:
		manual.for_stage(state.rules)
	add_child(manual)

func _toggle_guide() -> void:
	coaching = not coaching
	var prefs := ConfigFile.new()
	prefs.set_value("tutorial","enabled",coaching)
	if prefs.save(GUIDE_FILE) != OK:
		push_warning("无法保存对战引导设置")
	_update_guide()

func _tip(heading: String, message: String) -> void:
	coach_title.text = heading
	coach_text.text = message

var guide_cell := NONE

# Recompute on action changes, not on every frame of the spotlight animation.
func _guide_early_action() -> void:
	if not selected_unit:
		for actor: Result in state.units.values():
			if not state.can_act(actor):
				continue
			if not state.targets(actor,actor.anchor).is_empty():
				guide_cell = actor.anchor
				_tip("已有目标","点击金框中的我方怪兽，再看红色准星。可以直接攻击。")
				return
			if guide_cell==NONE and state.paths(actor).size()>1:
				guide_cell = actor.anchor
		if guide_cell!=NONE:
			_tip("选择怪兽","点击金框中的我方怪兽，蓝格表示能走到的位置。")
		elif state.replays:
			_tip("再行动","点击底部互动按钮，让已经行动的队友再次行动。")
		else:
			_tip("结束回合","当前没有可走或可攻击的目标。按 D 结束回合，下轮继续铺路。")
		return
	var actor := selected_unit
	var core: Vector2i = state.cores[1-local_side]
	var best := -INF
	var message := ""
	for target: Vector2i in view.actions.targets:
		var hit := state.forecast(actor,actor.anchor,target)
		var score := float(hit.hit-hit.counter)
		if target==core and hit.hit>=state.health[1-local_side]:
			score += 100
		if score<=best:
			continue
		best = score
		guide_cell = target
		if target==core:
			message = "点击敌方核心可造成 %d 点伤害。核心生命归零即获胜。" % hit.hit
		else:
			var ratio := actor.multiplier(state.units[target])
			var relation := "属性克制 ×2" if ratio>1 else ("被克制 ×0.5" if ratio<1 else "普通攻击")
			message = "%s，预计造成 %d 点伤害。" % [relation,hit.hit]
			message += "预计受到 %d 点反击，留意剩余生命。" % hit.counter if hit.counter else "这次不会被反击。"
	if guide_cell!=NONE:
		_tip("点击红色准星",message)
		return
	var goal := core
	if not state.can_hit_core(actor):
		for guard: Result in state.units.values():
			if guard.team!=local_side and guard.anchor.distance_squared_to(core)<=2:
				goal = guard.anchor
				break
	var heading := "向敌方核心推进"
	message = "点击金框蓝格试走，右键可以撤回。"
	for cell: Vector2i in view.actions.paths:
		var end: Vector2i = view.actions.paths[cell].back()
		var score := -float(MatchState.distance(end,goal))
		if state.can_claim(end):
			score += 30
		if not state.targets(actor,end).is_empty():
			score += 60
		if score>best:
			best = score
			guide_cell = cell
	if guide_cell==NONE:
		_tip("本次行动结束","右键取消选择，换一只怪兽。按 D 结束回合。" if state.rules.capacity>1 else "按 D 结束回合，下轮用普通骰继续铺路。")
		return
	var landing: Vector2i = view.actions.paths[guide_cell].back()
	if state.can_claim(landing):
		heading = "争夺祭坛"
		message = "试走到金框处，确认停留可领取%s。双方共享冷却。" % Result.Buffs.ALL[state.rules.altars[landing].effect].title
	elif not state.targets(actor,landing).is_empty():
		heading = "移动后可以攻击"
		message = "点击金框蓝格试走。确认后，点击红色准星攻击。"
	elif goal!=core:
		heading = "先接近守军"
		message = "敌人守在核心旁，先击败守军。点击金框蓝格试走。"
	elif MatchState.distance(landing,goal)>=MatchState.distance(actor.anchor,goal):
		guide_cell = NONE
		heading = "前路未通"
		message = "可以按 D 结束回合。下轮把普通骰展开到道路前方。"
	_tip(heading,message)

func _layout_guide() -> void:
	tutorial.position.y = 298 if minimap.visible else 77
	var showing_tile := tile_detail.visible or (detail.visible and not detail.stats.visible)
	tutorial.visible = coaching and not drawer.visible and not (minimap.visible and showing_tile)

func _update_guide() -> void:
	guide_cell = NONE
	_layout_guide()
	guide_toggle.text = "引导"
	guide_toggle.modulate = Color.WHITE if coaching else Color("a6998b")
	guide_toggle.tooltip_text = "关闭引导" if coaching else "开启引导"
	if not coaching:
		_tip("操作提示","悬停查看棋子，点击固定详情。右键取消，F1 查看游戏说明。")
	elif state.phase == MatchState.Phase.FINISHED:
		_tip("对局结束","下一局可在出战准备时调整阵容。")
	elif state.team != local_side:
		_tip("对手行动中","观察敌方铺路方向，保护我方核心。对手行动结束后轮到你。")
	elif state.phase == MatchState.Phase.ACTION:
		if intended_move!=NONE:
			_tip("确认移动","再点一次落点确认，右键撤回。左侧显示落点的攻防变化。")
		elif state.rules.level in [1,2,3]:
			_guide_early_action()
		elif selected_unit:
			if not view.actions.targets.is_empty():
				_tip("05   攻击目标","悬停准星查看伤害和反击，点击攻击。" if state.rules.enabled(2) else "悬停准星看克制和伤害。木克岩，伤害翻倍。本关没有反击。")
			elif selected_unit.attacked and not state.skills(selected_unit).is_empty():
				_tip("05   还能施法","普攻已用，点击技能查看可用招式。每项技能独立冷却。")
			elif not view.actions.paths.is_empty():
				_tip("04   沿蓝格移动","点击蓝格试走，右键撤回。再点落点或按空格确认后，才扣点并拾取。")
			else:
				_tip("05   结束行动","右键取消后换一只，或按 D 结束回合。")
		else:
			for unit: Result in state.units.values():
				if state.can_act(unit):
					_tip("04   选择怪兽","普攻和施法每轮各一次，可自由安排顺序。按 D 换手。" if state.rules.enabled(4) else "点我方怪兽，沿蓝格移动。红色准星表示可以攻击。")
					return
			_tip("05   结束行动","没有可行动的怪兽，按 D 交给对手。")
	elif state.phase == MatchState.Phase.ROLL:
		_tip("01   自动投掷","骰子停稳后收入下方骰槽。怪兽骰召唤，普通骰提供移动点。")
	elif state.phase==MatchState.Phase.UNFOLD and busy:
		_tip("03   正在展开","展开完毕后揭晓内容。两颗骰子处理完就能行动。")
	elif active>=0:
		var monster := state.batch[active].monster>=0
		_tip("02   召唤怪兽" if monster else "03   连接道路",("紫框是召唤中心。" if monster else "绿色新增，金色夺取，蓝色重叠，红线无效。")+"在青格选中心，左键或空格展开。滚轮旋转，F 镜像，Tab 换骰。范围按回合开始时的友军或空场核心 3 格计算。")
	elif state.phase==MatchState.Phase.UNFOLD:
		_tip("选择骰子","点击下方骰槽或按 Tab 继续。右键只取消预览。")
	else:
		_tip("回合准备","选择装备后自动投掷。")

func _speed(factor: int) -> void:
	Engine.time_scale = factor
	Engine.physics_ticks_per_second = normal_ticks*factor

func _exit_tree() -> void:
	_set_scroll_cursor(Vector2.ZERO)
	_speed(1)

func pause_match() -> void:
	if result_shown or get_tree().paused:
		return
	hand.held = false
	_dialog("pause")

func _dialog(mode: String) -> void:
	var dialog := Dialog.new()
	dialog.mode = mode
	dialog.state = state
	dialog.online = room != null
	if room:
		dialog.nicknames = room.nicknames.duplicate()
	dialog.local_side = local_side
	dialog.level = difficulty
	dialog.payout = payout
	dialog.chosen.connect(_dialog_choice)
	add_child(dialog)

func _dialog_choice(action: String) -> void:
	match action:
		"leave": _close()
		"restart": restart.emit()
		"resume":
			if not room and state.team != local_side:
				_speed(GameAudio.ai_speed)

func _banner(message: String, color: Color) -> void:
	GameAudio.accent("ready" if state.team == local_side else "enemy")
	var bar := UI.panel(hud,Rect2(738,426,444,92),Frame.SHADOW,color,12,2)
	UI.label(bar,Rect2(0,0,444,92),message,34,color,true)
	var tween := bar.create_tween()
	tween.tween_interval(0.36)
	tween.tween_property(bar,"modulate:a",0.0,0.19)
	tween.tween_callback(bar.queue_free)

func _summon(unit: Result) -> void:
	var entry: Dictionary = Catalog.ALL[unit.monster]
	var rank := 3 if entry.tier == "王牌" else (2 if entry.tier == "精英" else 1)
	view.summon_flash(unit.anchor,entry)
	var piece: Node3D = view.fighters[unit.anchor]
	var home := piece.position
	if unit.title=="深渊魔王":
		piece.animate("Attack",0.65)
		piece.position.y += 1.6
		piece.rotation.y = -TAU
		piece.create_tween().tween_property(piece,"rotation:y",0.,0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	piece.position.y += 0.6
	var fall := piece.create_tween()
	fall.tween_property(piece,"position",home,0.35).set_trans(Tween.TRANS_BOUNCE)
	if rank == 3:
		GameAudio.accent("ace")
		var card := UI.panel(hud,Rect2(758,252,404,520),Frame.SHADOW,Frame.GOLD,4,6)
		UI.label(card,Rect2(0,22,404,54),"深渊开启" if unit.title=="深渊魔王" else "王牌降临",28,Frame.GOLD,true)
		UI.picture(card,Rect2(32,80,340,322),unit.artwork())
		UI.label(card,Rect2(0,410,404,72),unit.title,40,UI.PAPER,true)
		card.pivot_offset = card.size*0.5
		card.scale = Vector2.ONE*0.70
		var tween := card.create_tween()
		tween.tween_property(card,"scale",Vector2.ONE,0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_interval(0.65)
		tween.tween_property(card,"modulate:a",0.0,0.18)
		await tween.finished
		card.queue_free()
	else:
		GameAudio.cue("summon" if rank == 2 else "reveal",1.08 if rank == 2 else 0.92)
		await get_tree().create_timer(0.22+rank*0.17,false).timeout

func intro() -> void:
	GameAudio.accent("versus")
	busy = true
	_refresh()
	var band := UI.panel(hud,Rect2(0,318,1920,444),Frame.SHADOW,Frame.BRASS,0,0)
	UI.label(band,Rect2(805,105,310,230),"VS",108,Frame.GOLD,true)
	if room:
		var result := "我方 %s   ·   好友 %s" % [Room.HANDS[room.guesses[local_side]],Room.HANDS[room.guesses[1-local_side]]]
		UI.label(band,Rect2(757,308,406,49),result,21,UI.PAPER,true)
		UI.label(band,Rect2(757,360,406,55),"我方先手" if local_side==room.first_team else "好友先手",30,Frame.GOLD,true)
	for side in 2:
		var x := 70+side*1040
		var lineup := _lineup(side)
		UI.label(band,Rect2(x,42,740,60),(room.nicknames[side] if room else ("我方阵容" if side == local_side else ("无限挑战" if difficulty==5 else Dialog.LEVELS[difficulty])+"对手"))+("  ·  "+Tactics.PLANS[state.plans[side]][0] if state.plans[side] else "")+("  ·  先手" if room and side==state.first_team else ""),30,Frame.JADE if not side else Frame.ROSE,true)
		for i in lineup.size():
			var entry: Dictionary = Catalog.ALL[lineup[i]]
			UI.picture(band,Rect2(x+186+i*186+93*(2-lineup.size()),120,180,180),Catalog.portrait(entry))
			UI.label(band,Rect2(x+186+i*186+93*(2-lineup.size()),322,180,50),"深渊魔王" if state.rules.level==5 and side==1 and i==0 else entry.title,22,UI.PAPER,true)
	band.modulate.a = 0.0
	var tween := band.create_tween()
	tween.tween_property(band,"modulate:a",1.0,0.2)
	tween.tween_interval(1.3)
	tween.tween_property(band,"modulate:a",0.0,0.24)
	await tween.finished
	band.queue_free()
	busy = false
	begin_roll_turn()

func _tactical_ui() -> void:
	for i in 4:
		var b := _button(Rect2(648+166*i,894,112,112),"",_open_tactic.bind(i))
		tactic_buttons.append(b)
		var pic := UI.picture(b,Rect2(11,11,90,90),Art.icon(i))
		pic.stretch_mode = TextureRect.STRETCH_SCALE
		var badge := UI.label(b,Rect2(0,7,111,26),"",18,Color.WHITE,true)
		badge.add_theme_constant_override("outline_size",6)
		badge.add_theme_color_override("font_outline_color",Color("100908"))
		badge_labels.append(badge)
		var legend := UI.label(b,Rect2(0,79,112,31),["技能","被动策略","互动","回城"][i],18,Frame.GOLD,true)
		legend.add_theme_constant_override("outline_size",6)
		legend.add_theme_color_override("font_outline_color",Frame.SHADOW)
	if state.rules.level:
		var rule_button := _button(Rect2(left_x,77,info_width,47),"无限挑战    F1" if state.rules.level==6 else "第 %d 关  ·  %s    F1" % [state.rules.level,state.rules.title()],_manual,false,18)
		rule_button.tooltip_text = state.rules.text()
	drawer.state = state
	drawer.picked.connect(_execute)
	drawer.cancelled.connect(_close_drawer)
	drawer.focus.connect(view.show_net)
	var blocker := Control.new()
	UI.place(hud,blocker,Rect2(0,0,1920,1080))
	blocker.hide()
	UI.place(hud,drawer,Rect2(right_x,75,390,930))
	# The drawer owns the right rail until it closes. Preserve pinned cards and
	# the left-hand monster stats while navigating skill and target pages.
	var covered: Array[Detail] = []
	drawer.visibility_changed.connect(func():
		blocker.visible = drawer.visible
		if drawer.visible:
			for card in [tile_detail,detail]:
				if card.visible and not card.stats.visible:
					covered.append(card)
					card.hide()
		else:
			for card in covered:
				card.show()
			covered.clear()
		_layout_guide()
	)
	drawer.scale = Vector2.ONE*(info_width/390.0)

func _refresh_tactics() -> void:
	var plan: Array = Tactics.PLANS.get(strategy,["","","",0])
	for button in tactic_buttons:
		button.visible = state.rules.enabled(state.rules.BUTTONS[tactic_buttons.find(button)]) and state.team == local_side and state.phase == MatchState.Phase.ACTION
		button.disabled = busy
	var home := tactic_buttons[3]
	home.accessibility_name = "选择怪兽后回城"
	home.disabled = true
	home.tooltip_text = "返回核心周围八格，结束行动。独立冷却 3 轮。"
	if selected_unit:
		home.accessibility_name = "回城  ·  冷却 %d 轮" % selected_unit.home_cooldown if selected_unit.home_cooldown else "回城  ·  选择落点"
		home.disabled = busy or selected_unit.home_cooldown>0 or selected_unit.attacks_used>0 or selected_unit.cast_this_turn or selected_unit.sealed_skill or selected_unit.rooted
	var skill := tactic_buttons[0]
	skill.accessibility_name = "选择怪兽后使用技能"
	skill.disabled = true
	skill.tooltip_text = ""
	if selected_unit:
		skill.accessibility_name = "独立冷却  ·  就绪 %d / 3" % selected_unit.cooldowns.count(0)
		skill.tooltip_text = Tactics.skill_text(selected_unit.key)
		skill.disabled = busy
	tactic_buttons[1].accessibility_name = plan[0]+" · 被动"
	tactic_buttons[1].tooltip_text = Tactics.describe(strategy,state.synergies[local_side]) if strategy in Tactics.PLANS else ""
	tactic_buttons[2].visible = tactic_buttons[2].visible and (state.replays>0 or not state.exchanges.is_empty() or not state.orders("gate").is_empty())
	tactic_buttons[2].accessibility_name = "地格互动"
	var actions := tactic_buttons.filter(func(b): return b.visible)
	for i in actions.size():
		actions[i].position.x = 904+(i-(actions.size()-1)*0.5)*155
	var badges := ["","","",""]
	if selected_unit:
		if selected_unit.sealed_skill:
			badges[0] = "封印"
		elif selected_unit.extra_cast:
			badges[0] = "龙魂"
		elif selected_unit.cast_this_turn:
			badges[0] = "已施法"
		else:
			badges[0] = "%d/3" % selected_unit.cooldowns.count(0)
		if selected_unit.home_cooldown:
			badges[3] = "%d 轮" % selected_unit.home_cooldown
	if state.replays or state.exchanges:
		badges[2] = "再行动" if state.replays else "替换"
	for i in 4:
		var b := tactic_buttons[i]
		badge_labels[i].text = badges[i]
		b.modulate = Color("948986") if b.disabled else Color.WHITE
		b.tooltip_text = b.accessibility_name + ("\n"+b.tooltip_text if i!=2 else "")

func _open_tactic(index: int) -> void:
	if not state.rules.enabled(state.rules.BUTTONS[index]):
		return
	if intended_move!=NONE or busy or state.team != local_side or state.phase != MatchState.Phase.ACTION:
		return
	match index:
		0:
			if selected_unit:
				drawer.skill(selected_unit)
		1: drawer.orders(strategy)
		2: drawer.commands()
		3:
			if selected_unit:
				drawer.home(selected_unit)

func _close_drawer() -> void:
	drawer.hide()
	view.show_net([])
	if selected_unit:
		_select_fighter(selected_unit)
	else:
		_refresh()

func _execute(choice: Dictionary) -> void:
	drawer.hide()
	if room:
		if busy or state.winner>=0 or state.phase!=MatchState.Phase.ACTION:
			return
		if state.phase==MatchState.Phase.ACTION:
			var source_unit: Result = state.units.get(choice.cell)
			var choices := state.skills(source_unit) if choice.code=="skill" else state.orders(choice.code)
			if choice not in choices or sync.request(self,sync.action(choice)):
				return
	var actor := selected_unit
	_deselect()
	var source: Result = state.units.get(choice.cell)
	var before := {}
	for unit: Result in state.units.values():
		before[unit] = [unit.anchor,unit.hp+unit.shield]
	var core_hp := state.health[1-state.team]
	var is_skill: bool = choice.code == "skill"
	var ok := state.cast(choice) if is_skill else state.issue(choice)
	if not ok:
		_refresh()
		return
	if room and local_side==0:
		sync.command(self,sync.action(choice))
	_follow_opponent(choice.cell,choice.dest)
	busy = true
	if state.winner < 0:
		_refresh()
	var label: String
	if is_skill:
		label = source.title+" · "+Tactics.spec(source.key,choice.index)[0]
	elif choice.code=="home":
		label = source.title+" · 回城"
	else:
		label = Tactics.COMMANDS[choice.code][0]
	caption.text = ("我方" if state.team == local_side else "对手")+"发动 "+label
	_banner(label,Frame.JADE if state.team == local_side else Frame.ROSE)
	if is_skill and not state.hit_events.is_empty():
		# A single impact for the strongest target of an area attack, then the riposte.
		var impacts := {}
		for event in state.hit_events:
			var side := int(event.counter)
			if not impacts.has(side) or impacts[side].damage<event.damage:
				impacts[side] = event
		var sounds := create_tween()
		for event in impacts.values():
			sounds.tween_callback(GameAudio.launch_attack.bind(event.element))
			sounds.tween_interval(0.15)
			sounds.tween_callback(GameAudio.damage_cue.bind(event.damage))
			sounds.tween_interval(0.16)
	else:
		GameAudio.accent("summon" if is_skill else "ready")
	if choice.code=="home" and not view.tiles.has(choice.dest):
		view.settle({choice.dest:false},null,"空白","",state.team)
	if choice.code == "road":
		view.settle({choice.cell:false,choice.dest:false},null,"空白","",state.team)
	if choice.code=="swap":
		view.consume(choice.dest,state.team)
		GameAudio.cue("absorb")
	if source:
		if is_skill and view.fighters.has(choice.cell):
			view.fighters[choice.cell].animate("Attack")
		view.magic(choice.cell,Catalog.ALL[source.monster].element,2)
	var element: String = Catalog.ALL[source.monster].element if source else "雷"
	var fighting := false
	for unit: Result in before:
		var old: Vector2i = before[unit][0]
		if old != unit.anchor:
			var path: Array[Vector2i] = [unit.anchor]
			await view.walk(old,path,element if choice.code in ["gate","home"] else "")
		var lost: int = before[unit][1]-unit.hp-unit.shield
		if lost<0 and view.fighters.has(unit.anchor) and unit.shield==0:
			view.status_layer.flash(view.fighters[unit.anchor],"heal")
		if lost > 0:
			if view.fighters.has(unit.anchor) and unit != source:
				view.fighters[unit.anchor].animate("Hit")
			fighting = true
			view._impact(unit.anchor,element,lost,1.0,unit == source and unit.key != "fuse_imp",false,unit.hp == 0)
		if unit.hp <= 0:
			var piece: Node3D = view.fighters[unit.anchor]
			view.fighters.erase(unit.anchor)
			var fade := piece.create_tween()
			fade.tween_property(piece,"scale",Vector3.ONE*0.01,0.25)
			fade.tween_callback(piece.queue_free)
			view.uncover(unit.anchor)
		else:
			view.fighters[unit.anchor].show_gear(unit.gear)
	if core_hp > state.health[1-state.team]:
		view._impact(state.cores[1-state.team],element,core_hp-state.health[1-state.team],1.0,false,false,state.winner>=0)
		fighting = true
	if fighting:
		GameAudio.battle_phase(state.round_no,mini(state.health[0],state.health[1]),true)
	_update_health()
	await get_tree().create_timer(0.72,false).timeout
	busy = false
	if state.team == local_side and state.can_act(actor):
		_select_fighter(actor)
	else:
		_refresh()

func _show_step() -> void:
	if not coaching or busy or reward_panel or encounter_panel or state.team!=local_side or state.phase==MatchState.Phase.FINISHED or drawer.visible:
		return
	var rect := roll_button.get_rect()
	if intended_move!=NONE:
		rect = Rect2(_screen_point(view.trial_end)-Vector2(48,48),Vector2(96,96))
	elif state.phase==MatchState.Phase.UNFOLD:
		if active<0 or state.batch[active].anchor==NONE:
			rect = results[maxi(active,0)].get_rect()
		else:
			rect = Rect2(_screen_point(state.batch[active].anchor)-Vector2(48,48),Vector2(96,96))
	elif state.phase==MatchState.Phase.ACTION:
		if state.rules.level in [1,2,3]:
			if guide_cell!=NONE:
				var extent := view.actions.pitch*0.5 if selected_unit else 36.0
				rect = Rect2(_screen_point(guide_cell)-Vector2.ONE*extent,Vector2.ONE*extent*2)
			elif state.replays:
				return
		elif not selected_unit:
			for unit: Result in state.units.values():
				if state.can_act(unit):
					rect = Rect2(_screen_point(unit.anchor)-Vector2(48,48),Vector2(96,96))
					break
		elif not view.actions.targets.is_empty() or not view.actions.paths.is_empty():
			return
	else:
		return
	if not view.full_board and not Rect2(view.position,view.size).has_point(rect.get_center()) and rect!=roll_button.get_rect() and state.phase!=MatchState.Phase.UNFOLD:
		return
	var pulse := sin(Time.get_ticks_msec()*.005)
	spotlight.draw_rect(rect.grow(4.+pulse*3.),Color("ffd878"),false,3.,true)
	var tip := Vector2(rect.get_center().x,rect.position.y-12.+pulse*4.)
	spotlight.draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(-13,-16),tip+Vector2(13,-16)]),Color("ffd878"))

const Gothic = preload("res://shared/ui/gothic.gd")
var reward_panel: Panel
const AltarPiece = preload("res://features/board/altar_piece.gd")
var altar_pieces := {}
var rage_shown := false

func _offer_reward() -> void:
	if reward_panel:
		return
	_clear_detail()
	_refresh()
	reward_panel = Gothic.panel(hud,Rect2(0,0,1920,1080),Color("09070ac7"),Color.TRANSPARENT,0,0)
	reward_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	Gothic.label(reward_panel,Rect2(400,141,1120,75),"第 %d 轮    ·    选择一件装备" % state.round_no,36,Frame.GOLD,true)
	var equip_hint := "点击怪兽名字装备或预留    ·    每只最多两件，持续到退场"
	if state.rules.level==2 and state.round_no==2 and coaching:
		equip_hint = "先选一件装备，再点卡片下的怪兽名字。建议优先给已上场的怪兽，预留的装备会在登场时生效。"
	Gothic.label(reward_panel,Rect2(400,216,1120,54),equip_hint,20,PALE,true)
	for i in 3:
		var id: String = state.rules.offers[state.round_no][i]
		var box := Gothic.panel(reward_panel,Rect2(370+i*401,303,376,486),Gothic.PAPER,Frame.GOLD,12,2)
		Gothic.picture(box,Rect2(121,28,134,134),Icons.icon(id,Frame.GOLD))
		Gothic.label(box,Rect2(15,170,346,54),Result.Items.ALL[id].title,29,Frame.GOLD,true)
		var effect := Gothic.label(box,Rect2(25,225,326,83),"",21,Color.WHITE,true)
		effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		effect.text = Result.Items.description(id)
		for slot in party.size():
			var tag: String = Catalog.ALL[party[slot]].title
			if not state.summoned[state.team].has(slot):
				tag += "  ·  预留"
			var button := Gothic.button(box,Rect2(25,307+slot*57,326,51),tag,_accept_reward.bind(i,slot),true,21)
			button.disabled = not state.reward_target(slot)
			if button.disabled:
				button.text += "  ·  不可用"
	Gothic.button(reward_panel,Rect2(825,840,270,65),"跳过本轮",_accept_reward.bind(-1,0))

func _accept_reward(index: int, slot: int) -> bool:
	if not state.reward_open() or index not in [-1,0,1,2] or (index!=-1 and not state.reward_target(slot)):
		return false
	if room and sync.command(self,["equip",index,slot]):
		return true
	if not state.equip_reward(index,slot):
		return false
	if reward_panel:
		reward_panel.hide()
		reward_panel.queue_free()
		reward_panel = null
	for unit: Result in state.units.values():
		if unit.team==state.team:
			view.fighters[unit.anchor].show_gear(unit.gear)
	begin_roll_turn()
	return true

func _refresh_altars() -> void:
	for cell: Vector2i in state.rules.altars:
		if not altar_pieces.has(cell):
			var model := AltarPiece.new()
			model.cell = cell
			model.board = view
			view.table.add_child(model)
			model.position = view._point(cell,0.18)
			altar_pieces[cell] = model
		altar_pieces[cell].update_status(state.rules.altars[cell],state.round_no)

const EncounterPanel = preload("res://features/board/encounter_panel.gd")
var encounter_panel: EncounterPanel
var event_badges := {}

func _refresh_sites() -> void:
	for cell in event_badges.keys():
		if cell not in state.encounters.sites:
			event_badges[cell].queue_free()
			event_badges.erase(cell)
	for cell in state.encounters.sites:
		if cell in event_badges:
			continue
		var badge := UI.panel(hud,Rect2(_screen_point(cell)-Vector2(23,23),Vector2(46,46)),Frame.SHADOW,Frame.GOLD,9,2)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.picture(badge,Rect2(4,4,38,38),Icons.icon(state.encounters.sites[cell],Frame.GOLD))
		var mark := UI.label(badge,Rect2(31,-10,24,31),"!",23,Frame.GOLD,true)
		mark.add_theme_constant_override("outline_size",6)
		mark.add_theme_color_override("font_outline_color",Color.BLACK)
		event_badges[cell] = badge
