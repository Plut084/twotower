extends SceneTree

const HAND := Rect2(240,574,788,132)
const BOARD := Rect2(304,174,672,350)
const EffectText = preload("res://scripts/presentation/effect_text.gd")
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func check_detail(game, title: String) -> void:
	var box: Rect2 = game.details.get_global_rect()
	check(game.details.visible and not box.intersects(BOARD),title+" · 详情遮挡棋盘")
	check(box.position.y >= 162 and box.end.y < 494,title+" · 详情遮挡军令或城堡血条")
	for line in game.details.get_children():
		if line.visible:
			check(box.encloses(line.get_global_rect()),title+" · 详情文字越界")
			if line is EffectText:
				check(line.fitted_points() >= 14,title+" · 详情字号过小 "+line.text)


func check_hand_hover(game) -> void:
	for i in game.cards.size():
		var point: Vector2 = game.card_position(i) + Vector2(10,12)
		game._front_input.update_pointer(point)
		var box: Rect2 = game.details.get_global_rect()
		check(game.details.visible and game._front_hud.detail_title.text == game.card_name(game.mine.hand[i]),"悬停应显示对应手牌的详情")
		check(absf(box.get_center().x - point.x) <= 1,"详情应对准鼠标")
		game._front_input.update_pointer(point + Vector2(60,72))
		var moved: Rect2 = game.details.get_global_rect()
		check(moved.position.x == box.position.x + 60 and moved.position.y > box.position.y,"同一张牌内移动鼠标时详情应跟随")
		for rect in [box,moved]:
			check(root.get_visible_rect().encloses(rect),"悬停详情越出窗口")
			check(not rect.intersects(HAND) and not rect.intersects(Rect2(game.gauge.position+game.gauge.AREA.position,game.gauge.AREA.size)),"悬停详情遮挡手牌或战势预览")
	game._front_input.update_pointer(Vector2(20,20))
	check(not game.details.visible,"移开鼠标后详情应隐藏")


func check_unit_hover(game) -> void:
	var input = game._front_input
	var hud = game._front_hud
	for cell in game.slots:
		game.deploy(cell,0)
		var tile: Rect2 = cell.get_global_transform_with_canvas() * game.SLOT_RECT
		var point := tile.position + Vector2(6,6)
		input.update_pointer(point)
		var box: Rect2 = game.details.get_global_rect()
		check(game.details.visible and hud.detail_badge.text == game.coordinate(cell),"场上详情应对应当前士兵")
		check(hud.detail_body.text.is_empty() and hud.detail_body.size.y == 0,"普通士兵不显示通用行动或反击规则")
		input.update_pointer(tile.end - Vector2(6,6))
		var moved: Rect2 = game.details.get_global_rect()
		check(moved.position.x > box.position.x and moved.position.y > box.position.y,"同一格内士兵详情应随鼠标移动")
		for rect in [box,moved]:
			check(root.get_visible_rect().encloses(rect) and not rect.intersects(tile),"士兵详情遮挡目标或超出视口")
			check(rect.position.y >= 164 and rect.end.y <= 490,"士兵详情遮挡军令或城堡血条")
		game.remove_unit(cell)
		input.update_pointer(Vector2(20,20))
		check(not game.details.visible,"离开士兵后隐藏详情")
	var ally = game.slots[0]
	game.deploy(ally,12)
	var center: Vector2 = ally.get_global_transform_with_canvas() * game.SLOT_RECT.get_center()
	game.newly_deployed[ally.unit] = false
	input.update_pointer(center)
	check(hud.detail_body.text == game.rules.ability(12,true),"新兵只保留斧兵破盾能力")
	game.newly_deployed.clear()
	game.moved[ally.unit] = true
	game.spent_attack[ally.unit] = true
	game.refresh_ui()
	input.update_pointer(center)
	check("已移动" in hud.detail_body.text and "攻击已用" in hud.detail_body.text,"保留已消耗的行动状态")
	game.dragging = true
	input.update_pointer(center)
	check(not game.details.visible,"拖动手牌瞄准时隐藏士兵说明")
	game.dragging = false
	game.show_details = false
	input.update_pointer(center)
	check(not game.details.visible,"关闭效果说明时不显示士兵详情")
	game.show_details = true
	game.remove_unit(ally)
	game.refresh_ui()


