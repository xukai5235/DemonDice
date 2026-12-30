extends RefCounted

const Icons = preload("res://shared/ui/effect_icons.gd")
const UI = preload("res://shared/ui/tabletop.gd")
const ATLAS = preload("res://assets/ui/battle_hud_gothic.png")
const GLYPHS = [Rect2(382,377,50,43),Rect2(309,377,50,43),Rect2(),Rect2(455,377,50,43)]

static func icon(index: int) -> Texture2D:
	if index==2:
		return Icons.icon("flag",Color.WHITE)
	var piece := AtlasTexture.new()
	piece.atlas = ATLAS
	var crop: Rect2 = GLYPHS[index]
	var factor := ATLAS.get_size()/Vector2(850,478)
	piece.region = Rect2(crop.position*factor,crop.size*factor)
	piece.filter_clip = true
	return piece

static func metal(parent: Control, rect: Rect2, tint: Color, round_frame := false, recessed := false) -> ShaderMaterial:
	var surface := ColorRect.new()
	surface.name = "Metal"
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://features/board/hud_metal.gdshader")
	mat.set_shader_parameter("extent",rect.size)
	mat.set_shader_parameter("enamel",tint)
	mat.set_shader_parameter("circular",round_frame)
	mat.set_shader_parameter("socket",recessed)
	surface.material = mat
	UI.place(parent,surface,rect)
	if parent is Button:
		surface.show_behind_parent = true
		for key in ["normal","hover","pressed","disabled","focus"]:
			parent.add_theme_stylebox_override(key,StyleBoxEmpty.new())
		parent.mouse_entered.connect(mat.set_shader_parameter.bind("light",0.52))
		parent.mouse_exited.connect(mat.set_shader_parameter.bind("light",0.0))
		parent.focus_entered.connect(mat.set_shader_parameter.bind("light",0.52))
		parent.focus_exited.connect(mat.set_shader_parameter.bind("light",0.0))
	return mat

static func orb(parent: Control, rect: Rect2, tint: Color) -> ShaderMaterial:
	var mat := metal(parent,rect,tint,true)
	mat.set_shader_parameter("glass",true)
	return mat

static var dice_faces := {}

static func die(points: int) -> Texture2D:
	if not dice_faces.has(points):
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"><rect x="3" y="3" width="58" height="58" rx="10" fill="#ead6ae" stroke="#946743" stroke-width="4"/>'
		var dots := []
		if points%2:
			dots.append(Vector2i(32,32))
		if points>=2:
			dots.append_array([Vector2i(16,16),Vector2i(48,48)])
		if points>=4:
			dots.append_array([Vector2i(48,16),Vector2i(16,48)])
		if points==6:
			dots.append_array([Vector2i(16,32),Vector2i(48,32)])
		for pos in dots:
			svg += '<circle cx="%d" cy="%d" r="5.5" fill="#371d17"/>' % [pos.x,pos.y]
		var face := Image.new()
		if face.load_svg_from_string(svg+"</svg>",2.)!=OK:
			return null
		dice_faces[points] = ImageTexture.create_from_image(face)
	return dice_faces[points]

static var scroll_arrows := {}

static func scroll_arrow(direction: Vector2) -> Texture2D:
	if not scroll_arrows.has(direction):
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="44" height="44"><g transform="rotate(%d 22 22)">' % roundi(rad_to_deg(direction.angle()))
		svg += '<path d="M41 22 L16 6 L20 17 L5 17 L9 22 L5 27 L20 27 L16 38 Z" stroke="#160e0b" stroke-width="4" stroke-linejoin="round" fill="#b47536"/>'
		svg += '<path d="M41 22 L16 6 L20 17 L5 17 L9 22 Z" fill="#fff2c4"/>'
		svg += '<path d="M41 22 L16 6 L20 17 L5 17 L9 22 L5 27 L20 27 L16 38 Z" stroke="#ffdf94" stroke-width="1.4" stroke-linejoin="round" fill="none"/>'
		svg += '<path d="M21 22 L26 18 L33 22 L26 26 Z" fill="#bc321c" stroke="#411913" stroke-width="1.5"/></g></svg>'
		var img := Image.new()
		if img.load_svg_from_string(svg) != OK:
			return null
		scroll_arrows[direction] = ImageTexture.create_from_image(img)
	return scroll_arrows[direction]
