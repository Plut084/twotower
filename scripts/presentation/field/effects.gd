extends "res://scripts/presentation/pixel_art.gd"

const Motion = preload("res://scripts/presentation/units/soldier_motion.gd")
const Tactics = preload("res://scripts/cards/tactics.gd")
const EffectText = preload("res://scripts/presentation/effect_text.gd")

var source: Vector2
var target: Vector2
var source_offset := Vector2.ZERO
var target_offset := Vector2.ZERO
var progress := -1.0
var elapsed := 0.0
var weapon := 0
var counter_weapon := 0
var countering := false
var tint := Color.WHITE
var enchantment := Tactics.NONE
var blocked := false
var counter_blocked := false
var sequence: Tween

func _process(delta: float) -> void:
	var frame := int(elapsed * 20)
	elapsed += delta
	if int(elapsed * 20) != frame:
		queue_redraw()

func _ready() -> void:
	z_index = 1


# 本地和联机观战使用相同的出手/卡肉/回收节拍。客端飘字由快照确认。
func play(attacker, defender, damage: int, counter: bool, counter_damage: int, boon: int, remote := false) -> void:
	if sequence and sequence.is_valid():
		sequence.kill()
	var siege: bool = not defender.has_method("incoming")
	weapon = attacker.motion.body.kind
	countering = counter
	counter_weapon = defender.motion.body.kind if counter else 0
	source = to_local(attacker.to_global(Vector2(0, -9)))
	target = to_local(defender.to_global(Vector2(0, 196) if siege else Vector2(0, -9)))
	enchantment = boon
	tint = Tactics.COLORS[boon] if boon in Tactics.ATTACK_BOONS or boon == Tactics.LIGHTNING else Color("#ffd271")
	var actual: int = damage if siege else defender.incoming(damage)
	var back: int = attacker.incoming(counter_damage) if counter else 0
	blocked = actual == 0
	counter_blocked = counter and back == 0
	var block_icon := "ward" if not siege and defender.boon == Tactics.BLESS else "shield"
	var heavy := weapon in [Motion.AXEMAN, Motion.CAVALRY] or siege
	var ranged := weapon in [Motion.ARCHER, Motion.PRIEST]
	var stop := 0.105 if heavy else 0.042 if ranged else 0.072
	var force := 6.0 if heavy else 2.0 if ranged else 4.0
	if blocked:
		stop *= 0.65
		force *= 0.5
	var axis := target - source
	source_offset = attacker.motion.strike(axis, stop, counter)
	target_offset = defender.motion.strike(-axis, stop, true) if counter else Vector2.ZERO
	sequence = create_tween()
	sequence.tween_method(animate, 0.0, Motion.CONTACT, Motion.CONTACT)
	sequence.tween_callback(func():
		if not is_instance_valid(defender) or not is_instance_valid(attacker):
			return
		if siege:
			defender.hit()
		else:
			defender.motion.hit(blocked, axis, stop)
		if counter:
			attacker.motion.hit(counter_blocked, -axis, stop)
		if not remote:
			popup(to_global(target), "抵挡" if blocked else "-%d" % actual, Color("#b3faff") if blocked else Color("#ffdf93"),block_icon if blocked else "damage")
			if counter:
				popup(to_global(source), "抵挡" if counter_blocked else "-%d" % back, Color("#ff997c"),"counter")
		get_parent().shake(axis, force)
	)
	sequence.tween_interval(stop)
	sequence.tween_method(animate, Motion.CONTACT, Motion.CONTACT + Motion.RECOVERY, Motion.RECOVERY)
	await sequence.finished
	countering = false
	animate(-1.0)

func popup_action(point: Vector2, action: int, value := "") -> void:
	popup(point,Tactics.TITLES[action] if value.is_empty() else value,Tactics.COLORS[action],Tactics.ACTION_ICONS[action])

