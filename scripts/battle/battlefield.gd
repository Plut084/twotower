extends Node2D

signal card_discarded(team: int, kind: int, point: Vector2)

const Spell = preload("res://scripts/cards/spell.gd")
const Effect = Spell.Effect
@onready var magic = $PixelField/SpellEffects
var casts := [[], []]
const NAMES := ["剑士", "弓手", "枪兵"]
const Stats = preload("res://scripts/cards/stats.gd")
const UNIT = preload("res://scenes/unit.tscn")
@export_group("兵种属性")
@export var swordsman: Stats
@export var archer: Stats
@export var spearman: Stats

@onready var slots := $PixelField/BlueFormation.get_children() + $PixelField/RedFormation.get_children()
@onready var castles := [$PixelField/BlueCastle, $PixelField/RedCastle]
@onready var types := [swordsman, archer, spearman]
const Rules = preload("res://scripts/cards/battle_rules.gd")
@export_group("对局")
@export var rules: Rules
@export var use_initial_units := false

@onready var blue = $BluePlayer
@onready var red = $RedPlayer
@onready var players := [$BluePlayer, $RedPlayer]

enum Stage { EXCHANGE, PLAN, BATTLE, END }
var stage := Stage.EXCHANGE
var round_number := 1
var remaining := 0.0
var selected := -1
var source = null
var highlighted = null
var swaps: Array[int] = []
var pending := {}
var moved := {}
var history: Array = []
var enemy_plan := {}
var cards: Array[Control] = []
var grabbed := -1
var press_point := Vector2.ZERO
var dragging := false
var advance: Button
var supply_button: Button
var restart: Button
var phase: Label
var status: Label
var energy: Label
var piles: Label
var opponent: Label
var carry: Label
var castle_labels: Array[Label] = []
const PAPER := Color("#f4e3c4")
const MUTED := Color("#bfcde2")
const GOLD := Color("#dfb875")

var _battle_hud := preload("res://scripts/battle/battle_hud.gd").new(self)
var _battle_input := preload("res://scripts/battle/battle_input.gd").new(self)
var _round_opponent := preload("res://scripts/battle/round_opponent.gd").new(self)
var _spell_targeting := preload("res://scripts/battle/spell_targeting.gd").new(self)


func card_name(kind: int) -> String:
	var data = types[kind]
	if data == Rules.AXEMAN:
		return "斧兵"
	return Spell.TITLES[data.effect] if data is Spell else NAMES[kind]


func _ready() -> void:
	types.append_array(rules.spells)
	if rules.axeman_count > 0:
		types.append(Rules.AXEMAN)
	build_hud()
	reset_match()


func build_hud() -> void:
	_battle_hud.build_hud()


