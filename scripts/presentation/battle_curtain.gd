extends "res://scripts/presentation/pixel_art.gd"

var opening := 0.0

func _ready() -> void:
	z_index = 32
	var tween := create_tween()
	tween.tween_method(retract,0.0,1.0,0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(queue_free)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and opening < 0.96:
		get_viewport().set_input_as_handled()

func retract(value: float) -> void:
	opening = value
	queue_redraw()

func _draw() -> void:
	var shift := roundi(opening * 172) * 4
	for team in 2:
		var sign_x := -1 if team == 0 else 1
		var edge := 640 + sign_x * shift
		var start := edge - 640 if team == 0 else edge
		block(start,0,640,720,Color("#101125"))
		for i in 10:
			var stripe: Color = TEAM_DEEP[team].darkened(0.58 + 0.06*(i%2))
			block(start+i*64,0,60,720,stripe)
		var trim := edge-16 if team == 0 else edge
		block(trim,0,16,720,INK)
		block(trim+3,0,10,720,GOLD)
		block(trim+5,0,6,720,TEAM_DEEP[team])
		for y in range(72,720,144):
			diamond(trim+8,y,16,24,INK)
			diamond(trim+8,y,12,18,GOLD)
			diamond(trim+8,y,8,12,TEAM_COLOR[team])
			diamond(trim+8,y,3,6,Color("#fff2ca"))
