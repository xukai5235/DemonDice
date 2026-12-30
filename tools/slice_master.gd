extends SceneTree

const BASE = "res://docs/art/master/"
const REGIONS := [
	Rect2i(0,0,393,390),Rect2i(419,0,344,390),Rect2i(777,0,435,390),
	Rect2i(1178,0,398,390),Rect2i(1578,0,405,390),
	Rect2i(0,391,379,402),Rect2i(379,391,386,402),Rect2i(765,391,439,402),
	Rect2i(1185,391,398,402),Rect2i(1584,391,399,402)]



func _initialize() -> void:
	call_deferred("_slice")

func _slice() -> void:
	for player in root.get_node("GameAudio").music.values():
		player.stop()
	var proof := Image.create_empty(1100,1230,false,Image.FORMAT_RGBA8)
	proof.fill(Color("192534"))
	var row_y := 12
	var slots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BASE+"slots.json"))
	for group in slots:
		var image := Image.load_from_file(BASE+group+".png")
		if image == null or image.is_empty():
			quit(1)
			return
		var folder: String = "monsters" if group in ["first","master"] else group
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/"+folder))
		for i in slots[group].size():
			var rect := _region(group,i)
			var cell := image.get_region(rect)
			if group == "master" and i in [2,3,7,8]:
				var boundary := 116 if i < 5 else 204
				var cut := 1178 if i < 5 else 1185
				if i in [2,7]:
					cell.fill_rect(Rect2i(cut-rect.position.x,boundary,rect.end.x-cut,rect.size.y-boundary),Color.TRANSPARENT)
				else:
					cell.fill_rect(Rect2i(0,0,REGIONS[i-1].end.x-cut,boundary),Color.TRANSPARENT)
			var side := maxi(rect.size.x,rect.size.y)+(32 if folder=="monsters" else 8)
			var square := Image.create_empty(side,side,false,Image.FORMAT_RGBA8)
			cell.convert(Image.FORMAT_RGBA8)
			square.blit_rect(cell,Rect2i(Vector2i.ZERO,cell.get_size()),(square.get_size()-cell.get_size())/2)
			var thumb := square.duplicate() as Image
			var cols := 5 if folder == "monsters" else (12 if folder == "items" else 11)
			var step := 1080/cols
			thumb.resize(step-8,step-8,Image.INTERPOLATE_LANCZOS)
			proof.blend_rect(thumb,Rect2i(Vector2i.ZERO,thumb.get_size()),Vector2i(14+(i%cols)*step,row_y+(i/cols)*step))
			var path := "res://assets/%s/%s.png" % [folder,slots[group][i]]
			if square.save_png(path) != OK:
				quit(1)
				return
		row_y += 433 if folder == "monsters" else (187 if folder == "items" else 107)
		if folder == "monsters":
			row_y += 3
		print(group,"  ",slots[group].size())
	proof.get_region(Rect2i(0,0,1100,row_y+5)).save_png(BASE+"overview.png")
	await process_frame
	quit()

func _region(group: String, index: int) -> Rect2i:
	if group == "master":
		return REGIONS[index]
	if group == "first":
		var xs := [0,374,714,1067,1404,1774] if index < 5 else [0,375,710,1049,1420,1774]
		var col := index%5
		return Rect2i(xs[col],0 if index < 5 else 444,xs[col+1]-xs[col],444 if index < 5 else 443)
	var columns := 6 if group == "items" else 4
	var pitch := 256 if group == "items" else 362
	return Rect2i(index%columns*pitch,floori(float(index)/columns)*pitch,pitch,pitch)
