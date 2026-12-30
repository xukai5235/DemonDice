extends RefCounted

const UI = preload("res://shared/ui/gothic.gd")
const Items = preload("res://content/items/catalog.gd")
const Buffs = preload("res://content/buffs/catalog.gd")
const Monsters = preload("res://content/monsters/catalog.gd")

static func render(panel: Panel, id: String, open_item: Callable) -> void:
	var buff: Dictionary = Buffs.ALL[id]
	var sources := Items.sources(id)
	var example: String = "棋盘增益 · %s　%s" % [Buffs.duration_label(id),buff.effect]
	_paragraph(panel,190,80,example,UI.INK)
	_paragraph(panel,266,70,buff.hint,UI.MUTED)
	UI.label(panel,Rect2(30,338,432,35),Buffs.timing(id),19,UI.TEAL)
	_paragraph(panel,383,82,Buffs.STACKING,UI.MUTED)
	for entry in Monsters.ALL:
		if entry.id == buff.partner:
			UI.picture(panel,Rect2(28,464,57,57),Monsters.portrait(entry))
			UI.label(panel,Rect2(98,463,365,58),"推荐搭配    %s · %s" % [entry.title,entry.role],20)
			break
	UI.label(panel,Rect2(30,528,436,38),"普通骰展开获得" if sources.is_empty() else "普通骰展开获得   ·   关联道具",19,UI.TEAL)
	for i in sources.size():
		var source := sources[i]
		var item: Dictionary = Items.ALL[source]
		var title := "%s     +%d%s     常驻" % [item.title,item.amount,buff.unit]
		UI.button(panel,Rect2(30,570+i*minf(57,171.0/sources.size()),434,minf(46,171.0/sources.size()-3)),title,open_item.bind(source),false,17 if sources.size()>3 else 19)

static func _paragraph(panel: Panel, y: int, h: int, content: String, color: Color) -> void:
	var l := UI.label(panel,Rect2(30,y,434,h),"",20,color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = content
