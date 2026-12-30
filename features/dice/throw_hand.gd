extends Node3D

signal released

const CREAM = Color("fff0d4")
const SEAM = Color("bd8c63")
const CLOTH = Color("235269")
const JADE = Color("269990")
const GOLD = Color("edb854")
const Board = preload("res://features/board/board_view.gd")
const HAND_SCALE := 2.0
const REST = Vector3(1.5,3.85,Board.CENTER.y-0.25)
var wrist := Node3D.new()
var palm := Node3D.new()
var fingers: Array[Node3D] = []
var thumb: Array[Node3D] = []
var sockets: Array[Node3D] = []
var held := false
var grip := 0.0
var clock := 0.0
var casting := false
var target := REST
var aim_yaw := 0.25
var launch_from := REST
var launch_yaw := 0.0
var shade := Shader.new()
var shadow := MeshInstance3D.new()

func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var joint := Node3D.new()
	parent.add_child(joint)
	joint.position = pos
	return joint

# Elliptical cross sections follow the forearm, palm and individual phalanges.
# Each profile gives the local Z coordinate and the two radii.
func _loft(parent: Node3D, profile: Array, tint: Color) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 20
	for j in profile.size():
		var section: Vector3 = profile[j]
		for i in SIDES:
			var angle := TAU*i/SIDES
			mesh.add_vertex(Vector3(section.y*cos(angle),section.z*sin(angle),section.x))
			if j == 0:
				continue
			var a := (j-1)*SIDES+i
			var b := (j-1)*SIDES+(i+1)%SIDES
			for index in [a,a+SIDES,b,b,a+SIDES,b+SIDES]:
				mesh.add_index(index)
	# Profiles run from the fingertips toward the elbow.
	mesh.generate_normals()
	var part := MeshInstance3D.new()
	part.mesh = mesh.commit()
	var mat := ShaderMaterial.new()
	mat.shader = shade
	mat.set_shader_parameter("tint",tint)
	part.material_override = mat
	parent.add_child(part)

func _band(parent: Node3D, z: float, width: float, r: float, tint: Color) -> void:
	_loft(parent,[Vector3(z-width,r*0.9,r*0.74),Vector3(z-width*0.76,r,r*0.84),
		Vector3(z+width*0.76,r,r*0.84),Vector3(z+width,r*0.9,r*0.74)],tint)

func _digit(root: Node3D, pos: Vector3, lengths: Vector3, radius: float, chain: Array[Node3D]) -> void:
	for i in 3:
		root = _joint(root,pos)
		chain.append(root)
		var length := lengths[i]
		var r := radius*(1.0-i*0.07)
		_loft(root,[Vector3(-length-r*0.78,0.001,0.001),Vector3(-length-r*0.57,r*0.72,r*0.69),
			Vector3(-length,r*0.95,r*0.93),Vector3(-length*0.42,r,r*0.96),
			Vector3(0,r*1.03,r),Vector3(r*0.65,r*0.72,r*0.7),Vector3(r*0.87,0.001,0.001)],CREAM)
		if i > 0:
			_band(root,-0.06,0.014,r*1.05,SEAM)
		pos = Vector3(0,0,-length)

func _ready() -> void:
	shade.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 tint : source_color;
