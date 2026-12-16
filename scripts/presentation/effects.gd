extends Node2D

var source: Vector2
var target: Vector2
var progress := -1.0
var elapsed := 0.0
var countering := false

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()

func play(start: Vector2, end: Vector2, damage: int, defender: Node2D, attacker = null, counter_damage: int = 0) -> void:
	countering = attacker != null
	source = to_local(start)
	target = to_local(end)
	var tween := create_tween()
	tween.tween_method(animate, 0.0, 0.7, 0.29)
	tween.tween_callback(defender.hit)
	if countering:
		tween.tween_callback(attacker.hit)
	tween.tween_method(animate, 0.7, 1.0, 0.13)
	await tween.finished
	animate(-1.0)
	var actual: int = defender.incoming(damage) if defender.has_method("incoming") else damage
	popup(end, "抵挡" if actual == 0 else "-%d" % actual, Color("#ffdf93"))
	if countering:
		var actual_counter: int = attacker.incoming(counter_damage)
		popup(start, "抵挡反击" if actual_counter == 0 else "反击 -%d" % actual_counter, Color("#ff997c"))
		countering = false

func popup(point: Vector2, value: String, tint: Color) -> void:
	var number := Label.new()
	number.text = value
	number.position = to_local(point) + Vector2(5, -15)
	number.scale = Vector2.ONE * 0.5
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	number.add_theme_font_size_override("font_size", 26)
	number.add_theme_color_override("font_color", tint)
	number.add_theme_color_override("font_outline_color", Color("#30182a"))
	number.add_theme_constant_override("outline_size", 5)
	add_child(number)
	var rise := number.create_tween().set_parallel()
	rise.tween_property(number, "position:y", number.position.y - 14, 0.48)
	rise.tween_property(number, "modulate:a", 0.0, 0.28).set_delay(0.2)
	rise.chain().tween_callback(number.queue_free)

func animate(value: float) -> void:
	progress = value
	queue_redraw()

func _draw() -> void:
	for i in 48:
		var x := fmod(i * 97.0 + elapsed * 5, 640.0)
		var y := 282 - fmod(i * 19.0 + elapsed * 4, 227.0)
		if x > 145 and x < 495 and y > 91 and y < 270:
			continue
		var glow := 0.4 + 0.35 * sin(elapsed * 2 + i)
		draw_circle(Vector2(x,y), 3, Color(1,0.7,0.3,glow * 0.14))
		draw_rect(Rect2(roundf(x),roundf(y),2,1), Color(1,0.9,0.53,glow))
	if progress < 0:
		return
	var gold := Color("#ffe391")
	var red := Color("#ff7059")
	var tip := source.lerp(target, minf(progress / 0.7, 1.0))
	draw_dashed_line(source, target, Color("#ffe39199"), 1, 4)
	if countering:
		var back := target.lerp(source, minf(progress / 0.7, 1.0))
		draw_line(back.lerp(target, 0.18), back, red, 2)
		draw_circle(back, 2, Color.WHITE)
		draw_arc(source, 12, 0, TAU, 24, red, 1.5)
	draw_line(tip.lerp(source, 0.18), tip, gold, 2)
	draw_circle(tip, 2, Color.WHITE)
	for i in 4:
		var angle := i * PI / 2
		draw_arc(target, 12, angle - 0.5, angle + 0.5, 8, red, 2)
	var cursor := target - Vector2(0, 10)
	draw_colored_polygon([cursor, cursor + Vector2(-4,-4), cursor + Vector2(4,-4)], gold)
	if progress > 0.7:
		for i in 8:
			var ray := Vector2.RIGHT.rotated(i * PI / 4)
			draw_line(target + ray * 3, target + ray * (progress - 0.7) * 60, gold, 2)


