extends Node2D

signal menu_requested
signal catalog_requested
signal card_pressed
signal match_starting
signal card_discarded(team: int, kind: int, point: Vector2)

const Spell = preload("res://scripts/cards/spell.gd")
const EffectText = preload("res://scripts/presentation/effect_text.gd")
const Effect = Spell.Effect
const NAMES := ["剑士", "弓手", "枪兵"]
const Stats = preload("res://scripts/cards/stats.gd")
const UNIT = preload("res://scenes/unit.tscn")
const SLOT_RECT := Rect2(0, 0, 44, 36)
@export_group("兵种属性")
@export var swordsman: Stats
@export var archer: Stats
@export var spearman: Stats

@onready var hud = $HUD
@onready var west_street = $WestStreet
@onready var effects = $PixelField/Effects
@onready var magic = $PixelField/SpellEffects
@onready var overlay = $PixelField/Indicators
# 阵位编号用于联机同步。先蓝后红，各方按行排列。
@onready var slots := $PixelField/BlueFormation.get_children() + $PixelField/RedFormation.get_children()
@onready var castles := [$PixelField/BlueCastle, $PixelField/RedCastle]
@onready var types := [swordsman, archer, spearman]
const Rules = preload("res://scripts/cards/battle_rules.gd")
@export_group("对局")
@export var rules: Rules
var net
var local_team := 0
var mine:
	get: return players[local_team]

func can_input() -> bool:
	if stage not in [Stage.EXCHANGE,Stage.PLAN]:
		return false
	return not net or (not net.locked and (stage == Stage.EXCHANGE or side == local_team))

var selected_deck: Array = []
var waiting_at_barracks := false

@onready var blue = $Players/BluePlayer
@onready var red = $Players/RedPlayer
@onready var players := [blue, red]

enum Stage { EXCHANGE, PLAN, BATTLE, END }
var stage := Stage.EXCHANGE
var round_number := 1
var selected := -1
var source = null
var highlighted = null
var swaps: Array[int] = []
var moved := {}
var cards: Array[Control] = []
var grabbed := -1
var press_point := Vector2.ZERO
var dragging := false
var advance: Button
var supply_button: Button
var restart: Button
var phase: Label
var status: EffectText
var energy: Label
var piles: Label
var opponent: Label
var castle_labels: Array[Label] = []
const PAPER := Color("#f4e3c4")
const MUTED := Color("#bfcde2")
const GOLD := Color("#dfb875")

const Tactics = preload("res://scripts/cards/tactics.gd")
@export_group("指令与附着")
@export var tactics: Tactics = Tactics.new()
const Orders = preload("res://scripts/front/orders/front_orders.gd")
@export var orders_enabled := true
@onready var orders := Orders.new()
var dash_origin

var show_details := true

@export_group("战势")
@export_range(1,5) var opening := 2
const OVERDRAFT_LIMIT := 3
var overdraft := 0
@export_range(1,5) var pass_value := 2
@export_range(1,5) var step_cost := 1
@onready var banner = $HUD/ActionBanner
var marked_cell
var marked_aid: Spell
var mark_progress := 0.0
var handing_over := false

@onready var gauge = $HUD/Momentum
@onready var motion = $HUD/CardMotion
var side := 0
var balance := 2
# 有记录即已用攻击次数。主动攻击和攻城记为 true，祈愈记为 false。
var spent_attack := {}
var newly_deployed := {}
var resolving_cost := 0
var resolving_gain := 0
var transport_gain := 0
var pending_transport := 0
var resolving_siege := false
var aim = null
@onready var details: Panel = $HUD/Details
@onready var result: ColorRect = $HUD/Result
var result_title: Label
var result_body: Label
var focus_card := -1

@onready var _actions := preload("res://scripts/front/front_actions.gd").new(self)
var _battle_hud := preload("res://scripts/battle/battle_hud.gd").new(self)
var _front_hud := preload("res://scripts/front/front_hud.gd").new(self)
var _front_preview := preload("res://scripts/front/front_preview.gd").new(self)
var _front_targeting := preload("res://scripts/front/front_targeting.gd").new(self)
var _front_input := preload("res://scripts/front/front_input.gd").new(self)
var _front_opponent := preload("res://scripts/front/front_opponent.gd").new(self)


