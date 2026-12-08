@tool
extends Node2D

const TEAM_COLOR := [Color("#55daff"), Color("#ff6958")]
const TEAM_DEEP := [Color("#27467b"), Color("#862f51")]
const INK := Color("#151d2b")
const GOLD := Color("#caab72")
func block(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func shape(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)


func diamond(x: int, y: int, w: int, h: int, color: Color) -> void:
	shape([Vector2(x-w, y), Vector2(x, y-h), Vector2(x+w, y), Vector2(x, y+h)], color)



