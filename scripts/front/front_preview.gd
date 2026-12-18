extends RefCounted

const Controller = preload("res://scripts/front/front.gd")

var front: Controller


func _init(scene: Controller) -> void:
	front = scene


func coordinate(cell) -> String:
	var pos := front.coords(cell)
	return "ABCDEF"[pos.x] + str(pos.y + 1)


func unit_summary(cell) -> String:
	var reach := front._front_targeting.range_text(cell.card_kind,cell.unit.boon == front.Tactics.SUPPORT)
	var movement := "已移动" if front.moved.has(cell.unit) else "可移动"
	if cell.unit.rooted:
		movement = "定身"
	elif not front.moved.has(cell.unit):
		movement = "最多移动 %d 格" % front._front_targeting.move_limit(cell)
	var attack := "攻击已用" if front.spent_attack.has(cell.unit) else "可攻击"
	if front.newly_deployed.has(cell.unit):
		attack = "新兵待命 · 不能攻击"
	return "%s %s  ·  射程 %s 格  ·  %s  ·  %s" % [coordinate(cell), front.card_name(cell.card_kind), reach, movement, attack]


func damage_text(name_text: String, hp: int, amount: int) -> String:
	var after := maxi(0, hp - amount)
	return "%s  ·  伤害 %d  ·  生命 %d → %d%s" % [name_text, amount, hp, after, "  ·  击破" if after == 0 else ""]


func shield_change(unit, power: int, stripped := false) -> String:
	if unit.shield == 0:
		return ""
	var remaining: int = 0 if stripped else unit.shield_after(power)
	return " 盾%d→%d" % [unit.shield,remaining]


