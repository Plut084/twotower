extends "res://scripts/presentation/pixel_art.gd"

const IVORY := Color("#fff8da")
var card: Panel
var emblem: Node2D
var start: Vector2
var target := Vector2.ZERO
var points: Array[Vector2] = []
var tint: Color
var initial_scale: float
var progress := 0.0
var burst := -1.0


func setup(face: Panel, source: Vector2, cells: Array, color: Color, local: bool) -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	card = face
	card.reparent(self,false)
	card.pivot_offset = card.size * 0.5
	emblem = card.get_child(0)
	emblem.reparent(self,false)
	initial_scale = 1.0 if local else 0.58
	tint = color
	card.position = to_local(source) - card.pivot_offset
	start = to_local(source) + (emblem.position - card.pivot_offset) * initial_scale
	# 多目标法术先飞向落点的中心，施放时再把光环分到各格。
	for cell in cells:
		var p := to_local(cell.to_global(Vector2(22,17)))
		points.append(p)
		target += p
	target /= points.size()
	advance(0.0)


func _path(t: float) -> Vector2:
	var u := smoothstep(0.06,0.94,t)
	var lift := clampf(start.distance_to(target)*0.21,38,86)
	var p := start.lerp(target,u) + Vector2.UP * lift * sin(PI*u)
	p.y = maxf(p.y,36)
	return p.round()


func advance(t: float) -> void:
	progress = t
	var peel := smoothstep(0.0,0.32,t)
	card.scale = Vector2.ONE * initial_scale * (1.0-0.42*peel)
	card.modulate.a = 1.0-peel
	emblem.position = _path(t)
	var focus := smoothstep(0.72,1.0,t)
	emblem.scale = Vector2.ONE * lerpf(initial_scale*2,2.65,peel) * (1.0-0.84*focus)
	emblem.modulate = Color.WHITE.lerp(Color(2,2,2),focus)
	queue_redraw()


func release() -> void:
	# 与战场法术的前摇重叠，不延后命中帧。
	emblem.hide()
	burst = 0.0
	queue_redraw()
	var echo := create_tween()
	echo.tween_method(func(t: float):
		burst = t
		queue_redraw()
	,0.0,1.0,0.2)
	echo.tween_callback(queue_free)


func _draw() -> void:
	if burst >= 0.0:
		var fade := 1.0-burst
		for point in points:
			var p := target.lerp(point,1.0-fade*fade)
			draw_arc(p,8+31*(1.0-fade*fade),0,TAU,12,Color(tint,fade),2+3*fade)
			var r := maxi(1,roundi(21*fade))
			diamond(roundi(p.x),roundi(p.y),r,3,Color(IVORY,fade))
			diamond(roundi(p.x),roundi(p.y),3,r,Color(IVORY,fade))
		return
	var t := progress
	var light := smoothstep(0.0,0.24,t)
	var center := _path(t)
	var previous := center
	for i in range(1,13):
		var age := i/12.0
		var p := _path(maxf(0.0,t-0.3*age))
		var alpha := light*(1.0-age)
		draw_line(previous,p,Color(tint,0.58*alpha),15-12*age)
		draw_line(previous,p,Color(IVORY,alpha),5-4*age)
		if i%2 == 0:
			var spark := p + Vector2(sin(i*2+t*9),cos(i*3+t*9))*age*24
			diamond(roundi(spark.x),roundi(spark.y),2,4,Color(tint,alpha))
		previous = p
	var radius := 32.0-23.0*smoothstep(0.72,1.0,t)
	draw_circle(center,radius,Color(INK,0.7*light))
	for i in 4:
		var angle := i*PI/2 + t*2.2
		draw_arc(center,radius,angle,angle+1.18,6,Color(tint,light),3)
		var p := center + Vector2.RIGHT.rotated(angle+1.36)*radius
		diamond(roundi(p.x),roundi(p.y),3,4,Color(IVORY,light))
