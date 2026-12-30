extends RefCounted

const Catalog = preload("res://content/monsters/catalog.gd")
const FILE := "user://monster_dice.cfg"
const CAPACITY := 2
var slots: Array[int] = [-1, -1]

func _init() -> void:
	var config := ConfigFile.new()
	if config.load(FILE) != OK:
		return
	for i in CAPACITY:
		var id: String = str(config.get_value("dice", str(i), ""))
		for j in Catalog.ALL.size():
			if Catalog.ALL[j].id == id and Catalog.fits(slots,i,j):
				slots[i] = j
				break

func count() -> int:
	return CAPACITY - slots.count(-1)

func set_slot(slot: int, monster: int) -> Error:
	if slot < 0 or slot >= CAPACITY or monster < -1 or monster >= Catalog.ALL.size():
		return ERR_INVALID_PARAMETER
	if monster >= 0 and slots.has(monster) and slots[slot] != monster:
		return ERR_ALREADY_EXISTS
	if monster >= 0 and not Catalog.fits(slots,slot,monster):
		return ERR_PARAMETER_RANGE_ERROR
	var config := ConfigFile.new()
	for i in CAPACITY:
		var index := monster if i == slot else slots[i]
		if index >= 0:
			config.set_value("dice", str(i), Catalog.ALL[index].id)
	var result := config.save(FILE)
	if result == OK:
		slots[slot] = monster
	return result
