extends "res://scripts/presentation/pixel_art.gd"

var hp: int
const Stats = preload("res://scripts/cards/stats.gd")
var stats: Stats
var team: int
var frozen := 0
var rooted := false
var healing_blocked := false
var sealed := false
var shield := 0
var frozen_during_attack := false

func has_debuff() -> bool:
	return rooted or frozen > 0 or healing_blocked or sealed

func cleanse() -> void:
	rooted = false
	frozen = 0
	frozen_during_attack = false
	healing_blocked = false
	sealed = false
	refresh()

func can_heal() -> bool:
	return not healing_blocked and hp < stats.max_hp
const Tactics = preload("res://scripts/cards/tactics.gd")
var boon := Tactics.NONE
var lightning_move := false
var lightning_attack := false

func set_boon(action: int) -> void:
	boon = action
	lightning_move = action == Tactics.LIGHTNING
	lightning_attack = action == Tactics.LIGHTNING
	queue_redraw()

func lightning_shield_ready() -> bool:
	return lightning_move and lightning_attack


func trigger_lightning(attack: bool, amount: int) -> void:
	if lightning_shield_ready():
		add_shield(amount)
	if attack:
		lightning_attack = false
	else:
		lightning_move = false
	if not lightning_attack and not lightning_move:
		set_boon(Tactics.NONE)


func breaks_shield() -> bool:
	return stats == preload("res://resources/axeman.tres") or boon == Tactics.SUNDER

func shielded() -> bool:
	return shield > 0 or boon == Tactics.BLESS

func shield_gain(amount: int) -> int:
	return mini(amount, Tactics.SHIELD_CAP - shield)

func add_shield(amount: int) -> void:
	shield += shield_gain(amount)
	refresh()

func strip_shields() -> void:
	shield = 0
	if boon == Tactics.BLESS:
		set_boon(Tactics.NONE)
	refresh()

func shield_after(amount: int) -> int:
	return shield if boon == Tactics.BLESS else maxi(0, shield - amount)

func incoming(amount: int) -> int:
	return 0 if boon == Tactics.BLESS else maxi(0, amount - shield)

func take_damage(amount: int) -> void:
	if amount <= 0:
		return
	hp = maxi(0, hp - incoming(amount))
	shield = shield_after(amount)
	if boon == Tactics.BLESS:
		set_boon(Tactics.NONE)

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
	if shield > 0:
		$Vitals.text = "%d +%d" % [hp,shield]
	$Vitals.add_theme_color_override("font_color", Color("#ffac8f") if hp * 3 <= stats.max_hp else Color("#f4f9ff"))
	queue_redraw()

func strike() -> void:
	var body = $Skeleton2D/Torso/Body
	var dir := 1 if team == 0 else -1
	var action := create_tween()
	if body.kind == 1:
		action.tween_property(body,"swing",1.0,0.115)
		action.tween_property(body,"swing",0.0,0.045)
	else:
		action.tween_property(body,"swing",-0.34,0.09)
		action.tween_property(body,"swing",1.0,0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		action.tween_property(body,"swing",0.0,0.19).set_trans(Tween.TRANS_SINE)
	var lunge := create_tween()
	lunge.tween_property($Skeleton2D,"position:x",-2*dir,0.09)
	lunge.tween_property($Skeleton2D,"position:x",(1 if body.kind==1 else 5)*dir,0.11)
	lunge.tween_property($Skeleton2D,"position:x",0,0.19)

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
		draw_string(ThemeDB.fallback_font,Vector2(10,-10),["守","援","","火","齐","盾","冰","破","禁","风","甲","雷","","","牵",""][boon],HORIZONTAL_ALIGNMENT_CENTER,10,9,color)
	if rooted:
		block(-10,-3,20,2,GOLD)
		for x in [-10,7]:
			block(x,-5,3,5,GOLD)
	if sealed:
		diamond(-14,-2,5,4,INK)
		draw_line(Vector2(-16,-4),Vector2(-12,0),Tactics.COLORS[Tactics.SEAL],1.5)
		draw_line(Vector2(-16,0),Vector2(-12,-4),Tactics.COLORS[Tactics.SEAL],1.5)
	if healing_blocked:
		block(-17,-8,7,2,Color("#dc82b6"))
		block(-15,-10,2,6,Color("#dc82b6"))
		draw_line(Vector2(-18,-4),Vector2(-10,-12),INK,2)
	if frozen > 0:
		for i in 6:
			var ray := Vector2.RIGHT.rotated(i * PI / 3)
			draw_line(Vector2(-14,-14), Vector2(-14,-14) + ray * 5, Color("#b9faff"), 1.5)
	if frozen > 0:
		for x in [-10,-6,7,11]:
			diamond(x,-4,3,6,Color("#438ddb"))
			diamond(x,-5,2,5,Color("#b1fbff"))
	block(-17, 2, 34, 4, INK)
	if shield > 0:
		block(-17,0,34,3,INK)
		block(-16,1,roundi(32.0*shield/Tactics.SHIELD_CAP),1,Color("#96efff"))
	if stats:
		var width := maxi(1, roundi(32.0 * hp / stats.max_hp)) if hp > 0 else 0
		block(-16, 3, width, 2, TEAM_COLOR[team] if hp * 3 > stats.max_hp else Color("#ffb457"))
		block(-16, 3, width, 1, Color("#ffffff4d"))
