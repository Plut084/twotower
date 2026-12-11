extends RefCounted

const Controller = preload("res://scripts/front/front.gd")

var front: Controller


func _init(scene: Controller) -> void:
	front = scene


func coordinate(cell) -> String:
	var pos := front.coords(cell)
	return "ABCDEF"[pos.x] + str(pos.y + 1)


func unit_summary(cell) -> String:
	var reach := front.range_text(cell.card_kind)
	var movement := "已移动" if front.moved.has(cell.unit) else "可移动"
	var attack := "攻击已用" if front.spent_attack.has(cell.unit) else "可攻击"
	return "%s %s  ·  射程 %s 格  ·  %s  ·  %s" % [coordinate(cell), front.card_name(cell.card_kind), reach, movement, attack]


func damage_text(name_text: String, hp: int, amount: int) -> String:
	var after := maxi(0, hp - amount)
	return "%s  ·  伤害 %d  ·  生命 %d → %d%s" % [name_text, amount, hp, after, "  ·  击破" if after == 0 else ""]


func update_aim(cell, castle_hover: bool) -> void:
	var next = null
	if front.source and castle_hover and front.can_strike(front.source, front.castles[1]):
		next = front.castles[1]
	elif front.valid_destination(cell):
		next = cell
	if next == front.aim:
		return
	front.aim = next
	front.overlay.queue_redraw()
	if front.source:
		if not front.aim:
			front.status.text = unit_summary(front.source)
		elif front.aim == front.castles[1]:
			front.status.text = damage_text("红方城堡", front.aim.hp, front.strike_power(front.source.unit))
		elif front.aim.unit:
			front.status.text = combat_preview(front.source, front.aim)
		else:
			front.status.text = "%s → %s  ·  移动消耗 %d 点战势" % [coordinate(front.source), coordinate(front.aim), front.step_price()]
	if front.selected < 0:
		return
	var kind: int = front.blue.hand[front.selected]
	front.cards[front.selected].get_node("Cost").text = str(front.target_cost(kind,front.dash_origin if front.dash_origin else front.aim))
	if front.dash_origin:
		front.status.text = "%s  ·  %s → %s" % [front.card_name(kind) if kind >= 3 else "突进",coordinate(front.dash_origin),coordinate(front.aim) if front.aim else "选择相邻空格"]
		return
	if not front.aim:
		front.status.text = card_hint(kind)
		return
	if front.friendly_use(kind,front.aim):
		var action := front.effect_of(kind)
		front.status.text = "%s  ·  %s  ·  %s" % [coordinate(front.aim),front.Tactics.TITLES[action],front.tactics.describe(action)]
		return
	var spell := front.selected_spell()
	if not spell:
		front.status.text = "%s  ·  部署%s  ·  下次接权后行动" % [coordinate(front.aim),front.card_name(kind)]
		return
	match spell.effect:
		front.Effect.WIND:
			front.status.text = coordinate(front.aim) + "  ·  选中后指定上下相邻空格"
		front.Effect.FIRE, front.Effect.SHATTER:
			front.status.text = damage_text(coordinate(front.aim) + " " + front.card_name(kind), front.aim.unit.hp, front.aim.unit.incoming(spell.damage_to(front.aim.unit)))
		front.Effect.HEAL:
			var hp: int = front.aim.unit.hp
			var after := mini(front.aim.unit.stats.max_hp, hp + spell.power)
			front.status.text = "%s  ·  实际治疗 %d  ·  生命 %d → %d" % [coordinate(front.aim), after-hp, hp, after]
		front.Effect.RAIN, front.Effect.THUNDER, front.Effect.FIELD_AID:
			var results := PackedStringArray()
			for target in front.affected_slots(spell, front.aim):
				if spell.heals() and not spell.accepts(target,front.side):
					continue
				var hp: int = target.unit.hp
				var after := mini(target.unit.stats.max_hp, hp + spell.power) if spell.heals() else maxi(0, hp - target.unit.incoming(spell.power))
				results.append("%s %d→%d" % [coordinate(target), hp, after])
			front.status.text = front.card_name(kind) + "  ·  " + "    ".join(results)
		front.Effect.FROST:
			front.status.text = "%s  ·  冻结 %d 个行动阶段，无法移动或攻击" % [coordinate(front.aim), maxi(front.aim.unit.frozen, spell.power)]


