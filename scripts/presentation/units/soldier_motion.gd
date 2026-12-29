extends Skeleton2D

# 武器、弹道和命中共用这一条时间线。停顿只作用在参战者身上。
const RELEASE := 0.16
const CONTACT := 0.31
const RECOVERY := 0.18
const ARCHER := 1
const AXEMAN := 12
const CAVALRY := 13
const PRIEST := 14

@onready var body = $Torso/Body
var facing := 1.0
var breath: Tween
var action: Tween
var reaction: Tween
var reveal: Tween
var dust := -1.0
var guard := -1.0
var glint := -1.0
var light := Color.WHITE


func setup(kind: int, team: int) -> void:
	facing = 1.0 if team == 0 else -1.0
	body.kind = kind
	body.side = team
	body.scale.x = facing
	body.queue_redraw()
	var duration := randf_range(0.76, 1.08)
	breath = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	breath.tween_property(body, "breath", 1.0, duration)
	breath.tween_property(body, "breath", 0.0, duration)
	action = create_tween()
	action.tween_property(self, "scale", Vector2.ONE, 0.24).from(Vector2(0.65, 0.65)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_frozen(value: bool) -> void:
	modulate = Color("#75dfff") if value else Color.WHITE
	if value:
		breath.pause()
	elif not breath.is_running():
		breath.play()


func _begin() -> void:
	if action and action.is_valid():
		action.kill()
	action = create_tween()
	z_index = 1
	transform = Transform2D.IDENTITY


func _rest() -> void:
	transform = Transform2D.IDENTITY
	body.scale.x = facing
	body.aim = 0.0
	body.swing = 0.0
	body.stride = 0.0
	z_index = 0
	dust = -1.0
	queue_redraw()


func deliver() -> void:
	clear_for_popup()
	create_tween().tween_property(body,"delivery",1.0,0.84).from(0.0)


func land() -> void:
	_begin()
	action.tween_property(self, "position:y", 0.0, 0.23).from(-16.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	action.parallel().tween_property(self, "scale", Vector2.ONE, 0.23).from(Vector2(0.7, 0.7))
	action.parallel().tween_property(self, "modulate:a", 1.0, 0.15).from(0.0)
	action.tween_property(self, "scale", Vector2(1.15, 0.8), 0.055)
	action.parallel().tween_method(_dust, 0.0, 0.22, 0.055)
	action.tween_property(self, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	action.parallel().tween_method(_dust, 0.22, 1.0, 0.22)
	action.tween_callback(_rest)


func travel(destination: Vector2, seconds: float, forced: bool) -> void:
	_begin()
	var unit := get_parent() as Node2D
	var offset := destination - unit.position
	if not forced and offset.x != 0:
		body.scale.x = signf(offset.x)
	action.tween_property(unit, "position", destination, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	action.parallel().tween_method(_step.bind(offset.normalized(), forced), 0.0, 1.0, seconds)
	action.tween_callback(_rest)


func _step(t: float, direction: Vector2, forced: bool) -> void:
	var lift := sin(PI * t)
	if forced:
		# 被风卷起或遭击退时双脚离地，不播放主动行军步态。
		position.y = -9 * lift
		rotation = (direction.x * 0.32 - facing * 0.14) * lift
	else:
		body.stride = t
		rotation = direction.x * 0.12 * lift
	_dust(maxf(0.0, (t - 0.68) / 0.32) if forced else fmod(t * 2.0, 1.0))


func strike(offset: Vector2, stop: float, clash: bool) -> Vector2:
	_begin()
	var kind: int = body.kind
	var bow := kind == ARCHER
	var ranged := bow or kind == PRIEST
	var heavy := kind in [AXEMAN, CAVALRY]
	var direction := offset.normalized()
	var side := facing if is_zero_approx(offset.x) else signf(offset.x)
	body.scale.x = side
	var reach := 7.0 if clash else (18.0 if heavy else 15.0)
	var lunge := direction * (0.0 if bow else 2.0 if ranged else reach)
	var windup := RELEASE - 0.065 if kind == PRIEST else RELEASE
	var snap := 0.035 if bow else (RELEASE if ranged else CONTACT) - windup
	var aim := direction.y * side * (0.38 if ranged else 0.46)
	body.aim = atan2(direction.y, absf(direction.x)) - aim * side
	action.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	action.tween_property(self, "position", -direction * (5.0 if heavy else 2.5), windup)
	action.parallel().tween_property(self, "rotation", -side * (0.17 if heavy else 0.07) + aim * 0.5, windup)
	action.parallel().tween_property(self, "scale", Vector2(1.05, 0.91 if heavy else 0.97), windup)
	action.parallel().tween_property(body, "swing", 1.0 if bow else -0.5, windup)
	action.tween_property(body, "swing", -0.18 if bow else 1.0, snap).set_ease(Tween.EASE_IN)
	action.parallel().tween_property(self, "position", lunge, snap).set_ease(Tween.EASE_IN)
	action.parallel().tween_property(self, "rotation", aim + side * (0.0 if ranged else 0.12), snap).set_ease(Tween.EASE_IN)
	action.parallel().tween_property(self, "scale", Vector2.ONE, snap)
	if not ranged:
		action.parallel().tween_method(_dust, 0.0, 0.72, snap)
	action.tween_interval(maxf(0.0, CONTACT - windup - snap) + stop)
	action.tween_property(body, "swing", 0.0, RECOVERY).set_trans(Tween.TRANS_SINE)
	action.parallel().tween_property(self, "position", Vector2.ZERO, RECOVERY)
	action.parallel().tween_property(self, "rotation", 0.0, RECOVERY)
	if not ranged:
		action.parallel().tween_method(_dust, 0.72, 1.0, RECOVERY)
	action.tween_callback(_rest)
	return lunge


func clear_for_popup() -> void:
	if reveal and reveal.is_valid():
		reveal.kill()
	var vitals: Control = $"../Vitals"
	vitals.modulate.a = 0.0
	reveal = create_tween()
	reveal.tween_property(vitals, "modulate:a", 1.0, 0.12).set_delay(0.28)


# The torso recoils independently of a simultaneous counterattack.
func hit(blocked := false, impulse := Vector2.ZERO, stop := 0.0) -> void:
	clear_for_popup()
	if reaction and reaction.is_valid():
		reaction.kill()
	var push := impulse.normalized() if impulse != Vector2.ZERO else Vector2(-facing, -0.35)
	var kick := push * (1.8 if blocked else 4.5)
	$Torso.modulate = Color(1.3, 2.0, 2.4) if blocked else Color(2.5, 1.15, 0.85)
	reaction = create_tween()
	if stop > 0:
		reaction.tween_interval(stop)
	reaction.tween_property($Torso, "position", kick, 0.055)
	reaction.parallel().tween_property($Torso, "rotation", kick.x * 0.058, 0.055)
	reaction.parallel().tween_property($Torso, "modulate", Color.WHITE, 0.055)
	reaction.tween_property($Torso, "position", Vector2.ZERO, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	reaction.parallel().tween_property($Torso, "rotation", 0.0, 0.13)
	if blocked:
		create_tween().tween_method(_guard, 0.0, 1.0, 0.27)


func absorb(tint: Color) -> void:
	imbue(tint)
	var pulse := create_tween()
	pulse.tween_property($Torso, "scale", Vector2(1.19, 1.19), 0.09).from(Vector2(0.9, 0.9)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pulse.tween_property($Torso, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func imbue(tint: Color) -> void:
	clear_for_popup()
	light = tint
	var glow := create_tween().set_parallel()
	glow.tween_method(_glint, 0.0, 1.0, 0.48)
	glow.tween_property(body, "modulate", Color(tint * 1.65, 1), 0.13)
	glow.tween_property(body, "modulate", Color.WHITE, 0.32).set_delay(0.13)


func fall() -> void:
	_begin()
	breath.kill()
	action.tween_property(self, "position", Vector2(-5 * facing, -3), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	action.parallel().tween_property(self, "rotation", -0.38 * facing, 0.09)
	action.tween_property(self, "rotation", -1.43 * facing, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	action.parallel().tween_property(self, "position:y", 2.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	action.tween_property(self, "modulate:a", 0.0, 0.23)


func _dust(t: float) -> void:
	dust = t
	queue_redraw()


func _guard(t: float) -> void:
	guard = t
	queue_redraw()


func _glint(t: float) -> void:
	glint = t
	queue_redraw()


func _draw() -> void:
	if dust > 0 and dust < 1:
		for i in 8:
			var p := Vector2((1 - 2 * (i % 2)) * (5 + (7 + i) * dust), -sin(PI * dust) * (2 + i % 4))
			draw_rect(Rect2(p.round(), Vector2(3, 1 + i % 2)), Color("#ffdfab", (1 - dust) * 0.65))
	if guard >= 0 and guard < 1:
		var center := Vector2(0, -10)
		var r := 13.0 + 7.0 * guard
		draw_circle(center, r, Color("#54cfff", (1 - guard) * 0.4))
		draw_arc(center, r, 0, TAU, 8, Color("#ccffff", 1 - guard), 2)
	if glint > 0 and glint < 1:
		var alpha := sin(PI * glint)
		for i in 8:
			var a := i * PI / 4 + glint * 1.5
			var ray := Vector2.RIGHT.rotated(a)
			var center := Vector2(0, -10) + ray * (21 - 8 * glint)
			draw_line(center, center + ray * 5 * alpha, Color(light, alpha), 2)
		draw_arc(Vector2(0, -10), 20 - 6 * glint, 0, TAU, 8, Color(light, alpha), 1.5)
