extends RefCounted

const Controller = preload("res://scripts/battle/battlefield.gd")
const Spell = preload("res://scripts/cards/spell.gd")

var battle: Controller


func _init(scene: Controller) -> void:
	battle = scene


func plan_enemy() -> void:
	# 只读取上回合留下的单位，提交后再扣费和亮牌。
	var free := battle.slots.slice(9).filter(func(slot): return slot.unit == null)
	free.shuffle()
	var budget: int = battle.red.ap
	var indices := range(battle.red.hand.size())
	indices.shuffle()
	for i in indices:
		var kind: int = battle.red.hand[i]
		if battle.types[kind].cost > budget:
			continue
		if battle.types[kind] is Spell:
			var target = enemy_spell_target(battle.types[kind])
			if target:
				battle.queue_cast(1, kind, target)
				budget -= battle.types[kind].cost
			continue
		if free.is_empty():
			continue
		var best = free[0]
		for slot in free:
			if priority(slot, kind) > priority(best, kind):
				best = slot
		battle.enemy_plan[best] = kind
		free.erase(best)
		budget -= battle.types[kind].cost


func priority(slot, kind: int) -> int:
	var row: int = slot.get_index() / 3
	var score := 0
	for other in battle.slots:
		if other.get_index() / 3 != row:
			continue
		if other.team == 0 and other.unit:
			score += 2
		if other.team == 1 and (other.unit or battle.enemy_plan.has(other)):
			score -= 5
	var ideal := 2 if kind == 1 else 0
	return score - absi(slot.get_index() % 3 - ideal)


func enemy_spell_target(spell: Spell):
	var best = null
	var score := 0
	for slot in battle.slots:
		if not battle.legal_cast(spell,slot,1) or (not slot.unit and spell.effect != battle.Effect.FIELD_AID):
			continue
		var value: int
		match spell.effect:
			battle.Effect.HEAL:
				value = slot.unit.stats.max_hp - slot.unit.hp
			battle.Effect.FIRE:
				value = 10000 - slot.unit.hp
			battle.Effect.FROST:
				value = slot.unit.stats.attack
			battle.Effect.RAIN:
				value = battle.affected_slots(spell, slot).filter(func(cell): return cell.unit != null).size()
			battle.Effect.THUNDER, battle.Effect.FIELD_AID, battle.Effect.SHATTER:
				for cell in battle.affected_slots(spell, slot):
					if spell.heals():
						if not spell.accepts(cell,1):
							continue
						value += mini(spell.power, cell.unit.stats.max_hp - cell.unit.hp)
					else:
						var damage: int = cell.unit.incoming(spell.damage_to(cell.unit))
						value += mini(cell.unit.hp, damage)
						if damage >= cell.unit.hp:
							value += 10
		if value > score:
			best = slot
			score = value
	return best
