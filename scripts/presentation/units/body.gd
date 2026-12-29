@tool
extends "res://scripts/presentation/pixel_art.gd"

const Art = preload("res://scripts/presentation/units/soldier_art.gd")
const LIGHT := Color("#fff3c9")
const OUTLINE := Color("#100f28")

var kind := 0:
	set(value):
		kind = value
		queue_redraw()
var delivery := 0.0:
	set(value):
		delivery = value
		queue_redraw()
var aim := 0.0
var side := 0:
	set(value):
		side = value
		queue_redraw()
var _returning := false
var swing := 0.0:
	set(value):
		_returning = value < swing
		swing = value
		queue_redraw()
var breath := 0.0:
	set(value):
		breath = value
		# 挥击由 swing 驱动重绘，命中停顿时保持当前姿势。
		if is_zero_approx(swing):
			queue_redraw()
var stride := 0.0:
	set(value):
		stride = value
		queue_redraw()


func _init() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST


# 贴图只在首次使用时生成，行走、呼吸和挥击共用同一组部件。
func stamp(rows: Array, x: int, y: int, tint := Color.WHITE) -> void:
	draw_texture(Art.texture(rows, side), Vector2(x, y), tint)


func _boots(phase: float, beat: float) -> void:
	for leg: int in [-1, 1]:
		var lift := maxf(0, -leg * beat)
		var foot := Vector2(leg * 4 * cos(phase) - 1.5 * lift, -2.5 * lift)
		draw_set_transform(foot)
		var tone := Color.WHITE if leg == 1 else Color("#9290b3")
		stamp(Art.BOOT, -4, -6, tone)


func _cape(origin: Vector2, beat: float) -> void:
	var trail := 0.28 * absf(swing) + 0.22 * beat + 0.09 * breath
	draw_set_transform(origin + Vector2(-2, -10), trail + absf(beat) * 0.22)
	stamp(Art.CAPE, -11, -1)


func _arm(shoulder: Vector2, hand: Vector2) -> void:
	draw_set_transform(Vector2.ZERO)
	draw_line(shoulder, hand, OUTLINE, 3.5)
	draw_line(shoulder, hand, TEAM_DEEP[side], 2)
	draw_line(shoulder - Vector2(0, 0.5), hand - Vector2(0, 0.5), TEAM_COLOR[side], 1)


func _lance(hand: Vector2, angle: float, shoulder: Vector2) -> void:
	var turn := aim * maxf(0, swing)
	hand = shoulder + (hand - shoulder).rotated(turn)
	_arm(shoulder, hand)
	angle += turn
	draw_set_transform(hand + Vector2(0, -10).rotated(angle), angle * 0.6 + 0.17 * swing)
	stamp(Art.PENNANT, -7, -1)
	draw_set_transform(hand, angle)
	if swing > 0.45 and not _returning:
		for edge in [-1, 1]:
			block(4 * edge, -13, 1, 13, Color(LIGHT, 0.75 * swing))
		diamond(0, -15, 3, 5, Color(LIGHT, swing))
	stamp(Art.LANCE, -4, -17)
	stamp(Art.FIST, -3, -2)


func _cavalry(phase: float, beat: float) -> void:
	# 对角的两蹄同时离地，骑手比马背略晚落下。
	var lift := beat * beat
	for leg: int in [-1, 1]:
		for pair: int in [-1, 1]:
			var step := leg * pair
			var y := -2.0 * maxf(0, -step * beat)
			var x := (5 if pair > 0 else -7) + step * 2.5 * cos(phase)
			if pair > 0:
				y += minf(swing, 0) * 4
			draw_set_transform(Vector2(x + y, y))
			stamp(Art.HOOF, -3, -7, Color.WHITE if leg > 0 else Color("#9991af"))
	draw_set_transform(Vector2(-9, -11 - lift), beat * 0.37 + swing * 0.18)
	stamp(Art.TAIL, -8, -2)
	draw_set_transform(Vector2(0, -lift))
	stamp(Art.STEED, -12, -16)
	var seat := Vector2(-3 + swing, -11 - 1.3 * lift - 0.5 * beat - 0.4 * breath)
	var hand := seat + Vector2(7.5 + 5 * maxf(0, swing), 0)
	_lance(hand, 0.85 + swing * 0.72 + beat * 0.06, seat + Vector2(1, -2))
	draw_set_transform(seat)
	stamp(Art.RIDER, -5, -7)
	draw_set_transform(seat + Vector2(swing, 0))
	stamp(Art.CASQUE, -6, -13)
	draw_set_transform(seat + Vector2(swing, -12), 0.16 * beat + 0.12 * swing)
	stamp(Art.SCARF, -9, -2)


