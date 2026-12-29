extends Control

const Body = preload("res://scripts/presentation/units/body.gd")
const Motion = preload("res://scripts/presentation/units/soldier_motion.gd")
const EffectText = preload("res://scripts/presentation/effect_text.gd")
const Tactics = preload("res://scripts/cards/tactics.gd")
const CommandFusion = preload("res://scripts/presentation/cards/command_fusion.gd")
const SKY = preload("res://assets/textures/valley.png")
const FLOOR := 136
const LOOP := 3.2
const DROP := 1.12
const ABSORB := DROP + 0.74
const EXAMPLE_SHIELD := 8

# 只绘制战斗中的弹道和命中特效，不创建战场单位，也不结算伤害。
class Strike extends "res://scripts/presentation/field/effects.gd":
	func _draw() -> void:
		if progress < 0:
			return
		if enchantment in [Tactics.FIRE,Tactics.ICE,Tactics.LIGHTNING]:
			element_trail(target)
		attack_path(source,target,tint,weapon,false)


var action: int
var tint: Color
var actor := Body.new()
var target: Body
var extra: Body
var strike: Strike
var caption: EffectText
var before: EffectText
var elapsed := 0.0
var impact := 0.72
var fusion := CommandFusion.new()
var effect_time := 0.0
var pointer := Node2D.new()


func setup(index: int, id: int, tactics: Tactics, font: Font, face: Panel) -> void:
	size = Vector2(304,168)
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = TEXTURE_FILTER_NEAREST
	action = id
	tint = Tactics.COLORS[id]
	actor.kind = index if Tactics.action_type(id) == "command" and id != Tactics.CLEANSE else 0
	if Tactics.action_type(id) == "curse":
		actor.side = 1
	actor.scale = Vector2(-3 if actor.side else 3,3)
	if id in Tactics.ATTACK_BOONS or id in [Tactics.LIGHTNING,Tactics.ICE_ARMOR]:
		impact = 1.48
		target = Body.new()
		target.side = 1
		target.scale = Vector2(-3,3)
		if id == Tactics.VOLLEY:
			extra = Body.new()
			extra.side = 1
			extra.scale = Vector2(-2,2)
			extra.position = Vector2(255,92)
			add_child(extra)
		add_child(target)
		strike = Strike.new()
		strike.scale = Vector2(2,2)
		strike.weapon = actor.kind
		strike.enchantment = id
		strike.tint = tint
		add_child(strike)
		strike.set_process(false)
	elif id == Tactics.DASH:
		impact = 1.32
	add_child(actor)
	fusion.name = "CommandFusion"
	add_child(fusion)
	fusion.setup_at(face,Vector2(249,109),Vector2.ZERO,0,tint,true)
	pointer.draw.connect(_draw_pointer)
	add_child(pointer)
	var result := Tactics.action_title(id)
	var initial := ""
	match id:
		Tactics.GUARD: result = "[shield]护盾 +%d" % Tactics.GUARD_SHIELD
		Tactics.SUPPORT: result = "[range]射程 +1 格"
		Tactics.DASH:
			initial = "[move]移动 2 格"
			result = "[shield]护盾 +%d" % Tactics.DASH_SHIELD
		Tactics.PIN: result = "[root]定身"
		Tactics.SUNDER:
			initial = "[shield]护盾  [ward]圣盾"
			result = "[sunder]破盾"
		Tactics.TRANSFER:
			initial = "[move]消耗移动次数"
			result = "战势 +%d" % Tactics.TRANSFER_GAIN
		Tactics.CLEANSE: initial = "[frost]冻结"
		Tactics.FIRE:
			initial = "[frost]冻结"
			result = "[damage]伤害 +%d" % tactics.fire_damage
		Tactics.VOLLEY: result = "[damage]同列伤害 %d" % tactics.volley_damage
		Tactics.ICE: result = "[frost]冻结"
		Tactics.ICE_ARMOR:
			initial = "[shield]护盾 +%d" % Tactics.ARMOR_SHIELD
			result = "[frost]冻结"
		Tactics.LIGHTNING:
			initial = "[shield]护盾 +%d" % Tactics.LIGHTNING_SHIELD
			result = "[damage]伤害 +%d" % Tactics.LIGHTNING_BONUS
		Tactics.JUDGMENT:
			initial = "[shield]护盾 %d" % EXAMPLE_SHIELD
			result = "[damage]伤害 %d" % EXAMPLE_SHIELD
	if not initial.is_empty():
		before = EffectText.place(self,Rect2(0,9,156,32),font,initial,17,Color("#bceaff"))
	caption = EffectText.place(self,Rect2(0,0,156,32),font,result,17,Color("#fff3c9"))
	_advance(0.0)


