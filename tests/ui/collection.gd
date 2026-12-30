extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func capture(key: String) -> void:
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://artifacts/screenshots/game/collection_"+key+".png")

func run() -> void:
	var audio = root.get_node("GameAudio")
	audio.enabled = false
	for sound in audio.music.values():
		sound.stop()
	var Piece = load("res://features/board/table_piece.gd")
	var Catalog = load("res://content/monsters/catalog.gd")
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.65
	camera.position = Vector3(0,1.85,10)
	camera.look_at(Vector3(0,0.84,0))
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("1d1b25")
	root.add_child(world)
	var roster := []
	for entry in Catalog.ALL:
		if entry.tier != "王牌":
			roster.append(entry.id)
	assert(roster.size()==14)
	var sets := [
		["monsters","召唤",roster,5],
		["items","道具",load("res://content/items/catalog.gd").ALL.keys(),6],
		["buffs","Buff",load("res://content/buffs/catalog.gd").ALL.keys(),4],
		["terrain","场地",load("res://content/terrain/catalog.gd").ALL.keys(),6]]
	for group in sets:
		var pieces := []
		if group[0]!="monsters":
			var models: Node = Piece.LIBRARIES[group[1]].instantiate()
			assert(models.get_child_count()==group[2].size())
			models.free()
		var columns: int = group[3]
		var rows := ceilf(float(group[2].size())/columns)
		camera.size = rows*1.68+.32
		for id in group[2]:
			var i := pieces.size()
			var piece = Piece.new()
			root.add_child(piece)
			piece.build(null,group[1],id,i,i%2)
			var x := (i%columns-(columns-1)*.5)*1.67
			var y := ((rows-1)*.5-floorf(float(i)/columns))*1.68
			piece.position = Vector3(x,y+(.44 if group[0]=="terrain" else .14),0)
			piece.pose(1.0)
			if piece.crown:
				piece.crown.rotation = Vector3(0,-.19,0)
			if group[0]=="monsters":
				var player: AnimationPlayer = piece.animator
				for name in ["Idle","Move","Attack","Hit"]:
					var anim := player.get_animation(name)
					assert(anim and anim.length > .3 and anim.get_track_count() >= 2)
					piece.animate(name)
					player.advance(.17)
				piece.animate("Idle")
			else:
				var parent: Node3D = piece.foot if group[0]=="terrain" else piece.crown
				var model := parent.get_child(0) as MeshInstance3D
				assert(model.mesh and model.get_surface_override_material(0))
				assert(model.mesh.surface_get_material(0).albedo_color != Color.WHITE)
			pieces.append(piece)
		await create_timer(.46).timeout
		await capture(group[0])
		print("PASS ",group[0]," ",pieces.size())
		for piece in pieces:
			piece.queue_free()
		await process_frame
	quit()
