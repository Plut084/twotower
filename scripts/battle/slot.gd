@tool
extends "res://scripts/presentation/pixel_art.gd"

@export_enum("蓝方","红方") var team := 0
@export var slab: Texture2D:
	set(value):
		slab = value
		queue_redraw()
@export var crest: Texture2D:
	set(value):
		crest = value
		queue_redraw()

var unit = null
var card_kind := -1
var available := false:
	set(value):
		if available != value:
			available = value
			queue_redraw()
var hovered := false

var pulse := 0.0

func _process(delta: float) -> void:
	if hovered:
		pulse += delta * 6
		queue_redraw()

func _draw() -> void:
	if slab:
		var tint := Color(1.32, 1.28, 1.18) if hovered else Color.WHITE
		draw_texture_rect(slab, Rect2(0, 0, 44, 36), false, tint)
		# 延续两侧石板的阴影，遮掉原地块上容易被误认成血条的亮槽。
		if slab == preload("res://assets/textures/blue_tile.png") or slab == preload("res://assets/textures/red_tile.png"):
			draw_texture_rect_region(slab, Rect2(13, 32, 18, 2), Rect2(5, 32, 8, 2), tint)
	if unit != null:
		block(3,4,38,26,Color("#090b2845"))
		block(6,26,32,2,Color("#090b283a"))
		block(9,25,26,4,Color("#090b286a"))
	elif crest:
		diamond(22,16,16,12,Color("#13132c40"))
		var opacity := 0.95 if hovered else 0.54
		var emblem := Rect2(10,7,24,18)
		if crest == preload("res://assets/textures/blue_crest.png") or crest == preload("res://assets/textures/red_crest.png"):
			draw_crest(team,emblem,opacity)
		else:
			draw_texture_rect(crest,emblem,false,Color(1,1,1,opacity))
	if available:
		draw_rect(Rect2(2,2,40,31), TEAM_COLOR[team].lightened(0.42), false, 1)
	if hovered:
		var reach := 9.0 + sin(pulse) * 2
		for corner in [Vector2(1,1), Vector2(43,1), Vector2(1,34), Vector2(43,34)]:
			var trim := Color("#fff4af")
			draw_line(corner, corner + Vector2(signf(22-corner.x)*reach, 0), trim, 2)
			draw_line(corner, corner + Vector2(0, signf(17-corner.y)*reach), trim, 2)