func _ready() -> void:
	add_child(_actions)
	types.append_array(rules.spells)
	types.append_array(Rules.EXTRA_TROOPS)
	build_hud()
	if not waiting_at_barracks:
		reset_match()


func set_street_view(enabled: bool) -> void:
	hud.visible = not enabled
	$Landscape.visible = not enabled
	$PixelField.street_view = enabled
	$PixelField.queue_redraw()
	for castle in castles:
		castle.show_health = not enabled
		castle.queue_redraw()
		castle.process_mode = Node.PROCESS_MODE_ALWAYS if enabled else Node.PROCESS_MODE_INHERIT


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


func begin_match() -> void:
	orders.reset()
	motion.reset()
	resolving_cost = 0
	resolving_gain = 0
	transport_gain = 0
	pending_transport = 0
	resolving_siege = false
	clear_selection()
	swaps.clear()
	moved.clear()
	spent_attack.clear()
	newly_deployed.clear()
	side = 0
	balance = opening
	overdraft = 0
	gauge.reset(side)
	$HUD/SwordClash.play()
	if net and local_team == 1:
		return
	for player in players:
		player.draw_cards(mini(rules.opening_hand,rules.hand_limit))
	stage = Stage.EXCHANGE if rules.allow_mulligan else Stage.PLAN
	if stage == Stage.PLAN:
		draw_turn_card()
	status.text = "选择要换掉的牌，或直接保留全部" if stage == Stage.EXCHANGE else "选择手牌或场上的蓝方士兵"
	refresh_ui()
	animate_draw(0)


func confirm() -> void:
	if net:
		if can_input():
			net.submit("swap" if stage == Stage.EXCHANGE else "pass", swaps.duplicate())
		return
	if stage == Stage.EXCHANGE:
		for i in swaps.size():
			var index := swaps[i]
			motion.return_card(make_card_face(blue.hand[index]), cards[index].position + cards[index].size/2, i)
		var kept: int = blue.hand.size() - swaps.size()
		blue.exchange(swaps)
		swaps.clear()
		var drew := draw_turn_card()
		stage = Stage.PLAN
		refresh_ui()
		animate_draw(kept)
		var title := "第 %d 轮   ·   蓝方先行   ·   战势 %d" % [round_number, balance]
		if drew:
			title += "   ·   补 1 张"
		banner.present(0, title, 0.95, true)
		status.text = "空格部署   ·   拖到士兵身上   下令   友军附着   敌军附着"
	elif stage == Stage.PLAN:
		change_side(pass_value)
	elif stage == Stage.END:
		reset_match()


func animate_draw(first: int) -> void:
	_front_hud.animate_draw(first)

# 即时回费与消耗同时结算。已经使用的均衡之火只在行动权交接时恢复。
func extra_cost(cost: int, gain := 0) -> int:
	return maxi(0, cost - gain - balance)


func can_pay(cost: int, gain := 0) -> bool:
	return extra_cost(cost,gain) <= OVERDRAFT_LIMIT - overdraft


func after_cost(cost: int, gain := 0) -> int:
	var left := maxi(0,balance - cost + gain)
	return mini(Tactics.MOMENTUM_CAP,left) if gain > 0 else left


func lightning_gain(unit) -> int:
	if not unit.lightning_shield_ready():
		return 0
	return unit.shield_gain(shield_amount(Tactics.LIGHTNING_SHIELD))


func step_price(origin = null) -> int:
	if origin and origin.unit.lightning_move:
		return 0
	return orders.price(step_cost,side,Orders.MOVE,origin != null and origin.unit.shield > 0)


func attack_price(siege := false, _origin = null) -> int:
	return orders.price(0,side,Orders.SIEGE if siege else Orders.ATTACK)


func has_attacked(unit) -> bool:
	return spent_attack.get(unit,false)


func shield_amount(amount: int) -> int:
	return amount / 2 if orders.active(side,Orders.DECAY) else amount


func recruit_shield() -> int:
	return shield_amount((6 if orders.active(side,Orders.PREPARE) else 0) + (10 if orders.active(side,Orders.FORTIFY) else 0))


