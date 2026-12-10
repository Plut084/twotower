@tool
extends "res://scripts/presentation/pixel_art.gd"

@export_enum("蓝方","红方") var team := 0
@export_range(1, 99999) var max_hp := 100
@export var show_health := true
var hp: int

var wind := 0.0

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	wind += delta
	queue_redraw()

func hit() -> void:
	var flash := create_tween()
	flash.tween_property(self, "modulate", Color(1.9,0.7,0.6), 0.05)
	flash.tween_property(self, "modulate", Color.WHITE, 0.16)

func _ready() -> void:
	hp = max_hp

func _draw() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 8056
	draw_castle(0, team, random)
	if not show_health:
		return
	block(-50, 247, 100, 9, INK)
	block(-49, 248, 98, 7, Color("#806752"))
	block(-48, 249, 96, 5, Color("#251b31"))
	var fill := roundi(96.0 * hp / max_hp)
	block(-48, 249, fill, 5, TEAM_COLOR[team].darkened(0.16))
	block(-48, 249, fill, 1, TEAM_COLOR[team].lightened(0.4))
	for tick in range(-36,48,12):
		block(tick,249,1,5,Color("#15122880"))
	for x in [-50,50]:
		diamond(x,251,4,4,GOLD)
		diamond(x,251,2,2,INK)

func draw_castle(x: int, side: int, random: RandomNumberGenerator) -> void:
	var color: Color = TEAM_COLOR[side]
	var deep: Color = TEAM_DEEP[side]
	shape([Vector2(x - 77, 238), Vector2(x - 60, 218), Vector2(x + 55, 218), Vector2(x + 74, 240), Vector2(x + 63, 264), Vector2(x - 69, 264)], INK)
	shape([Vector2(x - 76, 234), Vector2(x - 59, 215), Vector2(x + 56, 215), Vector2(x + 71, 234), Vector2(x + 61, 253), Vector2(x - 66, 253)], Color("#474d5d"))
	for i in 44:
		block(x + random.randi_range(-61, 57), random.randi_range(230, 251), random.randi_range(2, 7), 1, Color("#646777"))
	var bridge_x := 42 if side == 0 else -62
	block(bridge_x, 184, 20, 36, INK)
	for y in range(186, 218, 5):
		block(bridge_x, y, 20, 4, Color("#716053"))
		block(bridge_x, y, 20, 1, Color("#9a8268"))
	block(x - 35, 138, 70, 92, INK)
	masonry(x - 33, 141, 66, 86, random)
	roof(x, 139, 34, 40, color, deep)
	flag(x, 98, -1 if side == 0 else 1, color)
	for tower_x in [x - 39, x + 39]:
		block(tower_x - 17, 163, 34, 71, INK)
		masonry(tower_x - 15, 164, 30, 67, random)
		roof(tower_x, 166, 20, 33, color, deep)
		block(tower_x - 3, 178, 6, 14, INK)
		block(tower_x - 1, 181, 2, 7, GOLD.darkened(0.3))
		block(tower_x - 17, 223, 34, 5, Color("#8a8993"))
		block(tower_x - 19, 231, 38, 5, Color("#575869"))
	for shift in [-1, 1]:
		var banner_x: int = x + shift * 25 - 5
		block(banner_x - 1, 174, 12, 2, GOLD)
		block(banner_x, 176, 10, 22, deep)
		block(banner_x + 1, 176, 2, 22, color)
		diamond(banner_x + 5, 186, 2, 4, GOLD)
		shape([Vector2(banner_x, 198), Vector2(banner_x + 10, 198), Vector2(banner_x + 5, 203)], deep)
	draw_gate(x)
	for offset in [-19, 19]:
		var torch := x + int(offset)
		block(torch-1,208,3,7,INK)
		if hp > 0:
			draw_circle(Vector2(torch,205), 10 + sin(wind*7), Color("#ff873326"))
			diamond(torch,205,3,5 + roundi(sin(wind*13+torch)),Color("#ff7938"))
			diamond(torch,206,2,3,Color("#fff5a0"))


func masonry(x: int, y: int, w: int, h: int, random: RandomNumberGenerator) -> void:
	block(x, y, w, h, Color("#302a53"))
	for row in ceili(h / 7.0):
		var top := y + row * 7
		for offset in range(-6 * (row % 2), w, 12):
			var left := maxi(offset, 0)
			var right := mini(offset + 11, w)
			var stone := Color("#9988a6").lerp(Color("#474172"), random.randf())
			block(x + left, top, right - left, mini(6, y + h - top), stone)
			block(x + left, top, right - left, 1, stone.lightened(0.12))
	block(x + w - 4, y, 4, h, Color(0.07, 0.08, 0.13, 0.24))


func roof(x: int, y: int, w: int, h: int, color: Color, deep: Color) -> void:
	for row in range(0, h, 2):
		var t := row / float(h)
		var half_width := maxi(1, int(w * pow(t, 0.83)))
		var roof_color := deep.lerp(color, 0.53 - t * 0.13 + 0.12 * int(row % 6 == 0))
		block(x - half_width - 1, y - h + row, half_width * 2 + 2, 2, INK)
		block(x - half_width, y - h + row, half_width * 2, 2, roof_color)
		block(x, y - h + row, half_width, 2, roof_color.darkened(0.30))
		if row % 6 == 0:
			block(x - half_width + 1, y - h + row, maxi(1, half_width - 2), 1, color.darkened(0.18))
	block(x - w, y - 2, w * 2, 4, INK)
	block(x - w + 2, y - 2, w * 2 - 4, 1, color.darkened(0.30))


func flag(x: int, y: int, direction: int, color: Color) -> void:
	block(x - 1, y - 26, 2, 26, GOLD)
	block(x - 2, y - 27, 4, 2, Color("#efcc8d"))
	for i in 25:
		var top := y - 24 + roundi(sin(wind * 5 - i * 0.28) * i * 0.1)
		var length := 12 - maxi(0,i - 17)
		block(x + i * direction, top, 1, length, color.darkened(0.18 + 0.14 * sin(wind * 5 - i * 0.28)))
		block(x + i * direction, top, 1, 1, GOLD)

func draw_gate(x: int) -> void:
	block(x - 18, 193, 36, 37, Color("#aca092"))
	block(x - 13, 187, 26, 15, Color("#aca092"))
	block(x - 14, 198, 28, 33, INK)
	block(x - 9, 192, 18, 14, INK)
	block(x - 11, 201, 22, 26, Color("#3c3037"))
	for offset in [-8, -4, 0, 4, 8]:
		block(x + offset, 200, 1, 27, Color("#786050"))
	block(x - 12, 210, 24, 2, Color("#a17c5c"))
	block(x - 14, 225, 28, 3, Color("#776859"))
	block(x - 19, 231, 38, 3, Color("#8e8490"))
	block(x - 22, 235, 44, 3, Color("#6c6777"))
	diamond(x, 183, 4, 5, GOLD)



