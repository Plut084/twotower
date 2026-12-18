@tool
extends "res://scripts/presentation/pixel_art.gd"

var kind := 0
var side := 0
var swing := 0.0:
	set(value):
		swing = value
		queue_redraw()
var stride := 0.0:
	set(value):
		stride = value
		queue_redraw()

const HELM := [
	"....#######....",
	"..##mswwwws#...",
	".#msswwwssms#..",
	".#msssmssmsss#.",
	"#mdmmsswwwwwww#",
	"#dmmmy########.",
	"#dmsmy##a##a#..",
	".#mmmss#msms#..",
	"..#ddmsssssm#..",
	"...##dmmssm#...",
	".....######...."]
const AXE_HELM := [
	".y...#####...y.",
	".wy##ssyss##yw.",
	".#ysmswywwssy#.",
	"..#dmmmysssm#..",
	".#yyyyyyyyyyy#.",
	"..#d#mphpphp#..",
	"...#orrppprr#..",
	"...#oyryyyry#..",
	"....#royroy#...",
	".....#rooy#....",
	"......#ro#....."]
const AXE_HEAD := [
	"...##..##...",
	"..#ww##sw#..",
	".#wssmsmsw#.",
	"#wsmdddmssw#",
	".##mmymmmww#",
	"...##dd#msw#",
	".......#msw#",
	"......#msw#.",
	"......#sw#..",
	".....#ww#...",
	".....###...."]
const HOOD := [
	".....#####.....",
	"...##aaaaa##...",
	"..#aaacccaaa#..",
	".#aacccbbaaab#.",
	"#bcbbbbaaaaaaa#",
	"#bbbbay######..",
	".#dbba#ppppp#..",
	".#dbbc#phpph#..",
	"..#dbc#rpppp#..",
	"...#dbbaaa##...",
	"....##bbbb#...."]
const ARMOR := [
	"..###aaaaaa#...",
	".#wws#byyba##..",
	"#wsssm#wwws#s#.",
	"#ssmm#sssmmsm#.",
	".#dm#bmsmm#pp#.",
	".#bp#rooyor##..",
	"..##baayaca#...",
	"..#ms#bbbbm#...",
	"..#dm#..#ds#...",
	".#dmmm#.#dmm#..",
	".######.#####.."]
const SHIELD := [
	"....##....",
	"..##wy##..",
	"##yyyaayy#",
	"#yccaaaay#",
	"#ybaawaay#",
	"#ybawwwby#",
	".#ybbway#.",
	".#ybbbay#.",
	"..#ybby#..",
	"...#yy#...",
	"....##...."]
const HORSE := [
	"....................#..#.....",
	"...................#w##s#....",
	"..................#myysss#...",
	".................#dmcaa#ms#..",
	"....####..#######dmbyyyaaas#.",
	"..##osrr##myyyyyyybayrrwwww#.",
	".#ro##rrroybaaaabybaay#mmm#..",
	"#ro#.#royybaaayabycay#..##...",
	"#o#..#roybbaayyybaaay#.......",
	"##...#rrrybbaaybbbyyr#.......",
	".....#orrryyyyyyyyrro#.......",
	"....#or#oo#######orro#.......",
	"....#r#.#o#......#r#.#o#.....",
	"...#om#.#om#.....#om#.#om#...",
	"...####.####.....####.####..."]

func stamp(rows: Array, x: int, y: int) -> void:
	var colors := {"#":Color("#101027"),"w":Color("#fff8dc"),"s":Color("#bdd8f6"),
		"m":Color("#7480ac"),"d":Color("#393656"),"a":TEAM_COLOR[side],"b":TEAM_DEEP[side],
		"c":TEAM_COLOR[side].darkened(0.3),"y":Color("#ffca60"),"p":Color("#ffbf85"),
		"r":Color("#b45535"),"o":Color("#633041"),"h":Color("#281933")}
	for j in rows.size():
		var i := 0
		while i < rows[j].length():
			var key: String = rows[j][i]
			var start := i
			i += 1
			while i < rows[j].length() and rows[j][i] == key:
				i += 1
			if key != ".":
				block(x+start,y+j,i-start,1,colors[key])

