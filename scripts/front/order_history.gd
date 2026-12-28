extends RefCounted

const Emblem = preload("res://scripts/presentation/order_emblem.gd")
const EffectText = preload("res://scripts/presentation/effect_text.gd")
var ids: Array = []
var front
var orders
const Frame = preload("res://scripts/court/court_frame.gd")
var slots: Array[Panel] = []
var hover_card: Control
var hovered := -1
const CENTERS := [84,1196,224]
const SLOT_SIZE := Vector2(132,46)
const OWNERS := ["蓝方专属","红方专属","双方公共"]

func build(battle, phase) -> void:
	front = battle
	orders = phase
	var hud = front.get_node("HUD")
	for i in 3:
		var slot := Panel.new()
		slot.position = Vector2(CENTERS[i]-SLOT_SIZE.x/2,116)
		slot.size = SLOT_SIZE
		slot.z_index = 3
		slot.mouse_default_cursor_shape = Control.CURSOR_HELP
		slot.add_theme_stylebox_override("panel",front.button_style(Color("#16162b"),orders.TINTS[i].darkened(0.32)))
		slot.mouse_entered.connect(show_hover.bind(i))
		slot.mouse_exited.connect(hide_hover.bind(i))
		hud.add_child(slot)
		slots.append(slot)
	front.banner.visibility_changed.connect(sync_public)
	front.result.visibility_changed.connect(sync_slots)

func handles_pointer(event: InputEvent) -> bool:
	if event is InputEventMouse:
		for slot in slots:
			if slot.is_visible_in_tree() and slot.get_global_rect().has_point(event.position):
				return true
	return false

func sync_public() -> void:
	slots[2].visible = not ids.is_empty() and not front.banner.visible and not front.result.visible and not orders.visible
	if not slots[2].visible:
		hide_hover(2)

func draw_lock(icon: Node2D) -> void:
	const Icons = preload("res://scripts/presentation/effect_icons.gd")
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.draw_texture_rect(Icons.texture("root"),Rect2(8,7,28,28),false)

func sync_slots() -> void:
	for i in 3:
		var slot := slots[i]
		slot.visible = not ids.is_empty() and not front.result.visible and not orders.visible
		for child in slot.get_children():
			slot.remove_child(child)
			child.queue_free()
		if ids.is_empty():
			continue
		var id: int = ids[i]
		var tint: Color = orders.TINTS[i]
		var name_rect := Rect2(40,0,86,SLOT_SIZE.y)
		if id < 0:
			var lock := Node2D.new()
			lock.draw.connect(draw_lock.bind(lock))
			slot.add_child(lock)
			label("公共封存",name_rect,16,tint,slot)
		else:
			var icon = Emblem.place(slot,id,Vector2(23,23),2)
			if id not in orders.available[0] and id not in orders.available[1]:
				icon.modulate = Color("#85859a")
				tint = Color("#aaaac0")
			label(orders.TITLES[id],name_rect,17,tint,slot)
	sync_public()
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
	if not slots[i].visible or front.dragging or ids.is_empty():
		return
	hovered = i
	hover_card = make_card(i)
	hover_card.position = Vector2(clampf(CENTERS[i]-130,16,1004),174)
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
	label(OWNERS[i],Rect2(0,18,260,32),17,card.accent,card)
	if id < 0:
		label("封",Rect2(0,60,260,72),37,front.GOLD,card)
		label("本轮封存",Rect2(0,140,260,38),21,front.PAPER,card)
		label("双方未达成一致",Rect2(0,194,260,32),16,card.accent,card)
		return card
	Emblem.place(card,id,Vector2(130,88),4)
	label(orders.TITLES[id],Rect2(0,120,260,32),21,front.GOLD,card)
	EffectText.place(card,Rect2(14,156,232,56),front._battle_hud.font,orders.description(id),17,front.PAPER)
	var status: String
	if id in orders.INSTANT:
		status = "即时军令 · 已结算"
	elif id in orders.FIELD:
		status = "双方生效中 · 持续整轮"
	else:
		status = "本轮限一次 · 待触发" if id in orders.available[i] else "本轮已触发"
	label(status,Rect2(0,218,260,32),16,card.accent,card)
	return card
