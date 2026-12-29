extends SceneTree

const Effect = preload("res://scripts/cards/spell.gd").Effect
const SPEED := 8.0
var game
var failures := 0
var fusions := 0
var casts := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func check_pose(unit, label: String) -> void:
	var skeleton = unit.get_node("Skeleton2D")
	var body = skeleton.get_node("Torso/Body")
	check(is_zero_approx(body.stride) and is_zero_approx(body.swing), label + " · 步态与武器复位")
	check(skeleton.transform.is_equal_approx(Transform2D.IDENTITY), label + " · 冲刺与受击复位")
	check(unit.position.is_equal_approx(Vector2(22,27)) and unit.scale.is_equal_approx(Vector2.ONE), label + " · 落位")
	check(body.scale.x == (1 if unit.team == 0 else -1), label + " · 阵营朝向")
	check(is_equal_approx(unit.get_node("Vitals").modulate.a,1.0), label + " · 生命文字复位")

func impact_timing() -> void:
	var origin = game.slots[2]
	var enemy = game.slots[9]
	game.deploy(origin,12)
	game.deploy(enemy,0)
	var field = game.get_node("PixelField")
	var fx = field.get_node("Effects")
	var motion = origin.unit.motion
	fx.play(origin.unit,enemy.unit,8,false,0,game.Tactics.FIRE)
	# 手动推进到重击停顿中间，避免帧率或倍速改变断言结果。
	var elapsed: float = motion.CONTACT + 0.015
	fx.sequence.pause()
	motion.action.pause()
	motion.action.custom_step(elapsed)
	fx.sequence.custom_step(elapsed)
	check(not field.position.is_zero_approx(), "命中时战场震动")
	check(is_equal_approx(motion.body.swing,1.0), "重击姿势到达挥击终点")
	var pose: Transform2D = motion.transform
	motion.action.custom_step(0.04)
	fx.sequence.custom_step(0.04)
	check(is_equal_approx(fx.progress,motion.CONTACT) and motion.transform == pose, "卡肉期间武器和命中特效同步停顿")
	motion.action.play()
	fx.sequence.play()
	await fx.sequence.finished
	await create_timer(0.2).timeout
	check(field.position.is_zero_approx(), "卡肉结束后震动复位")
	check_pose(origin.unit,"重击收招")
	var hp: int = enemy.unit.hp
	game.cast_spell(3,enemy)
	var magic = game.magic
	magic.sequence.pause()
	magic.sequence.custom_step(magic.cast_seconds * (magic.IMPACT - 0.01))
	check(enemy.unit.hp == hp, "命中前不提前结算")
	magic.sequence.custom_step(magic.cast_seconds * 0.02)
	check(enemy.unit.hp == hp - game.types[3].power and magic.active != null, "命中帧结算且保留法术余韵")
	magic.sequence.play()
	await magic.completed
	await process_frame
	game.remove_unit(origin)
	game.remove_unit(enemy)

func troops(kind: int) -> void:
	var label: String = game.card_name(kind)
	var origin = game.slots[1]
	var ally = game.slots[2]
	var enemy = game.slots[9]
	game.deploy(origin,kind)
	game.deploy(enemy,kind)
	var unit = origin.unit
	game.balance = 5
	await game.order(origin,ally)
	check(origin.unit == null and ally.unit == unit and unit.get_parent() == ally, label + " · 行军")
	check_pose(unit,label)
	if kind == 0:
		enemy.unit.set_boon(game.Tactics.BLESS)
	var damage: int = enemy.unit.incoming(game.strike_power(unit,enemy))
	var counter: int = game.counter_power(ally,enemy)
	await game.order(ally,enemy)
	await create_timer(0.4).timeout
	var fx = game.get_node("PixelField/Effects")
	check(not fx.countering and fx.progress < 0, label + " · 弹道清理")
	check(enemy.unit.hp == enemy.unit.stats.max_hp - damage and not enemy.unit.shielded(), label + " · 攻击与抵挡")
	check(unit.hp == unit.stats.max_hp - counter, label + " · 反击")
	check_pose(unit,label)
	check_pose(enemy.unit,label)
	game.remove_unit(ally)
	game.remove_unit(enemy)

func cast(spell) -> void:
	var kind: int = game.types.find(spell)
	var label: String = game.card_name(kind)
	var target = game.slots[1 if spell.heals() or spell.effect == Effect.HOLY_SHIELD else 9]
	var landing = game.slots[12]
	game.deploy(target,0)
	var unit = target.unit
	if spell.heals() or spell.effect == Effect.SHATTER:
		unit.hp = 1
	game.blue.hand.assign([kind])
	game.balance = 5
	game.selected = 0
	game.refresh_ui()
	var before := casts
	if spell.effect == Effect.WIND:
		await game.play_card(0,target)
		check(game.dash_origin == target and casts == before, "侧风选定落点前不播放施法动画")
	if spell.effect == Effect.FIRE:
		game.cards[0].position = Vector2(630,218)
	var source: Vector2 = game.cards[0].get_rect().get_center()
	await game.play_card(0,landing if spell.effect == Effect.WIND else target)
	check(game._actions.card_origin == source, label + " · 保留出牌位置")
	check(casts == before + 1 and not game.motion.get_node_or_null("SpellCast"), label + " · 起手一次并清理")
	check(game.magic.active == null and game.stage == game.Stage.PLAN, label + " · 施法结束")
	check(game.blue.hand.is_empty() and game.blue.discard.count(kind) == 1, label + " · 仅结算一次")
	match spell.effect:
		Effect.HEAL, Effect.FIELD_AID:
			check(unit.hp == 1 + spell.power, label + " · 治疗")
		Effect.HOLY_SHIELD:
			check(unit.shielded(), label + " · 圣盾生效")
		Effect.FROST:
			check(unit.frozen == spell.power, label + " · 冻结生效")
		Effect.SHATTER:
			check(target.unit == null and not is_instance_valid(unit), label + " · 阵亡清理")
			return
		Effect.WIND:
			check(target.unit == null and landing.unit == unit, label + " · 侧风落点")
			target = landing
		_:
			check(unit.hp == unit.stats.max_hp - spell.power, label + " · 法术伤害")
	check_pose(unit,label)
	game.remove_unit(target)

