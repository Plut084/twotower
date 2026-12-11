extends "res://scripts/battle/battlefield.gd"

signal menu_requested
signal catalog_requested
const Tactics = preload("res://scripts/cards/tactics.gd")
@export_group("指令与附着")
@export var tactics: Tactics = Tactics.new()
const Orders = preload("res://scripts/front/front_orders.gd")
@export var orders_enabled := true
@onready var orders := Orders.new()
var aid_attachment := false
var dash_origin

var show_details := true

@export_group("战势")
@export_range(1,5) var opening := 2
@export_range(1,5) var minimum := 2
@export_range(1,5) var pass_value := 2
@export_range(1,5) var strike_cost := 1
@export_range(1,5) var step_cost := 1
@onready var banner = $HUD/ActionBanner
var marked_cell
var mark_progress := 0.0
var handing_over := false

@onready var gauge = $HUD/Momentum
@onready var overlay = $PixelField/Indicators
@onready var motion = $HUD/CardMotion
var side := 0
var balance := 2
var spent_attack := {}
var newly_deployed := {}
var forecast: Label
var resolving_cost := 0
var resolving_siege := false
var aim = null
@onready var details: Panel = $HUD/Details
@onready var result: ColorRect = $HUD/Result
var result_title: Label
var result_body: Label
var focus_card := -1

@onready var _actions := preload("res://scripts/front/front_actions.gd").new(self)
var _front_hud := preload("res://scripts/front/front_hud.gd").new(self)
var _front_preview := preload("res://scripts/front/front_preview.gd").new(self)
var _front_targeting := preload("res://scripts/front/front_targeting.gd").new(self)
var _front_input := preload("res://scripts/front/front_input.gd").new(self)
var _front_opponent := preload("res://scripts/front/front_opponent.gd").new(self)


func prepare_front_deck() -> void:
	const WIND = preload("res://resources/spells/crosswind.tres")
	if WIND not in rules.spells:
		var front_spells := rules.spells.duplicate()
		rules = rules.duplicate()
		rules.spells = front_spells
		rules.spells.append(WIND)
	rules.axeman_count = 1


func _ready() -> void:
	prepare_front_deck()
	add_child(_actions)
	super._ready()


func coordinate(cell) -> String:
	return _front_preview.coordinate(cell)


func unit_summary(cell) -> String:
	return _front_preview.unit_summary(cell)


func update_aim(cell, castle_hover: bool) -> void:
	_front_preview.update_aim(cell, castle_hover)


func build_hud() -> void:
	_front_hud.build_hud()
	$HUD.add_child(orders)
	orders.build(self)


func decorate(button: Button, primary := false) -> void:
	_front_hud.decorate(button, primary)


func replay() -> void:
	reset_match()


func inspect_piece(index: int, cell) -> void:
	_front_hud.inspect_piece(index, cell)


func range_text(kind: int) -> String:
	return _front_targeting.range_text(kind)


func begin_round() -> void:
	orders.reset()
	motion.reset()
	resolving_cost = 0
	resolving_siege = false
	clear_selection()
	swaps.clear()
	moved.clear()
	spent_attack.clear()
	newly_deployed.clear()
	side = 0
	balance = opening
	for player in players:
		player.draw_cards(mini(rules.opening_hand,rules.hand_limit))
	stage = Stage.EXCHANGE if rules.allow_mulligan else Stage.PLAN
	status.text = "选择要换掉的牌，或直接保留全部" if stage == Stage.EXCHANGE else "选择手牌或场上的蓝方士兵"
	refresh_ui()
	animate_draw(0)


func confirm() -> void:
	if stage == Stage.EXCHANGE:
		for i in swaps.size():
			var index := swaps[i]
			motion.return_card(make_card_face(blue.hand[index]), cards[index].position + cards[index].size/2, i)
		super.confirm()
		status.text = "空格部署 · 士兵卡拖向友军下令 · 法术卡拖向友军附着"
	elif stage == Stage.PLAN:
		change_side(pass_value)
	elif stage == Stage.END:
		reset_match()


