extends Control

const Spell = preload("res://scripts/cards/spell.gd")
const Effect = Spell.Effect
const SpellFX = preload("res://scripts/presentation/field/spell_fx.gd")
const Body = preload("res://scripts/presentation/units/body.gd")
const EffectText = preload("res://scripts/presentation/effect_text.gd")
const SKY = preload("res://assets/textures/valley.png")
const LOOP := 3.2
const START := 0.35
const DURATION := 1.5
const IMPACT := START + DURATION * SpellFX.IMPACT

var spell: Spell
var fx := SpellFX.new()
var elapsed := 0.0
var actors: Array[Body] = []
var caption: EffectText
var messages: Array[String]
var tint: Color


func setup_spell(value: Spell, font: Font) -> void:
	size = Vector2(304,168)
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = TEXTURE_FILTER_NEAREST
	spell = value
	tint = Spell.TINTS[spell.effect]
	# 保留战场坐标系中的入射方向和高度，只驱动绘制进度，不启动对局结算。
	fx.active = spell
	var stacked := spell.uses_square() or spell.effect == Effect.WIND
	fx.scale = Vector2.ONE * (1.5 if stacked else 2.0)
	fx.position = Vector2(152,54 if stacked else 97) - Vector2(400,140 if stacked else 168)*fx.scale
	if spell.uses_square():
		for i in 4:
			_add_target(Vector2(376+48*(i%2),140+36*(i/2)),2)
	elif spell.effect == Effect.WIND:
		_add_target(Vector2(400,176),2)
		fx.wind_offset = Vector2.UP*36
	elif spell.effect == Effect.RAIN:
		for i in 3:
			_add_target(Vector2(352+48*i,168),3)
	else:
		_add_target(Vector2(400,168),3)
	# 把碎冰飞溅、火球轨迹等限制在字幕上方。
	var stage := Control.new()
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	stage.clip_contents = true
	stage.size = Vector2(304,134)
	add_child(stage)
	stage.add_child(fx)
	messages = _captions()
	caption = EffectText.place(self,Rect2(6,134,292,32),font,messages[0],17,Color("#fff3c9"))
	_advance()


func _add_target(point: Vector2, zoom: int) -> void:
	fx.recipients.append(fx.points.size())
	fx.points.append(point)
	var actor := Body.new()
	actor.side = 0 if spell.heals() or spell.effect == Effect.HOLY_SHIELD else 1
	actor.scale = Vector2(-zoom if actor.side else zoom,zoom)
	actors.append(actor)
	add_child(actor)


func _captions() -> Array[String]:
	match spell.effect:
		Effect.FIRE: return ["[frost]目标已冻结","[damage]伤害 %d  ·  [frost]解除冻结" % spell.power]
		Effect.RAIN: return ["同一行的 3 名敌军","[damage]每名敌军受到 %d 点伤害" % spell.power]
		Effect.THUNDER: return ["田字格内的 4 名敌军","[damage]每名敌军受到 %d 点伤害" % spell.power]
		Effect.HEAL: return ["[hp]受伤的友军","[heal]恢复 %d 点生命" % spell.power]
		Effect.FROST: return ["选中一名敌军","[frost]冻结 %d 个行动阶段" % spell.power]
		Effect.FIELD_AID: return ["田字格内的 4 名伤兵","[heal]每名友军恢复 %d 点生命" % spell.power]
		Effect.SHATTER: return ["[frost]目标已冻结","[damage]双倍伤害 %d" % (2*spell.power)]
		Effect.WIND: return ["敌军上方有空格","[shift]向上移动 1 格"]
		Effect.HOLY_SHIELD: return ["选中一名友军","[ward]获得圣盾"]
	return ["",""]


func _process(delta: float) -> void:
	var previous := int(elapsed*30)
	elapsed = fmod(elapsed+delta,LOOP)
	if int(elapsed*30) != previous:
		_advance()


func _advance() -> void:
	fx.set_progress(clampf((elapsed-START)/DURATION,0,1))
	var hit := smoothstep(IMPACT-0.04,IMPACT+0.06,elapsed)
	var flash := hit*(1.0-smoothstep(IMPACT+0.06,IMPACT+0.4,elapsed))
	var opacity := smoothstep(0,0.16,elapsed)*(1.0-smoothstep(LOOP-0.22,LOOP,elapsed))
	for i in actors.size():
		var actor := actors[i]
		var point := fx.points[i]
		if spell.effect == Effect.WIND:
			var burst := (fx.progress-SpellFX.IMPACT)/(1.0-SpellFX.IMPACT)
			point += fx.wind_offset*smoothstep(0,0.85,burst)
		elif spell.effect in [Effect.FIRE,Effect.RAIN,Effect.THUNDER,Effect.SHATTER]:
			point += Vector2(3,-2)*flash
		actor.position = (fx.position + point*fx.scale + Vector2.DOWN*11*actor.scale.y).round()
		var ice := hit if spell.effect == Effect.FROST else 0.0
		if spell.effect == Effect.FIRE:
			ice = 1.0-hit
		elif spell.effect == Effect.SHATTER:
			ice = 1.0
		actor.modulate = Color.WHITE.lerp(Color("#65dbff"),ice).lerp(tint.lightened(0.5)*1.8,flash)
		actor.modulate.a = opacity
	var message := messages[0 if elapsed < IMPACT else 1]
	if caption.text != message:
		caption.text = message
	caption.modulate.a = smoothstep(0,0.14,absf(elapsed-IMPACT))*opacity


func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO,size)
	draw_texture_rect(SKY,bounds,false,Color("#aaa6c6"))
	var step := Vector2(48,36)*fx.scale
	var points := fx.points.duplicate()
	if spell.effect == Effect.WIND:
		points.append(points[0]+fx.wind_offset)
	for point in points:
		var center: Vector2 = fx.position + point*fx.scale
		var cell := Rect2(center-step/2,step).grow(-2)
		draw_rect(cell,Color("#12193288"))
		draw_rect(cell,Color(tint,0.52),false,2)
		draw_rect(Rect2(cell.position.x,cell.end.y-3,cell.size.x,3),tint.darkened(0.28))
	draw_rect(Rect2(0,134,304,34),Color("#11132a"))
	draw_rect(bounds.grow(-1),Color(tint,0.75),false,2)
