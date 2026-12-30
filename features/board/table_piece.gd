extends Node3D

# All geometry sits above the tile. The tabletop camera stays exactly overhead.
const GOLD = Color("efbb66")
const INK = Color("23384b")
const LIBRARIES := {
	"道具":preload("res://assets/models/props/items.glb"),
	"Buff":preload("res://assets/models/props/buffs.glb"),
	"场地":preload("res://assets/models/props/terrain.glb")
}
static var libraries := {}
var prop_height := 0.0
# Rest height in Blender units and tabletop scale, adjusted for each silhouette.
const ACES := {
	"ember_drake":Vector2(2.00,0.206), "storm_griffin":Vector2(2.04,0.201),
	"reef_whale":Vector2(2.10,0.228), "thorn_abbey":Vector2(2.21,0.209),
	"abyss_lord":Vector2(2.34,0.206), "sand_regent":Vector2(2.16,0.217), "drum_lancer":Vector2(2.07,0.207)
}
var animator: AnimationPlayer
var crown: Node3D
var foot: Node3D
var is_core := false
var health_bar: Sprite3D
var status_shell: MeshInstance3D
var shell_material: ShaderMaterial
var battle_zoom := 0.
var shown_hp := -1
static var materials := {}
static var lighting: Shader

static func _paint(tint: Color) -> ShaderMaterial:
	if not lighting:
		lighting = Shader.new()
		lighting.code = """
shader_type spatial;
render_mode unshaded;
uniform vec4 tint : source_color;
void fragment() {
	float light = dot(normalize(NORMAL),normalize(vec3(-0.54,0.63,0.66)));
	float shine = pow(max(0.0,dot(normalize(NORMAL),normalize(vec3(-0.36,0.27,0.89)))),20.0);
	float rim = pow(1.0-abs(NORMAL.z),3.0);
	ALBEDO = tint.rgb * (0.38 + 0.72 * smoothstep(-0.45,0.92,light)) + vec3(1.0,0.84,0.54)*(shine*0.48+rim*0.105);
}
"""
	if not materials.has(tint):
		var mat := ShaderMaterial.new()
		mat.shader = lighting
		mat.set_shader_parameter("tint",tint)
		materials[tint] = mat
	return materials[tint]

