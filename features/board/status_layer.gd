extends Node2D

const Status = preload("res://features/board/unit_status.gd")
const Piece = preload("res://features/board/table_piece.gd")
const COLORS := {
	"power":Color("ff6f51"),"guard":Color("ffce63"),"reach":Color("55ccff"),
	"speed":Color("57e7d8"),"heal":Color("57f797"),"mist":Color("c7d6f4"),
	"magic":Color("cc9aff"),"root":Color("e4b0f7"),"seal":Color("f299d7"),
	"loss":Color("c18bff"),"burn":Color("ff4357"),"hazard":Color("f9af64")
}
const INK := Color("100e19")
var camera: Camera3D
var statuses := {}
var visible_icons := {}
var pulses := {}
var clock := 0.0
var zoom := 0.0
var trial_piece: Piece
var last_draw := -1.0

func refresh(state, fighters: Dictionary) -> void:
	# Movement commits before the piece is re-keyed at its destination.
	for cell in state.units:
		if not fighters.has(cell):
			return
	var current := {}
	visible_icons.clear()
	for unit in state.units.values():
		var piece: Piece = fighters.get(unit.anchor)
		if unit.hp<=0:
			continue
		var data = Status.read(unit,state.plans[unit.team],state.nearby_healing(unit))
		var old: Dictionary = statuses.get(piece,{})
		for key in data.effects:
			for source in data.effects[key]:
				if source not in old.get(key,[]):
					flash(piece,key)
					break
		piece.sync_status(data.effects)
		if not data.effects.is_empty():
			current[piece] = data.effects
			visible_icons[piece] = data.icons()
	statuses = current
	queue_redraw()

func flash(piece: Piece, key: String) -> void:
	if not pulses.has(piece):
		pulses[piece] = {}
	pulses[piece][key] = clock

func _process(delta: float) -> void:
	clock += delta
	if statuses.is_empty() and pulses.is_empty():
		return
	for piece in pulses.keys():
		var times: Dictionary = pulses[piece]
		for key in times.keys():
			if clock-times[key]>.82:
				times.erase(key)
		if not is_instance_valid(piece) or times.is_empty():
			pulses.erase(piece)
	if zoom>0. or clock-last_draw>=.032 or pulses.is_empty() and statuses.is_empty():
		last_draw = clock
		queue_redraw()

func _draw() -> void:
	if not camera:
		return
	var viewport_size := get_viewport_rect().size
	var pitch := viewport_size.y/camera.size
	var visible_area := Rect2(Vector2.ZERO,viewport_size).grow(pitch)
	var active := statuses.duplicate()
	for piece in pulses:
		if not active.has(piece):
			active[piece] = {}
	for piece in active:
		if not is_instance_valid(piece) or piece==trial_piece or not piece.is_visible_in_tree() or not piece.health_bar or piece.shown_hp<=0:
			continue
		var center := camera.unproject_position(piece.global_position+Vector3.UP*.88)
		if not visible_area.has_point(center):
			continue
		var effects: Dictionary = active[piece]
		var flashes: Dictionary = pulses.get(piece,{})
		var shown: Array = visible_icons.get(piece,[])
		var phase := clock+float(piece.get_instance_id()%97)*.13
		var strength := lerpf(.36,.85,zoom)
		for key in effects:
			_ambient(key,center,pitch,phase,strength)
		var index := 0
		for key in flashes:
			var t := (clock-float(flashes[key]))/.82
			var ink := Color(COLORS[key],.88*(1.-t))
			var r := pitch*(.23+.35*(1.-pow(1.-t,3.)))
			var arc := TAU/flashes.size()
			var a := index*arc+phase
			draw_arc(center,r,a,a+arc-.14,40,ink,2.6,true)
			for j in 7:
				var dir := Vector2.from_angle(a+arc*j/7.)
				var p := center+dir*(r+pitch*.09*sin(t*PI))
				draw_line(p,p+dir*9.*(1.-t),ink,2.,true)
			index += 1
		var top := camera.unproject_position(piece.health_bar.global_position)
		var size_px := lerpf(9.5,13.,zoom)
		for i in shown.size():
			var side := -1. if i%2==0 else 1.
			var pos := top+Vector2(side*(pitch*.5-size_px-1.),4.+floorf(i*.5)*(size_px*2.+1.))
			_badge(pos.round(),shown[i],size_px)

