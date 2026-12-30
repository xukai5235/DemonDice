extends Node2D

# Draw above the tabletop so that models and their shadows cannot hide targets.
const BLUE := Color("64ccff")
const RED := Color("ea3448")
const GOLD := Color("ffcd45")
const INK := Color("132c43")
const DIRECTIONS := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const OUT := Vector2i(-1,-1)
var tentative := OUT
var units := {}
var badge := Label.new()
var badge_cell := OUT
var origin := OUT
var hover := OUT
var paths := {}
var prices := {}
var occupied_tiles := {}
var terrain_tiles := {}
var targets: Array[Vector2i] = []
var radius := 0
var board_size := Vector2i.ZERO
var perspective := 1
var pitch := 0.0
var first := Vector2.ZERO

func _ready() -> void:
	add_child(badge)
	badge.hide()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size",19)
	badge.add_theme_constant_override("outline_size",3)
	badge.add_theme_color_override("font_outline_color",Color("100d10"))
	badge.size = Vector2(184,38)

func message(cell: Vector2i, text: String, tint: Color) -> void:
	badge_cell = cell
	var style := StyleBoxFlat.new()
	style.bg_color = Color("171319f7")
	style.border_color = tint.darkened(.18)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	badge.add_theme_stylebox_override("normal",style)
	badge.add_theme_color_override("font_color",tint)
	badge.text = text
	badge.size = Vector2(maxf(238 if tentative!=OUT else 192,badge.get_minimum_size().x+22),40)
	badge.show()
	queue_redraw()

func forecast(cell: Vector2i, hit: int, ratio: float, counter: int) -> void:
	var relation := "克制" if ratio>1. else ("被克制" if ratio<1. else "无克制")
	var tint := Color("ff9382") if ratio>1. else (Color("89ceff") if ratio<1. else Color("fff1cd"))
	var reply := "  ·  反击 %d" % counter if counter>0 else ""
	message(cell,"伤害 %d%s  ·  %s ×%s" % [hit,reply,relation,ratio],tint)

func preview_move(destination: Vector2i, fighters: Dictionary) -> void:
	units = fighters.duplicate()
	units.erase(origin)
	tentative = destination
	hover = destination
	message(paths[destination].back(),"确认移动 %d 点  ·  右键撤回" % prices[destination],GOLD)

func _place_badge() -> void:
	var center := _center(badge_cell)
	var extent := get_viewport_rect().size
	var above := center.y-pitch*.61-badge.size.y
	var below := center.y+pitch*.55
	var x := clampf(center.x-badge.size.x*.5,3.,extent.x-badge.size.x-3.)
	var y := above if above>=3. else below
	if tentative!=OUT and below+badge.size.y<extent.y:
		var upper := Rect2(Vector2(x,above),badge.size).grow(pitch*.42)
		var lower := Rect2(Vector2(x,below),badge.size).grow(pitch*.42)
		var overlap := 0
		for cell: Vector2i in units:
			overlap += int(upper.has_point(_center(cell)))-int(lower.has_point(_center(cell)))
		if overlap>0:
			y = below
	badge.position = Vector2(x,y).round()
	badge.visible = Rect2(Vector2.ZERO,extent).has_point(center)

func clear() -> void:
	units.clear()
	badge.hide()
	badge_cell = OUT
	tentative = OUT
	hide()
	paths.clear()
	prices.clear()
	occupied_tiles.clear()
	terrain_tiles.clear()
	targets.clear()
	hover = OUT

func present(start: Vector2i, routes: Dictionary, points: int, enemies: Array[Vector2i],
		reach: int, count: Vector2i, zero: Vector2, spacing: float, objects: Dictionary = {}, terrain: Dictionary = {}) -> void:
	clear()
	origin = start
	first = zero
	pitch = spacing
	board_size = count
	radius = reach
	targets.assign(enemies)
	for cell: Vector2i in routes:
		if cell != origin and routes[cell].size() <= points:
			paths[cell] = routes[cell]
			if terrain.has(cell):
				terrain_tiles[cell] = true
			if objects.has(cell):
				occupied_tiles[cell] = true
	show()
	queue_redraw()

func focus_cell(cell: Vector2i) -> void:
	if tentative != OUT:
		return
	if hover != cell:
		badge.hide()
		badge_cell = OUT
		hover = cell
		queue_redraw()

