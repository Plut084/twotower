extends Node

const Controller = preload("res://scripts/front/front.gd")
const Spell = preload("res://scripts/cards/spell.gd")
const Tactics = preload("res://scripts/cards/tactics.gd")
const CommandFusion = preload("res://scripts/presentation/command_fusion.gd")
const SpellCast = preload("res://scripts/presentation/spell_cast.gd")

const O = preload("res://scripts/front/front_orders.gd")
var front: Controller
var card_origin := Vector2.ZERO


func _init(scene: Controller) -> void:
	front = scene


func remember_card(index: int) -> void:
	# 刷新手牌之前保存实际出牌位置，兼容拖放和点选。
	if index >= 0 and index < front.cards.size():
		card_origin = front.cards[index].get_rect().get_center()
	else:
		card_origin = front.card_position(index) + front.motion.HALF


func present_card(kind: int, cell, title: String, direct_spell: bool) -> Tween:
	var spell := front.types[kind] as Spell
	var seconds: float = front.banner.windup_seconds
	var cue := front.create_tween().set_parallel()
	front.marked_cell = cell
	if direct_spell and spell.uses_square():
		front.marked_aid = spell
	var action := front.effect_of(kind) if cell.unit and not direct_spell else Tactics.NONE
	if direct_spell or (not spell and cell.unit):
		var local := front.side == front.local_team
		var source := card_origin if local else Vector2(1226 if front.side == 1 else 54, 48)
		var face := front.make_card_face(kind,true)
		face.get_node("Cost").text = str(front.resolving_cost)
		if direct_spell:
			var cast := SpellCast.new()
			cast.name = "SpellCast"
			front.motion.add_child(cast)
			cast.setup(face,source,front.affected_slots(spell,cell),Spell.TINTS[spell.effect],local)
			cue.tween_method(cast.advance,0.0,1.0,seconds)
			cue.tween_callback(cast.release).set_delay(seconds)
		else:
			var fusion := CommandFusion.new()
			fusion.name = "CommandFusion"
			front.motion.add_child(fusion)
			fusion.setup(face,source,cell.unit,Tactics.COLORS[action],local)
			seconds += 0.3
			cue.tween_method(fusion.advance,0.0,1.0,seconds)
			cue.tween_callback(fusion.absorb.bind(cell.unit)).set_delay(seconds)
	front.banner.present(front.side,title,seconds + (front.magic.cast_seconds if direct_spell else 0.54),false,action)
	cue.tween_method(func(t: float):
		front.mark_progress = t
		front.overlay.queue_redraw()
	, 0.0, 1.0, seconds)
	return cue


