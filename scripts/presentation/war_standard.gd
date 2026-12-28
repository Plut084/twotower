extends "res://scripts/presentation/pixel_art.gd"

const SILK := [Color("#437fc6"),Color("#d5484e")]
const SHADE := [Color("#132348"),Color("#491834")]
const BRONZE := Color("#965438")
const LIGHT := Color("#ffedba")
const DARK := Color("#21152b")
const WIDTH := 105
const HEIGHT := 70

var team := 0
var fallen := false
var time := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	var top := -126 if fallen else -133
	for i in WIDTH:
		draw_fold(i,top)
	draw_staff(top)


func draw_fold(i: int, top: int) -> void:
	# The crest and the hems follow the same travelling folds as the cloth.
	var u := float(i)/(WIDTH-1)
	var phase := time*(2.4 if fallen else 4.3) - 8.8*u
	var ripple := phase*1.75 - u*3.0
	var wave := 6.0*sin(phase) + 1.6*sin(ripple)
	var drop := 22.0*u*u if fallen else 3.0*sin(PI*u)
	var x := i+2
	var y := top + roundi(drop + u*wave*(0.38 if fallen else 1.0))
	var sheen := 0.5 + 0.32*cos(phase) + 0.13*cos(ripple)
	if fallen:
		sheen *= 0.62
	var dye: Color = SHADE[team].lerp(SILK[team],sheen)
	var thread := BRONZE.lerp(LIGHT,sheen)
	if i < 8:
		dye = dye.darkened(0.3)
	if i in [6,8]:
		dye = thread
	# Swallow tails. On the broken standard the tears stay fixed in the fabric.
	var split := maxi(0,i-83)
	var upper := 0
	var lower := HEIGHT
	if fallen:
		var fray := i*37%5
		upper = maxi(0,15-3*absi(i-77)+fray)
		lower -= maxi(0,11-3*absi(i-55)+fray)
		if i > 75:
			split = 1 + (i-75)/2 + fray
			lower -= maxi(0,i-72)/2 + fray
		if i > 82:
			upper += i-82 + fray
	if split > 0:
		draw_strip(x,y,upper,35-split,dye,thread)
		draw_strip(x,y,35+split,lower,dye,thread)
	else:
		draw_strip(x,y,upper,lower,dye,thread)
	if i == WIDTH-1 and not fallen:
		block(x,y,1,35-split,thread)
		block(x,y+35+split,1,35-split,thread)
	draw_device(x,y+35,i-43,dye,thread,sheen)


func draw_strip(x: int, y: int, start: int, end: int, dye: Color, thread: Color) -> void:
	var height := end-start
	if height <= 0:
		return
	block(x,y+start,1,height,DARK)
	if height < 3:
		return
	block(x,y+start+1,1,height-2,dye)
	if height < 9:
		return
	if start == 0 or not fallen:
		block(x,y+start+1,1,2,thread)
		block(x,y+start+5,1,1,thread)
	if end == HEIGHT or not fallen:
		block(x,y+end-3,1,2,thread)
		block(x,y+end-6,1,1,thread)


func draw_device(x: int, cy: int, offset: int, dye: Color, thread: Color, sheen: float) -> void:
	var radius := 26-roundi(absi(offset)*0.8)
	if radius > 0:
		block(x,cy-radius,1,2*radius,thread)
		if radius > 2:
			block(x,cy-radius+2,1,2*radius-4,dye.lerp(DARK,0.62))
	if offset < -24 or offset >= 24:
		return
	var source := Rect2((offset+24)/2,0,1,18)
	var dest := Rect2(x,cy-18,1,36)
	var light := 0.98+0.44*sheen
	draw_texture_rect_region(crest_texture(team),dest,source,Color(light,light,light))


func draw_staff(top: int) -> void:
	block(-3,-140,7,140,DARK)
	block(-2,-140,5,140,BRONZE)
	block(-1,-140,2,140,GOLD)
	block(2,-140,1,140,Color("#643434"))
	for y in [-139,top+3,top+HEIGHT-4,-23,-5]:
		block(-5,y-3,11,7,DARK)
		block(-4,y-2,9,5,BRONZE)
		block(-4,y-2,9,2,GOLD)
		block(-3,y-2,4,1,LIGHT)
	for y in [-145,top+35]:
		diamond(0,y,8,11,DARK)
		diamond(0,y,7,9,BRONZE)
		diamond(0,y-1,6,8,GOLD)
		diamond(0,y-2,4,6,LIGHT)
		diamond(0,y,4,6,TEAM_DEEP[team])
		diamond(0,y-1,3,4,TEAM_COLOR[team])
		block(-1,y-3,2,2,Color.WHITE)
