extends "res://scripts/presentation/units/body.gd"

# Close-up sprites use the swordsman's palette, plume and shield at twice the resolution.
const VISOR := [
	"........###########...........",
	"......##msswwwwwsss##.........",
	"....##dmswwwwwssssmss##.......",
	"...#dmsswwwwssssmmssssm#......",
	"..#dmsswwwssmmmswwsssmms#.....",
	"..#mswwssmmmswwwwsssmmsms#....",
	".#dssmsmmmswwssmmssmmssms#....",
	".#dmmmmmsmmssssmmdddddmmm##...",
	".#dmmsmsmmmdd##msswwwwwwww##..",
	"#ddmsmmd###yy#swwwwwwwwwwsss#.",
	"#dmmmmd#yrwy#msssssssssssssmm#",
	"#dmmmmm#rwyoy#mmmmmmmmmmmmmd#.",
	"#dmsmmd#oyyr#d##############..",
	"#dmmsmmd###md##aa######aa##...",
	".#dmmssmm#msd##wa######wa##...",
	".#ddmssmm#msd##############...",
	"..#ddmmssm#ss#dmmmssswwssm#...",
	"...#ddmmss#ssm#dsdsmsmsmsm#...",
	"....##ddmm#msm#dmdmdmdmdm#....",
	"......##ddm#mmm#sssssssm#.....",
	"........###dmmmdmmmmmmm#......",
	"...........############......."]
const CUIRASS := [
	"....####aaaaaaaaaa###....",
	"..##wsss#bbbbbbbbysss#...",
	".#wwwwsss#mmmyyys#wwms#..",
	"#wwssmsmsm#wwyywww#sssm#.",
	"#ssmmsmsmd#sssssssm#ddm#.",
	"#mmsmmddm#msmmmsmsm#msm#.",
	".#mdmmmdd#msmmmsmsm#dd#..",
	"..######b#dmmsmsmmd#d#...",
	"...#mm#bb#ddddddddm##....",
	"...#dd#rooooyyyooorr#....",
	"....###rooooayyaoor#.....",
	".....##aaaabyyyabaa#.....",
	".....#aabbbaaaabbba#.....",
	"....#mm#bbbbbbbbbmms#....",
	"....#md####bbbb##dmms#...",
	"....###....####...###...."]
const BOOT := [
	"..#####...",
	".#mswsm#..",
	"#mssmmd#..",
	"#dmmdmd#..",
	".#dddmd##.",
	".#mmmmmsm#",
	".#ddmmmmm#",
	".#########"]
const TRIM := Color("#ffca60")
const GILT := Color("#a26039")
const EDGE := Color("#101027")
var fallen := false
var time := 0.0


func _draw() -> void:
	var pose := smoothstep(0.10,0.95,time)
	var kneel := pose if fallen else 0.0
	var raise_arm := 0.0 if fallen else pose
	var drop := roundi(6*kneel)
	_cloak(kneel)
	stamp(BOOT,-12-roundi(kneel*4),-8)
	stamp(BOOT,3+roundi(kneel*3),-8)
	stamp(CUIRASS,-13,-23+drop)
	_shield(kneel)
	var nod := 0.32*kneel-0.09*raise_arm+0.018*sin(3*time)
	draw_set_transform(Vector2(3*kneel,-22+drop),nod)
	stamp(VISOR,-14,-21)
	_feather()
	draw_set_transform(Vector2.ZERO)
	_weapon(pose,drop)


func _cloak(kneel: float) -> void:
	var cloth: Color = TEAM_DEEP[side]
	for i in 34:
		var t := i/33.0
		var wave := sin(4*time-i*0.23)
		var top := -22+roundi(6*kneel+t*(7+3*kneel)+wave*t*(4-3*kneel))
		var base := mini(-1,top+16-roundi(5*t))
		var x := -7-i
		block(x,top,1,base-top+1,EDGE)
		block(x,top+1,1,base-top-1,cloth.lerp(TEAM_COLOR[side],0.18+wave*0.18))
		block(x,top+1,1,2,TEAM_COLOR[side])
		block(x,base-4,1,3,cloth.darkened(0.22))
		block(x,base-2,1,1,TRIM)


