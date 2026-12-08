extends "res://pixel_art.gd"

var hp: int
const Stats = preload("res://stats.gd")
var stats: Stats
var team: int
var frozen := 0

func setup(kind: int, side: int, data: Resource) -> void:
	stats = data
	team = side
	hp = stats.max_hp
	var body = $Skeleton2D/Torso/Body
	body.kind = kind
	body.side = team
	body.scale.x = 1 if team == 0 else -1
	body.queue_redraw()
	refresh()
	var breath := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	scale = Vector2(0.65,0.65)
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var duration := randf_range(0.72, 1.04)
	breath.tween_property($Skeleton2D/Torso, "position:y", -1.0, duration)
	breath.tween_property($Skeleton2D/Torso, "position:y", 0.0, duration)

func refresh() -> void:
	$Skeleton2D.modulate = Color("#75dfff") if frozen > 0 else Color.WHITE
	$Vitals.text = "ATK %d   %d/%d" % [stats.attack, hp, stats.max_hp]
	queue_redraw()

func strike() -> void:
	var body = $Skeleton2D/Torso/Body
	var action := create_tween()
	action.tween_property(body, "swing", 1.0, 0.13)
	action.tween_property(body, "swing", 0.0, 0.16)
	var tween := create_tween()
	tween.tween_property($Skeleton2D, "position:x", 4 if team == 0 else -4, 0.09)
	tween.tween_property($Skeleton2D, "position:x", 0, 0.18)

func hit() -> void:
	var recoil := create_tween()
	recoil.tween_property(self, "modulate", Color(2.3,0.65,0.55), 0.04)
	recoil.parallel().tween_property($Skeleton2D, "rotation", -0.22 if team == 0 else 0.22, 0.05)
	recoil.tween_property(self, "modulate", Color.WHITE, 0.13)
	recoil.parallel().tween_property($Skeleton2D, "rotation", 0.0, 0.13)

func fall() -> void:
	$Vitals.hide()
	var death := create_tween()
	death.tween_property($Skeleton2D, "rotation", -1.45 if team == 0 else 1.45, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	death.tween_property(self, "modulate:a", 0.0, 0.24)

func _draw() -> void:
	if frozen > 0:
		for i in 6:
			var ray := Vector2.RIGHT.rotated(i * PI / 3)
			draw_line(Vector2(-14,-14), Vector2(-14,-14) + ray * 5, Color("#b9faff"), 1.5)
	block(-9, -1, 18, 3, INK)
	block(-4, -4, 3, 5, INK)
	block(2, -4, 3, 5, INK)
	block(-15, 3, 30, 3, INK)
	if stats:
		block(-14, 4, roundi(28.0 * hp / stats.max_hp), 1, Color("#9ee69d") if hp * 3 > stats.max_hp else Color("#ff8868"))