func combat_preview(origin, target) -> String:
	var power := front.strike_power(origin.unit)
	var gust: bool = origin.unit.boon == front.Tactics.GUST
	var landing = front.retreat_cell(target) if gust else null
	if gust and not landing:
		power += front.Tactics.WALL_BONUS
	var breaking: bool = origin.unit.breaks_shield() and target.unit.shielded()
	var attack: int = power if breaking else target.unit.incoming(power)
	var remaining := maxi(0, target.unit.hp - attack)
	var text := "%s %s  %d → %d" % [coordinate(target), front.card_name(target.card_kind), target.unit.hp, remaining]
	if gust:
		text += " · 撞墙 +%d" % front.Tactics.WALL_BONUS if not landing else (" · 后格受阻" if landing.unit else " · 击退至 " + coordinate(landing))
	elif origin.unit.boon == front.Tactics.WOUND:
		text += " · 击后永久禁疗"
	if breaking:
		text += " · 破盾"
	if origin.unit.boon == front.Tactics.VOLLEY:
		text += " · 同列齐射 %d 人" % front.splash_targets(target).size()
	elif origin.unit.boon == front.Tactics.ICE:
		text += " · 击后冻结"
	if not front.can_counter(target, origin):
		return text + ("   ·   冻结，无法反击" if target.unit.frozen else "   ·   射程外，不反击")
	var back: int = origin.unit.incoming(front.counter_power(origin, target))
	var left := maxi(0, origin.unit.hp - back)
	text += "   ·   反击 %d   ·   %s %s  %d → %d" % [back, coordinate(origin), front.card_name(origin.card_kind), origin.unit.hp, left]
	if left == 0:
		text += "   ·   双方阵亡" if remaining == 0 else "   ·   攻击方阵亡"
	return text


func card_hint(kind: int) -> String:
	var action := front.effect_of(kind)
	if action == front.Tactics.WOUND:
		return ("禁疗附着 · 选择友军" if front.aid_attachment else "田字格治疗 · 选择左上格") + " · 再点手牌切换"
	if action == front.Tactics.NONE:
		return "%d 战势  ·  %s" % [front.cost_of(kind), front.types[kind].instruction()]
	var base := "空格部署" if not front.types[kind] is Controller.Spell else "敌军施法"
	if action == front.Tactics.BLESS:
		base = "伤兵治疗"
	return "%s %d 战势  ·  %s%s %d 战势  ·  %s" % [base, front.cost_of(kind), "满血" if action == front.Tactics.BLESS else "友军", front.Tactics.TITLES[action], front.friendly_cost(kind), front.tactics.describe(action)]


func draw_indicators() -> void:
	if front.marked_cell:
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
			front.overlay.draw_rect(Rect2(p+Vector2(2,3),Vector2(40,30)),Color("#ff9573") if unit.team else Color("#77efa6"),false,2)
		if unit.team == front.side and front.stage != front.Stage.END:
			var mobile: bool = front.ready_unit(cell) and not front.moved.has(unit)
			var armed: bool = front.ready_unit(cell) and not front.spent_attack.has(unit)
			var move_tint := Color("#82f8fa") if mobile else Color("#24233b")
			var attack_tint := front.GOLD if armed else Color("#24233b")
			front.overlay.draw_polyline([p+Vector2(4,13),p+Vector2(6,10),p+Vector2(8,13)],move_tint,1.7)
			front.overlay.draw_colored_polygon([p+Vector2(6,16),p+Vector2(9,19),p+Vector2(6,22),p+Vector2(3,19)],attack_tint)
	if front.dash_origin and front.aim:
		front.overlay.draw_dashed_line(front.overlay.to_local(front.dash_origin.global_position)+Vector2(22,17),front.overlay.to_local(front.aim.global_position)+Vector2(22,17),Color("#8af9bf"),2,4)
	if front.source and front.aim and front.aim != front.castles[1] and front.aim.unit and front.source.unit.boon == front.Tactics.VOLLEY:
		for other in front.splash_targets(front.aim):
			front.overlay.draw_rect(Rect2(front.overlay.to_local(other.global_position)+Vector2(2,3),Vector2(40,30)),front.GOLD,false,2)
	if front.source and front.can_strike(front.source,front.castles[1]):
		front.overlay.draw_arc(Vector2(554,202),31,0,TAU,32,front.GOLD,2)
	if front.source and front.aim:
		var start: Vector2 = front.overlay.to_local(front.source.global_position) + Vector2(22,17)
		var end: Vector2 = Vector2(554,202) if front.aim == front.castles[1] else front.overlay.to_local(front.aim.global_position) + Vector2(22,17)
		var direction := start.direction_to(end)
		var tip := end - direction * 12
		var tint := Color("#ffac72") if front.aim == front.castles[1] or front.aim.unit else Color("#8ceaff")
		front.overlay.draw_dashed_line(start + direction * 12, tip, tint, 1.5, 4)
		for angle in [-0.55,0.55]:
			front.overlay.draw_line(tip, tip - direction.rotated(angle)*6, tint, 2)