func _feather() -> void:
	for i in 24:
		var t := i/24.0
		var y := -26+roundi(t*t*6+sin(time*4-t*5)*t*2)
		var h := mini(7,1+mini(i,23-i)*2)
		block(-i,y,1,h,EDGE)
		if h > 2:
			block(-i,y+1,1,h-2,TEAM_DEEP[side])
			block(-i,y+1,1,h/2,TEAM_COLOR[side])
		if i >= 6 and i < 15:
			block(-i,y+1,1,1,Color("#fff9dd"))
	block(-5,-23,6,3,EDGE)
	block(-4,-23,4,2,TRIM)


func _shield(kneel: float) -> void:
	draw_set_transform(Vector2(-14,-13+kneel),-0.32*kneel)
	for i in 23:
		var x := i-11
		var rim := absi(x)
		var y := -12+rim/2
		var h := 25-rim/2-roundi(11*pow(rim/11.0,1.7))
		block(x,y,1,h,EDGE)
		if rim < 11:
			block(x,y+1,1,h-2,GILT)
			block(x,y+1,1,h-3,TRIM)
		if rim < 9:
			block(x,y+3,1,h-6,TEAM_DEEP[side])
			block(x,y+3,1,2,TEAM_COLOR[side])
	draw_crest(side,Rect2(-8,-6,17,13))
	diamond(0,-10,2,2,Color("#fff6c1"))
	draw_set_transform(Vector2.ZERO)


func _weapon(pose: float, drop: int) -> void:
	var grip := Vector2(28,-24) if fallen else Vector2(20+3*pose,-18-15*pose)
	var shoulder := Vector2(6,-17+drop)
	var elbow := (shoulder+grip)/2+Vector2(2,4)
	for part in [[shoulder,elbow],[elbow,grip]]:
		draw_line(part[0],part[1],EDGE,9)
		draw_line(part[0],part[1],Color("#7480ac"),6)
		draw_line(part[0]-Vector2(0,2),part[1]-Vector2(0,2),Color("#bdd8f6"),2)
	diamond(roundi(elbow.x),roundi(elbow.y),4,4,EDGE)
	diamond(roundi(elbow.x),roundi(elbow.y),3,3,TRIM)
	diamond(roundi(elbow.x),roundi(elbow.y),2,2,TEAM_DEEP[side])
	var angle := PI if fallen else 0.93-0.66*pose+0.012*sin(time*3)
	draw_set_transform(grip,angle)
	var length := 24 if fallen else 36
	for i in range(4,length+1):
		var w := mini(4,1+(length-i)/2)
		block(-w,-i,2*w+1,1,EDGE)
		if w > 1:
			block(1-w,-i,2*w-1,1,Color("#d4edff"))
			block(1,-i,w-1,1,Color("#71afe0"))
			block(0,-i,1,1,Color("#fffbe3"))
		if w == 4:
			block(-3,-i,1,1,Color("#fff6d7"))
	block(-2,-4,5,11,EDGE)
	for i in range(-10,11):
		var y := -7+maxi(0,absi(i)-6)/2
		block(i,y,1,4,EDGE)
		block(i,y+1,1,2,TRIM)
		block(i,y+1,1,1,Color("#fff4c2"))
	diamond(0,-5,4,4,GILT)
	diamond(0,-5,3,3,TRIM)
	diamond(0,-5,2,2,TEAM_COLOR[side])
	diamond(0,7,3,3,GILT)
	diamond(0,7,2,2,TRIM)
	block(-4,-2,9,6,EDGE)
	block(-3,-1,7,4,Color("#7480ac"))
	block(-3,-1,6,2,Color("#d9e8ff"))
	for finger in [-2,0,2]:
		block(finger,0,1,3,Color("#475275"))
		block(finger,0,1,1,Color.WHITE)
	var shine := maxf(0.0,sin(3*time-2.0))
	if not fallen and shine > 0.1:
		diamond(0,-30,roundi(13*shine),1,Color(Color.WHITE,shine))
		diamond(0,-30,1,roundi(13*shine),Color(Color.WHITE,shine))

