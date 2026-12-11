extends RefCounted

const Controller = preload("res://scripts/battle/battlefield.gd")

var battle: Controller


func _init(scene: Controller) -> void:
	battle = scene


func _process(delta: float) -> void:
	if battle.stage == battle.Stage.PLAN and battle.rules.seconds > 0:
		battle.remaining -= delta
		battle.advance.text = "结束回合  %d 秒" % ceili(battle.remaining)
		if battle.remaining <= 0:
			battle.play_round()
	var point := battle.get_viewport().get_mouse_position()
	var slot = battle.slot_at(point) if battle.stage == battle.Stage.PLAN else null
	var spell := battle.selected_spell()
	if slot and slot.team != 0 and not spell:
		slot = null
	if spell and battle.valid_destination(slot):
		battle.magic.preview = battle.affected_slots(spell, slot)
		battle.magic.preview_tint = battle.Spell.TINTS[spell.effect]
		battle.magic.queue_redraw()
	elif not battle.magic.preview.is_empty():
		battle.magic.preview.clear()
		battle.magic.queue_redraw()
	if slot != battle.highlighted:
		if battle.highlighted:
			battle.highlighted.hovered = false
			battle.highlighted.queue_redraw()
		battle.highlighted = slot
		if slot:
			slot.hovered = true
			slot.queue_redraw()
	for i in battle.cards.size():
		if battle.dragging and battle.grabbed == i:
			continue
		var pos := battle.card_position(i)
		if battle.stage in [battle.Stage.PLAN, battle.Stage.EXCHANGE] and Rect2(pos, battle.cards[i].size).has_point(point):
			pos.y -= 6
		battle.cards[i].position = pos


func _input(event: InputEvent) -> void:
	if battle.stage not in [battle.Stage.EXCHANGE, battle.Stage.PLAN]:
		return
	if event is InputEventMouseMotion and battle.grabbed >= 0:
		if event.position.distance_to(battle.press_point) > 6:
			battle.dragging = true
			battle.cards[battle.grabbed].position = event.position - (Vector2(44,137) if battle.selected_spell() else Vector2(44,55))
			battle.cards[battle.grabbed].z_index = 5
			battle.cards[battle.grabbed].modulate.a = 0.68
		return
	if event is not InputEventMouseButton:
		return
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if battle.selected >= 0 or battle.source:
			battle.clear_selection()
			battle.refresh_ui()
		else:
			battle.undo()
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	var slot = battle.slot_at(event.position)
	if not event.pressed:
		if battle.grabbed >= 0:
			battle.get_viewport().set_input_as_handled()
			battle.grabbed = -1
			if battle.dragging:
				battle.dragging = false
				if battle.valid_destination(slot):
					battle.place(slot)
				else:
					battle.clear_selection()
					battle.refresh_ui()
		return
	for i in battle.cards.size():
		if Rect2(battle.cards[i].position, battle.cards[i].size).has_point(event.position):
			battle.get_viewport().set_input_as_handled()
			if battle.stage == battle.Stage.EXCHANGE:
				if i in battle.swaps:
					battle.swaps.erase(i)
				elif battle.swaps.size() < battle.blue.deck.size():
					battle.swaps.append(i)
			elif battle.types[battle.blue.hand[i]].cost <= battle.blue.ap:
				battle.source = null
				battle.selected = i
				battle.grabbed = i
				battle.press_point = event.position
				var spell := battle.selected_spell()
				if spell:
					battle.status.text = "法术 · " + spell.instruction()
					if not battle.slots.any(func(cell): return battle.legal_cast(spell,cell,0)):
						battle.status.text += " · 暂无目标"
				else:
					battle.status.text = "选择蓝方空格部署%s" % battle.card_name(battle.blue.hand[i])
			else:
				battle.clear_selection()
				battle.status.text = "行动力不足"
			battle.refresh_ui()
			return
	if battle.stage != battle.Stage.PLAN or not slot:
		return
	if battle.valid_destination(slot):
		battle.place(slot)
	elif slot.team == 0 and slot.unit and not battle.selected_spell():
		battle.clear_selection()
		if battle.moved.has(slot):
			battle.status.text = "这个单位本回合已移动"
		elif not battle.pending.has(slot) and battle.blue.ap < battle.rules.move_cost:
			battle.status.text = "行动力不足"
		else:
			battle.source = slot
			battle.status.text = "新兵可免费换位" if battle.pending.has(slot) else "选择相邻空格 · 移动消耗 %d 费" % battle.rules.move_cost
		battle.refresh_ui()