func update_aim(cell, castle_hover: bool) -> void:
	var next = null
	if front.source and castle_hover and front.can_strike(front.source, front.castles[1-front.local_team]):
		next = front.castles[1-front.local_team]
	elif front.valid_destination(cell):
		next = cell
	if next == front.aim:
		return
	front.aim = next
	front.overlay.queue_redraw()
	if front.source:
		if not front.aim:
			front.status.text = unit_summary(front.source)
		elif front.aim == front.castles[1-front.local_team]:
			front.status.text = damage_text(("红方城堡" if front.local_team == 0 else "蓝方城堡"), front.aim.hp, front.strike_power(front.source.unit,front.aim))
			if front.source.unit.lightning_attack:
				front.status.text += " · 雷霆伤害 +6"
				var gain := front.lightning_gain(front.source.unit)
				if gain:
					front.status.text += "，护盾 +%d" % gain
			if front.orders.active(front.side,front.Orders.SACRIFICE):
				front.status.text += " · 攻城后生命 %d → %d" % [front.source.unit.hp,maxi(0,front.source.unit.hp-8)]
		elif front.can_pray(front.source,front.aim):
			var patient = front.aim.unit
			front.status.text = "%s 祈愈 · 1 战势 · 生命 %d → %d · 消耗攻击次数" % [coordinate(front.aim),patient.hp,mini(patient.stats.max_hp,patient.hp+front.healing(front.Tactics.PRAYER_HEAL))]
		elif front.aim.unit:
			front.status.text = combat_preview(front.source, front.aim)
		else:
			front.status.text = "%s → %s  ·  移动消耗 %d 点战势" % [coordinate(front.source), coordinate(front.aim), front.step_price(front.source)]
			var gain := front.lightning_gain(front.source.unit) if front.source.unit.lightning_move else 0
			if front.source.unit.shield > 0 and front.orders.active(front.side,front.Orders.HEAVY):
				gain += front.shield_amount(5)
			if gain:
				front.status.text += " · 护盾 +%d" % front.source.unit.shield_gain(gain)
			if front._front_targeting.guarded(front.aim,front.side):
				front.status.text += " · 进入架枪范围，本阶段止步"
	if front.selected < 0:
		return
	var kind: int = front.mine.hand[front.selected]
	front.cards[front.selected].get_node("Cost").text = str(front.target_cost(kind,front.dash_origin if front.dash_origin else front.aim))
	if front.dash_origin:
		front.status.text = "%s  ·  %s → %s" % [front.card_name(kind) if front.types[kind] is Controller.Spell else "突进",coordinate(front.dash_origin),coordinate(front.aim) if front.aim else ("选择上下相邻空格" if front.types[kind] is Controller.Spell else "选择两格内可达空格")]
		if not front.types[kind] is Controller.Spell:
			front.status.text += " · 护盾 +%d" % front.dash_origin.unit.shield_gain(front.shield_amount(front.Tactics.DASH_SHIELD))
		return
	if not front.aim:
		front.status.text = card_hint(kind)
		return
	if front.uses_attachment_or_command(kind,front.aim):
		var action := front.effect_of(kind)
		front.status.text = "%s  ·  %s  ·  %s" % [coordinate(front.aim),front.Tactics.TITLES[action],front.tactics.describe(action)]
		if (action in front.Tactics.ATTACK_COST_WAIVERS or action == front.Tactics.LIGHTNING) and front.spent_attack.has(front.aim.unit):
			front.status.text = "%s · %s · 本阶段攻击次数已用，下次可攻击时生效" % [coordinate(front.aim),front.Tactics.TITLES[action]]
		if action == front.Tactics.JUDGMENT:
			var victim = front.aim.unit
			front.status.text = "%s 圣裁 · 护盾 %d → 0 · 生命 %d → %d%s" % [coordinate(front.aim),victim.shield,victim.hp,maxi(0,victim.hp-victim.shield)," · 击破" if victim.hp <= victim.shield else ""]
			if victim.boon == front.Tactics.BLESS:
				front.status.text += " · 移除圣盾"
		if action in [front.Tactics.GUARD,front.Tactics.ICE_ARMOR]:
			var amount := front.Tactics.GUARD_SHIELD if action == front.Tactics.GUARD else front.Tactics.ARMOR_SHIELD
			var unit = front.aim.unit
			front.status.text += " · 盾%d→%d" % [unit.shield,unit.shield + unit.shield_gain(front.shield_amount(amount))]
		return
	var spell := front.selected_spell()
	if not spell:
		front.status.text = "%s  ·  部署%s" % [coordinate(front.aim),front.card_name(kind)]
		front.status.text += " · 可立即移动" if front.orders.active(front.side,front.Orders.DRUM) else " · 下次接权后行动"
		if front.recruit_shield():
			front.status.text += " · 护盾 +%d" % front.recruit_shield()
		if front.orders.active(front.side,front.Orders.CONSCRIPT):
			front.status.text += " · 生命 −8"
		if front.orders.active(front.side,front.Orders.REGROUP) and (not front.mine.deck.is_empty() or (front.rules.recycle and not front.mine.discard.is_empty())):
			front.status.text += " · 抽 1 张"
		return
	match spell.effect:
		front.Effect.HOLY_SHIELD:
			front.status.text = coordinate(front.aim) + " · 圣盾 · 完全抵挡下一次伤害"
		front.Effect.WIND:
			front.status.text = coordinate(front.aim) + "  ·  选中后指定上下相邻空格"
		front.Effect.FIRE, front.Effect.SHATTER:
			front.status.text = damage_text(coordinate(front.aim) + " " + front.card_name(kind), front.aim.unit.hp, front.aim.unit.incoming(spell.damage_to(front.aim.unit))) + shield_change(front.aim.unit,spell.damage_to(front.aim.unit))
			if spell.effect == front.Effect.FIRE and front.aim.unit.frozen > 0:
				front.status.text += " · 伤害结算后解冻"
		front.Effect.HEAL:
			var hp: int = front.aim.unit.hp
			var after := mini(front.aim.unit.stats.max_hp, hp + front.healing(spell.power))
			front.status.text = "%s  ·  实际治疗 %d  ·  生命 %d → %d" % [coordinate(front.aim), after-hp, hp, after]
			var gain := front.overflow(spell,front.aim.unit)
			if gain > 0:
				front.status.text += " · 护盾 +%d" % gain
		front.Effect.RAIN, front.Effect.THUNDER, front.Effect.FIELD_AID:
			var results := PackedStringArray()
			var cells := front.affected_slots(spell,front.aim)
			var priority = front.aid_target(spell,cells)
			for target in cells:
				if spell.heals() and not spell.accepts(target,front.side):
					continue
				var hp: int = target.unit.hp
				var power := front.healing(spell.power,target == priority) if spell.heals() else spell.damage_to(target.unit)
				var after := mini(target.unit.stats.max_hp,hp+power) if spell.heals() else maxi(0,hp-target.unit.incoming(power))
				results.append("%s %d→%d" % [coordinate(target), hp, after] + ("" if spell.heals() else shield_change(target.unit,power)))
			front.status.text = front.card_name(kind) + "  ·  " + "    ".join(results)
		front.Effect.FROST:
			front.status.text = "%s  ·  冻结 %d 个行动阶段，无法移动或攻击" % [coordinate(front.aim), maxi(front.aim.unit.frozen, spell.power)]


