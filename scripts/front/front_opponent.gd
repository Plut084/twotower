extends RefCounted

const Controller = preload("res://scripts/front/front.gd")
const Spell = preload("res://scripts/cards/spell.gd")

var front: Controller


func _init(scene: Controller) -> void:
	front = scene


func choose_enemy_action() -> Dictionary:
	for origin in front.army(1):
		for cell in [front.castles[0]] + front.army(0):
			if front.can_strike(origin,cell):
				if front.balance > 0 and origin.unit.boon == front.Tactics.NONE and cell != front.castles[0] and cell.unit.hp > origin.unit.stats.attack:
					for i in front.red.hand.size():
						var k: int = front.red.hand[i]
						var action := front.effect_of(k)
						if action == front.Tactics.WOUND and not cell.unit.healing_blocked and front.friendly_cost(k) <= front.balance:
							return {"card":i,"cell":origin,"aid_attachment":true}
						if front.target_cost(k,origin) > front.balance or not front.card_target(k,origin):
							continue
						if action == front.Tactics.GUST and not front.retreat_cell(cell):
							return {"card":i,"cell":origin}
						if action == front.Tactics.SUNDER and cell.unit.shielded() and not origin.unit.breaks_shield():
							return {"card":i,"cell":origin}
						if action in [front.Tactics.FIRE,front.Tactics.ICE] or (action == front.Tactics.VOLLEY and not front.splash_targets(cell).is_empty()) or (action in [front.Tactics.GUARD,front.Tactics.SUPPORT,front.Tactics.BLESS] and front.can_counter(cell,origin)):
							return {"card":i,"cell":origin}
				return {"origin":origin,"cell":cell}
	for index in front.red.hand.size():
		var kind: int = front.red.hand[index]
		var spell := front.types[kind] as Spell
		if spell:
			if spell.effect == Spell.Effect.WIND:
				for enemy in front.army(0):
					for landing in front.landing_cells(kind,enemy):
						return {"card":index,"cell":enemy,"landing":landing}
				continue
			if spell.effect == Spell.Effect.FIELD_AID or not spell.supports_attachment():
				var target = front._round_opponent.enemy_spell_target(spell)
				if target:
					return {"card":index,"cell":target}
				continue
			for cell in front.slots:
				if front.card_target(kind,cell) and not front.friendly_use(kind,cell):
					return {"card":index,"cell":cell}
	for origin in front.army(1):
		for cell in front.slots:
			if front.can_step(origin,cell) and front.coords(cell).x < front.coords(origin).x:
				return {"origin":origin,"cell":cell}
	for index in front.red.hand.size():
		var kind: int = front.red.hand[index]
		if front.types[kind] is Spell:
			continue
		for col in [4,5]:
			for cell in front.slots:
				if not cell.unit and front.coords(cell).x == col and front.card_target(kind,cell):
					return {"card":index,"cell":cell}
	for i in front.red.hand.size():
		var kind: int = front.red.hand[i]
		for ally in front.army(1):
			if not front.friendly_use(kind,ally) or not front.card_target(kind,ally):
				continue
			if kind == front.Tactics.DASH:
				for dest in front.dash_cells(ally):
					if front.coords(dest).x < front.coords(ally).x:
						return {"card":i,"cell":ally,"landing":dest}
			else:
				return {"card":i,"cell":ally}
	if front.can_draw(front.red):
		return {"draw":true}
	return {}