func healing(base: int, priority := true) -> int:
	return base + (5 if priority and orders.active(side,Orders.AID) else 0) + (3 if orders.active(side,Orders.SUN) else 0)


func aid_target(spell: Spell,cells: Array):
	if not spell.heals():
		return null
	var best = null
	var missing := 0
	for cell in cells:
		if spell.accepts(cell,side) and cell.unit.stats.max_hp-cell.unit.hp > missing:
			best = cell
			missing = cell.unit.stats.max_hp-cell.unit.hp
	return best


func overflow(spell: Spell,unit) -> int:
	return spell.overflow_shield(unit,healing(spell.power),orders.active(side,Orders.DECAY))


func supply_price() -> int:
	return orders.price(clampi(rules.supply_cost, 1, 5),side,Orders.SUPPLY)


func cost_of(kind: int) -> int:
	return orders.price(clampi(types[kind].cost,1,5),side,direct_order(kind))


func direct_order(kind:int) -> int:
	return Orders.CAST if types[kind] is Spell else Orders.RECRUIT


func card_enabled(kind: int) -> bool:
	return slots.any(func(cell): return card_target(kind,cell))


func army(team: int) -> Array:
	return _front_targeting.army(team)


func coords(slot) -> Vector2i:
	return _front_targeting.coords(slot)


func ready_unit(cell) -> bool:
	return _front_targeting.ready_unit(cell)


func can_counter(defender, attacker) -> bool:
	return _front_targeting.can_counter(defender, attacker)


func strike_power(unit,target,origin = null) -> int:
	return _front_targeting.strike_power(unit,target,origin)


func counter_power(origin, target) -> int:
	return _front_targeting.counter_power(origin, target)


func splash_targets(target) -> Array:
	return _front_targeting.splash_targets(target)


func combat_preview(origin, target) -> String:
	return _front_preview.combat_preview(origin, target)


func can_strike(origin, target) -> bool:
	return _front_targeting.can_strike(origin, target)


func can_pray(origin, cell) -> bool:
	return _front_targeting.can_pray(origin,cell)


func can_step(origin, cell) -> bool:
	return _front_targeting.can_step(origin, cell)


func clear_selection() -> void:
	dash_origin = null
	selected = -1
	source = null
	grabbed = -1
	dragging = false


func effect_of(kind: int) -> int:
	return _front_targeting.effect_of(kind)


func uses_attachment_or_command(kind: int, cell) -> bool:
	return _front_targeting.uses_attachment_or_command(kind, cell)


func attachment_or_command_cost(kind: int) -> int:
	return orders.price(_front_targeting.attachment_or_command_cost(kind),side,Orders.COMMAND)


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
		if coords(cell) == pos and not cell.unit:
			return cell
	return null


func aiming_aid() -> bool:
	var spell := selected_spell()
	return spell != null and spell.uses_square()


func square_area(spell: Spell, slot) -> Array:
	var corner := coords(slot).min(Vector2i(4,1))
	var square := aid_square(corner)
	if spell.heals() and corner.x == 2 and not square.any(func(cell): return coords(cell).x == 3 and spell.accepts(cell,side)):
		return aid_square(corner + Vector2i.LEFT)
	return square


func affected_slots(spell: Spell, slot) -> Array:
	if spell.uses_square():
		var square := square_area(spell,slot)
		return square if spell.heals() else square.filter(func(cell): return spell.accepts(cell,side))
	if spell.effect == Effect.RAIN:
		var start: int = slot.team * 9 + (slot.get_index() / 3) * 3
		return slots.slice(start,start + 3).filter(func(cell): return cell.unit and cell.unit.team != side)
	return [slot]


func aid_square(corner: Vector2i) -> Array:
	return slots.filter(func(cell):
		var offset := coords(cell) - corner
		return offset.x in [0,1] and offset.y in [0,1]
	)


func valid_destination(cell) -> bool:
	return _front_targeting.valid_destination(cell)


func refresh_ui() -> void:
	if net and local_team == 0 and net.publish_transition():
		return
	_front_hud.refresh_ui()


func draw_indicators() -> void:
	_front_preview.draw_indicators()


func can_draw(player) -> bool:
	return player.hand.size() < rules.hand_limit and (not player.deck.is_empty() or (rules.recycle and not player.discard.is_empty()))


