extends RefCounted

const Controller = preload("res://scripts/front/front.gd")

var front: Controller


func _init(scene: Controller) -> void:
	front = scene


func hand_hitbox(i: int) -> Rect2:
	var bounds := Rect2(front.card_position(i), front.cards[i].size)
	return bounds.merge(front.cards[i].get_rect()) if i == front.focus_card else bounds


func _process(_delta: float) -> void:
	var point := front.get_viewport().get_mouse_position()
	var cell = front.slot_at(point) if front.stage == front.Stage.PLAN else null
	front.update_aim(cell, on_castle(point))
	if front.highlighted != cell:
		if front.highlighted:
			front.highlighted.hovered = false
			front.highlighted.queue_redraw()
		front.highlighted = cell
		if front.aiming_aid():
			front.overlay.queue_redraw()
		if cell:
			cell.hovered = true
			cell.queue_redraw()
	var over_card := -1
	for i in front.cards.size():
		if not front.cards[i].visible or (front.dragging and i == front.grabbed):
			continue
		var p := front.card_position(i)
		if not front.dragging and front.stage in [front.Stage.EXCHANGE,front.Stage.PLAN] and hand_hitbox(i).has_point(point):
			p.y -= 6
			over_card = i
		front.cards[i].position = p
	front.inspect_piece(over_card,cell)
	if front.details.visible:
		var bounds := front.get_viewport_rect().size
		var panel_size := front.details.size
		var pos := point + Vector2(16,16)
		if pos.x + panel_size.x > bounds.x:
			pos.x = point.x - panel_size.x - 16
		if pos.y + panel_size.y > bounds.y:
			pos.y = point.y - panel_size.y - 16
		front.details.position = pos.clamp(Vector2.ZERO, (bounds - panel_size).max(Vector2.ZERO))
	front.update_forecast(point, over_card, cell)
	var spell := front.selected_spell()
	var area := []
	if spell and not front.aiming_aid() and front.valid_destination(cell):
		area = [cell] if front.uses_attachment_or_command(front.blue.hand[front.selected],cell) else front.affected_slots(spell,cell)
	if area != front.magic.preview:
		front.magic.preview = area
		if spell:
			front.magic.preview_tint = front.Spell.TINTS[spell.effect]
		front.magic.queue_redraw()


func on_castle(point:Vector2) -> bool:
	return Rect2(990,210,245,303).has_point(point)


func _input(event: InputEvent) -> void:
	if front.stage not in [front.Stage.PLAN,front.Stage.EXCHANGE]:
		return
	if event is InputEventMouseMotion and front.grabbed >= 0:
		if event.position.distance_to(front.press_point)>6:
			front.dragging = true
			front.cards[front.grabbed].position = event.position-Vector2(44,124)
			front.cards[front.grabbed].z_index = 5
			front.cards[front.grabbed].modulate.a = 0.72
		return
	if event is not InputEventMouseButton:
		return
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		front.clear_selection()
		front.status.text = "选择手牌或场上的蓝方士兵" if front.stage == front.Stage.PLAN else "选择要换掉的牌"
		front.refresh_ui()
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	var cell = front.slot_at(event.position)
	if not event.pressed:
		if front.grabbed >= 0:
			front.grabbed = -1
			front.get_viewport().set_input_as_handled()
			if front.dragging:
				front.dragging = false
				if front.valid_destination(cell):
					front.play_card(front.selected,cell)
				else:
					front.clear_selection()
					front.refresh_ui()
		return
	for i in front.cards.size():
		if not front.cards[i].visible or not hand_hitbox(i).has_point(event.position):
			continue
		front.get_viewport().set_input_as_handled()
		if front.stage == front.Stage.EXCHANGE:
			if i in front.swaps:
				front.swaps.erase(i)
			elif front.swaps.size() < front.blue.deck.size():
				front.swaps.append(i)
		else:
			var toggle: bool = front.selected == i and front.effect_of(front.blue.hand[i]) == front.Tactics.WOUND and not front.aid_attachment and not front.orders.active(front.side,front.Orders.BAN)
			front.clear_selection()
			front.aid_attachment = toggle
			front.aim = null
			front.grabbed = i
			front.selected = i
			front.press_point = event.position
			front.status.text = front.card_hint(front.blue.hand[i])
			if front.effect_of(front.blue.hand[i]) != front.Tactics.WOUND and not front.slots.any(func(target): return front.valid_destination(target)):
				front.status.text = "当前没有合法目标 · 右键取消"
		front.refresh_ui()
		return
	if front.stage != front.Stage.PLAN:
		return
	if front.source and on_castle(event.position) and front.can_strike(front.source,front.castles[1]):
		front.order(front.source,front.castles[1])
	elif front.valid_destination(cell):
		if front.selected >= 0:
			front.play_card(front.selected,cell)
		else:
			front.order(front.source,cell)
	elif front.selected >= 0 and cell:
		if not front.types[front.blue.hand[front.selected]] is Controller.Spell and not cell.unit and not front.dash_origin:
			front.status.text = "部署需要己方后两列的空格，与敌兵距离至少 2 格"
		else:
			front.status.text = "目标无效 · 请选择高亮格子"
	elif cell and front.newly_deployed.has(cell.unit) and not front._front_targeting.mobile(cell):
		front.status.text = "新兵待命 · 下次获得行动权后可移动和攻击"
	elif front.ready_unit(cell) or front._front_targeting.mobile(cell):
		front.clear_selection()
		front.source = cell
		front.status.text = front.unit_summary(cell)
		front.refresh_ui()
