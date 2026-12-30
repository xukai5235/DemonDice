extends Node3D

const Piece = preload("res://features/board/table_piece.gd")
const Library = preload("res://assets/models/props/altars.glb")
const Ring = preload("res://features/board/altar_ring.gdshader")
const COLORS = [Color("ff5327"),Color("42ffa0"),Color("56daff")]
const Buffs = preload("res://content/buffs/catalog.gd")

static func style_for(id: String) -> int:
	return ["进攻","防护","机动"].find(Buffs.ALL[id].group)

var base := MeshInstance3D.new()
var crest := MeshInstance3D.new()
var ring := ShaderMaterial.new()
var sparks: Array[MeshInstance3D] = []
var kind := -1
var power := 0.0
var elapsed := 0.0
var board: SubViewportContainer
var cell: Vector2i

func _ready() -> void:
	add_child(base)
	add_child(crest)
	var circle := MeshInstance3D.new()
	circle.mesh = PlaneMesh.new()
	circle.scale = Vector3.ONE*0.5
	circle.position.y = 0.15
	ring.shader = Ring
	circle.material_override = ring
	add_child(circle)
	for i in 8:
		var spark := MeshInstance3D.new()
		var gem := PrismMesh.new()
		gem.size = Vector3(0.05,0.08,0.05)
		spark.mesh = gem
		sparks.append(spark)
		add_child(spark)

func update_status(altar: Dictionary, turn: int) -> void:
	var wait := maxi(0,altar.ready-turn)
	var locked := turn<4
	var style := style_for(altar.next if altar.claimed>=0 else altar.effect)
	var energy := 0.0
	if not locked:
		energy = 1.0 if wait==0 else (0.35 if wait==1 else 0.0)
	ring.set_shader_parameter("progress",0.0 if locked else 1.0-wait/4.0)
	if kind==style and power==energy:
		return
	kind = style
	power = energy
	ring.set_shader_parameter("tint",COLORS[kind])
	ring.set_shader_parameter("power",power)
	ring.set_shader_parameter("kind",kind)
	var models := Library.instantiate()
	for node: MeshInstance3D in [base,crest]:
		var key := ("Base" if node==base else "Crest")+str(kind)
		node.mesh = models.get_node(key).mesh
		for index in node.mesh.get_surface_count():
			var mat := node.mesh.surface_get_material(index) as StandardMaterial3D
			var c := mat.albedo_color
			var tint := Color("313038").lerp(Color("aea799"),c.get_luminance()).lerp(c,power)
			node.set_surface_override_material(index,Piece._paint(tint))
	models.free()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = COLORS[kind].lerp(Color.WHITE,0.2)
	for spark in sparks:
		spark.material_override = glow

func _process(delta: float) -> void:
	elapsed += delta
	var trial: bool = board.status_layer.trial_piece!=null
	var occupied: bool = cell in board.fighters or (trial and cell==board.trial_end)
	var fade := 0.85 if occupied else 0.0
	crest.transparency = fade
	base.transparency = fade
	crest.position.y = -0.20 if occupied else power*0.052*sin(3.0*elapsed)
	crest.rotation.y = power*sin(elapsed)*(0.42 if kind==1 else 0.09)
	for i in sparks.size():
		var spark := sparks[i]
		spark.visible = power>0 and not occupied
		if not spark.visible:
			continue
		var t := fmod(elapsed*0.85+i/8.0,1.0)
		var a: float = i*2.4 + t*[0.18,0.67,2.9][kind]
		var radius := 0.36-0.17*t if kind!=2 else 0.31+t*0.11
		spark.position = Vector3(cos(a)*radius,0.18+0.35*t,sin(a)*radius-0.1*t)
		spark.rotation.y = a
		spark.scale = Vector3(1,1,2 if kind==0 else 1)*sin(PI*t)*power

func collect(blessing: String) -> void:
	var style := style_for(blessing)
	GameAudio.cue("absorb",[0.85,1.06,1.24][style])
	var flash := sparks[0].material_override.duplicate() as StandardMaterial3D
	flash.albedo_color = COLORS[style].lerp(Color.WHITE,0.2)
	for i in 12:
		var mote := MeshInstance3D.new()
		mote.mesh = sparks[0].mesh
		mote.material_override = flash
		add_child(mote)
		var dir := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/12)
		mote.position = dir*0.39+Vector3.UP*0.25
		var flight := create_tween()
		flight.tween_property(mote,"position",dir*0.58+Vector3.UP*0.78,0.19)
		flight.tween_property(mote,"position",Vector3.UP*0.85,0.28+i*0.016).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		flight.tween_callback(mote.queue_free)
