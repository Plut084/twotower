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
						if front.target_cost(k,origin) > front.balance or not front.card_target(k,origin):
							continue
						if action in [front.Tactics.FIRE,front.Tactics.ICE] or (action == front.Tactics.VOLLEY and not front.splash_targets(cell).is_empty()) or (action in [front.Tactics.GUARD,front.Tactics.SUPPORT,front.Tactics.BLESS] and front.can_counter(cell,origin)):
							return {"card":i,"cell":origin}
				return {"origin":origin,"cell":cell}
	for index in front.red.hand.size():
		var kind: int = front.red.hand[index]
		if front.types[kind] is Spell:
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
