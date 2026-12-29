extends RefCounted

const Controller = preload("res://scripts/front/front.gd")
const Spell = preload("res://scripts/cards/spell.gd")
const T = preload("res://scripts/cards/tactics.gd")

var front: Controller
var best: Dictionary
var best_score: int
var allies: Array
var enemies: Array


func _init(scene: Controller) -> void:
	front = scene


# 金火会让对方有更多战势，保留给高价值行动。
func consider(action: Dictionary, value: int, cost: int) -> void:
	if not front.can_pay(cost):
		return
	var score := value - cost * 2 - front.extra_cost(cost) * 9
	if score > best_score:
		best_score = score
		best = action


func choose_enemy_action() -> Dictionary:
	best = {}
	best_score = 0
	allies = front.army(1)
	enemies = front.army(0)
	var castle = front.castles[0]
	for origin in allies:
		if front.can_strike(origin,castle):
			var power := front.strike_power(origin.unit,castle)
			if power >= castle.hp:
				return {"origin":origin,"cell":castle}
			var score := 24 + power * 2
			if front.orders.active(1,front.Orders.SACRIFICE):
				score -= 16 + (32 + origin.unit.stats.attack if origin.unit.hp <= 8 else 0)
			consider({"origin":origin,"cell":castle},score,front.attack_price(true,origin))
		for target in enemies:
			if front.can_strike(origin,target):
				var cost := front.attack_price(false,origin)
				consider({"origin":origin,"cell":target},strike_value(origin,target),cost-front._front_targeting.strike_captures(origin,target))
		for ally in allies:
			if front.can_pray(origin,ally):
				var gain := mini(front.healing(T.PRAYER_HEAL),ally.unit.stats.max_hp-ally.unit.hp)
				consider({"origin":origin,"cell":ally},gain*3,T.PRAYER_COST)
		for dest in front.slots:
			if front.can_step(origin,dest):
				consider({"origin":origin,"cell":dest}, move_value(origin,dest,front.step_price(origin)), front.step_price(origin))

	var seen := {}
	for index in front.red.hand.size():
		var kind: int = front.red.hand[index]
		if seen.has(kind):
			continue
		seen[kind] = true
		for cell in front.slots:
			if front.card_target(kind,cell):
				evaluate_card(index,kind,cell)
	if front.can_draw(front.red):
		consider({"draw":true}, 14 if front.red.hand.size() < 2 else 10, front.supply_price())
	return best


func damage_value(unit, power: int, pierce := false) -> int:
	var loss: int = power if pierce else unit.incoming(power)
	var value := mini(loss,unit.hp) * 2
	if loss >= unit.hp:
		value += 32 + unit.stats.attack
	elif pierce:
		value += unit.shield
	else:
		value += unit.shield - unit.shield_after(power)
	if unit.boon == T.BLESS:
		value += 12
	return value


func threatens_castle(cell) -> bool:
	return cell.unit.frozen == 0 and front._front_targeting.in_reach(cell,6-front.coords(cell).x)


func strike_value(origin,target) -> int:
	var unit = origin.unit
	var power := front.strike_power(unit,target)
	var value := 12 + damage_value(target.unit,power,unit.breaks_shield())
	if threatens_castle(target):
		value += 20
	if front.can_counter(target,origin):
		value -= damage_value(unit,front.counter_power(origin,target))
	if unit.boon == T.VOLLEY:
		for other in front.splash_targets(target):
			value += damage_value(other.unit,front.tactics.volley_damage)
	if unit.lightning_attack:
		value += front.lightning_gain(unit)*2
	return value


func distance(a,b) -> int:
	return front._front_targeting.distance(a,b)


func move_value(origin,dest,cost: int) -> int:
	var targeting = front._front_targeting
	var progress := front.coords(origin).x - front.coords(dest).x
	var value := 0 if origin.unit.stats == front.Rules.PORTER else progress * 14
	var can_attack := front.ready_unit(origin) and not front.spent_attack.has(origin.unit) and front.can_pay(cost)
	var siege: bool = targeting.in_reach(origin,front.coords(dest).x+1)
	if siege and can_attack and front.strike_power(origin.unit,front.castles[0],dest) >= front.castles[0].hp:
		return 10000
	if targeting.in_reach(origin,front.coords(origin).x+1):
		value -= 30 if not siege else maxi(0,progress*14)
	var opportunity := 0
	for enemy in enemies:
		var d := distance(dest,enemy)
		var exposed: bool = enemy.unit.frozen == 0 and targeting.in_reach(enemy,d,false)
		if exposed:
			value -= 9
		elif front.can_counter(enemy,origin):
			value += 8
		if targeting.in_reach(origin,d) and not targeting.in_reach(origin,distance(origin,enemy)):
			var bonus := 18 if can_attack else 6
			if threatens_castle(enemy):
				bonus += 25
			opportunity = maxi(opportunity,bonus)
	return value + opportunity


func deployment_value(kind: int,cell) -> int:
	var pos := front.coords(cell)
	var value := 24 if allies.is_empty() else 16
	value += front.recruit_shield()
	if front.orders.active(1,front.Orders.CONSCRIPT):
		value -= 8
	if front.orders.active(1,front.Orders.REGROUP) or front.orders.active(1,front.Orders.DRUM):
		value += 5
	if pos.x == (5 if kind == 1 or front.types[kind] in [front.Rules.PRIEST,front.Rules.PORTER] else 4):
		value += 5
	for ally in allies:
		if front.coords(ally).y == pos.y:
			value -= 5
	for enemy in enemies:
		if front.coords(enemy).y == pos.y:
			value += 9 if threatens_castle(enemy) else 3
		if enemy.unit.frozen == 0 and front._front_targeting.in_reach(enemy,distance(enemy,cell)):
			value -= 7
	return value


