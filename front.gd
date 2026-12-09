extends "res://battlefield.gd"

@export_group("战势")
@export_range(1,5) var opening := 2
@export_range(1,5) var minimum := 2
@export_range(1,5) var pass_value := 2
@export_range(1,9) var unit_limit := 6
@export_range(1,5) var strike_cost := 1
@export_range(1,5) var step_cost := 1
@onready var banner = $HUD/ActionBanner
var marked_cell
var mark_progress := 0.0
var handing_over := false

const RANGE := [Vector2i(1,1),Vector2i(2,3),Vector2i(1,2)]
@onready var gauge = $HUD/Momentum
@onready var overlay = $PixelField/Indicators
@onready var motion = $HUD/CardMotion
var discard_count: Label
var side := 0
var balance := 2
var spent_attack := {}
var newly_deployed := {}
var forecast: Label
var command: Label
var hint: Label
var resolving_cost := 0
var resolving_siege := false
var stalled := 0
var acted := false
var aim = null
@onready var details: Panel = $HUD/Details
@onready var result: ColorRect = $HUD/Result
var detail_title: Label
var detail_body: Label
var result_title: Label
var result_body: Label
var focus_card := -1
var focus_cell = null

func coordinate(cell) -> String:
	var pos := coords(cell)
	return "ABCDEF"[pos.x] + str(pos.y + 1)

func unit_summary(cell) -> String:
	var reach := range_text(cell.card_kind)
	var movement := "已移动" if moved.has(cell.unit) else "可移动"
	var attack := "攻击已用" if spent_attack.has(cell.unit) else "可攻击"
	return "%s %s  ·  射程 %s 格  ·  %s  ·  %s" % [coordinate(cell), card_name(cell.card_kind), reach, movement, attack]

func damage_text(name_text: String, hp: int, amount: int) -> String:
	var after := maxi(0, hp - amount)
	return "%s  ·  伤害 %d  ·  生命 %d → %d%s" % [name_text, amount, hp, after, "  ·  击破" if after == 0 else ""]

func update_aim(cell, castle_hover: bool) -> void:
	var next = null
	if source and castle_hover and can_strike(source, castles[1]):
		next = castles[1]
	elif valid_destination(cell):
		next = cell
	if next == aim:
		return
	aim = next
	overlay.queue_redraw()
	if source:
		if not aim:
			status.text = unit_summary(source)
		elif aim == castles[1]:
			status.text = damage_text("红方城堡", aim.hp, source.unit.stats.attack)
		elif aim.unit:
			status.text = combat_preview(source, aim)
		else:
			status.text = "%s → %s  ·  移动消耗 %d 点战势" % [coordinate(source), coordinate(aim), step_cost]
	var spell := selected_spell()
	if not spell:
		return
	if not aim:
		status.text = spell.instruction().replace("亮牌后","")
		return
	match spell.effect:
		Effect.FIRE:
			status.text = damage_text(coordinate(aim) + " 火球术", aim.unit.hp, spell.power)
		Effect.HEAL:
			var hp: int = aim.unit.hp
			var after := mini(aim.unit.stats.max_hp, hp + spell.power)
			status.text = "%s  ·  实际治疗 %d  ·  生命 %d → %d" % [coordinate(aim), after-hp, hp, after]
		Effect.RAIN:
			var results := PackedStringArray()
			for target in affected_slots(spell, aim):
				var left := maxi(0, target.unit.hp - spell.power)
				results.append("%s %d→%d" % [coordinate(target), target.unit.hp, left])
			status.text = "箭雨  ·  " + "    ".join(results)
		Effect.FROST:
			status.text = "%s  ·  冻结 %d 个行动阶段，无法移动或攻击" % [coordinate(aim), maxi(aim.unit.frozen, spell.power)]

