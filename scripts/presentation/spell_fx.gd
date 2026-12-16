extends Node2D

const Spell = preload("res://scripts/cards/spell.gd")
const Effect = Spell.Effect
var icon := -1
var preview: Array = []
var preview_tint := Color.WHITE
var points: Array[Vector2] = []
var active: Spell
var progress := 0.0
@export_range(0.4, 2.0, 0.05) var cast_seconds := 1.05

func play(spell: Spell, cells: Array) -> void:
	active = spell
	points.clear()
	for slot in cells:
		points.append(to_local(slot.to_global(Vector2(22, 17))))
	var tween := create_tween()
	tween.tween_method(set_progress, 0.0, 1.0, cast_seconds)
	await tween.finished
	active = null
	queue_redraw()

func set_progress(value: float) -> void:
	progress = value
	queue_redraw()

func _draw() -> void:
	if icon >= 0:
		draw_emblem(icon)
		return
	for slot in preview:
		var p := to_local(slot.global_position)
		draw_rect(Rect2(p, Vector2(44,35)), Color(preview_tint,0.2))
		draw_rect(Rect2(p, Vector2(44,35)), preview_tint, false, 2)
	if not active:
		return
	var tint: Color = Spell.TINTS[active.effect]
	for center in points:
		draw_set_transform(center)
		var burst := clampf((progress - 0.48) * 2.0, 0, 1)
		var alpha := sin(progress * PI)
		draw_circle(Vector2.ZERO, 16 + burst*7, Color(tint, alpha*0.21))
		draw_arc(Vector2.ZERO, 13 + burst*10, progress*4, progress*4+TAU, 24, Color(tint,alpha), 1.5)
		match active.effect:
			Effect.FIRE:
				var head := Vector2(-36,-57) * maxf(0, 1-progress*2)
				for i in range(9,-1,-1):
					var pos := head + Vector2(-2,-3)*i
					draw_circle(pos, (9-i*0.7)*(1-burst), Color("#ff4a28").lerp(Color("#ffda57"),1-i/9.0))
				draw_circle(head, 5*(1-burst), Color("#fff7c2"))
			Effect.RAIN:
				for i in 5:
					var phase := clampf(progress*1.7-i*0.13,0,1)
					var pos := Vector2(-16+i*8, (i%3)*5-4) + Vector2(14,-63)*(1-phase)
					arrow(pos, Color(tint,alpha))
			Effect.HEAL:
				for i in 5:
					var pos := Vector2(i*8-16, 16-fmod(progress*38+i*13,36))
					cross_at(pos, Color(tint,alpha), 3)
				cross_at(Vector2(0,-6*progress), Color("#eeffcb",alpha), 8)
			Effect.FROST:
				for i in 7:
					var x := i*6-18
					var height := (34-absf(x))*sin(progress*PI)
					draw_colored_polygon([Vector2(x-4,12),Vector2(x,12-height),Vector2(x+4,12)], Color(tint,0.72*alpha))
					draw_line(Vector2(x,12),Vector2(x,12-height),Color(Color.WHITE,alpha),1)
				snowflake(13*alpha,Color(Color.WHITE,alpha))
			Effect.THUNDER:
				bolt(Vector2(0,-24*(1-burst)), 2.2, Color(tint,alpha))
				bolt(Vector2(0,-24*(1-burst)), 1.2, Color(Color.WHITE,alpha))
			Effect.FIELD_AID:
				cross_at(Vector2(0,-10*progress), Color(tint,alpha), 8)
				draw_arc(Vector2.ZERO, 9+burst*14, 0, TAU, 24, Color(tint,alpha), 2)
			Effect.HOLY_SHIELD:
				draw_set_transform(center,0,Vector2.ONE*(1.0+burst))
				draw_ward(Color(tint,alpha))
				draw_set_transform(center)
			Effect.WIND:
				for i in 3:
					var y := -18 + 36*progress + i*4
					draw_arc(Vector2(i*3-7,y),8,0.3,2.8,10,Color(tint,alpha),2)
			Effect.SHATTER:
				ice_shards(1.0+burst, Color(tint,alpha))
		if burst > 0:
			for i in 12:
				var ray := Vector2.RIGHT.rotated(i*TAU/12)
				var length := burst * (23 + (i%3)*4)
				draw_line(ray*length,ray*(length+5),Color(tint,1-burst),2)

