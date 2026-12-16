@tool
extends "res://scripts/presentation/pixel_art.gd"

var kind := 0
var side := 0
var swing := 0.0:
	set(value):
		swing = value
		queue_redraw()

const HELM = [
	"....#######....",
	"..##wwwwsss#...",
	".#wwssssssmm#..",
	".#wssmmwwwwww#.",
	"#ssmmm#######..",
	"#smmm#..yy#y#..",
	"#mmmms#######..",
	".#mmssmmmsms#..",
	"..###ssssmm#...",
	".....######...."]
const AXE_HELM = [
	"....#######....",
	"...#mmmmsss#...",
	"..#msswwsssm#..",
	".#msswsssmssm#.",
	".#bbbaaaaabbb#.",
	"..#mppppp#pp#..",
	"..#myyyppppy#..",
	"...#yyyybyy#...",
	"....#yybyy#....",
	".....#yyy#.....",
	"......#y#......"]
const AXE_HEAD = [
	"......##.......",
	"....##ws#......",
	"..##wwssm#.....",
	".#mmsssmsm##...",
	"..###mmssssw#..",
	".....##mswww#..",
	"......#msssw#..",
	".......#mssw#..",
	"........#msw#..",
	".........#sw#..",
	"..........##..."]
const HOOD = [
	"...######......",
	"..#aabbbb##....",
	".#aabbbbaaa#...",
	"#aabbbbaaaab#..",
	"#abbbb#######..",
	"#bbbb#pppppp#..",
	"#bbb#pp#pp#p#..",
	".#bbb#ppppp#...",
	"..#baa#####....",
	"...##bbbaa#...."]
const ARMOR = [
	"..##aaabbbb#...",
	".#ww#yyyaaa##..",
	"#wssm#sssm#ws#.",
	"#ssmm#wwss#sm#.",
	".#mm#bssmm###..",
	".#bb##yyyy#....",
	"#aba#aaaabb#...",
	"#bb#smm##sm#...",
	"###mmm#.#mmm#.."]

func stamp(rows: Array, y: int) -> void:
	var colors := {"#":INK, "w":Color("#fff1d7"), "s":Color("#bac5ea"),
		"m":Color("#62638e"), "a":TEAM_COLOR[side], "b":TEAM_DEEP[side],
		"y":Color("#ffce69"), "p":Color("#f6ac80")}
	for row in rows.size():
		for x in rows[row].length():
			var key = rows[row][x]
			if key != ".":
				block(x - 7, y + row, 1, 1, colors[key])

const HORSE = [
	".....................#..#....",
	"....................#b##a#...",
	"...................#bbaaaa#..",
	"..................#bbaa#aaa#.",
	"....####....#######baaaayaaa#",
	"..##bbbb####aaaaaaaabaaayppp#",
	".#bb##aaabbbbbbbbbaaaayyy###.",
	"#bb#.#aaabyyyyyybaaaay#......",
	"#b#..#aaabbbabbbbaaaa#.......",
	"##...#baaaaaaaaaaaaab#.......",
	".....#bbaab######baab#.......",
	"....#bb#bb#......#ba#b#......",
	"....#b#.#b#......#ab#.#b#....",
	"....#m#.#m#......#mm#.#mm#...",
	"....###.###......####.####..."]

func draw_rider() -> void:
	draw_set_transform(Vector2(-7,-1))
	stamp(HORSE,-14)
	draw_set_transform(Vector2(-2,-10),0,Vector2.ONE*0.75)
	stamp(ARMOR,-9)
	stamp(HELM,-18)
	block(-6,-20,8,2,TEAM_COLOR[side])
	draw_set_transform(Vector2(3,-12),0.62+swing*0.88)
	block(-1,-13,2,16,GOLD)
	diamond(0,-13,2,4,Color("#fff1d7"))
	block(-6,-11,5,3,TEAM_COLOR[side])
	draw_set_transform(Vector2.ZERO)

func draw_priest() -> void:
	stamp(HOOD,-22)
	shape([Vector2(-5,-14),Vector2(4,-14),Vector2(8,-1),Vector2(-9,-1)],INK)
	shape([Vector2(-4,-13),Vector2(3,-13),Vector2(6,-2),Vector2(-7,-2)],Color("#fff1d7"))
	block(-3,-13,4,11,TEAM_COLOR[side])
	block(-6,-4,12,2,GOLD)
	draw_set_transform(Vector2(8,-8),swing*0.65)
	block(-1,-10,2,16,GOLD)
	diamond(0,-11,5,5,INK)
	diamond(0,-11,4,4,GOLD)
	block(-1,-14,2,6,Color.WHITE)
	block(-3,-12,6,2,Color.WHITE)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if kind == 13:
		draw_rider()
		return
	if kind == 14:
		draw_priest()
		return
	var accent: Color = TEAM_COLOR[side]
	var light := Color("#fff3c9")
	stamp(ARMOR, -10)
	if kind > 2:
		stamp(AXE_HELM, -20)
		block(-8,-10,7,3,INK)
		block(-7,-10,6,2,Color("#d8b080"))
		block(-6,-8,4,2,Color("#89654e"))
	else:
		stamp(HOOD if kind == 1 else HELM, -19)
	if kind in [0,2]:
		block(-4,-21,6,2,accent)
		block(-7,-20,4,2,accent)
		block(-9,-19,3,3,accent)
		block(-3,-21,3,1,light)
	if kind == 0:
		draw_set_transform(Vector2(6,-6), 0.25 + swing * 1.44)
		block(-2,-14,4,14,INK)
		block(-1,-14,2,12,light)
		block(0,-12,1,10,Color("#91cdf8"))
		block(-3,-2,6,2,GOLD)
		draw_set_transform(Vector2.ZERO)
		block(-10,-10,9,8,INK)
		block(-9,-9,7,7,GOLD)
		block(-8,-8,5,5,accent.darkened(0.4))
		diamond(-6,-6,2,3,light)
	elif kind == 1:
		var pull := roundi(6 * swing)
		draw_polyline([Vector2(7,-16), Vector2(11,-13), Vector2(12,-8), Vector2(11,-3), Vector2(7,0)], GOLD, 2)
		draw_polyline([Vector2(7,-16), Vector2(6-pull,-8), Vector2(7,0)], light)
		block(5-pull,-8,11,1,light)
		diamond(16-pull,-8,2,2,light)
	elif kind > 2:
		draw_set_transform(Vector2(9,-5), 0.32 + swing*1.25)
		block(-2,-14,4,21,INK)
		block(-1,-13,2,19,Color("#b37c51"))
		stamp(AXE_HEAD,-19)
		block(-2,-7,4,2,GOLD)
		block(-3,-3,5,4,TEAM_DEEP[side])
		block(-2,-3,3,2,light)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_set_transform(Vector2(6,-7), 0.32 + swing * 1.24)
		block(-1,-13,2,20,Color("#cb874d"))
		diamond(0,-13,2,4,light)
		block(-4,-10,5,2,accent)
		draw_set_transform(Vector2.ZERO)


