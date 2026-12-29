extends "res://scripts/presentation/pixel_art.gd"

const Standard = preload("res://scripts/presentation/cinematics/war_standard.gd")
const BRASS := Color("#a35d40")
const LIGHT := Color("#ffe8a9")
const SHADOW := Color("#100e23")
const DURATION := 0.68

var opening := 0.0


func _ready() -> void:
	z_index = 32
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	position = Vector2(640,360)
	scale = Vector2(2,2)
	var tween := create_tween()
	tween.tween_method(retract,0.0,1.0,DURATION)
	tween.tween_callback(queue_free)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			queue_free()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		queue_free()
	else:
		return
	get_viewport().set_input_as_handled()


func retract(value: float) -> void:
	opening = value
	queue_redraw()


func _draw() -> void:
	var shift := roundi(smoothstep(0.50,1.0,opening) * 368)
	var approach := 1.0 - smoothstep(0.0,0.30,opening)
	# Paint both curtains before either blade crosses the seam.
	for team in 2:
		var facing := 1 - team*2
		draw_set_transform(Vector2(-facing*shift,0),0,Vector2(facing,1))
		draw_drape(team)
		draw_standard(team,-130-roundi(94*approach))
	for team in 2:
		var facing := 1 - team*2
		var retreat := shift + roundi(120*approach)
		draw_set_transform(Vector2(-facing*retreat,roundi(38*approach)),0,Vector2(facing,1))
		draw_sword(team)
	draw_set_transform(Vector2.ZERO)
	if opening > 0.22 and opening < 0.74:
		draw_sparks(inverse_lerp(0.22,0.74,opening))


func draw_drape(team: int) -> void:
	var dye: Color = TEAM_DEEP[team]
	for x in range(-320,0,2):
		var phase := x*0.115 - opening
		var fold := 0.39 + 0.13*cos(phase) + 0.06*sin(phase*2.4)
		block(x,-180,2,360,SHADOW.lerp(dye,snappedf(fold,0.04)))
	for y in [-166,166]:
		block(-320,y,320,1,BRASS)
		for x in range(-320,0,48):
			diamond(x+15,y,4,4,SHADOW)
			diamond(x+15,y,2,2,GOLD)
	block(-8,-180,8,360,SHADOW)
	block(-6,-180,3,360,GOLD)
	block(-5,-180,1,360,LIGHT)
	for y in [-112,-60,60,112]:
		diamond(-5,y,8,12,SHADOW)
		diamond(-5,y,6,10,GOLD)
		diamond(-5,y,4,7,dye)
		diamond(-5,y,2,3,LIGHT)


func draw_standard(team: int, x: int) -> void:
	# The impact sends a glint from the centre seam along both woven crests.
	var glint := 87 - (opening-0.22)*540
	for i in range(-74,75):
		var phase := 0.105*i - opening*4.0
		var ripple := 2.32*phase + team
		var wave := 4.0*sin(phase) + 1.3*sin(ripple)
		var sheen := snappedf(0.48 + 0.3*cos(phase) + 0.15*cos(ripple),0.06)
		var gleam := maxf(0.0,1.0-absf(i-glint)/16.0)
		var dye: Color = Standard.SHADE[team].lerp(Standard.SILK[team],sheen)
		var thread := BRASS.lerp(LIGHT,minf(1.0,0.13+sheen*0.86+gleam))
		var edge := absi(i)
		var bottom := 123-roundi(edge*0.69)+roundi(wave)
		var col := x+i
		block(col,-180,1,185+bottom,SHADOW)
		if edge > 71:
			continue
		if edge >= 68 or edge == 63:
			dye = thread
		block(col,-180,1,180+bottom,dye)
		block(col,bottom-4,1,4,thread)
		block(col,bottom-10,1,1,thread)

		var radius := 76-roundi(edge*1.33)
		if radius <= 0:
			continue
		var cy := roundi(wave*0.55)
		block(col,cy-radius,1,radius*2,thread)
		if radius > 3:
			block(col,cy-radius+3,1,2*radius-6,dye.lerp(SHADOW,0.62))
		if i >= -36 and i < 36:
			var source := Rect2((i+36)/3,0,1,18)
			var light := 1.05 + 0.4*sheen + 0.42*gleam
			draw_texture_rect_region(crest_texture(team),Rect2(col,cy-27,1,54),source,Color(light,light,light))
	for y in [-54,54]:
		var cy: int = y-roundi(2*sin(opening*4.0))
		diamond(x,cy,5,8,GOLD)
		diamond(x,cy-1,2,4,LIGHT)


func draw_sword(team: int) -> void:
	shape([Vector2(-29,19),Vector2(18,-28),Vector2(33,-33),Vector2(28,-18),Vector2(-19,29)],SHADOW)
	shape([Vector2(-27,20),Vector2(19,-26),Vector2(30,-30),Vector2(26,-19),Vector2(-20,27)],Color("#a2b5db"))
	shape([Vector2(-27,20),Vector2(19,-26),Vector2(30,-30),Vector2(-24,24)],Color("#fff8d7"))
	for i in range(24,40):
		block(-i-3,i-3,6,6,SHADOW)
		block(-i-2,i-2,4,4,BRASS if i%4 else GOLD)
	for i in range(-10,11):
		block(-24+i-2,24+i-2,5,5,BRASS)
		block(-24+i-2,24+i-2,4,4,GOLD)
		block(-24+i-2,24+i-2,2,2,LIGHT)
	for x in [24,40]:
		diamond(-x,x,7,7,SHADOW)
		diamond(-x,x,6,6,LIGHT)
		diamond(-x,x,4,4,TEAM_DEEP[team])
		diamond(-x,x,2,2,TEAM_COLOR[team])


func draw_sparks(t: float) -> void:
	var flash := (1.0 - smoothstep(0.12,0.60,t)) * smoothstep(0.0,0.1,t)
	if flash > 0.02:
		diamond(0,0,roundi(195*flash),6,Color(LIGHT,flash))
		diamond(0,0,8,roundi(112*flash),Color(LIGHT,flash))
		diamond(0,0,18,18,Color(Color.WHITE,flash))
	for i in 26:
		var speed := 56 + i*73%104
		var p := Vector2.from_angle(i*2.4)*speed*(1.0-(1.0-t)*(1.0-t))
		p.y += 32*t*t
		diamond(roundi(p.x),roundi(p.y),1+i%2,2+i%3,Color(LIGHT if i%3 else GOLD,1.0-t))
