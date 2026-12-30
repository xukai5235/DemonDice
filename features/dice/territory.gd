extends RefCounted

const NAMES := ["孤立","支援","优势","控制","统治"]
const BONUS := [Vector2i.ZERO,Vector2i(0,1),Vector2i(1,1),Vector2i(1,2),Vector2i(2,2)]
var owners := {}

func count(center: Vector2i, side: int) -> int:
	var total := 0
	for x in range(-3,4):
		var span := 3-absi(x)
		for y in range(-span,span+1):
			total += int(owners.get(center+Vector2i(x,y),-1)==side)
	return total

static func tier(total: int) -> int:
	return clampi((total-1)/5,0,4)

static func bonus(total: int) -> Vector2i:
	return BONUS[tier(total)]

func at(center: Vector2i, side: int) -> Vector2i:
	return bonus(count(center,side))
