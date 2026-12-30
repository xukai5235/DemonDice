extends Node3D


# A single die lives in the board world from takeoff through the final hinge.
const Result = preload("res://features/dice/die_result.gd")
const EDGE := 1.0
const GOLD = Color("e6b14c")
const TEAL = Color("09525b")
const PURPLE = Color("542284")
var result: Result
var shell := Node3D.new()
var parents: Array[int] = []
var directions: Array[Vector3] = []
var depths: Array[int] = []
var plates: Array[int] = []
const NORMALS := [Vector3.UP,Vector3.RIGHT,Vector3.LEFT,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]
var leaves: Array[Node3D] = []
var shadow := Node3D.new()
var body: RigidBody3D
var previous_velocity := Vector3.ZERO
var markings: Array[Node3D] = []
var material_cache := {}
var adjust: Tween
var perspective := 1
var heading := 0.0
# Exterior markings are independent of the hidden content.
var pips := [6,2,5,1,3,4]

func _block(root: Node3D, center: Vector3, dims: Vector3, color: Color, face := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dims
	var key := color.to_html()+str(face)
	if not material_cache.has(key):
		var ink := ShaderMaterial.new()
		ink.shader = preload("res://features/dice/enamel.gdshader")
		ink.set_shader_parameter("tint",color)
		ink.set_shader_parameter("face",face)
		ink.set_shader_parameter("gilded",color == GOLD)
		ink.set_shader_parameter("summon",result.monster >= 0)
		material_cache[key] = ink
	mesh.material = material_cache[key]
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = center
	root.add_child(part)
	return part

func _plate() -> void:
	var leaf := Node3D.new()
	shell.add_child(leaf)
	var number := leaves.size()
	leaves.append(leaf)
	var color := PURPLE if result.monster >= 0 else TEAL
	_block(leaf,Vector3.ZERO,Vector3(0.984,0.048,0.984),GOLD)
	_block(leaf,Vector3.ZERO,Vector3(0.926,0.054,0.926),color)
	_block(leaf,Vector3(0,0.029,0),Vector3(0.902,0.012,0.902),color.lightened(0.19),true)
	_block(leaf,Vector3(0,-0.029,0),Vector3(0.83,0.012,0.83),color if result.monster >= 0 else Color("fff4d4"),true)
	if result.monster >= 0:
		# Identical sealed faces keep the summoned unit hidden.
		for side in [-1,1]:
			var arm := _block(leaf,Vector3(0,-0.04,0),Vector3(0.49,0.014,0.065),GOLD)
			arm.rotation.y = side*PI/4
		var gem := _block(leaf,Vector3(0,-0.055,0),Vector3(0.16,0.02,0.16),GOLD)
		gem.rotation.y = PI/4
		var jewel := _block(leaf,Vector3(0,-0.074,0),Vector3(0.116,0.025,0.116),Color("fa527c"))
		jewel.rotation.y = PI/4
	else:
		var marks := Node3D.new()
		leaf.add_child(marks)
		markings.append(marks)
		var dots := [Vector2(-1,-1),Vector2(1,1),Vector2(1,-1),Vector2(-1,1),Vector2(-1,0),Vector2(1,0)]
		var count: int = pips[number]
		if count%2 == 1:
			dots.push_front(Vector2.ZERO)
		for i in count:
			var dot: Vector2 = dots[i]*0.255
			var pip := CylinderMesh.new()
			pip.top_radius = 0.087
			pip.bottom_radius = 0.087
			pip.height = 0.016
			pip.radial_segments = 16
			pip.material = material_cache[color.to_html()+str(false)]
			var mark := MeshInstance3D.new()
			mark.mesh = pip
			mark.position = Vector3(dot.x,-0.042,dot.y)
			marks.add_child(mark)

func setup(data: Result) -> void:
	result = data
	if data.monster < 0:
		var top := data.points if data.points > 0 else randi_range(1,6)
		var opposite := 7-top
		pips = [opposite,0,0,top,0,0]
		var side := 1
		for low in range(1,4):
			if low == top or low == opposite:
				continue
			pips[side] = low
			pips[side+1] = 7-low
			side += 3
	add_child(shell)
	add_child(shadow)
	var floor_shadow := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.height = 0.004
	disc.top_radius = 0.66
	disc.bottom_radius = 0.66
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.albedo_color = Color("19364d40")
	disc.material = ink
	floor_shadow.mesh = disc
	shadow.add_child(floor_shadow)
	for i in 6:
		_plate()
	_layout()
	shadow.hide()
	_folding(0.0)
	heading = _yaw()
	rotation.y = heading
	hide()

func _yaw() -> float:
	return -PI/2*result.turns

# Map a flat net to physical plates by their inward normals on the closed cube.
# The rolled top face stays on top when changing the hinge pattern.
func _layout() -> void:
	parents.assign([-1])
	directions.assign([Vector3.ZERO])
	depths.assign([0])
	plates.assign([0])
	var cells: Array = Result.NETS[result.net_index]
	var folded: Array[Basis] = [Basis.IDENTITY]
	for i in range(1,6):
		for j in i:
			var delta: Vector2i = cells[i]-cells[j]
			if delta.length_squared() != 1:
				continue
			var dir := Vector3(-delta.x if result.flipped else delta.x,0,delta.y)*perspective
			var basis_at_face := folded[j]*Basis(dir.cross(Vector3.UP),PI/2)
			parents.append(j)
			directions.append(dir)
			depths.append(depths[j]+1)
			folded.append(basis_at_face)
			plates.append(NORMALS.find(basis_at_face.y.round()))
			break

func _folding(t: float) -> void:
	var transforms: Array[Transform3D] = [Transform3D.IDENTITY]
	leaves[0].transform = Transform3D.IDENTITY
	for i in range(1,6):
		var dir := directions[i]
		var delay: float = (depths.max()-depths[i])*0.095 + (i%3)*0.035
		var angle := PI/2*(1.0-smoothstep(delay,delay+0.63,t))
		var fold := Basis(dir.cross(Vector3.UP),angle)
		var local := Transform3D(fold,(dir+fold*dir)*0.5)
		transforms.append(transforms[parents[i]]*local)
		leaves[plates[i]].transform = transforms[i]

func toss(board: Node3D, aim: Vector3, lane: int, generate := true) -> void:
	if generate:
		result.roll_content()
	# The die's local origin is the bottom hinge. The rigid body pivots at its center.
	var center := to_global(Vector3.UP*0.5)
	body = RigidBody3D.new()
	body.transform = Transform3D(global_basis.orthonormalized(),center)
	body.continuous_cd = true
	body.contact_monitor = true
	body.max_contacts_reported = 8
	body.body_entered.connect(_contact)
	body.gravity_scale = 2.0
	body.linear_damp = 0.22
	body.angular_damp = 0.95
	var rubber := PhysicsMaterial.new()
	rubber.bounce = 0.39
	rubber.friction = 0.58
	body.physics_material_override = rubber
	var collider := CollisionShape3D.new()
	var cube := BoxShape3D.new()
	cube.size = Vector3.ONE*EDGE
	cube.margin = 0.012
	collider.shape = cube
	body.add_child(collider)
	board.add_child(body)
	reparent(body,true)
	shadow.top_level = true
	shadow.show()
	var air_time := 0.56+lane*0.025
	var velocity := (aim-center)/air_time
	velocity.y += 0.5*float(ProjectSettings.get_setting("physics/3d/default_gravity"))*body.gravity_scale*air_time
	previous_velocity = velocity
	body.linear_velocity = velocity
	body.angular_velocity = Vector3(randf_range(-16,-9),randf_range(-6,6),randf_range(-9,9))

func _contact(other: Node) -> void:
	if not is_instance_valid(body):
		return
	var speed := (previous_velocity-body.linear_velocity).length()
	if other is RigidBody3D:
		speed = maxf(speed,(previous_velocity-other.linear_velocity).length()*0.5)
	elif other is StaticBody3D:
		speed = maxf(speed,previous_velocity.length()*0.55)
	GameAudio.impact(speed,other is RigidBody3D)

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(body):
		return
	previous_velocity = body.linear_velocity
	var p := body.global_position
	shadow.global_position = Vector3(p.x+0.05*p.y,0.155,p.z+0.08*p.y)
	shadow.scale = Vector3.ONE*clampf(1.12-p.y*0.14,0.52,1.04)

func at_rest() -> bool:
	return body.sleeping or (body.linear_velocity.length_squared() < 0.0036 and body.angular_velocity.length_squared() < 0.0225)

func _read_top(authoritative := false) -> float:
	var top := 0
	var highest := -INF
	for i in leaves.size():
		# Exterior is the negative local Y side of each hinged plate.
		var height := -leaves[i].global_basis.y.normalized().y
		if height > highest:
			top = i
			highest = height
	# Preserve the visible face's angle when resetting the hinges for unfolding.
	var axis := leaves[top].global_basis.x
	var yaw := atan2(-axis.z,axis.x)
	if result.monster >= 0:
		return yaw
	if authoritative:
		top = pips.find(result.points)
	else:
		result.points = pips[top]
	# Reindex the folded shell for unfolding with the rolled value on its lid.
	if top != 3:
		markings[top].reparent(leaves[3],false)
		markings[3].reparent(leaves[top],false)
	return yaw

func lock_to(board: Node3D, target: Vector3, authoritative := false) -> void:
	var yaw := _read_top(authoritative)
	if authoritative:
		_layout()
		_folding(0.0)
	shadow.hide()
	reparent(board,true)
	body.queue_free()
	body = null
	rotation = Vector3(0,wrapf(yaw,-PI/2,PI/2),0)
	adjust = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	adjust.tween_property(self,"position",target,0.17)
	adjust.tween_property(self,"rotation:y",0.0,0.17)

func align_to(immediate := false) -> void:
	_layout()
	_folding(0.0)
	if adjust:
		adjust.kill()
	heading = rotation.y + angle_difference(rotation.y,_yaw())
	if immediate:
		rotation.y = _yaw()
		return
	adjust = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	adjust.tween_property(self,"rotation:y",heading,0.19)

func clip_net(cells: Array[Vector2i]) -> void:
	_layout()
	for i in cells.size():
		leaves[plates[i]].visible = cells[i].x >= 0

func unfold() -> void:
	align_to(true)
	var tween := create_tween()
	tween.tween_method(_folding,0.0,1.0,0.95)
	await tween.finished
