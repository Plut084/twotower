extends "res://scripts/presentation/pixel_art.gd"

signal arrived

const LIGHT := Color("#fff9cf")
const AMBER := Color("#ffbc41")
var start: Vector2
var bend: Vector2
var finish: Vector2
var tint: Color
var elapsed := 0.0


func launch(point: Vector2, team: int, destination: Vector2, delay := 0.0) -> void:
	z_index = 8
	start = point
	tint = TEAM_COLOR[team]
	finish = destination
	bend = start + Vector2(0,-100)
	var flight := create_tween()
	visible = false
	flight.tween_callback(show).set_delay(delay)
	flight.tween_method(advance,0.0,1.0,0.5)
	flight.tween_callback(arrived.emit)
	flight.tween_method(advance,1.0,1.5,0.25)
	flight.tween_callback(queue_free)


func advance(t: float) -> void:
	elapsed = t
	queue_redraw()


func _draw() -> void:
	# 金色物资沿弧线变为受益方的颜色，抵达后点亮战势图标。
	for impact in [false,true]:
		var t := (elapsed - float(impact)) * 2.0
		if t < 0 or t >= 1:
			continue
		var center := finish if impact else start
		for i in 12:
			var ray := Vector2.from_angle(i * TAU / 12)
			var p := center + ray * (8 + (1 - pow(1-t,2)) * (36 if i % 2 else 24))
			var r := ceili(4 * (1 - t))
			diamond(roundi(p.x),roundi(p.y),r,r,AMBER if i % 2 else tint)
	for i in range(12,-1,-1):
		var t := elapsed - i * 0.018
		if t < 0 or t > 1:
			continue
		var p := start.bezier_interpolate(bend,finish + Vector2(0,-120),finish,t).round()
		var r := 9 - i / 2
		var color := AMBER.lerp(tint,t)
		diamond(p.x,p.y,r+4,r+4,Color(color,0.28))
		diamond(p.x,p.y,r,r,color)
		if i == 0:
			diamond(p.x,p.y,5,12,LIGHT)
			diamond(p.x,p.y,12,4,LIGHT)