func _bow(origin: Vector2) -> void:
	var pull := maxf(0, swing)
	var height := -9 - pull * 0.5
	var nock := origin + Vector2(5 - 7 * pull - 20 * minf(0, swing), height)
	var handle := origin + Vector2(11.5 + pull, height)
	_arm(origin + Vector2(5, -7), handle)
	for half: int in [-1, 1]:
		var bend := Vector2(1 - pull * 0.26, -half * (1 - pull * 0.15))
		var tip := handle + Vector2(-4, -8) * bend
		draw_set_transform(Vector2.ZERO)
		draw_line(nock, tip, LIGHT, 0.7)
		draw_set_transform(handle, 0, bend)
		stamp(Art.BOW_LIMB, -5, -9)
	draw_set_transform(handle)
	stamp(Art.MITT, -2, -1)
	draw_set_transform(nock)
	# 松弦后由战斗特效接管飞箭，收招途中不重复搭箭。
	if swing == 0 or (swing > 0 and not _returning):
		stamp(Art.ARROW, -1, -3)
	stamp(Art.MITT, -3, -1)


func _staff(origin: Vector2, beat: float) -> void:
	var hand := origin + Vector2(10 + 1.5 * absf(swing), -7.5 + minf(swing, 0) * 5)
	_arm(origin + Vector2(2, -7), hand)
	var angle := swing * (0.62 if swing > 0 else 0.38) + beat * 0.07
	draw_set_transform(hand, angle)
	var power := clampf(maxf(swing, -2 * swing), 0, 1)
	if power > 0.05:
		draw_circle(Vector2(0, -10), 9 * power, Color("#ffe595", power * 0.3))
		for i in 4:
			var p := Vector2.RIGHT.rotated(i * PI / 2 + swing) * (6 + 4 * swing)
			diamond(roundi(p.x), roundi(p.y) - 10, 1, 2, Color(LIGHT, power))
	stamp(Art.SCEPTER, -5, -15)
	if power > 0.05:
		diamond(0, -10, 3, 3, Color(LIGHT, power * 0.85))
	stamp(Art.MITT, -3, -2)


func _blade(origin: Vector2, beat: float, axe: bool) -> void:
	var hand := Vector2(10 if axe else 9.5, -6.5)
	hand.x += 3 * absf(swing) + beat
	hand.y += minf(swing, 0) * (10 if axe else 6) + breath * 0.3
	var turn := aim * maxf(0, swing)
	var shoulder := origin + Vector2(2, -7)
	hand = shoulder + (origin + hand - shoulder).rotated(turn)
	_arm(shoulder, hand)
	var angle := 0.25 + swing * (1.49 if axe else 1.37) + beat * 0.09 + turn
	draw_set_transform(hand, angle)
	if swing > 0.1 and not _returning:
		var tint := Color("#ffbc61") if axe else Color("#b6eeff")
		for i in 3:
			var end := -PI / 2 - i * 0.44
			draw_arc(Vector2.ZERO, 15, end - 0.45, end, 5, Color(tint, swing * (0.88 - i * 0.28)), 4 - i)
		draw_arc(Vector2.ZERO, 17, -PI / 2 - 0.76, -PI / 2, 8, Color(LIGHT, swing))
	if axe:
		block(-2, -10, 4, 16, OUTLINE)
		block(-1, -10, 2, 15, Color("#d56d38"))
		block(-1, 3, 2, 2, Color("#ffca60"))
		stamp(Art.AXE, -5, -16)
		stamp(Art.MITT, -3, -2)
	else:
		stamp(Art.SWORD, -5, -17)
		stamp(Art.FIST, -3, -2)


