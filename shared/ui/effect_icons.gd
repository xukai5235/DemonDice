extends RefCounted

# Small vector emblems on a 64-unit grid. Secondary paths are enamel inlays.
const SHAPES = {
	"last":["M32 58L8 29L12 13L25 10L32 19L39 10L52 13L56 29Z", "M30 22V30H21V36H30V44H35V36H43V30H35V22Z"],
	"reset":["M52 24A23 23 0 1 0 54 42L45 39A14 14 0 1 1 42 26L33 29L57 34L55 13Z", "M32 21L39 34L32 44L25 34Z"],
	"again":["M6 12L32 32L6 52ZM32 12L58 32L32 52Z", "M11 23L22 32L11 41Z"],
	"clean":["M32 3L39 24L59 32L39 40L32 61L25 40L5 32L25 24Z", "M9 5L17 14L9 22L2 14ZM51 42L61 51L51 60L44 51Z"],
	"mirror":["M31 5A21 22 0 1 0 41 46L49 60L57 54L45 40A21 22 0 0 0 31 5Z", "M32 10A16 16 0 1 0 32 42A16 16 0 1 0 32 10"],
	"stealth":["M3 32Q32 -5 61 32Q32 69 3 32Z", "M49 8L55 12L16 57L9 51Z"],
	"through":["M4 26H37V12L60 32L37 52V38H4Z", "M16 9H23V55H16Z"],
	"hunt":["M6 7L21 18L25 34L32 21L39 34L44 18L58 7L52 35L32 57L12 35Z", "M32 32L40 41L32 49L24 41Z"],
	"overload":["M32 4L57 17V46L32 60L7 46V17Z", "M38 8L17 36H30L26 55L47 27H34Z"],
	"high":["M3 54L22 19L32 35L43 11L61 54Z", "M31 37L43 11L54 37L43 29Z"],
	"bog":["M5 37Q32 20 59 37V52Q32 65 5 52Z", "M18 44L12 12L25 25L28 42L42 10L38 44Z"],
	"forest":["M4 48L21 13L38 48ZM28 51L45 18L60 51Z", "M15 42L32 4L50 42H37V58H27V42Z"],
	"ice":["M32 3L57 17V46L32 61L7 46V17Z", "M32 9L39 29L52 32L39 36L32 55L25 36L12 32L25 29Z"],
	"thorn":["M6 57L9 18L22 41L33 6L38 38L57 20L49 57Z", "M11 52L30 43L46 51Z"],
	"fort":["M6 55V10H16V21H26V10H38V21H48V10H58V55Z", "M24 55V39Q32 26 40 39V55Z"],
	"fog":["M5 35Q1 19 19 20Q32 -3 45 19Q62 17 58 35Z", "M8 41H48V47H8ZM22 52H58V58H22Z"],
	"mana":["M32 4L54 29L32 52L10 29Z", "M32 4V52L44 29ZM6 47L32 56L58 47V58H6Z"],
	"font":["M7 29H57Q56 45 36 46L46 56H18L28 46Q8 45 7 29Z", "M28 4H36V11H44V19H36V26H28V19H20V11H28Z"],
	"gate":["M6 58V27A26 24 0 0 1 58 27V58Z", "M17 58V27A15 14 0 0 1 47 27V58Z"],
	"ruin":["M10 6H54V17L43 29L43 39L54 49V58H10V49L21 39V29L10 17Z", "M17 17H47L32 32L47 49H17L32 32Z"],
	"dragon":["M5 6L26 21L32 10L39 21L59 6L49 38L39 56H25L15 38Z", "M13 25L28 33V39L20 37ZM51 25L36 33V39L44 37Z"],
	"burn":["M31 59Q-6 45 17 18L26 30L32 4Q72 45 31 59Z", "M32 55Q17 50 32 32Q47 50 32 55Z"],
	"charge":["M32 4Q-9 54 32 58Q73 54 32 4Z", "M38 15L19 39H30L26 54L45 30H34Z"],
	"garden":["M31 55Q6 49 5 15Q30 21 31 55Q32 12 58 11Q55 51 31 55Z", "M28 16H36V25H45V33H36V42H28V33H19V25H28Z"],
	"lava":["M5 54L22 12H42L59 54Z", "M26 12H39L34 25L43 35L32 54H21L33 35L24 28Z"],

	"volcano":["M4 55L23 19H41L60 55Z","M23 19L15 38L27 32L32 45L39 32L49 37L41 19Z","M23 11L18 6M32 11V4M41 11L46 6"],
	"spring":["M32 4Q12 28 12 39A20 20 0 0 0 52 39Q52 28 32 4Z","M16 39Q24 30 32 39T48 39Q44 55 32 55Q20 55 16 39Z","M24 26L29 19"],
	"crag":["M5 53V27L17 19L28 26V13L40 5L58 16V53Z","M6 27L17 19L28 26L17 34ZM28 13L40 5L58 16L44 25Z","M17 34V53M44 25V53M28 26V53"],
	"storm":["M5 27L17 11L32 23L45 8L59 27L47 53L21 57Z","M35 4L15 36H30L24 60L49 25H34Z"],
	"grass":["M31 55Q8 53 5 21Q26 23 31 55ZM31 55Q17 21 36 5Q46 26 31 55ZM31 55Q38 25 59 23Q55 48 31 55Z","","M16 34L31 55L49 34"],
}
const Buffs = preload("res://content/buffs/catalog.gd")
static var cache := {}

static func icon(id: String, color: Color) -> Texture2D:
	if not SHAPES.has(id):
		if not cache.has(id):
			var folder := "buffs" if id in Buffs.ALL else "items"
			var path := "res://assets/%s/%s.png" % [folder,id]
			if ResourceLoader.exists(path):
				cache[id] = load(path)
			else:
				cache[id] = ImageTexture.create_from_image(Image.load_from_file(path))
		return cache[id]
	var key := id + color.to_html()
	if cache.has(key):
		return cache[key]
	var paths: Array = SHAPES[id]
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><g stroke="#493343" stroke-width="2.5" stroke-linejoin="round" stroke-linecap="round">'
	var fills := ["#" + color.to_html(false), "#fff1ba", "none"]
	for i in paths.size():
		if paths[i] != "":
			svg += '<path fill="%s" d="%s"/>' % [fills[i], paths[i]]
	var img := Image.new()
	if img.load_svg_from_string(svg + "</g></svg>", 3.0) != OK:
		return null
	cache[key] = ImageTexture.create_from_image(img)
	return cache[key]