func animate_draw(first: int) -> void:
	_front_hud.animate_draw(first)

# 从当前行动方的角度计算。负数表示换手后的对方战势，零仍归当前方。


func after_cost(cost: int, lethal := false) -> int:
	var left := balance - cost
	if lethal:
		return maxi(0, left)
	return left if left >= 0 else -maxi(minimum, -left)


func step_price() -> int:
	return orders.price(step_cost,side,Orders.MOVE)


func supply_price() -> int:
	return orders.price(clampi(rules.supply_cost, 1, 5),side,Orders.SUPPLY)


func cost_of(kind: int) -> int:
	return orders.price(clampi(types[kind].cost,1,5),side,direct_order(kind))


func direct_order(kind:int) -> int:
	return Orders.CAST if types[kind] is Spell else Orders.RECRUIT


func card_enabled(kind: int) -> bool:
	if effect_of(kind) == Tactics.WOUND and army(side).any(func(c): return c.unit.boon == Tactics.NONE):
		return true
	return slots.any(func(cell): return card_target(kind,cell))


func army(team: int) -> Array:
	return _front_targeting.army(team)


func coords(slot) -> Vector2i:
	return _front_targeting.coords(slot)


func ready_unit(cell) -> bool:
	return _front_targeting.ready_unit(cell)


func can_counter(defender, attacker) -> bool:
	return _front_targeting.can_counter(defender, attacker)


func strike_power(unit) -> int:
	return _front_targeting.strike_power(unit)


func counter_power(origin, target) -> int:
	return _front_targeting.counter_power(origin, target)


func splash_targets(target) -> Array:
	return _front_targeting.splash_targets(target)


func combat_preview(origin, target) -> String:
	return _front_preview.combat_preview(origin, target)


func can_strike(origin, target) -> bool:
	return _front_targeting.can_strike(origin, target)


func can_step(origin, cell) -> bool:
	return _front_targeting.can_step(origin, cell)


func clear_selection() -> void:
	dash_origin = null
	aid_attachment = false
	super.clear_selection()


func effect_of(kind: int) -> int:
	return _front_targeting.effect_of(kind)


func friendly_use(kind: int, cell) -> bool:
	return _front_targeting.friendly_use(kind, cell)


func friendly_cost(kind: int) -> int:
	return orders.price(_front_targeting.friendly_cost(kind),side,Orders.COMMAND)


func target_cost(kind: int, cell) -> int:
	return _front_targeting.target_cost(kind, cell)


func landing_cells(kind: int, origin) -> Array:
	var spell := types[kind] as Spell
	if spell and spell.effect == Effect.WIND:
		return slots.filter(func(cell): return not cell.unit and coords(cell).x == coords(origin).x and absi(coords(cell).y - coords(origin).y) == 1)
	return dash_cells(origin)


func dash_cells(origin) -> Array:
	return _front_targeting.dash_cells(origin)


func card_hint(kind: int) -> String:
	return _front_preview.card_hint(kind)


func card_target(kind:int, cell) -> bool:
	return _front_targeting.card_target(kind, cell)


func retreat_cell(target):
	var pos := coords(target) + Vector2i.RIGHT * (1 if target.unit.team == 1 else -1)
	for cell in slots:
		if coords(cell) == pos:
			return cell
	return null


func affected_slots(spell: Spell, slot) -> Array:
	if spell.effect != Effect.RAIN:
		return super.affected_slots(spell,slot)
	return super.affected_slots(spell,slot).filter(func(cell): return cell.unit and cell.unit.team != side)


func valid_destination(cell) -> bool:
	return _front_targeting.valid_destination(cell)


func refresh_ui() -> void:
	_front_hud.refresh_ui()


func draw_indicators() -> void:
	_front_preview.draw_indicators()


func can_draw(player) -> bool:
	return player.hand.size() < rules.hand_limit and (not player.deck.is_empty() or (rules.recycle and not player.discard.is_empty()))


func buy_card() -> void:
	if stage != Stage.PLAN:
		return
	await draw_for_momentum()