func _ambient(key: String, center: Vector2, pitch: float, phase: float, strength: float) -> void:
	var color: Color = COLORS[key]
	if key=="guard":
		strength *= 1.-zoom
		var radius := pitch*(.425+.013*sin(phase*2.))
		draw_circle(center,radius,Color(color,.055*strength))
		for i in 6:
			var a := i*PI/3.+phase*.38
			draw_arc(center,radius,a,a+.83,13,Color(color,strength),2.,true)

	elif key=="mist":
		strength *= 1.-zoom
		for i in 4:
			var wave := PackedVector2Array()
			for j in 25:
				var f := j/24.
				var y := .22-.12*i+.05*sin(f*TAU+phase*1.6+i)
				wave.append(center+Vector2(f-.5,y)*pitch)
			draw_polyline(wave,Color(color,strength*(.34+.13*sin(phase+i))),pitch*.087,true)
			draw_polyline(wave,Color(Color.WHITE,strength*.33),1.4,true)
	elif key=="root":
		for i in 12:
			var a := TAU*i/12.
			var p := center+Vector2(.39*cos(a),.24+.13*sin(a))*pitch
			draw_set_transform(p,.45*sin(a)+.47*(i%2),Vector2(1.5,.84))
			draw_arc(Vector2.ZERO,pitch*.066,0,TAU,12,INK,4.,true)
			draw_arc(Vector2.ZERO,pitch*.066,0,TAU,12,color,2.,true)
		draw_set_transform(Vector2.ZERO)
	elif key=="reach" or key=="speed":
		var t := fposmod(phase*.67,1.)
		var r := pitch*(.28+.28*t)
		var p := center+Vector2.DOWN*pitch*.28*zoom
		draw_set_transform(p,0.,Vector2(1.,1.-.62*zoom))
		draw_arc(Vector2.ZERO,r,0,TAU,60,Color(color,strength*(1.-t)),2.6,true)
		draw_set_transform(Vector2.ZERO)
	else:
		var down := key in Status.NEGATIVE
		var n := 5+roundi(zoom*8.)
		for i in n:
			var t := fposmod(phase*(.56+.11*(i%3))+i*.618,1.)
			var x := (.31+.105*sin(phase*2.+i))*(1. if i%2 else -1.)
			var y := (.43-t*.83)*(-1. if down else 1.)
			var pos := center+Vector2(x,y)*pitch
			var alpha := strength*sin(PI*t)
			var r := 1.8+zoom*1.6
			draw_circle(pos,r*2.2,Color(color,alpha*.22))
			if key=="loss":
				draw_polyline(PackedVector2Array([pos+Vector2(-r,-r),pos,pos+Vector2(r,-r)]),Color(color,alpha),2.,true)
			elif key=="heal":
				draw_line(pos-Vector2.RIGHT*r,pos+Vector2.RIGHT*r,Color(color,alpha),2.,true)
				draw_line(pos-Vector2.DOWN*r,pos+Vector2.DOWN*r,Color(color,alpha),2.,true)
			else:
				draw_line(pos,pos+Vector2.DOWN*r*(2. if down else -2.),Color(color,alpha),r,true)

func _badge(pos: Vector2, key: String, r: float) -> void:
	var c: Color = COLORS[key]
	draw_circle(pos,r+1.,INK,true,-1,true)
	draw_arc(pos,r-.6,0,TAU,24,c,1.6,true)
	draw_set_transform(pos,0.,Vector2.ONE*r/10.)
	match key:
		"power":
			draw_line(Vector2(-5,5),Vector2(5,-5),c,3.,true)
			draw_line(Vector2(-6,-1),Vector2(1,6),c,2.,true)
		"guard":
			draw_colored_polygon(PackedVector2Array([Vector2(-5,-5),Vector2(5,-5),Vector2(4,2),Vector2(0,6),Vector2(-4,2)]),c)
		"heal":
			draw_line(Vector2(-6,0),Vector2(6,0),c,3.)
			draw_line(Vector2(0,-6),Vector2(0,6),c,3.)
		"reach":
			draw_arc(Vector2.ZERO,5.,0,TAU,20,c,1.6,true)
			draw_circle(Vector2.ZERO,2.,c)
		"mist":
			for i in [-3,0,3]:
				draw_line(Vector2(-5,i),Vector2(5,i),c,1.6)
		"root":
			for i in [-2,2]:
				draw_arc(Vector2(i,-i),3.6,0,TAU,12,c,2.,true)
		"seal":
			draw_line(Vector2(-4,-4),Vector2(4,4),c,3.)
			draw_line(Vector2(-4,4),Vector2(4,-4),c,3.)
		"loss","speed":
			var d := 1 if key=="loss" else -1
			draw_line(Vector2(0,-6*d),Vector2(0,5*d),c,2.6)
			draw_polyline(PackedVector2Array([Vector2(-5,0),Vector2(0,5*d),Vector2(5,0)]),c,2.6,true)
		"burn":
			draw_colored_polygon(PackedVector2Array([Vector2(1,-7),Vector2(5,1),Vector2(3,5),Vector2(-3,5),Vector2(-5,1),Vector2(-3,-4),Vector2(-2,0)]),c)
		"hazard":
			draw_line(Vector2(0,-6),Vector2(0,1),c,3.)
			draw_circle(Vector2(0,5),1.6,c)
		_:
			draw_colored_polygon(PackedVector2Array([Vector2(0,-7),Vector2(5,0),Vector2(0,7),Vector2(-5,0)]),c)
	draw_set_transform(Vector2.ZERO)
