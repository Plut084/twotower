extends "res://scripts/presentation/pixel_art.gd"

var source: Vector2
var target: Vector2
var progress := -1.0
var elapsed := 0.0
var weapon := 0
var countering := false

func _process(delta: float) -> void:
	var frame := int(elapsed * 20)
	elapsed += delta
	if int(elapsed * 20) != frame:
		queue_redraw()

func play(start: Vector2, end: Vector2, damage: int, defender: Node2D, attacker = null, counter_damage: int = 0, kind := 0) -> void:
	weapon = kind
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
	number.position = to_local(point) + Vector2(0, -14)
	number.scale = Vector2.ONE * 0.5
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	number.add_theme_font_size_override("font_size", 26)
	number.add_theme_color_override("font_color", tint)
	number.add_theme_color_override("font_outline_color", Color("#30182a"))
	number.add_theme_constant_override("outline_size", 5)
	add_child(number)
	number.pivot_offset = number.get_combined_minimum_size()*0.5
	number.position -= number.pivot_offset
	number.scale = Vector2.ONE * 0.72
	var rise := number.create_tween().set_parallel()
	rise.tween_property(number,"scale",Vector2.ONE*0.5,0.18).set_trans(Tween.TRANS_BACK)
	rise.tween_property(number, "position:y", number.position.y - 14, 0.48)
	rise.tween_property(number, "modulate:a", 0.0, 0.28).set_delay(0.2)
	rise.chain().tween_callback(number.queue_free)

func animate(value: float) -> void:
	progress = value
	queue_redraw()

func _draw() -> void:
	draw_foreground()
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
	attack_path(source,target,Color("#ffce5f"),weapon)
	if countering:
		attack_path(target,source,Color("#ff785b"),0)

func draw_foreground() -> void:
	# Pine boughs and wind-blown needles stay outside the grid and castle labels.
	for side in 2:
		draw_set_transform(Vector2(side*640,0),0,Vector2(1-side*2,1))
		for i in 3:
			var x := i*6
			var top := 223+i*12+roundi(sin(elapsed*1.6+i+side)*1.4)
			block(x,top,2,284-top,Color("#0c152f"))
			for j in 6:
				var y := top+j*5
				var w := 2+j
				for n in range(-w,w+1):
					var branch := y+absi(n)/2+(n+j)%2
					block(x+n,branch,1,3+(n+7)%3,Color("#0c152f"))
					if n>0 and (j+n)%3:
						block(x+n,branch,1,1,Color("#154460"))
				block(x+w,y+w/2+3,2,1,Color("#145068"))
		for i in 7:
			var x := int(elapsed*13+i*29)%156
			var y := 76+int(elapsed*8+i*53+sin(elapsed*2+i)*4)%145
			block(x,y,2,1,Color("#ffbe68aa"))
			block(x+2,y+roundi(sin(elapsed*5+i)),1,1,Color("#ffdf9a9c"))
	draw_set_transform(Vector2.ZERO)

func attack_path(start:Vector2, end:Vector2, color:Color, kind:int) -> void:
	var axis := end-start
	var f := clampf((progress-0.29)/0.41,0,1)
	var arc := minf(26,axis.length()*0.17) if kind == 1 else 0.0
	if progress < 0.7:
		# The wind-up holds at the weapon until the bowstring / blade releases.
		if f <= 0:
			return
		var tip := start+axis*f+Vector2.UP*arc*sin(PI*f)
		var angle := (axis+Vector2.UP*arc*PI*cos(PI*f)).angle()
		draw_set_transform(tip.round(),angle)
		for i in 8:
			block(-5-i*4,-1,5,2,Color(color,(8-i)*0.085))
		if kind == 1:
			block(-17,-1,18,3,INK)
			block(-16,0,14,1,GOLD)
			for j in 3:
				block(-16-j,-j,4,1,color)
				block(-16-j,j,4,1,color)
			shape([Vector2(-5,-3),Vector2(2,0),Vector2(-5,3)],Color.WHITE)
		else:
			diamond(-7,0,12,3,color)
			diamond(-5,0,10,2,Color.WHITE)
		draw_set_transform(Vector2.ZERO)
		return
	var t := (progress-0.7)/0.3
	draw_set_transform(end.round(),axis.angle())
	draw_circle(Vector2.ZERO,17,Color(color,(1-t)*0.3))
	if kind in [0,12]:
		var radius := 13+t*6
		draw_arc(Vector2(-10,0),radius,-1.35+1.5*t,1.25+0.6*t,14,Color(color,1-t),4)
		draw_arc(Vector2(-10,0),radius+2,-1.35+1.5*t,1.25+0.6*t,14,Color.WHITE,1)
	else:
		diamond(0,0,roundi(16*(1-t)),3,Color.WHITE)
	for i in 11:
		var v := Vector2.RIGHT.rotated(i*2.4)
		var point := v*(4+(i%4+3)*t*4)
		draw_line(point,point+v*6*(1-t),Color(color,1-t),2)
		if t < 0.6:
			draw_line(v*2,v*9,Color.WHITE,2)
	draw_set_transform(Vector2.ZERO)
