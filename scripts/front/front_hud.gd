extends RefCounted

const Controller = preload("res://scripts/front/front.gd")
const Spell = preload("res://scripts/cards/spell.gd")
const Stats = preload("res://scripts/cards/stats.gd")

var front: Controller

const CourtFrame = preload("res://scripts/court/court_frame.gd")

var discard_count: Label

var command: Label

var hint: Label

var detail_title: Label

var detail_body: Label
var result_entry: Tween

var focus_cell = null


func _init(scene: Controller) -> void:
	front = scene


func build_hud() -> void:
	front.card_discarded.connect(show_discard)
	front.mine.recycled.connect(front.motion.shuffle_cards)
	front.mine.overflowed.connect(show_overflow)
	front.overlay.draw.connect(front.draw_indicators)
	front.phase = front.caption("",Rect2(340,5,600,35),22,front.PAPER)
	front.energy = front.caption("",Rect2(84,12,178,38),21,Color("#82e3ff"))
	front.opponent = front.caption("",Rect2(1018,12,178,38),21,Color("#ffad92"))
	front.carry = front.caption("",Rect2(84,51,178,32),15,front.MUTED)
	front.piles = front.caption("",Rect2(1018,51,178,32),15,front.MUTED)
	front.status = front.caption("",Rect2(350,118,580,34),17,front.PAPER)
	front.status.hide()
	for i in 3:
		front.caption(["蓝方召唤区","交战前线","红方召唤区"][i],Rect2(346+192*i,174,204,36),18,[Color("#88e8ff"),front.GOLD,Color("#ffad92")][i])
	for col in 6:
		front.caption("ABCDEF"[col], Rect2(356+96*col,224,88,21),14,front.MUTED)
	for row in 3:
		front.caption(str(row+1),Rect2(322,278+84*row,30,28),16,front.GOLD)
		front.caption(str(row+1),Rect2(928,278+84*row,30,28),16,front.GOLD)
	for i in 2:
		front.castle_labels.append(front.caption("",Rect2(47+936*i,520,250,36),17,front.PAPER))
	front.forecast = front.caption("",Rect2(382,528,516,32),16,front.GOLD)
	command = front.caption("",Rect2(24,585,205,35),21,front.PAPER)
	hint = front.caption("",Rect2(60,622,72,29),15,front.MUTED)
	var deck_button := front.make_button("", Rect2(31,618,99,35))
	front.get_node("HUD").move_child(deck_button, hint.get_index())
	deck_button.flat = true
	deck_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	deck_button.accessibility_name = "卡牌一览"
	deck_button.pressed.connect(front.catalog_requested.emit)
	discard_count = front.caption("",Rect2(156,622,74,29),15,front.MUTED)
	front.restart = front.make_button("暂停   Esc",Rect2(51,654,152,43))
	front.restart.pressed.connect(func(): front.menu_requested.emit())
	front.supply_button = front.make_button("",Rect2(1047,590,185,44))
	front.supply_button.pressed.connect(front.buy_card)
	front.advance = front.make_button("",Rect2(1047,648,185,48))
	front.advance.pressed.connect(front.confirm)
	build_panels()