func clear_card_marker() -> void:
	front.marked_cell = null
	front.marked_aid = null
	front.overlay.queue_redraw()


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
	var action := front.effect_of(kind) if front.uses_attachment_or_command(kind,cell) else Tactics.NONE
	var spell := front.types[kind] as Spell
	var wind := spell != null and spell.effect == Spell.Effect.WIND and action == Tactics.NONE
	if action == Tactics.DASH or wind:
		if landing_cell == null and front.side == 0:
			front.dash_origin = cell
			front.refresh_ui()
			front.status.text = ("[shift]侧风  ·  选择上下相邻空格" if wind else Tactics.action_header(action) + "  ·  选择两格内可达空格") + "  ·  右键取消"
			return
		if not landing_cell in front.landing_cells(kind,cell):
			return
	if not front.net and front.side == front.local_team and (spell or action != Tactics.NONE):
		remember_card(index)
	player.hand.pop_at(index)
	front.resolving_cost = front.target_cost(kind,cell)
	if action != Tactics.NONE or spell:
		front.orders.consume(front.side,O.COMMAND if action != Tactics.NONE else O.CAST)
	front.stage = front.Stage.BATTLE
	front.clear_selection()
	front.refresh_ui()
	var is_spell := spell != null
	var title := "%s%s%s   ·   %s" % ["蓝方" if front.side == 0 else "红方", "施放" if is_spell else "部署", front.card_name(kind), front.coordinate(cell)]
	if action != Tactics.NONE:
		title = "%s%s  ·  %s  ·  %s" % ["蓝方" if front.side == 0 else "红方","附着" if is_spell else "指令",Tactics.TITLES[action],front.coordinate(cell)]
	if front.net:
		front.net.cue.rpc_id(front.net.guest,"card",front.slots.find(cell),kind,title,action == Tactics.NONE and is_spell,front.slots.find(landing_cell))
	await present_card(kind,cell,title,action == Tactics.NONE and is_spell).finished
	clear_card_marker()
	if action != Tactics.NONE:
		var point: Vector2 = cell.to_global(Vector2(22,17))
		front.get_node("PixelField/Effects").popup_action(point,action)
		if action == Tactics.JUDGMENT:
			var loss: int = cell.unit.shield
			cell.unit.strip_shields()
			if loss > 0:
				cell.unit.motion.hit()
				front.get_node("PixelField/Effects").popup(point + Vector2(0,24),"−%d" % loss,Tactics.COLORS[action],"damage")
				await front.apply_damage({cell.unit:loss})
		elif action == Tactics.DASH:
			var current = cell
			for dest in front._front_targeting.movement_path(cell,landing_cell,2):
				await move_piece(current,dest)
				current = dest
			landing_cell.unit.add_shield(front.shield_amount(Tactics.DASH_SHIELD))
			check_guard(landing_cell)
		else:
			if action == Tactics.CLEANSE:
				cell.unit.cleanse()
			elif action == Tactics.WOUND:
				cell.unit.healing_blocked = true
				cell.unit.refresh()
			elif action == Tactics.SEAL:
				cell.unit.sealed = true
				cell.unit.refresh()
			elif action == Tactics.GUARD:
				cell.unit.add_shield(front.shield_amount(Tactics.GUARD_SHIELD))
			else:
				cell.unit.set_boon(action)
				if action == Tactics.ICE_ARMOR:
					cell.unit.add_shield(front.shield_amount(Tactics.ARMOR_SHIELD))
			if is_spell:
				cell.unit.motion.imbue(Tactics.COLORS[action])
			await front.get_tree().create_timer(0.5, false).timeout
		player.discard.append(kind)
		# 士兵卡已在目标处消融，不再从其身上飞出一张弃牌。
		if is_spell:
			front.card_discarded.emit(front.side,kind,point)
	elif wind:
		front.magic.play(spell,[cell],front.side,landing_cell)
		await front.magic.impacted
		await move_piece(cell,landing_cell,true)
		if front.magic.active:
			await front.magic.completed
		player.discard.append(kind)
		front.card_discarded.emit(front.side,kind,landing_cell.to_global(Vector2(22,17)))
	elif front.types[kind] is Spell:
		await front.cast_spell(kind,cell)
		await front.get_tree().create_timer(0.22, false).timeout
	else:
		front.deploy(cell,kind)
		# 新兵始终不能攻击。值只标记是否获准立即行军。
		front.newly_deployed[cell.unit] = front.orders.active(front.side,O.DRUM)
		if front.orders.active(front.side,O.CONSCRIPT):
			cell.unit.hp -= 8
		cell.unit.add_shield(front.recruit_shield())
		if front.orders.active(front.side,O.REGROUP) and front.can_draw(player):
			player.draw_cards(1)
		front.orders.consume(front.side,O.RECRUIT)
		front.overlay.queue_redraw()
		cell.unit.motion.land()
		await cell.unit.motion.action.finished
	front.commit(front.resolving_cost)


func break_shields_before_strike(attacker, defender) -> void:
	if attacker.breaks_shield() and defender.shielded():
		defender.strip_shields()
		var point: Vector2 = defender.to_global(Vector2(0,-9))
		front.get_node("PixelField/Effects").popup_action(point + Vector2(0,24),Tactics.SUNDER,"破盾")


