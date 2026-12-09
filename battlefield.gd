extends Node2D

signal card_discarded(team: int, kind: int, point: Vector2)

const Spell = preload("res://spell.gd")
const SpellFX = preload("res://spell_fx.gd")
const Effect = Spell.Effect
@onready var magic = $PixelField/SpellEffects
var casts := [[], []]
const NAMES := ["剑士", "弓手", "枪兵"]
const Stats = preload("res://stats.gd")
const UNIT = preload("res://unit.tscn")
@export_group("兵种属性")
@export var swordsman: Stats
@export var archer: Stats
@export var spearman: Stats

@onready var slots := $PixelField/BlueFormation.get_children() + $PixelField/RedFormation.get_children()
@onready var castles := [$PixelField/BlueCastle, $PixelField/RedCastle]
@onready var types := [swordsman, archer, spearman]
const Rules = preload("res://battle_rules.gd")
const Body = preload("res://body.gd")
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
var undo_button: Button
var restart: Button
var phase: Label
var status: Label
var energy: Label
var crystals: Node2D
var piles: Label
var opponent: Label
var carry: Label
var castle_labels: Array[Label] = []
const PAPER := Color("#f4e3c4")
const MUTED := Color("#bfcde2")
const GOLD := Color("#dfb875")
var font := SystemFont.new()

func card_name(kind: int) -> String:
	var data = types[kind]
	return Spell.TITLES[data.effect] if data is Spell else NAMES[kind]

func _ready() -> void:
	types.append_array(rules.spells)
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Noto Sans CJK SC", "PingFang SC", "sans-serif"])
	build_hud()
	reset_match()


func build_hud() -> void:
	caption("双堡对阵", Rect2(400, 28, 480, 60), 44, PAPER)
	phase = caption("布阵阶段", Rect2(468, 88, 344, 25), 14, MUTED)
	caption("蓝方阵地", Rect2(328, 191, 280, 32), 23, Color("#9fdee7"))
	caption("红方阵地", Rect2(672, 191, 280, 32), 23, Color("#ffac95"))
	castle_labels.append(caption("蓝方城堡", Rect2(45, 518, 255, 29), 17, Color("#9fdee7")))
	castle_labels.append(caption("红方城堡", Rect2(980, 518, 255, 29), 17, Color("#ffac95")))
	status = caption("", Rect2(210, 126, 860, 38), 18, PAPER)
	opponent = caption("", Rect2(913, 22, 350, 36), 17, PAPER)
	energy = caption("", Rect2(32, 584, 200, 34), 23, Color("#94eaff"))
	crystals = Node2D.new()
	crystals.name = "ActionCrystals"
	crystals.position = Vector2(132, 632)
	crystals.draw.connect(draw_crystals)
	$HUD.add_child(crystals)
	carry = caption("", Rect2(32, 644, 200, 28), 15, GOLD)
	piles = caption("", Rect2(32, 670, 200, 28), 16, PAPER)
	restart = make_button("重新开局", Rect2(28, 22, 116, 38))
	restart.pressed.connect(reset_match)
	supply_button = make_button("", Rect2(1040, 587, 202, 35))
	supply_button.pressed.connect(buy_card)
	undo_button = make_button("撤销上一步", Rect2(1040, 626, 202, 35))
	undo_button.pressed.connect(undo)
	advance = make_button("", Rect2(1040, 665, 202, 38))
	advance.add_theme_stylebox_override("normal", button_style(Color("#624338"), GOLD))
	advance.pressed.connect(confirm)

func caption(value: String, rect: Rect2, font_size: int, color: Color, alignment := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.text = value
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color("#182131"))
	label.add_theme_color_override("font_outline_color", Color("#16142b"))
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_constant_override("shadow_offset_y", 2)
	$HUD.add_child(label)
	return label


