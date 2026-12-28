@tool
extends "res://scripts/presentation/pixel_art.gd"

const MORTAR := Color("#16152f")
const SHADE := Color("#0e112a")
const SLATE := [Color("#413b5d"), Color("#383453"), Color("#454361"), Color("#373652")]
const COPPER := Color("#a96e58")
const SUN := Color("#ffdc93")
const SPRING := 348


func _draw() -> void:
	for x in range(0,641,160):
		_pier(x)
	for x in range(80,640,160):
		_arch(x)
	_deck()
	for x in [15,126,178,303,354,446,497,606]:
		_ivy(x)


func _pier(cx: int) -> void:
	# 每层错缝铺砖，靠拱洞处的断面由拱石盖住。
	for row in 11:
		var y := 274+row*8
		var rise := maxi(0,SPRING-y-7)
		var reach := 80-ceili(sqrt(maxi(0,58*58-rise*rise)))
		var left := maxi(0,cx-reach)
		var right := mini(640,cx+reach)
		block(left,y,right-left,8,MORTAR)
		for col in range(-5,5):
			var start := cx+col*18+(row%2)*9
			var x := maxi(start,left)
			var width := mini(start+17,right)-x
			if width <= 0:
				continue
			var seed := (x*13+y*7)%23
			var stone: Color = SLATE[seed%4]
			block(x,y,width,7,stone)
			block(x,y,width,1,stone.lightened(0.16))
			block(x,y+6,width,1,Color("#26213d"))
			if width > 10:
				block(x+2,y+1,3+seed%7,1,Color("#645675"))
				block(x+seed%8,y+4,3,1,Color("#2f2947"))
				block(x+8,y+3,1,1,Color("#655579"))
	# 收窄的扶壁在桥面下方承重，底部重新向外展开。
	for row in 7:
		var half := 6+absi(row-4)
		var y := 277+row*12
		block(cx-half-1,y,half*2+2,12,MORTAR)
		block(cx-half,y,half*2,10,Color("#524964"))
		block(cx-half,y,half*2,1,Color("#887287"))
		block(cx-half+1,y+1,2,9,Color("#71607a"))
		block(cx+half-4,y+1,4,9,Color("#342e4d"))
	block(cx-15,276,30,5,MORTAR)
	block(cx-14,276,28,3,Color("#76617b"))
	block(cx-13,276,26,1,COPPER)


func _arc_y(dx: float, radius: int) -> int:
	if dx >= radius:
		return 360
	return SPRING-roundi(sqrt(radius*radius-dx*dx))


func _arch(cx: int) -> void:
	# 按整像素列描拱石与内沿阴影，拱洞保留透明。
	for x in range(cx-74,cx+74):
		var dx := absf(x+0.5-cx)
		var outer := _arc_y(dx,74)
		var lip := _arc_y(dx,72)
		var face := _arc_y(dx,70)
		var inset := _arc_y(dx,60)
		var inner := _arc_y(dx,58)
		var bottom := _arc_y(dx,52)
		block(x,outer,1,bottom-outer,SHADE)
		block(x,lip,1,face-lip,Color("#b08a83"))
		block(x,face,1,inset-face,Color("#68597a").darkened(dx*0.004))
		block(x,inset,1,inner-inset,Color("#302946"))
		block(x,inner,1,_arc_y(dx,55)-inner,Color("#201b38"))
	# 石缝沿半径走向排列。
	for joint in range(-7,8):
		var angle := PI*joint/15.0
		var normal := Vector2(sin(angle),-cos(angle))
		for r in range(58,71):
			var p := Vector2i((normal*r).round())
			block(cx+p.x-1,SPRING+p.y,2,2,MORTAR)
		var notch := Vector2i((normal.rotated(0.07)*68).round())
		block(cx+notch.x,SPRING+notch.y,3,1,Color("#9c8192"))
	for i in 17:
		var width := 9-i/4
		block(cx-width,276+i,2*width,1,MORTAR)
		block(cx-width+2,276+i,2*width-4,1,Color("#837087"))
		block(cx-width+2,276+i,2,1,Color("#d09c7a"))
	block(cx-8,276,16,2,SUN)


func _deck() -> void:
	block(0,254,640,22,MORTAR)
	block(0,261,640,4,Color("#a2818b"))
	for i in 40:
		var x := 16*i
		var y := 250 if i%5 == 0 else 253
		block(x,y,16,256-y,MORTAR)
		block(x+1,y+1,14,255-y,Color("#655271"))
		block(x+1,y,14,1,Color("#eab18c"))
		# 脚下铺面，远侧有窄栏，近侧做双层挑檐。
		block(x,257,15,3,Color("#866b83"))
		block(x,257,13,1,Color("#ac8686"))
		block(x+7,261,1,4,MORTAR)
		block(x-7,261,8+i%6,1,Color("#ddb19a"))
		block(x-4,263,3+i%4,1,Color("#74617b"))
		block(x,267,15,6,Color("#635270") if i%3 else Color("#554966"))
		block(x,267,15,1,Color("#edb98a"))
		block(x,268,4+i%8,1,Color("#907486"))
		block(x+10,270,2,1,Color("#423956"))
		block(x,272,15,1,Color("#3c314e"))
	block(0,265,640,1,COPPER)
	block(0,274,640,1,Color("#966754"))
	for x in range(0,640,32):
		block(x,265,16,1,SUN)
		block(x+5,274,9,1,GOLD)


func _ivy(x: int) -> void:
	for stem in 5:
		var length := 5+(x*7+stem*13)%27
		var start := x+stem*5
		for i in length:
			var left := start+roundi(sin(i*0.32+stem)*2)
			var top := 265+i
			block(left,top,2,2,Color("#102439"))
			if i%3:
				continue
			var edge := left-2 if i%2 else left+1
			block(edge,top,3,3,Color("#143845"))
			block(edge,top,3,2,Color("#216052"))
			block(edge,top,2,1,Color("#92ac58") if i < 6 else Color("#3c8660"))
		if (start+stem)%7 == 0:
			block(start-1,265,3,1,Color("#ff992e"))
			block(start,264,1,3,SUN)