func draw_turn_card() -> bool:
	var player = players[side]
	if not can_draw(player):
		return false
	player.draw_cards(1)
	return true


func buy_card() -> void:
	if net:
		if can_input() and stage == Stage.PLAN and can_draw(mine) and can_pay(supply_price()):
			net.submit("draw",[])
		return
	if stage != Stage.PLAN:
		return
	await draw_for_momentum()


func draw_for_momentum() -> void:
	var player = players[side]
	if not can_draw(player) or not can_pay(supply_price()):
		return
	clear_selection()
	stage = Stage.BATTLE
	resolving_cost = supply_price()
	orders.consume(side,Orders.SUPPLY)
	var first: int = player.hand.size()
	player.draw_cards(1)
	refresh_ui()
	if net:
		net.cue.rpc_id(net.guest,"draw",-1,-1,"抽取 1 张牌",false)
	status.text = "%s抽取 1 张牌" % ("蓝方" if side == 0 else "红方")
	if side == 0:
		var wait_time: float = motion.duration + motion.deal_delay
		animate_draw(first)
		await get_tree().create_timer(wait_time + 0.06, false).timeout
	else:
		await banner.present(side, "红方抽牌   ·   消耗 %d 战势" % resolving_cost, 0.72).finished
	commit(resolving_cost)


func commit(cost: int) -> void:
	if not can_pay(cost,resolving_gain):
		return
	clear_selection()
	resolving_cost = 0
	resolving_siege = false
	var lethal: bool = castles[1-side].hp <= 0
	overdraft += extra_cost(cost,resolving_gain)
	balance = after_cost(cost,resolving_gain)
	resolving_gain = 0
	if lethal:
		stage = Stage.END
		status.text = "蓝方获胜" if side == 0 else "红方获胜"
	else:
		stage = Stage.PLAN if net or side == 0 else Stage.BATTLE
		status.text = "战势归零，仍可行动" if balance == 0 else "选择手牌或士兵继续行动"
	refresh_ui()


const SupplySpark = preload("res://scripts/presentation/hud/supply_capture.gd")


func supply_spark(point: Vector2, points: int, delay := 0.0) -> SupplySpark:
	var spark := SupplySpark.new()
	gauge.add_child(spark)
	spark.launch(gauge.to_local(point),side,gauge.supply_point(side,points),delay)
	return spark


func show_capture(cell, gained: bool, points: int) -> void:
	var point: Vector2 = cell.to_global(Vector2(22,17))
	if not gained:
		effects.popup(point,"战势已满",GOLD,"momentum")
		return
	effects.popup(point,"缴获 +1",effects.TEAM_COLOR[side],"momentum")
	supply_spark(point,points)


func porters(team: int) -> Array:
	return army(team).filter(func(cell): return cell.unit.stats == Rules.PORTER and cell.unit.hp > 0)


func show_transport() -> void:
	if not transport_gain:
		return
	var carriers := porters(side)
	for i in transport_gain:
		var cell = carriers[i]
		cell.unit.motion.deliver()
		var point: Vector2 = cell.to_global(Vector2(22,10))
		effects.popup(point,"运输 +1",GOLD,"momentum")
		var spark := supply_spark(point,balance-transport_gain+i+1,0.16+i*0.08)
		spark.arrived.connect(reveal_transport)


func reveal_transport() -> void:
	if pending_transport > 0:
		pending_transport -= 1
		gauge.set_points(side,balance-pending_transport,overdraft)