func base_preview_cost(kind: int) -> int:
	if front.slots.any(func(c): return not front.friendly_use(kind,c) and front.card_target(kind,c)):
		return front.cost_of(kind)
	return front.friendly_cost(kind)


func update_forecast(point: Vector2, over_card: int, cell) -> void:
	var ghost := 99
	var message := ""
	var cost := -1
	var lethal := false
	if front.stage == front.Stage.EXCHANGE:
		message = "战势越过零点后换手，对方至少获得 %d 点" % front.minimum
	elif front.stage == front.Stage.BATTLE:
		cost = front.resolving_cost if not front.handing_over else -1
		lethal = front.resolving_siege
		if front.handing_over:
			message = "行动权交接中"
	elif front.stage == front.Stage.PLAN:
		if not front.dragging and front.advance.get_global_rect().has_point(point):
			ghost = front.pass_value
			message = "主动让权  ·  红方获得 %d 点战势" % front.pass_value
		elif not front.dragging and front.supply_button.get_global_rect().has_point(point):
			if not front.supply_button.disabled:
				cost = front.supply_price()
		elif over_card >= 0:
			var kind: int = front.blue.hand[over_card]
			if front.card_enabled(kind):
				cost = base_preview_cost(kind)
			else:
				message = "当前没有可用目标"
		elif front.selected >= 0:
			if front.aim:
				cost = front.target_cost(front.blue.hand[front.selected],front.dash_origin if front.dash_origin else front.aim)
			elif front.dash_origin:
				message = "选择落点  ·  %d 战势" % front.target_cost(front.blue.hand[front.selected],front.dash_origin)
			elif cell or front.dragging or front.on_castle(point):
				message = "请选择高亮目标"
			elif front.card_enabled(front.blue.hand[front.selected]):
				cost = base_preview_cost(front.blue.hand[front.selected])
		elif front.source and front.aim:
			var siege: bool = front.aim == front.castles[1]
			cost = front.strike_cost if siege or front.aim.unit else front.step_price()
			lethal = siege and front.aim.hp <= front.strike_power(front.source.unit)
		else:
			message = "青色箭头可移动   ·   金色菱形可攻击   ·   右键取消"
	if front.stage == front.Stage.PLAN and cost >= 0 and (over_card >= 0 or (front.selected >= 0 and not front.aim)):
		var index := over_card if over_card >= 0 else front.selected
		var kind: int = front.blue.hand[index]
		if front.cost_of(kind) != front.friendly_cost(kind) and not front.dash_origin and not front.advance.get_global_rect().has_point(point) and not front.supply_button.get_global_rect().has_point(point):
			if front.slots.any(func(c): return front.friendly_use(kind,c) and front.card_target(kind,c)) and front.slots.any(func(c): return not front.friendly_use(kind,c) and front.card_target(kind,c)):
				var direct := "空格部署" if not front.types[kind] is Controller.Spell else ("伤兵治疗" if front.effect_of(kind) == front.Tactics.BLESS else "敌军施法")
				message = "%s %d 战势   ·   友军%s %d 战势" % [direct,front.cost_of(kind),front.Tactics.TITLES[front.effect_of(kind)],front.friendly_cost(kind)]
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
	front.gauge.preview(ghost)
	if front.forecast.text != message:
		front.forecast.text = message
