extends SubViewportContainer

const FX = preload("res://features/board/duel_fx.gd")
const Result = preload("res://features/dice/die_result.gd")
const Land = preload("res://content/terrain/catalog.gd")
const Piece = preload("res://features/board/table_piece.gd")
const TEAMS = [Color("53989e"), Color("b56156")]
const GRID := Result.BOARD_SIZE
const CENTER := GRID / 2
const ORIGIN := Vector2(GRID-Vector2i.ONE)*0.5
const RIM := 0.77
const VISIBLE_ROWS := 9.0+2.0*RIM
const BASTION = preload("res://assets/models/board/bastion.glb")
var road_mesh: Mesh
var pan := Vector3(0,0,(GRID.y-VISIBLE_ROWS)*0.5+RIM)
const CORES = Result.CORES
var perspective := 1
@onready var stage: SubViewport = $Stage
@onready var table: Node3D = $Stage/Table
@onready var camera: Camera3D = $Stage/Camera
var preview := Node3D.new()
var status_layer := preload("res://features/board/status_layer.gd").new()
var actions := preload("res://features/board/action_overlay.gd").new()
var marker := Node3D.new()
var pieces := {}
const Patch = preload("res://features/board/terrain_patch.gd")
var regions := {}
var tile_tints := {}
var landmarks := {}

func sync_land(state) -> void:
	var tiles_by_cell := {}
	var dirty := {}
	for cell: Vector2i in state.occupied:
		var tile: Result = state.ground_at(cell)
		if tile and tile.kind=="场地":
			tiles_by_cell[cell] = tile
			if not regions.has(cell) or regions[cell].key!=tile.key:
				_tile(cell,Land.ALL[tile.key].tint)
				for dir: Vector2i in Patch.SIDES:
					var neighbor := cell+dir
					if regions.has(neighbor) and regions[neighbor].key==tile.key:
						dirty[regions[neighbor]] = true
	for cell: Vector2i in regions:
		if not tiles_by_cell.has(cell):
			_tile(cell,TEAMS[state.team])
			dirty[regions[cell]] = true
		elif tiles_by_cell[cell].key!=regions[cell].key:
			dirty[regions[cell]] = true
	for region: Patch in dirty:
		for cell in region.cells:
			regions.erase(cell)
		region.remove(self)
	for cell: Vector2i in tiles_by_cell:
		if not regions.has(cell):
			var region := Patch.new()
			regions[cell] = region
			region.build(self,cell,tiles_by_cell)

var fighters := {}
var core_sprites := {}
var barrier: StaticBody3D
var divider := Node3D.new()
var zoom := 0.0
var aim := Vector3.ZERO
var motion: Tween
var paint := {}
var tiles := {}
var stone_cache := {}

const SMALL = {9:preload("res://assets/models/board/bastion_9.glb"),11:preload("res://assets/models/board/bastion_11.glb"),13:preload("res://assets/models/board/bastion_13.glb")}
var grid := GRID
var origin_cell := ORIGIN
var homes := CORES.duplicate()
var overview := VISIBLE_ROWS
var full_board := false

func adventure(size_in_cells: int, bases: Array) -> void:
	full_board = size_in_cells<=9
	grid = Vector2i.ONE*size_in_cells
	origin_cell = Vector2(grid-Vector2i.ONE)*0.5
	homes = bases
	pan = Vector3(0,0,(size_in_cells-9)*0.5)

func _point(cell: Vector2i, height := 0.0) -> Vector3:
	return Vector3((cell.x-origin_cell.x)*perspective, height, (cell.y-origin_cell.y)*perspective)

func _material(color: Color) -> StandardMaterial3D:
	if not paint.has(color):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = color
		paint[color] = mat
	return paint[color]

func _block(root: Node3D, pos: Vector3, dims: Vector3, color: Color) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = dims
	shape.material = _material(color)
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.position = pos
	root.add_child(piece)
	return piece

func _stone(color: Color) -> ShaderMaterial:
	if not stone_cache.has(color):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://features/board/inlaid_stone.gdshader")
		mat.set_shader_parameter("tint",color)
		stone_cache[color] = mat
	return stone_cache[color]