func change_side(points: int) -> void:
	clear_selection()
	for cell in army(side):
		if cell.unit.rooted:
			cell.unit.rooted = false
			cell.unit.refresh()
		if cell.unit.frozen_during_attack:
			cell.unit.frozen_during_attack = false
		elif cell.unit.frozen > 0:
			cell.unit.frozen -= 1
			cell.unit.refresh()
	moved.clear()
	spent_attack.clear()
	newly_deployed.clear()
	points = mini(Tactics.MOMENTUM_CAP,points + overdraft)
	overdraft = 0
	side = 1-side
	transport_gain = mini(porters(side).size(),Tactics.MOMENTUM_CAP-points) if rules.transport_enabled else 0
	pending_transport = transport_gain
	balance = points + transport_gain
	if side == 0:
		round_number += 1
		orders.history.clear()
	stage = Stage.BATTLE
	handing_over = true
	var first: int = players[side].hand.size()
	var refill := draw_turn_card()
	refresh_ui()
	show_transport()
	var seconds: float = banner.handover_seconds if net else 1.05
	if refill and side == 0:
		seconds = maxf(seconds, motion.deal_delay + motion.duration + 0.06)
		animate_draw(first)
	if net:
		await banner.handover(side, seconds, refill).finished
	else:
		var title := "%s获得行动权   ·   战势 %d" % ["蓝方" if side == 0 else "红方", points]
		if transport_gain:
			title += "   ·   运输 +%d" % transport_gain
		if refill:
			title += "   ·   补 1 张"
		await banner.present(side, title, seconds, true).finished
	pending_transport = 0
	if side == 0:
		await begin_orders()
	handing_over = false
	stage = Stage.PLAN if net or side == 0 else Stage.BATTLE
	status.text = "蓝方行动 · 选择手牌或士兵" if side == 0 else "红方行动中"
	refresh_ui()
	if side == 1 and not net:
		enemy_turn()


func begin_orders() -> void:
	if orders_enabled:
		if net:
			net.begin_orders()
		else:
			orders.deal(self)
		await orders.finished


func play_card(index:int, cell, landing_cell = null) -> void:
	if net:
		if not can_input() or stage != Stage.PLAN:
			return
		if dash_origin:
			landing_cell = cell
			cell = dash_origin
		if not landing_cell and needs_landing(index,cell):
			dash_origin = cell
			refresh_ui()
			return
		net.submit("card",[index,slots.find(cell),slots.find(landing_cell)])
		return
	await _actions.play_card(index, cell, landing_cell)


func needs_landing(index:int,cell) -> bool:
	var kind: int = players[side].hand[index]
	if uses_attachment_or_command(kind,cell):
		return effect_of(kind) == Tactics.DASH
	return types[kind] is Spell and types[kind].effect == Effect.WIND


func order(origin, target) -> void:
	if net:
		if can_input() and stage == Stage.PLAN:
			net.submit("unit",[slots.find(origin),18 if target == castles[1-side] else slots.find(target)])
		return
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
	if orders.history.handles_pointer(event) and grabbed < 0:
		return
	_front_input._input(event)


func card_name(kind: int) -> String:
	var data = types[kind]
	if kind >= 3 and not data is Spell:
		return rules.troop_name(kind)
	return Spell.TITLES[data.effect] if data is Spell else NAMES[kind]


