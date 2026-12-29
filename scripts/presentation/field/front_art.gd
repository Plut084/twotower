@tool
extends "res://scripts/presentation/pixel_art.gd"

const BRASS := Color("#ac7252")
const LIGHT := Color("#ffdf96")
const OBSIDIAN := Color("#12112a")

var street_view := false
var tremor: Tween
var displacement := Vector2.ZERO


func shake(direction: Vector2, strength: float) -> void:
	if tremor and tremor.is_valid():
		tremor.kill()
	var impulse := direction.normalized() * strength
	tremor = create_tween()
	_shake_frame(0.0, impulse)
	tremor.tween_method(_shake_frame.bind(impulse), 0.0, 1.0, 0.13 + strength * 0.012)


func _shake_frame(t: float, impulse: Vector2) -> void:
	var kick := impulse * cos(TAU * 2.25 * t) + impulse.orthogonal() * sin(TAU * 3 * t) * 0.42
	var offset := (kick * (1.0 - t) * (1.0 - t)).round()
	if offset == displacement:
		return
	position += offset - displacement
	displacement = offset
	queue_redraw()


func _draw() -> void:
	draw_bridge()
	if street_view:
		return
	# Keep the card tray and scoreboard aligned with their CanvasLayer labels.
	var fixed := -displacement / scale
	draw_set_transform(fixed)
	draw_command_panel()
	draw_zone_labels()
	block(0,0,640,55,Color("#0e1027f8"))
	block(0,54,640,1,Color("#aa8057"))
	for side in 2:
		draw_set_transform(Vector2(640*side,0) + fixed,0,Vector2(1-2*side,1))
		var tint: Color = TEAM_COLOR[side]
		for row in 54:
			var width := 142-maxi(0,row-36)
			block(0,row,width,1,TEAM_DEEP[side].lerp(OBSIDIAN,0.31+row*0.009))
			block(width,row,1,1,tint.darkened(0.34))
		block(0,53,126,1,tint)
		block(11,0,32,36,OBSIDIAN)
		diamond(27,36,16,13,OBSIDIAN)
		block(12,0,30,36,GOLD)
		diamond(27,36,15,11,LIGHT)
		block(13,0,28,35,TEAM_DEEP[side])
		diamond(27,35,14,10,TEAM_DEEP[side])
		for x in [15,38]:
			block(x,0,1,36,tint.darkened(0.35))
			diamond(x,35,1,1,LIGHT)
		draw_crest(side,Rect2(15,12,24,18))
		block(164,8,69,1,Color("#795b50"))
		diamond(288,8,2,2,GOLD)
	draw_set_transform(Vector2.ZERO)


func draw_zone_labels() -> void:
	for i in 3:
		var x := 177+96*i
		var tint: Color = [TEAM_COLOR[0],LIGHT,TEAM_COLOR[1]][i]
		block(x,90,94,16,OBSIDIAN)
		block(x+3,87,88,3,OBSIDIAN)
		block(x+2,91,90,14,OBSIDIAN.lerp(tint,0.1))
		block(x+4,88,86,3,OBSIDIAN.lerp(tint,0.1))
		block(x+4,87,86,1,tint)


func draw_command_panel() -> void:
	block(0,285,640,75,Color("#0c0e21"))
	block(0,286,640,74,Color("#191c35"))
	block(119,286,395,74,Color("#0e1126"))
	block(0,286,640,1,Color("#a37e58"))
	for x in [118,514]:
		block(x,295,1,52,Color("#464360"))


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