func _porter(beat: float) -> void:
	var raise := smoothstep(0.0,0.36,delivery) * (1.0-smoothstep(0.64,1.0,delivery))
	var back := Vector2(1.0,-beat*beat-0.7*breath+0.6*raise)
	draw_set_transform(back+Vector2(-9,-7),-0.08+beat*0.07)
	stamp(Art.PACK,-7,-10)
	draw_set_transform(back+Vector2(-10,-19-absf(beat)),beat*0.09)
	stamp(Art.BEDROLL,-7,-3)
	draw_set_transform(back)
	stamp(Art.JERKIN,-5,-13)
	draw_set_transform(back+Vector2(2,-0.3*breath+0.3*beat))
	stamp(Art.PORTER_CAP,-9,-24)
	# 一手扣住背带，另一手举灯。灯座绕提环摆动。
	_arm(back+Vector2(-5,-11),back+Vector2(-1,-7))
	draw_set_transform(back)
	stamp(Art.MITT,-4,-9)
	var hand := back+Vector2(10+beat+2*raise,-10-8*raise+0.4*breath)
	_arm(back+Vector2(4,-7),hand)
	draw_set_transform(hand,0.22*beat+0.09*breath-0.14*raise)
	draw_circle(Vector2(0,5),5.0+3*raise,Color("#ffb538",0.13+0.15*raise))
	stamp(Art.LANTERN,-3,0)
	stamp(Art.MITT,-2,-2)
	if delivery > 0.0 and delivery < 1.0:
		draw_set_transform(hand)
		var pulse := sin(PI*delivery)
		diamond(0,6,2,3,Color(LIGHT,pulse))
		for i in 3:
			var t := clampf((delivery-0.12*i)*1.35,0,1)
			var x := roundi((i-1)*4.0*sin(PI*t))
			var y := roundi(2-15*t)
			diamond(x,y,1,2,Color("#ffe282",sin(PI*t)))
			block(x,y,1,1,Color(LIGHT,sin(PI*t)))


func _draw() -> void:
	var phase := stride * TAU
	var beat := sin(phase)
	if kind == 13:
		_cavalry(phase, beat)
		return
	_boots(phase, beat)
	if kind == 15:
		_porter(beat)
		return
	var lean := -swing if kind == 1 else swing * 1.7
	var origin := Vector2(lean, -beat * beat - 0.6 * breath)
	var head := origin + Vector2(lean * 0.65, 0.2 * beat - 0.2 * breath)
	if kind != 1:
		_cape(origin, beat)
	# 持械手在身体远侧，先画手臂和武器，避免在蓄力、斜向出手时挡住脸和胸甲。
	match kind:
		1:
			draw_set_transform(origin)
			stamp(Art.QUIVER, -14, -16)
			stamp(Art.JERKIN, -6, -13)
			draw_set_transform(head)
			stamp(Art.COWL, -10, -23)
			stamp(Art.FEATHER, -10, -24)
			draw_set_transform(origin + Vector2(-4, -11), beat * 0.27 + swing * 0.18)
			stamp(Art.SCARF, -10, -1)
			_bow(origin)
		2:
			var hand := origin + Vector2(9.5 + 5 * absf(swing), -7.5)
			var angle := 0.23 + swing * (1.34 if swing > 0 else 0.5) + beat * 0.08
			_lance(hand, angle, origin + Vector2(2, -7))
			draw_set_transform(origin)
			stamp(Art.TUNIC, -7, -13)
			draw_set_transform(head)
			stamp(Art.TUFT, -5, -25)
			stamp(Art.SPANGEN, -9, -22)
		12:
			_blade(origin, beat, true)
			draw_set_transform(origin)
			stamp(Art.FURS, -9, -14)
			draw_set_transform(head)
			stamp(Art.HORNED_HELM, -12, -23)
		14:
			_staff(origin, beat)
			draw_set_transform(origin)
			stamp(Art.ROBE, -8, -13)
			stamp(Art.SLEEVE, -9, -10)
			draw_set_transform(head)
			stamp(Art.HOOD, -10, -23)
		_:
			_blade(origin, beat, false)
			draw_set_transform(origin)
			stamp(Art.TUNIC, -7, -13)
			draw_set_transform(head)
			stamp(Art.HELM, -9, -23)
			draw_set_transform(head + Vector2(-1, -22), 0.14 * beat + 0.1 * swing + 0.05 * breath)
			stamp(Art.PLUME, -13, -3)
			draw_set_transform(origin + Vector2(-7 - lean, -8 + beat * 0.7 + swing), -swing * 0.2)
			stamp(Art.SHIELD, -7, -8)
			stamp(Art.WINGS if side == 0 else Art.FLAME, -4, -4)

