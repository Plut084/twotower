@tool
extends "res://scripts/presentation/pixel_art.gd"

const CRESTS := [preload("res://assets/textures/blue_crest.png"), preload("res://assets/textures/red_crest.png")]

const BRASS := Color("#ac7252")
const LIGHT := Color("#ffdf96")
const OBSIDIAN := Color("#12112a")

func _draw() -> void:
	draw_bridge()
	draw_command_panel()
	for x in [214,310,406]:
		block(x-37,87,94,18,Color("#16172bee"))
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

func draw_bridge() -> void:
	# The parapet, recessed playing surface and lower arches share one stone frame.
	for i in 5:
		var cx := 188+66*i
		for dx in range(-33,33):
			var depth := roundi(30-sqrt(maxf(0, 30*30-dx*dx)))
			block(cx+dx,256,1,depth+13,OBSIDIAN)
			block(cx+dx,256,1,depth+8,Color("#363255"))
			block(cx+dx,261+depth,1,2,Color("#666083"))
		for side in [-1,1]:
			var x: int = cx+side*32
			block(x-5,262,11,23,INK)
			block(x-4,263,8,22,Color("#524b6c"))
			block(x-3,264,3,21,Color("#76617a"))
			diamond(x,267,5,7,BRASS)
			diamond(x,267,3,5,OBSIDIAN)
			diamond(x,267,2,3,GOLD)
	block(152,106,336,158,OBSIDIAN)
	for y in [106,255]:
		for i in 24:
			var x := 153+i*14
			block(x,y,13,7,Color("#5a4b68") if i%3 else Color("#4e425f"))
			block(x,y,13,1,Color("#c19a88"))
			block(x,y+5,13,2,Color("#302741"))
			block(x+1,y+1,3+i%7,1,Color("#8a7789"))
			block(x+10,y+3,2,1,Color("#403857"))
	for x in [153,480]:
		for i in 12:
			var y := 111+i*12
			block(x,y,7,11,Color("#4b415c"))
			block(x,y,7,1,Color("#82728b"))
			block(x+1,y+1,1,9,Color("#605373"))
	block(159,110,322,146,OBSIDIAN)
	for side in 2:
		var x := 160+160*side
		var tone: Color = TEAM_COLOR[side]
		block(x,111,160,143,Color("#19213c") if not side else Color("#2a1a33"))
		for i in 32:
			block(x,111+i,160,1,Color(tone,0.1-i*0.003))
		for i in 3:
			var left := 178+side*144+i*48
			for y in [110,252]:
				block(left,y,44,2,tone.darkened(0.35))
				block(left+3,y,38,1,tone)
				if y > 200:
					diamond(left+22,y+1,3,3,OBSIDIAN)
					diamond(left+22,y+1,2,2,LIGHT)
		for y in [124,169,211,250]:
			block(x+2,y,156,1,Color(tone,0.13))
	for y in range(117,250,6):
		block(319,y,2,4,BRASS)
		block(319,y,1,3,LIGHT)
	for y in [114,169,211,250]:
		diamond(320,y,4,5,OBSIDIAN)
		diamond(320,y,3,4,GOLD)
		diamond(320,y,1,2,LIGHT)
	for x in [158,481]:
		for y in [109,254]:
			diamond(x,y,8,8,OBSIDIAN)
			diamond(x,y,7,7,BRASS)
			diamond(x,y-1,6,6,LIGHT)
			diamond(x,y,5,5,OBSIDIAN)
			diamond(x,y,4,4,TEAM_DEEP[0 if x<320 else 1])
			diamond(x,y-1,3,3,TEAM_COLOR[0 if x<320 else 1])
			block(x-1,y-2,2,1,Color.WHITE)
