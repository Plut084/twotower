extends RefCounted

const Emblem = preload("res://scripts/presentation/order_emblem.gd")
var ids: Array = []
var front
var orders
const Frame = preload("res://scripts/court/court_frame.gd")
var slots: Array[Panel] = []
var hover_card: Control
var hovered := -1
const CENTERS := [188,1132,640]
const OWNERS := ["蓝方专属","红方专属","双方公共"]

func build(battle, phase) -> void:
	front = battle
	orders = phase
	var hud = front.get_node("HUD")
	for i in 3:
		var slot := Panel.new()
		slot.position = Vector2(CENTERS[i]-22,110)
		slot.size = Vector2(44,44)
		slot.z_index = 3
		slot.add_theme_stylebox_override("panel",front.button_style(Color("#16162b"),orders.TINTS[i]))
		slot.mouse_entered.connect(show_hover.bind(i))
		slot.mouse_exited.connect(hide_hover.bind(i))
		hud.add_child(slot)
		slots.append(slot)
	front.banner.visibility_changed.connect(sync_center)
	front.result.visibility_changed.connect(sync_slots)

func handles_pointer(event: InputEvent) -> bool:
	if event is InputEventMouse:
		for slot in slots:
			if slot.is_visible_in_tree() and slot.get_global_rect().has_point(event.position):
				return true
	return false

func sync_center() -> void:
	slots[2].visible = not front.banner.visible and not front.result.visible and not orders.visible
	if not slots[2].visible:
		hide_hover(2)

func draw_lock(icon: Node2D) -> void:
	icon.draw_rect(Rect2(16,9,12,15),Color("#ecd5a6"),false,3)
	icon.draw_rect(Rect2(11,18,22,16),Color("#bc773c"))
	icon.draw_rect(Rect2(11,18,22,12),front.GOLD)
	icon.draw_rect(Rect2(19,21,6,5),Color("#241b33"))
	icon.draw_rect(Rect2(21,25,2,4),Color("#241b33"))

func sync_slots() -> void:
	for i in 3:
		var slot := slots[i]
		slot.visible = not front.result.visible and not orders.visible
		for child in slot.get_children():
			slot.remove_child(child)
			child.queue_free()
		if ids.is_empty():
			label("—",Rect2(0,0,44,44),16,orders.TINTS[i],slot)
		elif ids[i] < 0:
			var lock := Node2D.new()
			lock.draw.connect(draw_lock.bind(lock))
			slot.add_child(lock)
		else:
			var id: int = ids[i]
			var icon = Emblem.place(slot,id,Vector2(22,22),2)
			if id not in orders.available[0] and id not in orders.available[1]:
				icon.modulate = Color("#85859a")
	sync_center()
	if hovered >= 0:
		show_hover(hovered)

func hide_hover(i: int) -> void:
	if i != hovered:
		return
	hovered = -1
	if is_instance_valid(hover_card):
		hover_card.hide()
		hover_card.queue_free()
		hover_card = null

func show_hover(i: int) -> void:
	hide_hover(hovered)
	if orders.visible or front.result.visible or front.dragging:
		return
	hovered = i
	if ids.is_empty():
		return
	hover_card = make_card(i)
	hover_card.position = Vector2(CENTERS[i]-130,182)
	hover_card.z_index = 15
	front.get_node("HUD").add_child(hover_card)

func clear() -> void:
	ids.clear()
	sync_slots()

func label(value: String, rect: Rect2, points: int, tint: Color, parent: Control) -> void:
	var line: Label = front.caption(value,rect,points,tint)
	line.reparent(parent,false)

func make_card(i: int) -> Control:
	var card := Frame.new()
	card.panel = true
	card.size = Vector2(260,268)
	card.accent = orders.TINTS[i]
	var id: int = ids[i]
	label(OWNERS[i],Rect2(0,18,260,34),20,card.accent,card)
	if id < 0:
		label("封",Rect2(0,57,260,72),37,front.GOLD,card)
		label("本轮封存",Rect2(0,145,260,38),19,front.PAPER,card)
		return card
	Emblem.place(card,id,Vector2(130,92),4)
	label(orders.face_text(id),Rect2(0,127,260,82),18,front.PAPER,card)
	if id in orders.INSTANT:
		label("即时军令 · 已结算",Rect2(0,213,260,32),16,card.accent,card)
		return card
	var status := PackedStringArray()
	for team in 2:
		if i == 2 or i == team:
			var state := "已触发"
			if id in orders.available[team]:
				state = "待触发"
			if id in orders.FIELD:
				state = "生效中"
			status.append(["蓝方","红方"][team]+state)
	label("  ".join(status),Rect2(0,213,260,32),16,card.accent,card)
	return card
