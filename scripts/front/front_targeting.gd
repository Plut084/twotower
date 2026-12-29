extends RefCounted

const Controller = preload("res://scripts/front/front.gd")
const Spell = preload("res://scripts/cards/spell.gd")

const O = preload("res://scripts/front/orders/front_orders.gd")
var front: Controller

const RANGE := [Vector2i(1,1),Vector2i(1,2),Vector2i(1,1)]


func _init(scene: Controller) -> void:
	front = scene


func reach(kind: int, extended := false) -> Vector2i:
	if kind == 3 + front.rules.spells.size() + front.Rules.EXTRA_TROOPS.find(front.Rules.PORTER):
		return Vector2i.ZERO
	var limits: Vector2i = RANGE[kind] if kind < RANGE.size() else (Vector2i(1,3) if kind == front.rules.spells.size() + 5 else Vector2i.ONE)
	if extended:
		limits.y += 1
	if front.orders and front.orders.active(front.side,O.FOG):
		limits.y = maxi(limits.x,limits.y-1)
	return limits


func range_text(kind: int, extended := false) -> String:
	var limits := reach(kind,extended)
	return str(limits.x) if limits.x == limits.y else "%d–%d" % [limits.x,limits.y]


func army(team: int) -> Array:
	return front.slots.filter(func(cell): return cell.unit != null and cell.unit.team == team)


func coords(slot) -> Vector2i:
	return Vector2i(slot.team*3 + slot.get_index()%3, slot.get_index()/3)


func distance(a,b) -> int:
	var offset := (coords(a)-coords(b)).abs()
	return offset.x+offset.y


func ready_unit(cell) -> bool:
	return cell != null and cell.unit != null and cell.unit.team == front.side and cell.unit.frozen == 0 and not front.newly_deployed.has(cell.unit)


func in_reach(origin, d: int, active_attack := true) -> bool:
	var limits := reach(origin.card_kind,active_attack and origin.unit.boon == front.Tactics.SUPPORT)
	return d > 0 and d >= limits.x and d <= limits.y


func can_counter(defender, attacker) -> bool:
	return defender.unit.frozen == 0 and defender.unit.team != attacker.unit.team and in_reach(defender, distance(defender, attacker),false)


func isolated_bonus(unit, cell) -> int:
	if front.orders.active(unit.team,O.ALONE):
		for ally in army(unit.team):
			if ally.unit != unit and distance(ally,cell) == 1:
				return 0
		return 4
	return 0


func attack_distance(origin,target) -> int:
	if target == front.castles[1-front.side]:
		return 6-coords(origin).x if front.side == 0 else coords(origin).x+1
	return distance(origin,target)


func strike_power(unit,target,origin = null) -> int:
	if not origin:
		origin = unit.get_parent()
	var team: int = unit.team
	var orders := front.orders
	if unit.stats.attack == 0:
		return 0
	var power: int = unit.stats.attack + isolated_bonus(unit,origin)
	if unit.lightning_attack:
		power += front.Tactics.LIGHTNING_BONUS
	if unit.boon == front.Tactics.FIRE:
		power += front.tactics.fire_damage
	if orders.active(team,O.DESPERATE):
		power += 8
	if orders.active(team,O.MORALE):
		power += 3
	if orders.active(team,O.SHORTAGE) and attack_distance(origin,target) >= 2:
		power -= 6
	if target in front.castles:
		if orders.active(team,O.BREACH):
			power += 8
		if orders.active(team,O.SACRIFICE):
			power += 12
		if orders.active(team,O.WALL):
			power -= 5
	else:
		if orders.active(team,O.ASSAULT):
			power += 5
		if unit.boon == front.Tactics.GUST and not front.retreat_cell(target):
			power += front.Tactics.WALL_BONUS
	return maxi(0,power)