func combat_preview(origin, target) -> String:
	var power := front.strike_power(origin.unit,target)
	var gust: bool = origin.unit.boon == front.Tactics.GUST
	var landing = front.retreat_cell(target) if gust else null
	var breaking: bool = origin.unit.breaks_shield() and target.unit.shielded()
	var attack: int = power if breaking else target.unit.incoming(power)
	var remaining := maxi(0, target.unit.hp - attack)
	var text := "%s %s  %d → %d" % [coordinate(target), front.card_name(target.card_kind), target.unit.hp, remaining]
	text += shield_change(target.unit,power,breaking)
	if target.unit.boon == front.Tactics.ICE_ARMOR:
		text += " · 冰甲冻结攻击者"
	var gain := front.lightning_gain(origin.unit) if origin.unit.lightning_attack else 0
	if origin.unit.lightning_attack:
		text += " · 雷霆伤害 +%d" % front.Tactics.LIGHTNING_BONUS
		if gain:
			text += "，护盾 +%d" % gain
	if gust:
		text += " · 击退受阻 +%d" % front.Tactics.WALL_BONUS if not landing else " · 击退至 " + coordinate(landing)
	elif origin.unit.boon == front.Tactics.PIN:
		text += " · 击后定身"
	elif origin.unit.boon == front.Tactics.FIRE and target.unit.frozen > 0:
		text += " · 伤害结算后解冻"
	if breaking:
		text += " · 破盾"
	elif origin.unit.boon == front.Tactics.SUNDER:
		text += " · 无盾，消耗破盾令"
	if origin.unit.boon == front.Tactics.VOLLEY:
		var count := front.splash_targets(target).size()
		text += " · 同列齐射 %d 人" % count if count else " · 无额外目标，消耗齐射"
	elif origin.unit.boon == front.Tactics.ICE:
		text += " · 击后冻结"
	if not front.can_counter(target, origin):
		return text + ("   ·   冻结，无法反击" if target.unit.frozen else "   ·   射程外，不反击")
	var back := maxi(0,origin.unit.incoming(front.counter_power(origin,target))-gain)
	var left := maxi(0, origin.unit.hp - back)
	text += "   ·   反击 %d   ·   %s %s  %d → %d" % [back, coordinate(origin), front.card_name(origin.card_kind), origin.unit.hp, left]
	if gain:
		text += " 盾%d→%d" % [origin.unit.shield,maxi(0,origin.unit.shield+gain-front.counter_power(origin,target))]
	else:
		text += shield_change(origin.unit,front.counter_power(origin,target))
	if left == 0:
		text += "   ·   双方阵亡" if remaining == 0 else "   ·   攻击方阵亡"
	return text