func make_button(value: String, rect: Rect2) -> Button:
	var button := Button.new()
	button.text = value
	button.focus_mode = Control.FOCUS_NONE
	button.position = rect.position
	button.size = rect.size
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", PAPER)
	button.add_theme_color_override("font_pressed_color", Color("#ffe3a7"))
	button.add_theme_stylebox_override("normal", button_style(Color("#263648"), Color("#536379")))
	button.add_theme_stylebox_override("hover", button_style(Color("#34495b"), Color("#8190a0")))
	button.add_theme_stylebox_override("pressed", button_style(Color("#473a37"), GOLD))
	button.add_theme_stylebox_override("hover_pressed", button_style(Color("#514138"), GOLD))
	var focus_box := button_style(Color.TRANSPARENT, PAPER)
	focus_box.draw_center = false
	button.add_theme_stylebox_override("focus", focus_box)
	$HUD.add_child(button)
	return button


func button_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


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
	plan_enemy()
	if stage == Stage.EXCHANGE:
		status.text = "点选要换掉的手牌，确认后开始布阵"
	else:
		status.text = "士兵拖入蓝方空格 · 法术拖向目标 · 点击老兵可移动"
		if blue.overflow:
			status.text = "手牌已满，%d 张溢出牌进入弃牌堆" % blue.overflow
	refresh_ui()
	animate_draw(previous_count)

func plan_enemy() -> void:
	# 只读取上回合留下的单位，提交后再扣费和亮牌。
	var free := slots.slice(9).filter(func(slot): return slot.unit == null)
	free.shuffle()
	var budget: int = red.ap
	var indices := range(red.hand.size())
	indices.shuffle()
	for i in indices:
		var kind: int = red.hand[i]
		if types[kind].cost > budget:
			continue
		if types[kind] is Spell:
			var target = enemy_spell_target(types[kind])
			if target:
				queue_cast(1, kind, target)
				budget -= types[kind].cost
			continue
		if free.is_empty():
			continue
		var best = free[0]
		for slot in free:
			if priority(slot, kind) > priority(best, kind):
				best = slot
		enemy_plan[best] = kind
		free.erase(best)
		budget -= types[kind].cost

