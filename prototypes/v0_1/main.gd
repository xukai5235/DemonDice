extends "res://art.gd"
const Battle = preload("res://battle.gd")
var game
var team = []
var picks = []
var die = -1
var shape = 4
var rotation_steps = 0
var mirror = false
var selected = Battle.NONE
var hover = Battle.NONE
var mouse = Vector2.ZERO
var buttons = []
var busy = false
var report = ""
var retry_ids = []

func button(r,title,action,col=Color("253d56"),fg=WHITE,sz=19):
	var over = r.has_point(mouse)
	box(r,col.lightened(0.12) if over else col,12,WHITE if over else Color("a6cffe33"))
	label(r.position.x,r.get_center().y+sz*0.35,title,sz,fg,r.size.x)
	buttons.append([r,action])

func draft():
	label(0,83,"A E T H E R    /    D I C E",18,GOLD,1600)
	label(0,149,"浮 岛 骰 域",51,WHITE,1600)
	label(0,196,"选取 4 只怪兽装入骰子    ·    同元素地形会强化怪兽",22,FAINT,1600)
	for i in 10:
		var a = C.BEASTS[i]
		var x = 104+i%5*282
		var y = 244+floori(i/5.0)*270
		var c = Color(C.COLORS[a[1]])
		var on = i in team
		var r = Rect2(x,y,264,250)
		button(r,"",toggle_team.bind(i),c.darkened(0.66 if on else 0.81))
		if on:
			draw_rect(r.grow(-5),GOLD,false,2,true)
			label(x+221,y+34,"◆",19,GOLD)
		label(x+19,y+34,a[1],20,c)
		oval(Vector2(x+132,y+91),71,63,Color(c,0.09))
		beast(Vector2(x+132,y+106),i,1.88)
		label(x,y+186,a[0],25,WHITE,264)
		label(x,y+222,"血 %d   攻 %d   防 %d   距 %d"%[a[2],a[3],a[5],a[4]],17,FAINT,264)
	button(Rect2(552,810,496,68),"进入战场    %d / 4"%team.size(),start,GOLD if team.size()==4 else Color("344c64"),INK if team.size()==4 else FAINT,24)
	label(0,921,"击破对方的 40 点核心生命即可获胜",17,FAINT,1600)

func toggle_team(i):
	if i in team: team.erase(i)
	elif team.size()<4: team.append(i)

func start():
	if team.size()!=4: return
	retry_ids.clear()
	game=Battle.new(team)
	picks=[0,1,4]
	die=-1
	selected=Battle.NONE
	report=""
	shape=4
	rotation_steps=0
	mirror=false

func net():
	var result = []
	for d in game.nets[shape]:
		var a = Vector2i(-d.x,d.y) if mirror else d
		for k in rotation_steps: a=Vector2i(-a.y,a.x)
		result.append(a)
	return result

func stage():
	var preview = []
	var valid = false
	if die>=0 and hover!=Battle.NONE:
		valid=game.legal(hover,net())
		for d in net(): preview.append(hover+d)
	var moves = game.reach(selected) if selected in game.units else {}
	for y in 13:
		for x in 13:
			var p = Vector2i(x,y)
			var a = point(p)
			var own = game.tiles.get(p,-1)
			var col = Color("1a3247") if own<0 else TEAM[own].darkened(0.55)
			var edge = Color("2c495e") if own<0 else TEAM[own]
			if p in moves: col=Color("237d93")
			if game.can_hit(selected,p): col=Color("d24757")
			if p in preview:
				col=Color("4bb7a7") if valid else Color("904555")
			if p==hover or p==selected: edge=GOLD
			tile(p,col,edge,own>=0)
			if p in game.land:
				var key = game.land[p]
				var c = Color(C.COLORS[key])
				if p in game.units: draw_circle(a+Vector2(-20,-16),5,c)
				else:
					draw_circle(a,17,Color(c,0.2))
					label(a.x-20,a.y+7,key,18,c,40)
			if p in moves: label(a.x-26,a.y+6,moves[p],15,WHITE,52)
			if p in Battle.BASE: castle(a,TEAM[Battle.BASE.find(p)])
			if p in game.units:
				var u = game.units[p]
				oval(a+Vector2(0,6),26,12,TEAM[u.s])
				beast(a-Vector2(0,8),u.id,0.93)
				box(Rect2(a.x-22,a.y+13,44,6),INK,3)
				box(Rect2(a.x-22,a.y+13,44.0*u.hp/C.BEASTS[u.id][2],6),TEAM[u.s],3)
	for s in 2:
		var y = 799 if s==0 else 40
		label(552,y,("我方" if s==0 else "敌方")+"核心   %d / 40"%game.hp[s],22,TEAM[s],496)
		box(Rect2(610,y+12,380,9),INK,4)
		if game.hp[s]: box(Rect2(610,y+12,9.5*game.hp[s],9),TEAM[s],4)