func counter_power(origin, target) -> int:
	if target.unit.stats.attack == 0:
		return 0
	var power: int = floori(target.unit.stats.attack * 0.8) + isolated_bonus(target.unit,target)
	if front.orders.active(target.unit.team,O.RIPOSTE):
		power += 6
	if front.orders.active(origin.unit.team,O.DESPERATE):
		power += 5
	return maxi(0,power)


func splash_targets(target) -> Array:
	var column := coords(target).x
	return army(1-front.side).filter(func(c): return c != target and coords(c).x == column)


func captures_porter(unit, power: int, pierce := false) -> bool:
	return unit.stats == front.Rules.PORTER and unit.team != front.side and unit.hp > 0 and (power if pierce else unit.incoming(power)) >= unit.hp


func strike_captures(origin, target) -> int:
	if target in front.castles:
		return 0
	var attacker = origin.unit
	var count := int(captures_porter(target.unit,strike_power(attacker,target),attacker.breaks_shield()))
	if attacker.boon == front.Tactics.VOLLEY:
		for other in splash_targets(target):
			count += int(captures_porter(other.unit,front.tactics.volley_damage))
	return count


func spell_captures(kind: int, cell) -> int:
	var spell := front.types[kind] as Spell
	if not spell:
		return 0
	if uses_attachment_or_command(kind,cell):
		return int(spell.attachment_action() == front.Tactics.JUDGMENT and captures_porter(cell.unit,cell.unit.shield,true))
	if spell.effect not in [front.Effect.FIRE,front.Effect.SHATTER,front.Effect.RAIN,front.Effect.THUNDER]:
		return 0
	var count := 0
	for target in front.affected_slots(spell,cell):
		if target.unit and captures_porter(target.unit,spell.damage_to(target.unit)):
			count += 1
	return count


func can_strike(origin, target) -> bool:
	if not ready_unit(origin) or front.spent_attack.has(origin.unit):
		return false
	if target != front.castles[1-front.side] and (not target or not target.unit or target.unit.team == front.side):
		return false
	if not in_reach(origin,attack_distance(origin,target)):
		return false
	var cost := front.attack_price(target in front.castles,origin)
	return front.can_pay(cost) or front.can_pay(cost,strike_captures(origin,target))


func can_step(origin, cell) -> bool:
	return front.can_pay(front.step_price(origin)) and not step_path(origin,cell).is_empty()


func can_pray(origin,cell) -> bool:
	if not front.can_pay(front.Tactics.PRAYER_COST) or not ready_unit(origin) or origin.unit.stats != front.Rules.PRIEST or front.spent_attack.has(origin.unit):
		return false
	return cell != null and cell != origin and cell.unit != null and cell.unit.team == front.side and cell.unit.can_heal() and in_reach(origin,distance(origin,cell),false)


func guarded(cell, team: int) -> bool:
	for enemy in army(1-team):
		if enemy.card_kind == 2 and enemy.unit.frozen == 0 and distance(enemy,cell) == 1:
			return true
	return false


func mobile(origin) -> bool:
	if not origin or not origin.unit or origin.unit.team != front.side:
		return false
	var unit = origin.unit
	return unit.frozen == 0 and not unit.rooted and not front.has_attacked(unit) and not front.moved.has(unit) and front.newly_deployed.get(unit,true)


func move_limit(origin) -> int:
	var limit := 2 if origin.unit.stats == front.Rules.CAVALRY else 1
	if origin.unit.lightning_move:
		limit += 1
	if front.orders.active(front.side,O.HASTE):
		limit += 1
	if front.orders.active(front.side,O.RAIN):
		limit = 1
	return limit


func step_path(origin,cell) -> Array:
	if not mobile(origin) or not cell or cell.unit:
		return []
	return movement_path(origin,cell,move_limit(origin))


