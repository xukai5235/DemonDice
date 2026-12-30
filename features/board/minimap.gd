extends Control

const Board = preload("res://features/board/board_view.gd")
const Rules = preload("res://features/battle/duel_state.gd")
const Frame = preload("res://features/board/table_frame.gd")
const SIDES := [Color("46f1ef"),Color("ff6356")]
const INK := Color("0d0c12")
const BORDER := 10.0
const PITCH := 14.0
const WIDTH := Board.GRID.x*PITCH
const HEIGHT := Board.GRID.y*PITCH
const EXTENT := Vector2(WIDTH,HEIGHT)+Vector2.ONE*BORDER*2
const MAP := Rect2(BORDER,BORDER,WIDTH,HEIGHT)
var view: Board
var state: Rules
var dragging := false
var grab_offset := Vector2.ZERO
var press_at := Vector2.ZERO
var moved := false
var last_pan := Vector3.INF
var last_zoom := -1.0

func _ready() -> void:
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	clip_contents = true
	accessibility_name = "战场小地图，点击定位，拖动视野框，V 显示或隐藏"

func _process(_delta: float) -> void:
	if visible and (last_pan != view.aim or last_zoom != view.zoom):
		last_pan = view.aim
		last_zoom = view.zoom
		queue_redraw()

func pitch() -> float:
	return WIDTH/view.grid.x

func marker(cell: Vector2i) -> Vector2:
	return MAP.get_center()+(Vector2(cell)-view.origin_cell)*view.perspective*pitch()

func frame_center() -> Vector2:
	return MAP.get_center()+Vector2(view.pan.x,view.pan.z)*pitch()

func frame_rect() -> Rect2:
	var extent := Vector2(view.stage.size)*view.overview/view.stage.size.y*pitch()
	return Rect2(frame_center()-extent*0.5,extent).intersection(MAP)

func _jump(point: Vector2) -> void:
	var target := (point-MAP.get_center())/pitch()
	view.pan_by(target-Vector2(view.pan.x,view.pan.z))
	queue_redraw()

# Board actions also use _input. Consume map gestures before any board hit testing.
func navigate(event: InputEventMouse) -> bool:
	var point := get_global_transform_with_canvas().affine_inverse()*event.position
	if not dragging and not Rect2(Vector2.ZERO,size).has_point(point):
		return false
	if view.zoom > 0.0:
		dragging = false
		return true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging = true
			press_at = point
			moved = false
			var frame := frame_rect()
			grab_offset = point-frame_center() if frame.has_point(point) else Vector2.ZERO
			if not frame.has_point(point):
				_jump(point)
		elif dragging:
			dragging = false
			_jump(point-grab_offset if moved else point)
	elif dragging and event is InputEventMouseMotion:
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			dragging = false
			return true
		moved = moved or point.distance_squared_to(press_at) > 9
		if moved:
			_jump(point-grab_offset)
	return true

func _diamond(at: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at+Vector2.UP*radius,at+Vector2.RIGHT*radius,
		at+Vector2.DOWN*radius,at+Vector2.LEFT*radius]),color)

func _draw() -> void:
	var outer := Rect2(Vector2.ZERO,size)
	draw_rect(outer,INK)
	draw_rect(outer.grow(-2),Frame.BRASS,false,2)
	draw_rect(outer.grow(-5),Frame.SEA,false,3)
	draw_rect(MAP.grow(1),Frame.GOLD,false,1)
	draw_rect(MAP,Color("23232a"))
	for i in view.grid.y-1:
		var d := (i+1)*pitch()
		var line := Color("414048") if (i+1)%5==0 else Color("303039")
		if i+1<view.grid.x:
			draw_line(MAP.position+Vector2(d,0),MAP.position+Vector2(d,HEIGHT),line)
		draw_line(MAP.position+Vector2(0,d),MAP.position+Vector2(WIDTH,d),line)
	var local_side := int(view.perspective<0)
	for cell: Vector2i in state.occupied:
		var land := state.land_at(cell)
		var tint: Color = Board.Land.ALL[land].tint if land else view.tile_tints.get(cell,Frame.BRASS)
		if cell in state.territory.owners:
			var shade: Color = SIDES[int(state.territory.owners[cell]!=local_side)]
			draw_rect(Rect2(marker(cell)-Vector2.ONE*6,Vector2.ONE*12),shade)
		draw_rect(Rect2(marker(cell)-Vector2.ONE*5,Vector2.ONE*10),tint)
	if state.deploying():
		draw_rect(Rect2(BORDER,EXTENT.y/2-pitch()/2,WIDTH,pitch()),Color("d9ac632e"))
		draw_dashed_line(Vector2(BORDER,EXTENT.y/2),Vector2(BORDER+WIDTH,EXTENT.y/2),Frame.GOLD,1.5,6)
	for cell: Vector2i in state.rules.altars:
		_diamond(marker(cell),4.5,Frame.GOLD if state.can_claim(cell) else Frame.BRASS)
	for cell: Vector2i in state.loot:
		_diamond(marker(cell),4.0,Color("f7bc43") if state.loot[cell].kind=="道具" else Color("df98ff"))
	for side in 2:
		var core := marker(state.cores[side])
		_diamond(core,10,INK)
		_diamond(core,8,Frame.GOLD)
		_diamond(core,6,SIDES[int(side!=local_side)])
	for cell: Vector2i in state.units:
		draw_circle(marker(cell),5.5,INK)
		draw_circle(marker(cell),4,SIDES[int(state.units[cell].team!=local_side)])
	var outline := PackedVector2Array()
	if view.zoom == 0:
		var frame := frame_rect()
		outline = PackedVector2Array([frame.position,Vector2(frame.end.x,frame.position.y),frame.end,Vector2(frame.position.x,frame.end.y)])
	else:
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			var screen: Vector2 = corner*Vector2(view.stage.size)
			var ray := view.camera.project_ray_normal(screen)
			var origin := view.camera.project_ray_origin(screen)
			var p := origin+ray*((0.15-origin.y)/ray.y)
			outline.append(MAP.get_center()+Vector2(p.x,p.z)*pitch())
	draw_colored_polygon(outline,Color(1,0.94,0.72,0.07))
	outline.append(outline[0])
	draw_polyline(outline,INK,4.0,true)
	draw_polyline(outline,Color("fff4cd"),2.0,true)
	for corner in outline:
		draw_rect(Rect2(corner-Vector2.ONE*2,Vector2.ONE*4),Color.WHITE)