func _center(cell: Vector2i) -> Vector2:
	return first+Vector2(cell)*pitch*perspective

func _edge(cell: Vector2i, normal: Vector2i, inset: float, color: Color, width: float, dashed := false) -> void:
	var dir := Vector2(normal)*perspective
	var middle := _center(cell)+dir*(pitch*0.5-inset)
	var half := dir.orthogonal()*(pitch*0.5-inset)
	if dashed:
		draw_dashed_line(middle-half,middle+half,color,width,7.0)
	else:
		draw_line(middle-half,middle+half,color,width)

func _draw() -> void:
	if origin == OUT:
		return
	if badge_cell!=OUT:
		_place_badge()
	if tentative!=OUT:
		_draw_path(paths[tentative])
		_brackets(_center(origin),BLUE)
		_brackets(_center(paths[tentative].back()),GOLD)
		return
	var half := Vector2.ONE*pitch*0.5
	for cell: Vector2i in paths:
		var rect := Rect2(_center(cell)-half,half*2).grow(-1.5)
		if occupied_tiles.has(cell):
			draw_rect(rect.grow(-3),BLUE if cell != hover else INK,false,5.0)
		else:
			var tint := Color("008bf232") if terrain_tiles.has(cell) else Color("008bf285")
			draw_rect(rect,tint if cell != hover else Color("10e5ff88"))
		draw_rect(rect,Color("d2fbff"),false,1.5)
		for dir: Vector2i in DIRECTIONS:
			if not paths.has(cell+dir) and cell+dir != origin:
				_edge(cell,dir,3.0,BLUE,4.0)
	if radius > 0:
		_draw_reach()
	_brackets(_center(origin),GOLD)
	for cell in targets:
		var pos := _center(cell)
		draw_rect(Rect2(pos-half,half*2).grow(-2),Color("ff263137"))
		_brackets(pos,RED)
		var r := pitch*(0.37 if cell == hover else 0.42)
		draw_arc(pos,r,0,TAU,48,Color.WHITE,5.0,true)
		draw_arc(pos,r,0,TAU,48,RED,3.0,true)
		for dir: Vector2i in DIRECTIONS:
			draw_line(pos+Vector2(dir)*(r-8),pos+Vector2(dir)*(r+4),RED,5.0)
	if paths.has(hover):
		_draw_path(paths[hover])

func _draw_reach() -> void:
	# Only outline the outer edges of the Manhattan range. Empty cells never
	# get the reticle reserved for legal targets.
	for y in range(maxi(0,origin.y-radius),mini(board_size.y,origin.y+radius+1)):
		var span := radius-absi(origin.y-y)
		for x in range(maxi(0,origin.x-span),mini(board_size.x,origin.x+span+1)):
			var cell := Vector2i(x,y)
			for dir: Vector2i in DIRECTIONS:
				var d := (cell+dir-origin).abs()
				if d.x+d.y > radius or not Rect2i(Vector2i.ZERO,board_size).has_point(cell+dir):
					_edge(cell,dir,7.0,Color.WHITE,5.0,true)
					_edge(cell,dir,7.0,RED,3.0,true)

func _brackets(pos: Vector2, color: Color) -> void:
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var tip: Vector2 = pos+corner*(pitch*0.5-4)
		var points := PackedVector2Array([tip-Vector2(corner.x*17,0),tip,tip-Vector2(0,corner.y*17)])
		draw_polyline(points,INK,9.0,true)
		draw_polyline(points,color,5.0,true)

func _draw_path(path: Array) -> void:
	var line := PackedVector2Array([_center(origin)])
	for cell: Vector2i in path:
		line.append(_center(cell))
	draw_polyline(line,INK,8.0,true)
	draw_polyline(line,Color.WHITE,4.0,true)
	for i in range(1,line.size()-1):
		draw_circle(line[i],5.0,Color.WHITE)
	if tentative!=OUT:
		return
	var end := line[-1]
	if occupied_tiles.has(hover):
		end += Vector2(0.29,0.29)*pitch
	draw_circle(end,16.0,INK)
	draw_arc(end,16.0,0,TAU,36,Color.WHITE,2.0,true)
	draw_string(ThemeDB.fallback_font,end+Vector2(-16,7),str(prices.get(hover,path.size())),HORIZONTAL_ALIGNMENT_CENTER,32,20,Color.WHITE)
