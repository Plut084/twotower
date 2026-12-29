extends SceneTree

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if not ok:
		push_error(description)
		failures += 1

func press_button(court, title: String) -> void:
	for child in court.page.find_children("*","Button",true,false):
		if child is Button and child.accessibility_name == title and not child.disabled:
			child.pressed.emit()
			return
	check(false,"找不到按钮 " + title)

func run() -> void:
	var court = preload("res://scenes/court.tscn").instantiate()
	var cards = court._card_catalog
	cards.deck_path = "res://.godot/deck-test-%d.cfg" % Time.get_ticks_usec()
	root.add_child(court)
	var rules = court.rules
	check(rules.valid(cards.counts),"默认卡组")
	court.show_page("cards")
	check(not court.page.find_children("*","Button",true,false).any(func(b): return b.accessibility_name == "备 战"),"卡牌一览不再提供备战入口")
	court.back()
	press_button(court,"开始对战")
	check(court.screen == "street" and court.game.blue.hand.is_empty(),"进入西街时尚未发牌")
	var game = court.game
	var camera: Camera2D = court.street.camera
	var gate: Vector2 = game.castles[0].global_position
	var west: float = court.street.street_x
	check(camera.is_current() and camera.position.x == west and west < 0,"镜头从战场左侧西街开始")
	check(court.street == game.west_street and camera.get_parent() == court.street,"西街场景管理镜头")
	check(court.street.get_node("Scenery").visible and not game.hud.visible,"西街显示街景并隐藏战斗界面")
	var middle := InputEventMouseButton.new()
	middle.button_index = MOUSE_BUTTON_MIDDLE
	middle.position = Vector2(800,320)
	middle.pressed = true
	root.push_input(middle,true)
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_MIDDLE
	drag.position = Vector2(500,320)
	root.push_input(drag,true)
	check(camera.position.x == west + 300 and root.canvas_transform.origin.x == -camera.position.x,"中键拖动镜头")
	check(game.position == Vector2.ZERO and game.castles[0].global_position == gate,"拖动途中战场与蓝堡固定")
	middle.pressed = false
	middle.position = drag.position
	root.push_input(middle,true)
	await create_timer(0.5).timeout
	check(camera.position.x == west and game.blue.hand.is_empty(),"短拖回到西街且不发牌")
	press_button(court,"卡牌一览")
	court.back()
	check(court.screen == "street","图鉴返回西街")
	press_button(court,"兵营 · 备战")
	var initial: String = court.page.get_node("AverageCost").text
	cards.draft.fill(0)
	court.show_page("prepare",false)
	check(court.page.get_node("AverageCost").text == "平均战势  —","空卡组平均战势")
	cards.adjust(0,1)
	cards.adjust(0,1)
	cards.adjust(3,1)
	var expected: float = (2.0 * cards.data[0].cost + cards.data[3].cost) / 3.0
	check(court.page.get_node("AverageCost").text == "平均战势  %.2f" % expected,"按张数计算平均战势")
	cards.adjust(3,-1)
	check(court.page.get_node("AverageCost").text == "平均战势  %.2f" % cards.data[0].cost,"减牌更新平均战势")
	press_button(court,"恢复默认")
	check(court.page.get_node("AverageCost").text == initial,"恢复默认平均战势")
	press_button(court,"减少弓手")
	press_button(court,"减少弓手")
	cards.adjust(0,1)
	cards.adjust(0,1)
	check(cards.draft[0] == 3 and not rules.valid(cards.draft),"士兵同名上限")
	check(rules.save_deck(cards.draft,cards.deck_path) == ERR_INVALID_DATA,"拒绝缺牌")
	cards.adjust(12,1)
	cards.adjust(4,-1)
	cards.adjust(3,1)
	check(cards.draft[3] == 2,"法术同名上限")
	cards.adjust(11,1)
	cards.adjust(10,1)
	check(cards.draft[10] == 0 and rules.valid(cards.draft),"类别上限")
	var selected = cards.draft.duplicate()
	press_button(court,"保存卡组")
	check(court.screen == "street" and rules.load_deck(cards.deck_path) == selected,"保存与读取")
	press_button(court,"前往战场")
	await create_timer(0.85).timeout
	check(court.screen == "battle" and court.game == game and camera.position.x == 0 and not paused,"镜头移动到原战场")
	check(not court.street.get_node("Scenery").visible and game.hud.visible,"出战后隐藏街景并恢复战斗界面")
	check(game.blue.starting_counts == selected and game.red.starting_counts == rules.counts(),"双方独立牌库")
	check(game.blue.deck.size() == 11 and game.blue.hand.size() == 4,"开局发牌")
	court.show_page("cards")
	court.back()
	await create_timer(1.0).timeout
	for down in [true,false]:
		var gate_click := InputEventMouseButton.new()
		gate_click.button_index = MOUSE_BUTTON_LEFT
		gate_click.position = Vector2(160,360)
		gate_click.pressed = down
		root.push_input(gate_click,true)
		await process_frame
	await create_timer(0.85).timeout
	check(court.screen == "street" and paused,"战中返回西街自动暂停")
	press_button(court,"兵营 · 备战")
	press_button(court,"恢复默认")
	cards.adjust(0,-1)
	cards.adjust(2,1)
	var next_deck = cards.draft.duplicate()
	press_button(court,"保存卡组")
	court.back()
	await create_timer(0.85).timeout
	check(court.screen == "battle" and game.blue.starting_counts == selected,"战中备战不改变本局")
	check(game.castles[0].global_position == gate and game.slot_at(Vector2(400,296)) == game.slots[0],"镜头往返后棋盘坐标准确")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = game.hand_hitbox(0).get_center()
	click.pressed = true
	root.push_input(click,true)
	click.pressed = false
	root.push_input(click,true)
	check(0 in game.swaps,"镜头往返后可选换手牌")
	game.round_number = 3
	game.castles[0].hp -= 5
	court.pause_game()
	press_button(court,"重新开始本场战斗")
	press_button(court,"取消")
	check(court.screen == "pause" and court.game == game and game.round_number == 3,"取消重开保留本局")
	press_button(court,"重新开始本场战斗")
	press_button(court,"重新开始")
	game = court.game
	check(court.screen == "battle" and not paused and game.round_number == 1 and game.stage == game.Stage.EXCHANGE,"重开直接进入首轮换牌")
	check(game.blue.starting_counts == selected and game.swaps.is_empty() and game.castles[0].hp == game.castles[0].max_hp,"重开保留出战卡组并重置战况")
	check(court._match_catalog.counts == selected,"战中备战不改变本局图鉴")
	game.confirm()
	game.castles[1].hp = 0
	game.commit(0)
	game.result.find_child("PlayAgain",true,false).pressed.emit()
	check(game.stage == game.Stage.EXCHANGE and game.blue.starting_counts == next_deck,"再来一局应用最新保存的卡组")
	check(game.red.starting_counts == rules.counts(),"再来一局保留电脑默认卡组")
	court.show_page("cards")
	check(court._match_catalog.counts == game.blue.starting_counts and court._match_catalog.tiles.has(1),"再来一局的图鉴显示重新加入的弓手")
	court.back()
	court.start()
	game = court.game
	check(game.blue.starting_counts == next_deck,"下局应用")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cards.deck_path))
	var player = court.game.blue
	for i in 11:
		player.discard.append(player.hand.pop_front())
		player.draw_cards(1)
	check(player.deck.is_empty() and player.discard.size() == 11,"抽完首轮")
	player.draw_cards(1)
	check(player.hand.size() == 5 and player.deck.size() == 10 and player.discard.is_empty(),"弃牌回收")
	game.confirm()
	game.confirm()
	court.pause_game()
	press_button(court,"退出并返回后街")
	court.back()
	check(court.screen == "pause" and court.game == game and paused,"取消退出仍处于暂停菜单")
	press_button(court,"退出并返回后街")
	press_button(court,"退出并返回后街")
	check(court.street.sliding and paused,"退出时先滑向后街")
	await create_timer(0.85).timeout
	check(court.screen == "street" and court.game.waiting_at_barracks and court.game.blue.hand.is_empty(),"退出后回到未发牌的备战状态")
	check(root.canvas_transform.origin.x == -west and court.game.castles[0].global_position == gate,"退出后镜头停在后街")
	press_button(court,"前往战场")
	await create_timer(1.5).timeout
	check(court.screen == "battle" and court.game.round_number == 1 and court.game.stage == court.game.Stage.EXCHANGE and not paused,"退出后再次出战不恢复旧的行动")
	check(court.game.blue.starting_counts == next_deck and court.game.blue.hand.size() == rules.opening_hand,"重新出战使用兵营保存的卡组")
	court.accept("leave")
	press_button(court,"开始对战")
	press_button(court,"兵营 · 备战")
	cards.adjust(0,-1)
	court.back()
	check(court.screen == "street" and court.game.selected_deck == next_deck,"取消备战不改卡组")
	court.back()
	check(court.screen == "home" and not court.game and not paused,"战前返回主页")
	check(root.canvas_transform.origin.is_zero_approx(),"离开西街后镜头复位")
	court.free()
	# 回到主菜单会重新播放音乐，等音频线程释放播放资源。
	await create_timer(0.25,true,false,true).timeout
	print("Deck failures: ",failures)
	quit(failures)
