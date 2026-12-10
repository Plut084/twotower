@tool
extends "res://scripts/presentation/pixel_art.gd"

var marker := -2.0
var ghost := 99
var travel: Tween
var destination := -2

func move_to(value: int) -> void:
	if value == destination:
		return
	destination = value
	if travel:
		travel.kill()
	travel = create_tween()
	travel.tween_method(set_marker, marker, float(value), 0.42).set_trans(Tween.TRANS_SINE)

func set_marker(value: float) -> void:
	marker = value
	queue_redraw()

func preview(value: int) -> void:
	if ghost != value:
		ghost = value
		queue_redraw()

func _draw() -> void:
	for side in 2:
		var x := -320 if side == 0 else 0
		var tint: Color = TEAM_COLOR[side]
		block(x,-6,320,13,Color("#070a1c"))
		block(x,-5,320,1,tint.darkened(0.5))
		block(x,5,320,1,tint.darkened(0.65))
		block(x,-2,320,5,tint.darkened(0.4))
		block(x,-2,320,1,tint)
	for i in range(-5,6):
		var x := i*64
		var tint: Color = GOLD if i==0 else TEAM_COLOR[0 if i<0 else 1]
		diamond(x,0,13,13,INK)
		diamond(x,0,10,10,tint)
		diamond(x,0,8,8,tint.darkened(0.66))
		diamond(x,0,4,4,tint.darkened(0.25))
		draw_string(ThemeDB.fallback_font,Vector2(x-15,32),str(absi(i)),HORIZONTAL_ALIGNMENT_CENTER,30,16,tint)
	var center := roundi(marker*64)
	if ghost != 99:
		var x := ghost*64
		if x != center:
			draw_dashed_line(Vector2(center,0),Vector2(x,0),Color("#fff6ad"),3,7)
		draw_polyline([Vector2(x,-15),Vector2(x+15,0),Vector2(x,15),Vector2(x-15,0),Vector2(x,-15)],Color("#ffed9e"),2)
	diamond(center,0,22,22,Color("#ffd67e33"))
	diamond(center,0,18,18,Color("#794331"))
	diamond(center,0,15,15,GOLD)
	diamond(center,0,12,12,Color("#fff2b9"))
	diamond(center,0,8,8,Color("#ef982c"))
	diamond(center-2,-2,4,4,Color.WHITE)
