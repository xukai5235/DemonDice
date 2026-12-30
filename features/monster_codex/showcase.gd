extends SubViewportContainer

const Piece = preload("res://features/board/table_piece.gd")
const Catalog = preload("res://content/monsters/catalog.gd")
const Spell = preload("res://features/monster_codex/spell_preview.gd")
var spell: Spell
const FX = preload("res://features/board/duel_fx.gd")
const Die = preload("res://features/dice/roll_stage.gd")
const Data = preload("res://features/dice/die_result.gd")
var stage := SubViewport.new()
var camera := Camera3D.new()
var piece: Piece
var die: Die
var swing: Tween
var entry: Dictionary
var dragging := false
var facing := -0.24
var pivot := Node3D.new()

func _ready() -> void:
	stretch = true
	stage.own_world_3d = true
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_4X
	add_child(stage)
	stage.add_child(camera)
	stage.add_child(pivot)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.91
	camera.position = Vector3(0,2.3,8)
	camera.look_at(Vector3(0,.82,0))
	clip_contents = true
	mouse_default_cursor_shape = Control.CURSOR_DRAG

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		dragging = event.pressed
	elif dragging and piece and event is InputEventMouseMotion:
		facing += event.relative.x*.014
		piece.rotation.y = facing

func display(index: int) -> void:
	if piece:
		piece.queue_free()
	entry = Catalog.ALL[index]
	piece = Piece.new()
	pivot.add_child(piece)
	piece.build(null,"召唤",entry.id,0,0)
	piece.pose(1.)
	piece.crown.rotation = Vector3.ZERO
	piece.rotation.y = facing

func play_action(action: String) -> void:
	if not piece:
		return
	if is_instance_valid(spell):
		spell.queue_free()
	if swing:
		swing.kill()
	piece.position = Vector3.ZERO
	piece.animate("Attack" if action=="Skill" else action)
	if action=="Move":
		swing = create_tween().set_loops()
		swing.tween_property(piece,"position:x",.26,.55).from(-.26)
		swing.tween_property(piece,"position:x",-.26,.55)
	elif action=="Skill":
		GameAudio.accent("summon")
		swing = create_tween()
		swing.tween_interval(.21)
		swing.tween_callback(_cast)

func _cast() -> void:
	spell = Spell.new()
	add_child(spell)
	spell.position = size*.5
	spell.play(entry)

func _burst() -> void:
	var fx := FX.new()
	add_child(fx)
	fx.position = size*.5
	fx.reveal(entry.element,entry.tier,true)

func prepare_die() -> void:
	if piece:
		piece.hide()
		piece.queue_free()
		piece = null
	if die:
		die.queue_free()
	pivot.position = Vector3.ZERO
	camera.size = 4.8
	camera.position = Vector3(0,6,6)
	camera.look_at(Vector3(0,.5,0))
	die = Die.new()
	stage.add_child(die)
	die.setup(Data.new(0,0))
	die.show()
	die.position.y = .38
	die.rotation.y = -.55

func _throw(t: float) -> void:
	var height := 1.5*sin(PI*t/.67) if t<.67 else .34*sin(PI*(t-.67)/.33)
	var basis_at_t := Basis.from_euler(Vector3(TAU*t,TAU*t-.55*(1.-t),TAU*t))
	var center := Vector3(-2.6*(1.-t),.5+height,1.3*(1.-t))
	die.transform = Transform3D(basis_at_t,center-basis_at_t*Vector3.UP*.5)

func summon(index: int) -> void:
	prepare_die()
	GameAudio.cue("cast")
	var toss := create_tween()
	toss.tween_method(_throw,0.,1.,.85)
	await toss.finished
	GameAudio.cue("unfold")
	await die.unfold()
	display(index)
	pivot.position.y = .07
	GameAudio.cue("reveal")
	_burst()
	var rise := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	rise.tween_property(camera,"size",2.55,.56)
	rise.tween_property(camera,"rotation:x",-.24,.56)
	rise.tween_property(camera,"position",Vector3(0,2.84,8),.56)
	await rise.finished
