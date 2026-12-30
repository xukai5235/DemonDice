extends Control

const OVERVIEW := 10.54

const COLORS = {"火":Color("ff613a"),"水":Color("37cdff"),"木":Color("65ee94"),"岩":Color("ffbf53"),"雷":Color("b795ff")}
const SUMMON_TINT := {"精英":Color("b14aff"),"王牌":Color("ff851c")}
var rarity_flash := false

func reveal(element: String, tier: String, large := false) -> void:
	var rank := 3 if tier=="王牌" else (2 if tier=="精英" else 1)
	play(element,rank,false,large)
	if tier in SUMMON_TINT:
		tint = SUMMON_TINT[tier]
		rarity_flash = true
		if large:
			scale = Vector2.ONE*2.2

var progress := 0.0
var tint: Color
var rings := 0
var slash := false
var burst := false

func play(element: String, tier := 0, melee := false, heavy := false) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint = COLORS.get(element,Color.WHITE)
	rings = tier
	slash = melee
	burst = heavy
	var tween := create_tween()
	tween.tween_method(_advance,0.0,1.0,0.45+0.19*tier+0.19*int(heavy))
	tween.tween_callback(queue_free)

func _advance(value: float) -> void:
	progress = value
	queue_redraw()

func _draw() -> void:
	var t := progress
	var r := (44+12*rings if rings else (175 if burst else 108))*(1.0-pow(1.0-t,3.0))
	if rarity_flash:
		var flash := smoothstep(0.0,0.07,t)*(1.0-smoothstep(0.08,0.56,t))
		for i in 12:
			draw_circle(Vector2.ZERO,(48+6*rings+i*5)*(0.72+t),Color(tint,0.105*flash))
		for i in 10:
			var axis := Vector2.from_angle(i*TAU/10.0+0.25*t)
			var length := (112.0 if i%2==0 else 77.0)*(0.65+t)
			var edge := axis.orthogonal()*6.0
			draw_colored_polygon(PackedVector2Array([-edge,axis*length,edge]),Color(tint.lerp(Color.WHITE,0.45),flash*0.8))
		draw_circle(Vector2.ZERO,19.0,Color(Color.WHITE,flash*0.8))
	var ink := Color(tint,1.0-t)
	draw_circle(Vector2.ZERO,r,Color(tint,0.23*(1-t)))
	draw_arc(Vector2.ZERO,r,0,TAU,64,ink,3,true)
	for layer in rings:
		var pts := PackedVector2Array()
		for j in 7:
			var p := Vector2.RIGHT.rotated(j*PI/3+t*(1 if layer%2 else -1)+layer*0.5)*r*(1-layer*0.18)
			pts.append(p)
			draw_circle(p,3,Color(Color.WHITE,1-t))
		draw_polyline(pts,ink,2,true)
	if slash:
		var tip := Vector2(105,-89)
		draw_line(-tip,tip,ink,25*(1-t),true)
		draw_line(-tip,tip,Color(Color.WHITE,1-t),9*(1-t),true)
	for i in (26 if burst else 14):
		var ray := Vector2.from_angle(i*2.4)
		var pos := ray*r*(1.05+0.22*sin(i*4.0))
		draw_line(pos,pos+ray*(1-t)*(24+i%5),ink,4,true)

# Keep the number alive after the short impact burst, including camera transitions.
static func number(stage: SubViewport, camera: Camera3D, point: Vector3, amount: int, counter: bool) -> Label:
	var label := Label.new()
	label.text = "格挡" if amount==0 else "−%d" % amount
	label.z_index = 30
	label.add_theme_constant_override("outline_size",8)
	label.add_theme_color_override("font_outline_color",Color("300e1a"))
	label.add_theme_color_override("font_color",Color("ff443d") if amount>0 else Color.WHITE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(label)
	label.size = Vector2(140,68)
	var follow := func(t: float):
		var zoom := clampf((OVERVIEW-camera.size)/(OVERVIEW-5.35),0,1)
		var px := roundi(lerpf(30,46,zoom))
		if label.get_theme_font_size("font_size")!=px:
			label.add_theme_font_size_override("font_size",px)
		var screen := camera.unproject_position(point)
		screen.y -= 53.0+zoom*97.0+49.0*t
		if counter:
			screen.x += 12.0
		label.position = screen.clamp(Vector2(50,39),Vector2(stage.size)-Vector2(50,39))-label.size*0.5
	follow.call(0.0)
	var tween := label.create_tween().set_parallel()
	tween.tween_method(follow,0.0,1.0,1.55)
	tween.tween_property(label,"modulate:a",0.0,1.15).set_delay(0.40)
	tween.chain().tween_callback(label.queue_free)
	return label