func evaluate_card(index: int,kind: int,cell) -> void:
	var spell := front.types[kind] as Spell
	var cost := front.target_cost(kind,cell)
	var action := {"card":index,"cell":cell}
	if front.uses_attachment_or_command(kind,cell):
		var effect := front.effect_of(kind)
		if effect == T.TRANSFER:
			if front.balance < T.MOMENTUM_CAP:
				consider(action,14 if cell.unit.stats == front.Rules.PORTER else 9,cost-T.TRANSFER_GAIN)
		elif effect == T.DASH:
			for dest in front.dash_cells(cell):
				consider({"card":index,"cell":cell,"landing":dest},move_value(cell,dest,cost)-5,cost)
		else:
			consider(action,command_value(effect,cell,cost),cost-front._front_targeting.spell_captures(kind,cell))
	elif not spell:
		consider(action,deployment_value(kind,cell),cost)
	elif spell.effect == Spell.Effect.WIND:
		for dest in front.landing_cells(kind,cell):
			var gain := 0
			for ally in allies:
				if front.can_counter(cell,ally) and not front._front_targeting.in_reach(cell,distance(dest,ally),false):
					gain += 12
				if front.ready_unit(ally) and not front.spent_attack.has(ally.unit) and front._front_targeting.in_reach(ally,distance(dest,ally)) and not front.can_strike(ally,cell):
					gain += 18
			consider({"card":index,"cell":cell,"landing":dest},gain,cost)
	else:
		consider(action,spell_value(spell,cell),cost-front._front_targeting.spell_captures(kind,cell))


func spell_value(spell: Spell,cell) -> int:
	var value := 0
	var cells := front.affected_slots(spell,cell)
	var priority = front.aid_target(spell,cells)
	for target in cells:
		var unit = target.unit
		if not unit:
			continue
		if spell.heals():
			if spell.accepts(target,1):
				value += 2 * mini(front.healing(spell.power,target == priority),unit.stats.max_hp-unit.hp) + front.overflow(spell,unit)
		elif spell.effect == Spell.Effect.HOLY_SHIELD:
			value += protection_value(target)
		elif spell.effect == Spell.Effect.FROST:
			if unit.frozen < spell.power:
				value += unit.stats.attack + (35 if threatens_castle(target) else 5)
		else:
			value += damage_value(unit,spell.damage_to(unit))
			if threatens_castle(target):
				value += 20
	return value


func protection_value(cell) -> int:
	var value := 0
	for enemy in enemies:
		if front.can_counter(enemy,cell):
			value = maxi(value,30 if cell.unit.incoming(enemy.unit.stats.attack) >= cell.unit.hp else 14)
	return value


func command_value(effect: int,cell,cost: int) -> int:
	var unit = cell.unit
	match effect:
		T.JUDGMENT:
			return damage_value(unit,unit.shield,true)
		T.WOUND:
			return 12 if unit.hp < unit.stats.max_hp else 6
		T.CLEANSE:
			return 30 if unit.frozen or unit.rooted else 14
		T.SEAL:
			return 7
		T.GUARD,T.ICE_ARMOR:
			return mini(protection_value(cell),unit.shield_gain(front.shield_amount(T.GUARD_SHIELD))*3)
	if not front.can_pay(cost):
		return 0
	if effect == T.SUPPORT and front.ready_unit(cell) and not front.spent_attack.has(unit):
		var extended := front._front_targeting.reach(cell.card_kind,true)
		var castle_distance := front.coords(cell).x+1
		if castle_distance == extended.y and not front.can_strike(cell,front.castles[0]):
			return 10000 if front.strike_power(unit,front.castles[0]) >= front.castles[0].hp else 45
		for enemy in enemies:
			if distance(cell,enemy) == extended.y and not front.can_strike(cell,enemy):
				return 12 + damage_value(enemy.unit,front.strike_power(unit,enemy),unit.breaks_shield())
	if effect == T.LIGHTNING:
		if front.can_strike(cell,front.castles[0]) and front.strike_power(unit,front.castles[0])+T.LIGHTNING_BONUS >= front.castles[0].hp:
			return 10000
		return 24 if front._front_targeting.mobile(cell) or enemies.any(func(enemy): return front.can_strike(cell,enemy)) else 8
	if effect == T.FIRE and front.can_strike(cell,front.castles[0]):
		return 10000 if unit.stats.attack + front.tactics.fire_damage >= front.castles[0].hp else 55
	var value := 0
	for target in enemies:
		if not front.can_strike(cell,target):
			continue
		var defender = target.unit
		var power: int = unit.stats.attack
		var base := strike_value(cell,target)
		var gain := 0
		match effect:
			T.FIRE,T.GUST:
				if effect == T.GUST and front.retreat_cell(target):
					continue
				var bonus := T.WALL_BONUS
				if effect == T.FIRE:
					bonus = front.tactics.fire_damage
				gain = damage_value(defender,power+bonus,unit.breaks_shield()) - damage_value(defender,power,unit.breaks_shield())
			T.SUNDER:
				if not unit.breaks_shield():
					gain = damage_value(defender,power,true) - damage_value(defender,power)
			T.VOLLEY:
				for other in front.splash_targets(target):
					gain += damage_value(other.unit,front.tactics.volley_damage)
			T.PIN:
				if not defender.rooted and defender.incoming(power) < defender.hp:
					gain = 14 if defender.stats == front.Rules.CAVALRY else 8
			T.ICE:
				if defender.frozen == 0 and defender.incoming(power) < defender.hp:
					gain = 12
		if gain > 0:
			value = maxi(value,base+gain-6)
	return value