func popup(point: Vector2, value: String, tint: Color, icon_key := "") -> void:
	var caption := value if icon_key.is_empty() else "[%s]%s" % [icon_key,value]
	var number: EffectText = EffectText.place(self,Rect2(),ThemeDB.fallback_font,caption,24,tint)
	number.z_index = 2
	number.size = Vector2(ceilf(number.line_width(number.lines[0],number.points)),number.points+8)
	number.pivot_offset = number.size * 0.5
	number.position = to_local(point) + Vector2(0,-17) - number.pivot_offset
	# Leave a gap even between two simultaneous counter/damage labels.
	var size := clampf(42.0 / maxf(1.0,number.size.x),0.34,0.6)
	number.scale = Vector2.ONE * size
	var rise := number.create_tween().set_parallel()
	rise.tween_property(number,"scale",Vector2.ONE * size * 0.8,0.18).set_trans(Tween.TRANS_BACK)
	rise.tween_property(number, "position:y", number.position.y - 14, 0.48)
	rise.tween_property(number, "modulate:a", 0.0, 0.28).set_delay(0.2)
	rise.chain().tween_callback(number.queue_free)

func animate(value: float) -> void:
	progress = value
	queue_redraw()

func _draw() -> void:
	draw_foreground()
	for i in 48:
		var x := fmod(i * 97.0 + elapsed * 5, 640.0)
		var y := 282 - fmod(i * 19.0 + elapsed * 4, 227.0)
		if x > 145 and x < 495 and y > 91 and y < 270:
			continue
		var glow := 0.4 + 0.35 * sin(elapsed * 2 + i)
		draw_circle(Vector2(x,y), 3, Color(1,0.7,0.3,glow * 0.14))
		draw_rect(Rect2(roundf(x),roundf(y),2,1), Color(1,0.9,0.53,glow))
	if progress < 0:
		return
	if enchantment in [Tactics.FIRE, Tactics.ICE, Tactics.LIGHTNING]:
		element_trail(target + target_offset)
	attack_path(source, target + target_offset, tint, weapon, blocked)
	if countering:
		attack_path(target, source + source_offset, Color("#ff795c"), counter_weapon, counter_blocked)

func draw_foreground() -> void:
	# Pine boughs and wind-blown needles stay outside the grid and castle labels.
	for side in 2:
		draw_set_transform(Vector2(side*640,0),0,Vector2(1-side*2,1))
		for i in 3:
			var x := i*6
			var top := 223+i*12+roundi(sin(elapsed*1.6+i+side)*1.4)
			block(x,top,2,284-top,Color("#0c152f"))
			for j in 6:
				var y := top+j*5
				var w := 2+j
				for n in range(-w,w+1):
					var branch := y+absi(n)/2+(n+j)%2
					block(x+n,branch,1,3+(n+7)%3,Color("#0c152f"))
					if n>0 and (j+n)%3:
						block(x+n,branch,1,1,Color("#154460"))
				block(x+w,y+w/2+3,2,1,Color("#145068"))
		for i in 7:
			var x := int(elapsed*13+i*29)%156
			var y := 76+int(elapsed*8+i*53+sin(elapsed*2+i)*4)%145
			block(x,y,2,1,Color("#ffbe68aa"))
			block(x+2,y+roundi(sin(elapsed*5+i)),1,1,Color("#ffdf9a9c"))
	draw_set_transform(Vector2.ZERO)

func element_trail(end: Vector2) -> void:
	var axis := end - source
	var out := clampf((progress - Motion.CONTACT) / Motion.RECOVERY, 0, 1)
	var travel := smoothstep(Motion.RELEASE, Motion.CONTACT, progress)
	var start := source + axis.normalized() * 10
	var tip := start.lerp(end, travel)
	var color := Color(tint, (1.0 - out) * smoothstep(0, 0.12, progress))
	if enchantment == Tactics.LIGHTNING:
		var path := PackedVector2Array([start])
		for i in range(1, 9):
			var bend := axis.normalized().orthogonal() * sin(i * 16 + int(progress * 22)) * 6
			path.append(start.lerp(tip, i / 9.0) + bend)
		path.append(tip)
		draw_polyline(path, color, 3)
		draw_polyline(path, Color(Color.WHITE, color.a), 1)
	else:
		for i in 9:
			var u := fmod(progress * 3.5 + i * 0.38, 1.0)
			var p := tip.lerp(start, u * 0.78) + Vector2(sin(i * 7) * 4, cos(i * 11) * 8 - 8 * u)
			var size := 2 + i % 3
			diamond(roundi(p.x), roundi(p.y), 2, size, color)
			var core := Color("#ffef82") if enchantment == Tactics.FIRE else Color.WHITE
			diamond(roundi(p.x), roundi(p.y) + 1, 1, size - 1, Color(core, color.a))