func caption(value: String, rect: Rect2, font_size: int, color: Color, alignment := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	return _battle_hud.caption(value, rect, font_size, color, alignment)


func make_button(value: String, rect: Rect2) -> Button:
	return _battle_hud.make_button(value, rect)


func button_style(fill: Color, border: Color) -> StyleBoxFlat:
	return _battle_hud.button_style(fill, border)


func reset_match() -> void:
	if stage == Stage.BATTLE:
		return
	match_starting.emit()
	round_number = 1
	for player in players:
		player.reset(rules, selected_deck if player == mine else (net.guest_deck if net else []))
	for castle in castles:
		castle.hp = castle.max_hp
		castle.modulate = Color.WHITE
	for slot in slots:
		remove_unit(slot)
	refresh_castles()
	begin_match()


func add_card(i: int) -> void:
	_battle_hud.add_card(i)


func make_card_face(kind: int, marked := false, swapping := false) -> Panel:
	return _battle_hud.make_card_face(kind, marked, swapping)


func card_position(i: int) -> Vector2:
	return _battle_hud.card_position(i)


func refresh_castles() -> void:
	_battle_hud.refresh_castles()


func remove_unit(slot) -> void:
	if slot.unit:
		slot.unit.free()
		slot.unit = null
		slot.card_kind = -1
		slot.queue_redraw()


func deploy(slot, kind: int, owner := -1) -> void:
	remove_unit(slot)
	slot.card_kind = kind
	slot.unit = UNIT.instantiate()
	slot.add_child(slot.unit)
	slot.unit.position = Vector2(22, 27)
	slot.unit.setup(kind, slot.team if owner < 0 else owner, types[kind])
	slot.queue_redraw()


func slot_at(point: Vector2):
	for slot in slots:
		if SLOT_RECT.has_point(slot.get_global_transform_with_canvas().affine_inverse() * point):
			return slot
	return null


func apply_damage(damage: Dictionary, direct_hp_loss := false, thaw_target = null) -> void:
	var fallen := []
	for target in damage:
		var amount: int = damage[target]
		if target in castles:
			target.hp = maxi(0, target.hp - amount)
		else:
			if direct_hp_loss:
				target.hp = maxi(0,target.hp - amount)
			else:
				target.take_damage(amount)
			if target == thaw_target and target.frozen > 0:
				target.frozen = 0
				target.frozen_during_attack = false
				if target.hp > 0:
					effects.popup(target.to_global(Vector2(0,16)),"解冻",GOLD,"frost")
			if target.hp == 0:
				# 按实际击破逐名结算，直接移除、重开和己方损失不触发。
				if target.stats == Rules.PORTER and target.team != side:
					var gained := balance - resolving_cost + resolving_gain < Tactics.MOMENTUM_CAP
					if gained:
						resolving_gain += 1
					var points := after_cost(resolving_cost,resolving_gain)
					show_capture(target.get_parent(),gained,points)
					if net:
						net.cue.rpc_id(net.guest,"capture",slots.find(target.get_parent()),points,"",gained)
				target.fall()
				fallen.append(target.get_parent())
			else:
				target.refresh()
	await get_tree().create_timer(0.52 if fallen else 0.16, false).timeout
	for slot in fallen:
		players[slot.unit.team].discard.append(slot.card_kind)
		card_discarded.emit(slot.unit.team, slot.card_kind, slot.to_global(Vector2(22,17)))
		remove_unit(slot)


func selected_spell() -> Spell:
	return types[mine.hand[selected]] as Spell if selected >= 0 else null


func cast_spell(kind: int, target) -> void:
	var spell: Spell = types[kind]
	var cells := affected_slots(spell,target)
	var priority = aid_target(spell,cells)
	var damage := {}
	status.text = "%s施放%s · %s" % ["蓝方" if side == 0 else "红方", card_name(kind), spell.card_preview(true)]
	if not spell.card_condition().is_empty():
		status.text += "  ·  " + spell.card_condition()
	magic.play(spell, cells, side)
	await magic.impacted
	players[side].discard.append(kind)
	for cell in cells:
		var unit = cell.unit
		if not unit:
			continue
		var point: Vector2 = unit.to_global(Vector2(0,-9))
		match spell.effect:
			Effect.HOLY_SHIELD:
				unit.set_boon(Tactics.BLESS)
				effects.popup(point,"圣盾",Spell.TINTS[spell.effect],"ward")
			Effect.HEAL, Effect.FIELD_AID:
				if not spell.accepts(cell,side):
					continue
				var amount := mini(healing(spell.power,cell == priority), unit.stats.max_hp - unit.hp)
				var gain := overflow(spell,unit)
				unit.hp += amount
				unit.add_shield(gain)
				var label := "+%d" % amount
				if gain > 0:
					label += " [shield]+%d" % gain
				effects.popup(point, label, Spell.TINTS[spell.effect],"heal")
			Effect.FROST:
				unit.frozen = maxi(unit.frozen, spell.power)
				unit.refresh()
				effects.popup(point, "冻结", Spell.TINTS[spell.effect],"frost")
			_:
				var power := spell.damage_to(unit)
				var actual: int = unit.incoming(power)
				damage[unit] = power
				var block_icon := "ward" if unit.boon == Tactics.BLESS else "shield"
				effects.popup(point,"抵挡" if actual == 0 else "-%d" % actual,Spell.TINTS[spell.effect],block_icon if actual == 0 else "damage")
	if priority:
		orders.consume(side,Orders.HEAL)
	if not damage.is_empty():
		await apply_damage(damage,false,target.unit if spell.effect == Effect.FIRE else null)
	if magic.active:
		await magic.completed
	# 等落点余光散开再飞往弃牌堆，避免卡面遮住命中特效。
	var discard_cell = cells[cells.size() / 2]
	card_discarded.emit(side, kind, discard_cell.to_global(Vector2(22,17)))