func _process(delta: float) -> void:
	var previous := int(elapsed*30)
	elapsed = fmod(elapsed+delta,LOOP+ABSORB)
	if int(elapsed*30) != previous:
		_advance(elapsed)


func _draw_pointer() -> void:
	var arrow := PackedVector2Array([Vector2.ZERO,Vector2(1,19),Vector2(6,14),Vector2(10,22),
		Vector2(14,20),Vector2(10,12),Vector2(17,11),Vector2.ZERO])
	pointer.draw_polyline(arrow,Color("#10132a"),4)
	pointer.draw_colored_polygon(arrow,Color("#fff6d6"))


func _drag_intro(time: float) -> void:
	# 直接用小窗的循环时钟驱动拖动、收牌和余光，换页时不留下补间或回调。
	var drag := smoothstep(0.27,DROP-0.12,time)
	var merge := smoothstep(DROP,ABSORB,time)
	var glow := clampf((time-ABSORB)/CommandFusion.AFTERGLOW,0,1)
	var center := actor.position + Vector2.UP*31
	fusion.visible = glow < 1.0
	if fusion.visible:
		fusion.target = center
		fusion.shoulder = center + Vector2(60,-49)
		fusion.start = Vector2(249,109).lerp(center+Vector2(15,-12),drag)
		fusion.start.y -= sin(PI*drag)*24
		fusion.initial_scale = 0.78 + 0.12*smoothstep(0.14,0.39,time)
		fusion.burst = glow if time >= ABSORB else -1.0
		fusion.advance(clampf((time-DROP)/(ABSORB-DROP),0,1))
		fusion.modulate.a = smoothstep(0,0.18,time)
		pointer.position = (fusion.start+Vector2(32,6)).round()
	pointer.modulate.a = smoothstep(0.08,0.24,time)*(1-smoothstep(DROP-0.05,DROP+0.1,time))
	var pulse := smoothstep(0.75,1.0,merge)*(1-glow)
	actor.scale = Vector2(-1 if actor.side else 1,1) * (3.0 + 0.46*pulse)
	actor.modulate = actor.modulate.lerp(tint.lightened(0.4)*1.7,pulse)


func _advance(time: float) -> void:
	var t := time - ABSORB
	effect_time = t
	var hit := smoothstep(impact-0.04,impact+0.06,t)
	var fade := 1.0-smoothstep(2.65,LOOP,t)
	var flash := hit*(1.0-smoothstep(impact+0.06,impact+0.35,t))
	actor.position = Vector2(152,FLOOR)
	actor.modulate = Color.WHITE
	if action == Tactics.DASH:
		var run := smoothstep(0.46,impact,t)
		actor.position.x = roundf(76+152*run)
		actor.stride = run*3
	elif target:
		_strike_pose(t,flash)
		if action in [Tactics.ICE,Tactics.ICE_ARMOR,Tactics.FIRE]:
			target.modulate = Color.WHITE.lerp(Color("#63d6ff"),1-hit if action == Tactics.FIRE else hit)
		else:
			target.modulate = Color.WHITE.lerp(Color(2.1,1.2,1.0),flash)
		if extra:
			extra.position.x = 255+roundf(8*flash)
			extra.modulate = target.modulate
	elif actor.side == 1:
		actor.position.y -= roundf(5*flash)
		actor.modulate = Color.WHITE.lerp(tint,flash)
	_drag_intro(time)
	if action == Tactics.TRANSFER:
		actor.delivery = clampf((t-0.18)/1.18,0,1)
	if action == Tactics.CLEANSE:
		actor.modulate = Color("#63d6ff").lerp(actor.modulate,hit)
	if before:
		var over_actor := action in [Tactics.ICE_ARMOR,Tactics.LIGHTNING]
		var x := actor.position.x if over_actor else _recipient().x
		before.position.x = clampf(x-78,2,146)
		before.modulate.a = smoothstep(0.14,0.42,t)*(1-smoothstep(impact-0.25,impact,t))
	var show_at := 0.56 if action == Tactics.SUPPORT else impact
	var rise := smoothstep(show_at,show_at+0.42,t)
	caption.position = Vector2(clampf(_recipient().x-78,2,146),roundf(19-12*rise))
	caption.modulate.a = smoothstep(show_at-0.04,show_at+0.06,t)*fade
	# 淡出后重置站位，避免骑兵或被击退的目标倒着滑回起点。
	var opacity := minf(smoothstep(0,0.16,time),smoothstep(0,0.18,LOOP-t))
	actor.modulate.a = opacity
	if target:
		target.modulate.a = opacity * smoothstep(-0.08,0.28,t)
		if extra:
			extra.modulate.a = target.modulate.a
	queue_redraw()