void fragment(){
	vec3 n = normalize(NORMAL);
	if (n.z < 0.0) n = -n;
	float diffuse = dot(n,normalize(vec3(-0.47,0.64,0.75)));
	float edge = smoothstep(0.04,0.28,n.z);
	vec3 lit = tint.rgb * (0.49 + 0.49*smoothstep(-0.42,0.83,diffuse));
	ALBEDO = mix(vec3(0.025,0.055,0.08),lit,edge);
}
"""
	add_child(wrist)
	wrist.scale = Vector3.ONE*HAND_SCALE
	wrist.add_child(palm)
	_loft(wrist,[Vector3(-0.12,0.43,0.30),Vector3(0.55,0.53,0.43),
		Vector3(1.35,0.63,0.51),Vector3(6.0,0.88,0.72)],CLOTH)
	_band(wrist,0.34,0.26,0.62,JADE)
	for z in [0.10,0.54]:
		_band(wrist,z,0.056,0.635,GOLD)
	_loft(palm,[Vector3(-1.76,0.05,0.03),Vector3(-1.63,0.63,0.15),
		Vector3(-1.43,0.775,0.225),Vector3(-0.92,0.75,0.27),Vector3(-0.48,0.65,0.31),
		Vector3(-0.12,0.46,0.295),Vector3(0.24,0.43,0.29)],CREAM)
	_digit(palm,Vector3(-0.56,0,-1.36),Vector3(0.42,0.31,0.26),0.161,fingers)
	_digit(palm,Vector3(-0.205,0,-1.52),Vector3(0.56,0.39,0.31),0.187,fingers)
	_digit(palm,Vector3(0.174,0,-1.56),Vector3(0.60,0.44,0.33),0.194,fingers)
	_digit(palm,Vector3(0.55,0,-1.48),Vector3(0.54,0.39,0.30),0.184,fingers)
	_digit(palm,Vector3(0.39,0.05,-0.38),Vector3(0.52,0.42,0.34),0.239,thumb)
	for i in 2:
		# Scale the grip spacing with the glove, keeping each die in board units.
		var socket := _joint(palm,Vector3.ZERO)
		socket.scale = Vector3.ONE/HAND_SCALE
		sockets.append(socket)
	var disc := SphereMesh.new()
	disc.radius = 0.5
	disc.height = 1.0
	shadow.mesh = disc
	var ink := StandardMaterial3D.new()
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color("19364d34")
	shadow.material_override = ink
	add_child(shadow)
	hide()

func take() -> void:
	held = false
	casting = false
	grip = 0.0
	clock = 0.0
	position = REST+Vector3(0.75,0,5.8)
	wrist.rotation.y = 0.25
	_pose(0.0)
	show()

func track(point: Vector3, grid: Vector2i) -> void:
	var center := grid/2
	target = Vector3(clampf(point.x+1.25,2.5-center.x,center.x-2.5),REST.y,minf(point.z+4.2,center.y-1.0))
	aim_yaw = clampf((target.x-point.x)*0.16,-0.48,0.68)

func _process(delta: float) -> void:
	if casting or not visible:
		return
	clock += delta
	grip = move_toward(grip,1.0 if held else 0.0,delta*5.5)
	var follow := 1.0-exp(-15.0*delta)
	position = position.lerp(target,follow)
	wrist.rotation.y = lerp_angle(wrist.rotation.y,aim_yaw,follow)
	_pose(0.0)

func _pose(t: float) -> void:
	if casting:
		var settle := smoothstep(0.0,0.20,t)
		position = launch_from.lerp(target,settle)
		wrist.rotation.y = lerp_angle(launch_yaw,aim_yaw,settle)
	var draw_back := smoothstep(0.0,0.21,t)*(1.0-smoothstep(0.21,0.46,t))
	var push := smoothstep(0.19,0.54,t)
	var recover := smoothstep(0.57,1.0,t)
	var open := smoothstep(0.26,0.49,t)
	var squeeze := lerpf(grip,1.0,smoothstep(0.0,0.21,t))
	var shake := sin(clock*15.0)*grip*(1.0-push)
	wrist.position = Vector3(0.12*shake+0.95*recover,0.06*sin(clock*3.0)+0.35*push,
		0.12*shake+0.46*draw_back-1.14*push+9.5*recover)
	wrist.rotation.z = PI-0.18-0.22*squeeze+0.08*shake+0.51*push
	palm.rotation.x = 0.07-0.23*draw_back+0.24*push
	palm.rotation.y = 0.08*shake-0.12*draw_back+0.15*push
	for i in 4:
		var curl := (0.82+0.18*squeeze)*(1.0-smoothstep(0.245+i*0.016,0.48+i*0.014,t))
		var base := fingers[3*i]
		base.rotation.y = (1.5-i)*(0.055+0.11*open)
		base.rotation.x = 1.01*curl+0.08+0.10*recover
		fingers[3*i+1].rotation.x = 1.24*curl+0.12+0.18*recover
		fingers[3*i+2].rotation.x = 0.78*curl+0.10
	thumb[0].rotation = Vector3(0.49,-1.02-open*0.25,-0.17)
	thumb[1].rotation = Vector3(0.47,0.72+0.46*squeeze-0.63*open,0)
	thumb[2].rotation.y = 0.53+0.52*squeeze-0.82*open
	shadow.position = wrist.position+Vector3(0,0,-0.85*HAND_SCALE).rotated(Vector3.UP,wrist.rotation.y)
	shadow.position.y = 0.19-position.y
	shadow.rotation.y = wrist.rotation.y
	shadow.scale = Vector3(1.65*HAND_SCALE,0.012,2.75*HAND_SCALE)
	for i in sockets.size():
		var seat := sockets[i]
		seat.position = Vector3((i-0.5)*0.58,0.30,-1.02)
		seat.position.y += 0.28*smoothstep(0.33,0.46,t)
		seat.position.z += 0.042*shake-0.41*smoothstep(0.28,0.48,t)
		seat.rotation.y = (i-0.5)*0.10+0.045*shake

const RELEASE := 0.43

func cast(grid: Vector2i, deploying: bool, edge: float) -> void:
	launch_from = position
	launch_yaw = wrist.rotation.y
	casting = true
	held = false
	# Sample the release pose before the wind-up. Move the whole grip, keeping
	# both rotating cubes inside the walls in the thrower's coordinate system.
	_pose(RELEASE)
	var half := Vector2(grid)*0.5
	var margin := edge*sqrt(3.0)*0.5+0.03
	var lower := Vector2(-half.x,0.5 if deploying else -half.y)+Vector2.ONE*margin
	var upper := half-Vector2.ONE*margin
	var shift := Vector2.ZERO
	for socket in sockets:
		var center := (transform*wrist.transform*palm.transform*socket.transform)*(Vector3.UP*edge*0.5)
		var point := Vector2(center.x,center.z)+shift
		shift += point.clamp(lower,upper)-point
	target += Vector3(shift.x,0,shift.y)
	_pose(0.0)
	var motion := create_tween()
	motion.tween_method(_pose,0.0,RELEASE,0.29)
	motion.tween_callback(released.emit)
	motion.tween_method(_pose,RELEASE,1.0,0.46)
	motion.tween_callback(hide)
