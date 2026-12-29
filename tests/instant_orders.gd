extends SceneTree

const O = preload("res://scripts/front/orders/front_orders.gd")
var game
var phase
var ui
var blue
var red
var failures := 0

func _initialize() -> void:
	run.call_deferred()


func check(ok: bool,label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func piles(player,hand: Array,deck: Array,discard := []) -> void:
	player.hand.assign(hand)
	player.deck.assign(deck)
	player.discard.assign(discard)


func inventory() -> Array:
	var cards := []
	for player in game.players:
		cards += player.hand + player.deck + player.discard
	cards.sort()
	return cards


func click_at(point: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)
		await process_frame


func apply(id: int,agree := true,swap := false) -> void:
	var before := inventory()
	var balance: int = game.balance
	game.round_number += 1
	game.refresh_ui()
	phase.deal(game)
	phase.dealt = [O.SUPPLY,O.RECRUIT,id]
	phase.red_agrees = true
	while phase.busy:
		await process_frame
	phase.confirm_phase()
	while phase.busy:
		await process_frame
	phase.vote(agree)
	var saw_flip := false
	var saw_face := false
	var saw_flare := false
	while phase.busy:
		saw_flip = saw_flip or phase.cards[2].scale.x < 0.5
		saw_face = saw_face or (phase.emblems[2].visible and phase.cards[2].scale.x > 1.05)
		saw_flare = saw_flare or phase.flare.visible
		if ui.visible:
			check(ui.confirm.disabled,"动画中锁定确认")
		await process_frame
	check(saw_flip == agree and saw_face == agree and saw_flare == agree,"翻牌 %s 展示 %s 生效 %s" % [saw_flip,saw_face,saw_flare])
	if agree:
		check(ui.visible and ui.kind==id,"结算界面")
		check(phase.cards[2].position==phase.DOCK and phase.faces[2].text==phase.face_text(id),"保留军令卡面")
		check(ui.confirm.visible and not ui.confirm.disabled,"动画后可确认")
		if id == O.MULLIGAN:
			if swap:
				var point: Vector2 = ui.selection_faces[0].get_global_rect().get_center()
				await click_at(point)
				check(ui.chosen == [0],"点击选牌")
				ui.toggle(1)
				check(ui.chosen == [0],"补牌不足限制数量")
			ui.advance()
			while phase.busy:
				await process_frame
		await process_frame
		ui.advance()
	else:
		phase.confirm_phase()
	await phase.finished
	check(not ui.visible and ui.kind == -1,"关闭后隐藏")
	check(phase.available == [[O.SUPPLY],[O.RECRUIT]] and game.balance==balance,"保留战势和专属令")
	check(phase.history.ids[2]==(id if agree else -1),"即时令记录")
	check(before == inventory(),"卡牌守恒 "+O.TITLES[id])
	check(blue.hand.size()<=6 and red.hand.size()<=6,"手牌上限")


func run() -> void:
	Engine.time_scale = 2
	game = preload("res://scenes/front.tscn").instantiate()
	root.add_child(game)
	game.stage = game.Stage.BATTLE
	phase = game.orders
	ui = phase.instant
	blue = game.blue
	red = game.red
	var full := [0,1,2,3,4,5]
	piles(blue,full,[7],[8])
	piles(red,[0,1,2,3,4],[6,7])
	await apply(O.RESUPPLY,false)
	check(blue.deck==[7] and red.deck==[6,7],"封存无效果")
	await apply(O.RESUPPLY)
	check(blue.hand == full and blue.discard==[7,8] and blue.deck.is_empty(),"满手跨洗牌两张溢出")
	check(red.hand==[0,1,2,3,4,7] and red.discard==[6],"仅剩一个空位")
	piles(blue,full,[],[4])
	piles(red,[0],[],[7])
	await apply(O.RECOVER)
	check(blue.discard==[4] and red.hand==[0,7] and red.discard.is_empty(),"单张回收不重复")
	piles(blue,full,[5,13,4])
	piles(red,[1],[5,6],[0])
	await apply(O.ENLIST)
	check(blue.deck==[5,4] and blue.discard==[13] and red.hand==[1] and red.discard==[0],"征召仅取牌库士兵")
	piles(blue,[1,2,3,4,5],[6,7])
	piles(red,[],[3],[4])
	await apply(O.STOCKPILE)
	check(blue.hand.size()==6 and blue.deck==[6] and red.hand==[3,4],"按缺口补牌")
	piles(blue,[0,1],[3,4])
	piles(red,[6],[])
	await apply(O.REDRAW)
	check(blue.hand==[4,3] and blue.discard==[0,1] and red.hand==[6],"弃旧迎新")
	piles(blue,[0,1],[],[3])
	piles(red,[4,4],[2])
	await apply(O.MULLIGAN,true,true)
	check(blue.hand==[1,3] and blue.deck==[0] and red.hand==[4,2],"换牌与红方选择")
	await apply(O.MULLIGAN)
	check(blue.hand==[1,3] and blue.deck==[0],"保留全部")
	piles(blue,[1],[])
	piles(red,[13],[])
	await apply(O.REVEAL)
	check(blue.hand==[1] and red.hand==[13],"公开不改变卡牌")
	await apply(O.TRADE)
	check(blue.hand==[13] and red.hand==[1],"双方交换")
	piles(red,[],[])
	check(not ui.eligible(O.TRADE),"空手禁止交换")
	piles(blue,[],[])
	for id in O.INSTANT:
		check(not ui.eligible(id),"空池过滤 "+O.TITLES[id])
	check(phase.draw_orders([])[2] not in O.INSTANT,"无即时效果时回退")
	print("instant failures: ",failures)
	quit(failures)
