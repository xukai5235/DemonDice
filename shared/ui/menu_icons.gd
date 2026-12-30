extends RefCounted

# Vector glyphs for the small system controls, drawn on a 48-unit grid.
const PATHS := {
	"rock":"M4 31L9 16L22 7L35 11L44 28L36 39L15 40Z M9 16L20 21L35 11 M20 21L15 40 M20 21L32 28L44 28 M32 28L36 39",
	"scissors":"M17 31L39 5L34 18L17 32 M31 31L9 5L14 18L31 32 M18 36A6 6 0 1 1 6 36A6 6 0 1 1 18 36 M42 36A6 6 0 1 1 30 36A6 6 0 1 1 42 36",
	"paper":"M10 5H29L39 15V43H10Z M29 5V15H39 M17 22H32 M17 29H32 M17 36H26",
	"resume":"M13 6L41 24L13 42Z",
	"restart":"M8 21A17 17 0 1 1 10 34M7 9L8 22L20 19",
	"book":"M24 12Q14 5 4 9V38Q14 34 24 41Q34 34 44 38V9Q34 5 24 12V41 M10 16L18 18M10 23L18 25M30 18L38 16M30 25L38 23",
	"exit":"M20 7H7V41H20M17 24H43M33 14L43 24L33 34",
	"on":"M5 18H13L23 9V39L13 30H5Z M30 16Q38 24 30 32M36 9Q51 24 36 39",
	"off":"M5 18H13L23 9V39L13 30H5Z M30 18L42 30M42 18L30 30",
	"settings":"M20 4H28L30 10L36 12L41 11L45 18L40 23V27L44 31L40 38L34 37L30 39L28 45H20L18 39L14 37L8 38L4 31L8 27V22L3 18L7 11L13 12L18 10Z M31 24A7 7 0 1 0 17 24A7 7 0 1 0 31 24"
}
static var cache := {}
static func glyph(id: String) -> Texture2D:
	if not cache.has(id):
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 48 48"><path d="%s" fill="none" stroke="#ecd1a4" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"/></svg>' % PATHS[id]
		var img := Image.new()
		if img.load_svg_from_string(svg)!=OK:
			return null
		cache[id] = ImageTexture.create_from_image(img)
	return cache[id]