func attack_path(start: Vector2, end: Vector2, color: Color, kind: int, deflected: bool) -> void:
	var axis := end - start
	var direction := axis.normalized()
	var heavy := kind in [Motion.AXEMAN, Motion.CAVALRY]
	if progress < Motion.CONTACT:
		var t := clampf((progress - Motion.RELEASE) / (Motion.CONTACT - Motion.RELEASE), 0, 1)
		if t <= 0:
			return
		if kind in [Motion.ARCHER, Motion.PRIEST]:
			var hand := Vector2(16 * signf(axis.x), -8 if kind == Motion.PRIEST else 0)
			projectile(start + hand, end, t, color, kind == Motion.ARCHER)
			return
		# 贴身推进用与刀锋同向的速度线，远距离援射和攻城才延伸至目标。
		var tip := start + direction * 16 + (axis - direction * 16) * t * t
		draw_set_transform(tip.round(), axis.angle())
		for j in 3:
			var y := (j - 1) * 6
			var length := mini(13 + j * 5, int(axis.length() * t))
			block(-length - j * 3, y, length, 1, Color(color, t * 0.84))
		if axis.length() > 52:
			diamond(-4, 0, 11, 3, color)
			diamond(0, 0, 8, 1, Color.WHITE)
		draw_set_transform(Vector2.ZERO)
		return
	var t := clampf((progress - Motion.CONTACT) / Motion.RECOVERY, 0, 1)
	if t >= 1:
		return
	var fade := 1.0 - t
	var flash := Color("#fffdeb", fade)
	if deflected:
		color = Color("#9ffbff")
	draw_set_transform((end - direction * 4).round(), axis.angle())
	draw_circle(Vector2.ZERO, (18 if heavy else 13) + 5 * t, Color(color, 0.27 * fade))
	if deflected:
		draw_arc(Vector2(5,0), 13 + 4 * t, 2.1, 4.18, 9, Color(color, fade), 3)
	elif kind in [0, Motion.AXEMAN]:
		var radius := 16 + t * 5
		draw_arc(Vector2(-12,0), radius, -1.48 + 1.7*t, 1.06 + 0.56*t, 16, Color(color, fade), 5 if heavy else 3)
		draw_arc(Vector2(-12,0), radius + 2, -1.48 + 1.7*t, 1.12 + 0.56*t, 16, flash, 1)
	else:
		diamond(0, 0, maxi(1, roundi(18 * fade)), 2, flash)
	var rays := 12 if heavy else 8
	for i in rays:
		var v := Vector2.RIGHT.rotated(i * 2.4 + 0.2)
		var point := v * (4 + (1.0 - fade * fade) * (9 + i % 5 * 3)) + Vector2.RIGHT * 4 * t
		draw_line(point, point + v * (6 * fade + 1), Color(color, fade), 1 + i % 2)
	if t < 0.44:
		var size := maxi(1, roundi((15 if heavy else 10) * (1 - t / 0.44)))
		diamond(0, 0, 3, size, flash)
		diamond(0, 0, size, 3, flash)
	draw_set_transform(Vector2.ZERO)


func projectile(start: Vector2, end: Vector2, t: float, color: Color, arrow: bool) -> void:
	var axis := end - start
	var height := minf(22, axis.length() * 0.15) if arrow else 5.0
	var tip := start + axis * t + Vector2.UP * height * sin(PI * t)
	var tangent := axis + Vector2.UP * height * PI * cos(PI * t)
	for j in 6:
		var f := maxf(0, t - 0.055 * (j + 1))
		var p := start + axis * f + Vector2.UP * height * sin(PI * f)
		draw_circle(p.round(), (6 - j) * (0.4 if arrow else 0.85), Color(color, 0.48 - j * 0.065))
	draw_set_transform(tip.round(), tangent.angle())
	if arrow:
		block(-17, -1, 18, 3, INK)
		block(-16, 0, 14, 1, GOLD)
		for j in 3:
			block(-16-j, -j, 4, 1, color)
			block(-16-j, j, 4, 1, color)
		shape([Vector2(-5,-3), Vector2(2,0), Vector2(-5,3)], Color.WHITE)
	else:
		draw_circle(Vector2.ZERO, 9, Color(color, 0.24))
		diamond(0, 0, 8, 5, color)
		diamond(0, 0, 6, 2, Color.WHITE)
		diamond(0, 0, 2, 6, Color.WHITE)
	draw_set_transform(Vector2.ZERO)