func card_hint(kind: int) -> String:
	if front.types[kind] is Controller.Spell and front.orders.active(front.side,front.Orders.BAN):
		return "魔法禁区 · 仅可直接施法 · %d 战势 · %s" % [front.cost_of(kind),front.types[kind].instruction()]
	var action := front.effect_of(kind)
	if action == front.Tactics.WOUND:
		return "治疗友军伤兵 %d 战势 · 敌军单体永久禁疗 %d 战势" % [front.cost_of(kind),front.attachment_or_command_cost(kind)]
	if action == front.Tactics.NONE:
		return "%d 战势  ·  %s" % [front.cost_of(kind), front.types[kind].instruction()]
	var base := "空格部署" if not front.types[kind] is Controller.Spell else "敌军施法"
	if action == front.Tactics.SEAL:
		return "友军或空格 · 田字格治疗 %d 战势 · 敌军单体封魔 %d 战势 · 永久阻止新法术附着" % [front.cost_of(kind),front.attachment_or_command_cost(kind)]
	if action == front.Tactics.JUDGMENT:
		return "友军圣盾 %d 战势 · 敌军圣裁 %d 战势 · 移除圣盾及护盾值，再造成等同原护盾值的伤害" % [front.cost_of(kind),front.attachment_or_command_cost(kind)]
	return "%s %d 战势  ·  友军%s %d 战势  ·  %s" % [base, front.cost_of(kind), front.Tactics.TITLES[action], front.attachment_or_command_cost(kind), front.tactics.describe(action)]


func draw_aid_area() -> void:
	var layer = front.overlay
	var spell := front.marked_aid if front.marked_aid else front.selected_spell()
	var anchor = front.marked_cell if front.marked_aid else front.highlighted
	var team: int = front.side if spell.heals() else 1-front.side
	if not front.marked_aid and anchor and anchor.unit and anchor.unit.team != team:
		if front.valid_destination(anchor):
			layer.draw_rect(Rect2(layer.to_local(anchor.global_position)+Vector2.ONE,Vector2(42,34)),front.Tactics.COLORS[spell.attachment_action()],false,2)
		return
	var cells := front.square_area(spell,anchor) if anchor else []
	var tint: Color = front.Spell.TINTS[spell.effect]
	var valid := cells.any(func(cell): return spell.accepts(cell,front.side))
	if not valid:
		for cell in front.slots:
			if front.valid_destination(cell) and (not cell.unit or cell.unit.team == team):
				var corner: Vector2 = layer.to_local(cell.global_position) + Vector2(2,2)
				layer.draw_polyline([corner+Vector2(0,9),corner,corner+Vector2(9,0)],tint,2)
		tint = Color("#ac9eaa")
	for cell in cells:
		var pos: Vector2 = layer.to_local(cell.global_position)
		var box := Rect2(pos+Vector2.ONE,Vector2(42,34))
		layer.draw_rect(box,Color(tint,0.16))
		layer.draw_rect(box,tint,false,1.5)
		if spell.accepts(cell,front.side):
			if not spell.heals():
				layer.draw_line(pos+Vector2(36,6),pos+Vector2(30,13),tint,3)
				continue
			layer.draw_rect(Rect2(pos+Vector2(30,8),Vector2(10,4)),tint)
			layer.draw_rect(Rect2(pos+Vector2(33,5),Vector2(4,10)),tint)


