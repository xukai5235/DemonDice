extends RefCounted

const INK = Color("19364d")
const TEAL = Color("106f70")
const PAPER = Color("fbf6ef")
const LINE = Color("d8c6ae")
const WHITE = Color("fffefb")
const MUTED = Color("536a78")
const TIER = {"王牌": Color("904703"), "精英": Color("72518f"), "小怪": Color("106f70")}
const TINT = {"火": Color("ffe6d9"), "水": Color("dff2ff"), "木": Color("e1f3df"), "岩": Color("f4e9d5"), "雷": Color("eee6fa")}

static func place(parent: Control, node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size
	parent.add_child(node)

static func style(fill: Color, edge: Color, radius := 18, depth := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	if depth > 0:
		s.shadow_color = Color("302c2425")
		s.shadow_offset = Vector2(1,depth)
		s.shadow_size = 2
	return s

static func panel(parent: Control, rect: Rect2, fill := WHITE, edge := LINE, radius := 22, depth := 4) -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", style(fill, edge, radius, depth))
	place(parent,p,rect)
	return p

static func label(parent: Control, rect: Rect2, title: String, px: int, color := INK, centered := false) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.text = title
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centered:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color)
	place(parent,l,rect)
	return l

static func picture(parent: Control, rect: Rect2, texture: Texture2D) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = texture
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	place(parent,pic,rect)
	return pic

static func button(parent: Control, rect: Rect2, title: String, action: Callable, primary := false, px := 24) -> Button:
	var b := Button.new()
	b.text = title
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",px)
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(key,Color.WHITE if primary else INK)
	b.add_theme_stylebox_override("normal",style(TEAL if primary else WHITE,TEAL if primary else LINE,16,4))
	b.add_theme_stylebox_override("hover",style(Color("158484") if primary else Color("e6f8f2"),TEAL,16,4))
	b.add_theme_stylebox_override("pressed",style(Color("0c5657") if primary else Color("d2eee7"),TEAL,16))
	var focus := style(Color.TRANSPARENT,Color("f5a400"),19)
	focus.set_expand_margin_all(3)
	focus.draw_center = false
	b.add_theme_stylebox_override("focus",focus)
	b.pressed.connect(GameAudio.click)
	b.pressed.connect(action)
	place(parent,b,rect)
	return b

static func card_list(parent: Control, rect: Rect2, height: int) -> Control:
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	place(parent,scroll,rect)
	var canvas := Control.new()
	canvas.custom_minimum_size = Vector2(rect.size.x-20,height)
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(canvas)
	return canvas