func draw_emblem(effect: int) -> void:
	var tint: Color = Spell.TINTS[effect]
	draw_circle(Vector2.ZERO,12,Color("#120f28"))
	draw_arc(Vector2.ZERO,11,0,TAU,8,tint,1)
	match effect:
		Effect.FIRE:
			draw_colored_polygon([Vector2(-7,1),Vector2(-5,-6),Vector2(-3,-2),Vector2(1,-10),Vector2(7,0),Vector2(5,6),Vector2(0,8),Vector2(-5,6)],Color("#ff592c"))
			draw_colored_polygon([Vector2(-4,4),Vector2(1,-4),Vector2(4,4),Vector2(0,7)],Color("#ffe177"))
		Effect.RAIN:
			for x in [-5,0,5]:
				arrow(Vector2(x-1,6 if x else 9),tint)
		Effect.HEAL:
			cross_at(Vector2.ZERO,tint,7)
			cross_at(Vector2.ZERO,Color("#efffce"),4)
		Effect.FROST:
			snowflake(9,tint)
		Effect.THUNDER:
			bolt(Vector2.ZERO, 1.0, tint)
		Effect.FIELD_AID:
			draw_arc(Vector2.ZERO,7,0,TAU,12,tint,1)
			cross_at(Vector2.ZERO,tint,4)
		Effect.HOLY_SHIELD:
			draw_ward(tint)
		Effect.WIND:
			for i in 3:
				draw_arc(Vector2(i*2-4,i*4-8),7,0.1,2.8,10,tint,1.5)
		Effect.SHATTER:
			ice_shards(1.0,tint)

func draw_ward(tint: Color) -> void:
	var edge := PackedVector2Array([Vector2(0,-8),Vector2(7,-5),Vector2(6,3),Vector2(0,9),Vector2(-6,3),Vector2(-7,-5),Vector2(0,-8)])
	draw_colored_polygon(edge,Color("#695239",tint.a))
	draw_polyline(edge,tint,1.5)
	cross_at(Vector2.ZERO,tint,4)


func bolt(point: Vector2, size: float, tint: Color) -> void:
	draw_polyline([point+Vector2(2,-9)*size, point+Vector2(-4,0)*size,
		point+Vector2(4,-1)*size, point+Vector2(-2,9)*size], tint, 2)

func ice_shards(size: float, tint: Color) -> void:
	for i in 3:
		var dir := Vector2.UP.rotated(i*TAU/3)
		draw_colored_polygon([dir*10*size, dir.rotated(0.7)*6*size,
			dir*2*size, dir.rotated(-0.7)*6*size], tint)

func arrow(p: Vector2, tint: Color) -> void:
	draw_line(p+Vector2(3,-12),p,tint,1.5)
	draw_line(p,p+Vector2(-2,-4),tint,1.5)
	draw_line(p,p+Vector2(4,-3),tint,1.5)

func cross_at(p: Vector2, tint: Color, size: float) -> void:
	draw_rect(Rect2(p-Vector2(size,size/3),Vector2(size*2,size*2/3)),tint)
	draw_rect(Rect2(p-Vector2(size/3,size),Vector2(size*2/3,size*2)),tint)

func snowflake(size: float, tint: Color) -> void:
	for i in 6:
		var dir := Vector2.UP.rotated(i*PI/3)
		draw_line(Vector2.ZERO,dir*size,tint,1.5)
		for angle in [-0.85,0.85]:
			draw_line(dir*size*0.55,dir*size*0.55 + dir.rotated(angle)*size*0.36,tint,1)