func _build_board() -> void:
	var scene: PackedScene = SMALL.get(grid.x,BASTION)
	var model := scene.instantiate()
	table.add_child(model)
	table.add_child(divider)
	var frame := _stone(Color.WHITE)
	for part: MeshInstance3D in model.get_children():
		match part.name:
			"RoadBlank":
				road_mesh = part.mesh
				part.hide()
			"Seal":
				part.reparent(divider)
				part.material_override = frame
			"Flagstones":
				var stone := frame.duplicate() as ShaderMaterial
				stone.set_shader_parameter("floor_tiles",true)
				part.material_override = stone
			_:
				part.material_override = frame

func _surface(pos: Vector3, dimensions: Vector3, bounce: float) -> StaticBody3D:
	var surface := StaticBody3D.new()
	var material := PhysicsMaterial.new()
	material.bounce = bounce
	material.friction = 0.56
	surface.physics_material_override = material
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = dimensions
	collision.shape = box
	surface.add_child(collision)
	surface.position = pos
	table.add_child(surface)
	return surface

func populate() -> void:
	# Dice roll on a continuous tabletop over the decorative tiles.
	_surface(Vector3(0,-0.1,0),Vector3(grid.x+2,0.5,grid.y+2),0.04)
	for sign_value in [-1,1]:
		var edge := (Vector2(grid)+Vector2.ONE)*0.5*float(sign_value)
		_surface(Vector3(edge.x,4,0),Vector3(1,10,grid.y+2),0.38)
		_surface(Vector3(0,4,edge.y),Vector3(grid.x+2,10,1),0.38)
	_build_board()
	for team in 2:
		_tile(homes[team],TEAMS[team])
		_core(homes[team],team)
	barrier = _surface(Vector3(0,4,0),Vector3(grid.x+1,10,1.0),0.44)
	status_layer.camera = camera
	stage.add_child(status_layer)
	stage.add_child(actions)
	actions.hide()
	table.add_child(preview)
	table.add_child(marker)
	marker.hide()
	_camera(0.0,pan)

func _tile(cell: Vector2i, tint: Color) -> void:
	tile_tints[cell] = tint
	if not tiles.has(cell):
		var tile := MeshInstance3D.new()
		tile.mesh = road_mesh
		tile.position = _point(cell)
		table.add_child(tile)
		tiles[cell] = tile
	tiles[cell].material_override = _stone(tint)

func settle(changed: Dictionary, texture: Texture2D, kind: String, key: String, team: int) -> void:
	for cell: Vector2i in changed:
		var tint: Color = TEAMS[team]
		if kind == "场地":
			tint = Land.ALL[key].tint.lightened(0.18)
		if not regions.has(cell):
			_tile(cell,tint if changed[cell] else TEAMS[team])
		if landmarks.has(cell):
			landmarks[cell].hide()
		if not changed[cell]:
			continue
		var piece := Piece.new()
		piece.position = _point(cell,0.15)
		table.add_child(piece)
		piece.build(texture,kind,key,cell.x+cell.y*grid.x,team)
		if kind == "召唤":
			fighters[cell] = piece
		else:
			pieces[cell] = piece

func inspect_cell(cell: Vector2i, connected: Array[Vector2i], altar := false) -> void:
	marker.visible = altar or pieces.has(cell) or fighters.has(cell) or regions.has(cell)
	for old in marker.get_children():
		old.queue_free()
	if not marker.visible:
		return
	_outline(marker,_point(cell,0.52),Color("ffbb2e"),0.065)
	for neighbor in connected:
		if neighbor != cell:
			_outline(marker,_point(neighbor,0.52),Color("fbe398"),0.04)

func _core(cell: Vector2i, team: int) -> void:
	var tower := Piece.new()
	tower.position = _point(cell,0.15)
	table.add_child(tower)
	tower.build_core(team)
	core_sprites[cell] = tower

