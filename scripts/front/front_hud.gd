extends RefCounted

const Controller = preload("res://scripts/front/front.gd")
const Spell = preload("res://scripts/cards/spell.gd")
const Stats = preload("res://scripts/cards/stats.gd")
const EffectText = preload("res://scripts/presentation/effect_text.gd")

var front: Controller
var show_prompts := true

const CourtFrame = preload("res://scripts/court/court_frame.gd")
const Cinematic = preload("res://scripts/presentation/cinematic.gd")
const BLUE := Color("#90e3ff")
const RED := Color("#ffae98")
const GOLD := Color("#ffdc93")
const DETAIL_WIDTH := 286
const DETAIL_TEXT := DETAIL_WIDTH-32

var discard_count: Label
var round_label: Label
var balance_label: Label

var command: Label

var hint: Label

var detail_title: Label
var detail_badge: EffectText
var detail_values: EffectText
var detail_body: EffectText
var detail_effect: EffectText
var detail_action: EffectText
var ending: Cinematic

var focus_cell = null


func _init(scene: Controller) -> void:
	front = scene


func build_hud() -> void:
	front.card_discarded.connect(show_discard)
	front.mine.recycled.connect(front.motion.shuffle_cards)
	front.mine.overflowed.connect(show_overflow)
	front.overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	front.overlay.draw.connect(front.draw_indicators)
	front.phase = front.caption("",Rect2(470,0,340,34),21,front.PAPER)
	var emphasis := front._battle_hud.font.duplicate() as SystemFont
	emphasis.font_weight = 700
	front.phase.add_theme_font_override("font",emphasis)
	round_label = front.caption("",Rect2(8,0,100,34),18,GOLD)
	var balance_title := front.caption("战势",Rect2(246,0,50,34),18,front.PAPER)
	balance_label = front.caption("",Rect2(294,0,28,34),24,Color("#ffd35f"))
	balance_label.add_theme_font_override("font",emphasis)
	for label in [round_label,balance_title,balance_label]:
		label.reparent(front.phase,false)
	front.energy = front.caption("",Rect2(84,7,178,38),22,BLUE)
	front.opponent = front.caption("",Rect2(1018,7,178,38),22,RED)
	front.carry = front.caption("",Rect2(84,55,178,32),16,front.MUTED)
	front.piles = front.caption("",Rect2(1018,55,178,32),16,front.MUTED)
	front.status = prompt(Rect2(306,116,668,48),front.PAPER)
	for i in 3:
		front.caption(["蓝方召唤区","交战前线","红方召唤区"][i],Rect2(354+192*i,175,188,36),18,[BLUE,GOLD,RED][i])
	for col in 6:
		front.caption("ABCDEF"[col], Rect2(356+96*col,224,88,21),14,front.MUTED)
	for row in 3:
		front.caption(str(row+1),Rect2(322,278+84*row,30,28),16,front.GOLD)
		front.caption(str(row+1),Rect2(928,278+84*row,30,28),16,front.GOLD)
	for i in 2:
		front.castle_labels.append(front.caption("",Rect2(47+936*i,521,250,36),18,front.PAPER))
	front.forecast = prompt(Rect2(386,528,508,36),GOLD)
	command = front.caption("",Rect2(24,583,200,35),20,front.PAPER)
	hint = front.caption("",Rect2(59,622,68,29),15,BLUE)
	var deck_button := front.make_button("", Rect2(30,618,98,35))
	front.get_node("HUD").move_child(deck_button, hint.get_index())
	deck_button.add_theme_stylebox_override("normal",front.button_style(Color("#12182f"),Color("#445270")))
	deck_button.add_theme_stylebox_override("hover",front.button_style(Color("#243d60"),BLUE))
	deck_button.accessibility_name = "卡牌一览"
	deck_button.mouse_entered.connect(func(): hint.text = "查看卡牌")
	deck_button.mouse_exited.connect(func(): hint.text = "牌库 %d" % front.mine.deck.size())
	deck_button.pressed.connect(front.catalog_requested.emit)
	discard_count = front.caption("",Rect2(156,622,66,29),15,front.MUTED)
	front.restart = front.make_button("暂停   Esc",Rect2(51,654,152,43))
	front.restart.pressed.connect(func(): front.menu_requested.emit())
	front.supply_button = front.make_button("",Rect2(1047,590,185,44))
	front.supply_button.pressed.connect(front.buy_card)
	front.advance = front.make_button("",Rect2(1047,648,185,48))
	front.advance.pressed.connect(front.confirm)
	build_panels()