func draw_for_momentum() -> void:
	var player = players[side]
	if not can_draw(player):
		return
	clear_selection()
	stage = Stage.BATTLE
	resolving_cost = supply_price()
	orders.consume(side,Orders.SUPPLY)
	var first: int = player.hand.size()
	player.draw_cards(1)
	refresh_ui()
	status.text = "%s抽取 1 张牌" % ("蓝方" if side == 0 else "红方")
	if side == 0:
		var wait_time: float = motion.duration + motion.deal_delay
		animate_draw(first)
		await get_tree().create_timer(wait_time + 0.06, false).timeout
	else:
		await banner.present(side, "红方抽牌   ·   消耗 %d 战势" % resolving_cost, 0.72).finished
	commit(resolving_cost)


func commit(cost: int) -> void:
	clear_selection()
	resolving_cost = 0
	resolving_siege = false
	var lethal: bool = castles[1-side].hp <= 0
	var outcome := after_cost(cost, lethal)
	if outcome < 0:
		change_side(-outcome)
		return
	balance = outcome
	if lethal:
		stage = Stage.END
		status.text = "蓝方获胜" if side == 0 else "红方获胜"
	else:
		stage = Stage.PLAN if side == 0 else Stage.BATTLE
		status.text = "战势归零，仍可行动一次" if balance == 0 else "选择手牌或士兵继续行动"
	refresh_ui()


func change_side(points: int) -> void:
	clear_selection()
	for cell in army(side):
		if cell.unit.boon_turns > 0:
			cell.unit.boon_turns -= 1
			if cell.unit.boon_turns == 0:
				cell.unit.set_boon(Tactics.NONE)
		if cell.unit.frozen > 0:
			cell.unit.frozen -= 1
			cell.unit.refresh()
	moved.clear()
	spent_attack.clear()
	newly_deployed.clear()
	side = 1-side
	balance = points
	if side == 0:
		round_number += 1
	stage = Stage.BATTLE
	handing_over = true
	var player = players[side]
	var refill: bool = player.hand.is_empty() and can_draw(player)
	if refill:
		player.draw_cards(1)
	var title := "%s获得行动权   ·   战势 %d" % ["蓝方" if side == 0 else "红方", balance]
	if refill:
		title += "   ·   空手补 1 张"
	refresh_ui()
	var seconds: float = banner.handover_seconds
	if refill and side == 0:
		seconds = maxf(seconds, motion.deal_delay + motion.duration + 0.06)
		animate_draw(0)
	await banner.present(side, title, seconds).finished
	if side == 0 and orders_enabled:
		orders.deal(self)
		await orders.finished
	handing_over = false
	stage = Stage.PLAN if side == 0 else Stage.BATTLE
	status.text = "蓝方行动 · 选择手牌或士兵" if side == 0 else "红方行动中"
	refresh_ui()
	if side == 1:
		enemy_turn()


func play_card(index:int, cell, landing_cell = null) -> void:
	await _actions.play_card(index, cell, landing_cell)


func order(origin, target) -> void:
	await _actions.order(origin, target)


func enemy_turn() -> void:
	while side == 1 and stage == Stage.BATTLE:
		await get_tree().create_timer(0.6, false).timeout
		var action := choose_enemy_action()
		if action.is_empty():
			change_side(pass_value)
		elif action.has("draw"):
			await draw_for_momentum()
		elif action.has("card"):
			aid_attachment = action.get("aid_attachment",false)
			await play_card(action.card,action.cell,action.get("landing"))
		else:
			await order(action.origin, action.cell)


func choose_enemy_action() -> Dictionary:
	return _front_opponent.choose_enemy_action()


func hand_hitbox(i: int) -> Rect2:
	return _front_input.hand_hitbox(i)


func _process(_delta: float) -> void:
	_front_input._process(_delta)


func update_forecast(point: Vector2, over_card: int, cell) -> void:
	_front_preview.update_forecast(point, over_card, cell)


func on_castle(point:Vector2) -> bool:
	return _front_input.on_castle(point)


func _input(event: InputEvent) -> void:
	_front_input._input(event)
