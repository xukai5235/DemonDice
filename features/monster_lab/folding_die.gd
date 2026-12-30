extends SubViewportContainer

signal sealed

const GOLD = Color("e8b95d")
const VIOLET = Color("986ac7")
const IVORY = Color("fffaec")
var world := Node3D.new()
var camera := Camera3D.new()
var body := Node3D.new()
var creature := Sprite3D.new()
var emblem := Sprite3D.new()
var hinges: Array[Node3D] = []
var sparks: Array[Node3D] = []
var playback: Tween
var viewport := SubViewport.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport.size = Vector2i(size)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)
	viewport.add_child(world)
	world.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	world.add_child(body)
	_plate(body, 0)
	# Each panel rotates around a shared edge. The lid rides on the rear wall.
	for direction: Vector3 in [Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT, Vector3.BACK]:
		_hinge(body, direction, hinges.size() + 1)
	_hinge(hinges[0], Vector3.FORWARD, 5, 1.0)
	hinges[3].add_child(emblem)
	emblem.rotation.x = PI / 2
	emblem.position = Vector3(0, -0.04, 0.5)
	body.add_child(creature)
	creature.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	creature.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for i in 16:
		var spark := Node3D.new()
		body.add_child(spark)
		_block(spark, Vector3.ZERO, Vector3(0.05,0.13,0.05), GOLD if i%2 else Color("56cbbe"))
		sparks.append(spark)
	_pose(0.0)

func _block(parent: Node3D, center: Vector3, dimensions: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = color
	mesh.material = ink
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position = center
	parent.add_child(piece)

func _plate(parent: Node3D, number: int) -> void:
	_block(parent, Vector3.ZERO, Vector3(0.998,0.038,0.998), GOLD)
	var face := VIOLET
	if number == 3:
		face = Color("7551ab")
	elif number == 5:
		face = Color("b897e1")
	elif number == 4:
		face = IVORY
	_block(parent, Vector3.ZERO, Vector3(0.93,0.056,0.93), face)
	if number == 4:
		return
	# A light diamond crest on the inside and raised pips on the outside.
	var crest := Node3D.new()
	parent.add_child(crest)
	crest.rotation.y = PI / 4
	_block(crest, Vector3(0,0.03,0), Vector3(0.32,0.006,0.32), IVORY)
	_block(crest, Vector3(0,0.035,0), Vector3(0.17,0.006,0.17), face)
	var dots := [Vector2.ZERO, Vector2(-1,-1), Vector2(1,1), Vector2(-1,1), Vector2(1,-1)]
	for i in 5:
		if number == 3 and i > 2:
			break
		var dot: Vector2 = dots[i] * 0.24
		_block(crest, Vector3(dot.x,-0.032,dot.y), Vector3(0.115,0.01,0.115), IVORY)

func _hinge(parent: Node3D, axis_dir: Vector3, index: int, distance := 0.5) -> void:
	var joint := Node3D.new()
	parent.add_child(joint)
	joint.position = axis_dir * distance
	hinges.append(joint)
	var leaf := Node3D.new()
	joint.add_child(leaf)
	leaf.position = axis_dir * 0.5
	_plate(leaf, index)

func preview(texture: Texture2D) -> void:
	creature.texture = texture
	creature.pixel_size = 1.42 / maxf(texture.get_width(), texture.get_height())
	emblem.texture = texture
	emblem.pixel_size = creature.pixel_size * 0.58
	_pose(0.0)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func play() -> void:
	GameAudio.accent("summon",-3.0)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	playback = create_tween()
	playback.tween_method(_pose, 0.0, 1.0, 2.35)
	playback.tween_callback(_finish)
	create_tween().tween_callback(GameAudio.cue.bind("unfold",1.06)).set_delay(0.77)
	create_tween().tween_callback(GameAudio.cue.bind("reveal",1.12)).set_delay(1.73)

func _finish() -> void:
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	sealed.emit()

func _pose(t: float) -> void:
	var shrink := smoothstep(0.08,0.4,t)
	var lift := smoothstep(0.67,0.91,t)
	var tilt := lerpf(0.73,0.43,smoothstep(0.2,0.69,t))
	camera.position = Vector3(0.36, tan(tilt), 1) * 8.0
	camera.look_at(Vector3.ZERO, Vector3.UP)
	camera.size = lerpf(3.72,2.48,smoothstep(0.46,0.89,t))
	creature.position.y = 0.74 - 0.54 * shrink + 0.23 * sin(PI * smoothstep(0.0,0.35,t))
	creature.scale = Vector3.ONE * (1.0 - 0.92 * shrink)
	creature.modulate = Color(1,1,1,1.0 - smoothstep(0.30,0.41,t))
	body.position.y = -0.18 - 0.32 * lift + 0.14 * sin(PI * lift)
	body.rotation.y = -TAU * lift
	hinges[0].rotation.x = PI/2 * smoothstep(0.32,0.58,t)
	hinges[1].rotation.z = -PI/2 * smoothstep(0.36,0.61,t)
	hinges[2].rotation.z = PI/2 * smoothstep(0.39,0.64,t)
	hinges[3].rotation.x = -PI/2 * smoothstep(0.43,0.68,t)
	hinges[4].rotation.x = PI/2 * smoothstep(0.58,0.77,t)
	# A ring contracts into the monster, then bursts out as the lid locks.
	var burst := t >= 0.73
	var phase := smoothstep(0.73,0.97,t) if burst else smoothstep(0.03,0.44,t)
	var radius := lerpf(0.52,1.27,phase) if burst else lerpf(1.25,0.12,phase)
	for i in sparks.size():
		var angle := TAU * i / sparks.size() + phase * 1.8
		var spark := sparks[i]
		spark.visible = phase > 0.0 and phase < 1.0
		spark.position = Vector3(cos(angle)*radius,0.65+0.35*sin(3*angle+i),sin(angle)*radius)
		spark.rotation.z = angle
		spark.scale = Vector3.ONE * maxf(0.01,sin(PI*phase))