func _part(parent: Node3D, mesh: PrimitiveMesh, pos: Vector3, tint: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	mesh.material = _paint(tint)
	part.mesh = mesh
	part.position = pos
	parent.add_child(part)
	return part

func _cone(parent: Node3D, pos: Vector3, bottom: float, top: float, height: float, tint: Color, sides := 12) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return _part(parent,mesh,pos,tint)

func _pedestal(tint: Color, monster: bool) -> void:
	var size_factor := 1.0 if monster else 0.81
	foot = Node3D.new()
	add_child(foot)
	foot.scale = Vector3(size_factor,1.0,size_factor)
	var sides := 32 if monster else (4 if tint == GOLD else 6)
	for band in [[0.06,0.45,0.47,0.12,INK],[0.16,0.47,0.43,0.08,tint],
			[0.215,0.43,0.40,0.035,GOLD],[0.276,0.40,0.18,0.09,INK]]:
		var layer := _cone(foot,Vector3.UP*float(band[0]),band[1],band[2],band[3],band[4],sides)
		if sides == 4:
			layer.rotation.y = PI/4
			layer.scale = Vector3(1.24,1,1.24)
	var shade := _cone(self,Vector3(0.04,0.009,0.19),0.455,0.455,0.008,Color("2e2131"),24)
	shade.scale = Vector3(size_factor,1,0.65*size_factor)
	var shadow_material := StandardMaterial3D.new()
	shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_material.albedo_color = Color(0.08,0.05,0.12,0.32)
	shade.material_override = shadow_material
	_cone(foot,Vector3.UP*0.398,0.195,0.126,0.16,tint,12)
	_cone(foot,Vector3.UP*0.49,0.142,0.228,0.065,GOLD,20)
	_cone(foot,Vector3.UP*0.54,0.238,0.197,0.05,INK,20)

func _build_monster(key: String) -> void:
	var folder := "aces" if ACES.has(key) else "monsters"
	var scene := load("res://assets/models/%s/%s.glb" % [folder,key]) as PackedScene
	var model := scene.instantiate() as Node3D
	crown = Node3D.new()
	add_child(crown)
	crown.add_child(model)
	var dimensions: Vector2 = ACES.get(key,Vector2(2.0,0.213))
	model.scale = Vector3.ONE*dimensions.y
	model.position.y = -dimensions.x*dimensions.y
	_light_model(model)
	animator = model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	for clip in ["Idle","Move"]:
		animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	animator.animation_finished.connect(_resume_idle)
	animate("Idle")

func _light_model(model: Node3D) -> void:
	# The board uses its own camera-space lighting instead of scene lights.
	for figure: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		for idx in figure.mesh.get_surface_count():
			var mat := figure.mesh.surface_get_material(idx) as StandardMaterial3D
			if mat:
				figure.set_surface_override_material(idx,_paint(mat.albedo_color))

func _resume_idle(_clip: StringName) -> void:
	animate("Idle")

func animate(clip: StringName, speed := 1.0) -> void:
	if animator:
		animator.play(clip,0.055 if animator.is_playing() else 0.0,speed)

func _build_prop(kind: String, key: String, variant: int) -> void:
	# The Blender collections use display positions. Only share the local meshes.
	if not libraries.has(kind):
		var collection: Node = LIBRARIES[kind].instantiate()
		var meshes := {}
		for source: MeshInstance3D in collection.get_children():
			meshes[String(source.name).trim_prefix("Token_")] = source.mesh
		libraries[kind] = meshes
		collection.free()
	var figure := MeshInstance3D.new()
	figure.mesh = libraries[kind][key]
	var bounds := figure.mesh.get_aabb()
	var land := kind == "场地"
	var factor := (0.87 if land else 0.72)/bounds.size[bounds.size.max_axis_index()]
	figure.scale = Vector3.ONE*factor
	figure.position = -bounds.get_center()*factor
	prop_height = bounds.size.y*factor*0.5
	if land:
		figure.position.y += prop_height
		foot.add_child(figure)
		_light_model(foot)
		if key in ["forest","grass","crag","ice","volcano"]:
			foot.rotation.y = (variant%5-2)*0.13
	else:
		crown = Node3D.new()
		add_child(crown)
		crown.add_child(figure)
		_light_model(crown)

func build(_texture: Texture2D, kind: String, key: String, variant_id: int, team: int) -> void:
	var monster := kind == "召唤"
	var land := kind == "场地"
	var tint := Color("b892ff") if kind == "Buff" else GOLD
	if monster:
		tint = Color("15d8ba") if team == 0 else Color("ff5043")
	if land:
		foot = Node3D.new()
		add_child(foot)
	else:
		_pedestal(tint,monster)
	if monster:
		_build_monster(key)
	else:
		_build_prop(kind,key,variant_id)
	pose(0.0)
	scale = Vector3.ONE*0.12
	create_tween().tween_property(self,"scale",Vector3.ONE,0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func pose(zoom: float) -> void:
	battle_zoom = zoom
	_update_shell()
	# Tip the base toward the overhead camera, keeping the contact point in its cell.
	var lift := 1.0-smoothstep(0.0,0.75,zoom)
	if is_core:
		foot.rotation = Vector3(-0.56*lift,-0.36*zoom,0)
		foot.scale.y = lerpf(0.221,0.34,zoom)
		foot.position = Vector3(0,0.247,0.082)*lift
		return
	var land := crown == null
	foot.rotation.x = -lift*(0.77 if land else 0.88)
	foot.position = Vector3(0,0.33,0.17)*lift
	if land:
		foot.position = Vector3(0,0.18,prop_height*0.69)*lift
		foot.scale = Vector3(1.05,1.05,1.05)
	if animator:
		crown.position = Vector3(0,1.04,-0.055*lift)
		crown.rotation = Vector3(lerpf(-1.17,-0.31,zoom),-0.48*zoom,0)
		crown.scale = Vector3.ONE*lerpf(1.0,1.13,zoom)
	elif crown:
		crown.position = Vector3(0,0.56+prop_height,-0.056*lift)
		crown.rotation = Vector3(lerpf(-1.16,-0.26,zoom),-0.47*zoom,0)

func sync_status(effects: Dictionary) -> void:
	if health_bar:
		health_bar.scale.x = 1. if effects.is_empty() else .61
	var guard := effects.has("guard")
	var mist := effects.has("mist")
	if not guard and not mist:
		if status_shell:
			status_shell.queue_free()
			status_shell = null
			shell_material = null
		return
	if not status_shell:
		status_shell = MeshInstance3D.new()
		var orb := SphereMesh.new()
		orb.radius = .515
		orb.height = 1.24
		orb.radial_segments = 32
		orb.rings = 16
		status_shell.mesh = orb
		status_shell.position.y = .91
		status_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell_material = ShaderMaterial.new()
		shell_material.shader = preload("res://features/board/status_shell.gdshader")
		shell_material.set_shader_parameter("phase",float(get_instance_id()%89))
		status_shell.material_override = shell_material
		add_child(status_shell)
	shell_material.set_shader_parameter("guard",float(guard))
	shell_material.set_shader_parameter("mist",float(mist))
	_update_shell()

func _update_shell() -> void:
	if status_shell:
		status_shell.visible = battle_zoom>.03
		shell_material.set_shader_parameter("strength",battle_zoom)

# Billboard stays readable during movement and the combat camera transition.
func set_health(hp: int, maximum: int, team: int) -> void:
	if shown_hp == hp:
		return
	shown_hp = hp
	if not health_bar:
		health_bar = Sprite3D.new()
		health_bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		health_bar.no_depth_test = true
		health_bar.render_priority = 9
		health_bar.pixel_size = 0.008
		health_bar.position = Vector3(0,1.72,-0.48)
		add_child(health_bar)
	var bar := Image.create(104,14,false,Image.FORMAT_RGBA8)
	bar.fill(Color("0a1724"))
	bar.fill_rect(Rect2i(3,3,98,8),Color("4b4651"))
	var width := roundi(98.0*hp/maximum)
	if width > 0:
		var fill := Color("40ebae") if team == 0 else Color("ff6259")
		bar.fill_rect(Rect2i(3,3,width,8),fill)
		bar.fill_rect(Rect2i(3,3,width,2),fill.lightened(0.45))
	health_bar.texture = ImageTexture.create_from_image(bar)

# The badges follow the piece in both the overhead and combat cameras.
func show_gear(entries: Array[Dictionary]) -> void:
	for old in get_children():
		if old.has_meta("badge"):
			old.queue_free()
	for i in entries.size():
		var badge := Sprite3D.new()
		var drop: RefCounted = entries[i].drop
		badge.set_meta("badge",true)
		badge.texture = _face_texture(drop.artwork())
		badge.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		badge.shaded = false
		badge.no_depth_test = true
		badge.render_priority = 8
		badge.pixel_size = 0.255 / badge.texture.get_width()
		badge.position = Vector3((i-(entries.size()-1)*0.5)*0.255,1.49,-0.275)
		add_child(badge)

const KEEPS := [
	preload("res://assets/models/cores/tide_keep.glb"),
	preload("res://assets/models/cores/infernal_keep.glb")
]

func build_core(team: int) -> void:
	is_core = true
	foot = KEEPS[team].instantiate() as Node3D
	add_child(foot)
	foot.scale = Vector3.ONE*0.221
	_light_model(foot)
	var orbit := foot.find_child("AnimationPlayer",true,false) as AnimationPlayer
	orbit.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
	orbit.play("Idle")
	pose(0.0)

static var faces := {}

static func _face_texture(texture: Texture2D) -> Texture2D:
	if not faces.has(texture):
		var image := texture.get_image()
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		image.clear_mipmaps()
		image.resize(128,128,Image.INTERPOLATE_LANCZOS)
		image.fix_alpha_edges()
		image.generate_mipmaps()
		faces[texture] = ImageTexture.create_from_image(image)
	return faces[texture]
