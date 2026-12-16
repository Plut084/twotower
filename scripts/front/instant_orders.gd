extends ColorRect

signal completed

var front
var orders
var kind := -1
var chosen: Array[int] = []
var picking := false
var content := Control.new()
var confirm: Button
var note: Label
var selection_faces: Array[Panel] = []


func setup(battle, phase) -> void:
	front = battle
	orders = phase
	color = Color("#111726")
	size = Vector2(1280,720)
	add_child(content)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note = front.caption("",Rect2(60,505,1160,56),18,front.GOLD)
	note.reparent(self,false)
	confirm = front.make_button("",Rect2(528,580,224,54))
	confirm.reparent(self,false)
	confirm.add_theme_stylebox_override("normal",front.button_style(Color("#64462c"),front.GOLD))
	confirm.pressed.connect(advance)
	clear()


func clear() -> void:
	hide()
	picking = false
	kind = -1
	chosen.clear()
	clear_content()


func clear_content() -> void:
	selection_faces.clear()
	for child in content.get_children():
		child.hide()
		child.queue_free()


func eligible(id: int) -> bool:
	if id == orders.TRADE:
		return not front.blue.hand.is_empty() and not front.red.hand.is_empty()
	for player in front.players:
		match id:
			orders.MULLIGAN:
				if player.exchange_limit() > 0:
					return true
			orders.RESUPPLY:
				if player.drawable_count() > 0:
					return true
			orders.STOCKPILE:
				if front.can_draw(player):
					return true
			orders.REDRAW, orders.REVEAL:
				if not player.hand.is_empty():
					return true
			orders.RECOVER:
				if not player.discard.is_empty() and player.hand.size() < player.rules.hand_limit:
					return true
			orders.ENLIST:
				if not player.troop_indices().is_empty():
					return true
	return false


func line(value: String,y: int,points: int,tint: Color) -> void:
	var label = front.caption(value,Rect2(48,y,1184,40),points,tint)
	label.reparent(content,false)


func title() -> void:
	clear_content()
	line("即时军令   ·   " + orders.TITLES[kind],48,32,front.GOLD)
	line(orders.description(kind).replace("\n","  "),102,18,front.PAPER)


func hand_row(player,y: int,selectable := false) -> void:
	var total: int = player.hand.size()
	if total == 0:
		line("暂无手牌",y+40,18,Color("#a0a8bc"))
	for i in total:
		var face: Panel = front.make_card_face(player.hand[i])
		face.reparent(content,false)
		face.position = Vector2(585+(i-(total-1)*0.5)*128,y)
		face.scale = Vector2.ONE*1.25
		if player == front.red and not front.rules.is_spell(player.hand[i]):
			face.get_child(0).side = 1
		if selectable:
			selection_faces.append(face)
			var mark = front.caption("换出",Rect2(0,110,88,24),16,front.GOLD)
			mark.name = "SwapMark"
			mark.reparent(face,false)
			mark.hide()
			var button := Button.new()
			button.flat = true
			button.size = face.size
			button.focus_mode = Control.FOCUS_NONE
			button.accessibility_name = "换牌 " + front.card_name(player.hand[i])
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.pressed.connect(toggle.bind(i))
			face.add_child(button)


func start(id: int) -> void:
	if kind >= 0:
		return
	kind = id
	show()
	title()
	confirm.disabled = false
	confirm.text = "开始行动"
	if id == orders.MULLIGAN:
		picking = true
		line("点击手牌标记换出，再次点击取消",178,21,orders.TINTS[0])
		hand_row(front.blue,260,true)
		update_selection()
		return
	if id == orders.REVEAL:
		line("红方手牌",138,18,orders.TINTS[1])
		hand_row(front.red,180)
		line("蓝方手牌",324,18,orders.TINTS[0])
		hand_row(front.blue,365)
		note.text = "确认后双方手牌重新隐藏"
		confirm.text = "确认并开始行动"
		return
	if id == orders.TRADE:
		trade()
	else:
		result(resolve(front.blue),resolve(front.red))
	front.refresh_ui()


