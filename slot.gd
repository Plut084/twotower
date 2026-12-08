@tool
extends "res://pixel_art.gd"

@export_enum("蓝方","红方") var team := 0
@export_enum("空位","剑士","弓手","枪兵") var initial_unit := 0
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
		draw_texture_rect(slab, Rect2(0, 0, 44, 36), false, Color(1.32, 1.28, 1.18) if hovered else Color.WHITE)
	if unit == null and crest:
		draw_texture_rect(crest, Rect2(10, 7, 24, 18), false, Color(1, 1, 1, 0.95 if hovered else 0.72))
	if available:
		draw_rect(Rect2(2,2,40,31), Color("#72e6ff"), false, 1)
	if hovered:
		var reach := 9.0 + sin(pulse) * 2
		for corner in [Vector2(1,1), Vector2(43,1), Vector2(1,34), Vector2(43,34)]:
			var trim := Color("#fff4af")
			draw_line(corner, corner + Vector2(signf(22-corner.x)*reach, 0), trim, 2)
			draw_line(corner, corner + Vector2(0, signf(17-corner.y)*reach), trim, 2)



