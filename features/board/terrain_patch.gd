extends RefCounted

const Land = preload("res://content/terrain/catalog.gd")
const Piece = preload("res://features/board/table_piece.gd")
const SIDES = [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
const CORNERS = [Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(1,1)]
const TRIANGLES = [0,1,2,2,1,3]
const SURFACE = preload("res://features/board/terrain_patch.gdshader")
var cells: Array[Vector2i] = []
var key: String
var surface := MeshInstance3D.new()
var icons := {}

func build(view, start: Vector2i, tiles: Dictionary) -> void:
	key = tiles[start].key
	cells.append(start)
	var i := 0
	var center := Vector2.ZERO
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	while i<cells.size():
		var c := cells[i]
		center += Vector2(c)
		var sides := 0
		var corners := 0
		for j in 4:
			var next: Vector2i = c+SIDES[j]
			if not tiles.has(next) or tiles[next].key!=key:
				sides |= 1<<j
			elif not view.regions.has(next):
				view.regions[next] = self
				cells.append(next)
			var diag: Vector2i = c+CORNERS[j]
			if not tiles.has(diag) or tiles[diag].key!=key:
				corners |= 1<<j
		for index in TRIANGLES:
			var offset := Vector2(CORNERS[index])*0.5
			builder.set_uv(offset+Vector2.ONE*0.5)
			builder.set_uv2(Vector2(sides,corners))
			builder.add_vertex(view._point(c,0.151)+Vector3(offset.x,0,offset.y)*view.perspective)
		i += 1
	center /= cells.size()
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE
	mat.set_shader_parameter("tint",Land.ALL[key].tint)
	var biome := 0
	if key in ["grass","forest","garden","thorn","bog"]:
		biome = 1
	elif key in ["spring","ice","charge","font","fog"]:
		biome = 2
	elif key in ["volcano","burn","lava"]:
		biome = 3
	mat.set_shader_parameter("biome",biome)
	surface.mesh = builder.commit()
	surface.material_override = mat
	view.table.add_child(surface)
	var best := start
	for cell in cells:
		if Vector2(cell).distance_squared_to(center)<Vector2(best).distance_squared_to(center):
			best = cell
	for cell in cells:
		if cell!=best and key!="gate":
			continue
		var piece := Piece.new()
		surface.add_child(piece)
		piece.position = view._point(cell,0.16)
		piece.build(null,"场地",key,cell.x+cell.y*view.GRID.x,tiles[cell].team)
		piece.visible = not view.fighters.has(cell) and not view.pieces.has(cell)
		icons[cell] = piece
		view.landmarks[cell] = piece

func remove(view) -> void:
	for cell in icons:
		view.landmarks.erase(cell)
	surface.hide()
	surface.queue_free()
