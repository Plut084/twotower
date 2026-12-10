extends "res://scripts/presentation/pixel_art.gd"

var clock := 0.0

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	for i in 38:
		var x := int(i * 137 + clock * 4) % 640
		var y := 318 - (i * 47 + int(clock * 7)) % 293
		diamond(x,y,1,1,Color(1,0.84,0.46,0.5 + 0.42*sin(clock*2+i)))
	for y in range(4):
		block(0,0,640,12+y*9,Color("#100e2a24"))
	for i in 40:
		var x := i * 16
		block(x,317,13,11,INK)
		block(x+1,318,11,9,Color("#49465e"))
		block(x+1,318,11,1,Color("#95809a"))
	block(0,326,640,34,INK)
	for row in 3:
		for col in 28:
			var x := col * 24 - 12 * (row % 2)
			block(x,327+row*11,23,10,Color("#323049").darkened(0.16*row))
			block(x,327+row*11,23,1,Color("#655471").darkened(0.18*row))
	for side in 2:
		var x := 28 if not side else 584
		block(x-2,0,32,56,INK)
		diamond(x+14,55,16,14,INK)
		block(x,0,28,55,TEAM_DEEP[side])
		diamond(x+14,54,14,12,TEAM_DEEP[side])
		for dx in [2,25]:
			block(x+dx,0,1,55,GOLD)
		draw_texture_rect([preload("res://assets/textures/blue_crest.png"),preload("res://assets/textures/red_crest.png")][side],Rect2(x+3,24,22,22),false)
	block(0,0,640,2,GOLD)
	block(0,358,640,2,GOLD)
