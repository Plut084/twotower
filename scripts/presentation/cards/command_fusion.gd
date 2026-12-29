extends "res://scripts/presentation/pixel_art.gd"

const Body = preload("res://scripts/presentation/units/body.gd")
const IVORY := Color("#fff7ce")
const AFTERGLOW := 0.32

var card: Panel
var portrait: Node2D
var start: Vector2
var shoulder: Vector2
var target: Vector2
var tint: Color
var facing: float
var progress := 0.0
var burst := -1.0
var initial_scale := 1.0


# 从卡面拆出士兵或法术图标，整个过程不创建战场单位。
func setup(face: Panel, source: Vector2, unit, color: Color, local: bool) -> void:
	setup_at(face,to_local(source),to_local(unit.to_global(Vector2(0,-10))),unit.team,color,local)


# 图鉴只提供预览场景中的坐标，不依赖战局或真实单位。
func setup_at(face: Panel, source: Vector2, destination: Vector2, team: int, color: Color, local: bool) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card = face
	card.reparent(self, false)
	card.pivot_offset = card.size * 0.5
	portrait = card.get_child(0)
	portrait.reparent(self, false)
	if portrait is Body:
		portrait.side = team
	facing = 1.0 if team == 0 else -1.0
	tint = color
	start = source
	target = destination
	shoulder = target + Vector2(-facing * 54, -46)
	initial_scale = 1.0 if local else 0.58
	advance(0.0)


func _path(t: float) -> Vector2:
	var travel := smoothstep(0.08, 0.66, t)
	var dive := smoothstep(0.70, 1.0, t)
	var arc := minf(74.0, start.distance_to(shoulder) * 0.22)
	var p := start.lerp(shoulder, travel) - Vector2(0, sin(PI * travel) * arc)
	# 对方牌从上方飞入，避免上抛时越出画面。
	p.y = maxf(36.0, p.y)
	return p.lerp(target, dive) + Vector2(0, -sin(PI * dive) * 11)


func advance(t: float) -> void:
	progress = t
	var lift := smoothstep(0, 0.22, t)
	var merge := smoothstep(0.73, 1, t)
	card.position = start - card.pivot_offset - Vector2(0, lift * 14)
	card.scale = Vector2.ONE * initial_scale * (1 - 0.28 * lift)
	card.modulate.a = 1.0 - smoothstep(0.07, 0.25, t)
	var size := lerpf(2.0 * initial_scale, 2.6, smoothstep(0.05, 0.54, t)) * (1.0 - 0.84 * merge)
	var center := _path(t)
	if portrait is Body:
		# 士兵原点在脚下，法术图标原点就在中心。
		center.y += size * 12
		portrait.swing = (0.85 if portrait.kind == 1 else -0.38) * sin(PI * t)
	portrait.position = center.round()
	portrait.scale = Vector2(facing, 1) * size
	portrait.modulate = Color.WHITE.lerp(Color(tint * 1.8, 1.0), lift)
	portrait.modulate.a = 1 - smoothstep(0.81, 1, t)
	queue_redraw()


func absorb(unit) -> void:
	if not is_instance_valid(unit):
		queue_free()
		return
	portrait.hide()
	card.hide()
	unit.motion.absorb(tint)
	var echo := create_tween()
	echo.tween_method(_afterglow.bind(unit), 0.0, 1.0, AFTERGLOW)
	echo.tween_callback(queue_free)


func _afterglow(t: float, unit) -> void:
	burst = t
	if is_instance_valid(unit):
		# 突进的余光随受令士兵移动。
		target = to_local(unit.to_global(Vector2(0, -10)))
	queue_redraw()


func _draw() -> void:
	if burst >= 0.0:
		var fade := 1.0 - burst
		draw_circle(target, 30 * fade, Color(tint, 0.38 * fade))
		for i in 10:
			var dir := Vector2.RIGHT.rotated(i * TAU / 10)
			var p := target + dir * (8 + (1 - fade * fade) * (30 + 7 * (i % 2)))
			draw_line(p, p + dir * (10 * fade), Color(tint if i % 2 else IVORY, fade), 3)
		if burst < 0.4:
			var radius := maxi(1, roundi(29 * (1 - burst / 0.4)))
			draw_set_transform(target)
			diamond(0, 0, radius, 5, IVORY)
			diamond(0, 0, 5, radius, IVORY)
		return
	var t := progress
	var light := smoothstep(0.04, 0.25, t)
	var center := _path(t)
	var pull := smoothstep(0.38, 1.0, t)
	draw_circle(center, 36, Color(tint, 0.16 * light))
	# 拖放时飞行距离很短，最后一段用两股光流把虚影连接到胸口。
	if t > 0.5:
		var link := smoothstep(0.5, 0.74, t)
		var normal := center.direction_to(target).orthogonal()
		for side: int in [-1, 1]:
			var path := PackedVector2Array()
			for j in 13:
				var u := j / 12.0
				var curl := sin(PI * u) * sin(u * PI + 12 * t)
				var p := center.lerp(target,u) + normal * (side * 15 * curl * (1 - pull))
				path.append(p.round())
			draw_polyline(path,Color(tint,0.32 * link),7)
			draw_polyline(path,Color(IVORY,0.95 * link),2)
			var spark := path[roundi(12 * smoothstep(0.56,0.94,t))]
			diamond(int(spark.x),int(spark.y),4,6,Color(tint,link))
		var r := roundi(3 + 14 * pull)
		diamond(roundi(target.x),roundi(target.y),r,3,Color(IVORY,link))
		diamond(roundi(target.x),roundi(target.y),3,r,Color(IVORY,link))
	# 两束碎光沿士兵走过的弧线收拢。
	for side: int in [-1, 1]:
		var prev := center
		for i in range(1, 12):
			var age := i / 12.0
			var u := maxf(0.0, t - age * 0.26)
			var wave := sin(age * PI) * (13 + 8 * sin(u * TAU * 2))
			var p := _path(u) + Vector2(side * wave, 0)
			var alpha := (1 - age) * light
			draw_line(prev, p, Color(tint, alpha * 0.8), 5 - 3 * age)
			if i % 3 == 1:
				diamond(roundi(p.x), roundi(p.y), 2, 4, Color(IVORY, alpha))
			prev = p
	for i in 10:
		var ray := Vector2.RIGHT.rotated(i * TAU / 10 + pull * 2.2)
		var p := target + ray * (1 - pull) * (46 + 9 * (i % 2))
		var color := Color(tint if i % 2 else IVORY, light)
		draw_line(p, p + ray.rotated(-0.8) * 9 * (1 - pull), color, 2)
		diamond(roundi(p.x), roundi(p.y), 2, 3, color)
