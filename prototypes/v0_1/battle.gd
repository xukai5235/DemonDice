extends RefCounted
const C = preload("res://catalog.gd")
const BASE = [Vector2i(6,12),Vector2i(6,0)]
const DIR = [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]
const NONE = Vector2i(-50,-50)
var nets = C.shapes()
var deck
var side = 0
var turn = 1
var hp = [40,40]
var bank = [[0,0,1],[0,0,1]]
var bags = [[0,9,15],[1,10,17]]
var tiles = {}
var land = {}
var units = {}
var faces = {}
var built = false
var dry = [0,0]
var reroll_bank = []
var previous_dry = 0
var winner = -1
var note = "选 3 颗骰子，点击投掷"

func _init(team):
	deck = [team.duplicate(),[0,4,6,7]]
	for s in 2:
		for x in range(-1,2):
			tiles[BASE[s]+Vector2i(x,0)] = s
	for y in range(2,12,2):
		for x in [2,6,10]:
			land[Vector2i(x,y)] = C.COLORS.keys()[(x/2+y/2)%5]

func dist(a,b):
	return absi(a.x-b.x)+absi(a.y-b.y)

func gain(k,n):
	bank[side][k] = mini(9,bank[side][k]+n)

func roll(ids):
	if faces or ids.size()!=3 or winner>=0: return
	reroll_bank=bank[side].duplicate()
	previous_dry=dry[side]
	for i in ids:
		faces[i] = C.FACES.pick_random()
	resolve_roll(ids)

func reroll(ids):
	if not reroll_bank or not ids: return
	for i in ids:
		if i not in faces: return
	bank[side]=reroll_bank.duplicate()
	reroll_bank.clear()
	dry[side]=previous_dry
	for i in ids: faces[i]=C.FACES.pick_random()
	resolve_roll(ids)

func resolve_roll(ids):
	if dry[side]>=2 and "展开" not in faces.values():
		faces[ids[0]] = "展开"
	dry[side] = 0 if "展开" in faces.values() else dry[side]+1
	gain(0,3)
	gain(1,1)
	for i in faces:
		match faces[i]:
			"移动": gain(0,3)
			"攻击": gain(1,2)
			"能量": gain(2,2)
	gain(2,maxi(0,faces.values().count("展开")-1))
	note = "选展开骰，再点棋盘放置" if "展开" in faces.values() else "本轮无展开，可行动或结束回合"

func legal(p,net):
	var linked = false
	for offset in net:
		var q = p+offset
		if tiles.has(q) or not Rect2i(0,0,13,13).has_point(q): return false
		if not linked:
			for d in DIR:
				if tiles.get(q+d)==side:
					linked = true
					break
	return linked

func alive(id):
	for u in units.values():
		if u.s==side and u.id==id: return true
	return false

func spawn(p,id):
	units[p] = {"id":id,"s":side,"hp":C.BEASTS[id][2],"hits":99,"buff":{}}

func place(i,p,net):
	if built or faces.get(i)!="展开" or winner>=0: return false
	var id = deck[side][i] if i<4 else -1
	var summon = id>=0 and not alive(id)
	if legal(p,net):
		for d in net: tiles[p+d]=side
	elif not (summon and tiles.get(p)==side and p not in units and dist(p,BASE[side])==1):
		note = "需连己方领地且不重叠，可在核心旁己方空格单独召唤"
		return false
	if summon: spawn(p,id)
	reroll_bank.clear()
	built = true
	note = "召唤成功，本回合可移动" if summon else "道路已展开"
	return true

func buff(u,key):
	return u.buff.get(key,[0,0])[0]

func terrain(p,key):
	if land.get(p)!=key: return 0
	return 2 if C.BEASTS[units[p].id][1]==key else 1

func stats(p):
	var u = units[p]
	var a = C.BEASTS[u.id]
	return [a[3]+buff(u,"强攻")+(2 if terrain(p,"火")==2 else 0),a[4]+buff(u,"射程")+terrain(p,"岩"),a[5]+buff(u,"铁壁")+[0,1,3][terrain(p,"木")]]

func reach(p):
	var costs = {p:0}
	var queue = [p]
	while queue:
		var a = queue.pop_front()
		if costs[a]>=bank[side][0]: continue
		for d in DIR:
			var b = a+d
			if b in tiles and b not in units and b not in BASE and b not in costs:
				costs[b]=costs[a]+1
				queue.append(b)
	costs.erase(p)
	return costs