func order(origin, target) -> void:
	if target != front.castles[1-front.side] and front.can_pray(origin,target):
		front.spent_attack[origin.unit] = false
		front.resolving_cost = Tactics.PRAYER_COST
		front.stage = front.Stage.BATTLE
		front.clear_selection()
		front.refresh_ui()
		var gain := mini(front.healing(Tactics.PRAYER_HEAL),target.unit.stats.max_hp-target.unit.hp)
		front.banner.present(front.side,"牧师祈愈 · " + front.coordinate(target),0.65)
		if front.net:
			front.net.cue.rpc_id(front.net.guest,"pray",front.slots.find(origin),front.slots.find(target),"牧师祈愈",false)
		front.magic.play(preload("res://resources/spells/holy_light.tres"),[target],front.side,null,origin.unit)
		await front.magic.impacted
		front.orders.consume(front.side,O.HEAL)
		target.unit.hp += gain
		target.unit.refresh()
		front.get_node("PixelField/Effects").popup(target.unit.to_global(Vector2(0,-9)),"+%d" % gain,Color("#9effb9"),"heal")
		await front.magic.completed
		front.commit(Tactics.PRAYER_COST)
		return
	var attacking := front.can_strike(origin,target)
	if not attacking and (target == front.castles[1-front.side] or not front.can_step(origin, target)):
		return
	var unit = origin.unit
	var siege: bool = target == front.castles[1-front.side]
	front.resolving_cost = front.attack_price(siege,origin) if attacking else front.step_price(origin)
	var power := front.strike_power(unit,target) if attacking else 0
	front.resolving_siege = siege and target.hp <= power
	front.stage = front.Stage.BATTLE
	front.clear_selection()
	front.refresh_ui()
	if attacking:
		var sacrifice := siege and front.orders.active(front.side,O.SACRIFICE)
		var defender = target if siege else target.unit
		var point: Vector2 = defender.to_global(Vector2(0,196) if siege else Vector2(0,-9))
		var gust: bool = not siege and unit.boon == Tactics.GUST
		var landing = front.retreat_cell(target) if gust else null
		var damage := {defender:power}
		var counter := not siege and front.can_counter(target, origin)
		if not siege:
			front.status.text = front.combat_preview(origin, target)
			break_shields_before_strike(unit,defender)
		var attack_boon: int = Tactics.NONE if unit.boon == Tactics.LIGHTNING and not unit.lightning_attack else unit.boon
		if unit.lightning_attack:
			activate_lightning(unit,true)
		if counter:
			damage[unit] = front.counter_power(origin, target)
			front.orders.consume(defender.team,O.COUNTER)
		front.orders.consume(front.side,O.SIEGE if siege else O.ATTACK,front._front_targeting.attack_distance(origin,target) >= 2)
		front.spent_attack[unit] = true
		if front.net:
			front.net.cue.rpc_id(front.net.guest,"strike",front.slots.find(origin),front.slots.find(target),"攻城" if siege else "攻击",counter)
		await front.get_node("PixelField/Effects").play(unit,defender,power,counter,damage.get(unit,0),attack_boon)
		if not siege and defender.boon == Tactics.ICE_ARMOR:
			defender.set_boon(Tactics.NONE)
			unit.frozen = maxi(1,unit.frozen)
			unit.frozen_during_attack = true
			unit.refresh()
			front.get_node("PixelField/Effects").popup_action(unit.to_global(Vector2(0,10)),Tactics.ICE_ARMOR,"冰甲冻结")
		if not siege and unit.boon == Tactics.VOLLEY:
			for other in front.splash_targets(target):
				damage[other.unit] = front.tactics.volley_damage
				var actual: int = other.unit.incoming(front.tactics.volley_damage)
				other.unit.motion.hit(actual == 0)
				front.get_node("PixelField/Effects").popup_action(other.unit.to_global(Vector2(0,-9)),Tactics.VOLLEY,"抵挡" if actual == 0 else "齐射 -%d" % actual)
		if not siege and unit.boon == Tactics.ICE:
			defender.frozen = maxi(defender.frozen,front.tactics.freeze_duration)
			defender.refresh()
			front.get_node("PixelField/Effects").popup_action(point+Vector2(0,30),Tactics.ICE,"冻结")
		if not siege and unit.boon == Tactics.PIN:
			defender.rooted = true
			defender.refresh()
			front.get_node("PixelField/Effects").popup_action(point+Vector2(0,24),Tactics.PIN,"定身")
		var thaw_target = defender if not siege and unit.boon == Tactics.FIRE else null
		# 攻击触发类效果在出手时消耗，不检查是否破盾、溅射或击退成功。
		if unit.boon in Tactics.ATTACK_BOONS:
			unit.set_boon(Tactics.NONE)
		await front.apply_damage(damage,false,thaw_target)
		if sacrifice:
			front.get_node("PixelField/Effects").popup(unit.to_global(Vector2(0,-9)),"−8",front.GOLD,"hp")
			await front.apply_damage({unit:8},true)
		if gust and target.unit and landing and not landing.unit:
			await move_piece(target,landing,true)
		front.commit(front.resolving_cost)
	else:
		var path := front._front_targeting.step_path(origin,target)
		if unit.shield > 0 and front.orders.active(front.side,O.HEAVY):
			unit.add_shield(front.shield_amount(5))
		front.orders.consume(front.side,O.MOVE,unit.shield > 0)
		if unit.lightning_move:
			activate_lightning(unit,false)
		front.moved[unit] = true
		for dest in path:
			await move_piece(origin,dest)
			origin = dest
		check_guard(target)
		front.commit(front.resolving_cost)


func activate_lightning(unit, attack: bool) -> void:
	var gain := front.lightning_gain(unit)
	unit.trigger_lightning(attack,gain)
	var text := "[shield]+%d" % gain if gain else "雷霆"
	front.get_node("PixelField/Effects").popup_action(unit.to_global(Vector2(0,-32)),Tactics.LIGHTNING,text)


func check_guard(cell) -> void:
	if front._front_targeting.guarded(cell,cell.unit.team):
		cell.unit.rooted = true
		cell.unit.refresh()
		front.get_node("PixelField/Effects").popup(cell.to_global(Vector2(0,-9)),"止步",front.GOLD,"root")


func move_piece(origin,target,forced := false) -> void:
	if front.net and front.local_team == 0:
		front.net.cue.rpc_id(front.net.guest,"move",front.slots.find(origin),front.slots.find(target),"移动",forced)
	var unit = origin.unit
	target.unit = unit
	target.card_kind = origin.card_kind
	unit.reparent(target,true)
	origin.unit = null
	origin.card_kind = -1
	origin.queue_redraw()
	target.queue_redraw()
	unit.motion.travel(Vector2(22,27),0.4,forced)
	await unit.motion.action.finished
