extends RefCounted

const Controller = preload("res://scripts/front/front.gd")
const Spell = preload("res://scripts/cards/spell.gd")

var front: Controller

const RANGE := [Vector2i(1,1),Vector2i(2,3),Vector2i(1,2)]


func _init(scene: Controller) -> void:
	front = scene


func range_text(kind: int) -> String:
	var limits: Vector2i = RANGE[kind] if kind < RANGE.size() else Vector2i.ONE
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


func in_reach(origin, d: int) -> bool:
	var limits: Vector2i = RANGE[origin.card_kind] if origin.card_kind < RANGE.size() else Vector2i.ONE
	return d >= limits.x and d <= limits.y


func can_counter(defender, attacker) -> bool:
	return defender.unit.frozen == 0 and defender.unit.team != attacker.unit.team and in_reach(defender, distance(defender, attacker))


func strike_power(unit) -> int:
	return unit.stats.attack + (front.tactics.fire_damage if unit.boon == front.Tactics.FIRE else 0)


func counter_power(origin, target) -> int:
	var reduction := front.tactics.support_reduction if origin.unit.boon == front.Tactics.SUPPORT else 0
	return maxi(0, target.unit.stats.attack - reduction)


func splash_targets(target) -> Array:
	var column := coords(target).x
	return army(1-front.side).filter(func(c): return c != target and coords(c).x == column)


func can_strike(origin, target) -> bool:
	if not ready_unit(origin) or front.spent_attack.has(origin.unit):
		return false
	var d: int
	if target == front.castles[1-front.side]:
		d = 6-coords(origin).x if front.side == 0 else coords(origin).x+1
	elif target and target.unit and target.unit.team != front.side:
		d = distance(origin,target)
	else:
		return false
	return in_reach(origin, d)


func can_step(origin, cell) -> bool:
	return ready_unit(origin) and not front.moved.has(origin.unit) and not cell.unit and distance(origin,cell)==1


func effect_of(kind: int) -> int:
	var spell := front.types[kind] as Spell
	if not spell:
		return front.Tactics.SUNDER if front.types[kind] == front.Rules.AXEMAN else kind
	return spell.attachment_action()


func friendly_use(kind: int, cell) -> bool:
	if not cell or not cell.unit or cell.unit.team != front.side:
		return false
	var action := effect_of(kind)
	if action == front.Tactics.WOUND:
		return front.aid_attachment
	return action != front.Tactics.NONE and (action != front.Tactics.BLESS or cell.unit.hp == cell.unit.stats.max_hp)


func friendly_cost(kind: int) -> int:
	var spell := front.types[kind] as Spell
	return clampi(spell.attachment_price(),1,5) if spell else front.tactics.order_cost(effect_of(kind))


func target_cost(kind: int, cell) -> int:
	return front.friendly_cost(kind) if friendly_use(kind,cell) else front.cost_of(kind)


func dash_cells(origin) -> Array:
	if not ready_unit(origin):
		return []
	return front.slots.filter(func(c): return not c.unit and distance(origin,c) == 1)


func card_target(kind:int, cell) -> bool:
	if not cell:
		return false
	var data = front.types[kind]
	if friendly_use(kind,cell):
		if kind == front.Tactics.DASH:
			return not dash_cells(cell).is_empty()
		return cell.unit.boon == front.Tactics.NONE
	if data is Spell:
		if data.effect == front.Effect.FIELD_AID:
			return not front.aid_attachment and front.legal_cast(data,cell,front.side)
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
			return cell in front.landing_cells(front.blue.hand[front.selected],front.dash_origin)
		return card_target(front.blue.hand[front.selected],cell)
	return front.source != null and (can_step(front.source,cell) or can_strike(front.source,cell))
