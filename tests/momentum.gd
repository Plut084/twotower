extends SceneTree

var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func run() -> void:
	var game = preload("res://scenes/front.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.confirm()
	var gauge = game.gauge
	check(gauge.marker == -game.opening,"开局标记对准蓝方战势")
	game.update_forecast(game.advance.get_global_rect().get_center(),-1,null)
	check(gauge.ghost == game.pass_value and gauge.marker == -game.opening,"让权预览不移动实标")
	game.commit(1)
	check(gauge.destination == 1-game.opening and gauge.ghost == gauge.NO_PREVIEW,"结算清除旧预览")
	gauge.travel.custom_step(0.16)
	var mid: float = gauge.marker
	check(mid > -game.opening and mid < gauge.destination,"战势变化有中间帧")
	game.commit(game.balance)
	check(gauge.marker == mid and gauge.destination == 0 and gauge.side == 0,"连续扣点从当前画面衔接")
	gauge.travel.custom_step(1.5)
	check(gauge.marker == 0 and game.can_input(),"蓝方战势归零仍可行动")
	game.update_forecast(game.supply_button.get_global_rect().get_center(),-1,null)
	check(gauge.ghost == maxi(game.minimum,game.supply_price()),"越线预览包含换手保底")
	game.commit(1)
	check(gauge.handover and gauge.side == 1 and gauge.destination == game.minimum,"越线换手")
	gauge.travel.custom_step(1.5)
	check(gauge.marker == game.minimum and gauge.crossed_at >= 0,"红方接权并触发零点火焰")
	gauge.move_to(0,1)
	check(gauge.side == 1 and not gauge.handover,"红方归零仍保留红方标记")
	gauge.preview(-game.pass_value)
	gauge.reset(-game.opening,0)
	check(gauge.marker == -game.opening and not gauge.travel.is_running() and gauge.ghost == gauge.NO_PREVIEW,"重新开局清除旧动画")
	game.free()
	await process_frame
	print("Momentum failures: ",failures)
	quit(failures)
