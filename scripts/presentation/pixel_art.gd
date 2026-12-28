@tool
extends Node2D

const TEAM_COLOR := [Color("#55daff"), Color("#ff6958")]
const TEAM_DEEP := [Color("#27467b"), Color("#862f51")]
const INK := Color("#151d2b")
const GOLD := Color("#caab72")

# 同一枚 24 × 18 旗徽用于棋格、旗帜和换手横幅。
const CREST_PIXELS := [
	[
		"........................",
		"...........hy...........",
		"..........yhyg..........",
		"...........yg...........",
		"...h....y..yg..g....l...",
		"...hll..hyyyyyyg..mll...",
		"...lmmmd.gghlgg.dmmml...",
		"....ddmmm.lhmd.mmmdd....",
		"...hlmmmd.lhmd.dmmmll...",
		"....lmmdm.lhmd.mdmml....",
		"......ldm.lhmd.mdl......",
		".....llmm.llmd.mmll.....",
		".......md.hlmd.dm.......",
		"..........hlmd..........",
		"...........lm...........",
		"...........hm...........",
		"...........ld...........",
		"........................"
	],[
		"........................",
		"..............m.........",
		".............lm.........",
		"............hmd.........",
		"...........hlmd.........",
		"......m...llmdd.........",
		"......lm..lylmmd........",
		".....hlm.lyymmdm..m.....",
		".....lmm.llymmmdm.l.....",
		".....mlmmllyyymlmdm.....",
		"....llmmmmlyhymlmmd.....",
		"....llylmlyhhylmmmd.....",
		".....mlyylyhhhyyymd.....",
		".....mmlyyhhhhyyld......",
		"......dmllyhhhylmd......",
		".......dmmlyhyldd.......",
		".........dmmldd.........",
		"........................"
	]
]
const CREST_PALETTES := [
	{"h":Color("#eaffff"), "l":Color("#91e3fb"), "m":Color("#55acd9"), "d":Color("#2c699c"), "y":Color("#ffdf90"), "g":Color("#c37f44")},
	{"h":Color("#fff3ba"), "l":Color("#ff9a58"), "m":Color("#e06047"), "d":Color("#ab3542"), "y":Color("#ffcf67")}
]
static var _crests: Array[Texture2D] = [null,null]


static func crest_texture(faction: int) -> Texture2D:
	if not _crests[faction]:
		var art: Array = CREST_PIXELS[faction]
		var image := Image.create(24,18,false,Image.FORMAT_RGBA8)
		var edge := Color("#101d3a") if faction == 0 else Color("#40162a")
		for y in range(1,17):
			for x in range(1,23):
				var key: String = art[y][x]
				if key == ".":
					continue
				image.set_pixel(x,y,CREST_PALETTES[faction][key])
				for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
					var point: Vector2i = Vector2i(x,y) + offset
					if art[point.y][point.x] == ".":
						image.set_pixelv(point,edge)
		_crests[faction] = ImageTexture.create_from_image(image)
	return _crests[faction]


func draw_crest(faction: int, rect: Rect2, opacity := 1.0) -> void:
	draw_texture_rect(crest_texture(faction),rect,false,Color(1,1,1,opacity))


func block(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func shape(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)


func diamond(x: int, y: int, w: int, h: int, color: Color) -> void:
	shape([Vector2(x-w, y), Vector2(x, y-h), Vector2(x+w, y), Vector2(x, y+h)], color)



