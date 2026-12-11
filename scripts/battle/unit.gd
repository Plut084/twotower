extends "res://scripts/presentation/pixel_art.gd"

var hp: int
const Stats = preload("res://scripts/cards/stats.gd")
var stats: Stats
var team: int
var frozen := 0
var healing_blocked := false

func can_heal() -> bool:
	return not healing_blocked and hp < stats.max_hp
const Tactics = preload("res://scripts/cards/tactics.gd")
var boon := Tactics.NONE
var boon_turns := 0

func set_boon(action: int) -> void:
	boon = action
	boon_turns = 0 if boon == Tactics.NONE else (1 if boon == Tactics.SUNDER else 2)
	queue_redraw()

func breaks_shield() -> bool:
	return stats == preload("res://resources/axeman.tres") or boon == Tactics.SUNDER

func shielded() -> bool:
	return boon in [Tactics.GUARD, Tactics.BLESS]

func incoming(amount: int) -> int:
	match boon:
		Tactics.GUARD: return maxi(0, amount - Tactics.GUARD_REDUCTION)
		Tactics.BLESS: return 0
	return amount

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
	$Vitals.text = "%d / %d" % [hp, stats.max_hp]
	$Vitals.add_theme_color_override("font_color", Color("#ffac8f") if hp * 3 <= stats.max_hp else Color("#f4f9ff"))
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
	if boon != Tactics.NONE:
		var color: Color = Tactics.COLORS[boon]
		diamond(15,-13,7,8,INK)
		diamond(15,-13,6,7,color)
		diamond(15,-13,5,6,INK)
		draw_string(ThemeDB.fallback_font,Vector2(10,-10),["守","援","","火","齐","盾","冰","破","禁","风"][boon],HORIZONTAL_ALIGNMENT_CENTER,10,9,color)
	if healing_blocked:
		block(-17,-8,7,2,Color("#dc82b6"))
		block(-15,-10,2,6,Color("#dc82b6"))
		draw_line(Vector2(-18,-4),Vector2(-10,-12),INK,2)
	if frozen > 0:
		for i in 6:
			var ray := Vector2.RIGHT.rotated(i * PI / 3)
			draw_line(Vector2(-14,-14), Vector2(-14,-14) + ray * 5, Color("#b9faff"), 1.5)
	block(-9, -1, 18, 3, INK)
	block(-4, -4, 3, 5, INK)
	block(2, -4, 3, 5, INK)
	block(-17, 2, 34, 4, INK)
	if stats:
		var width := maxi(1, roundi(32.0 * hp / stats.max_hp)) if hp > 0 else 0
		block(-16, 3, width, 2, TEAM_COLOR[team] if hp * 3 > stats.max_hp else Color("#ffb457"))
		block(-16, 3, width, 1, Color("#ffffff4d"))