func _strike_pose(t: float, flash: float) -> void:
	var bow := action == Tactics.SUPPORT
	var windup := smoothstep(0.72,1.06,t)
	var release := smoothstep(1.06,1.14 if bow else impact,t)
	var recover := 1.0-smoothstep(impact+0.08,impact+0.45,t)
	var attacker := target if action == Tactics.ICE_ARMOR else actor
	var defender := actor if action == Tactics.ICE_ARMOR else target
	attacker.swing = lerpf(1.0 if bow else -0.5,-0.18 if bow else 1.0,release)*windup*recover
	var lunge := (-7*windup+(8 if bow else 50)*release)*recover
	actor.position.x = 46 if bow else 90
	target.position = Vector2(250 if bow else 214,FLOOR)
	if action == Tactics.LIGHTNING:
		var step := smoothstep(0.28,0.85,t)
		actor.position.x -= roundf(48*(1.0-step))
		actor.stride = step
	elif action == Tactics.GUST:
		actor.position.x -= 38
		target.position.x += roundf(69*smoothstep(impact,impact+0.4,t))-40
	var facing := -1 if attacker == target else 1
	attacker.position.x += facing*roundf(lunge)
	defender.position.x += facing*roundf(flash*10)
	strike.source = (attacker.position+Vector2.UP*30)/2
	strike.target = (defender.position+Vector2.UP*30)/2
	var progress := lerpf(Motion.RELEASE,Motion.CONTACT,smoothstep(1.06,impact,t))
	if t < 1.06:
		progress = -1
	elif t >= impact:
		progress = Motion.CONTACT+Motion.RECOVERY*smoothstep(impact,impact+0.42,t)
	strike.animate(-1.0 if t > impact+0.42 else progress)


func _recipient() -> Vector2:
	if extra:
		return extra.position
	if target and action != Tactics.SUPPORT:
		return target.position
	return actor.position


func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO,size)
	draw_texture_rect(SKY,bounds,false,Color("#aaa6c6"))
	if extra:
		draw_rect(Rect2(214,92,90,12),Color("#383d57"))
		draw_rect(Rect2(214,92,90,2),Color("#c6ad96"))
	draw_rect(Rect2(0,FLOOR,304,32),Color("#11132a"))
	for i in 4:
		var x := i*76
		draw_rect(Rect2(x+1,FLOOR,74,7),Color("#626584"))
		draw_rect(Rect2(x+1,FLOOR,74,2),Color("#d8b497"))
		draw_rect(Rect2(x+2,FLOOR+7,72,9),Color("#333750"))
		draw_rect(Rect2(x-36,FLOOR+18,72,11),Color("#242843"))
	draw_rect(bounds.grow(-1),Color(tint,0.75),false,2)
	var point := _recipient()+Vector2.UP*32
	if effect_time < 0:
		var focus := smoothstep(0.3,DROP,elapsed)
		draw_arc(actor.position+Vector2.UP*31,44,0,TAU,16,Color(tint,0.95*focus),2)
	if action == Tactics.DASH and effect_time > 0.46 and effect_time < impact:
		for i in 4:
			var p := actor.position-Vector2(27+i*3,12+i*10)
			draw_line(p,p-Vector2(34,0),Color(tint,0.78),2)
	var pulse := smoothstep(impact-0.08,impact+0.75,effect_time)
	if pulse > 0 and pulse < 1:
		for i in 12:
			var ray := Vector2.RIGHT.rotated(i*TAU/12)
			var p := point+ray*(24+32*pulse)
			draw_line(p,p+ray*12*(1-pulse),Color(tint,1-pulse),3)
	if action in [Tactics.GUARD,Tactics.DASH,Tactics.ICE_ARMOR]:
		var charge := smoothstep(0.18,0.68,effect_time) if action == Tactics.ICE_ARMOR else smoothstep(impact-0.23,impact+0.12,effect_time)
		var shield := charge*(1-smoothstep(2.5,3.05,effect_time))
		var center := actor.position+Vector2.UP*32
		draw_circle(center,45*charge,Color("#58ceff",shield*0.32))
		draw_arc(center,45*charge,0,TAU,10,Color("#b9f5ff",shield),3)