func enemy_spell_windup() -> void:
	game.side = 1
	game.deploy(game.slots[0],0)
	game.deploy(game.slots[2],0)
	var cue: Tween = game._actions.present_card(4,game.slots[0],"红方施放箭雨",true)
	cue.pause()
	var cast = game.motion.get_node("SpellCast")
	check(cast.card.get_rect().get_center() == game.motion.ENEMY, "对方施法从对方牌堆起手")
	check(cast.points.size() == 2 and cast.target == game.slots[1].to_global(Vector2(22,17)), "箭雨锁定多个落点的中心")
	cue.custom_step(game.banner.windup_seconds*0.5)
	check(cast.emblem.position != cast.start and cast.emblem.position != cast.target and cast.card.modulate.a == 0, "施法徽记离开卡面飞向目标")
	cue.play()
	await cue.finished
	game._actions.clear_card_marker()
	await create_timer(0.3).timeout
	check(not is_instance_valid(cast), "对方施法光环已清理")
	game.remove_unit(game.slots[0])
	game.remove_unit(game.slots[2])
	game.side = 0

func commands() -> void:
	var prior_casts := casts
	game.motion.child_entered_tree.connect(func(child: Node):
		if child.name == "CommandFusion":
			fusions += 1
	)
	var origin = game.slots[1]
	var landing = game.slots[7]
	game.balance = 5
	game.blue.hand.assign([0,3])
	game.refresh_ui()
	await game.play_card(0,origin)
	await game.play_card(0,origin)
	check(origin.unit.boon == game.Tactics.FIRE and fusions == 0, "部署、法术附着不触发士兵融合")
	check(casts == prior_casts, "部署、法术附着不触发直接施法动画")
	game.remove_unit(origin)
	for kind: int in [0,1,2,12,13,14,15]:
		var action: int = game.effect_of(kind)
		var label: String = game.Tactics.TITLES[action]
		game.deploy(origin,0)
		var unit = origin.unit
		if action == game.Tactics.CLEANSE:
			unit.frozen = 1
			unit.rooted = true
			unit.refresh()
		game.balance = 5
		game.blue.hand.assign([kind])
		game.selected = 0
		game.refresh_ui()
		var before := fusions
		var discarded: int = game.blue.discard.count(kind)
		var target = origin
		if action == game.Tactics.DASH:
			await game.play_card(0,origin)
			check(game.dash_origin == origin and game.blue.hand == [kind] and fusions == before, "突进选落点前不消耗、不融合")
			target = landing
		await game.play_card(0,target)
		await process_frame
		check(fusions == before + 1 and not game.motion.get_node_or_null("CommandFusion"), label + " · 融合一次并清理")
		check(game.blue.hand.is_empty() and game.blue.discard.count(kind) == discarded + 1, label + " · 只消耗一张牌")
		check(target.unit == unit and target.card_kind == 0, label + " · 保留原士兵")
		if action == game.Tactics.DASH:
			check(not origin.unit and unit.shield == game.Tactics.DASH_SHIELD and not game.moved.has(unit), "突进两格后获盾并保留移动")
		elif action == game.Tactics.CLEANSE:
			check(not unit.has_debuff(), "净化解除冻结与定身")
		elif action == game.Tactics.TRANSFER:
			check(game.moved.has(unit) and unit.boon == game.Tactics.NONE and game.balance == 5, "物资转交消耗移动且战势封顶")
		elif action == game.Tactics.GUARD:
			check(unit.shield == game.Tactics.GUARD_SHIELD, "坚守获盾")
		else:
			check(unit.boon == action, label + " · 指令生效")
		game.remove_unit(target)

func run() -> void:
	Engine.time_scale = SPEED
	game = preload("res://scenes/front.tscn").instantiate()
	root.add_child(game)
	game.motion.child_entered_tree.connect(func(child: Node):
		if child.name == "SpellCast":
			casts += 1
	)
	game.confirm()
	for kind in game.types.size():
		if game.rules.is_spell(kind):
			await cast(game.types[kind])
		else:
			await troops(kind)
		check(game.get_node("PixelField").position.is_zero_approx(), game.card_name(kind) + " · 战场震动复位")
		check(Engine.time_scale == SPEED, game.card_name(kind) + " · 保留对局速度")
	await impact_timing()
	await enemy_spell_windup()
	await commands()
	game.free()
	print("Battle animation failures: ", failures)
	quit(failures)