func dice_panel():
	box(Rect2(24,32,324,894),Color("101f34"))
	label(48,78,"浮岛骰域",28,GOLD)
	label(226,76,"回合 %02d"%game.turn,18,FAINT)
	label(48,125,"怪兽骰   /   展开并召唤",18,FAINT)
	for i in 7:
		var y = 144+i*73+(53 if i>=4 else 0)
		if i==4: label(48,y-20,"普通骰   /   展开道路",18,FAINT)
		var c = Color("8656b4") if i<4 else Color("337ab0")
		var on = i in picks if not game.faces else i==die
		var r = Rect2(44,y,284,62)
		button(r,"",choose.bind(i),c.darkened(0.15 if on else 0.62))
		box(Rect2(55,y+10,42,42),c,9)
		if i<4: beast(Vector2(76,y+35),team[i],0.64)
		else:
			for j in [0,1,2]: draw_circle(Vector2(66+j*10,y+21+j*10),3,WHITE)
		var title = C.BEASTS[team[i]][0] if i<4 else "道路骰 "+str(i-3)
		label(110,y+38,title,19)
		var state = game.faces.get(i,"—") if game.faces else ("已选" if on else "＋")
		if game.built and state=="展开": state="已结算"
		if i in retry_ids and game.reroll_bank: state="重投"
		label(242,y+37,state,17,GOLD if on or state=="展开" else FAINT,76)
	if game.reroll_bank:
		button(Rect2(44,730,284,61),"右键骰子勾选  ·  重投 %d"%retry_ids.size(),retry,Color("384866"),GOLD,17)
	else:
		label(48,747,"两面展开  ·  两面移动  ·  攻击  ·  能量",15,FAINT)
		label(48,781,"每轮基础  +3 移动   +1 攻击",17,FAINT)
	if game.faces:
		button(Rect2(44,821,284,74),"对手行动中" if busy else "结束回合",finish,TEAM[0],INK,23)
	else:
		button(Rect2(44,821,284,74),"投掷    %d / 3"%picks.size(),throw_dice,GOLD if picks.size()==3 else FAINT,INK,23)

func info():
	box(Rect2(1252,32,324,894),Color("101f34"))
	var b = game.bank[0]
	label(1273,78,"移动 %d    攻击 %d    能量 %d"%b,20,TEAM[0])
	label(1273,133,"展开图   %02d / 11"%(shape+1),20,GOLD)
	button(Rect2(1460,102,42,42),"‹",transform_net.bind(-1))
	button(Rect2(1510,102,42,42),"›",transform_net.bind(1))
	var rect = Rect2()
	for d in net(): rect=rect.expand(Vector2(d))
	for d in net():
		var a = Vector2(1414,232)+(Vector2(d)-rect.get_center())*34
		box(Rect2(a-Vector2(15,15),Vector2(30,30)),GOLD if d==Vector2i.ZERO else TEAM[0],6)
	button(Rect2(1272,328,136,44),"旋转  R",transform_net.bind(2))
	button(Rect2(1420,328,136,44),"翻转  F",transform_net.bind(3))
	var p = hover if hover in game.units else selected
	if p in game.units:
		var u = game.units[p]
		var a = C.BEASTS[u.id]
		label(1273,415,"%s   %s   %d/%d"%[a[0],a[1],u.hp,a[2]],20,TEAM[u.s])
		label(1273,452,"攻 %d   距 %d   防 %d"%game.stats(p),18)
		var tags = []
		for key in u.buff: tags.append(key+str(u.buff[key][1]))
		label(1273,483," ".join(tags) if tags else ("待命" if u.hits==0 else "已行动"),16,GOLD)
	else:
		label(1273,416,"金格为出生点",20)
		label(1273,452,"连己方地块，右键取消选择",17,FAINT)
		label(1273,483,"悬停查看地形或怪兽",17,FAINT)
	label(1273,540,"道具   /   每次消耗 1 能量",19,GOLD)
	for j in game.bags[0].size():
		button(Rect2(1272,559+j*53,284,46),C.describe(game.bags[0][j]),item.bind(j),Color("283954"),WHITE,17)
	button(Rect2(1272,850,284,50),"重新选队",reset_game)

