extends "res://scripts/presentation/pixel_art.gd"

@export_range(0.5, 2.0, 0.05) var handover_seconds := 1.05
@export_range(0.2, 1.0, 0.05) var windup_seconds := 0.4
var team := 0
var animation: Tween

func present(actor: int, title: String, seconds: float) -> Tween:
	if animation:
		animation.kill()
	team = actor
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
	animation.tween_interval(seconds - 0.38)
	animation.tween_property(self, "modulate:a", 0.0, 0.18)
	animation.parallel().tween_property(self, "position:x", 640.0 - direction * 18, 0.18)
	animation.tween_callback(hide)
	return animation

func _draw() -> void:
	var tint: Color = TEAM_COLOR[team]
	block(-280,-23,560,46,INK)
	block(-274,-21,548,42,TEAM_DEEP[team].darkened(0.48))
	for y in [-22,20]:
		block(-272,y,544,2,tint)
	for sign_x in [-1,1]:
		diamond(276*sign_x,0,18,18,INK)
		diamond(276*sign_x,0,12,12,tint)
		diamond(276*sign_x,0,8,8,TEAM_DEEP[team])
		diamond(276*sign_x,0,4,4,Color("#fff1bb"))
