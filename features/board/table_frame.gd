extends Node2D

# The side arches and wrought iron trim come from the HUD concept.
const GOLD = Color("e4c79d")
const BRASS = Color("8e7864")
const SEA = Color("403733")
const SHADOW = Color("171518")
const JADE = Color("89d5da")
const ROSE = Color("ef8a79")

var local_side := 0
var max_health := 40.0
var health: Array[int] = [40,40]

func _gem(p: Vector2, r: float, tint: Color) -> void:
	var top := p+Vector2(0,-r)
	var left := p+Vector2(-r*0.67,-r*0.10)
	var right := p+Vector2(r*0.67,-r*0.10)
	var bottom := p+Vector2(0,r)
	var pivot := p+Vector2(0,r*0.22)
	draw_colored_polygon(PackedVector2Array([top,left,pivot]),tint.lightened(0.57))
	draw_colored_polygon(PackedVector2Array([top,right,pivot]),tint)
	draw_colored_polygon(PackedVector2Array([left,pivot,bottom]),tint.darkened(0.12))
	draw_colored_polygon(PackedVector2Array([right,pivot,bottom]),tint.darkened(0.43))
	draw_polyline(PackedVector2Array([top,left,bottom,right,top]),GOLD,1.6,true)

func _piece(rect: Rect2, crop: Rect2) -> void:
	const ATLAS = preload("res://assets/ui/battle_hud_gothic.png")
	var factor := ATLAS.get_size()/Vector2(850,478)
	draw_texture_rect_region(ATLAS,rect,Rect2(crop.position*factor,crop.size*factor))

func _draw() -> void:
	draw_rect(Rect2(0,0,1920,1080),Color("111014"))
	# Only use the cathedral and bridge at the sides of the original HUD painting.
	for side in 2:
		var flank := Rect2(1352*side,64,568,820)
		_piece(flank,Rect2(704*side,33,146,315))
		draw_rect(flank,Color("0808105c"))
	for band in [Rect2(0,0,1920,64),Rect2(0,882,1920,198)]:
		_piece(band,Rect2(717,367,95,26))
		draw_rect(band,Color("0e0b0e8a"))
	for y in [52,873,1058]:
		for x in [0,470,940,1410]:
			_piece(Rect2(x,y,510,24),Rect2(155,456,248,14))
	for x in [545,1620]:
		draw_line(Vector2(x,903),Vector2(x,1053),BRASS,2)
		_gem(Vector2(x,901),7,GOLD)
		_gem(Vector2(x,1055),7,GOLD)
	for side in 2:
		var team := local_side if side==0 else 1-local_side
		var tint := JADE if team==0 else ROSE
		var x := 394 if side==0 else 1326
		draw_rect(Rect2(x,44,200,7),SEA)
		draw_rect(Rect2(x,44,200*health[team]/max_health,7),tint)
		_gem(Vector2(x-16 if side==0 else x+216,30),19,tint)