func _draw():
	buttons.clear()
	backdrop()
	if game==null:
		draft()
		return
	stage()
	dice_panel()
	info()
	label(352,862,game.note,20,GOLD,896)
	var hint = "点己方怪兽后，点亮蓝格移动、红格攻击    ·    Q / E 切换展开图"
	if hover in game.land: hint=C.LAND[game.land[hover]]
	elif report: hint=report
	label(352,907,hint,18,FAINT,896)
	if game.winner>=0:
		buttons.clear()
		draw_rect(Rect2(0,0,1600,960),Color("060d1dbe"))
		box(Rect2(515,335,570,290),INK)
		label(515,442,"胜 利" if game.winner==0 else "核心已失守",44,GOLD,570)
		button(Rect2(554,511,225,62),"再战一局",start,TEAM[0],INK)
		button(Rect2(822,511,225,62),"重新选队",reset_game)

func reset_game():
	game=null
	team.clear()

func transform_net(k):
	match k:
		2: rotation_steps=(rotation_steps+1)%4
		3: mirror=not mirror
		_: shape=posmod(shape+k,11)

func choose(i):
	if game.faces:
		if not game.built and game.faces.get(i)=="展开":
			die=i
			selected=Battle.NONE
			game.note="金格为出生点，也可点核心旁己方空格补召"
	elif i in picks: picks.erase(i)
	elif picks.size()<3: picks.append(i)

func throw_dice():
	game.roll(picks)
	auto_select()

func retry():
	if not retry_ids: return
	game.reroll(retry_ids)
	retry_ids.clear()
	die=-1
	auto_select()

func auto_select():
	for i in game.faces:
		if game.faces[i]=="展开":
			choose(i)
			break

func item(j):
	if game.faces: game.use_item(j,selected)
	else: game.note="投掷后可使用道具"

func finish():
	busy=true
	retry_ids.clear()
	die=-1
	selected=Battle.NONE
	game.end_turn()
	var before = game.hp[0]
	var count = game.tiles.size()
	await get_tree().create_timer(0.48).timeout
	game.auto_play()
	report="上轮敌方铺路 %d 格   ·   我方核心损失 %d 点生命"%[game.tiles.size()-count,before-game.hp[0]]
	busy=false
	queue_redraw()

func click_cell(p):
	if not game.faces or p==Battle.NONE: return
	if p in game.units and game.units[p].s==0:
		selected=p
		die=-1
		game.note="点亮蓝格移动，红格攻击；新召唤的怪兽下回合可攻击"
	elif die>=0:
		if game.place(die,p,net()):
			die=-1
			if p in game.units: selected=p
	elif selected in game.units:
		if game.move(selected,p): selected=p
		elif not game.hit(selected,p): game.note="目标不在范围内，或行动次数不足"

func _input(event):
	if busy: return
	if event is InputEventMouse:
		mouse=event.position
		hover=Battle.NONE
		var y = roundi((mouse.y-156)/49)
		var x = roundi((mouse.x-800)/(55+y*0.85))+6
		if Rect2i(0,0,13,13).has_point(Vector2i(x,y)): hover=Vector2i(x,y)
		queue_redraw()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT:
			for entry in buttons:
				if entry[0].has_point(mouse):
					entry[1].call()
					buttons.clear()
					return
			if game and game.winner<0: click_cell(hover)
		elif event.button_index==MOUSE_BUTTON_RIGHT:
			if game and game.reroll_bank:
				for i in game.faces:
					if Rect2(44,144+i*73+(53 if i>=4 else 0),284,62).has_point(mouse):
						if i in retry_ids: retry_ids.erase(i)
						else: retry_ids.append(i)
						return
			die=-1
			selected=Battle.NONE
	if game and event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_Q: transform_net(-1)
			KEY_E: transform_net(1)
			KEY_R: transform_net(2)
			KEY_F: transform_net(3)
		queue_redraw()
