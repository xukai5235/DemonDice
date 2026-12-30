extends Control

const COLORS = preload("res://features/board/duel_fx.gd").COLORS
var monster: String
var tint: Color
var t := 0.

func play(entry: Dictionary) -> void:
	monster = entry.id
	tint = COLORS[entry.element]
	mouse_filter = MOUSE_FILTER_IGNORE
	var animation := create_tween()
	animation.tween_method(_advance,0.,1.,1.16)
	animation.tween_callback(queue_free)

func _advance(value: float) -> void:
	t = value
	queue_redraw()

func _draw() -> void:
	var alpha := sin(PI*pow(t,.76))
	var ink := Color(tint,alpha)
	var bright := Color(tint.lightened(.6),alpha)
	var glow := Color(tint,alpha*.17)
	var r := 56.+33.*(1.-pow(1.-t,4.))
	match monster:
		"reef_whale","gem_tortoise","rook_guard":
			draw_circle(Vector2.ZERO,r,glow)
			draw_arc(Vector2.ZERO,r,0,TAU,64,bright,2,true)
			for i in 8:
				var v := Vector2.from_angle(TAU*i/8.+t*.46)
				var center := v*r*.85
				var line := PackedVector2Array()
				for j in 7:
					line.append(center+Vector2.from_angle(j*PI/3.+t)*13.)
				draw_polyline(line,ink,2.,true)
		"grove_stag","thorn_abbey":
			for i in 9:
				var p := Vector2(65.*sin(i*5.+t),91.-fmod(t*168.+18.*i,164.))
				draw_line(p-Vector2(6,0),p+Vector2(6,0),bright,3)
				draw_line(p-Vector2(0,6),p+Vector2(0,6),bright,3)
		"tide_clock","violet_tome","sand_regent":
			for j in 12:
				var v := Vector2.from_angle(TAU*j/12.-t*2.)
				draw_line(v*(r-10.),v*r,bright,3)
			draw_arc(Vector2.ZERO,r+3.,0,TAU,64,ink,2,true)
			for i in 2:
				draw_line(Vector2.ZERO,Vector2.from_angle(-t*TAU*(i+1))*(52.-i*16.),bright,2)
		"briar_hare","thorn_puppet","tide_sprite":
			for j in 3:
				var wave := PackedVector2Array()
				for i in 49:
					var a := i*TAU/48.
					wave.append(Vector2(cos(a)*r,(j-1)*33.+24.*sin(a)+13.*sin(4.*a+t*TAU)))
				draw_polyline(wave,ink,3.,true)
		"bolt_cat","storm_griffin","drum_lancer":
			for j in 3:
				var p := Vector2(-48.+48.*j,-97.)
				for i in 7:
					var q := Vector2(28.*sin(i*4.+j+t*31.)+48.*j-48.,i*28.-72.)
					draw_line(p,q,glow,11.)
					draw_line(p,q,bright,2.)
					p = q
		"stone_rhino","fuse_imp":
			for i in 12:
				var v := Vector2.from_angle(TAU*i/12.)
				draw_line(v*r*.78,v*r*1.2,ink,4.)
				draw_circle(v*r*1.22,4.,bright)
			draw_arc(Vector2.ZERO,r*.87,0,TAU,64,ink,3.)
		_:
			for i in 7:
				var v := Vector2.from_angle(TAU*i/7.+t*3.)
				var p := v*r
				draw_arc(Vector2.ZERO,r,v.angle()-.55,v.angle(),15,ink,3.)
				draw_circle(p,14.,glow)
				draw_circle(p,6.,bright)
