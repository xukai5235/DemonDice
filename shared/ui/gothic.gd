extends RefCounted

const Base = preload("res://shared/ui/tabletop.gd")
const INK = Color("e8d9c6")
const TEAL = Color("efc18d")
const PAPER = Color("151315f7")
const LINE = Color("806854")
const WHITE = Color("242023")
const MUTED = Color("c4b4a6")
const TINT = {"火": Color("4b2420"), "水": Color("233744"), "木": Color("2e4035"), "岩": Color("493624"), "雷": Color("3b2f48")}

static func style(fill: Color, edge: Color, radius := 4, depth := 0) -> StyleBoxFlat:
	return Base.style(fill,edge,mini(radius,4),depth)

static func panel(parent: Control, rect: Rect2, fill := WHITE, edge := LINE, radius := 4, depth := 4) -> Panel:
	var p := Base.panel(parent,rect,fill,edge,mini(radius,4),depth)
	if rect.size.x > 600 and rect.size.y > 320:
		var trim := Base.panel(p,Rect2(Vector2(7,7),rect.size-Vector2(14,14)),Color.TRANSPARENT,Color("463a31"),2,0)
		trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func label(parent: Control, rect: Rect2, title: String, px: int, color := INK, centered := false) -> Label:
	return Base.label(parent,rect,title,px,color,centered)

static func place(parent: Control,node: Control,rect: Rect2) -> void:
	Base.place(parent,node,rect)

static func picture(parent: Control,rect: Rect2,texture: Texture2D) -> TextureRect:
	return Base.picture(parent,rect,texture)

static func button(parent: Control, rect: Rect2, title: String, action: Callable, primary := false, px := 24) -> Button:
	var b := Base.button(parent,rect,title,action,primary,px)
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(key,INK if key=="font_color" else Color("fff0cc"))
	b.add_theme_color_override("font_disabled_color",MUTED)
	b.add_theme_stylebox_override("normal",style(Color("70271d") if primary else WHITE,TEAL if primary else LINE))
	b.add_theme_stylebox_override("hover",style(Color("923927") if primary else Color("483332"),TEAL))
	b.add_theme_stylebox_override("pressed",style(Color("461814"),TEAL))
	b.add_theme_stylebox_override("disabled",style(Color("161517"),Color("53483d")))
	b.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,TEAL))
	return b

const TIER = {"王牌":Color("ffce86"),"精英":Color("d5a5e3"),"小怪":Color("96cdbb")}

static func card_list(parent: Control, rect: Rect2, height: int) -> Control:
	return Base.card_list(parent,rect,height)