func _outline(root: Node3D, pos: Vector3, color: Color, width: float) -> void:
	for sign_value in [-1,1]:
		_block(root,pos+Vector3(0.46*sign_value,0,0),Vector3(width,0.026,0.94),color)
		_block(root,pos+Vector3(0,0,0.46*sign_value),Vector3(0.94,0.026,width),color)

func show_net(cells: Array[Vector2i], valid := true) -> void:
	actions.clear()
	for old in preview.get_children():
		old.queue_free()
	for i in cells.size():
		if not Rect2i(Vector2i.ZERO,grid).has_point(cells[i]):
			continue
		var color := Color("efaa22") if valid else Color("df504b")
		var p := _point(cells[i],1.20 if i == 0 else 0.49)
		_outline(preview,p,color,0.074 if i == 0 else 0.042)

func _camera(amount: float, center: Vector3) -> void:
	zoom = amount
	status_layer.zoom = amount
	for core: Piece in core_sprites.values():
		core.pose(amount)
	for fighter: Piece in fighters.values():
		fighter.pose(amount)
	for piece: Piece in pieces.values()+landmarks.values():
		piece.pose(amount)
	aim = center
	var tilt := lerpf(0.0,0.86,amount)
	var direction := Vector3(0,sin(PI/2-tilt),sin(tilt)).rotated(Vector3.UP,-PI/4*amount)
	camera.position = center + direction * 22.0
	camera.look_at(center,Vector3.FORWARD.rotated(Vector3.UP,-PI/4*amount))
	camera.size = lerpf(overview,5.35,amount)
	stage.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE

func combat_camera(cell: Vector2i, close_up: bool, opponent := Vector2i.ZERO) -> void:
	marker.hide()
	if motion:
		motion.kill()
	var target := _point(cell,0.45).lerp(_point(opponent,0.45),0.5) if close_up else pan
	motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	motion.tween_method(_blend.bind(zoom,aim,1.0 if close_up else 0.0,target),0.0,1.0,0.55)

func _blend(t: float, start_zoom: float, start_pos: Vector3, end_zoom: float, end_pos: Vector3) -> void:
	_camera(lerpf(start_zoom,end_zoom,t),start_pos.lerp(end_pos,t))

func pick_cell(mouse: Vector2) -> Vector2i:
	var origin := camera.project_ray_origin(mouse)
	var ray := camera.project_ray_normal(mouse)
	var p := origin + ray*((0.15-origin.y)/ray.y)
	return world_cell(p)

func world_cell(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x*perspective+origin_cell.x),roundi(p.z*perspective+origin_cell.y))

func pan_by(delta: Vector2) -> void:
	if full_board or zoom > 0.0 or (motion and motion.is_running()):
		return
	var limit := (Vector2(grid)+Vector2.ONE*(2*RIM)-Vector2(stage.size)*overview/stage.size.y)*0.5
	limit = limit.max(Vector2.ZERO)
	var next := (Vector2(pan.x,pan.z)+delta).clamp(-limit,limit)
	pan = Vector3(next.x,0,next.y)
	camera.position += pan-aim
	aim = pan
	if actions.visible:
		actions.first = camera.unproject_position(_point(Vector2i.ZERO))
		actions.queue_redraw()

func center_on(cell: Vector2i) -> void:
	var offset := _point(cell)-pan
	pan_by(Vector2(offset.x,offset.z))

func hits(mouse: Vector2, cell: Vector2i) -> bool:
	return camera.unproject_position(_point(cell,0.76)).distance_to(mouse) < 0.52*stage.size.y/camera.size


func deployment(enabled: bool) -> void:
	divider.visible = enabled
	barrier.collision_layer = 1 if enabled else 0
	barrier.collision_mask = 1 if enabled else 0

func show_actions(origin: Vector2i, routes: Dictionary, points: int, attacks: Array[Vector2i], reach: int) -> void:
	show_net([])
	actions.perspective = perspective
	var visible_objects := pieces.duplicate()
	visible_objects.merge(landmarks)
	actions.present(origin,routes,points,attacks,reach,grid,
		camera.unproject_position(_point(Vector2i.ZERO)),stage.size.y/camera.size,visible_objects,regions)