func run() -> void:
	var game = preload("res://scenes/front.tscn").instantiate()
	root.add_child(game)
	check(game.players == [game.blue,game.red],"玩家编号按蓝方、红方排列")
	check(game.slots.size() == 18,"两侧各有九个阵位")
	for i in game.slots.size():
		var slot = game.slots[i]
		var expected := "Row%dCol%d" % [i%9/3+1,i%3+1]
		check(slot.team == i/9 and slot.name == expected,"阵位 %d 的队伍和行列顺序" % i)
	check(game.effects.get_parent() == game.magic.get_parent(),"物理和法术特效使用同一棋盘坐标系")
	game.stage = game.Stage.PLAN
	for kind in game.types.size():
		game.mine.hand.assign([kind])
		game.refresh_ui()
		var card = game.cards[0]
		for label in card.get_children():
			if label is Control:
				check(card.get_global_rect().encloses(label.get_global_rect()),game.card_name(kind)+" · 卡面越界")
		game.inspect_piece(0,null)
		check_detail(game,game.card_name(kind))
		var hud = game._front_hud
		var item = game.types[kind]
		if game.rules.is_spell(kind):
			check(item.card_range() in hud.detail_values.text and item.instruction() in hud.detail_body.text,game.card_name(kind)+" · 悬停范围和完整施法说明")
		else:
			var ability: String = game.rules.ability(kind,true)
			var label := "射程" if item.attack else "无法攻击"
			check(label in hud.detail_values.text and (ability.is_empty() or ability in hud.detail_body.text),game.card_name(kind)+" · 悬停射程与能力")
		var action: int = game.effect_of(kind)
		check(game.Tactics.action_target(action) in hud.detail_action.text and game.tactics.describe(action) in hud.detail_action.text,game.card_name(kind)+" · 悬停目标与效果")
		game.status.text = game.card_hint(kind)
		check(game.status.get_minimum_size().y <= 52,game.card_name(kind)+" · 行动说明越界")
		check(game.status.fitted_points() >= 14,game.card_name(kind)+" · 行动说明字号过小 "+game.status.text)
	game.mine.hand.assign([0,1,2,8,10,12,13,14])
	game.selected = 0
	game.refresh_ui()
	check(game.gauge.position.y + game.gauge.AREA.end.y < game.card_position(0).y-5,"战势条需避开选中手牌上方的双层描边")
	for i in game.cards.size():
		check(HAND.encloses(game.hand_hitbox(i)),"满手牌超出操作区")
	check_hand_hover(game)
	var hover: Vector2 = game.hand_hitbox(0).get_center()
	game._front_input.update_pointer(hover)
	game.dragging = true
	game._front_input.update_pointer(hover)
	check(not game.details.visible,"拖动手牌时详情应隐藏")
	game.dragging = false
	game._front_input.update_pointer(hover)
	check(game.details.visible,"结束拖动后应能再次查看详情")
	game.show_details = false
	game._front_input.update_pointer(hover)
	check(not game.details.visible,"关闭效果说明后悬停不应显示详情")
	game.show_details = true
	game.update_forecast(game.cards[0].position,0,null)
	check(game.gauge.visible and game.gauge.position.y + game.gauge.AREA.position.y >= BOARD.end.y and game.gauge.position.y + game.gauge.AREA.end.y < game.card_position(0).y,"单机战势预览缺失或遮挡手牌")
	game.clear_selection()
	game.stage = game.Stage.EXCHANGE
	game.refresh_ui()
	check_hand_hover(game)
	game.stage = game.Stage.PLAN
	game.refresh_ui()
	check_unit_hover(game)
	for cell in [game.slots[0],game.slots[12]]:
		game.deploy(cell,14 if cell.team else 2)
		cell.unit.shield = game.Tactics.SHIELD_CAP
		cell.unit.frozen = 1
		cell.unit.rooted = true
		cell.unit.sealed = true
		cell.unit.healing_blocked = true
		cell.unit.set_boon(game.Tactics.GUST if cell.team else game.Tactics.VOLLEY)
		game.inspect_piece(-1,cell)
		check_detail(game,game.coordinate(cell))
		var tile: Rect2 = cell.get_global_transform_with_canvas() * game.SLOT_RECT
		game._front_input.update_pointer(tile.get_center())
		var box: Rect2 = game.details.get_global_rect()
		check(not box.intersects(tile) and box.position.y >= 164 and box.end.y <= 490,"多重状态的士兵详情应完整显示并避开目标")
	game.free()
	print("Battle layout failures: ",failures)
	quit(failures)
