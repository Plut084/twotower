extends "res://scripts/presentation/pixel_art.gd"

@export_range(0.5, 2.0, 0.05) var handover_seconds := 1.5
@export_range(0.2, 1.0, 0.05) var windup_seconds := 0.4
var team := 0
var animation: Tween
var phase_change := false
var sweep := 0.0:
	set(value):
		sweep = value
		queue_redraw()

func handover(actor: int, seconds: float, refill := false) -> Tween:
	return _animate(actor, "空手补 1 张" if refill else "", seconds, true)


func present(actor: int, title: String, seconds: float) -> Tween:
	return _animate(actor, title, seconds, false)


func _animate(actor: int, title: String, seconds: float, change_phase: bool) -> Tween:
	if animation:
		animation.kill()
	team = actor
	phase_change = change_phase
	sweep = 0.0
	$Title.visible = not phase_change or not title.is_empty()
	$Title.position.y = -228 if phase_change else -22
	$Title.text = title
	$Title.modulate = TEAM_COLOR[team].lightened(0.55)
	var direction := -1 if team == 0 else 1
	var center := 662.0 if phase_change else 640.0
	position = Vector2(center + direction * (112 if phase_change else 48), 341 if phase_change else 135)
	modulate.a = 0
	show()
	queue_redraw()
	animation = create_tween().set_trans(Tween.TRANS_SINE)
	animation.tween_property(self, "position:x", center, 0.2).set_ease(Tween.EASE_OUT)
	animation.parallel().tween_property(self, "modulate:a", 1.0, 0.14)
	scale = Vector2.ONE
	if phase_change:
		animation.tween_interval(seconds - 0.38)
	else:
		animation.parallel().tween_property(self,"sweep",1.0,seconds - 0.18)
		scale = Vector2(0.93,0.45)
		animation.parallel().tween_property(self,"scale",Vector2.ONE,0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	animation.tween_property(self, "modulate:a", 0.0, 0.18)
	animation.parallel().tween_property(self, "position:x", center - direction * (80 if phase_change else 18), 0.18)
	animation.tween_callback(hide)
	return animation

func _draw() -> void:
	var tint: Color = TEAM_COLOR[team]
	if phase_change:
		draw_handover()
		return
	block(-280,-23,560,46,INK)
	block(-274,-21,548,42,TEAM_DEEP[team].darkened(0.48))
	for y in [-22,20]:
		block(-272,y,544,2,tint)
		var head := int(lerpf(-270,270,sweep)) * (1 if team == 0 else -1)
		for i in 8:
			var x := head - i * 6 * (1 if team == 0 else -1)
			if abs(x) < 269:
				block(x-3,y-1,6,4,Color(1,0.96,0.75,(1.0-i/8.0)*sin(PI*sweep)))
	for sign_x in [-1,1]:
		diamond(276*sign_x,0,18,18,INK)
		diamond(276*sign_x,0,12,12,tint)
		diamond(276*sign_x,0,8,8,TEAM_DEEP[team])
		diamond(276*sign_x,0,4,4,Color("#fff1bb"))


func draw_handover() -> void:
	block(-260,-37,520,74,Color("#15162b"))
	for edge in [-1,1]:
		block(-256,edge*33-1,512,2,GOLD)
		diamond(edge*238,0,7,7,Color("#dfb875"))
	var font: Font = $Title.get_theme_font("font")
	var text := "轮到蓝方行动" if team == 0 else "轮到红方行动"
	var tint := Color("#78dcff") if team == 0 else Color("#ff9f89")
	var baseline := roundf((font.get_ascent(38) - font.get_descent(38)) / 2)
	for i in text.length():
		var color := tint if i in [2,3] else Color("#f4e3c4")
		draw_string(font,Vector2(i*48-144,baseline),text[i],HORIZONTAL_ALIGNMENT_CENTER,48,38,color)
	if $Title.visible:
		block(-100,-225,200,38,INK)