var trial: Tween
var trial_origin := Vector2i(-1,-1)
var trial_end := Vector2i(-1,-1)

func trial_walk(origin: Vector2i, path: Array) -> void:
	status_layer.trial_piece = fighters[origin]
	trial_origin = origin
	trial_end = path.back()
	var piece: Piece = fighters[origin]
	piece.animate("Move",1.35)
	if pieces.has(trial_end):
		pieces[trial_end].hide()
	if landmarks.has(trial_end):
		landmarks[trial_end].hide()
	trial = create_tween()
	for cell: Vector2i in path:
		trial.tween_property(piece,"position",_point(cell,0.15),0.13)
		trial.tween_callback(GameAudio.accent.bind("step"))
	trial.tween_callback(piece.animate.bind("Idle"))

func stop_trial(cancel: bool) -> void:
	if not trial:
		return
	status_layer.trial_piece = null
	trial.kill()
	trial = null
	var piece: Piece = fighters[trial_origin]
	piece.position = _point(trial_origin if cancel else trial_end,0.15)
	piece.animate("Idle")
	if cancel:
		uncover(trial_end)

func walk(origin: Vector2i, path: Array, portal := "") -> void:
	var piece: Piece = fighters[origin]
	var arrived := portal.is_empty() and piece.position.is_equal_approx(_point(path.back(),0.15))
	if not arrived:
		piece.animate("Move",1.35)
	fighters.erase(origin)
	uncover(origin)
	var movement := create_tween()
	if arrived:
		movement.tween_interval(0.0)
	elif portal!="":
		var size_before := piece.scale
		var landing: Vector2i = path.back()
		movement.tween_property(piece,"scale",size_before*0.02,0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		movement.tween_callback(piece.set_position.bind(_point(landing,0.15)))
		movement.tween_callback(magic.bind(landing,portal,2))
		movement.tween_property(piece,"scale",size_before,0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		for cell: Vector2i in path:
			movement.tween_property(piece,"position",_point(cell,0.15),0.13)
			movement.tween_callback(GameAudio.accent.bind("step"))
	await movement.finished
	piece.animate("Idle")
	var dest: Vector2i = path.back()
	fighters[dest] = piece
	if pieces.has(dest):
		pieces[dest].hide()
	if landmarks.has(dest):
		landmarks[dest].hide()

func summon_flash(cell: Vector2i, entry: Dictionary) -> void:
	var fx := FX.new()
	stage.add_child(fx)
	fx.position = camera.unproject_position(_point(cell,0.18))
	fx.reveal(entry.element,entry.tier)

func magic(cell: Vector2i, element: String, tier: int) -> void:
	var fx := FX.new()
	stage.add_child(fx)
	fx.position = camera.unproject_position(_point(cell,0.18))
	fx.play(element,tier)

func _impact(cell: Vector2i, element: String, amount: int, _factor: float, counter: bool, melee: bool, heavy: bool) -> void:
	var fx := FX.new()
	stage.add_child(fx)
	fx.position = camera.unproject_position(_point(cell,0.75))
	fx.play(element,0,melee,heavy)
	FX.number(stage,camera,_point(cell,0.75),amount,counter)

func hit(source: Result, cell: Vector2i, target: Result, amount: int, counter := false, final_hit := false) -> void:
	var origin := source.anchor
	var element: String = Result.Monsters.ALL[source.monster].element
	var factor := source.multiplier(target) if target else 1.0
	var defeated := target != null and target.hp <= 0
	var attacker: Piece = fighters[origin]
	attacker.animate("Attack")
	var victim: Piece = fighters.get(cell,core_sprites.get(cell))
	var home := attacker.position
	var direction := (_point(cell)-_point(origin)).normalized()
	var ranged := origin.distance_squared_to(cell)>1
	var attack := create_tween()
	if counter:
		GameAudio.accent("parry",-7.0)
	elif not ranged:
		GameAudio.cue("slash",1.05,-7.0)
	attack.tween_property(attacker,"position",home-direction*0.13,0.13)
	var rest_yaw := attacker.crown.rotation.y
	if attacker.animator:
		var yaw := rest_yaw+angle_difference(rest_yaw,atan2(direction.x,direction.z))
		attack.parallel().tween_property(attacker.crown,"rotation:y",yaw,0.13)
	attack.tween_callback(GameAudio.launch_attack.bind(element))
	attack.tween_property(attacker,"position",home+direction*0.31,0.10)
	if ranged:
		attack.tween_callback(GameAudio.cue.bind("bolt",1.08,-6.0))
		var bolt := Node3D.new()
		table.add_child(bolt)
		for i in 5:
			var size := 0.22-i*0.035
			var spark := _block(bolt,-direction*i*0.16,Vector3.ONE*size,FX.COLORS[element] if i else Color.WHITE)
			spark.rotation = Vector3(0.78,i*0.5,0.78)
		bolt.position = _point(origin,0.85)
		attack.tween_property(bolt,"position",_point(cell,0.75),0.18)
		attack.tween_callback(bolt.queue_free)
	attack.tween_callback(GameAudio.damage_cue.bind(amount))
	if not target:
		attack.tween_callback(GameAudio.accent.bind("shatter",-3.0 if final_hit else -7.0))
	attack.tween_callback(_impact.bind(cell,element,amount,factor,counter,not ranged,defeated or not target))
	if target:
		attack.tween_callback(victim.animate.bind("Hit"))
	var start := victim.position
	var recoil := 0.21 if target else 0.06
	attack.tween_property(victim,"position",start+direction*recoil,0.07)
	attack.tween_property(victim,"position",start,0.08)
	if target:
		attack.tween_callback(victim.set_health.bind(target.hp,target.max_hp,target.team))
	attack.tween_property(attacker,"position",home,0.16)
	if attacker.animator:
		attack.parallel().tween_property(attacker.crown,"rotation:y",rest_yaw,0.16)
	attack.parallel().tween_property(victim,"scale",Vector3.ONE*0.73,0.12)
	attack.tween_property(victim,"scale",Vector3.ONE*(0.01 if defeated or final_hit else 1.0),0.42 if final_hit else 0.21)
	await attack.finished
	if defeated:
		GameAudio.accent("vanish")
		fighters.erase(cell)
		victim.queue_free()
		uncover(cell)

func uncover(cell: Vector2i) -> void:
	if pieces.has(cell):
		pieces[cell].show()
	elif landmarks.has(cell):
		landmarks[cell].show()

func consume(cell: Vector2i, team: int) -> void:
	pieces[cell].queue_free()
	pieces.erase(cell)
	if not regions.has(cell):
		_tile(cell,TEAMS[team])
	elif not fighters.has(cell):
		uncover(cell)

var borders := {}
const TERRITORY_COLORS := [Color("46efeb"),Color("ff6058")]

func sync_territory(state, local_side: int) -> void:
	var owners: Dictionary = state.territory.owners
	var edges := {}
	for cell: Vector2i in owners:
		var team: int = owners[cell]
		var relative := 0 if team==local_side else 1
		if not regions.has(cell) and tile_tints.get(cell)!=TEAMS[relative]:
			_tile(cell,TEAMS[relative])
		for dir: Vector2i in Patch.SIDES:
			if owners.get(cell+dir,-1)==team:
				continue
			var key := Vector4i(cell.x,cell.y,dir.x,dir.y)
			edges[key] = true
			var color: Color = TERRITORY_COLORS[relative]
			if borders.has(key):
				borders[key].material_override = _material(color)
				continue
			var pos := _point(cell,0.29)+Vector3(dir.x,0,dir.y)*0.475*perspective
			var dims := Vector3(0.05,0.014,1.0) if dir.x else Vector3(1.0,0.014,0.05)
			borders[key] = _block(table,pos,dims,color)
	for key in borders.keys():
		if not edges.has(key):
			borders[key].queue_free()
			borders.erase(key)