func plume(x:int,y:int) -> void:
	block(x-7,y+1,10,2,TEAM_DEEP[side])
	block(x-9,y+2,4,3,TEAM_DEEP[side])
	block(x-8,y+1,4,2,TEAM_COLOR[side])
	block(x-6,y,8,2,TEAM_COLOR[side])
	block(x-4,y,4,1,Color("#fff6c0"))
	block(x,y+2,3,1,GOLD)

func lance(x:int, y:int, angle:float) -> void:
	draw_set_transform(Vector2(x,y),angle)
	block(-2,-13,4,19,INK)
	block(-1,-13,2,18,Color("#c98144"))
	diamond(0,-12,3,5,INK)
	diamond(0,-12,2,4,Color("#fff3c6"))
	block(0,-14,1,5,Color("#9bccf4"))
	block(-6,-10,6,3,TEAM_DEEP[side])
	block(-5,-10,5,2,TEAM_COLOR[side])
	block(-2,-2,4,3,GOLD)

func _draw() -> void:
	var lift := roundi(absf(sin(stride*TAU))*2)
	var x := roundi(swing*2)
	var accent: Color = TEAM_COLOR[side]
	var light := Color("#fff3c9")
	draw_set_transform(Vector2(x,-lift))
	if kind == 13:
		stamp(HORSE,-14,-15)
		draw_set_transform(Vector2(x-2,-10-lift),0,Vector2.ONE*0.7)
		stamp(ARMOR,-7,-10)
		stamp(HELM,-7,-20)
		plume(-1,-22)
		lance(x+4,-12-lift,0.71+swing*0.85)
		return
	# Cape trails the torso on the forward stroke.
	for i in 7:
		var left := -5-i-roundi(swing*2)
		block(left,i-11,7,2,TEAM_DEEP[side])
		block(left,i-11,2,1,accent)
	if kind == 14:
		stamp(HOOD,-7,-22)
		for i in 11:
			var half := 4+i/3
			block(-half-1,i-11,half*2+2,1,INK)
			block(-half,i-11,half*2,1,light)
			block(-half,i-11,3,1,Color("#b5b1ce"))
		block(-2,-11,4,10,accent)
		block(-6,-4,12,2,GOLD)
		diamond(0,-10,3,3,GOLD)
		draw_set_transform(Vector2(8+x,-8-lift),swing*0.65)
		block(-2,-10,4,17,INK)
		block(-1,-10,2,16,GOLD)
		diamond(0,-11,5,6,INK)
		diamond(0,-11,4,5,Color("#ffbf45"))
		diamond(0,-11,3,4,TEAM_DEEP[side])
		block(-1,-14,2,6,Color.WHITE)
		block(-3,-12,6,2,Color.WHITE)
		return
	stamp(ARMOR,-7,-11)
	if kind == 12:
		stamp(AXE_HELM,-7,-21)
		draw_set_transform(Vector2(8+x,-6-lift),0.23+swing*1.46)
		block(-2,-13,4,20,INK)
		block(-1,-12,2,18,Color("#cc8958"))
		stamp(AXE_HEAD,-6,-17)
		block(-2,-5,4,2,GOLD)
		block(-2,-2,4,3,light)
	elif kind == 1:
		stamp(HOOD,-7,-21)
		var pull := roundi(6 * swing)
		var bow := PackedVector2Array([Vector2(7,-17),Vector2(11,-14),Vector2(13,-9),Vector2(11,-4),Vector2(7,-1)])
		draw_polyline(bow,INK,4)
		draw_polyline(bow,GOLD,2)
		draw_polyline([Vector2(7,-17),Vector2(6-pull,-9),Vector2(7,-1)],light)
		block(5-pull,-9,11,1,light)
		diamond(16-pull,-9,2,2,light)
		block(4-pull,-10,3,3,Color("#ffbf85"))
	else:
		stamp(HELM,-7,-21)
		if kind == 2:
			block(-3,-22,6,2,GOLD)
			block(-2,-24,3,2,accent)
			block(-6,-17,12,1,GOLD)
			lance(x+7,-7-lift,0.35+swing*1.21)
		else:
			plume(-1,-23)
			stamp(SHIELD,-11,-11)
			draw_set_transform(Vector2(x+6,-7-lift),0.25+swing*1.44)
			block(-2,-14,5,15,INK)
			block(-1,-13,3,11,light)
			block(1,-12,1,10,Color("#71b4ed"))
			diamond(0,-13,2,3,light)
			block(-4,-2,9,2,GOLD)
			diamond(0,0,2,2,accent)