func result(blue_text: String,red_text: String) -> void:
	line("蓝方   ·   " + blue_text,172,21,orders.TINTS[0])
	line("红方   ·   " + red_text,218,21,orders.TINTS[1])
	line("你的手牌   %d / %d" % [front.blue.hand.size(),front.rules.hand_limit],292,17,front.PAPER)
	hand_row(front.blue,342)
	note.text = "即时军令已结算   ·   不消耗战势或专属军令"


func resolve(player) -> String:
	var before: int = player.hand.size()
	var excess: Array[int] = []
	match kind:
		orders.RESUPPLY:
			excess = player.draw_cards(2)
		orders.STOCKPILE:
			excess = player.draw_cards(maxi(0,player.rules.hand_limit-before))
		orders.REDRAW:
			player.redraw_hand()
			return "弃置 %d 张，重新抽取 %d 张" % [before,player.hand.size()]
		orders.RECOVER:
			excess = player.recover_cards(2)
		orders.ENLIST:
			excess = player.draw_troop()
	var gained: int = player.hand.size()-before
	var summary := "入手 %d 张" % gained
	if gained == 0 and excess.is_empty():
		if kind == orders.ENLIST:
			return "牌库中没有士兵"
		if kind == orders.STOCKPILE and before >= player.rules.hand_limit:
			return "手牌已满"
		return "没有可取的牌"
	if not excess.is_empty():
		summary += "，溢出 %d 张进入弃牌堆" % excess.size()
		if player == front.blue:
			var names := PackedStringArray()
			for card in excess:
				names.append(front.card_name(card))
			summary += "（%s）" % "、".join(names)
	return summary


func trade() -> void:
	if not eligible(orders.TRADE):
		result("未交换","未交换")
		return
	var a := randi_range(0,front.blue.hand.size()-1)
	var b := randi_range(0,front.red.hand.size()-1)
	var given: int = front.blue.hand[a]
	var received: int = front.red.hand[b]
	front.blue.hand[a] = received
	front.red.hand[b] = given
	result("获得 " + front.card_name(received),"获得 " + front.card_name(given))


func toggle(index: int) -> void:
	if not picking:
		return
	if index in chosen:
		chosen.erase(index)
	elif chosen.size() < front.blue.exchange_limit():
		chosen.append(index)
	else:
		note.text = "可替换的牌不足，最多换 %d 张" % front.blue.exchange_limit()
		return
	var face := selection_faces[index]
	face.get_node("SwapMark").visible = index in chosen
	face.position.y = 244 if index in chosen else 260
	face.modulate = Color("#ffcf75") if index in chosen else Color.WHITE
	update_selection()


func update_selection() -> void:
	note.text = "已选 %d 张   ·   最多可换 %d 张   ·   换出的牌在补牌后洗回牌库" % [chosen.size(),front.blue.exchange_limit()]
	confirm.text = "全部保留" if chosen.is_empty() else "换掉 %d 张" % chosen.size()


func red_selection() -> Array[int]:
	# 优先替换重复牌，场上无兵时保留士兵，争取抽到部署牌。
	var indices: Array[int] = []
	var seen := {}
	var needs_troops: bool = front.army(1).is_empty() and front.red.hand.all(front.rules.is_spell)
	for i in front.red.hand.size():
		if indices.size() >= front.red.exchange_limit():
			break
		var card: int = front.red.hand[i]
		if seen.has(card) or (needs_troops and indices.is_empty()):
			indices.append(i)
		seen[card] = true
	return indices


func advance() -> void:
	if not visible or confirm.disabled:
		return
	if picking:
		picking = false
		var red := red_selection()
		front.blue.exchange(chosen)
		front.red.exchange(red)
		front.refresh_ui()
		title()
		result("换牌 %d 张" % chosen.size(),"换牌 %d 张" % red.size())
		confirm.text = "开始行动"
		return
	confirm.disabled = true
	completed.emit()