func draw_indicators() -> void:
	if front.marked_aid or front.aiming_aid():
		draw_aid_area()
	elif front.marked_cell:
		var center: Vector2 = front.overlay.to_local(front.marked_cell.global_position) + Vector2(22,17)
		var radius := roundf(29 - 9 * front.mark_progress)
		var color := Color("#95ecff") if front.side == 0 else Color("#ffac85")
		for x in [-1,1]:
			for y in [-1,1]:
				var corner := center + Vector2(x * radius, y * (radius - 4))
				front.overlay.draw_line(corner, corner - Vector2(x * 8,0), color, 2)
				front.overlay.draw_line(corner, corner - Vector2(0,y * 8), color, 2)
	for cell in front.slots:
		var p: Vector2 = front.overlay.to_local(cell.global_position)
		if cell == front.source or cell == front.dash_origin:
			front.overlay.draw_rect(Rect2(p+Vector2(1,3),Vector2(42,31)),front.GOLD,false,1)
		if not cell.unit:
			continue
		var unit = cell.unit
		if cell.available:
			front.overlay.draw_rect(Rect2(p+Vector2(2,3),Vector2(40,30)),Color("#ff9573") if unit.team != front.local_team else Color("#77efa6"),false,2)
		if unit.team == front.side and front.stage != front.Stage.END:
			var mobile: bool = front._front_targeting.mobile(cell)
			var armed: bool = front.ready_unit(cell) and not front.spent_attack.has(unit)
			var move_tint := Color("#82f8fa") if mobile else Color("#24233b")
			var attack_tint := front.GOLD if armed else Color("#24233b")
			front.overlay.draw_polyline([p+Vector2(4,13),p+Vector2(6,10),p+Vector2(8,13)],move_tint,1.7)
			front.overlay.draw_colored_polygon([p+Vector2(6,16),p+Vector2(9,19),p+Vector2(6,22),p+Vector2(3,19)],attack_tint)
	if front.dash_origin and front.aim:
		front.overlay.draw_dashed_line(front.overlay.to_local(front.dash_origin.global_position)+Vector2(22,17),front.overlay.to_local(front.aim.global_position)+Vector2(22,17),Color("#8af9bf"),2,4)
	if front.source and front.aim and front.aim != front.castles[1-front.local_team] and front.aim.unit and front.source.unit.boon == front.Tactics.VOLLEY:
		for other in front.splash_targets(front.aim):
			front.overlay.draw_rect(Rect2(front.overlay.to_local(other.global_position)+Vector2(2,3),Vector2(40,30)),front.GOLD,false,2)
	if front.source and front.can_strike(front.source,front.castles[1-front.local_team]):
		front.overlay.draw_arc(Vector2(554 if front.local_team == 0 else 86,202),31,0,TAU,32,front.GOLD,2)
	if front.source and front.aim:
		var start: Vector2 = front.overlay.to_local(front.source.global_position) + Vector2(22,17)
		var end: Vector2 = Vector2(554 if front.local_team == 0 else 86,202) if front.aim == front.castles[1-front.local_team] else front.overlay.to_local(front.aim.global_position) + Vector2(22,17)
		var direction := start.direction_to(end)
		var tip := end - direction * 12
		var tint := Color("#ffac72") if front.aim == front.castles[1-front.local_team] or front.aim.unit else Color("#8ceaff")
		if front.aim != front.castles[1-front.local_team] and front.can_pray(front.source,front.aim):
			tint = Color("#9effb9")
		if front.aim != front.castles[1-front.local_team] and not front.aim.unit:
			var path := front._front_targeting.step_path(front.source,front.aim)
			if path.size() == 2:
				var via: Vector2 = front.overlay.to_local(path[0].global_position) + Vector2(22,17)
				front.overlay.draw_dashed_line(start + start.direction_to(via)*12,via,tint,1.5,4)
				start = via
				direction = start.direction_to(end)
				tip = end - direction*12
		front.overlay.draw_dashed_line(start + direction * 2, tip, tint, 1.5, 4)
		for angle in [-0.55,0.55]:
			front.overlay.draw_line(tip, tip - direction.rotated(angle)*6, tint, 2)


func base_preview_cost(kind: int) -> int:
	if front.slots.any(func(c): return not front.uses_attachment_or_command(kind,c) and front.card_target(kind,c)):
		return front.cost_of(kind)
	return front.attachment_or_command_cost(kind)