func priority(slot, kind: int) -> int:
	var row: int = slot.get_index() / 3
	var score := 0
	for other in slots:
		if other.get_index() / 3 != row:
			continue
		if other.team == 0 and other.unit:
			score += 2
		if other.team == 1 and (other.unit or enemy_plan.has(other)):
			score -= 5
	var ideal := 2 if kind == 1 else 0
	return score - absi(slot.get_index() % 3 - ideal)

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
	for i in range(first, cards.size()):
		var card := cards[i]
		card.pivot_offset = card.size * 0.5
		card.scale = Vector2(0.25, 0.8)
		var deal := card.create_tween()
		deal.tween_interval((i - first) * 0.035)
		deal.tween_property(card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func draw_crystals() -> void:
	var capacity: int = blue.base + blue.reserve
	var spacing := minf(19, 180.0 / capacity)
	var width := spacing * 0.39
	for i in capacity:
		var x := (i - (capacity - 1) * 0.5) * spacing
		var tint := Color("#63ddff") if i < blue.base else GOLD
		var points := PackedVector2Array([Vector2(x,-9),Vector2(x+width,0),Vector2(x,9),Vector2(x-width,0)])
		crystals.draw_colored_polygon(points, tint if i < blue.ap else Color("#414160"))
		if i < blue.ap:
			crystals.draw_colored_polygon([points[0], points[1], points[2]], tint.darkened(0.33))
			crystals.draw_line(Vector2(x,-6),Vector2(x-width*0.6,0),PAPER,1.5)

func refresh_ui() -> void:
	crystals.queue_redraw()
	phase.text = "第 %d 回合  ·  %s" % [round_number, ["起手换牌","布阵阶段","交战中","对局结束"][stage]]
	energy.text = "行动力  %d / %d" % [blue.ap, blue.base + blue.reserve]
	carry.text = "基础 %d   继承 %d   可留 %d" % [blue.base, blue.reserve, mini(blue.ap, rules.reserve_cap)]
	piles.text = "牌库 %d   弃牌 %d" % [blue.deck.size(), blue.discard.size()]
	opponent.text = "红方手牌 %d   ·   基础行动力 %d" % [red.hand.size(), red.base]
	supply_button.text = "补给 +1 张  ·  %d 费" % rules.supply_cost
	supply_button.disabled = stage != Stage.PLAN or not blue.can_supply(reserved_spaces())
	supply_button.tooltip_text = "每回合最多 %d 次，已用 %d 次。为可撤销的部署预留手牌位置。" % [rules.supply_limit, blue.supplies]
	undo_button.disabled = stage != Stage.PLAN or history.is_empty() or not rules.allow_undo
	restart.disabled = stage == Stage.BATTLE
	advance.disabled = stage == Stage.BATTLE
	advance.text = ["保留全部" if swaps.is_empty() else "更换 %d 张" % swaps.size(), "结束回合", "结算中", "再来一局"][stage]
	for card in cards:
		$HUD.remove_child(card)
		card.queue_free()
	cards.clear()
	for i in blue.hand.size():
		add_card(i)
	for slot in slots:
		slot.available = valid_destination(slot)
	refresh_markers()

func cost_of(kind: int) -> int:
	return types[kind].cost

func card_enabled(kind: int) -> bool:
	return types[kind].cost <= blue.ap

func add_card(i: int) -> void:
	var kind: int = blue.hand[i]
	var card := make_card_face(kind, i in swaps or selected == i, i in swaps)
	card.position = card_position(i)
	cards.append(card)
	if stage == Stage.BATTLE or stage == Stage.END or (stage == Stage.PLAN and not card_enabled(kind)):
		card.modulate = Color("#b1aec3")

func make_card_face(kind: int, marked := false, swapping := false) -> Panel:
	var data = types[kind]
	var card := Panel.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size = Vector2(88, 110)
	var border: Color = Spell.TINTS[data.effect] if data is Spell else Color("#648dbc")
	if marked:
		border = GOLD
	var fill := Color("#302440") if data is Spell else Color("#192945")
	card.add_theme_stylebox_override("panel", button_style(Color("#49364a") if marked else fill, border))
	card.draw.connect(draw_card_frame.bind(card,border,marked))
	$HUD.add_child(card)
	var portrait: Node2D
	var detail: String
	if data is Spell:
		var emblem := SpellFX.new()
		emblem.icon = data.effect
		portrait = emblem
		portrait.position = Vector2(44, 55)
		detail = data.summary()
	else:
		var body := Body.new()
		body.kind = kind
		portrait = body
		portrait.position = Vector2(44, 80)
		detail = "攻%d  血%d" % [data.attack, data.max_hp]
	portrait.scale = Vector2(2, 2)
	card.add_child(portrait)
	var cost := caption(str(cost_of(kind)),Rect2(1,1,27,27),17,Color("#fff5c5"))
	cost.reparent(card,false)
	var title := caption(card_name(kind), Rect2(27, 3, 58, 24), 15, PAPER)
	title.reparent(card, false)
	var values := caption("换掉" if swapping else detail, Rect2(0, 83, 88, 24), 13, PAPER)
	values.reparent(card, false)
	return card

func draw_card_frame(card: Panel, border: Color, marked: bool) -> void:
	card.draw_rect(Rect2(3,3,82,24),Color("#0e1326"))
	card.draw_rect(Rect2(3,83,82,24),Color("#101528"))
	card.draw_rect(Rect2(4,28,80,1),Color(border,0.5))
	card.draw_rect(Rect2(4,81,80,1),Color(border,0.5))
	for i in 3:
		card.draw_arc(Vector2(44,55),24-i*4,0,TAU,8,Color(border,0.12),1)
	for x in [5,78]:
		for y in [31,77]:
			card.draw_rect(Rect2(x,y,5,2),border)
	card.draw_colored_polygon([Vector2(2,2),Vector2(27,2),Vector2(27,24),Vector2(14,32),Vector2(2,24)],GOLD)
	card.draw_colored_polygon([Vector2(3,3),Vector2(25,3),Vector2(25,23),Vector2(14,30),Vector2(3,23)],Color("#694326"))
	if marked:
		card.draw_rect(Rect2(-2,-2,92,114),Color("#ffe3a0"),false,2)

func card_position(i: int) -> Vector2:
	return Vector2(640 - (blue.hand.size() - 1) * 49 + i * 98 - 44, 590 - (8 if i in swaps or selected == i else 0))

func refresh_castles() -> void:
	for side in 2:
		var castle = castles[side]
		castle_labels[side].text = "%s方城堡  %d / %d" % ["蓝" if side == 0 else "红", castle.hp, castle.max_hp]
		castle.queue_redraw()
		if castle.hp == 0:
			castle.modulate = Color("#796876")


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
		return spell.cost <= blue.ap and spell.accepts(slot, 0)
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
			status.text = "已部署%s · 可免费调整新兵位置" % NAMES[kind]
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
	if stage == Stage.PLAN and rules.seconds > 0:
		remaining -= delta
		advance.text = "结束回合  %d 秒" % ceili(remaining)
		if remaining <= 0:
			play_round()
	var point := get_viewport().get_mouse_position()
	var slot = slot_at(point) if stage == Stage.PLAN else null
	var spell := selected_spell()
	if slot and slot.team != 0 and not spell:
		slot = null
	if spell and valid_destination(slot):
		magic.preview = affected_slots(spell, slot)
		magic.preview_tint = Spell.TINTS[spell.effect]
		magic.queue_redraw()
	elif not magic.preview.is_empty():
		magic.preview.clear()
		magic.queue_redraw()
	if slot != highlighted:
		if highlighted:
			highlighted.hovered = false
			highlighted.queue_redraw()
		highlighted = slot
		if slot:
			slot.hovered = true
			slot.queue_redraw()
	for i in cards.size():
		if dragging and grabbed == i:
			continue
		var pos := card_position(i)
		if stage in [Stage.PLAN, Stage.EXCHANGE] and Rect2(pos, cards[i].size).has_point(point):
			pos.y -= 6
		cards[i].position = pos

func _input(event: InputEvent) -> void:
	if stage not in [Stage.EXCHANGE, Stage.PLAN]:
		return
	if event is InputEventMouseMotion and grabbed >= 0:
		if event.position.distance_to(press_point) > 6:
			dragging = true
			cards[grabbed].position = event.position - (Vector2(44,137) if selected_spell() else Vector2(44,55))
			cards[grabbed].z_index = 5
			cards[grabbed].modulate.a = 0.68
		return
	if event is not InputEventMouseButton:
		return
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if selected >= 0 or source:
			clear_selection()
			refresh_ui()
		else:
			undo()
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	var slot = slot_at(event.position)
	if not event.pressed:
		if grabbed >= 0:
			get_viewport().set_input_as_handled()
			grabbed = -1
			if dragging:
				dragging = false
				if valid_destination(slot):
					place(slot)
				else:
					clear_selection()
					refresh_ui()
		return
	for i in cards.size():
		if Rect2(cards[i].position, cards[i].size).has_point(event.position):
			get_viewport().set_input_as_handled()
			if stage == Stage.EXCHANGE:
				if i in swaps:
					swaps.erase(i)
				elif swaps.size() < blue.deck.size():
					swaps.append(i)
			elif types[blue.hand[i]].cost <= blue.ap:
				source = null
				selected = i
				grabbed = i
				press_point = event.position
				var spell := selected_spell()
				if spell:
					status.text = "法术 · " + spell.instruction()
					if not slots.any(func(cell): return spell.accepts(cell, 0)):
						status.text += " · 暂无目标"
				else:
					status.text = "选择蓝方空格部署%s" % card_name(blue.hand[i])
			else:
				clear_selection()
				status.text = "行动力不足"
			refresh_ui()
			return
	if stage != Stage.PLAN or not slot:
		return
	if valid_destination(slot):
		place(slot)
	elif slot.team == 0 and slot.unit and not selected_spell():
		clear_selection()
		if moved.has(slot):
			status.text = "这个单位本回合已移动"
		elif not pending.has(slot) and blue.ap < rules.move_cost:
			status.text = "行动力不足"
		else:
			source = slot
			status.text = "新兵可免费换位" if pending.has(slot) else "选择相邻空格 · 移动消耗 %d 费" % rules.move_cost
		refresh_ui()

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
		target.hp = maxi(0, target.hp - damage[target])
		if target not in castles:
			if target.hp == 0:
				target.fall()
				fallen.append(target.get_parent())
			else:
				target.refresh()
	await get_tree().create_timer(0.52 if fallen else 0.16).timeout
	for slot in fallen:
		players[slot.unit.team].discard.append(slot.card_kind)
		card_discarded.emit(slot.unit.team, slot.card_kind, slot.to_global(Vector2(22,17)))
		remove_unit(slot)

func selected_spell() -> Spell:
	if selected < 0:
		return null
	return types[blue.hand[selected]] as Spell

func affected_slots(spell: Spell, slot) -> Array:
	if spell.effect != Effect.RAIN:
		return [slot]
	var start: int = slot.team * 9 + (slot.get_index() / 3) * 3
	return slots.slice(start, start + 3)

func enemy_spell_target(spell: Spell):
	var best = null
	var score := 0
	for slot in slots:
		if not spell.accepts(slot, 1) or not slot.unit:
			continue
		var value: int
		match spell.effect:
			Effect.HEAL:
				value = slot.unit.stats.max_hp - slot.unit.hp
			Effect.FIRE:
				value = 10000 - slot.unit.hp
			Effect.FROST:
				value = slot.unit.stats.attack
			Effect.RAIN:
				value = affected_slots(spell, slot).filter(func(cell): return cell.unit != null).size()
		if value > score:
			best = slot
			score = value
	return best

func queue_cast(side: int, kind: int, slot) -> void:
	var spell: Spell = types[kind]
	# 单体法术绑定单位，箭雨锁定阵地上的一行。
	var anchor = slot if spell.effect == Effect.RAIN else slot.unit
	casts[side].append({"side":side, "kind":kind, "anchor":anchor})

func cast_cells(cast: Dictionary) -> Array:
	var spell: Spell = types[cast.kind]
	var slot = cast.anchor if spell.effect == Effect.RAIN else cast.anchor.get_parent()
	return affected_slots(spell, slot)

func refresh_markers() -> void:
	magic.markers.clear()
	if stage == Stage.PLAN:
		for cast in casts[0]:
			for slot in cast_cells(cast):
				magic.markers.append({"slot":slot, "effect":types[cast.kind].effect})
	magic.queue_redraw()

func resolve_spells() -> void:
	var damage := {}
	var orders: Array = casts[0] + casts[1]
	# 双方先恢复，再统一扣除伤害，避免先播放的一方抢先击杀。
	for healing in [true, false]:
		for cast in orders:
			var spell: Spell = types[cast.kind]
			if (spell.effect == Effect.HEAL) != healing:
				continue
			var cells := cast_cells(cast)
			status.text = "%s施放%s · %s" % ["蓝方" if cast.side == 0 else "红方", card_name(cast.kind), spell.summary()]
			await magic.play(spell, cells)
			players[cast.side].discard.append(cast.kind)
			card_discarded.emit(cast.side, cast.kind, cells[cells.size() / 2].to_global(Vector2(22,17)))
			for cell in cells:
				var unit = cell.unit
				if not unit:
					continue
				var point: Vector2 = unit.to_global(Vector2(0,-9))
				match spell.effect:
					Effect.HEAL:
						var amount := mini(spell.power, unit.stats.max_hp - unit.hp)
						unit.hp += amount
						unit.refresh()
						$PixelField/Effects.popup(point, "+%d" % amount, Spell.TINTS[spell.effect])
					Effect.FROST:
						unit.frozen = maxi(unit.frozen, spell.power)
						unit.refresh()
						$PixelField/Effects.popup(point, "冻结", Spell.TINTS[spell.effect])
					_:
						damage[unit] = damage.get(unit, 0) + spell.power
						unit.hit()
						$PixelField/Effects.popup(point, "-%d" % spell.power, Spell.TINTS[spell.effect])
	casts[0].clear()
	casts[1].clear()
	if not damage.is_empty():
		await apply_damage(damage)