func movement_path(origin,cell,limit: int) -> Array:
	if not cell or cell.unit or distance(origin,cell) > limit:
		return []
	var paths := {origin:[]}
	var queue := [origin]
	while not queue.is_empty():
		var current = queue.pop_front()
		for dest in front.slots:
			if dest.unit or paths.has(dest) or distance(current,dest) != 1:
				continue
			paths[dest] = paths[current] + [dest]
			if dest == cell:
				return paths[dest]
			if paths[dest].size() < limit and not guarded(dest,front.side):
				queue.append(dest)
	return []


func effect_of(kind: int) -> int:
	var spell := front.types[kind] as Spell
	if not spell:
		return front.Tactics.troop_order(kind,front.rules)
	return spell.attachment_action()


func uses_attachment_or_command(kind: int, cell) -> bool:
	if not cell or not cell.unit:
		return false
	var spell := front.types[kind] as Spell
	if spell and spell.attaches_to_enemy():
		return cell.unit.team != front.side
	if cell.unit.team != front.side:
		return false
	return effect_of(kind) != front.Tactics.NONE


func attachment_or_command_cost(kind: int) -> int:
	var spell := front.types[kind] as Spell
	return clampi(spell.attachment_price(),1,5) if spell else front.tactics.order_cost(effect_of(kind))


func target_cost(kind: int, cell) -> int:
	return front.attachment_or_command_cost(kind) if uses_attachment_or_command(kind,cell) else front.cost_of(kind)


func dash_cells(origin) -> Array:
	if not ready_unit(origin) or origin.unit.rooted or front.has_attacked(origin.unit):
		return []
	return front.slots.filter(func(c): return not movement_path(origin,c,2).is_empty())


func card_target(kind:int, cell) -> bool:
	if not cell:
		return false
	var data = front.types[kind]
	var command := uses_attachment_or_command(kind,cell)
	var gain := front.Tactics.TRANSFER_GAIN if command and effect_of(kind) == front.Tactics.TRANSFER else 0
	var cost := target_cost(kind,cell)
	if not front.can_pay(cost,gain) and not front.can_pay(cost,spell_captures(kind,cell)):
		return false
	if command:
		if data is Spell:
			if cell.unit.sealed or front.orders.active(front.side,O.BAN):
				return false
			if data.attaches_to_enemy():
				match data.attachment_action():
					front.Tactics.WOUND: return not cell.unit.healing_blocked
					front.Tactics.JUDGMENT: return cell.unit.shielded()
					_: return true
		if kind == front.Tactics.GUARD:
			return cell.unit.shield < front.Tactics.SHIELD_CAP
		if effect_of(kind) == front.Tactics.TRANSFER:
			return mobile(cell)
		if cell.unit.stats.attack == 0 and effect_of(kind) in front.Tactics.ATTACK_BOONS:
			return false
		if effect_of(kind) == front.Tactics.CLEANSE:
			return cell.unit.has_debuff()
		if effect_of(kind) == front.Tactics.DASH:
			return not dash_cells(cell).is_empty()
		return cell.unit.boon == front.Tactics.NONE
	if data is Spell:
		if data.uses_square():
			return front.affected_slots(data,cell).any(func(c): return data.accepts(c,front.side))
		if data.effect == front.Effect.WIND:
			return data.accepts(cell,front.side) and not front.landing_cells(kind,cell).is_empty()
		if data.effect == front.Effect.RAIN:
			return (cell.team != front.side or cell.unit != null) and not front.affected_slots(data,cell).is_empty()
		return data.accepts(cell, front.side)
	if cell.unit or cell.team != front.side or coords(cell).x not in [0,1,4,5]:
		return false
	return not army(1-front.side).any(func(enemy): return distance(enemy,cell) == 1)


func valid_destination(cell) -> bool:
	if front.stage != front.Stage.PLAN or not cell:
		return false
	if front.selected >= 0:
		if front.dash_origin:
			return cell in front.landing_cells(front.mine.hand[front.selected],front.dash_origin)
		return card_target(front.mine.hand[front.selected],cell)
	return front.source != null and (can_step(front.source,cell) or can_strike(front.source,cell) or can_pray(front.source,cell))
