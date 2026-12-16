extends "res://scripts/presentation/pixel_art.gd"

@export_range(0.5, 2.0, 0.05) var handover_seconds := 1.05
@export_range(0.2, 1.0, 0.05) var windup_seconds := 0.4
var team := 0
var animation: Tween
var phase_change := false
var sweep := 0.0:
	set(value):
		sweep = value
		queue_redraw()

func present(actor: int, title: String, seconds: float, change_phase := false) -> Tween:
	if animation:
		animation.kill()
	team = actor
	phase_change = change_phase
	sweep = 0.0
	$Title.text = title
	$Title.modulate = TEAM_COLOR[team].lightened(0.55)
	var direction := -1 if team == 0 else 1
	position.x = 640 + direction * 48
	modulate.a = 0
	show()
	queue_redraw()
	animation = create_tween().set_trans(Tween.TRANS_SINE)
	animation.tween_property(self, "position:x", 640.0, 0.2).set_ease(Tween.EASE_OUT)
	animation.parallel().tween_property(self, "modulate:a", 1.0, 0.14)
	animation.parallel().tween_property(self,"sweep",1.0,seconds - 0.18)
	scale = Vector2(0.93,0.45)
	animation.parallel().tween_property(self,"scale",Vector2.ONE,0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	animation.tween_property(self, "modulate:a", 0.0, 0.18)
	animation.parallel().tween_property(self, "position:x", 640.0 - direction * 18, 0.18)
	animation.tween_callback(hide)
	return animation

func _draw() -> void:
	var tint: Color = TEAM_COLOR[team]
	if phase_change:
		draw_wings(tint)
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


func draw_wings(tint: Color) -> void:
	var extent := int(320 * smoothstep(0.0,0.26,sweep) * (1.0-smoothstep(0.76,1.0,sweep)))
	for direction in [-1,1]:
		var start := 280 if direction > 0 else -280-extent
		block(start,-2,extent,4,INK)
		block(start,-1,extent,2,tint)
		for i in 3:
			var offset := extent - 20*i
			if offset <= 0:
				continue
			var x: int = direction * (280+offset)
			diamond(x,0,10,10,INK)
			diamond(x,0,7,7,tint if i else GOLD)
			diamond(x,0,3,3,Color("#fff2ca"))
