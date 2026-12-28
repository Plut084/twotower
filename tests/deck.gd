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
	press_button(court,"备 战")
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
	check(court.screen == "cards" and rules.load_deck(cards.deck_path) == selected,"保存与读取")
	court.back()
	check(court.screen == "home","返回主页")
	court.start()
	var game = court.game
	check(game.blue.starting_counts == selected and game.red.starting_counts == rules.counts(),"双方独立牌库")
	check(game.blue.deck.size() == 11 and game.blue.hand.size() == 4,"开局发牌")
	court.show_page("cards")
	press_button(court,"备 战")
	press_button(court,"恢复默认")
	cards.adjust(0,-1)
	cards.adjust(2,1)
	var next_deck = cards.draft.duplicate()
	press_button(court,"保存卡组")
	court.back()
	check(court.screen == "battle" and game.blue.starting_counts == selected,"战中备战不改变本局")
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
	check(court.game.blue.starting_counts == next_deck,"下局应用")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cards.deck_path))
	var player = court.game.blue
	for i in 11:
		player.discard.append(player.hand.pop_front())
		player.draw_cards(1)
	check(player.deck.is_empty() and player.discard.size() == 11,"抽完首轮")
	player.draw_cards(1)
	check(player.hand.size() == 5 and player.deck.size() == 10 and player.discard.is_empty(),"弃牌回收")
	court.free()
	await process_frame
	print("Deck failures: ",failures)
	quit(failures)
