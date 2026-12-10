@tool
extends "res://scripts/presentation/pixel_art.gd"

const SKY = preload("res://assets/textures/valley.png")

func _draw() -> void:
	draw_texture_rect(SKY, Rect2(0,0,640,360), false, Color("#ddd6ee"))
	for x in [234, 406]:
		block(x-47,94,94,18,Color("#191835dd"))
		block(x-40,111,80,1,GOLD)
	for y in [142, 157, 172, 202, 217, 232]:
		diamond(320, y, 2, 3, GOLD)
	diamond(320, 187, 5, 9, INK)
	diamond(320, 187, 4, 7, GOLD)
	diamond(320, 187, 2, 4, Color("#fff7cc"))
	draw_command_panel()

func draw_command_panel() -> void:
	block(8, 285, 624, 73, Color("#101a27"))
	block(10, 287, 620, 69, Color("#221e3b"))
	block(11, 288, 618, 1, Color("#586273"))
	block(11, 354, 618, 1, Color("#394657"))
	for x in [11, 629]:
		diamond(x, 288, 3, 3, GOLD)
		diamond(x, 355, 3, 3, GOLD)
	for x in [118, 514]:
		block(x, 296, 1, 52, Color("#384856"))
	for x in [215, 379]:
		block(x, 31, 46, 1, Color("#91785d"))
		diamond(x + 23, 31, 3, 3, GOLD)



