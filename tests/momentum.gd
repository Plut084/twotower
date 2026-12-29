extends SceneTree

var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func run() -> void:
	Engine.time_scale = 5
	var game = preload("res://scenes/front.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.orders_enabled = false
	var gauge = game.gauge
	check(gauge.visible_points() == 0 and gauge.incoming == 0,"换牌时不提前点亮基础战势")
	game.confirm()
	check(gauge.points == 2 and gauge.visible_points() == 0 and gauge.incoming == 0,"首回合开始恢复，等待方没有基础战势预览")
	gauge._process(0.22)
	game.refresh_ui()
	check(gauge.visible_points() == 1,"先点亮第一团，刷新不重播恢复")
	gauge._process(0.22)
	check(gauge.visible_points() == 2,"再点亮第二团")
	gauge.preview(1,0)
	var started: float = gauge.preview_started
	gauge._process(0.21)
	gauge.preview(1,0)
	check(gauge.preview_started == started and gauge.points == 2,"连续悬停不重置消耗闪烁或实际扣费")
	gauge.preview(0,1)
	check(gauge.preview_started == gauge.clock and gauge.projected_next == 1,"改为同时消耗己方战势和均衡之火时同步闪烁")
	gauge.clear_preview()
	check(gauge.projected == -1 and gauge.projected_extra == 0 and gauge.incoming == 0,"移开后取消消耗与增加预览")
	game.commit(1)
	game.commit(1)
	check(game.balance == 0 and game.can_input() and game.overdraft == 0,"恰好用完不透支")
	game.update_forecast(game.supply_button.get_global_rect().get_center(),-1,null)
	check(gauge.projected_extra == 1 and gauge.projected_next == 1 and game.overdraft == 0,"悬停只预览借火带来的额外战势")
	await game.buy_card()
	check(game.overdraft == 1 and gauge.incoming == 1 and game.side == 0 and game.can_input(),"抽牌借火，红军蓄势 1 点")
	game.blue.hand.assign([0,0])
	check(not game.can_pay(3) and game.can_pay(2),"费用受剩余金火限制")
	await game.play_card(0,game.slots[0])
	check(game.overdraft == 3 and gauge.incoming == 3 and gauge.transferred == 2,"部署再借两团，红军蓄势 3 点")
	check(game.supply_button.disabled and not game.card_target(0,game.slots[1]),"无法再花战势")
	await game.play_card(0,game.slots[1])
	await game.buy_card()
	check(not game.slots[1].unit and game.blue.hand == [0],"拒绝超额费用，不消耗手牌")
	game.deploy(game.slots[2],0)
	game.deploy(game.slots[9],0)
	check(not game.can_step(game.slots[2],game.slots[1]),"不可超额行军")
	check(game.can_strike(game.slots[2],game.slots[9]),"仍可免费攻击")
	await game.order(game.slots[2],game.slots[9])
	check(game.slots[9].unit.hp == 22 and game.overdraft == 3,"免费攻击不消耗金火")
	game.update_forecast(game.advance.get_global_rect().get_center(),-1,null)
	check(gauge.passing and game.side == 0 and gauge.projected_next == 3,"悬停结束行动不提前恢复")
	game.confirm()
	check(game.red.hand.size() == game.rules.opening_hand + 1 and game.blue.hand == [0],"电脑接权时仅红方补一张")
	check(game.side == 1 and game.balance == 5 and game.overdraft == 0 and gauge.incoming == 0,"换手后重置均衡之火")
	check(gauge.visible_points() == 3,"红军先保留已蓄的三团火")
	gauge._process(0.22)
	check(gauge.visible_points() == 4,"红军恢复第一点")
	gauge._process(0.22)
	check(gauge.visible_points() == 5,"红军恢复第二点")
	# 等待交接横幅，红方清空可行动项后会主动结束。
	game.red.hand.clear()
	game.red.deck.clear()
	game.red.discard.clear()
	game.remove_unit(game.slots[9])
	for i in 400:
		await process_frame
		if game.side == 0 and game.can_input():
			break
	check(game.side == 0 and game.balance == 2 and game.overdraft == 0,"无动作时 AI 交还基础战势")
	game.commit(4)
	check(game.overdraft == 2 and game.balance == 0,"单次行动同时使用蓝火和金火")
	game.reset_match()
	check(game.balance == 2 and game.overdraft == 0 and gauge.transferred == 0 and gauge.visible_points() == 0,"重开清理借火和动画")
	game.free()
	await process_frame
	print("Momentum failures: ",failures)
	quit(failures)