func decorate(button: Button, primary := false) -> void:
	var trim := CourtFrame.new()
	trim.panel = false
	trim.primary = primary
	trim.accent = front.GOLD if primary else Color("#b59060")
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trim.focus_mode = Control.FOCUS_NONE
	trim.show_behind_parent = true
	trim.size = button.size
	button.add_child(trim)
	for state in ["normal","hover","pressed","disabled","focus"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	button.mouse_entered.connect(func():
		if not button.disabled:
			trim.modulate = Color(1.3,1.3,1.3))
	button.mouse_exited.connect(func(): trim.modulate = Color.WHITE)
	button.add_theme_color_override("font_disabled_color",Color("#a2a0b6"))


func build_panels() -> void:
	detail_title = front.caption("", Rect2(15,10,234,32),20,front.GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	detail_body = front.caption("", Rect2(15,45,234,1),15,front.PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	detail_body.add_theme_constant_override("line_spacing",4)
	detail_title.reparent(front.details,false)
	detail_body.reparent(front.details,false)
	var plate := CourtFrame.new()
	plate.panel = true
	plate.position = Vector2(365,210)
	plate.size = Vector2(550,292)
	front.result.size.y = 720
	front.result.add_child(plate)
	front.result_title = front.caption("",Rect2(0,37,550,64),38,front.PAPER)
	front.result_body = front.caption("",Rect2(0,110,550,50),18,front.MUTED)
	front.result_title.reparent(plate,false)
	front.result_body.reparent(plate,false)
	var home := front.make_button("返回主菜单",Rect2(52,192,210,56))
	var again := front.make_button("再来一局",Rect2(288,192,210,56))
	home.reparent(plate,false)
	again.reparent(plate,false)
	home.pressed.connect(func(): front.menu_requested.emit())
	if front.net:
		again.hide()
		home.position.x = 170
	again.name = "PlayAgain"
	again.pressed.connect(front.replay)
	for button in [home,again,front.restart,front.advance,front.supply_button]:
		decorate(button,button == front.advance or button == again)
	front.advance.add_theme_font_size_override("font_size",19)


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
	var tint := Color("#88daff")
	front.details.position = Vector2(24 if in_hand or cell.team == 0 else 992,124)
	if in_hand:
		detail_title.text = "%s    ·    %d 战势" % [front.card_name(kind),front.orders.price(clampi(data.cost,1,5),front.local_team,front.direct_order(kind))]
		if data is Spell:
			tint = front.Spell.TINTS[data.effect]
			detail_body.text = "法术卡\n" + data.instruction()
		else:
			detail_body.text = "士兵卡    攻击 %d    生命 %d\n射程 %s 格，范围内自动反击\n下次获得行动权后可移动和攻击" % [data.attack,data.max_hp,front.range_text(kind)]
			if front.orders.active(front.side,front.Orders.DRUM):
				detail_body.text = detail_body.text.replace("下次获得行动权后可移动和攻击","战鼓擂动 · 可立即普通移动")
		var action := front.effect_of(kind)
		if data is Spell and front.orders.active(front.side,front.Orders.BAN):
			detail_body.text += "\n魔法禁区 · 仅可直接施法"
			action = front.Tactics.NONE
		if action != front.Tactics.NONE:
			detail_body.text += "\n\n" + front.tactics.info(action,front.attachment_or_command_cost(kind))
		if front.stage == front.Stage.PLAN and front.can_input() and not front.card_enabled(kind):
			detail_body.text += "\n当前没有可用目标"
	else:
		var unit = cell.unit
		if unit.team == 1:
			tint = Color("#ffac93")
		detail_title.text = "%s  ·  %s%s" % [front.coordinate(cell),"蓝方" if unit.team == 0 else "红方",front.card_name(kind)]
		detail_body.text = "攻击 %d    生命 %d / %d\n攻击距离 %s 格" % [data.attack,unit.hp,data.max_hp,front._front_targeting.range_text(kind,unit.boon == front.Tactics.SUPPORT)]
		if unit.shield > 0:
			detail_body.text += "\n护盾 %d / %d · 保留至消耗" % [unit.shield,front.Tactics.SHIELD_CAP]
		if unit.rooted:
			detail_body.text += "\n定身 · 无法移动或突进，仍可攻击和反击"
		if unit.sealed:
			detail_body.text += "\n永久封魔 · 无法接受新的法术附着"
		if unit.healing_blocked:
			detail_body.text += "\n永久禁疗"
		if unit.frozen > 0:
			detail_body.text += "\n冻结剩余 %d 个行动阶段" % unit.frozen
		elif front.newly_deployed.has(unit):
			detail_body.text += "\n战鼓擂动 · 仅可移动" if front._front_targeting.mobile(cell) else "\n新兵 · 下次获得行动权后可行动"
		elif unit.team == front.side:
			detail_body.text += "\n%s    %s" % ["定身" if unit.rooted else ("已移动" if front.moved.has(unit) else "可移动"),"攻击已用" if front.spent_attack.has(unit) else "可攻击"]
		else:
			detail_body.text += "\n射程内自动反击，不消耗战势"
		if unit.boon == front.Tactics.LIGHTNING:
			detail_body.text += "\n雷霆 · 首次强化获得 4 点护盾" if unit.lightning_shield_ready() else "\n雷霆 · 护盾效果已用"
			if unit.lightning_move:
				detail_body.text += "\n下次普通移动免费，距离 +1"
			if unit.lightning_attack:
				detail_body.text += "\n下次主动攻击不消耗战势，伤害 +6"
		elif unit.boon != front.Tactics.NONE:
			detail_body.text += "\n%s · %s\n%s" % [front.Tactics.TITLES[unit.boon], front.tactics.describe(unit.boon), "未触发时跨轮保留"]
	var ability := front.rules.ability(kind)
	if not ability.is_empty():
		detail_body.text += "\n" + ability
	detail_title.add_theme_color_override("font_color",tint)
	detail_body.reset_size()
	detail_body.size.x = 234
	front.details.size.y = 57 + detail_body.get_minimum_size().y
	front.details.add_theme_stylebox_override("panel",front.button_style(Color("#13172af7"),tint))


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
	front.phase.text = "第 %d 轮   ·   %s" % [front.round_number, "起手换牌" if front.stage == front.Stage.EXCHANGE else "%s行动   战势 %d" % [team_name,front.balance]]
	front.phase.add_theme_color_override("font_color",front.PAPER if front.stage == front.Stage.EXCHANGE else (Color("#9ae4ff") if front.side == 0 else Color("#ffb099")))
	if front.stage == front.Stage.END:
		front.result_title.text = front.status.text
		var winner_tint := Color("#9ae4ff") if front.castles[1].hp == 0 else Color("#ffac93")
		front.result_title.add_theme_color_override("font_color",winner_tint if front.castles[0].hp * front.castles[1].hp == 0 else front.GOLD)
		front.result_body.text = "第 %d 轮   ·   蓝堡 %d    红堡 %d" % [front.round_number,front.castles[0].hp,front.castles[1].hp]
		if entering_result:
			var plate: Control = front.result_title.get_parent()
			if result_entry:
				result_entry.kill()
			result_entry = front.result.create_tween().set_parallel()
			result_entry.tween_property(front.result,"modulate:a",1.0,0.46).from(0.0)
			result_entry.tween_property(plate,"position:y",210.0,0.48).from(258.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			result_entry.tween_property(front.result_title,"modulate:a",1.0,0.28).from(0.0).set_delay(0.12)
	front.energy.text = "蓝军"
	front.opponent.text = "红军"
	var attack_text := "攻击已用" if front.source and front.spent_attack.has(front.source.unit) else "攻击 %d" % front.attack_price(front.aim == front.castles[1-front.local_team],front.source)
	front.carry.text = "移动 %d   ·   %s" % [front.step_price(front.source),attack_text]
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
	front.gauge.move_to(-front.balance if front.side == 0 else front.balance)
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