func prompt(rect: Rect2, tint: Color) -> EffectText:
	var line = EffectText.place(front.get_node("HUD"),rect,front._battle_hud.font,"",16,tint)
	var panel := front.button_style(Color("#10132df5"),Color("#66546a"))
	panel.set_corner_radius_all(6)
	panel.corner_detail = 1
	panel.anti_aliasing = false
	panel.content_margin_left = 10
	panel.content_margin_right = 10
	panel.content_margin_top = 1
	panel.content_margin_bottom = 1
	line.background = panel
	line.hide()
	return line


func decorate(button: Button, primary := false) -> void:
	var trim := CourtFrame.new()
	trim.host_button = button
	trim.primary = primary
	trim.accent = GOLD if primary else Color("#b59060")
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trim.focus_mode = Control.FOCUS_NONE
	trim.show_behind_parent = true
	trim.size = button.size
	button.add_child(trim)
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		var body := StyleBoxEmpty.new()
		if state in ["pressed","hover_pressed"]:
			body.content_margin_top = 4
		button.add_theme_stylebox_override(state,body)
	button.add_theme_color_override("font_disabled_color",Color("#a7aac3"))
	button.add_theme_color_override("font_hover_color",Color("#fff6d5"))


func build_panels() -> void:
	front.details.size.x = DETAIL_WIDTH
	detail_title = front.caption("",Rect2(16,7,160,32),20,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	detail_title.reparent(front.details,false)
	var font := front._battle_hud.font
	detail_badge = EffectText.place(front.details,Rect2(184,7,86,32),font,"",18,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	detail_values = EffectText.place(front.details,Rect2(16,45,DETAIL_TEXT,31),font,"",17,front.PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	detail_body = EffectText.place(front.details,Rect2(16,76,DETAIL_TEXT,0),font,"",15,front.MUTED,HORIZONTAL_ALIGNMENT_LEFT)
	detail_effect = EffectText.place(front.details,Rect2(16,76,DETAIL_TEXT,26),font,"",17,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	detail_action = EffectText.place(front.details,Rect2(16,76,DETAIL_TEXT,0),font,"",15,front.PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	detail_body.line_gap = 5
	detail_action.line_gap = 5
	front.details.draw.connect(draw_detail)
	front.result.size.y = 720
	front.result.color = Color.TRANSPARENT
	front.result.mouse_filter = Control.MOUSE_FILTER_STOP
	ending = Cinematic.new()
	front.result.add_child(ending)
	var plate := Control.new()
	plate.size = Vector2(476,300)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ending.report = plate
	ending.add_child(plate)
	front.result_title = front.caption("",Rect2(0,0,476,42),25,front.PAPER)
	front.result_body = front.caption("",Rect2(0,49,476,36),18,front.PAPER)
	front.result_title.reparent(plate,false)
	front.result_body.reparent(plate,false)
	var home := front.make_button("返回主菜单",Rect2(106,198,264,54))
	var again := front.make_button("再来一局",Rect2(106,124,264,58))
	home.reparent(plate,false)
	again.reparent(plate,false)
	home.name = "ReturnHome"
	home.add_theme_font_size_override("font_size",19)
	again.add_theme_font_size_override("font_size",21)
	home.pressed.connect(func(): front.menu_requested.emit())
	if front.net:
		again.hide()
		home.position.y = 124
	again.name = "PlayAgain"
	again.pressed.connect(front.replay)
	for button in [home,again,front.restart,front.advance,front.supply_button]:
		decorate(button,button == front.advance or button == again or (button == home and front.net != null))
	front.advance.add_theme_font_size_override("font_size",19)
	front.supply_button.add_theme_font_size_override("font_size",17)


func draw_detail() -> void:
	var tint := detail_title.get_theme_color("font_color")
	front.details.draw_rect(Rect2(2,2,DETAIL_WIDTH-4,41),Color(tint,0.12))
	front.details.draw_rect(Rect2(2,42,DETAIL_WIDTH-4,1),Color(tint,0.45))
	if detail_effect.visible:
		front.details.draw_rect(Rect2(16,detail_effect.position.y-7,DETAIL_TEXT,1),Color(GOLD,0.32))


func follow_pointer(point: Vector2) -> void:
	var panel := front.details
	var position: Vector2
	if front.focus_card >= 0:
		# Leave the forecast and the whole hand readable.
		var lift := (front.hand_hitbox(front.focus_card).end.y - point.y) * 0.3
		var bottom := front.forecast.position.y - 10.0 - lift
		position = Vector2(point.x - panel.size.x * 0.5, bottom - panel.size.y)
	else:
		position = unit_detail_position(point, panel.size)
	var bounds := front.get_viewport().get_visible_rect().grow(-12.0)
	panel.position = position.round().clamp(bounds.position, bounds.end - panel.size)


func unit_detail_position(point: Vector2, size: Vector2) -> Vector2:
	var tile: Rect2 = focus_cell.get_global_transform_with_canvas() * front.SLOT_RECT
	# Stay outside the hovered tile and away from the selected soldier's line of sight.
	var dx := front.coords(focus_cell).x - front.coords(front.source).x if front.source else 0
	var left: bool = focus_cell.team == 0 if dx == 0 else dx < 0
	var x := tile.end.x + 12.0 + (point.x - tile.position.x) * 0.5
	if left:
		x = tile.position.x - size.x - 12.0 - (tile.end.x - point.x) * 0.5
	# Keep even tall panels moving between the order strip and the castle health bars.
	var bottom := 490.0
	var top := minf(front.status.get_rect().end.y + 4.0, bottom - size.y)
	var y := remap(clampf(point.y, top, bottom), top, bottom, top, bottom - size.y)
	return Vector2(x,y)


func inspect_piece(index: int, cell) -> void:
	if not front.show_details or front.dragging or front.stage not in [front.Stage.EXCHANGE,front.Stage.PLAN]:
		index = -1
		cell = null
	if index == front.focus_card and cell == focus_cell:
		return
	front.focus_card = index
	focus_cell = cell
	front.details.visible = index >= 0 or (cell != null and cell.unit != null)
	if not front.details.visible:
		return
	var in_hand := index >= 0
	var kind: int = front.mine.hand[index] if in_hand else cell.card_kind
	var data = front.types[kind]
	var tint := BLUE if front.local_team == 0 else RED
	var notes := PackedStringArray()
	detail_effect.text = ""
	detail_action.text = ""
	if in_hand:
		detail_title.text = front.card_name(kind)
		var direct_cost := front.orders.price(clampi(data.cost,1,5),front.local_team,front.direct_order(kind))
		detail_badge.text = "[cost]%d" % direct_cost
		if data is Spell:
			tint = front.Spell.TINTS[data.effect]
			detail_values.text = "施法范围  " + data.card_range()
			notes.append(data.instruction())
		else:
			detail_values.text = data.card_preview(front.range_text(kind))
			if front.orders.active(front.local_team,front.Orders.DRUM):
				notes.append("战鼓擂动 · 可立即普通移动")
		var action := front.effect_of(kind)
		if data is Spell and front.orders.active(front.local_team,front.Orders.BAN):
			notes.append("[seal]魔法禁区 · 仅可直接施法")
			action = front.Tactics.NONE
		if action != front.Tactics.NONE:
			var base_price := front._front_targeting.attachment_or_command_cost(kind)
			var price := front.orders.price(base_price,front.local_team,front.Orders.COMMAND)
			detail_effect.text = front.Tactics.card_action_header(action,direct_cost,price)
			detail_action.text = "目标  %s\n%s" % [front.Tactics.action_target(action),front.tactics.describe(action)]
		if front.stage == front.Stage.PLAN and front.can_input() and not front.card_enabled(kind):
			notes.append("暂无可用目标")
	else:
		var unit = cell.unit
		tint = BLUE if unit.team == 0 else RED
		detail_title.text = "%s%s" % ["蓝方" if unit.team == 0 else "红方",front.card_name(kind)]
		detail_badge.text = front.coordinate(cell)
		var reach := front._front_targeting.range_text(kind,unit.boon == front.Tactics.SUPPORT)
		detail_values.text = data.card_preview(reach,unit.hp)
		# Pair simultaneous states so the panel fits between the orders and castle health bar.
		if unit.shield > 0 and unit.rooted:
			notes.append("[shield]%d/%d    [root]定身" % [unit.shield,front.Tactics.SHIELD_CAP])
		elif unit.shield > 0:
			notes.append("[shield]%d/%d" % [unit.shield,front.Tactics.SHIELD_CAP])
		elif unit.rooted:
			notes.append("[root]定身 · 无法移动或突进")
		if unit.sealed and unit.healing_blocked:
			notes.append("[seal]永久封魔    [wound]永久禁疗")
		elif unit.sealed:
			notes.append("[seal]永久封魔 · 禁止新法术附着")
		elif unit.healing_blocked:
			notes.append("[wound]永久禁疗")
		if unit.frozen > 0:
			notes.append("[frost]冻结剩余 %d 个行动阶段" % unit.frozen)
		elif front.newly_deployed.has(unit) and front._front_targeting.mobile(cell):
			notes.append("战鼓擂动 · 仅可移动")
		elif unit.team == front.side:
			var used := PackedStringArray()
			if front.moved.has(unit):
				used.append("[move]已移动")
			elif front.has_attacked(unit):
				used.append("[move]无法移动")
			if front.spent_attack.has(unit):
				used.append("[attack]攻击已用")
			if not used.is_empty():
				notes.append("    ".join(used))
		if unit.boon == front.Tactics.LIGHTNING:
			detail_effect.text = front.Tactics.action_title(unit.boon)
			detail_effect.text += " · 首次触发护盾 +%d" % front.Tactics.LIGHTNING_SHIELD if unit.lightning_shield_ready() else " · 护盾已触发"
			var remaining := PackedStringArray()
			if unit.lightning_move:
				remaining.append("下次普通移动免费，距离 +1 格")
			if unit.lightning_attack:
				remaining.append("下次主动攻击伤害 +%d" % front.Tactics.LIGHTNING_BONUS)
			detail_action.text = "\n".join(remaining)
		elif unit.boon != front.Tactics.NONE:
			detail_effect.text = front.Tactics.action_title(unit.boon)
			detail_action.text = front.tactics.describe(unit.boon,true)
	var ability := front.rules.ability(kind,true)
	if not ability.is_empty():
		notes.append(ability)
	detail_body.text = "\n".join(notes)
	detail_title.add_theme_color_override("font_color",tint)
	detail_body.size.y = detail_body.get_minimum_size().y
	detail_effect.visible = not detail_effect.text.is_empty()
	detail_action.visible = not detail_action.text.is_empty()
	var bottom := detail_body.get_rect().end.y
	if detail_effect.visible:
		detail_effect.position.y = bottom+11
		detail_action.position.y = detail_effect.get_rect().end.y+2
		detail_action.size.y = detail_action.get_minimum_size().y
		bottom = detail_action.get_rect().end.y
	# Keep non-pointer inspections beside the board.
	var edge: int = front.local_team if in_hand or front.source or front.selected >= 0 else cell.team
	front.details.size.y = bottom+11
	front.details.position = Vector2(12 if edge == 0 else 1280-12-DETAIL_WIDTH,minf(168,490-front.details.size.y))
	front.details.add_theme_stylebox_override("panel",front.button_style(Color("#101329fa"),tint))
	front.details.queue_redraw()


func animate_draw(first: int) -> void:
	for i in range(first,front.cards.size()):
		front.motion.deal(front.cards[i],front.make_card_face(front.mine.hand[i]),i-first)
	front.motion.deal_delay = 0.0


func show_discard(team: int, kind: int, point: Vector2) -> void:
	var face := front.make_card_face(kind)
	if front.types[kind] is Stats:
		var portrait = face.get_child(0)
		portrait.side = team
		portrait.queue_redraw()
	front.motion.discard(face,point,team ^ front.local_team)


func show_overflow(kind: int, index: int) -> void:
	front.motion.overflow(front.make_card_face(kind),index)


func refresh_ui() -> void:
	front.motion.cancel_arrivals()
	front.aim = null
	front.focus_card = -1
	focus_cell = null
	front.details.hide()
	var entering_result := front.stage == front.Stage.END and not front.result.visible
	front.result.visible = front.stage == front.Stage.END
	front.phase.visible = not front.result.visible
	front.forecast.hide()
	front.status.hide()
	for button in [front.restart,front.advance,front.supply_button]:
		button.visible = not front.result.visible
	var planning := front.stage == front.Stage.PLAN and front.can_input()
	var team_name := "蓝方" if front.side == 0 else "红方"
	round_label.text = "第 %d 轮" % front.round_number
	balance_label.text = str(front.balance)
	front.phase.text = "起手换牌" if front.stage == front.Stage.EXCHANGE else team_name+"行动"
	front.phase.add_theme_color_override("font_color",front.PAPER if front.stage == front.Stage.EXCHANGE else (Color("#65dcff") if front.side == 0 else Color("#ff9077")))
	if front.stage == front.Stage.END:
		front.result_title.text = front.status.text
		var winner_tint := Color("#9ae4ff") if front.castles[1].hp == 0 else Color("#ffac93")
		front.result_title.add_theme_color_override("font_color",winner_tint if front.castles[0].hp * front.castles[1].hp == 0 else front.GOLD)
		front.result_body.text = "第 %d 轮   ·   蓝堡 %d    红堡 %d" % [front.round_number,front.castles[0].hp,front.castles[1].hp]
		if entering_result:
			# GUI hit testing follows tree order, independently of the HUD z-index.
			front.result.move_to_front()
			var won := front.side == front.local_team
			ending.play(Cinematic.Shot.VICTORY if won else Cinematic.Shot.DEFEAT,1-front.side)
	front.energy.text = "蓝军"
	front.opponent.text = "红军"
	var attack_text := "攻击已用" if front.source and front.spent_attack.has(front.source.unit) else "攻击 %d" % front.attack_price(front.aim == front.castles[1-front.local_team],front.source)
	var move_text := "无法移动" if front.source and front.has_attacked(front.source.unit) else "移动 %d" % front.step_price(front.source)
	front.carry.text = "%s   ·   %s" % [move_text,attack_text]
	front.piles.text = "手牌 %d    牌库 %d" % [front.players[1-front.local_team].hand.size(),front.players[1-front.local_team].deck.size()]
	command.text = "手牌   %d / %d" % [front.mine.hand.size(),front.rules.hand_limit]
	hint.text = "牌库 %d" % front.mine.deck.size()
	discard_count.text = "弃牌 %d" % front.mine.discard.size()
	front.restart.disabled = false
	front.supply_button.text = "抽 1 张   ·   %d 战势" % front.supply_price()
	if planning and not front.can_draw(front.mine):
		front.supply_button.text = "手牌已满" if front.mine.hand.size() >= front.rules.hand_limit else "无牌可抽"
	front.supply_button.disabled = not planning or not front.can_draw(front.mine)
	front.advance.disabled = not front.can_input()
	front.advance.text = ["保留全部" if front.swaps.is_empty() else "换掉 %d 张" % front.swaps.size(),"主动让权","行动中","再来一局"][front.stage]
	if front.net:
		front.restart.text = "退出对战  Esc"
		front.energy.text = "蓝军 · 我方" if front.local_team == 0 else "蓝军 · 对手"
		front.opponent.text = "红军 · 我方" if front.local_team == 1 else "红军 · 对手"
		front.carry.position.x = 84 if front.local_team == 0 else 1018
		if not planning:
			front.carry.text = "已确认" if front.net.locked else ("选择换牌" if front.stage == front.Stage.EXCHANGE else ("等待对方" if front.stage == front.Stage.PLAN else "结算中"))
		front.piles.position.x = 1018 if front.local_team == 0 else 84
		if front.advance.disabled:
			front.advance.text = "等待对方" if front.stage != front.Stage.BATTLE else "结算中"
	front.gauge.move_to(-front.balance if front.side == 0 else front.balance,front.side)
	for card in front.cards:
		front.get_node("HUD").remove_child(card)
		card.queue_free()
	front.cards.clear()
	for i in front.mine.hand.size():
		front.add_card(i)
		if front.dash_origin and i == front.selected:
			front.cards[i].get_node("Cost").text = str(front.target_cost(front.mine.hand[i],front.dash_origin))
	var aid := front.aiming_aid()
	for cell in front.slots:
		cell.available = (not aid or (cell.unit and front.uses_attachment_or_command(front.mine.hand[front.selected],cell))) and front.valid_destination(cell)
	front.overlay.queue_redraw()
	front.gauge.preview(99)
	front.forecast.text = ""
	front.refresh_castles()