func update_forecast(point: Vector2, over_card: int, cell) -> void:
	var ghost := 99
	var message := ""
	var cost := -1
	var lethal := false
	if front.net and not front.can_input() and front.stage in [front.Stage.EXCHANGE,front.Stage.PLAN]:
		message = "等待对方确认" if front.stage == front.Stage.EXCHANGE else "等待对方行动"
	elif front.stage == front.Stage.EXCHANGE:
		message = "战势越过零点后换手，对方至少获得 %d 点" % front.minimum
	elif front.stage == front.Stage.BATTLE:
		cost = front.resolving_cost if not front.handing_over else -1
		lethal = front.resolving_siege
		if front.handing_over:
			message = "行动权交接中"
	elif front.stage == front.Stage.PLAN:
		if not front.dragging and front.advance.get_global_rect().has_point(point):
			ghost = front.pass_value if front.side == 0 else -front.pass_value
			message = "主动让权  ·  对方获得 %d 点战势" % front.pass_value
		elif not front.dragging and front.supply_button.get_global_rect().has_point(point):
			if not front.supply_button.disabled:
				cost = front.supply_price()
		elif over_card >= 0:
			var kind: int = front.mine.hand[over_card]
			if front.card_enabled(kind):
				cost = base_preview_cost(kind)
			else:
				message = "当前没有可用目标"
		elif front.selected >= 0:
			if front.aim:
				cost = front.target_cost(front.mine.hand[front.selected],front.dash_origin if front.dash_origin else front.aim)
			elif front.dash_origin:
				message = "选择落点  ·  %d 战势" % front.target_cost(front.mine.hand[front.selected],front.dash_origin)
			elif cell or front.dragging or front.on_castle(point):
				message = "请选择高亮目标"
			elif front.card_enabled(front.mine.hand[front.selected]):
				cost = base_preview_cost(front.mine.hand[front.selected])
		elif front.source and front.aim:
			var siege: bool = front.aim == front.castles[1-front.local_team]
			cost = front.attack_price(siege,front.source) if siege or front.aim.unit else front.step_price(front.source)
			if not siege and front.can_pray(front.source,front.aim):
				cost = front.Tactics.PRAYER_COST
			lethal = siege and front.aim.hp <= front.strike_power(front.source.unit,front.aim)
		else:
			message = "青色箭头可移动   ·   金色菱形可攻击   ·   右键取消"
	if front.stage == front.Stage.PLAN and cost >= 0 and (over_card >= 0 or (front.selected >= 0 and not front.aim)):
		var index := over_card if over_card >= 0 else front.selected
		var kind: int = front.mine.hand[index]
		if front.cost_of(kind) != front.attachment_or_command_cost(kind) and not front.dash_origin and not front.advance.get_global_rect().has_point(point) and not front.supply_button.get_global_rect().has_point(point):
			if front.slots.any(func(c): return front.uses_attachment_or_command(kind,c) and front.card_target(kind,c)) and front.slots.any(func(c): return not front.uses_attachment_or_command(kind,c) and front.card_target(kind,c)):
				var direct := "敌军施法" if front.types[kind] is Controller.Spell else "空格部署"
				var action := front.effect_of(kind)
				if action in [front.Tactics.SEAL,front.Tactics.JUDGMENT,front.Tactics.WOUND]:
					message = card_hint(kind)
				else:
					message = "%s %d 战势   ·   友军%s %d 战势" % [direct,front.cost_of(kind),front.Tactics.TITLES[action],front.attachment_or_command_cost(kind)]
				cost = -1
	if cost >= 0:
		var outcome := front.after_cost(cost, lethal)
		ghost = -outcome if front.side == 0 else outcome
		var actor := "蓝方" if front.side == 0 else "红方"
		var opponent_name := "红方" if front.side == 0 else "蓝方"
		message = "%s %d − %d" % [actor, front.balance, cost]
		if lethal:
			message += "  ·  城堡被击破，对局结束"
		elif outcome == 0:
			message += " = 0  ·  %s仍可行动一次" % actor
		elif outcome > 0:
			message += " = %d  ·  %s继续行动" % [outcome, actor]
		else:
			message += "  ·  越线 %d 点" % (cost - front.balance)
			message += "  ·  %s%s %d 点" % [opponent_name, "保底" if -outcome > cost - front.balance else "获得", -outcome]
	front.forecast.visible = front.net != null and message != "" and not front.result.visible
	front.gauge.preview(ghost)
	if front.forecast.text != message:
		front.forecast.text = message