func build_hud() -> void:
	card_discarded.connect(show_discard)
	blue.recycled.connect(motion.shuffle_cards)
	blue.overflowed.connect(show_overflow)
	overlay.draw.connect(draw_indicators)
	phase = caption("",Rect2(340,5,600,35),22,PAPER)
	energy = caption("",Rect2(84,12,178,38),21,Color("#82e3ff"))
	opponent = caption("",Rect2(1018,12,178,38),21,Color("#ffad92"))
	carry = caption("",Rect2(84,51,178,32),15,MUTED)
	piles = caption("",Rect2(1018,51,178,32),15,MUTED)
	status = caption("",Rect2(350,118,580,34),17,PAPER)
	banner.visibility_changed.connect(func(): status.visible = not banner.visible and stage != Stage.END)
	for i in 3:
		caption(["蓝方召唤区","交战前线","红方召唤区"][i],Rect2(346+192*i,174,204,36),18,[Color("#88e8ff"),GOLD,Color("#ffad92")][i])
	for col in 6:
		caption("ABCDEF"[col], Rect2(356+96*col,224,88,21),14,MUTED)
	for row in 3:
		caption(str(row+1),Rect2(322,278+84*row,30,28),16,GOLD)
		caption(str(row+1),Rect2(928,278+84*row,30,28),16,GOLD)
	for i in 2:
		castle_labels.append(caption("",Rect2(47+936*i,520,250,36),17,PAPER))
	forecast = caption("",Rect2(382,528,516,32),16,GOLD)
	command = caption("",Rect2(24,585,205,35),21,PAPER)
	hint = caption("",Rect2(60,622,72,29),15,MUTED)
	discard_count = caption("",Rect2(156,622,74,29),15,MUTED)
	restart = make_button("重新开局",Rect2(57,659,140,35))
	restart.pressed.connect(reset_match)
	supply_button = make_button("",Rect2(1047,590,185,44))
	supply_button.pressed.connect(buy_card)
	advance = make_button("",Rect2(1047,648,185,48))
	advance.add_theme_stylebox_override("normal",button_style(Color("#754532"),GOLD))
	advance.pressed.connect(confirm)
	build_panels()

