extends SceneTree
const B = preload("res://battle.gd")
const C = preload("res://catalog.gd")
func _initialize():
	run.call_deferred()

func run():
	var ui = load("res://main.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	await capture("draft")
	for id in [0,1,4,7]: ui.toggle_team(id)
	ui.start()
	var g = ui.game
	g.faces={0:"展开",1:"移动",4:"攻击"}
	g.bank[0]=[6,3,4]
	ui.choose(0)
	ui.click_cell(Vector2i(6,10))
	assert(g.units.size()==1)
	ui.hover=Vector2i(6,10)
	ui.queue_redraw()
	await process_frame
	await capture("arena")
	g.end_turn()
	g.auto_play()
	assert(g.side==0)
	for id in C.ITEMS.size():
		g.bags[0]=[id]
		g.bank[0][2]=4
		assert(g.use_item(0,Vector2i(6,10)))
	var p = Vector2i(6,5)
	g.spawn(p,1)
	g.units[p].hits=0
	assert(not g.can_hit(p,B.BASE[1]))
	g.bags[0]=[0]
	g.bank[0][2]=2
	assert(g.use_item(0,p))
	assert(g.hit(p,B.BASE[1]) and g.hp[1]==36)
	g.hp[1]=4
	g.units[p].hits=0
	assert(g.hit(p,B.BASE[1]) and g.winner==0)
	for n in g.nets:
		assert(n.size()==6)
		var normals = {Vector2i.ZERO:Basis.IDENTITY}
		for step in 6:
			for q in normals.keys():
				for d in B.DIR:
					if q+d in n and q+d not in normals:
						normals[q+d]=normals[q]*Basis(Vector3(-d.y,d.x,0),PI/2)
		var sides = {}
		for b in normals.values(): sides[Vector3i(b.z.round())]=true
		assert(sides.size()==6)
	var stuck = 0
	g=B.new([0,1,4,7])
	g.dry[0]=2
	g.roll([4,5,6])
	assert("展开" in g.faces.values())
	var saved = g.faces[4]
	g.reroll([5,6])
	assert(g.faces[4]==saved and "展开" in g.faces.values() and not g.reroll_bank)
	assert(g.bank[0][0]==3+3*g.faces.values().count("移动"))
	assert(g.place(4 if saved=="展开" else g.faces.find_key("展开"),Vector2i(6,10),g.nets[4]))
	assert(g.units.is_empty())
	for id in 5:
		g.spawn(p,id)
		g.land[p]=C.BEASTS[id][1]
		assert(g.terrain(p,g.land[p])==2)
		if id==0: assert(g.stats(p)[0]==8)
		if id==2: assert(g.stats(p)[2]==3)
		if id==3: assert(g.stats(p)[1]==3)
	for k in 20:
		seed(k+100)
		g=B.new([0,1,4,7])
		for i in 120:
			g.auto_play()
			if g.winner>=0: break
		if g.winner<0:
			stuck+=1
			print("stuck ",k," units ",g.units.keys()," cores ",g.hp)
	print("checks complete, unfinished: ",stuck)
	quit(stuck)

func capture(title):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	img.resize(960,576)
	img.save_png("res://"+title+".png")