func move(p,q):
	if winner>=0 or p not in units or units[p].s!=side: return false
	var cost = reach(p).get(q,0)
	if not cost: return false
	reroll_bank.clear()
	bank[side][0]-=cost
	units[q]=units[p]
	units.erase(p)
	note = "移动 %d 格"%cost
	return true

func can_hit(p,q):
	if winner>=0 or p not in units or units[p].s!=side or bank[side][1]<=0: return false
	if q!=BASE[1-side] and (q not in units or units[q].s==side): return false
	return units[p].hits<1+buff(units[p],"连击") and dist(p,q)<=stats(p)[1]

func hit(p,q):
	if not can_hit(p,q): return false
	reroll_bank.clear()
	var dmg = stats(p)[0]
	units[p].hits+=1
	bank[side][1]-=1
	if q in BASE:
		hp[1-side]=maxi(0,hp[1-side]-dmg)
		if hp[1-side]==0: winner=side
	else:
		dmg=maxi(1,dmg-stats(q)[2])
		units[q].hp-=dmg
		if units[q].hp<=0: units.erase(q)
	note = "%s 造成 %d 点伤害"%[C.BEASTS[units[p].id][0],dmg]
	return true

func heal(u,n):
	u.hp=mini(C.BEASTS[u.id][2],u.hp+n)

func use_item(slot,p):
	if winner>=0 or slot<0 or slot>=bags[side].size(): return false
	var a = C.ITEMS[bags[side][slot]]
	var cost = 0 if a[1]=="能量" else 1
	if bank[side][2]<cost:
		note="能量不足"
		return false
	match a[1]:
		"移动": gain(0,a[2])
		"攻击点": gain(1,a[2])
		"能量": gain(2,a[2])
		"核心修复": hp[side]=mini(40,hp[side]+a[2])
		_:
			if p not in units or units[p].s!=side:
				note="先选己方怪兽"
				return false
			if a[1]=="治疗": heal(units[p],a[2])
			else: units[p].buff[a[1]]=[a[2],a[3]]
	bank[side][2]-=cost
	reroll_bank.clear()
	bags[side].remove_at(slot)
	note="已使用 "+a[0]
	return true

func end_turn():
	if not faces or winner>=0: return
	for p in units.keys():
		var u = units[p]
		if u.s!=side: continue
		heal(u,buff(u,"再生")+[0,2,5][terrain(p,"水")])
		if terrain(p,"火")==1: u.hp-=2
		if u.hp<=0: units.erase(p)
		for key in u.buff.keys():
			u.buff[key][1]-=1
			if u.buff[key][1]<=0: u.buff.erase(key)
	side=1-side
	if side==0: turn+=1
	faces.clear()
	reroll_bank.clear()
	built=false
	for p in units:
		var u = units[p]
		if u.s==side:
			u.hits=0
			gain(0,buff(u,"迅捷")+(2 if terrain(p,"雷")==2 else 0))
	if bags[side].size()<5: bags[side].append(randi()%C.ITEMS.size())
	note="选 3 颗骰子，点击投掷"

func auto_play():
	var ids = []
	for i in 4:
		if not alive(deck[side][i]): ids.append(i)
	ids.append_array([4,5,6])
	roll(ids.slice(0,3))
	var goal = BASE[1-side]
	for i in faces:
		if faces[i]!="展开": continue
		var best = 999
		var pos = NONE
		var shape = []
		for net in nets:
			for y in 13:
				for x in range(1,12):
					var p = Vector2i(x,y)
					var score = dist(p,goal)*2+absi(x-6)
					if score<best and legal(p,net):
						best=score
						pos=p
						shape=net
		if pos!=NONE: place(i,pos,shape)
		elif i<4:
			for d in DIR:
				if place(i,BASE[side]+d,[]): break
		if built: break
	for start in units.keys():
		if start not in units or units[start].s!=side: continue
		var p = start
		if bags[side]: use_item(0,p)
		if not can_hit(p,goal):
			var dest = p
			for q in reach(p):
				if dist(q,goal)<dist(dest,goal): dest=q
			if move(p,dest): p=dest
		while hit(p,goal): pass
		for q in units.keys():
			if hit(p,q): break
	end_turn()
