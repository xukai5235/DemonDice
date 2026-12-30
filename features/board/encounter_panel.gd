extends ColorRect

const UI = preload("res://shared/ui/gothic.gd")
const Art = preload("res://features/board/hud_art.gd")
const Icons = preload("res://shared/ui/effect_icons.gd")
const Items = preload("res://content/items/catalog.gd")
const Frame = preload("res://features/board/table_frame.gd")
var button: Button
var outcome: Label

func present(state, unit, interactive: bool) -> void:
	var result: Dictionary = state.encounters.last
	var count: int = state.encounters.dice_count
	color = Color("080610c9")
	mouse_filter = Control.MOUSE_FILTER_STOP
	var event: Dictionary = Items.EVENTS[result.id]
	var box := UI.panel(self,Rect2(526,182,868,716),Frame.SHADOW,Frame.BRASS,10)
	Art.metal(box,Rect2(0,0,868,716),Frame.SHADOW,false,true)
	UI.picture(box,Rect2(60,38,100,100),Icons.icon(result.id,Frame.GOLD))
	UI.label(box,Rect2(180,35,620,56),event.site,34,Frame.GOLD)
	UI.label(box,Rect2(181,94,640,39),unit.title+"   ·   "+unit.TERRAIN[unit.terrain].title+"   /   奖励   "+Items.ALL[result.id].title,21,Frame.JADE)
	var story := UI.label(box,Rect2(67,151,735,92),"",24,Color.WHITE)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.text = event.story
	for i in 4:
		UI.picture(box,Rect2(98+i*175,257,52,52),Icons.icon(["blades","shield","bow","boots"][i],Frame.GOLD))
		UI.label(box,Rect2(163+i*175,253,84,58),str(result.stats[i]),30,Color.WHITE)
	UI.label(box,Rect2(35,322,798,50),"%d 颗普通骰点数合计小于 %d 即成功" % [count,result.threshold],23,Frame.GOLD,true)
	var dice: Array[TextureRect] = []
	for i in count:
		var face := UI.picture(box,Rect2(434-49*count+98*i+9,388,80,80),Art.die(1))
		face.pivot_offset = Vector2(40,40)
		face.modulate.a = .22
		dice.append(face)
	outcome = UI.label(box,Rect2(54,480,760,100),"",21,UI.MUTED,true)
	outcome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outcome.text = ("装备已满，成功后将自动替换，优先保留组合组件。\n" if not unit.has_slot("道具") else "")+event.text
	button = UI.button(box,Rect2(244,595,380,76),"投掷判定",func(): pass,true,25)
	button.visible = interactive
	if interactive:
		button.grab_focus()
		await button.pressed
	else:
		await get_tree().create_timer(1.2,false).timeout
	state.encounters.roll(unit,state.round_no)
	result = state.encounters.last
	button.disabled = true
	button.text = "判定中"
	GameAudio.cue("shake")
	for tick in 14:
		for i in dice.size():
			var remaining := 10+i-tick
			var face := dice[i]
			face.modulate.a = 1
			face.rotation = maxf(0,remaining)*.38
			face.texture = Art.die(result.rolls[i] if remaining<=0 else (tick*5+i*3)%6+1)
			if remaining==0:
				GameAudio.cue("stone_clack")
		await get_tree().create_timer(.06,false).timeout
	var report := "%d ≥ %d   ·   判定失败" % [result.total,result.threshold]
	if result.success:
		GameAudio.cue("equip")
		report = "%d < %d   ·   %s%s" % [result.total,result.threshold,"已持有" if result.get("repeated",false) else "获得",Items.ALL[result.id].title]
		if result.replaced:
			report += "   ·   替换"+result.replaced
		if result.paired:
			report += "   ·   组合激活"
	outcome.text = report+"\n"+event.text
	outcome.add_theme_color_override("font_color",Frame.JADE if result.success else Frame.ROSE)
	button.text = "继续行动"
	button.disabled = false
	if interactive:
		button.grab_focus()
		await button.pressed
	else:
		await get_tree().create_timer(1.45,false).timeout
	hide()
	queue_free()
