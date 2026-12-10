extends Node

const Controller = preload("res://scripts/front/front.gd")
const Spell = preload("res://scripts/cards/spell.gd")
const Tactics = preload("res://scripts/cards/tactics.gd")

var front: Controller


func _init(scene: Controller) -> void:
	front = scene


func play_card(index:int, cell, landing_cell = null) -> void:
	var player = front.players[front.side]
	if index < 0 or index >= player.hand.size():
		return
	var kind: int = player.hand[index]
	if front.dash_origin:
		landing_cell = cell
		cell = front.dash_origin
	if not front.card_target(kind,cell):
		return
	var action := front.effect_of(kind) if front.friendly_use(kind,cell) else Tactics.NONE
	if action == Tactics.DASH:
		if landing_cell == null and front.side == 0:
			front.dash_origin = cell
			front.refresh_ui()
			front.status.text = "突进  ·  选择相邻空格  ·  右键取消，不消耗战势"
			return
		if not landing_cell in front.dash_cells(cell):
			return
	player.hand.pop_at(index)
	front.resolving_cost = front.target_cost(kind,cell)
	front.stage = front.Stage.BATTLE
	front.clear_selection()
	front.refresh_ui()
	var is_spell := front.types[kind] is Spell
	var title := "%s%s%s   ·   %s" % ["蓝方" if front.side == 0 else "红方", "施放" if is_spell else "部署", front.card_name(kind), front.coordinate(cell)]
	if action != Tactics.NONE:
		title = "%s%s  ·  %s  ·  %s" % ["蓝方" if front.side == 0 else "红方","附着" if is_spell else "指令",Tactics.TITLES[action],front.coordinate(cell)]
	front.banner.present(front.side, title, front.banner.windup_seconds + (front.magic.cast_seconds if is_spell and action == Tactics.NONE else 0.54))
	front.marked_cell = cell
	var cue := front.create_tween()
	cue.tween_method(func(t: float):
		front.mark_progress = t
		front.overlay.queue_redraw()
	, 0.0, 1.0, front.banner.windup_seconds)
	await cue.finished
	front.marked_cell = null
	front.overlay.queue_redraw()
	if action != Tactics.NONE:
		var point: Vector2 = cell.to_global(Vector2(22,17))
		front.get_node("PixelField/Effects").popup(point,Tactics.TITLES[action],Tactics.COLORS[action])
		if action == Tactics.DASH:
			await move_piece(cell,landing_cell)
		else:
			cell.unit.set_boon(action)
			var glow := front.create_tween()
			glow.tween_property(cell.unit,"modulate",Color(Tactics.COLORS[action]*1.5,1.0),0.18)
			glow.tween_property(cell.unit,"modulate",Color.WHITE,0.32)
			await glow.finished
		player.discard.append(kind)
		front.card_discarded.emit(front.side,kind,point)
	elif front.types[kind] is Spell:
		front.queue_cast(front.side,kind,cell)
		await front.resolve_spells()
		await front.get_tree().create_timer(0.22, false).timeout
	else:
		front.deploy(cell,kind)
		front.newly_deployed[cell.unit] = true
		front.overlay.queue_redraw()
		var landing := front.create_tween()
		cell.unit.position.y -= 13
		cell.unit.modulate.a = 0
		landing.tween_property(cell.unit,"position:y",27.0,0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		landing.parallel().tween_property(cell.unit,"modulate:a",1.0,0.25)
		landing.tween_interval(0.2)
		await landing.finished
	front.commit(front.resolving_cost)


func order(origin, target) -> void:
	var attacking := front.can_strike(origin,target)
	if not attacking and (target == front.castles[1-front.side] or not front.can_step(origin, target)):
		return
	var unit = origin.unit
	front.resolving_cost = front.strike_cost if attacking else front.step_cost
	var power := front.strike_power(unit)
	front.resolving_siege = target == front.castles[1-front.side] and target.hp <= power
	front.stage = front.Stage.BATTLE
	front.clear_selection()
	front.refresh_ui()
	if attacking:
		var siege: bool = target == front.castles[1-front.side]
		var defender = target if siege else target.unit
		var point: Vector2 = defender.to_global(Vector2(0,196) if siege else Vector2(0,-9))
		var damage := {defender:power}
		var counter := not siege and front.can_counter(target, origin)
		if not siege:
			front.status.text = front.combat_preview(origin, target)
		if counter:
			damage[unit] = front.counter_power(origin, target)
			defender.strike()
		front.spent_attack[unit] = true
		unit.strike()
		await front.get_node("PixelField/Effects").play(unit.to_global(Vector2(0,-9)),point,power,defender,unit if counter else null,damage.get(unit,0))
		if not siege and unit.boon == Tactics.VOLLEY:
			for other in front.splash_targets(target):
				damage[other.unit] = front.tactics.volley_damage
				other.unit.hit()
				front.get_node("PixelField/Effects").popup(other.unit.to_global(Vector2(0,-9)), "抵挡" if other.unit.shielded() else "齐射 -%d" % front.tactics.volley_damage, front.GOLD)
		if not siege and unit.boon == Tactics.ICE:
			defender.frozen = maxi(defender.frozen,front.tactics.freeze_duration)
			defender.refresh()
			front.get_node("PixelField/Effects").popup(point+Vector2(0,30),"冻结",Tactics.COLORS[Tactics.ICE])
		if unit.boon == Tactics.FIRE or (counter and unit.boon == Tactics.SUPPORT) or (not siege and unit.boon in [Tactics.ICE,Tactics.VOLLEY]):
			unit.set_boon(Tactics.NONE)
		await front.apply_damage(damage)
		front.commit(front.resolving_cost)
	else:
		front.moved[unit] = true
		await move_piece(origin,target)
		front.commit(front.resolving_cost)


func move_piece(origin,target) -> void:
	var unit = origin.unit
	target.unit = unit
	target.card_kind = origin.card_kind
	unit.reparent(target,true)
	origin.unit = null
	origin.card_kind = -1
	origin.queue_redraw()
	target.queue_redraw()
	await front.create_tween().tween_property(unit,"position",Vector2(22,27),0.4).set_trans(Tween.TRANS_SINE).finished