func build_panels() -> void:
	detail_title = caption("", Rect2(15,10,234,32),20,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	detail_body = caption("", Rect2(15,45,234,1),15,PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	detail_body.add_theme_constant_override("line_spacing",4)
	detail_title.reparent(details,false)
	detail_body.reparent(details,false)
	var plate := Panel.new()
	plate.position = Vector2(410,199)
	plate.size = Vector2(460,168)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel",button_style(Color("#171932"),GOLD))
	result.add_child(plate)
	result_title = caption("",Rect2(0,20,460,64),38,PAPER)
	result_body = caption("",Rect2(0,92,460,50),18,MUTED)
	result_title.reparent(plate,false)
	result_body.reparent(plate,false)
	for button in [restart,advance,supply_button]:
		button.add_theme_stylebox_override("disabled",button_style(Color("#1b1c31"),Color("#464563")))
		button.add_theme_color_override("font_disabled_color",Color("#a2a0b6"))
	advance.add_theme_stylebox_override("hover",button_style(Color("#92582e"),Color("#ffda95")))
	advance.add_theme_font_size_override("font_size",19)

func inspect_piece(index: int, cell) -> void:
	if dragging or stage not in [Stage.EXCHANGE,Stage.PLAN]:
		index = -1
		cell = null
	if index == focus_card and cell == focus_cell:
		return
	focus_card = index
	focus_cell = cell
	details.visible = index >= 0 or (cell != null and cell.unit != null)
	if not details.visible:
		return
	var in_hand := index >= 0
	var kind: int = blue.hand[index] if in_hand else cell.card_kind
	var data = types[kind]
	var tint := Color("#88daff")
	details.position = Vector2(24 if in_hand or cell.team == 0 else 992,124)
	if in_hand:
		detail_title.text = "%s    ·    %d 战势" % [card_name(kind),cost_of(kind)]
		if data is Spell:
			tint = Spell.TINTS[data.effect]
			detail_body.text = "法术卡\n" + data.instruction().replace("亮牌后","")
		else:
			detail_body.text = "士兵卡    攻击 %d    生命 %d\n射程 %s 格，范围内自动反击\n下次获得行动权后可移动和攻击" % [data.attack,data.max_hp,range_text(kind)]
		if stage == Stage.PLAN and not card_enabled(kind):
			detail_body.text += "\n当前没有可用目标"
	else:
		var unit = cell.unit
		if unit.team == 1:
			tint = Color("#ffac93")
		detail_title.text = "%s  ·  %s%s" % [coordinate(cell),"蓝方" if unit.team == 0 else "红方",card_name(kind)]
		detail_body.text = "攻击 %d    生命 %d / %d\n攻击距离 %s 格" % [data.attack,unit.hp,data.max_hp,range_text(kind)]
		if unit.frozen > 0:
			detail_body.text += "\n冻结剩余 %d 个行动阶段" % unit.frozen
		elif newly_deployed.has(unit):
			detail_body.text += "\n新兵 · 下次获得行动权后可行动"
		elif unit.team == side:
			detail_body.text += "\n%s    %s" % ["已移动" if moved.has(unit) else "可移动","攻击已用" if spent_attack.has(unit) else "可攻击"]
		else:
			detail_body.text += "\n射程内自动反击，不消耗战势"
	detail_title.add_theme_color_override("font_color",tint)
	detail_body.reset_size()
	detail_body.size.x = 234
	details.size.y = 57 + detail_body.get_minimum_size().y
	details.add_theme_stylebox_override("panel",button_style(Color("#13172af7"),tint))

func range_text(kind: int) -> String:
	var limits: Vector2i = RANGE[kind]
	return str(limits.x) if limits.x == limits.y else "%d–%d" % [limits.x,limits.y]

func begin_round() -> void:
	motion.reset()
	resolving_cost = 0
	resolving_siege = false
	clear_selection()
	swaps.clear()
	moved.clear()
	spent_attack.clear()
	newly_deployed.clear()
	stalled = 0
	acted = false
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
		status.text = "消耗 %d 战势抽 1 张牌，空手接权时免费补 1 张" % supply_price()
	elif stage == Stage.PLAN:
		change_side(pass_value)
	elif stage == Stage.END:
		reset_match()

func animate_draw(first: int) -> void:
	for i in range(first,cards.size()):
		motion.deal(cards[i],make_card_face(blue.hand[i]),i-first)
	motion.deal_delay = 0.0

func show_discard(team: int, kind: int, point: Vector2) -> void:
	var face := make_card_face(kind)
	if team == 1 and types[kind] is Stats:
		var portrait = face.get_child(0)
		portrait.side = 1
		portrait.queue_redraw()
	motion.discard(face,point,team)

func show_overflow(kind: int, index: int) -> void:
	motion.overflow(make_card_face(kind),index)

# 从当前行动方的角度计算。负数表示换手后的对方战势，零仍归当前方。
func after_cost(cost: int, lethal := false) -> int:
	var left := balance - cost
	if lethal:
		return maxi(0, left)
	return left if left >= 0 else -maxi(minimum, -left)

func supply_price() -> int:
	return clampi(rules.supply_cost, 1, 5)

func cost_of(kind: int) -> int:
	return clampi(types[kind].cost,1,5)

func card_enabled(kind: int) -> bool:
	return slots.any(func(cell): return card_target(kind,cell))

func army(team: int) -> Array:
	return slots.filter(func(cell): return cell.unit != null and cell.unit.team == team)

func coords(slot) -> Vector2i:
	return Vector2i(slot.team*3 + slot.get_index()%3, slot.get_index()/3)

func distance(a,b) -> int:
	var offset := (coords(a)-coords(b)).abs()
	return offset.x+offset.y

func ready_unit(cell) -> bool:
	return cell != null and cell.unit != null and cell.unit.team == side and cell.unit.frozen == 0 and not newly_deployed.has(cell.unit)

func in_reach(origin, d: int) -> bool:
	var limits: Vector2i = RANGE[origin.card_kind]
	return d >= limits.x and d <= limits.y

func can_counter(defender, attacker) -> bool:
	return defender.unit.frozen == 0 and defender.unit.team != attacker.unit.team and in_reach(defender, distance(defender, attacker))

func combat_preview(origin, target) -> String:
	var attack: int = origin.unit.stats.attack
	var remaining := maxi(0, target.unit.hp - attack)
	var text := "%s %s  %d → %d" % [coordinate(target), card_name(target.card_kind), target.unit.hp, remaining]
	if not can_counter(target, origin):
		return text + ("   ·   冻结，无法反击" if target.unit.frozen else "   ·   射程外，不反击")
	var back: int = target.unit.stats.attack
	var left := maxi(0, origin.unit.hp - back)
	text += "   ·   反击 %d   ·   %s %s  %d → %d" % [back, coordinate(origin), card_name(origin.card_kind), origin.unit.hp, left]
	if left == 0:
		text += "   ·   双方阵亡" if remaining == 0 else "   ·   攻击方阵亡"
	return text

func can_strike(origin, target) -> bool:
	if not ready_unit(origin) or spent_attack.has(origin.unit):
		return false
	var d: int
	if target == castles[1-side]:
		d = 6-coords(origin).x if side == 0 else coords(origin).x+1
	elif target and target.unit and target.unit.team != side:
		d = distance(origin,target)
	else:
		return false
	return in_reach(origin, d)

func can_step(origin, cell) -> bool:
	return ready_unit(origin) and not moved.has(origin.unit) and not cell.unit and distance(origin,cell)==1

func card_target(kind:int, cell) -> bool:
	if not cell:
		return false
	var data = types[kind]
	if data is Spell:
		if data.effect == Effect.RAIN:
			return cell.team != side and not affected_slots(data,cell).is_empty()
		if not cell.unit:
			return false
		if data.effect == Effect.HEAL:
			return cell.unit.team == side and cell.unit.hp < cell.unit.stats.max_hp
		return cell.unit.team != side
	return not cell.unit and cell.team == side and coords(cell).x in [0,1,4,5] and army(side).size() < unit_limit

func affected_slots(spell: Spell, slot) -> Array:
	if spell.effect != Effect.RAIN:
		return [slot]
	return super.affected_slots(spell,slot).filter(func(cell): return cell.unit and cell.unit.team != side)

func valid_destination(cell) -> bool:
	if stage != Stage.PLAN or not cell:
		return false
	if selected >= 0:
		return card_target(blue.hand[selected],cell)
	return source != null and (can_step(source,cell) or can_strike(source,cell))

func refresh_ui() -> void:
	motion.cancel_arrivals()
	aim = null
	focus_card = -1
	focus_cell = null
	details.hide()
	result.visible = stage == Stage.END
	phase.visible = not result.visible
	forecast.visible = not result.visible
	status.visible = not result.visible and not banner.visible
	restart.visible = not result.visible
	var planning := stage == Stage.PLAN
	var team_name := "蓝方" if side == 0 else "红方"
	phase.text = "第 %d 轮   ·   %s" % [round_number, "起手换牌" if stage == Stage.EXCHANGE else "%s行动   战势 %d" % [team_name,balance]]
	phase.add_theme_color_override("font_color",PAPER if stage == Stage.EXCHANGE else (Color("#9ae4ff") if side == 0 else Color("#ffb099")))
	if stage == Stage.END:
		result_title.text = status.text
		var winner_tint := Color("#9ae4ff") if castles[1].hp == 0 else Color("#ffac93")
		result_title.add_theme_color_override("font_color",winner_tint if castles[0].hp * castles[1].hp == 0 else GOLD)
		result_body.text = "第 %d 轮   ·   蓝堡 %d    红堡 %d" % [round_number,castles[0].hp,castles[1].hp]
		result.modulate.a = 0
		result.create_tween().tween_property(result,"modulate:a",1.0,0.28)
	energy.text = "蓝军   %d / %d" % [army(0).size(),unit_limit]
	opponent.text = "红军   %d / %d" % [army(1).size(),unit_limit]
	carry.text = "移动 %d   ·   攻击 %d" % [step_cost, strike_cost]
	piles.text = "手牌 %d    牌库 %d" % [red.hand.size(),red.deck.size()]
	command.text = "手牌   %d / %d" % [blue.hand.size(),rules.hand_limit]
	hint.text = "牌库 %d" % blue.deck.size()
	discard_count.text = "弃牌 %d" % blue.discard.size()
	restart.disabled = stage == Stage.BATTLE
	supply_button.text = "抽 1 张   ·   %d 战势" % supply_price()
	if planning and not can_draw(blue):
		supply_button.text = "手牌已满" if blue.hand.size() >= rules.hand_limit else "无牌可抽"
	supply_button.disabled = not planning or not can_draw(blue)
	advance.disabled = stage == Stage.BATTLE
	advance.text = ["保留全部" if swaps.is_empty() else "换掉 %d 张" % swaps.size(),"主动让权","行动中","再来一局"][stage]
	gauge.move_to(-balance if side == 0 else balance)
	for card in cards:
		$HUD.remove_child(card)
		card.queue_free()
	cards.clear()
	for i in blue.hand.size():
		add_card(i)
	for cell in slots:
		cell.available = valid_destination(cell)
	overlay.queue_redraw()
	gauge.preview(99)
	forecast.text = ""
	refresh_castles()

func draw_indicators() -> void:
	if marked_cell:
		var center: Vector2 = overlay.to_local(marked_cell.global_position) + Vector2(22,17)
		var radius := roundf(29 - 9 * mark_progress)
		var color := Color("#95ecff") if side == 0 else Color("#ffac85")
		for x in [-1,1]:
			for y in [-1,1]:
				var corner := center + Vector2(x * radius, y * (radius - 4))
				overlay.draw_line(corner, corner - Vector2(x * 8,0), color, 2)
				overlay.draw_line(corner, corner - Vector2(0,y * 8), color, 2)
	for cell in slots:
		var p: Vector2 = overlay.to_local(cell.global_position)
		if cell == source:
			overlay.draw_rect(Rect2(p+Vector2(1,3),Vector2(42,31)),GOLD,false,1)
		if not cell.unit:
			continue
		var unit = cell.unit
		if cell.available:
			overlay.draw_rect(Rect2(p+Vector2(2,3),Vector2(40,30)),Color("#ff9573") if unit.team else Color("#77efa6"),false,2)
		if unit.team == side and stage != Stage.END:
			var mobile: bool = ready_unit(cell) and not moved.has(unit)
			var armed: bool = ready_unit(cell) and not spent_attack.has(unit)
			var move_tint := Color("#82f8fa") if mobile else Color("#24233b")
			var attack_tint := GOLD if armed else Color("#24233b")
			overlay.draw_polyline([p+Vector2(4,13),p+Vector2(6,10),p+Vector2(8,13)],move_tint,1.7)
			overlay.draw_colored_polygon([p+Vector2(6,16),p+Vector2(9,19),p+Vector2(6,22),p+Vector2(3,19)],attack_tint)
	if source and can_strike(source,castles[1]):
		overlay.draw_arc(Vector2(554,202),31,0,TAU,32,GOLD,2)
	if source and aim:
		var start: Vector2 = overlay.to_local(source.global_position) + Vector2(22,17)
		var end: Vector2 = Vector2(554,202) if aim == castles[1] else overlay.to_local(aim.global_position) + Vector2(22,17)
		var direction := start.direction_to(end)
		var tip := end - direction * 12
		var tint := Color("#ffac72") if aim == castles[1] or aim.unit else Color("#8ceaff")
		overlay.draw_dashed_line(start + direction * 12, tip, tint, 1.5, 4)
		for angle in [-0.55,0.55]:
			overlay.draw_line(tip, tip - direction.rotated(angle)*6, tint, 2)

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
	var first: int = player.hand.size()
	player.draw_cards(1)
	refresh_ui()
	status.text = "%s抽取 1 张牌" % ("蓝方" if side == 0 else "红方")
	if side == 0:
		var wait_time: float = motion.duration + motion.deal_delay
		animate_draw(first)
		await get_tree().create_timer(wait_time + 0.06).timeout
	else:
		await banner.present(side, "红方抽牌   ·   消耗 %d 战势" % resolving_cost, 0.72).finished
	commit(resolving_cost)

func commit(cost: int) -> void:
	clear_selection()
	acted = true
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
	stalled = 0 if acted else stalled+1
	acted = false
	for cell in army(side):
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
	if stalled >= 6:
		stage = Stage.END
		status.text = "连续三轮未行动 · 平局"
		refresh_ui()
		return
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
	handing_over = false
	stage = Stage.PLAN if side == 0 else Stage.BATTLE
	status.text = "蓝方行动 · 选择手牌或士兵" if side == 0 else "红方行动中"
	refresh_ui()
	if side == 1:
		enemy_turn()

func play_card(index:int, cell) -> void:
	var player = players[side]
	var kind: int = player.hand.pop_at(index)
	resolving_cost = cost_of(kind)
	stage = Stage.BATTLE
	clear_selection()
	refresh_ui()
	var is_spell := types[kind] is Spell
	var title := "%s%s%s   ·   %s" % ["蓝方" if side == 0 else "红方", "施放" if is_spell else "部署", card_name(kind), coordinate(cell)]
	banner.present(side, title, banner.windup_seconds + (magic.cast_seconds if is_spell else 0.54))
	marked_cell = cell
	var cue := create_tween()
	cue.tween_method(func(t: float):
		mark_progress = t
		overlay.queue_redraw()
	, 0.0, 1.0, banner.windup_seconds)
	await cue.finished
	marked_cell = null
	overlay.queue_redraw()
	if types[kind] is Spell:
		queue_cast(side,kind,cell)
		await resolve_spells()
		await get_tree().create_timer(0.22).timeout
	else:
		deploy(cell,kind)
		newly_deployed[cell.unit] = true
		overlay.queue_redraw()
		var landing := create_tween()
		cell.unit.position.y -= 13
		cell.unit.modulate.a = 0
		landing.tween_property(cell.unit,"position:y",27.0,0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		landing.parallel().tween_property(cell.unit,"modulate:a",1.0,0.25)
		landing.tween_interval(0.2)
		await landing.finished
	commit(resolving_cost)

func order(origin, target) -> void:
	var attacking := can_strike(origin,target)
	if not attacking and (target == castles[1-side] or not can_step(origin, target)):
		return
	var unit = origin.unit
	resolving_cost = strike_cost if attacking else step_cost
	resolving_siege = target == castles[1-side] and target.hp <= unit.stats.attack
	stage = Stage.BATTLE
	clear_selection()
	refresh_ui()
	if attacking:
		var siege: bool = target == castles[1-side]
		var defender = target if siege else target.unit
		var point: Vector2 = defender.to_global(Vector2(0,196) if siege else Vector2(0,-9))
		var damage := {defender:unit.stats.attack}
		var counter := not siege and can_counter(target, origin)
		if not siege:
			status.text = combat_preview(origin, target)
		if counter:
			damage[unit] = defender.stats.attack
			defender.strike()
		spent_attack[unit] = true
		unit.strike()
		await $PixelField/Effects.play(unit.to_global(Vector2(0,-9)),point,unit.stats.attack,defender,unit if counter else null)
		await apply_damage(damage)
		commit(resolving_cost)
	else:
		moved[unit] = true
		target.unit = unit
		target.card_kind = origin.card_kind
		unit.reparent(target,true)
		origin.unit = null
		origin.card_kind = -1
		origin.queue_redraw()
		target.queue_redraw()
		await create_tween().tween_property(unit,"position",Vector2(22,27),0.4).set_trans(Tween.TRANS_SINE).finished
		commit(resolving_cost)

func enemy_turn() -> void:
	while side == 1 and stage == Stage.BATTLE:
		await get_tree().create_timer(0.6).timeout
		var action := choose_enemy_action()
		if action.is_empty():
			change_side(pass_value)
		elif action.has("draw"):
			await draw_for_momentum()
		elif action.has("card"):
			await play_card(action.card,action.cell)
		else:
			await order(action.origin, action.cell)

func choose_enemy_action() -> Dictionary:
	for origin in army(1):
		for cell in [castles[0]] + army(0):
			if can_strike(origin,cell):
				return {"origin":origin,"cell":cell}
	for index in red.hand.size():
		var kind: int = red.hand[index]
		if types[kind] is Spell:
			for cell in slots:
				if card_target(kind,cell):
					return {"card":index,"cell":cell}
	for origin in army(1):
		for cell in slots:
			if can_step(origin,cell) and coords(cell).x < coords(origin).x:
				return {"origin":origin,"cell":cell}
	for index in red.hand.size():
		var kind: int = red.hand[index]
		if types[kind] is Spell:
			continue
		for col in [4,5]:
			for cell in slots:
				if coords(cell).x == col and card_target(kind,cell):
					return {"card":index,"cell":cell}
	if can_draw(red):
		return {"draw":true}
	return {}

func hand_hitbox(i: int) -> Rect2:
	var bounds := Rect2(card_position(i), cards[i].size)
	return bounds.merge(cards[i].get_rect()) if i == focus_card else bounds

func _process(_delta: float) -> void:
	var point := get_viewport().get_mouse_position()
	var cell = slot_at(point) if stage == Stage.PLAN else null
	update_aim(cell, on_castle(point))
	if highlighted != cell:
		if highlighted:
			highlighted.hovered = false
			highlighted.queue_redraw()
		highlighted = cell
		if cell:
			cell.hovered = true
			cell.queue_redraw()
	var over_card := -1
	for i in cards.size():
		if not cards[i].visible or (dragging and i == grabbed):
			continue
		var p := card_position(i)
		if not dragging and stage in [Stage.EXCHANGE,Stage.PLAN] and hand_hitbox(i).has_point(point):
			p.y -= 6
			over_card = i
		cards[i].position = p
	inspect_piece(over_card,cell)
	update_forecast(point, over_card, cell)
	var spell := selected_spell()
	var area := affected_slots(spell,cell) if spell and valid_destination(cell) else []
	if area != magic.preview:
		magic.preview = area
		if spell:
			magic.preview_tint = Spell.TINTS[spell.effect]
		magic.queue_redraw()

func update_forecast(point: Vector2, over_card: int, cell) -> void:
	var ghost := 99
	var message := ""
	var cost := 0
	var lethal := false
	if stage == Stage.EXCHANGE:
		message = "战势越过零点后换手，对方至少获得 %d 点" % minimum
	elif stage == Stage.BATTLE:
		cost = resolving_cost
		lethal = resolving_siege
		if handing_over:
			message = "行动权交接中"
	elif stage == Stage.PLAN:
		if not dragging and advance.get_global_rect().has_point(point):
			ghost = pass_value
			message = "主动让权  ·  红方获得 %d 点战势" % pass_value
		elif not dragging and supply_button.get_global_rect().has_point(point):
			if not supply_button.disabled:
				cost = supply_price()
		elif over_card >= 0:
			var kind: int = blue.hand[over_card]
			if card_enabled(kind):
				cost = cost_of(kind)
			else:
				message = "当前没有可用目标"
		elif selected >= 0:
			if aim:
				cost = cost_of(blue.hand[selected])
			elif cell or dragging or on_castle(point):
				message = "请选择高亮目标"
			elif card_enabled(blue.hand[selected]):
				cost = cost_of(blue.hand[selected])
		elif source and aim:
			var siege: bool = aim == castles[1]
			cost = strike_cost if siege or aim.unit else step_cost
			lethal = siege and aim.hp <= source.unit.stats.attack
		else:
			message = "青色箭头可移动   ·   金色菱形可攻击   ·   右键取消"
	if cost > 0:
		var outcome := after_cost(cost, lethal)
		ghost = -outcome if side == 0 else outcome
		var actor := "蓝方" if side == 0 else "红方"
		var opponent_name := "红方" if side == 0 else "蓝方"
		message = "%s %d − %d" % [actor, balance, cost]
		if lethal:
			message += "  ·  城堡被击破，对局结束"
		elif outcome == 0:
			message += " = 0  ·  %s仍可行动一次" % actor
		elif outcome > 0:
			message += " = %d  ·  %s继续行动" % [outcome, actor]
		else:
			message += "  ·  越线 %d 点" % (cost - balance)
			message += "  ·  %s%s %d 点" % [opponent_name, "保底" if -outcome > cost - balance else "获得", -outcome]
	gauge.preview(ghost)
	if forecast.text != message:
		forecast.text = message

func on_castle(point:Vector2) -> bool:
	return Rect2(990,210,245,303).has_point(point)

func _input(event: InputEvent) -> void:
	if stage not in [Stage.PLAN,Stage.EXCHANGE]:
		return
	if event is InputEventMouseMotion and grabbed >= 0:
		if event.position.distance_to(press_point)>6:
			dragging = true
			cards[grabbed].position = event.position-Vector2(44,124)
			cards[grabbed].z_index = 5
			cards[grabbed].modulate.a = 0.72
		return
	if event is not InputEventMouseButton:
		return
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		clear_selection()
		status.text = "选择手牌或场上的蓝方士兵" if stage == Stage.PLAN else "选择要换掉的牌"
		refresh_ui()
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	var cell = slot_at(event.position)
	if not event.pressed:
		if grabbed >= 0:
			grabbed = -1
			get_viewport().set_input_as_handled()
			if dragging:
				dragging = false
				if valid_destination(cell):
					play_card(selected,cell)
				else:
					clear_selection()
					refresh_ui()
		return
	for i in cards.size():
		if not cards[i].visible or not hand_hitbox(i).has_point(event.position):
			continue
		get_viewport().set_input_as_handled()
		if stage == Stage.EXCHANGE:
			if i in swaps:
				swaps.erase(i)
			elif swaps.size() < blue.deck.size():
				swaps.append(i)
		else:
			clear_selection()
			grabbed = i
			selected = i
			press_point = event.position
			var spell := selected_spell()
			status.text = spell.instruction().replace("亮牌后","") if spell else "部署到 A、B 列 · 下次获得行动权后可移动和攻击"
			if not slots.any(func(target): return valid_destination(target)):
				status.text = "当前没有合法目标 · 右键取消"
		refresh_ui()
		return
	if stage != Stage.PLAN:
		return
	if source and on_castle(event.position) and can_strike(source,castles[1]):
		order(source,castles[1])
	elif valid_destination(cell):
		if selected >= 0:
			play_card(selected,cell)
		else:
			order(source,cell)
	elif cell and newly_deployed.has(cell.unit):
		status.text = "新兵待命 · 下次获得行动权后可移动和攻击"
	elif ready_unit(cell):
		clear_selection()
		source = cell
		status.text = unit_summary(cell)
		refresh_ui()
