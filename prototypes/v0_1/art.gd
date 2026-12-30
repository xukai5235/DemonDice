extends Node2D
const C = preload("res://catalog.gd")
const INK = Color("102036")
const WHITE = Color("f2f7ff")
const FAINT = Color("a0b7cd")
const GOLD = Color("ffda8e")
const TEAM = [Color("51e7ca"),Color("ff837f")]
var font = SystemFont.new()

func _ready():
	font.font_names=["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","PingFang SC"]

func box(r,c,radius=12,border=Color.TRANSPARENT):
	var style = StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(radius)
	style.set_border_width_all(1 if border.a else 0)
	style.border_color=border
	draw_style_box(style,r)

func label(x,y,t,sz=20,col=WHITE,width=-1):
	draw_string(font,Vector2(x,y),str(t),HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT,width,sz,col)

func poly(a,c):
	draw_colored_polygon(PackedVector2Array(a),c)
	draw_polyline(PackedVector2Array(a+[a[0]]),c,1.2,true)

func oval(p,w,h,c):
	var pts = PackedVector2Array()
	for i in 40:
		pts.append(p+Vector2.from_angle(TAU*i/40)*Vector2(w,h))
	draw_colored_polygon(pts,c)

func orb(p,r,c):
	draw_circle(p,r,c.darkened(0.42),true,-1,true)
	for i in 12:
		var t = i/12.0
		draw_circle(p-Vector2(0.16,0.26)*r*t,r*(0.96-t*0.56),c.darkened(0.28).lerp(c.lightened(0.24),t),true,-1,true)

func beast(p,id,scale_factor):
	draw_set_transform(p,0,Vector2.ONE*scale_factor)
	var a = C.BEASTS[id]
	var c = Color(C.COLORS[a[1]])
	oval(Vector2(0,18),26,7,Color("071524aa"))
	for sign_x in [-1,1]:
		var s = sign_x
		var tip = [22,8,17,26,25,22,30,12,27,19][id]*s
		var h = [34,37,39,21,27,36,14,47,8,30][id]
		var edge = GOLD if id in [0,2,3] else c
		if id==7:
			oval(Vector2(tip,-25),7,22,c)
			oval(Vector2(tip,-26),3,15,Color("ffd9dc"))
		elif id==2:
			draw_line(Vector2(s*12,-10),Vector2(tip,-h),edge,5,true)
			draw_line(Vector2(s*14,-24),Vector2(s*25,-31),edge,4,true)
		else:
			poly([Vector2(s*4,-14),Vector2(tip,-h),Vector2(20*s,1)],edge.darkened(0.18))
			poly([Vector2(s*9,-13),Vector2(tip*0.9,-h*0.85),Vector2(s*17,-6)],edge.lightened(0.36))
		orb(Vector2(13*s,13),7,c)
	orb(Vector2(0,-2),21,c)
	oval(Vector2(0,6),16,10,c.lightened(0.68))
	for s in [-1,1]:
		if id==4: orb(Vector2(s*9,-2),9,WHITE)
		oval(Vector2(s*9,-2),3.6,5,INK)
		draw_circle(Vector2(s*9-1,-4),1.3,WHITE)
		oval(Vector2(s*14,5),3,1.6,Color("fa9780"))
	poly([Vector2(-3,4),Vector2(3,4),Vector2(0,7)],GOLD if id==4 else INK)
	if id in [3,8,1]: poly([Vector2(-5,-12),Vector2(0,-23),Vector2(5,-12),Vector2(0,-8)],WHITE)
	draw_set_transform(Vector2.ZERO)

func backdrop():
	for i in 48:
		oval(Vector2(790,405),1210-i*22,900-i*16,Color("091225").lerp(Color("21445a"),i/48.0))
	for i in 105:
		draw_circle(Vector2((i*313)%1600,(i*i*53)%960),1+i%3*0.45,Color("b3eaff44"))
	for rad in [380,392,545]:
		draw_arc(Vector2(800,458),rad,0,TAU,160,Color("8bceff1a"),1.5,true)

func point(p):
	return Vector2(800+(p.x-6)*(55.0+p.y*0.85),156+p.y*49)

func tile(p,col,edge,raised):
	var a = point(p)
	var w = (55+p.y*0.85)*0.47
	var skew = (p.x-6)*0.4
	var pts = [a+Vector2(-w-skew,-22),a+Vector2(w-skew,-22),a+Vector2(w+skew,22),a+Vector2(-w+skew,22)]
	if raised:
		poly([pts[3],pts[2],pts[2]+Vector2(0,8),pts[3]+Vector2(0,8)],col.darkened(0.55))
	poly(pts,col)
	draw_polyline(PackedVector2Array(pts+[pts[0]]),edge,1.7,true)

func castle(p,c):
	oval(p+Vector2(0,7),27,12,INK)
	oval(p+Vector2(0,4),25,11,c)
	oval(p,22,9,c.darkened(0.55))
	poly([p+Vector2(-17,-21),p+Vector2(0,-50),p+Vector2(0,3)],c.lightened(0.45))
	poly([p+Vector2(17,-21),p+Vector2(0,-50),p+Vector2(0,3)],c.darkened(0.25))
	poly([p+Vector2(-17,-21),p+Vector2(0,-50),p+Vector2(2,-15)],WHITE)