func caption(value: String, rect: Rect2, font_size: int, color: Color, alignment := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	return _battle_hud.caption(value, rect, font_size, color, alignment)


func make_button(value: String, rect: Rect2) -> Button:
	return _battle_hud.make_button(value, rect)


func button_style(fill: Color, border: Color) -> StyleBoxFlat:
	return _battle_hud.button_style(fill, border)


func reset_match() -> void:
	if stage == Stage.BATTLE:
		return
	round_number = 1
	for player in players:
		player.reset(rules)
	for castle in castles:
		castle.hp = castle.max_hp
		castle.modulate = Color.WHITE
	for slot in slots:
		remove_unit(slot)
		var kind: int = slot.initial_unit - 1
		if use_initial_units and kind in players[slot.team].deck:
			players[slot.team].deck.erase(kind)
			deploy(slot, kind)
	refresh_castles()
	begin_round()


func begin_round() -> void:
	for queue in casts:
		queue.clear()
	pending.clear()
	history.clear()
	moved.clear()
	swaps.clear()
	enemy_plan.clear()
	clear_selection()
	var previous_count: int = blue.hand.size()
	for player in players:
		player.begin_round(round_number)
	stage = Stage.EXCHANGE if round_number == 1 and rules.allow_mulligan else Stage.PLAN
	remaining = rules.seconds
	_round_opponent.plan_enemy()
	if stage == Stage.EXCHANGE:
		status.text = "点选要换掉的手牌，确认后开始布阵"
	else:
		status.text = "士兵拖入蓝方空格 · 法术拖向目标 · 点击老兵可移动"
		if blue.overflow:
			status.text = "手牌已满，%d 张溢出牌进入弃牌堆" % blue.overflow
	refresh_ui()
	animate_draw(previous_count)


func clear_selection() -> void:
	selected = -1
	source = null
	grabbed = -1
	dragging = false


func confirm() -> void:
	if stage == Stage.EXCHANGE:
		var kept: int = blue.hand.size() - swaps.size()
		blue.exchange(swaps)
		swaps.clear()
		stage = Stage.PLAN
		status.text = "士兵拖入蓝方空格 · 法术拖向目标 · 右键撤销"
		refresh_ui()
		animate_draw(kept)
	elif stage == Stage.PLAN:
		play_round()
	elif stage == Stage.END:
		reset_match()


func reserved_spaces() -> int:
	return pending.size() + casts[0].size() if rules.allow_undo else 0


func buy_card() -> void:
	if stage == Stage.PLAN and blue.supply(reserved_spaces()):
		clear_selection()
		status.text = "补给获得%s · 本次抽牌已结算" % card_name(blue.hand.back())
		refresh_ui()
		animate_draw(blue.hand.size() - 1)


func animate_draw(first: int) -> void:
	_battle_hud.animate_draw(first)


func refresh_ui() -> void:
	_battle_hud.refresh_ui()


func cost_of(kind: int) -> int:
	return types[kind].cost


func card_enabled(kind: int) -> bool:
	return types[kind].cost <= blue.ap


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


func deploy(slot, kind: int) -> void:
	remove_unit(slot)
	slot.card_kind = kind
	slot.unit = UNIT.instantiate()
	slot.add_child(slot.unit)
	slot.unit.position = Vector2(22, 27)
	slot.unit.setup(kind, slot.team, types[kind])
	slot.queue_redraw()


func slot_at(point: Vector2):
	for slot in slots:
		if Rect2(0, 0, 44, 36).has_point(slot.get_global_transform_with_canvas().affine_inverse() * point):
			return slot
	return null


func valid_destination(slot) -> bool:
	if stage != Stage.PLAN or not slot:
		return false
	var spell := selected_spell()
	if spell:
		return spell.cost <= blue.ap and legal_cast(spell,slot,0)
	if slot.team != 0 or slot.unit:
		return false
	if selected >= 0:
		return types[blue.hand[selected]].cost <= blue.ap
	if not source:
		return false
	if pending.has(source):
		return true
	var a: int = source.get_index()
	var b: int = slot.get_index()
	return blue.ap >= rules.move_cost and absi(a / 3 - b / 3) + absi(a % 3 - b % 3) == 1


func place(slot) -> void:
	if not valid_destination(slot):
		return
	if selected >= 0:
		var kind: int = blue.hand.pop_at(selected)
		blue.ap -= types[kind].cost
		if types[kind] is Spell:
			queue_cast(0, kind, slot)
			history.append({"spell":kind, "index":selected, "cost":types[kind].cost})
			status.text = "已预定%s · 亮牌后生效，可撤销" % card_name(kind)
		else:
			deploy(slot, kind)
			pending[slot] = kind
			history.append({"to":slot, "index":selected, "from":null, "cost":types[kind].cost})
			status.text = "已部署%s · 可免费调整新兵位置" % card_name(kind)
	else:
		var price: int = 0 if pending.has(source) else rules.move_cost
		blue.ap -= price
		history.append({"to":slot, "from":source, "cost":price})
		transfer(source, slot)
		status.text = "已调整站位"
	clear_selection()
	refresh_ui()


func transfer(origin, destination) -> void:
	destination.unit = origin.unit
	destination.card_kind = origin.card_kind
	origin.unit.reparent(destination, false)
	origin.unit = null
	origin.card_kind = -1
	if pending.has(origin):
		pending.erase(origin)
		pending[destination] = destination.card_kind
	elif moved.has(origin):
		moved.erase(origin)
	else:
		moved[destination] = true
	origin.queue_redraw()
	destination.queue_redraw()


func undo() -> void:
	if stage != Stage.PLAN or not rules.allow_undo or history.is_empty():
		return
	var action = history.pop_back()
	if action.has("spell"):
		casts[0].pop_back()
		blue.hand.insert(action.index, action.spell)
	elif action.from:
		transfer(action.to, action.from)
	else:
		blue.hand.insert(action.index, action.to.card_kind)
		pending.erase(action.to)
		remove_unit(action.to)
	blue.ap += action.cost
	clear_selection()
	status.text = "已撤销，返还 %d 点行动力" % action.cost
	refresh_ui()


func _process(delta: float) -> void:
	_battle_input._process(delta)


func _input(event: InputEvent) -> void:
	_battle_input._input(event)


func target_for(slot):
	var enemy: int = 1 - slot.team
	var row: int = slot.get_index() / 3
	for depth in 3:
		var column := depth if enemy == 1 else 2 - depth
		var defender = slots[enemy * 9 + row * 3 + column].unit
		if defender:
			return defender
	return castles[enemy]


func play_round() -> void:
	if stage != Stage.PLAN:
		return
	stage = Stage.BATTLE
	clear_selection()
	for slot in enemy_plan:
		var kind: int = enemy_plan[slot]
		red.hand.erase(kind)
		red.ap -= types[kind].cost
		deploy(slot, kind)
	for cast in casts[1]:
		red.hand.erase(cast.kind)
		red.ap -= types[cast.kind].cost
	refresh_ui()
	status.text = "双方亮牌 · 红方部署 %d 名士兵" % enemy_plan.size()
	await get_tree().create_timer(0.55).timeout
	await resolve_spells()
	var attackers := slots.filter(func(slot):
		return slot.unit != null and slot.unit.frozen == 0 and (rules.attack_on_arrival or (not pending.has(slot) and not enemy_plan.has(slot))))
	status.text = "同行优先攻击前排，空行攻击城堡 · 双方同时结算"
	var damage := {}
	for slot in attackers:
		var target = target_for(slot)
		var power: int = slot.unit.stats.attack
		damage[target] = damage.get(target, 0) + power
		var end: Vector2 = target.to_global(Vector2(0, 196) if target in castles else Vector2(0, -9))
		slot.unit.strike()
		await $PixelField/Effects.play(slot.unit.to_global(Vector2(0, -9)), end, power, target)
	await apply_damage(damage)
	for slot in slots:
		if slot.unit and slot.unit.frozen > 0:
			slot.unit.frozen -= 1
			slot.unit.refresh()
	refresh_castles()
	var blue_down: bool = castles[0].hp == 0
	var red_down: bool = castles[1].hp == 0
	if blue_down or red_down:
		stage = Stage.END
		status.text = "平局" if blue_down == red_down else ("红方获胜" if blue_down else "蓝方获胜")
		refresh_ui()
	else:
		round_number += 1
		begin_round()


func apply_damage(damage: Dictionary) -> void:
	var fallen := []
	for target in damage:
		var amount: int = damage[target]
		if target not in castles and amount > 0:
			amount = target.incoming(amount)
			if target.shielded():
				target.set_boon(-1)
		target.hp = maxi(0, target.hp - amount)
		if target not in castles:
			if target.hp == 0:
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
	return _spell_targeting.selected_spell()


func affected_slots(spell: Spell, slot) -> Array:
	return _spell_targeting.affected_slots(spell, slot)


func legal_cast(spell: Spell, slot, caster: int) -> bool:
	if spell.effect == Effect.FIELD_AID:
		return affected_slots(spell,slot).any(func(cell): return spell.accepts(cell,caster))
	return spell.accepts(slot,caster)


func queue_cast(side: int, kind: int, slot) -> void:
	_spell_targeting.queue_cast(side, kind, slot)


func resolve_spells() -> void:
	var damage := {}
	var orders: Array = casts[0] + casts[1]
	# 双方先恢复，再统一扣除伤害，避免先播放的一方抢先击杀。
	for healing in [true, false]:
		for cast in orders:
			var spell: Spell = types[cast.kind]
			if spell.heals() != healing:
				continue
			var cells: Array = _spell_targeting.cast_cells(cast)
			status.text = "%s施放%s · %s" % ["蓝方" if cast.side == 0 else "红方", card_name(cast.kind), spell.summary()]
			await magic.play(spell, cells)
			players[cast.side].discard.append(cast.kind)
			var discard_cell = cast.anchor.get_parent() if cells.is_empty() else cells[cells.size() / 2]
			card_discarded.emit(cast.side, cast.kind, discard_cell.to_global(Vector2(22,17)))
			for cell in cells:
				var unit = cell.unit
				if not unit:
					continue
				var point: Vector2 = unit.to_global(Vector2(0,-9))
				match spell.effect:
					Effect.HEAL, Effect.FIELD_AID:
						if not spell.accepts(cell,cast.side):
							continue
						var amount := mini(spell.power, unit.stats.max_hp - unit.hp)
						unit.hp += amount
						unit.refresh()
						$PixelField/Effects.popup(point, "+%d" % amount, Spell.TINTS[spell.effect])
					Effect.FROST:
						unit.frozen = maxi(unit.frozen, spell.power)
						unit.refresh()
						$PixelField/Effects.popup(point, "冻结", Spell.TINTS[spell.effect])
					_:
						var previous: int = damage.get(unit, 0)
						var total := previous + spell.damage_to(unit)
						var actual: int = unit.incoming(total) - unit.incoming(previous)
						damage[unit] = total
						unit.hit()
						$PixelField/Effects.popup(point, "抵挡" if actual == 0 else "-%d" % actual, Spell.TINTS[spell.effect])
	casts[0].clear()
	casts[1].clear()
	if not damage.is_empty():
		await apply_damage(damage)
