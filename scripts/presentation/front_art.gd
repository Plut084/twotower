@tool
extends "res://scripts/presentation/pixel_field.gd"

const CRESTS := [preload("res://assets/textures/blue_crest.png"), preload("res://assets/textures/red_crest.png")]

func _draw() -> void:
	draw_texture_rect(SKY, Rect2(0,0,640,360), false, Color("#ddd6ee"))
	draw_command_panel()
	# One causeway. Each formation still owns its nine tile nodes.
	block(152,109,336,154,INK)
	block(155,106,330,153,Color("#866480"))
	block(157,107,326,149,Color("#28203f"))
	block(160,109,320,145,Color("#14162c"))
	for i in 20:
		var x := 160+i*16
		block(x,255,15,7,Color("#51425e"))
		block(x,255,15,1,Color("#b78b74"))
		block(x,261,15,1,Color("#312640"))
	for x in [158,481]:
		for y in [109,254]:
			diamond(x,y,6,6,INK)
			diamond(x,y,5,5,GOLD)
			diamond(x,y,3,3,TEAM_COLOR[0 if x<320 else 1])
	for col in 6:
		var x := 178+48*col
		var tint: Color = TEAM_COLOR[col/3]
		if col in [2,3]:
			tint = GOLD
		block(x,110,44,2,tint)
		block(x,251,44,2,tint.darkened(0.2))
	for y in range(125,247,6):
		block(319,y,2,3,Color("#e4bf81"))
	for x in [214,310,406]:
		block(x-37,87,94,18,Color("#16172bee"))
	for x in [86,554]:
		block(x-59,264,118,12,Color("#111328dd"))
	block(0,0,640,55,Color("#0e1027ee"))
	block(0,54,640,1,Color("#947257"))
	for side in 2:
		draw_set_transform(Vector2(640*side,0),0,Vector2(1-2*side,1))
		var tint: Color = TEAM_COLOR[side]
		for row in 54:
			var width := 146-maxi(0,row-30)
			block(0,row,width,1,TEAM_DEEP[side].lerp(INK,0.45+row*0.007))
			block(width,row,1,1,tint.darkened(0.38))
		block(0,53,123,1,tint)
		block(12,0,30,36,GOLD)
		diamond(27,36,15,11,GOLD)
		block(13,0,28,36,TEAM_DEEP[side])
		diamond(27,35,14,10,TEAM_DEEP[side])
		block(15,0,1,36,tint.darkened(0.35))
		block(38,0,1,36,tint.darkened(0.35))
		draw_texture(CRESTS[side],Vector2(15,13))
		diamond(27,37,2,2,tint)
		block(159,11,73,1,Color("#735b53"))
		diamond(234,11,3,3,GOLD)
	draw_set_transform(Vector2.ZERO)
	block(161,59,318,17,Color("#11142beb"))
	for x in [161,479]:
		diamond(x,67,4,4,GOLD)
		diamond(x,67,2,2,INK)
	block(182,265,276,15,Color("#101229ec"))

func draw_command_panel() -> void:
	block(6,285,628,72,Color("#101024"))
	block(8,287,624,68,Color("#15172d"))
	for x in [12,518]:
		block(x,291,100,59,Color("#22223d"))
		block(x,291,100,1,Color("#4e4960"))
		block(x,349,100,1,Color("#111024"))
	block(8,287,624,1,GOLD)
	block(8,354,624,1,Color("#795b64"))
	for x in [8,632]:
		for y in [287,354]:
			diamond(x,y,3,3,GOLD)
	for x in [118,514]:
		block(x,295,1,52,Color("#50425e"))
